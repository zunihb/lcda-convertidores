#include "DSP2833x_Device.h"
#include "DSP2833x_Examples.h"
#include "pll_common.h"
#include "pll_internal.h"
#include "pll_vspf_sgt.h"
#include "pll_vsp_msdft.h"
#include "scenario_bank.h"
#include "signal_generator.h"
#include "capture.h"
#include "profiling.h"
#include "sci_protocol.h"
#include "pmu25f_source.h"
#include "pmu25f_coeffs.h"
#include "j_sync_v1.h"
#include "common_external_park_q_v1.h"
#include "metrics_v2.h"
#include <math.h>

volatile Uint16 scenario_id = 0U;
volatile Uint16 pll_id = 0U;
volatile Uint32 sample_time_us = 20UL;
volatile Uint32 delay_us = 0UL;
volatile Uint16 run_enable = 0U;
volatile Uint16 run_reset = 1U;
volatile Uint16 run_finished = 0U;
volatile Uint16 pll_enabled = 1U;
/* Diagnostic only: force a balanced, zero-THD source without changing C0-C14. */
volatile Uint16 pure_signal_mode = 0U;
volatile float source_grid_time_us = 2.0f;
volatile float noise_snr_db = 0.0f;
volatile Uint16 trace_pending = 0U;
volatile Uint32 trace_decimation = 500UL;
volatile Uint16 pmu25f_mode = 0U;
#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(external_vq_instrumented_mode, "COMMON_VQ_DATA")
#endif
/* Non-real-time metric replay: preserve the VSP logical period while the
 * physical ISR is lengthened only by COMMON_EXTERNAL_PARK_Q_V1. */
volatile Uint16 external_vq_instrumented_mode = 0U;
volatile Uint16 pmu25f_node_index = PMU25F_NODE_INDEX;
volatile Uint16 G_dig = 0U;
volatile Uint32 pmu_nonfinite_after_warmup = 0UL;

/* Readback-only float32 image of the frozen manifest. No code consumes this
 * table; active configs are read separately after BENCH_reset(). */
volatile float pll_frozen_readback[8][8] = {
    {88.8576587631673f, 3947.84176043574f, 0.0f, 0.0f, 0.0f, 0.0f, 0.0f, 0.0f},
    {55.5360367269795f, 9869.60440108936f, 5.65685424949238f, 13.7885822331377f, 0.0f, 0.0f, 0.0f, 0.0f},
    {88.8576587631673f, 3947.84176043574f, 2.00040012004001f, 7.07106781186547f, 0.0f, 0.0f, 0.0f, 0.0f},
    {88.8576587631673f, 3947.84176043574f, 1.41421356237309f, 9869.60440108935f, 0.0f, 0.0f, 0.0f, 0.0f},
    {88.8576587631673f, 3947.84176043574f, 1.41421356237309f, 1.0f, 21924.7484999863f, 0.0f, 0.0f, 0.0f},
    {88.8576587631673f, 3947.84176043574f, 1.4142135623731f, 0.99880242475684f, 0.00315393274160572f, 0.97048695039296f, 0.0774068167951616f, 0.0f},
    {1000.0f, 500.0f, 12.6258790500373f, 6.31196462427707e-6f, 0.998414642920718f, 6.31196727041186e-6f, 40.0f, 70.0f},
    {1000.0f, 0.141358542990411f, 40.0f, 70.0f, 0.0f, 0.0f, 0.0f, 0.0f}
};

volatile Uint32 sample_index = 0UL;
volatile float va = 0.0f;
volatile float vb = 0.0f;
volatile float vc = 0.0f;
volatile float theta_grid = 0.0f;
volatile float theta_hat = 0.0f;
volatile float f_grid = 50.0f;
volatile float f_hat = 50.0f;
volatile float vq = 0.0f;
volatile Uint16 lock = 0U;
volatile float theta_error_deg = 0.0f;
volatile float frequency_error_hz = 0.0f;
volatile float sample_time_applied_us = 20.0f;
volatile float sample_time_commanded_us = 20.0f;
volatile Uint32 vsp_timer_saturation_count = 0UL;
volatile Uint32 vsp_timer_update_count = 0UL;
volatile float source_fundamental_power = 0.0f;
volatile float source_noise_power = 0.0f;

