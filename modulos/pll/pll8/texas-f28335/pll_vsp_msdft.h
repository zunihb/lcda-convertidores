#ifndef PLL_VSP_MSDFT_H
#define PLL_VSP_MSDFT_H

#include "pll_config.h"

/*
 * Three-phase VSP-mSDFT candidate derived from Carugati et al., IEEE TIM,
 * 2016.  The paper reports N=128 and fixed-point arithmetic.  This isolated
 * port uses N=1000 and float32 to match the 50 kHz benchmark point; it is an
 * engineering extension and is not a claim of hardware validation.  The
 * working windows are module-static to permit allocation across RAML5-7;
 * consequently this implementation supports one active instance.
 */
#define PLL_VSP_MSDFT_N                         1000U
#define PLL_VSP_MSDFT_WINDOW_RAM_BYTES         12000UL
#define PLL_VSP_MSDFT_KP_PU_INFERRED            0.141358542990411f
#define PLL_VSP_MSDFT_F_NOM_HZ                 50.0f
#define PLL_VSP_MSDFT_F_MIN_HZ                 40.0f
#define PLL_VSP_MSDFT_F_MAX_HZ                 70.0f
#define PLL_VSP_MSDFT_NORMALIZATION_FLOOR_PU    0.05f
#define PLL_VSP_MSDFT_LOCK_ERROR_RAD            0.0872664626f

typedef struct {
    float ts_nom_s;
    float ts_min_s;
    float ts_max_s;
    float timer_quantum_s;
    float kp_pu;
    float normalization_floor_pu;
    float lock_phase_error_rad;
    float f_min_hz;
    float f_max_hz;
    float initial_phase_rad;
    Uint16 enable_vsp;
} pll_vsp_msdft_config_t;

typedef struct {
    pll_vsp_msdft_config_t cfg;
    float xa_re;
    float xa_im;
    float xb_re;
    float xb_im;
    float xc_re;
    float xc_im;
    float twiddle_re;
    float twiddle_im;
    float ts_command_s;
    float last_phase_error;
    Uint32 sample_count;
    Uint32 timer_saturation_count;
    Uint32 timer_update_count;
    Uint16 write_index;
    Uint16 ref_index;
} pll_vsp_msdft_state_t;

typedef struct {
    float theta_hat;
    float omega_hat;
    float f_hat;
    float vq;
    Uint16 lock;
    Uint16 valid;
    float ts_next_s;
    Uint16 ts_saturated;
    float xplus_re;
    float xplus_im;
    float positive_sequence_pu;
} pll_vsp_msdft_output_t;

void PLL_VSP_MSDFT_defaultConfig(pll_vsp_msdft_config_t *config);
void PLL_VSP_MSDFT_init(const pll_vsp_msdft_config_t *config,
                        pll_vsp_msdft_state_t *state);
void PLL_VSP_MSDFT_step(float va,
                        float vb,
                        float vc,
                        float ts_applied_s,
                        pll_vsp_msdft_state_t *state,
                        pll_vsp_msdft_output_t *output);

/* Copy only the common benchmark fields; Ts_next remains in the native API. */
void PLL_VSP_MSDFT_copyCommonOutput(const pll_vsp_msdft_output_t *source,
                                    pll_output_t *destination);

/* Physical octets, not C28 sizeof-addressable 16-bit units. */
Uint32 PLL_VSP_MSDFT_stateSizeBytes(void);
Uint32 PLL_VSP_MSDFT_workingBufferSizeBytes(void);
Uint32 PLL_VSP_MSDFT_totalRamSizeBytes(void);

#endif
