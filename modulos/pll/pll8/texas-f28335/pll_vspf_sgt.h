#ifndef PLL_VSPF_SGT_H
#define PLL_VSPF_SGT_H

#include "pll_config.h"

#ifdef __cplusplus
extern "C" {
#endif

/* bench1000: Npll=1000 and Nsgt=Npll/2. */
#define PLL_VSPF_SGT_NPLL       1000U
#define PLL_VSPF_SGT_NSGT        500U

/*
 * Tustin-comparable VSPF-SGT parameters.
 *
 * The VSPF-SGT architecture and K(z-a)^2/[z(z-1)] controller come from
 * Carugati et al.  The paper does not publish the final a and K values.
 * Consequently, a and K below are inferred/redesigned parameters and must
 * not be reported as coefficients copied from the paper.
 */
typedef struct {
    float a;
    float k;
    float ts_nom_s;
    float ts_min_s;
    float ts_max_s;
    float timer_quantum_s;
    float magnitude_valid_min;
    float lock_phase_rad;
} pll_vspf_sgt_config_t;

typedef struct {
    float theta;
    float ts_cmd_s;
    float sgt_hist[PLL_VSPF_SGT_NSGT];
    float sgt_y;
    float y1;
    float y2;
    Uint16 sgt_index;
    Uint16 sgt_count;
    Uint32 saturation_count;
    Uint32 update_count;
    Uint32 sample_count;
} pll_vspf_sgt_state_t;

typedef struct {
    float ts_next_s;
    float alpha;
    float beta;
    float sgt_y;
    float magnitude;
    Uint16 ts_saturated;
} pll_vspf_sgt_aux_output_t;

/* Loads the MATLAB bench1000/Tustin-comparable constants. */
void PLL_VSPF_SGT_defaultConfig(pll_vspf_sgt_config_t *config);

/* theta0_rad is an estimator initial condition, never the true grid angle. */
void PLL_VSPF_SGT_init(const pll_vspf_sgt_config_t *config,
                       float theta0_rad,
                       pll_vspf_sgt_state_t *state);

/*
 * Ts_applied_s is the physical interval that led to the current sample.
 * aux_output->ts_next_s is the period command for the following interval.
 */
void PLL_VSPF_SGT_step(float va,
                       float vb,
                       float vc,
                       float ts_applied_s,
                       const pll_vspf_sgt_config_t *config,
                       pll_vspf_sgt_state_t *state,
                       pll_output_t *output,
                       pll_vspf_sgt_aux_output_t *aux_output);

/* Returns storage occupied by the state in octets on host and C28x. */
Uint32 PLL_VSPF_SGT_stateSizeBytes(void);

#ifdef __cplusplus
}
#endif

#endif
