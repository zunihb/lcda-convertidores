#include "pll_common.h"
#include "pll_internal.h"
#include "pll_srf.h"
#include "pll_rpll.h"
#include "pll_ddsrf.h"
#include "pll_dsogi_fll.h"
#include "pll_ffdsogi.h"
#include "pll_dsogi_rc.h"
#include <math.h>
#include <string.h>

extern float isqrtf(float x);

float PLL_INTERNAL_clamp(float x, float lo, float hi)
{
    if (x < lo) return lo;
    if (x > hi) return hi;
    return x;
}

float PLL_INTERNAL_wrap(float x)
{
    while (x > PLL_PI_F) x -= PLL_TWO_PI_F;
    while (x < -PLL_PI_F) x += PLL_TWO_PI_F;
    return x;
}

void PLL_INTERNAL_clarke(float va, float vb, float vc, float *alpha, float *beta)
{
    *alpha = (2.0f / 3.0f) * (va - 0.5f * vb - 0.5f * vc);
    *beta = (2.0f / 3.0f) * (0.8660254038f * (vb - vc));
}

void PLL_INTERNAL_park(float alpha, float beta, float theta, float *d, float *q)
{
    float c = cosf(theta);
    float s = sinf(theta);
    *d = c * alpha + s * beta;
    *q = -s * alpha + c * beta;
}

void PLL_INTERNAL_invpark(float d, float q, float theta, float *alpha, float *beta)
{
    float c = cosf(theta);
    float s = sinf(theta);
    *alpha = c * d - s * q;
    *beta = s * d + c * q;
}

void PLL_INTERNAL_parkNco(float alpha, float beta, const pll_state_t *state, float *d, float *q)
{
    float c, s;
    PLL_INTERNAL_getNco(state, &c, &s);
    *d = c * alpha + s * beta;
    *q = -s * alpha + c * beta;
}

void PLL_INTERNAL_invparkNco(float d, float q, const pll_state_t *state, float *alpha, float *beta)
{
    float c, s;
    PLL_INTERNAL_getNco(state, &c, &s);
    *alpha = c * d - s * q;
    *beta = s * d + c * q;
}

void PLL_INTERNAL_getNco(const pll_state_t *state, float *cosine, float *sine)
{
    /* Chapter 7 treats tau_d as output latency, not as feedback delay. */
    *cosine = state->nco_cos;
    *sine = state->nco_sin;
}

float PLL_INTERNAL_normalizedError(float d, float q)
{
    float magnitude2 = d * d + q * q;
    if (magnitude2 < 1.0e-12f) magnitude2 = 1.0e-12f;
    return q * isqrtf(magnitude2);
}

void PLL_INTERNAL_sogi(sogi_branch_t *branch, float input, float omega, float k, float ts,
                       float *vprime, float *qv, float *error)
{
    float x1 = branch->x1;
    float x2 = branch->x2;
    float a = 0.5f * ts;
    float a11 = -k * omega;
    float a12 = -omega * omega;
    float b1 = k * omega;
    float m11 = 1.0f - a * a11;
    float m12 = -a * a12;
    float m21 = -a;
    float n11 = 1.0f + a * a11;
    float n12 = a * a12;
    float rhs1 = n11 * x1 + n12 * x2 + a * b1 * (input + branch->u_prev);
    float rhs2 = a * x1 + x2;
    float det = m11 - m12 * m21;
    float nx1;
    float nx2;

    if (fabsf(det) < 1.0e-12f) {
        float dx1 = -k * omega * x1 - omega * omega * x2 + k * omega * input;
        nx1 = x1 + ts * dx1;
        nx2 = x2 + ts * x1;
    } else {
        nx1 = (rhs1 - m12 * rhs2) / det;
        nx2 = (-m21 * rhs1 + m11 * rhs2) / det;
    }
    branch->x1 = nx1;
    branch->x2 = nx2;
    branch->u_prev = input;
    *vprime = nx1;
    *qv = omega * nx2;
    *error = input - *vprime;
}

void PLL_INTERNAL_positiveSequence(float ap, float aq, float bp, float bq, float *alpha, float *beta)
{
    *alpha = 0.5f * (ap - bq);
    *beta = 0.5f * (aq + bp);
}

