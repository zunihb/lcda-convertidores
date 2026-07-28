#include "pll_rpll.h"
#include "pll_internal.h"

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(PLL_RPLL_step, "PLL_FROZEN_CODE")
#endif

void PLL_RPLL_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, d, q, error, high_pass, omega_base, omega;
    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    PLL_INTERNAL_parkNco(alpha, beta, state, &d, &q);
    error = PLL_INTERNAL_normalizedError(d, q);
    state->rpll_e_lp += state->cfg.sample_time_s *
        (PLL_TWO_PI_F * 5.65685424949238f) * (error - state->rpll_e_lp);
    high_pass = error - state->rpll_e_lp;
    omega_base = PLL_INTERNAL_clamp(state->cfg.omega_nom +
                                    PLL_TWO_PI_F * 13.7885822331377f * high_pass,
                                    state->cfg.omega_min, state->cfg.omega_max);
    omega = PLL_INTERNAL_core(state, error, omega_base, 0.0f);
    PLL_INTERNAL_output(state, omega, q, error, output);
}
