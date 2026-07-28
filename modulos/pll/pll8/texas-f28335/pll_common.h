#ifndef PLL_COMMON_H
#define PLL_COMMON_H

#include "pll_config.h"

void pll_default_config(pll_config_t *config, float sample_time_s, float delay_s);
void pll_init(const pll_config_t *config, pll_state_t *state);
void pll_select(pll_state_t *state, pll_id_t id);
void pll_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output);

#endif