static signal_generator_t signal_state;
static pll_state_t pll_state;
static pll_output_t pll_output;
#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(vspf_config, "DMARAML7")
#pragma DATA_SECTION(vspf_state, "DMARAML7")
#pragma DATA_SECTION(vspf_aux, "DMARAML7")
#pragma DATA_SECTION(vsp_msdft_config, "DMARAML7")
#pragma DATA_SECTION(vsp_msdft_state, "DMARAML7")
#pragma DATA_SECTION(vsp_msdft_output, "DMARAML7")
#endif
static pll_vspf_sgt_config_t vspf_config;
static pll_vspf_sgt_state_t vspf_state;
static pll_vspf_sgt_aux_output_t vspf_aux;
static pll_vsp_msdft_config_t vsp_msdft_config;
static pll_vsp_msdft_state_t vsp_msdft_state;
static pll_vsp_msdft_output_t vsp_msdft_output;
static float applied_sample_time_s = 20.0e-6f;
static float commanded_sample_time_s = 20.0e-6f;
static float vsp_fractional_cycles = 0.0f;
#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(metrics, "TRANSIENT_DATA")
#endif
static bench_metrics_t metrics;
static const scenario_config_t *active_scenario;
static scenario_config_t diagnostic_scenario;
static float source_fundamental_sq_sum = 0.0f;
static float source_noise_sq_sum = 0.0f;
static Uint32 source_metric_samples = 0UL;
static Uint32 pmu_elapsed_cycles = 0UL;
static Uint32 scenario_elapsed_cycles = 0UL;
#define PMU25F_END_CYCLES 1110000000UL
#define SCENARIO_END_CYCLES 1110000000UL

__interrupt void cpu_timer0_isr(void);
static void BENCH_gpioInit(void);
static void BENCH_reset(void);
static Uint16 BENCH_isVsp(void);
static Uint32 BENCH_periodCycles(float sample_time_s);
static Uint32 BENCH_scheduleVsp(float sample_time_s, Uint32 isr_start);
static void BENCH_finalizeSourceMetrics(void);
static float BENCH_eventEnd(void);
#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(BENCH_finalizeSourceMetrics, "PMU_CODE")
#endif

int main(void)
{
    InitSysCtrl();
    InitFlash();
    DINT;
    InitPieCtrl();
    IER = 0x0000U;
    IFR = 0x0000U;
    InitPieVectTable();
    BENCH_gpioInit();
    SCI_init();

    EALLOW;
    PieVectTable.TINT0 = &cpu_timer0_isr;
    EDIS;
    PieCtrlRegs.PIEIER1.bit.INTx7 = 1U;
    IER |= M_INT1;
    EINT;
    ERTM;

    for (;;) {
        SCI_poll();
        if (run_reset != 0U) BENCH_reset();
        if (trace_pending != 0U) SCI_reportTrace();
        if (run_finished != 0U) {
            DINT;
            run_finished = 0U;
            CAPTURE_finalize(&metrics);
            PROFILE_finalize();
            BENCH_finalizeSourceMetrics();
            J_SYNC_V1_finalize();
            COMMON_EXTERNAL_PARK_Q_V1_finalize();
            METRICS_V2_finalize();
            G_dig = ((overrun_count == 0UL) &&
                     (pmu_nonfinite_after_warmup == 0UL) &&
                     (metric_phase_discontinuities == 0UL)) ? 1U : 0U;
            EINT;
            SCI_reportSummary();
        }
    }
}

