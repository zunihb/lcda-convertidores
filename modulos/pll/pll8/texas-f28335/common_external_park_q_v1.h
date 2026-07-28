#ifndef COMMON_EXTERNAL_PARK_Q_V1_H
#define COMMON_EXTERNAL_PARK_Q_V1_H

#include "pll_config.h"

#define COMMON_EXTERNAL_PARK_Q_V1_DEFINITION "COMMON_EXTERNAL_PARK_Q_V1"

extern volatile float external_vq_tail_rms_pu;
extern volatile float external_vq_valid_coverage;
extern volatile Uint16 external_vq_admissible;
extern volatile Uint32 external_vq_tail_interval_count;
extern volatile Uint32 external_vq_nonfinite_count;

void COMMON_EXTERNAL_PARK_Q_V1_reset(void);
void COMMON_EXTERNAL_PARK_Q_V1_record(float time_s,
                                     float va_pu, float vb_pu, float vc_pu,
                                     float theta_hat, Uint16 valid);
void COMMON_EXTERNAL_PARK_Q_V1_finalize(void);

#endif
