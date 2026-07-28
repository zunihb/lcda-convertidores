#include "pll_vsp_msdft.h"

#include <math.h>
#include <string.h>

/*
 * The F28335 SARAM blocks are 0x1000 16-bit words each.  One N=1000 float
 * phase window consumes 2000 words (4000 physical bytes), so the three
 * windows are deliberately separated.  No dynamic allocation is used.
 * Integration must keep the existing DMARAML5/6/7 linker sections available.
 */
#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(g_vsp_msdft_va_window, "DMARAML5")
#pragma DATA_SECTION(g_vsp_msdft_vb_window, "DMARAML6")
#pragma DATA_SECTION(g_vsp_msdft_vc_window, "DMARAML7")
#endif
static float g_vsp_msdft_va_window[PLL_VSP_MSDFT_N];
static float g_vsp_msdft_vb_window[PLL_VSP_MSDFT_N];
static float g_vsp_msdft_vc_window[PLL_VSP_MSDFT_N];

#define VSP_MSDFT_TWO_OVER_N       (0.002f)
#define VSP_MSDFT_DELTA_RAD        (PLL_TWO_PI_F / 1000.0f)
#define VSP_MSDFT_COS_DELTA        (0.9999802608561371f)
#define VSP_MSDFT_SIN_DELTA        (0.00628314396555895f)
#define VSP_MSDFT_COS_120          (-0.5f)
#define VSP_MSDFT_SIN_120          (0.8660254037844386f)

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(PLL_VSP_MSDFT_clamp, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_quantizePeriod, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_wrapPi, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_defaultConfig, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_init, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_step, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_copyCommonOutput, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_stateSizeBytes, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_workingBufferSizeBytes, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSP_MSDFT_totalRamSizeBytes, "VSP_CODE")
#endif

static float PLL_VSP_MSDFT_clamp(float value, float lower, float upper)
{
    if (value < lower) {
        return lower;
    }
    if (value > upper) {
        return upper;
    }
    return value;
}

static float PLL_VSP_MSDFT_quantizePeriod(float period_s,
                                           float quantum_s)
{
    if (quantum_s > 0.0f) {
        Uint32 ticks = (Uint32)(period_s / quantum_s + 0.5f);
        return (float)ticks * quantum_s;
    }
    return period_s;
}

static float PLL_VSP_MSDFT_wrapPi(float angle)
{
    while (angle >= PLL_PI_F) {
        angle -= PLL_TWO_PI_F;
    }
    while (angle < -PLL_PI_F) {
        angle += PLL_TWO_PI_F;
    }
    return angle;
}

void PLL_VSP_MSDFT_defaultConfig(pll_vsp_msdft_config_t *config)
{
    config->ts_nom_s = 1.0f / ((float)PLL_VSP_MSDFT_N * PLL_VSP_MSDFT_F_NOM_HZ);
    config->ts_min_s = 1.0f / ((float)PLL_VSP_MSDFT_N * PLL_VSP_MSDFT_F_MAX_HZ);
    config->ts_max_s = 1.0f / ((float)PLL_VSP_MSDFT_N * PLL_VSP_MSDFT_F_MIN_HZ);
    /* Integer timer ticks are synthesized by the shared fractional scheduler. */
    config->timer_quantum_s = 0.0f;

    /*
     * The 2016 paper does not disclose its proportional coefficient.
     * kp_pu is the immutable level-A value from the frozen manifest.
     */
    config->kp_pu = 0.141358542990411f;
    config->normalization_floor_pu = PLL_VSP_MSDFT_NORMALIZATION_FLOOR_PU;
    config->lock_phase_error_rad = PLL_VSP_MSDFT_LOCK_ERROR_RAD;
    config->f_min_hz = PLL_VSP_MSDFT_F_MIN_HZ;
    config->f_max_hz = PLL_VSP_MSDFT_F_MAX_HZ;
    config->initial_phase_rad = 0.0f;
    config->enable_vsp = 1U;
}