static void BENCH_gpioInit(void)
{
    EALLOW;
    GpioCtrlRegs.GPAMUX2.bit.GPIO30 = 0U;
    GpioCtrlRegs.GPADIR.bit.GPIO30 = 1U;
    GpioDataRegs.GPACLEAR.bit.GPIO30 = 1U;
    GpioCtrlRegs.GPAMUX2.bit.GPIO31 = 0U;
    GpioCtrlRegs.GPADIR.bit.GPIO31 = 1U;
    GpioDataRegs.GPACLEAR.bit.GPIO31 = 1U;
    EDIS;
}

static void BENCH_reset(void)
{
    pll_config_t cfg;
    float ts;
    DINT;
    run_enable = 0U;
    if (scenario_id >= SCENARIO_COUNT) scenario_id = 0U;
    if (pll_id >= PLL_ID_COUNT) pll_id = 0U;
    if (sample_time_us < 20UL) sample_time_us = 20UL;
    if (sample_time_us > 1500UL) sample_time_us = 1500UL;
    if (delay_us > 300UL) delay_us = 300UL;
    if (source_grid_time_us < 1.0f) source_grid_time_us = 1.0f;
    if (source_grid_time_us > 20.0f) source_grid_time_us = 20.0f;
    if (noise_snr_db < 0.0f) noise_snr_db = 0.0f;
    if (noise_snr_db > 80.0f) noise_snr_db = 80.0f;
    if (BENCH_isVsp() != 0U) {
        /* Both paper-derived ports are currently frozen at N=1000, 50 kHz. */
        sample_time_us = 20UL;
        delay_us = 0UL;
    }
    ts = (float)sample_time_us * 1.0e-6f;
    diagnostic_scenario = *SCENARIO_get(scenario_id);
    if (pure_signal_mode != 0U) {
        diagnostic_scenario.thd_percent = 0.0f;
        diagnostic_scenario.source_negative_sequence_pu = 0.0f;
        diagnostic_scenario.frequency_step_hz = 0.0f;
        diagnostic_scenario.frequency_ramp_hz_s = 0.0f;
        diagnostic_scenario.sag_pu = 0.0f;
    }
    active_scenario = &diagnostic_scenario;
    SIGNAL_init(&signal_state, active_scenario, ts);
    SIGNAL_configureSource(&signal_state, source_grid_time_us * 1.0e-6f,
                           noise_snr_db);
    pll_state.id = (pll_id_t)pll_id;
    pll_default_config(&cfg, ts, (float)delay_us * 1.0e-6f);
    if (pll_id == (Uint16)PLL_ID_RPLL) {
        cfg.kp = 55.5360367269795f;
        cfg.ki = 9869.60440108936f;
    }
    pll_init(&cfg, &pll_state);
    PLL_VSPF_SGT_defaultConfig(&vspf_config);
    PLL_VSPF_SGT_init(&vspf_config, 0.0f, &vspf_state);
    PLL_VSP_MSDFT_defaultConfig(&vsp_msdft_config);
    PLL_VSP_MSDFT_init(&vsp_msdft_config, &vsp_msdft_state);
    applied_sample_time_s = ts;
    commanded_sample_time_s = ts;
    sample_time_applied_us = ts * 1.0e6f;
    sample_time_commanded_us = ts * 1.0e6f;
    vsp_timer_saturation_count = 0UL;
    vsp_timer_update_count = 0UL;
    vsp_fractional_cycles = 0.0f;
    source_fundamental_sq_sum = 0.0f;
    source_noise_sq_sum = 0.0f;
    source_metric_samples = 0UL;
    source_fundamental_power = 0.0f;
    source_noise_power = 0.0f;
    pmu_elapsed_cycles = 0UL;
    scenario_elapsed_cycles = 0UL;
    pmu_nonfinite_after_warmup = 0UL;
    G_dig = 0U;
    J_SYNC_V1_reset();
    COMMON_EXTERNAL_PARK_Q_V1_reset();
    METRICS_V2_reset((pmu25f_mode != 0U) ? PMU25F_EVENT_S : active_scenario->event_s,
                     BENCH_eventEnd(), 7.40f);
    CAPTURE_reset(&metrics);
    PROFILE_reset(sample_time_us * 150UL);
    sample_index = 0UL;
    run_finished = 0U;
    trace_pending = 0U;
    InitCpuTimers();
    PROFILE_init();
    ConfigCpuTimer(&CpuTimer0, 150.0f, (float)sample_time_us);
    CpuTimer0Regs.TCR.all = 0x4001U;
    run_reset = 0U;
    EINT;
}

