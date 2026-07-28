#ifndef PLL_RPLL_H
#define PLL_RPLL_H
#include "pll_config.h"
void PLL_RPLL_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output);
#endif