void PLL_VSP_MSDFT_init(const pll_vsp_msdft_config_t *config,
                        pll_vsp_msdft_state_t *state)
{
    memset(g_vsp_msdft_va_window, 0, sizeof(g_vsp_msdft_va_window));
    memset(g_vsp_msdft_vb_window, 0, sizeof(g_vsp_msdft_vb_window));
    memset(g_vsp_msdft_vc_window, 0, sizeof(g_vsp_msdft_vc_window));
    memset(state, 0, sizeof(*state));

    state->cfg = *config;
    state->twiddle_re = 1.0f;
    state->twiddle_im = 0.0f;
    state->ts_command_s = config->ts_nom_s;
}

void PLL_VSP_MSDFT_step(float va,
                        float vb,
                        float vc,
                        float ts_applied_s,
                        pll_vsp_msdft_state_t *state,
                        pll_vsp_msdft_output_t *output)
{
    Uint16 idx;
    Uint16 valid;
    Uint16 normalization_ok;
    float da;
    float db;
    float dc;
    float scale_w_re;
    float scale_w_im;
    float xplus_re;
    float xplus_im;
    float mag_plus;
    float phase_error;
    float ts_unsaturated;
    float ts_next;
    float phi_ref;
    float next_twiddle_re;
    float f_hat;

    idx = state->write_index;
    da = va - g_vsp_msdft_va_window[idx];
    db = vb - g_vsp_msdft_vb_window[idx];
    dc = vc - g_vsp_msdft_vc_window[idx];
    g_vsp_msdft_va_window[idx] = va;
    g_vsp_msdft_vb_window[idx] = vb;
    g_vsp_msdft_vc_window[idx] = vc;

    /* TIM 2016, (2), k=1: X <- X + (2/N) W_N^(-n) (x-new-x-old). */
    scale_w_re = VSP_MSDFT_TWO_OVER_N * state->twiddle_re;
    scale_w_im = VSP_MSDFT_TWO_OVER_N * state->twiddle_im;
    state->xa_re += scale_w_re * da;
    state->xa_im += scale_w_im * da;
    state->xb_re += scale_w_re * db;
    state->xb_im += scale_w_im * db;
    state->xc_re += scale_w_re * dc;
    state->xc_im += scale_w_im * dc;

    /* Positive sequence [1 a a^2]/3 applied to complex coefficients. */
    xplus_re = (state->xa_re
              + VSP_MSDFT_COS_120 * (state->xb_re + state->xc_re)
              + VSP_MSDFT_SIN_120 * (state->xc_im - state->xb_im)) / 3.0f;
    xplus_im = (state->xa_im
              + VSP_MSDFT_COS_120 * (state->xb_im + state->xc_im)
              + VSP_MSDFT_SIN_120 * (state->xb_re - state->xc_re)) / 3.0f;
    mag_plus = sqrtf(xplus_re * xplus_re + xplus_im * xplus_im);

    if (state->sample_count < 0xFFFFFFFFUL) {
        state->sample_count++;
    }
    valid = (state->sample_count >= (Uint32)PLL_VSP_MSDFT_N) ? 1U : 0U;
    normalization_ok = (mag_plus >= state->cfg.normalization_floor_pu) ? 1U : 0U;
    if ((valid != 0U) && (normalization_ok != 0U)) {
        phase_error = xplus_im / mag_plus;
    } else {
        phase_error = 0.0f;
    }

    /* Paper architecture with the explicitly inferred proportional gain. */
    ts_unsaturated = state->cfg.ts_nom_s;
    if ((state->cfg.enable_vsp != 0U) && (valid != 0U) &&
        (normalization_ok != 0U)) {
        ts_unsaturated = state->cfg.ts_nom_s *
                         (1.0f - state->cfg.kp_pu * phase_error);
    }
    ts_next = PLL_VSP_MSDFT_clamp(ts_unsaturated,
                                  state->cfg.ts_min_s,
                                  state->cfg.ts_max_s);
    output->ts_saturated = (ts_next != ts_unsaturated) ? 1U : 0U;
    ts_next = PLL_VSP_MSDFT_quantizePeriod(ts_next,
                                           state->cfg.timer_quantum_s);
    ts_next = PLL_VSP_MSDFT_clamp(ts_next,
                                  state->cfg.ts_min_s,
                                  state->cfg.ts_max_s);
    if (output->ts_saturated != 0U) {
        state->timer_saturation_count++;
    }
    if (ts_next != state->ts_command_s) {
        state->timer_update_count++;
    }
    state->ts_command_s = ts_next;
    state->last_phase_error = phase_error;

    /* MATLAB equation-(3) convention: reference phase plus X1+ argument. */
    phi_ref = state->cfg.initial_phase_rad +
              VSP_MSDFT_DELTA_RAD * (float)state->ref_index;
    output->theta_hat = PLL_VSP_MSDFT_wrapPi(phi_ref + atan2f(xplus_im, xplus_re));
    if (ts_applied_s > 0.0f) {
        f_hat = 1.0f / ((float)PLL_VSP_MSDFT_N * ts_applied_s);
    } else {
        f_hat = 0.0f;
    }
    output->f_hat = f_hat;
    output->omega_hat = PLL_TWO_PI_F * f_hat;
    output->vq = phase_error;
    output->valid = ((valid != 0U) && (normalization_ok != 0U)) ? 1U : 0U;
    output->lock = ((output->valid != 0U) &&
                    (fabsf(phase_error) <= state->cfg.lock_phase_error_rad) &&
                    (f_hat >= state->cfg.f_min_hz) &&
                    (f_hat <= state->cfg.f_max_hz)) ? 1U : 0U;
    output->ts_next_s = ts_next;
    output->xplus_re = xplus_re;
    output->xplus_im = xplus_im;
    output->positive_sequence_pu = mag_plus;

    idx++;
    if (idx >= PLL_VSP_MSDFT_N) {
        idx = 0U;
    }
    state->write_index = idx;

    state->ref_index++;
    if (state->ref_index >= PLL_VSP_MSDFT_N) {
        state->ref_index = 0U;
        state->twiddle_re = 1.0f;
        state->twiddle_im = 0.0f;
    } else {
        /* e^(-j*2*pi/N), reset at N so every window uses the same weights. */
        next_twiddle_re = state->twiddle_re * VSP_MSDFT_COS_DELTA
                         + state->twiddle_im * VSP_MSDFT_SIN_DELTA;
        state->twiddle_im = state->twiddle_im * VSP_MSDFT_COS_DELTA
                            - state->twiddle_re * VSP_MSDFT_SIN_DELTA;
        state->twiddle_re = next_twiddle_re;
    }
}

void PLL_VSP_MSDFT_copyCommonOutput(const pll_vsp_msdft_output_t *source,
                                    pll_output_t *destination)
{
    destination->theta_hat = source->theta_hat;
    destination->omega_hat = source->omega_hat;
    destination->f_hat = source->f_hat;
    destination->vq = source->vq;
    destination->lock = source->lock;
    destination->valid = source->valid;
}

Uint32 PLL_VSP_MSDFT_stateSizeBytes(void)
{
#if defined(__TMS320C28XX__)
    return (Uint32)sizeof(pll_vsp_msdft_state_t) * 2UL;
#else
    return (Uint32)sizeof(pll_vsp_msdft_state_t);
#endif
}

Uint32 PLL_VSP_MSDFT_workingBufferSizeBytes(void)
{
    return PLL_VSP_MSDFT_WINDOW_RAM_BYTES;
}

Uint32 PLL_VSP_MSDFT_totalRamSizeBytes(void)
{
    return PLL_VSP_MSDFT_WINDOW_RAM_BYTES + PLL_VSP_MSDFT_stateSizeBytes();
}
