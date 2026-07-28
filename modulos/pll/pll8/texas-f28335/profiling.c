#include "profiling.h"

volatile Uint32 execution_cycles_last = 0UL;
volatile Uint32 execution_cycles_max = 0UL;
volatile Uint32 execution_cycles_sum = 0UL;
volatile Uint32 execution_samples = 0UL;
volatile float execution_time_us_max = 0.0f;
volatile float execution_time_us_mean = 0.0f;
volatile float execution_time_us_p99 = 0.0f;
volatile Uint32 overrun_count = 0UL;
volatile Uint32 isr_cycles_last = 0UL;
volatile Uint32 isr_cycles_max = 0UL;
volatile Uint32 isr_overrun_count = 0UL;
volatile Uint32 generator_cycles_last = 0UL;
volatile Uint32 generator_cycles_max = 0UL;
volatile Uint32 generator_cycles_sum = 0UL;
volatile Uint32 generator_samples = 0UL;
volatile float generator_time_us_max = 0.0f;
volatile float generator_time_us_mean = 0.0f;

static Uint32 profile_period_cycles = 3000UL;
static Uint32 profile_hist[PLL_EXEC_HIST_BINS];
static Uint32 generator_cycles_current = 0UL;
#define PROFILE_HIST_BIN_CYCLES 75UL /* 0.5 us at 150 MHz, independent of Ts. */

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(PROFILE_finalize, "PMU_CODE")
#endif

void PROFILE_init(void)
{
    CpuTimer1Regs.TCR.bit.TSS = 1U;
    CpuTimer1Regs.PRD.all = 0xFFFFFFFFUL;
    CpuTimer1Regs.TPR.all = 0U;
    CpuTimer1Regs.TPRH.all = 0U;
    CpuTimer1Regs.TCR.bit.TRB = 1U;
    CpuTimer1Regs.TCR.bit.TSS = 0U;
}

void PROFILE_reset(Uint32 period_cycles)
{
    Uint16 i;
    profile_period_cycles = period_cycles;
    execution_cycles_last = 0UL;
    execution_cycles_max = 0UL;
    execution_cycles_sum = 0UL;
    execution_samples = 0UL;
    execution_time_us_max = 0.0f;
    execution_time_us_mean = 0.0f;
    execution_time_us_p99 = 0.0f;
    overrun_count = 0UL;
    isr_cycles_last = 0UL;
    isr_cycles_max = 0UL;
    isr_overrun_count = 0UL;
    generator_cycles_last = 0UL;
    generator_cycles_max = 0UL;
    generator_cycles_sum = 0UL;
    generator_samples = 0UL;
    generator_time_us_max = 0.0f;
    generator_time_us_mean = 0.0f;
    generator_cycles_current = 0UL;
    for (i = 0U; i < PLL_EXEC_HIST_BINS; i++) profile_hist[i] = 0UL;
}

void PROFILE_setPeriodCycles(Uint32 period_cycles)
{
    profile_period_cycles = (period_cycles > 0UL) ? period_cycles : 1UL;
}

Uint32 PROFILE_isrBegin(void)
{
    return CpuTimer1Regs.TIM.all;
}

void PROFILE_isrEnd(Uint32 start_ticks)
{
    Uint32 elapsed = start_ticks - CpuTimer1Regs.TIM.all;
    isr_cycles_last = elapsed;
    if (elapsed > isr_cycles_max) isr_cycles_max = elapsed;
    if (elapsed >= profile_period_cycles) isr_overrun_count++;
}

Uint32 PROFILE_begin(void)
{
    GpioDataRegs.GPASET.bit.GPIO30 = 1U;
    return CpuTimer1Regs.TIM.all;
}

void PROFILE_end(Uint32 start_ticks)
{
    Uint32 elapsed = start_ticks - CpuTimer1Regs.TIM.all;
    Uint32 bin;
    GpioDataRegs.GPACLEAR.bit.GPIO30 = 1U;
    execution_cycles_last = elapsed;
    execution_samples++;
    execution_cycles_sum += elapsed;
    if (elapsed > execution_cycles_max) execution_cycles_max = elapsed;
    if (elapsed >= profile_period_cycles) overrun_count++;
    bin = elapsed / PROFILE_HIST_BIN_CYCLES;
    if (bin >= PLL_EXEC_HIST_BINS) bin = PLL_EXEC_HIST_BINS - 1U;
    profile_hist[bin]++;
}

void PROFILE_finalize(void)
{
    Uint16 i;
    Uint32 cumulative = 0UL;
    Uint32 target = (execution_samples * 99UL + 99UL) / 100UL;
    execution_time_us_max = (float)execution_cycles_max / 150.0f;
    if (execution_samples > 0UL) {
        execution_time_us_mean = ((float)execution_cycles_sum / (float)execution_samples) / 150.0f;
    }
    for (i = 0U; i < PLL_EXEC_HIST_BINS; i++) {
        cumulative += profile_hist[i];
        if (cumulative >= target) {
            execution_time_us_p99 = ((float)(i + 1U) *
                                     (float)PROFILE_HIST_BIN_CYCLES) / 150.0f;
            break;
        }
    }
    generator_time_us_max = (float)generator_cycles_max / 150.0f;
    if (generator_samples > 0UL) {
        generator_time_us_mean = ((float)generator_cycles_sum /
                                  (float)generator_samples) / 150.0f;
    }
}

void PROFILE_generatorResetCurrent(void)
{
    generator_cycles_current = 0UL;
}

void PROFILE_generatorAccumulate(Uint32 start_ticks)
{
    generator_cycles_current += start_ticks - CpuTimer1Regs.TIM.all;
}

void PROFILE_generatorCommit(void)
{
    generator_cycles_last = generator_cycles_current;
    generator_cycles_sum += generator_cycles_current;
    generator_samples++;
    if (generator_cycles_current > generator_cycles_max) {
        generator_cycles_max = generator_cycles_current;
    }
}