static float ff_channel(float input, float *x1, float *x2, float *u_prev,
                        float *omega, const pll_config_t *cfg)
{
    const float zeta = 1.0f;
    const float gamma = 21924.7484999863f;
    float w = PLL_INTERNAL_clamp(*omega, cfg->omega_min, cfg->omega_max);
    float a = 0.5f * cfg->sample_time_s;
    float m12 = -a;
    float m21 = a * w * w;
    float m22 = 1.0f + a * 2.0f * zeta * w;
    float n12 = a;
    float n21 = -a * w * w;
    float n22 = 1.0f - a * 2.0f * zeta * w;
    float rhs1 = *x1 + n12 * *x2;
    float rhs2 = n21 * *x1 + n22 * *x2 + a * (2.0f * zeta * w) * (input + *u_prev);
    float det = m22 - m12 * m21;
    float nx1;
    float nx2;
    float sign;

    if (fabsf(det) < 1.0e-12f) {
        nx1 = *x1 + cfg->sample_time_s * *x2;
        nx2 = *x2 + cfg->sample_time_s * (-w * w * *x1 - 2.0f * zeta * w * *x2 + 2.0f * zeta * w * input);
    } else {
        nx1 = (rhs1 * m22 - m12 * rhs2) / det;
        nx2 = (rhs2 - m21 * rhs1) / det;
    }
    sign = (nx1 > 0.0f) ? 1.0f : ((nx1 < 0.0f) ? -1.0f : 0.0f);
    *omega = PLL_INTERNAL_clamp(w - cfg->sample_time_s * gamma * sign * (input - nx2),
                                cfg->omega_min, cfg->omega_max);
    *x1 = nx1;
    *x2 = nx2;
    *u_prev = input;
    return *omega;
}

float PLL_INTERNAL_ffStep(ff_estimator_t *ff, float va, float vb, float vc, const pll_config_t *cfg)
{
    float norm2 = va * va + vb * vb + vc * vc;
    float scale;
    float w;
    if (norm2 < 1.0f) norm2 = 1.0f;
    scale = 1.2247448714f * isqrtf(norm2);
    ff_channel(scale * va, &ff->x1[0], &ff->x2[0], &ff->u_prev[0], &ff->w_hat[0], cfg);
    ff_channel(scale * vb, &ff->x1[1], &ff->x2[1], &ff->u_prev[1], &ff->w_hat[1], cfg);
    ff_channel(scale * vc, &ff->x1[2], &ff->x2[2], &ff->u_prev[2], &ff->w_hat[2], cfg);
    w = (ff->w_hat[0] + ff->w_hat[1] + ff->w_hat[2]) / 3.0f;
    ff->theta = PLL_INTERNAL_wrap(ff->theta + 0.5f * cfg->sample_time_s * (w + ff->w_prev));
    ff->w_prev = w;
    return w;
}

float PLL_INTERNAL_core(pll_state_t *state, float error, float omega_base, float auxiliary)
{
    float ts = state->cfg.sample_time_s;
    float b0 = state->cfg.kp + 0.5f * state->cfg.ki * ts;
    float b1 = -state->cfg.kp + 0.5f * state->cfg.ki * ts;
    float u_pi = state->u_prev_pi + b0 * error + b1 * state->e_prev;
    float u = u_pi + auxiliary;

    u = PLL_INTERNAL_clamp(u, state->cfg.omega_min - omega_base, state->cfg.omega_max - omega_base);

    state->e_prev = error;
    /* Clamping anti-windup: retain only the PI contribution actually applied. */
    state->u_prev_pi = u - auxiliary;
    state->omega_hat = PLL_INTERNAL_clamp(omega_base + u,
                                          state->cfg.omega_min, state->cfg.omega_max);
    return state->omega_hat;
}

