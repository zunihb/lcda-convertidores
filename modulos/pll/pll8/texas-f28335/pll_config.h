#ifndef PLL_CONFIG_H
#define PLL_CONFIG_H

#include "DSP2833x_Device.h"

#define PLL_PI_F                  3.14159265358979323846f
#define PLL_TWO_PI_F              6.28318530717958647692f
#define PLL_NOMINAL_HZ            50.0f
#define PLL_CAPTURE_SIZE          64U
/* round(1/(45 Hz * 20 us)) = 1111; one extra slot covers the lower limit. */
#define PLL_RC_MAX_SAMPLES        1112U
#define PLL_DELAY_MAX_SAMPLES     16U
#define PLL_EXEC_HIST_BINS        32U
#define PLL_CPU_HZ                150000000UL

typedef enum {
    PLL_ID_SRF = 0,
    PLL_ID_RPLL = 1,
    PLL_ID_DDSRF = 2,
    PLL_ID_DSOGI_FLL = 3,
    PLL_ID_FFDSOGI = 4,
    PLL_ID_DSOGI_RC = 5,
    PLL_ID_VSPF_SGT = 6,
    PLL_ID_VSP_MSDFT = 7,
    PLL_ID_COUNT = 8
} pll_id_t;

typedef struct {
    float sample_time_s;
    Uint16 delay_samples;
    float kp;
    float ki;
    float omega_nom;
    float omega_min;
    float omega_max;
    float lock_angle_rad;
    float lock_frequency_hz;
} pll_config_t;

typedef struct {
    float theta_hat;
    float omega_hat;
    float f_hat;
    float vq;
    Uint16 lock;
    Uint16 valid;
} pll_output_t;

typedef struct {
    float x1;
    float x2;
    float u_prev;
} sogi_branch_t;

typedef struct {
    float x1[3];
    float x2[3];
    float u_prev[3];
    float w_hat[3];
    float w_prev;
    float theta;
} ff_estimator_t;

typedef struct {
    pll_id_t id;
    pll_config_t cfg;
    float theta;
    float nco_cos;
    float nco_sin;
    Uint32 nco_samples;
    float e_prev;
    float u_prev_pi;
    float theta_hist[PLL_DELAY_MAX_SAMPLES];
    float omega_hat;
    float ddsrf_lp_dn;
    float ddsrf_lp_qn;
    float ddsrf_lp_dp;
    float ddsrf_lp_qp;
    float ddsrf_w_est;
    float ddsrf_phi_prev;
    float ddsrf_pos_a_prev;
    float ddsrf_pos_b_prev;
    float ddsrf_in_dp_prev;
    float ddsrf_in_qp_prev;
    float ddsrf_in_dn_prev;
    float ddsrf_in_qn_prev;
    float ddsrf_w_inst_prev;
    sogi_branch_t sogi_alpha;
    sogi_branch_t sogi_beta;
    float sogi_w_res;
    float rpll_e_lp;
    ff_estimator_t ff;
    float rc_buffer[PLL_RC_MAX_SAMPLES];
    Uint16 rc_length;
    Uint16 rc_index;
    float rc_u;
} pll_state_t;

#endif
