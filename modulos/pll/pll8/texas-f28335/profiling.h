#ifndef PROFILING_H
#define PROFILING_H

#include "pll_config.h"

extern volatile Uint32 execution_cycles_last;
extern volatile Uint32 execution_cycles_max;
extern volatile Uint32 execution_cycles_sum;
extern volatile Uint32 execution_samples;
extern volatile float execution_time_us_max;
extern volatile float execution_time_us_mean;
extern volatile float execution_time_us_p99;
extern volatile Uint32 overrun_count;
extern volatile Uint32 isr_cycles_last;
extern volatile Uint32 isr_cycles_max;
extern volatile Uint32 isr_overrun_count;
extern volatile Uint32 generator_cycles_last;
extern volatile Uint32 generator_cycles_max;
extern volatile Uint32 generator_cycles_sum;
extern volatile Uint32 generator_samples;
extern volatile float generator_time_us_max;
extern volatile float generator_time_us_mean;

void PROFILE_init(void);
void PROFILE_reset(Uint32 period_cycles);
void PROFILE_setPeriodCycles(Uint32 period_cycles);
Uint32 PROFILE_begin(void);
void PROFILE_end(Uint32 start_ticks);
Uint32 PROFILE_isrBegin(void);
void PROFILE_isrEnd(Uint32 start_ticks);
void PROFILE_finalize(void);
void PROFILE_generatorResetCurrent(void);
void PROFILE_generatorAccumulate(Uint32 start_ticks);
void PROFILE_generatorCommit(void);

#endif
