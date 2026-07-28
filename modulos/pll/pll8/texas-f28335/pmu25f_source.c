#include "pmu25f_source.h"
#include "pmu25f_coeffs.h"
#include "pll_config.h"
#include <math.h>

enum {
    PMU25F_MAG_A = 0,
    PMU25F_MAG_B = 1,
    PMU25F_MAG_C = 2,
    PMU25F_PHASE_A = 3,
    PMU25F_PHASE_B = 4,
    PMU25F_PHASE_C = 5,
    PMU25F_PHASE_POS = 6
};

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(PMU25F_eval, "PMU_CODE")
#pragma CODE_SECTION(PMU25F_derivative, "PMU_CODE")
#pragma CODE_SECTION(PMU25F_sample, "PMU_CODE")
#endif

static float PMU25F_eval(Uint16 interval, Uint16 channel, float tau)
{
    const float *c = pmu25f_coeffs[interval][channel];
    return ((c[0] * tau + c[1]) * tau + c[2]) * tau + c[3];
}

static float PMU25F_derivative(Uint16 interval, Uint16 channel, float tau)
{
    const float *c = pmu25f_coeffs[interval][channel];
    return (3.0f * c[0] * tau + 2.0f * c[1]) * tau + c[2];
}

void PMU25F_sample(float time_s, signal_sample_t *sample)
{
    Uint16 interval;
    float local_time;
    float ma, mb, mc;
    float pa, pb, pc, pp;

    if (time_s < 0.0f) time_s = 0.0f;
    if (time_s > PMU25F_DURATION_S) time_s = PMU25F_DURATION_S;
    interval = (Uint16)(time_s / PMU25F_NATIVE_DT_S);
    if (interval >= PMU25F_INTERVAL_COUNT) interval = PMU25F_INTERVAL_COUNT - 1U;
    local_time = time_s - (float)interval * PMU25F_NATIVE_DT_S;

    ma = PMU25F_eval(interval, PMU25F_MAG_A, local_time);
    mb = PMU25F_eval(interval, PMU25F_MAG_B, local_time);
    mc = PMU25F_eval(interval, PMU25F_MAG_C, local_time);
    pa = PMU25F_eval(interval, PMU25F_PHASE_A, local_time);
    pb = PMU25F_eval(interval, PMU25F_PHASE_B, local_time);
    pc = PMU25F_eval(interval, PMU25F_PHASE_C, local_time);
    pp = PMU25F_eval(interval, PMU25F_PHASE_POS, local_time);

    /* ADC-side per-unit interface: sqrt(2)*Vrms / (sqrt(2)*220 Vrms). */
    sample->va = (ma / PMU25F_PHASE_BASE_VRMS) * cosf(pa);
    sample->vb = (mb / PMU25F_PHASE_BASE_VRMS) * cosf(pb);
    sample->vc = (mc / PMU25F_PHASE_BASE_VRMS) * cosf(pc);
    sample->theta_grid = pp;
    sample->frequency_hz = PMU25F_derivative(interval, PMU25F_PHASE_POS,
                                               local_time) / PLL_TWO_PI_F;
    sample->fundamental_va = sample->va;
    sample->fundamental_vb = sample->vb;
    sample->fundamental_vc = sample->vc;
    sample->noise_va = 0.0f;
    sample->noise_vb = 0.0f;
    sample->noise_vc = 0.0f;
}
