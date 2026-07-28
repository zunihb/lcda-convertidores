#ifndef PLL_INTERNAL_H
#define PLL_INTERNAL_H

#include "pll_config.h"

float PLL_INTERNAL_clamp(float x, float lo, float hi);
float PLL_INTERNAL_wrap(float x);
void PLL_INTERNAL_clarke(float va, float vb, float vc, float *alpha, float *beta);
void PLL_INTERNAL_park(float alpha, float beta, float theta, float *d, float *q);
void PLL_INTERNAL_invpark(float d, float q, float theta, float *alpha, float *beta);
void PLL_INTERNAL_parkNco(float alpha, float beta, const pll_state_t *state, float *d, float *q);
void PLL_INTERNAL_invparkNco(float d, float q, const pll_state_t *state, float *alpha, float *beta);
void PLL_INTERNAL_getNco(const pll_state_t *state, float *cosine, float *sine);
float PLL_INTERNAL_normalizedError(float d, float q);
void PLL_INTERNAL_sogi(sogi_branch_t *branch, float input, float omega, float k, float ts,
                       float *vprime, float *qv, float *error);
void PLL_INTERNAL_positiveSequence(float ap, float aq, float bp, float bq, float *alpha, float *beta);
float PLL_INTERNAL_ffStep(ff_estimator_t *ff, float va, float vb, float vc, const pll_config_t *cfg);
float PLL_INTERNAL_core(pll_state_t *state, float error, float omega_base, float auxiliary);
void PLL_INTERNAL_output(pll_state_t *state, float omega, float vq, float detector_error,
                         pll_output_t *output);

#endif
