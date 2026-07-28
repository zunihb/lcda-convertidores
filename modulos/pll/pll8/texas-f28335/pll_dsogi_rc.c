#include "pll_dsogi_rc.h"
#include "pll_internal.h"

void PLL_DSOGI_RC_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, ap, aq, bp, bq, unused, pos_a, pos_b, d, q, error, delayed, omega;
    Uint16 delayed_index;
    Uint16 samples_per_cycle;
    float w = PLL_INTERNAL_clamp(state->omega_hat, state->cfg.omega_min, state->cfg.omega_max);
    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    PLL_INTERNAL_sogi(&state->sogi_alpha, alpha, w, 1.4142135623731f, state->cfg.sample_time_s,
                      &ap, &aq, &unused);
    PLL_INTERNAL_sogi(&state->sogi_beta, beta, w, 1.4142135623731f, state->cfg.sample_time_s,
                      &bp, &bq, &unused);
    PLL_INTERNAL_positiveSequence(ap, aq, bp, bq, &pos_a, &pos_b);
    PLL_INTERNAL_parkNco(pos_a, pos_b, state, &d, &q);
    error = PLL_INTERNAL_normalizedError(d, q);
    state->sogi_w_res = w;
    samples_per_cycle = (Uint16)(PLL_TWO_PI_F / (w * state->cfg.sample_time_s) + 0.5f);
    if (samples_per_cycle < 8U) samples_per_cycle = 8U;
    if (samples_per_cycle > PLL_RC_MAX_SAMPLES) samples_per_cycle = PLL_RC_MAX_SAMPLES;
    state->rc_length = samples_per_cycle;
    if (state->rc_index >= samples_per_cycle) {
        delayed_index = state->rc_index - samples_per_cycle;
    } else {
        delayed_index = PLL_RC_MAX_SAMPLES + state->rc_index - samples_per_cycle;
    }
    delayed = state->rc_buffer[delayed_index];
    if (state->cfg.sample_time_s < 1.0e-4f) {
        state->rc_u = 0.99880242475684f * state->rc_u +
                      0.00315393274160572f * delayed;
    } else {
        state->rc_u = 0.97048695039296f * state->rc_u +
                      0.0774068167951616f * delayed;
    }
    state->rc_u = PLL_INTERNAL_clamp(state->rc_u, -PLL_TWO_PI_F * 2.0f, PLL_TWO_PI_F * 2.0f);
    state->rc_buffer[state->rc_index] = error;
    state->rc_index++;
    if (state->rc_index >= PLL_RC_MAX_SAMPLES) state->rc_index = 0U;
    omega = PLL_INTERNAL_core(state, error, state->cfg.omega_nom, state->rc_u);
    PLL_INTERNAL_output(state, omega, q, error, output);
}