static Uint16 BENCH_isVsp(void)
{
    return ((pll_id == (Uint16)PLL_ID_VSPF_SGT) ||
            (pll_id == (Uint16)PLL_ID_VSP_MSDFT)) ? 1U : 0U;
}

static float BENCH_eventEnd(void)
{
    float value;
    if (pmu25f_mode != 0U) return PMU25F_EVENT_S;
    value = active_scenario->event_s;
    if ((active_scenario->frequency_ramp_hz_s != 0.0f) &&
        (active_scenario->ramp_end_s > value)) value = active_scenario->ramp_end_s;
    if ((active_scenario->sag_pu > 0.0f) &&
        (active_scenario->sag_off_s > value)) value = active_scenario->sag_off_s;
    return value;
}

static Uint32 BENCH_periodCycles(float sample_time_s)
{
    float ticks = sample_time_s * (float)PLL_CPU_HZ;
    Uint32 rounded = (Uint32)(ticks + 0.5f);
    return (rounded > 0UL) ? rounded : 1UL;
}

static Uint32 BENCH_scheduleVsp(float sample_time_s, Uint32 isr_start)
{
    float requested_cycles = sample_time_s * (float)PLL_CPU_HZ +
                             vsp_fractional_cycles;
    Uint32 desired = (Uint32)requested_cycles;
    Uint32 elapsed = isr_start - CpuTimer1Regs.TIM.all;
    Uint32 scheduled;
    Uint32 remaining;
    const Uint32 exit_guard_cycles = 300UL;

    if (desired < 1UL) desired = 1UL;
    vsp_fractional_cycles = requested_cycles - (float)desired;
    /*
     * If the complete replay ISR has consumed the requested period, leave
     * enough time to exit the ISR and acknowledge PIE before the next timer
     * event.  The returned interval is the physically applied interval and
     * is reported to the VSP on its next step; the overrun remains visible.
     */
    scheduled = (desired > (elapsed + exit_guard_cycles)) ?
                desired : (elapsed + exit_guard_cycles);
    remaining = scheduled - elapsed;
    /*
     * Reload with the remaining ticks so the interval is referenced to ISR
     * entry (the synthetic acquisition instant), not to the end of the code.
     */
    CpuTimer0Regs.PRD.all = remaining - 1UL;
    CpuTimer0Regs.TCR.bit.TRB = 1U;
    return scheduled;
}

static void BENCH_finalizeSourceMetrics(void)
{
    if (source_metric_samples > 0UL) {
        float denominator = 3.0f * (float)source_metric_samples;
        source_fundamental_power = source_fundamental_sq_sum / denominator;
        source_noise_power = source_noise_sq_sum / denominator;
    } else {
        source_fundamental_power = 0.0f;
        source_noise_power = 0.0f;
    }
}

