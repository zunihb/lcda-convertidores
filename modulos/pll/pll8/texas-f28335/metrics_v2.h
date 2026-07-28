#ifndef METRICS_V2_H
#define METRICS_V2_H

#include "DSP2833x_Device.h"

#define METRICS_V2_CONTRACT_ID 20260723UL

extern volatile Uint32 metric_v2_contract_id;
extern volatile float metric_event_time_s_v2;
extern volatile float metric_event_end_s_v2;
extern volatile float metric_post_end_s_v2;
extern volatile float metric_t_lock95_ms;
extern volatile float metric_t_lock95_occupancy;
extern volatile float metric_t_lock95_valid_coverage;
extern volatile float metric_t_theta95_ms;
extern volatile float metric_t_theta95_occupancy;
extern volatile float metric_t_theta95_valid_coverage;
extern volatile float metric_theta_tail_bias_deg;
extern volatile float metric_theta_tail_total_rms_deg;
extern volatile float metric_theta_ripple_rms_deg;
extern volatile float metric_theta_ripple_pp_deg;
extern volatile float metric_frequency_tail_bias_hz;
extern volatile float metric_frequency_tail_total_rms_hz;
extern volatile float metric_frequency_ripple_rms_hz;
extern volatile float metric_frequency_ripple_pp_hz;
extern volatile float metric_tail_valid_coverage_v2;
extern volatile Uint16 metric_G_settling_v2;
extern volatile Uint16 metric_v2_resolution_us;

void METRICS_V2_reset(float event_time_s, float event_end_s, float post_end_s);
void METRICS_V2_record(float time_s, float theta_error_deg,
                       float frequency_error_hz, Uint16 valid);
void METRICS_V2_finalize(void);

#endif
