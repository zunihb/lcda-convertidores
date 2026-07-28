#include "common_external_park_q_v1.h"
#include <float.h>
#include <math.h>

#define VQ_TAIL_START_S 5.4f
#define VQ_TAIL_END_S   7.4f
#define TWO_THIRDS_F    0.6666666666666667f
#define SQRT3_OVER_3_F  0.5773502691896258f

#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(external_vq_tail_rms_pu, "COMMON_VQ_DATA")
#pragma DATA_SECTION(external_vq_valid_coverage, "COMMON_VQ_DATA")
#pragma DATA_SECTION(external_vq_admissible, "COMMON_VQ_DATA")
#pragma DATA_SECTION(external_vq_tail_interval_count, "COMMON_VQ_DATA")
#pragma DATA_SECTION(external_vq_nonfinite_count, "COMMON_VQ_DATA")
#pragma DATA_SECTION(vq_energy, "COMMON_VQ_DATA")
#pragma DATA_SECTION(covered_time, "COMMON_VQ_DATA")
#pragma DATA_SECTION(observed_time, "COMMON_VQ_DATA")
#pragma DATA_SECTION(previous_time, "COMMON_VQ_DATA")
#pragma DATA_SECTION(previous_vq, "COMMON_VQ_DATA")
#pragma DATA_SECTION(previous_valid, "COMMON_VQ_DATA")
#pragma DATA_SECTION(have_previous, "COMMON_VQ_DATA")
#endif

volatile float external_vq_tail_rms_pu = 0.0f;
volatile float external_vq_valid_coverage = 0.0f;
volatile Uint16 external_vq_admissible = 0U;
volatile Uint32 external_vq_tail_interval_count = 0UL;
volatile Uint32 external_vq_nonfinite_count = 0UL;

static float vq_energy;
static float covered_time;
static float observed_time;
static float previous_time;
static float previous_vq;
static Uint16 previous_valid;
static Uint16 have_previous;

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(VQ_finite, "PMU_CODE")
#pragma CODE_SECTION(COMMON_EXTERNAL_PARK_Q_V1_reset, "PMU_CODE")
#pragma CODE_SECTION(COMMON_EXTERNAL_PARK_Q_V1_record, "PMU_CODE")
#pragma CODE_SECTION(COMMON_EXTERNAL_PARK_Q_V1_finalize, "PMU_CODE")
#endif

static Uint16 VQ_finite(float x)
{
    return ((x == x) && (x <= FLT_MAX) && (x >= -FLT_MAX)) ? 1U : 0U;
}

void COMMON_EXTERNAL_PARK_Q_V1_reset(void)
{
    vq_energy = 0.0f;
    covered_time = 0.0f;
    observed_time = 0.0f;
    previous_time = 0.0f;
    previous_vq = 0.0f;
    previous_valid = 0U;
    have_previous = 0U;
    external_vq_tail_rms_pu = 0.0f;
    external_vq_valid_coverage = 0.0f;
    external_vq_admissible = 0U;
    external_vq_tail_interval_count = 0UL;
    external_vq_nonfinite_count = 0UL;
}

void COMMON_EXTERNAL_PARK_Q_V1_record(float time_s,
                                     float va_pu, float vb_pu, float vc_pu,
                                     float theta_hat, Uint16 valid)
{
    float vq = 0.0f;
    Uint16 finite_inputs;
    Uint16 current_valid;

    if ((time_s < VQ_TAIL_START_S) || (time_s > VQ_TAIL_END_S)) return;

    finite_inputs = (VQ_finite(va_pu) && VQ_finite(vb_pu) &&
                     VQ_finite(vc_pu) && VQ_finite(theta_hat)) ? 1U : 0U;
    if (finite_inputs != 0U) {
        float v_alpha = TWO_THIRDS_F *
                        (va_pu - 0.5f * vb_pu - 0.5f * vc_pu);
        float v_beta = SQRT3_OVER_3_F * (vb_pu - vc_pu);
        vq = -sinf(theta_hat) * v_alpha + cosf(theta_hat) * v_beta;
    }
    current_valid = ((valid != 0U) && (finite_inputs != 0U) &&
                     (VQ_finite(vq) != 0U)) ? 1U : 0U;
    if (current_valid == 0U) external_vq_nonfinite_count++;

    if (have_previous != 0U) {
        float dt = time_s - previous_time;
        if (dt > 0.0f) {
            observed_time += dt;
            if ((previous_valid != 0U) && (current_valid != 0U)) {
                vq_energy += 0.5f * dt *
                             (previous_vq * previous_vq + vq * vq);
                covered_time += dt;
                external_vq_tail_interval_count++;
            }
        }
    }
    previous_time = time_s;
    previous_vq = vq;
    previous_valid = current_valid;
    have_previous = 1U;
}

void COMMON_EXTERNAL_PARK_Q_V1_finalize(void)
{
    if (observed_time > 0.0f) {
        external_vq_valid_coverage = covered_time / observed_time;
    }
    if ((covered_time > 0.0f) &&
        (external_vq_valid_coverage >= 0.999f) &&
        (external_vq_tail_interval_count > 0UL)) {
        external_vq_tail_rms_pu = sqrtf(vq_energy / covered_time);
        external_vq_admissible = VQ_finite(external_vq_tail_rms_pu);
    } else {
        external_vq_tail_rms_pu = NAN;
        external_vq_admissible = 0U;
    }
}