__interrupt void cpu_timer0_isr(void)
{
    if (run_enable != 0U) {
        signal_sample_t sample;
        float theta_error;
        float time_s;
        float metric_sample_time_s;
        Uint32 start;
        Uint32 generator_start;
        Uint32 isr_start = PROFILE_isrBegin();
        Uint16 is_vsp = BENCH_isVsp();
        Uint16 warmup_samples = (pll_id == (Uint16)PLL_ID_VSPF_SGT) ? 499U :
                                ((pll_id == (Uint16)PLL_ID_VSP_MSDFT) ? 999U : 0U);

        PROFILE_generatorResetCurrent();
        generator_start = CpuTimer1Regs.TIM.all;
        if (pmu25f_mode != 0U) {
            time_s = (float)pmu_elapsed_cycles / (float)PLL_CPU_HZ;
            PMU25F_sample(time_s, &sample);
        } else if (is_vsp != 0U) {
            time_s = (float)scenario_elapsed_cycles / (float)PLL_CPU_HZ;
            signal_state.time_s = time_s;
            SIGNAL_sample(&signal_state, &sample);
        } else {
            time_s = (float)scenario_elapsed_cycles / (float)PLL_CPU_HZ;
            signal_state.time_s = time_s;
            SIGNAL_step(&signal_state, &sample);
        }
        PROFILE_generatorAccumulate(generator_start);
        if (pll_enabled != 0U) {
            start = PROFILE_begin();
            if (pll_id == (Uint16)PLL_ID_VSPF_SGT) {
                PLL_VSPF_SGT_step(sample.va, sample.vb, sample.vc,
                                  applied_sample_time_s, &vspf_config,
                                  &vspf_state, &pll_output, &vspf_aux);
                commanded_sample_time_s = vspf_aux.ts_next_s;
                vsp_timer_saturation_count = vspf_state.saturation_count;
                vsp_timer_update_count = vspf_state.update_count;
            } else if (pll_id == (Uint16)PLL_ID_VSP_MSDFT) {
                PLL_VSP_MSDFT_step(sample.va, sample.vb, sample.vc,
                                   applied_sample_time_s, &vsp_msdft_state,
                                   &vsp_msdft_output);
                PLL_VSP_MSDFT_copyCommonOutput(&vsp_msdft_output, &pll_output);
                commanded_sample_time_s = vsp_msdft_output.ts_next_s;
                vsp_timer_saturation_count = vsp_msdft_state.timer_saturation_count;
                vsp_timer_update_count = vsp_msdft_state.timer_update_count;
            } else {
                pll_step(sample.va, sample.vb, sample.vc, &pll_state, &pll_output);
                commanded_sample_time_s = (pmu25f_mode != 0U) ?
                                          applied_sample_time_s : signal_state.sample_time_s;
            }
            PROFILE_setPeriodCycles(BENCH_periodCycles(commanded_sample_time_s));
            PROFILE_end(start);
        } else {
            pll_output.theta_hat = 0.0f;
            pll_output.omega_hat = PLL_TWO_PI_F * PLL_NOMINAL_HZ;
            pll_output.f_hat = PLL_NOMINAL_HZ;
            pll_output.vq = 0.0f;
            pll_output.lock = 0U;
            pll_output.valid = 1U;
            commanded_sample_time_s = applied_sample_time_s;
        }

        metric_sample_time_s = ((is_vsp != 0U) || (pmu25f_mode != 0U)) ?
                               applied_sample_time_s : signal_state.sample_time_s;
        theta_error = PLL_INTERNAL_wrap(sample.theta_grid - pll_output.theta_hat);
        va = sample.va; vb = sample.vb; vc = sample.vc;
        theta_grid = sample.theta_grid; theta_hat = pll_output.theta_hat;
        f_grid = sample.frequency_hz; f_hat = pll_output.f_hat;
        vq = pll_output.vq; lock = pll_output.lock;
        theta_error_deg = theta_error * 180.0f / PLL_PI_F;
        frequency_error_hz = pll_output.f_hat - sample.frequency_hz;
        if ((sample_index >= (Uint32)warmup_samples) &&
            ((!isfinite(pll_output.theta_hat)) || (!isfinite(pll_output.f_hat)) ||
             (!isfinite(pll_output.vq)))) {
            pmu_nonfinite_after_warmup++;
        }
        J_SYNC_V1_record(time_s, theta_error_deg, frequency_error_hz,
                         pll_output.vq, pll_output.valid, pll_output.lock);
        COMMON_EXTERNAL_PARK_Q_V1_record(time_s, sample.va, sample.vb,
                                         sample.vc, pll_output.theta_hat,
                                         pll_output.valid);
        METRICS_V2_record(time_s, theta_error_deg, frequency_error_hz,
                          pll_output.valid);
        CAPTURE_record(&metrics, &sample, &pll_output, theta_error, frequency_error_hz,
                       time_s, metric_sample_time_s,
                       (pmu25f_mode != 0U) ? PMU25F_EVENT_S : active_scenario->event_s,
                       (pmu25f_mode != 0U) ? PMU25F_TAIL_START_S :
                       active_scenario->event_s + 0.02f);

        if (time_s >= ((pmu25f_mode != 0U) ? PMU25F_TAIL_START_S :
                       active_scenario->event_s + 0.02f)) {
            source_fundamental_sq_sum += sample.fundamental_va * sample.fundamental_va +
                                         sample.fundamental_vb * sample.fundamental_vb +
                                         sample.fundamental_vc * sample.fundamental_vc;
            source_noise_sq_sum += sample.noise_va * sample.noise_va +
                                   sample.noise_vb * sample.noise_vb +
                                   sample.noise_vc * sample.noise_vc;
            source_metric_samples++;
        }

        if ((is_vsp != 0U) && (pmu25f_mode == 0U)) {
            generator_start = CpuTimer1Regs.TIM.all;
            SIGNAL_advance(&signal_state, commanded_sample_time_s,
                           sample.frequency_hz);
            PROFILE_generatorAccumulate(generator_start);
            sample_time_applied_us = applied_sample_time_s * 1.0e6f;
            sample_time_commanded_us = commanded_sample_time_s * 1.0e6f;
        }
        PROFILE_generatorCommit();
        if (pmu25f_mode != 0U) {
            if ((is_vsp == 0U) && (pmu_elapsed_cycles < PMU25F_END_CYCLES)) {
                pmu_elapsed_cycles += BENCH_periodCycles(applied_sample_time_s);
            }
            sample_index++;
        } else {
            if (scenario_elapsed_cycles < SCENARIO_END_CYCLES) {
                scenario_elapsed_cycles += BENCH_periodCycles(metric_sample_time_s);
            }
            sample_index = signal_state.sample_index;
        }

        if ((trace_decimation > 0UL) && ((sample_index % trace_decimation) == 0UL)) trace_pending = 1U;
        if (((pmu25f_mode != 0U) &&
             (pmu_elapsed_cycles >= PMU25F_END_CYCLES)) ||
            ((pmu25f_mode == 0U) &&
             (scenario_elapsed_cycles >= SCENARIO_END_CYCLES))) {
            run_enable = 0U;
            run_finished = 1U;
            GpioDataRegs.GPATOGGLE.bit.GPIO31 = 1U;
        }
        PROFILE_isrEnd(isr_start);
        if ((is_vsp != 0U) && (run_enable != 0U)) {
            Uint32 scheduled_cycles = BENCH_scheduleVsp(commanded_sample_time_s,
                                                        isr_start);
            if ((pmu25f_mode != 0U) &&
                (external_vq_instrumented_mode != 0U)) {
                applied_sample_time_s = commanded_sample_time_s;
                pmu_elapsed_cycles += BENCH_periodCycles(applied_sample_time_s);
            } else {
                applied_sample_time_s = (float)scheduled_cycles /
                                        (float)PLL_CPU_HZ;
                if (pmu25f_mode != 0U) pmu_elapsed_cycles += scheduled_cycles;
            }
        }
    }
    PieCtrlRegs.PIEACK.all = PIEACK_GROUP1;
}
