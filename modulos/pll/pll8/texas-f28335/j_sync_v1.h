#ifndef J_SYNC_V1_H
#define J_SYNC_V1_H

#include "pll_config.h"

extern volatile float j_theta_tail_rms_deg;
extern volatile float j_freq_tail_rms_hz;
extern volatile float j_vq_tail_rms;
extern volatile float j_valid_coverage;
extern volatile Uint16 j_lock_ok;
extern volatile Uint16 G_sync;
extern volatile float J_sync_v1_diagnostic;
extern volatile float J_sync_v1;
extern volatile Uint32 j_tail_interval_count;

void J_SYNC_V1_reset(void);
void J_SYNC_V1_record(float time_s, float theta_error_deg,
                      float frequency_error_hz, float vq,
                      Uint16 valid, Uint16 lock);
void J_SYNC_V1_finalize(void);

#endif
