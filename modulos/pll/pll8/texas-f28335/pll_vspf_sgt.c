#include "pll_vspf_sgt.h"

#include <limits.h>
#include <math.h>
#include <string.h>

#define VSPF_SQRT3_OVER_3_F       0.5773502691896258f
#define VSPF_PHASE_STEP_F          (PLL_TWO_PI_F / (float)PLL_VSPF_SGT_NPLL)

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(vspf_clamp, "VSP_CODE")
#pragma CODE_SECTION(vspf_wrap, "VSP_CODE")
#pragma CODE_SECTION(vspf_quantizePeriod, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSPF_SGT_defaultConfig, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSPF_SGT_init, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSPF_SGT_step, "VSP_CODE")
#pragma CODE_SECTION(PLL_VSPF_SGT_stateSizeBytes, "VSP_CODE")
#endif

static float vspf_clamp(float x, float lo, float hi)
{
    if (x < lo) return lo;
    if (x > hi) return hi;
    return x;
}

static float vspf_wrap(float x)
{
    while (x > PLL_PI_F) x -= PLL_TWO_PI_F;
    while (x < -PLL_PI_F) x += PLL_TWO_PI_F;
    return x;
}

static float vspf_quantizePeriod(float period_s,
                                 const pll_vspf_sgt_config_t *config)
{
    float quantized_s = period_s;

    if (config->timer_quantum_s > 0.0f) {
        float ticks = period_s / config->timer_quantum_s;
        /* All periods are positive, so this is MATLAB round(x) for x >= 0. */
        Uint32 rounded_ticks = (Uint32)(ticks + 0.5f);
        quantized_s = (float)rounded_ticks * config->timer_quantum_s;
    }

    return vspf_clamp(quantized_s, config->ts_min_s, config->ts_max_s);
}

void PLL_VSPF_SGT_defaultConfig(pll_vspf_sgt_config_t *config)
{
    if (config == (pll_vspf_sgt_config_t *)0) return;

    /*
     * Frozen manifest values: a maps the 12.6258790500373 Hz double zero
     * with Tustin. K applies the same documented low-frequency correction
     * to K_base=6.31196462427707e-6.
     */
    config->a = 0.998414642920718f;
    config->k = 6.31196727041186e-6f;
    config->ts_nom_s = 20.0e-6f;
    config->ts_min_s = 1.4285714285714285e-5f; /* 1/(1000*70 Hz) */
    config->ts_max_s = 2.5e-5f;                /* 1/(1000*40 Hz) */
    /*
     * Keep the control state in continuous-period units.  The physical
     * integer-clock realization is performed by BENCH_scheduleVsp() with a
     * deterministic fractional-cycle accumulator.  Quantizing here would
     * erase sub-tick corrections before they can accumulate.
     */
    config->timer_quantum_s = 0.0f;
    config->magnitude_valid_min = 0.05f;
    config->lock_phase_rad = 5.0f * PLL_PI_F / 180.0f;
}

void PLL_VSPF_SGT_init(const pll_vspf_sgt_config_t *config,
                       float theta0_rad,
                       pll_vspf_sgt_state_t *state)
{
    if ((config == (const pll_vspf_sgt_config_t *)0) ||
        (state == (pll_vspf_sgt_state_t *)0)) {
        return;
    }

    memset(state, 0, sizeof(*state));
    state->theta = vspf_wrap(theta0_rad);
    state->ts_cmd_s = config->ts_nom_s;
}

