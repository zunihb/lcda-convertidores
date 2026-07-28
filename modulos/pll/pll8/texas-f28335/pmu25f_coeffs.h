#ifndef PMU25F_COEFFS_H
#define PMU25F_COEFFS_H

#include "DSP2833x_Device.h"
#define PMU25F_NODE_INDEX 14U
#define PMU25F_INTERVAL_COUNT 370U
#define PMU25F_CHANNEL_COUNT 7U
#define PMU25F_NATIVE_DT_S 0.02f
#define PMU25F_DURATION_S 7.4f
#define PMU25F_EVENT_S 2.0f
#define PMU25F_TAIL_START_S 5.4f
#define PMU25F_PHASE_BASE_VRMS 220.0f
extern const float pmu25f_coeffs[PMU25F_INTERVAL_COUNT][PMU25F_CHANNEL_COUNT][4];
extern const char pmu25f_node_name[];
#endif
