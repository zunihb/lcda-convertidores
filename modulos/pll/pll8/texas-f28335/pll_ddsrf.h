#ifndef PLL_DDSRF_H
#define PLL_DDSRF_H
#include "pll_config.h"
void PLL_DDSRF_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output);
#endif
