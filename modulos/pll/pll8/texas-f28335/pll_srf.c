#include "pll_srf.h"
#include "pll_internal.h"

void PLL_SRF_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, d, q, error, omega;
    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    PLL_INTERNAL_parkNco(alpha, beta, state, &d, &q);
    error = PLL_INTERNAL_normalizedError(d, q);
    omega = PLL_INTERNAL_core(state, error, state->cfg.omega_nom, 0.0f);
    PLL_INTERNAL_output(state, omega, q, error, output);
}
