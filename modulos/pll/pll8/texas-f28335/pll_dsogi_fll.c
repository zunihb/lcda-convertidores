#include "pll_dsogi_fll.h"
#include "pll_internal.h"

void PLL_DSOGI_FLL_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, ap, aq, bp, bq, ea, eb, pos_a, pos_b, d, q, error, omega;
    float voltage_norm2, adaptation;
    float w = PLL_INTERNAL_clamp(state->sogi_w_res, state->cfg.omega_min, state->cfg.omega_max);
    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    PLL_INTERNAL_sogi(&state->sogi_alpha, alpha, w, 1.41421356237309f, state->cfg.sample_time_s,
                      &ap, &aq, &ea);
    PLL_INTERNAL_sogi(&state->sogi_beta, beta, w, 1.41421356237309f, state->cfg.sample_time_s,
                      &bp, &bq, &eb);
    PLL_INTERNAL_positiveSequence(ap, aq, bp, bq, &pos_a, &pos_b);
    PLL_INTERNAL_parkNco(pos_a, pos_b, state, &d, &q);
    error = PLL_INTERNAL_normalizedError(d, q);
    voltage_norm2 = alpha * alpha + beta * beta;
    if (voltage_norm2 < 1.0e-6f) voltage_norm2 = 1.0e-6f;
    adaptation = (aq * ea + bq * eb) / voltage_norm2;
    state->sogi_w_res = PLL_INTERNAL_clamp(w - state->cfg.sample_time_s *
                                           9869.60440108935f * adaptation,
                                           state->cfg.omega_min, state->cfg.omega_max);
    omega = PLL_INTERNAL_core(state, error, state->sogi_w_res, 0.0f);
    PLL_INTERNAL_output(state, omega, q, error, output);
}