void PLL_VSPF_SGT_step(float va,
                       float vb,
                       float vc,
                       float ts_applied_s,
                       const pll_vspf_sgt_config_t *config,
                       pll_vspf_sgt_state_t *state,
                       pll_output_t *output,
                       pll_vspf_sgt_aux_output_t *aux_output)
{
    float alpha;
    float beta;
    float magnitude;
    float sine;
    float cosine;
    float vq;
    float error;
    float old;
    float ts_unsat_s;
    float ts_limited_s;
    float ts_next_s;
    float mean_sgt;
    Uint16 valid;
    Uint16 saturated;

    if ((config == (const pll_vspf_sgt_config_t *)0) ||
        (state == (pll_vspf_sgt_state_t *)0) ||
        (output == (pll_output_t *)0) ||
        (aux_output == (pll_vspf_sgt_aux_output_t *)0)) {
        return;
    }

    /* Clarke and Park equations are intentionally identical to vspf_step.m. */
    alpha = (2.0f / 3.0f) * (va - 0.5f * vb - 0.5f * vc);
    beta = VSPF_SQRT3_OVER_3_F * (vb - vc);
    magnitude = sqrtf(alpha * alpha + beta * beta);

    sine = sinf(state->theta);
    cosine = cosf(state->theta);
    vq = -sine * alpha + cosine * beta;
    error = -vq;

    old = state->sgt_hist[state->sgt_index];
    state->sgt_hist[state->sgt_index] = error;
    state->sgt_index++;
    if (state->sgt_index >= PLL_VSPF_SGT_NSGT) state->sgt_index = 0U;

    state->sgt_y += error - old;
    if (state->sgt_count < PLL_VSPF_SGT_NSGT) state->sgt_count++;
    valid = ((state->sgt_count >= PLL_VSPF_SGT_NSGT) &&
             (magnitude >= config->magnitude_valid_min)) ? 1U : 0U;

    ts_unsat_s = state->ts_cmd_s;
    if (valid != 0U) {
        float delta_s = config->k *
            (state->sgt_y - 2.0f * config->a * state->y1 +
             config->a * config->a * state->y2);
        ts_unsat_s = state->ts_cmd_s + delta_s;
    }

    ts_limited_s = vspf_clamp(ts_unsat_s, config->ts_min_s, config->ts_max_s);
    ts_next_s = vspf_quantizePeriod(ts_limited_s, config);
    /*
     * Timer quantization is normal hardware behavior, not controller
     * saturation. Only contact with Ts_min/Ts_max increments the
     * saturation counter or inhibits lock.
     */
    saturated = (fabsf(ts_limited_s - ts_unsat_s) > 1.0e-15f) ? 1U : 0U;

    /* Back-calculation: controller period state follows the applicable value. */
    state->ts_cmd_s = ts_next_s;
    state->y2 = state->y1;
    state->y1 = state->sgt_y;
    state->saturation_count += (Uint32)saturated;
    state->update_count++;
    state->sample_count++;

    output->theta_hat = state->theta;
    if (ts_applied_s > 0.0f) {
        output->omega_hat = PLL_TWO_PI_F /
            ((float)PLL_VSPF_SGT_NPLL * ts_applied_s);
        output->f_hat = 1.0f /
            ((float)PLL_VSPF_SGT_NPLL * ts_applied_s);
    } else {
        output->omega_hat = 0.0f;
        output->f_hat = 0.0f;
        valid = 0U;
    }
    output->vq = vq;
    output->valid = valid;
    mean_sgt = state->sgt_y / (float)PLL_VSPF_SGT_NSGT;
    output->lock = ((valid != 0U) &&
                    (fabsf(mean_sgt) <= sinf(config->lock_phase_rad)) &&
                    (saturated == 0U)) ? 1U : 0U;

    aux_output->ts_next_s = ts_next_s;
    aux_output->alpha = alpha;
    aux_output->beta = beta;
    aux_output->sgt_y = state->sgt_y;
    aux_output->magnitude = magnitude;
    aux_output->ts_saturated = saturated;

    state->theta = vspf_wrap(state->theta + VSPF_PHASE_STEP_F);
}

Uint32 PLL_VSPF_SGT_stateSizeBytes(void)
{
    /* C28x CHAR_BIT is 16; hosted compilers normally use CHAR_BIT=8. */
    return (Uint32)((sizeof(pll_vspf_sgt_state_t) * (Uint32)CHAR_BIT) / 8U);
}