void PLL_INTERNAL_output(pll_state_t *state, float omega, float vq, float detector_error,
                         pll_output_t *output)
{
    Uint16 i;
    Uint16 delay = state->cfg.delay_samples;
    float delta, delta2, delta4, sin_delta, cos_delta, next_cos, next_sin;
    for (i = PLL_DELAY_MAX_SAMPLES - 1U; i > 0U; i--) {
        state->theta_hist[i] = state->theta_hist[i - 1U];
    }
    state->theta_hist[0] = state->theta;
    if (delay >= PLL_DELAY_MAX_SAMPLES) delay = PLL_DELAY_MAX_SAMPLES - 1U;
    /* Only the phase delivered to the downstream consumer is delayed. */
    output->theta_hat = state->theta_hist[delay];
    output->omega_hat = omega;
    output->f_hat = omega / PLL_TWO_PI_F;
    output->vq = vq;
    output->valid = (isfinite(output->theta_hat) && isfinite(omega) && isfinite(vq)) ? 1U : 0U;
    output->lock = (output->valid && (fabsf(detector_error) < 0.17364818f) &&
                    (output->f_hat > 45.01f) && (output->f_hat < 54.99f)) ? 1U : 0U;
    delta = state->cfg.sample_time_s * omega;
    delta2 = delta * delta;
    delta4 = delta2 * delta2;
    sin_delta = delta * (1.0f - delta2 * 0.1666666667f + delta4 * 0.0083333333f -
                         delta4 * delta2 * 0.0001984127f);
    cos_delta = 1.0f - delta2 * 0.5f + delta4 * 0.0416666667f -
                delta4 * delta2 * 0.0013888889f + delta4 * delta4 * 0.0000248016f;
    next_cos = state->nco_cos * cos_delta - state->nco_sin * sin_delta;
    next_sin = state->nco_sin * cos_delta + state->nco_cos * sin_delta;
    state->nco_samples++;
    if ((state->nco_samples & 63UL) == 0UL) {
        float norm2 = next_cos * next_cos + next_sin * next_sin;
        float scale = 1.5f - 0.5f * norm2;
        next_cos *= scale;
        next_sin *= scale;
    }
    state->nco_cos = next_cos;
    state->nco_sin = next_sin;
    state->theta = PLL_INTERNAL_wrap(state->theta + delta);
}

void pll_default_config(pll_config_t *config, float sample_time_s, float delay_s)
{
    Uint16 d = (Uint16)(delay_s / sample_time_s + 0.5f);
    if (d >= PLL_DELAY_MAX_SAMPLES) d = PLL_DELAY_MAX_SAMPLES - 1U;
    config->sample_time_s = sample_time_s;
    config->delay_samples = d;
    config->kp = 88.8576587631673f;
    config->ki = 3947.84176043574f;
    config->omega_nom = PLL_TWO_PI_F * 50.0f;
    config->omega_min = PLL_TWO_PI_F * 40.0f;
    config->omega_max = PLL_TWO_PI_F * 70.0f;
    config->lock_angle_rad = 10.0f * PLL_PI_F / 180.0f;
    config->lock_frequency_hz = 0.2f;
}

void pll_init(const pll_config_t *config, pll_state_t *state)
{
    pll_id_t id = state->id;
    memset(state, 0, sizeof(*state));
    state->id = id;
    state->cfg = *config;
    state->omega_hat = config->omega_nom;
    state->nco_cos = 1.0f;
    state->nco_sin = 0.0f;
    state->ddsrf_w_est = config->omega_nom;
    state->sogi_w_res = config->omega_nom;
    state->ff.w_hat[0] = config->omega_nom;
    state->ff.w_hat[1] = config->omega_nom;
    state->ff.w_hat[2] = config->omega_nom;
    state->ff.w_prev = config->omega_nom;
    state->rc_length = (Uint16)(1.0f / (PLL_NOMINAL_HZ * config->sample_time_s) + 0.5f);
    if (state->rc_length < 8U) state->rc_length = 8U;
    if (state->rc_length > PLL_RC_MAX_SAMPLES) state->rc_length = PLL_RC_MAX_SAMPLES;
}

void pll_select(pll_state_t *state, pll_id_t id)
{
    pll_config_t cfg = state->cfg;
    state->id = (id < PLL_ID_COUNT) ? id : PLL_ID_SRF;
    pll_init(&cfg, state);
}

void pll_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    switch (state->id) {
        case PLL_ID_SRF:       PLL_SRF_step(va, vb, vc, state, output); break;
        case PLL_ID_RPLL:      PLL_RPLL_step(va, vb, vc, state, output); break;
        case PLL_ID_DDSRF:     PLL_DDSRF_step(va, vb, vc, state, output); break;
        case PLL_ID_DSOGI_FLL: PLL_DSOGI_FLL_step(va, vb, vc, state, output); break;
        case PLL_ID_FFDSOGI:   PLL_FFDSOGI_step(va, vb, vc, state, output); break;
        case PLL_ID_DSOGI_RC:  PLL_DSOGI_RC_step(va, vb, vc, state, output); break;
        default:               PLL_SRF_step(va, vb, vc, state, output); break;
    }
}
