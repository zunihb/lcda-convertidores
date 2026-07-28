#include "j_sync_v1.h"
#include <float.h>
#include <math.h>

#define J_TAIL_START_S 5.4f
#define J_WINDOW_END_S 7.4f

volatile float j_theta_tail_rms_deg = 0.0f;
volatile float j_freq_tail_rms_hz = 0.0f;
volatile float j_vq_tail_rms = 0.0f;
volatile float j_valid_coverage = 0.0f;
volatile Uint16 j_lock_ok = 0U;
volatile Uint16 G_sync = 0U;
volatile float J_sync_v1_diagnostic = 0.0f;
volatile float J_sync_v1 = 0.0f;
volatile Uint32 j_tail_interval_count = 0UL;

static float theta_energy;
static float freq_energy;
static float vq_energy;
static float covered_time;
static float observed_time;
static float previous_time;
static float previous_theta;
static float previous_freq;
static float previous_vq;
static Uint16 previous_valid;
static Uint16 have_previous;
static Uint16 all_locked;
static Uint16 finite_ok;

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(J_finite, "PMU_CODE")
#pragma CODE_SECTION(J_SYNC_V1_reset, "PMU_CODE")
#pragma CODE_SECTION(J_SYNC_V1_record, "PMU_CODE")
#pragma CODE_SECTION(J_SYNC_V1_finalize, "PMU_CODE")
#endif

static Uint16 J_finite(float x)
{
    return ((x == x) && (x <= FLT_MAX) && (x >= -FLT_MAX)) ? 1U : 0U;
}

void J_SYNC_V1_reset(void)
{
    theta_energy = 0.0f;
    freq_energy = 0.0f;
    vq_energy = 0.0f;
    covered_time = 0.0f;
    observed_time = 0.0f;
    previous_time = 0.0f;
    previous_theta = 0.0f;
    previous_freq = 0.0f;
    previous_vq = 0.0f;
    previous_valid = 0U;
    have_previous = 0U;
    all_locked = 1U;
    finite_ok = 1U;
    j_theta_tail_rms_deg = 0.0f;
    j_freq_tail_rms_hz = 0.0f;
    j_vq_tail_rms = 0.0f;
    j_valid_coverage = 0.0f;
    j_lock_ok = 0U;
    G_sync = 0U;
    J_sync_v1_diagnostic = 0.0f;
    J_sync_v1 = 0.0f;
    j_tail_interval_count = 0UL;
}

void J_SYNC_V1_record(float time_s, float theta_error_deg,
                      float frequency_error_hz, float vq,
                      Uint16 valid, Uint16 lock)
{
    Uint16 finite;
    if ((time_s < J_TAIL_START_S) || (time_s > J_WINDOW_END_S)) return;
    finite = (J_finite(theta_error_deg) && J_finite(frequency_error_hz) &&
              J_finite(vq)) ? 1U : 0U;
    if (finite == 0U) finite_ok = 0U;
    if ((valid == 0U) || (lock == 0U)) all_locked = 0U;

    if (have_previous != 0U) {
        float dt = time_s - previous_time;
        if (dt > 0.0f) {
            observed_time += dt;
            if ((previous_valid != 0U) && (valid != 0U) && (finite != 0U)) {
                theta_energy += 0.5f * dt *
                    (previous_theta * previous_theta + theta_error_deg * theta_error_deg);
                freq_energy += 0.5f * dt *
                    (previous_freq * previous_freq + frequency_error_hz * frequency_error_hz);
                vq_energy += 0.5f * dt *
                    (previous_vq * previous_vq + vq * vq);
                covered_time += dt;
                j_tail_interval_count++;
            }
        }
    }
    previous_time = time_s;
    previous_theta = theta_error_deg;
    previous_freq = frequency_error_hz;
    previous_vq = vq;
    previous_valid = (valid != 0U && finite != 0U) ? 1U : 0U;
    have_previous = 1U;
}

void J_SYNC_V1_finalize(void)
{
    Uint16 diagnostic_ok = 0U;
    if (covered_time > 0.0f) {
        j_theta_tail_rms_deg = sqrtf(theta_energy / covered_time);
        j_freq_tail_rms_hz = sqrtf(freq_energy / covered_time);
        j_vq_tail_rms = sqrtf(vq_energy / covered_time);
        diagnostic_ok = J_finite(j_theta_tail_rms_deg) &&
                        J_finite(j_freq_tail_rms_hz) && J_finite(j_vq_tail_rms);
    }
    if (observed_time > 0.0f) j_valid_coverage = covered_time / observed_time;
    j_lock_ok = all_locked;
    if (diagnostic_ok != 0U) {
        J_sync_v1_diagnostic = 0.30f * j_theta_tail_rms_deg / 8.0f +
                               0.70f * j_freq_tail_rms_hz / 0.20f;
    } else {
        J_sync_v1_diagnostic = NAN;
    }
    G_sync = ((diagnostic_ok != 0U) && (finite_ok != 0U) &&
              (j_valid_coverage >= 0.999f) && (all_locked != 0U) &&
              (j_tail_interval_count > 0UL)) ? 1U : 0U;
    J_sync_v1 = (G_sync != 0U) ? J_sync_v1_diagnostic : NAN;
}
