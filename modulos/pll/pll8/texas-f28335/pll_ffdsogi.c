#include "pll_ffdsogi.h"
#include "pll_internal.h"

void PLL_FFDSOGI_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, ap, aq, bp, bq, unused, pos_a, pos_b, d, q, error, omega_base, omega;
    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    omega_base = PLL_INTERNAL_ffStep(&state->ff, va, vb, vc, &state->cfg);
    PLL_INTERNAL_sogi(&state->sogi_alpha, alpha, state->cfg.omega_nom, 1.41421356237309f,
                      state->cfg.sample_time_s, &ap, &aq, &unused);
    PLL_INTERNAL_sogi(&state->sogi_beta, beta, state->cfg.omega_nom, 1.41421356237309f,
                      state->cfg.sample_time_s, &bp, &bq, &unused);
    PLL_INTERNAL_positiveSequence(ap, aq, bp, bq, &pos_a, &pos_b);
    PLL_INTERNAL_parkNco(pos_a, pos_b, state, &d, &q);
    error = PLL_INTERNAL_normalizedError(d, q);
    omega = PLL_INTERNAL_core(state, error, omega_base, 0.0f);
    PLL_INTERNAL_output(state, omega, q, error, output);
}
