#ifndef CAPTURE_H
#define CAPTURE_H

#include "pll_config.h"
#include "signal_generator.h"

typedef struct {
    Uint32 count;
    float weight_sum_s;
    float theta_sq_sum;
    float frequency_sq_sum;
    float vq_sq_sum;
    float theta_max;
    float frequency_max;
    Uint32 invalid_count;
    Uint32 unlock_count;
    Uint32 unlock_after_eval_count;
    Uint32 phase_discontinuities;
    float recovery_time_s;
    Uint16 recovery_found;
    float recovery_hold_s;
    float recovery_candidate_s;
    float previous_theta;
    float previous_omega;
    float sample_time_sum_s;
    float sample_time_min_s;
    float sample_time_max_s;
    float sample_time_delta_max_s;
    float previous_sample_time_s;
    Uint32 sample_time_count;
    Uint16 previous_valid;
    float theta_peak_200;
    float theta_peak_200_time_s;
    float theta_peak_full;
    float theta_peak_full_time_s;
    float frequency_peak_200;
    float frequency_peak_200_time_s;
    float frequency_peak_full;
    float frequency_peak_full_time_s;
    float theta_iae_200_deg_s;
    float theta_ise_200_deg2_s;
    float frequency_iae_200_hz_s;
    float frequency_ise_200_hz2_s;
    float theta_iae_full_deg_s;
    float theta_ise_full_deg2_s;
    float frequency_iae_full_hz_s;
    float frequency_ise_full_hz2_s;
    float last_bad_ba_theta_s;
    float last_bad_ba_frequency_s;
    float last_bad_ba_joint_s;
    float last_bad_bp_theta_s;
    float last_bad_bp_frequency_s;
    float last_bad_bp_joint_s;
    Uint16 final_ba_theta_ok;
    Uint16 final_ba_frequency_ok;
    Uint16 final_ba_joint_ok;
    Uint16 final_bp_theta_ok;
    Uint16 final_bp_frequency_ok;
    Uint16 final_bp_joint_ok;
    float bad_segment_start_s;
    float bad_segment_duration_s;
    float unlock_total_s;
    float unlock_max_s;
    Uint32 external_lock_loss_count;
    float first_loss_s;
    float first_loss_start_s;
    float good_candidate_s;
    float good_hold_s;
    float relock_from_event_s;
    float relock_from_loss_s;
    Uint16 loss_seen;
    Uint16 relock_found;
    float previous_theta_error;
    Uint16 previous_theta_error_valid;
    Uint32 cycle_slip_count;
    float final_time_s;
    float final_sample_time_s;
    float event_s;
    float previous_post_time_s;
    float previous_post_theta_deg;
    float previous_post_frequency_hz;
    Uint16 previous_post_available;
} bench_metrics_t;

extern volatile float capture_va[PLL_CAPTURE_SIZE];
extern volatile float capture_vb[PLL_CAPTURE_SIZE];
extern volatile float capture_vc[PLL_CAPTURE_SIZE];
extern volatile float capture_theta_grid[PLL_CAPTURE_SIZE];
extern volatile float capture_theta_hat[PLL_CAPTURE_SIZE];
extern volatile float capture_f_grid[PLL_CAPTURE_SIZE];
extern volatile float capture_f_hat[PLL_CAPTURE_SIZE];
extern volatile float capture_vq[PLL_CAPTURE_SIZE];
extern volatile float capture_theta_error[PLL_CAPTURE_SIZE];
extern volatile float capture_frequency_error[PLL_CAPTURE_SIZE];
extern volatile Uint16 capture_index;
extern volatile Uint16 capture_decimation;

extern volatile float metric_theta_rms_deg;
extern volatile float metric_theta_max_deg;
extern volatile float metric_frequency_rms_hz;
extern volatile float metric_frequency_max_hz;
extern volatile float metric_vq_rms;
extern volatile float metric_recovery_ms;
extern volatile Uint32 metric_invalid_count;
extern volatile Uint32 metric_unlock_count;
extern volatile Uint32 metric_unlock_after_eval_count;
extern volatile Uint32 metric_phase_discontinuities;
extern volatile float metric_sample_time_min_us;
extern volatile float metric_sample_time_mean_us;
extern volatile float metric_sample_time_max_us;
extern volatile float metric_sample_time_delta_max_us;
extern volatile float metric_theta_peak_200_deg;
extern volatile float metric_theta_peak_200_time_ms;
extern volatile float metric_theta_peak_full_deg;
extern volatile float metric_theta_peak_full_time_ms;
extern volatile float metric_frequency_peak_200_hz;
extern volatile float metric_frequency_peak_200_time_ms;
extern volatile float metric_frequency_peak_full_hz;
extern volatile float metric_frequency_peak_full_time_ms;
extern volatile float metric_theta_iae_200_deg_s;
extern volatile float metric_theta_ise_200_deg2_s;
extern volatile float metric_frequency_iae_200_hz_s;
extern volatile float metric_frequency_ise_200_hz2_s;
extern volatile float metric_theta_iae_full_deg_s;
extern volatile float metric_theta_ise_full_deg2_s;
extern volatile float metric_frequency_iae_full_hz_s;
extern volatile float metric_frequency_ise_full_hz2_s;
extern volatile float metric_settle_ba_theta_ms;
extern volatile float metric_settle_ba_frequency_ms;
extern volatile float metric_settle_ba_joint_ms;
extern volatile float metric_settle_bp_theta_ms;
extern volatile float metric_settle_bp_frequency_ms;
extern volatile float metric_settle_bp_joint_ms;
extern volatile Uint32 metric_external_lock_loss_count;
extern volatile float metric_external_unlock_total_ms;
extern volatile float metric_external_unlock_max_ms;
extern volatile float metric_first_loss_ms;
extern volatile float metric_relock_from_event_ms;
extern volatile float metric_relock_from_loss_ms;
extern volatile Uint32 metric_cycle_slip_count;

void CAPTURE_reset(bench_metrics_t *metrics);
void CAPTURE_record(bench_metrics_t *metrics, const signal_sample_t *sample,
                    const pll_output_t *output, float theta_error, float frequency_error,
                    float time_s, float sample_time_s, float event_s, float eval_start_s);
void CAPTURE_finalize(const bench_metrics_t *metrics);

#endif
