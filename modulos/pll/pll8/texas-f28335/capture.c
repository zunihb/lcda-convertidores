#include "capture.h"
#include "pll_internal.h"
#include <math.h>
#include <string.h>

#if defined(__TI_COMPILER_VERSION__)
#pragma CODE_SECTION(CAPTURE_reset, "TRANSIENT_CODE")
#pragma CODE_SECTION(CAPTURE_record, "TRANSIENT_CODE")
#pragma CODE_SECTION(CAPTURE_finalize, "TRANSIENT_CODE")
#pragma DATA_SECTION(metric_theta_peak_200_deg, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_peak_200_time_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_peak_full_deg, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_peak_full_time_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_peak_200_hz, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_peak_200_time_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_peak_full_hz, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_peak_full_time_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_iae_200_deg_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_ise_200_deg2_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_iae_200_hz_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_ise_200_hz2_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_iae_full_deg_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_theta_ise_full_deg2_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_iae_full_hz_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_frequency_ise_full_hz2_s, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_ba_theta_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_ba_frequency_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_ba_joint_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_bp_theta_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_bp_frequency_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_settle_bp_joint_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_external_lock_loss_count, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_external_unlock_total_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_external_unlock_max_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_first_loss_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_relock_from_event_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_relock_from_loss_ms, "TRANSIENT_DATA")
#pragma DATA_SECTION(metric_cycle_slip_count, "TRANSIENT_DATA")
#endif

volatile float capture_va[PLL_CAPTURE_SIZE];
volatile float capture_vb[PLL_CAPTURE_SIZE];
volatile float capture_vc[PLL_CAPTURE_SIZE];
volatile float capture_theta_grid[PLL_CAPTURE_SIZE];
volatile float capture_theta_hat[PLL_CAPTURE_SIZE];
volatile float capture_f_grid[PLL_CAPTURE_SIZE];
volatile float capture_f_hat[PLL_CAPTURE_SIZE];
volatile float capture_vq[PLL_CAPTURE_SIZE];
volatile float capture_theta_error[PLL_CAPTURE_SIZE];
volatile float capture_frequency_error[PLL_CAPTURE_SIZE];
volatile Uint16 capture_index = 0U;
volatile Uint16 capture_decimation = 20U;
static Uint16 capture_skip = 0U;

volatile float metric_theta_rms_deg = 0.0f;
volatile float metric_theta_max_deg = 0.0f;
volatile float metric_frequency_rms_hz = 0.0f;
volatile float metric_frequency_max_hz = 0.0f;
volatile float metric_vq_rms = 0.0f;
volatile float metric_recovery_ms = -1.0f;
volatile Uint32 metric_invalid_count = 0UL;
volatile Uint32 metric_unlock_count = 0UL;
volatile Uint32 metric_unlock_after_eval_count = 0UL;
volatile Uint32 metric_phase_discontinuities = 0UL;
volatile float metric_sample_time_min_us = 0.0f;
volatile float metric_sample_time_mean_us = 0.0f;
volatile float metric_sample_time_max_us = 0.0f;
volatile float metric_sample_time_delta_max_us = 0.0f;
volatile float metric_theta_peak_200_deg = 0.0f;
volatile float metric_theta_peak_200_time_ms = -1.0f;
volatile float metric_theta_peak_full_deg = 0.0f;
volatile float metric_theta_peak_full_time_ms = -1.0f;
volatile float metric_frequency_peak_200_hz = 0.0f;
volatile float metric_frequency_peak_200_time_ms = -1.0f;
volatile float metric_frequency_peak_full_hz = 0.0f;
volatile float metric_frequency_peak_full_time_ms = -1.0f;
volatile float metric_theta_iae_200_deg_s = 0.0f;
volatile float metric_theta_ise_200_deg2_s = 0.0f;
volatile float metric_frequency_iae_200_hz_s = 0.0f;
volatile float metric_frequency_ise_200_hz2_s = 0.0f;
volatile float metric_theta_iae_full_deg_s = 0.0f;
volatile float metric_theta_ise_full_deg2_s = 0.0f;
volatile float metric_frequency_iae_full_hz_s = 0.0f;
volatile float metric_frequency_ise_full_hz2_s = 0.0f;
volatile float metric_settle_ba_theta_ms = -1.0f;
volatile float metric_settle_ba_frequency_ms = -1.0f;
volatile float metric_settle_ba_joint_ms = -1.0f;
volatile float metric_settle_bp_theta_ms = -1.0f;
volatile float metric_settle_bp_frequency_ms = -1.0f;
volatile float metric_settle_bp_joint_ms = -1.0f;
volatile Uint32 metric_external_lock_loss_count = 0UL;
volatile float metric_external_unlock_total_ms = 0.0f;
volatile float metric_external_unlock_max_ms = 0.0f;
volatile float metric_first_loss_ms = -1.0f;
volatile float metric_relock_from_event_ms = -1.0f;
volatile float metric_relock_from_loss_ms = -1.0f;
volatile Uint32 metric_cycle_slip_count = 0UL;

#define RAD_TO_DEG_F (180.0f / PLL_PI_F)

static float settling_time_s(float last_bad_s, Uint16 final_ok,
                             float event_s, float sample_time_s)
{
    float value;
    if (final_ok == 0U) return -1.0f;
    if (last_bad_s < event_s) return 0.0f;
    value = last_bad_s + sample_time_s - event_s;
    return (value > 0.0f) ? value : 0.0f;
}

static float seconds_to_ms_or_missing(float value_s)
{
    return (value_s < 0.0f) ? -1.0f : 1000.0f * value_s;
}

static void close_bad_segment(bench_metrics_t *metrics, float segment_end_s,
                              float event_s)
{
    float duration;
    if (metrics->bad_segment_start_s < event_s) return;
    duration = segment_end_s - metrics->bad_segment_start_s;
    if (duration >= 0.020f) {
        metrics->external_lock_loss_count++;
        metrics->unlock_total_s += duration;
        if (duration > metrics->unlock_max_s) metrics->unlock_max_s = duration;
        if (metrics->loss_seen == 0U) {
            metrics->loss_seen = 1U;
            metrics->first_loss_s = metrics->bad_segment_start_s - event_s;
            metrics->first_loss_start_s = metrics->bad_segment_start_s;
        }
    }
    metrics->bad_segment_start_s = -1.0f;
    metrics->bad_segment_duration_s = 0.0f;
}

void CAPTURE_reset(bench_metrics_t *metrics)
{
    memset(metrics, 0, sizeof(*metrics));
    metrics->recovery_time_s = -1.0f;
    metrics->recovery_candidate_s = -1.0f;
    metrics->sample_time_min_s = 1.0e30f;
    metrics->theta_peak_200_time_s = -1.0f;
    metrics->theta_peak_full_time_s = -1.0f;
    metrics->frequency_peak_200_time_s = -1.0f;
    metrics->frequency_peak_full_time_s = -1.0f;
    metrics->last_bad_ba_theta_s = -1.0f;
    metrics->last_bad_ba_frequency_s = -1.0f;
    metrics->last_bad_ba_joint_s = -1.0f;
    metrics->last_bad_bp_theta_s = -1.0f;
    metrics->last_bad_bp_frequency_s = -1.0f;
    metrics->last_bad_bp_joint_s = -1.0f;
    metrics->bad_segment_start_s = -1.0f;
    metrics->first_loss_s = -1.0f;
    metrics->first_loss_start_s = -1.0f;
    metrics->good_candidate_s = -1.0f;
    metrics->relock_from_event_s = -1.0f;
    metrics->relock_from_loss_s = -1.0f;
    metrics->event_s = -1.0f;
    metrics->previous_post_time_s = -1.0f;
    capture_index = 0U;
    capture_skip = 0U;
    metric_theta_rms_deg = 0.0f;
    metric_theta_max_deg = 0.0f;
    metric_frequency_rms_hz = 0.0f;
    metric_frequency_max_hz = 0.0f;
    metric_vq_rms = 0.0f;
    metric_recovery_ms = -1.0f;
    metric_invalid_count = 0UL;
    metric_unlock_count = 0UL;
    metric_unlock_after_eval_count = 0UL;
    metric_phase_discontinuities = 0UL;
    metric_sample_time_min_us = 0.0f;
    metric_sample_time_mean_us = 0.0f;
    metric_sample_time_max_us = 0.0f;
    metric_sample_time_delta_max_us = 0.0f;
    metric_theta_peak_200_deg = 0.0f;
    metric_theta_peak_200_time_ms = -1.0f;
    metric_theta_peak_full_deg = 0.0f;
    metric_theta_peak_full_time_ms = -1.0f;
    metric_frequency_peak_200_hz = 0.0f;
    metric_frequency_peak_200_time_ms = -1.0f;
    metric_frequency_peak_full_hz = 0.0f;
    metric_frequency_peak_full_time_ms = -1.0f;
    metric_theta_iae_200_deg_s = 0.0f;
    metric_theta_ise_200_deg2_s = 0.0f;
    metric_frequency_iae_200_hz_s = 0.0f;
    metric_frequency_ise_200_hz2_s = 0.0f;
    metric_theta_iae_full_deg_s = 0.0f;
    metric_theta_ise_full_deg2_s = 0.0f;
    metric_frequency_iae_full_hz_s = 0.0f;
    metric_frequency_ise_full_hz2_s = 0.0f;
    metric_settle_ba_theta_ms = -1.0f;
    metric_settle_ba_frequency_ms = -1.0f;
    metric_settle_ba_joint_ms = -1.0f;
    metric_settle_bp_theta_ms = -1.0f;
    metric_settle_bp_frequency_ms = -1.0f;
    metric_settle_bp_joint_ms = -1.0f;
    metric_external_lock_loss_count = 0UL;
    metric_external_unlock_total_ms = 0.0f;
    metric_external_unlock_max_ms = 0.0f;
    metric_first_loss_ms = -1.0f;
    metric_relock_from_event_ms = -1.0f;
    metric_relock_from_loss_ms = -1.0f;
    metric_cycle_slip_count = 0UL;
}

void CAPTURE_record(bench_metrics_t *metrics, const signal_sample_t *sample,
                    const pll_output_t *output, float theta_error, float frequency_error,
                    float time_s, float sample_time_s, float event_s, float eval_start_s)
{
    float theta_abs = fabsf(theta_error);
    float frequency_abs = fabsf(frequency_error);
    float theta_deg = theta_error * RAD_TO_DEG_F;
    float theta_abs_deg = fabsf(theta_deg);
    float sample_time_delta = fabsf(sample_time_s - metrics->previous_sample_time_s);
    Uint16 valid = output->valid;
    Uint16 ba_theta_ok;
    Uint16 ba_frequency_ok;
    Uint16 ba_joint_ok;
    Uint16 bp_theta_ok;
    Uint16 bp_frequency_ok;
    Uint16 bp_joint_ok;
    metrics->sample_time_sum_s += sample_time_s;
    metrics->sample_time_count++;
    if (sample_time_s < metrics->sample_time_min_s) metrics->sample_time_min_s = sample_time_s;
    if (sample_time_s > metrics->sample_time_max_s) metrics->sample_time_max_s = sample_time_s;
    if ((metrics->previous_sample_time_s > 0.0f) &&
        (sample_time_delta > metrics->sample_time_delta_max_s)) {
        metrics->sample_time_delta_max_s = sample_time_delta;
    }
    metrics->previous_sample_time_s = sample_time_s;
    if (capture_skip == 0U) {
        Uint16 i = capture_index;
        capture_va[i] = sample->va;
        capture_vb[i] = sample->vb;
        capture_vc[i] = sample->vc;
        capture_theta_grid[i] = sample->theta_grid;
        capture_theta_hat[i] = output->theta_hat;
        capture_f_grid[i] = sample->frequency_hz;
        capture_f_hat[i] = output->f_hat;
        capture_vq[i] = output->vq;
        capture_theta_error[i] = theta_error * 180.0f / PLL_PI_F;
        capture_frequency_error[i] = frequency_error;
        capture_index = (Uint16)((i + 1U) & (PLL_CAPTURE_SIZE - 1U));
        capture_skip = (capture_decimation > 0U) ? (Uint16)(capture_decimation - 1U) : 0U;
    } else {
        capture_skip--;
    }

    if (output->valid == 0U) metrics->invalid_count++;
    if (output->lock == 0U) metrics->unlock_count++;
    if (metrics->previous_valid != 0U) {
        float actual_step = PLL_INTERNAL_wrap(output->theta_hat - metrics->previous_theta);
        float expected_step = metrics->previous_omega * sample_time_s;
        if (fabsf(actual_step - expected_step) > 0.05f) metrics->phase_discontinuities++;
    }
    metrics->previous_theta = output->theta_hat;
    metrics->previous_omega = output->omega_hat;
    metrics->previous_valid = output->valid;

    if ((time_s >= event_s) && (metrics->previous_theta_error_valid != 0U)) {
        float raw_delta = theta_error - metrics->previous_theta_error;
        if (fabsf(raw_delta) > PLL_PI_F) metrics->cycle_slip_count++;
    }
    metrics->previous_theta_error = theta_error;
    metrics->previous_theta_error_valid = valid;
    metrics->final_time_s = time_s;
    metrics->final_sample_time_s = sample_time_s;
    metrics->event_s = event_s;

    if (time_s >= event_s) {
        float rel_s = time_s - event_s;
        ba_theta_ok = (valid != 0U) && (theta_abs_deg <= 8.0f);
        ba_frequency_ok = (valid != 0U) && (frequency_abs <= 0.20f);
        ba_joint_ok = ba_theta_ok && ba_frequency_ok;
        bp_theta_ok = (valid != 0U) && (theta_abs_deg <= 1.0f);
        bp_frequency_ok = (valid != 0U) && (frequency_abs <= 0.05f);
        bp_joint_ok = bp_theta_ok && bp_frequency_ok;

        if (metrics->previous_post_available != 0U) {
            float dt_s = time_s - metrics->previous_post_time_s;
            if (dt_s > 0.0f) {
                float previous_theta_abs_deg = fabsf(metrics->previous_post_theta_deg);
                float previous_frequency_abs = fabsf(metrics->previous_post_frequency_hz);
                metrics->theta_iae_full_deg_s += 0.5f *
                    (previous_theta_abs_deg + theta_abs_deg) * dt_s;
                metrics->theta_ise_full_deg2_s += 0.5f *
                    (metrics->previous_post_theta_deg * metrics->previous_post_theta_deg +
                     theta_deg * theta_deg) * dt_s;
                metrics->frequency_iae_full_hz_s += 0.5f *
                    (previous_frequency_abs + frequency_abs) * dt_s;
                metrics->frequency_ise_full_hz2_s += 0.5f *
                    (metrics->previous_post_frequency_hz * metrics->previous_post_frequency_hz +
                     frequency_error * frequency_error) * dt_s;
                if (metrics->previous_post_time_s < event_s + 0.200f) {
                    float fast_end_s = (time_s < event_s + 0.200f) ?
                                       time_s : event_s + 0.200f;
                    float fast_dt_s = fast_end_s - metrics->previous_post_time_s;
                    float alpha = fast_dt_s / dt_s;
                    float theta_end_deg = metrics->previous_post_theta_deg + alpha *
                        (theta_deg - metrics->previous_post_theta_deg);
                    float frequency_end_hz = metrics->previous_post_frequency_hz + alpha *
                        (frequency_error - metrics->previous_post_frequency_hz);
                    metrics->theta_iae_200_deg_s += 0.5f *
                        (previous_theta_abs_deg + fabsf(theta_end_deg)) * fast_dt_s;
                    metrics->theta_ise_200_deg2_s += 0.5f *
                        (metrics->previous_post_theta_deg * metrics->previous_post_theta_deg +
                         theta_end_deg * theta_end_deg) * fast_dt_s;
                    metrics->frequency_iae_200_hz_s += 0.5f *
                        (previous_frequency_abs + fabsf(frequency_end_hz)) * fast_dt_s;
                    metrics->frequency_ise_200_hz2_s += 0.5f *
                        (metrics->previous_post_frequency_hz * metrics->previous_post_frequency_hz +
                         frequency_end_hz * frequency_end_hz) * fast_dt_s;
                }
            }
        }
        metrics->previous_post_time_s = time_s;
        metrics->previous_post_theta_deg = theta_deg;
        metrics->previous_post_frequency_hz = frequency_error;
        metrics->previous_post_available = 1U;

        if ((metrics->theta_peak_full_time_s < 0.0f) ||
            (theta_abs > metrics->theta_peak_full)) {
            metrics->theta_peak_full = theta_abs;
            metrics->theta_peak_full_time_s = rel_s;
        }
        if ((metrics->frequency_peak_full_time_s < 0.0f) ||
            (frequency_abs > metrics->frequency_peak_full)) {
            metrics->frequency_peak_full = frequency_abs;
            metrics->frequency_peak_full_time_s = rel_s;
        }
        if (rel_s <= 0.2000001f) {
            if ((metrics->theta_peak_200_time_s < 0.0f) ||
                (theta_abs > metrics->theta_peak_200)) {
                metrics->theta_peak_200 = theta_abs;
                metrics->theta_peak_200_time_s = rel_s;
            }
            if ((metrics->frequency_peak_200_time_s < 0.0f) ||
                (frequency_abs > metrics->frequency_peak_200)) {
                metrics->frequency_peak_200 = frequency_abs;
                metrics->frequency_peak_200_time_s = rel_s;
            }
        }

        if (ba_theta_ok == 0U) metrics->last_bad_ba_theta_s = time_s;
        if (ba_frequency_ok == 0U) metrics->last_bad_ba_frequency_s = time_s;
        if (ba_joint_ok == 0U) metrics->last_bad_ba_joint_s = time_s;
        if (bp_theta_ok == 0U) metrics->last_bad_bp_theta_s = time_s;
        if (bp_frequency_ok == 0U) metrics->last_bad_bp_frequency_s = time_s;
        if (bp_joint_ok == 0U) metrics->last_bad_bp_joint_s = time_s;
        metrics->final_ba_theta_ok = ba_theta_ok;
        metrics->final_ba_frequency_ok = ba_frequency_ok;
        metrics->final_ba_joint_ok = ba_joint_ok;
        metrics->final_bp_theta_ok = bp_theta_ok;
        metrics->final_bp_frequency_ok = bp_frequency_ok;
        metrics->final_bp_joint_ok = bp_joint_ok;

        if (ba_joint_ok == 0U) {
            if (metrics->bad_segment_start_s < event_s) {
                metrics->bad_segment_start_s = time_s;
                metrics->bad_segment_duration_s = 0.0f;
            }
            metrics->bad_segment_duration_s += sample_time_s;
            metrics->good_hold_s = 0.0f;
            metrics->good_candidate_s = -1.0f;
        } else {
            if (metrics->bad_segment_start_s >= event_s) {
                close_bad_segment(metrics, time_s, event_s);
            }
            if ((metrics->loss_seen != 0U) && (metrics->relock_found == 0U)) {
                if (metrics->good_hold_s <= 0.0f) metrics->good_candidate_s = time_s;
                metrics->good_hold_s += sample_time_s;
                if (metrics->good_hold_s >= 0.040f) {
                    metrics->relock_found = 1U;
                    metrics->relock_from_event_s = metrics->good_candidate_s - event_s;
                    metrics->relock_from_loss_s = metrics->good_candidate_s -
                                                  metrics->first_loss_start_s;
                }
            }
        }
    }

    if (time_s >= eval_start_s) {
        if (output->lock == 0U) metrics->unlock_after_eval_count++;
        metrics->count++;
        metrics->weight_sum_s += sample_time_s;
        metrics->theta_sq_sum += theta_error * theta_error * sample_time_s;
        metrics->frequency_sq_sum += frequency_error * frequency_error * sample_time_s;
        metrics->vq_sq_sum += output->vq * output->vq * sample_time_s;
        if (theta_abs > metrics->theta_max) metrics->theta_max = theta_abs;
        if (frequency_abs > metrics->frequency_max) metrics->frequency_max = frequency_abs;
    }

    if ((time_s >= event_s) && (metrics->recovery_found == 0U)) {
        if ((theta_abs < 10.0f * PLL_PI_F / 180.0f) && (frequency_abs < 0.2f) && output->valid) {
            if (metrics->recovery_hold_s <= 0.0f) {
                metrics->recovery_candidate_s = time_s;
            }
            metrics->recovery_hold_s += sample_time_s;
            if (metrics->recovery_hold_s >= (1.0f / PLL_NOMINAL_HZ)) {
                metrics->recovery_found = 1U;
                metrics->recovery_time_s = metrics->recovery_candidate_s - event_s;
            }
        } else {
            metrics->recovery_hold_s = 0.0f;
            metrics->recovery_candidate_s = -1.0f;
        }
    }
}

void CAPTURE_finalize(const bench_metrics_t *metrics)
{
    bench_metrics_t *mutable_metrics = (bench_metrics_t *)metrics;
    float event_s = metrics->event_s;
    if (mutable_metrics->bad_segment_start_s >= event_s) {
        close_bad_segment(mutable_metrics,
                          mutable_metrics->final_time_s + mutable_metrics->final_sample_time_s,
                          event_s);
    }
    if (metrics->weight_sum_s > 0.0f) {
        float inv = 1.0f / metrics->weight_sum_s;
        metric_theta_rms_deg = sqrtf(metrics->theta_sq_sum * inv) * 180.0f / PLL_PI_F;
        metric_frequency_rms_hz = sqrtf(metrics->frequency_sq_sum * inv);
        metric_vq_rms = sqrtf(metrics->vq_sq_sum * inv);
    }
    metric_theta_max_deg = metrics->theta_max * 180.0f / PLL_PI_F;
    metric_frequency_max_hz = metrics->frequency_max;
    metric_recovery_ms = 1000.0f * metrics->recovery_time_s;
    metric_invalid_count = metrics->invalid_count;
    metric_unlock_count = metrics->unlock_count;
    metric_unlock_after_eval_count = metrics->unlock_after_eval_count;
    metric_phase_discontinuities = metrics->phase_discontinuities;
    if (metrics->sample_time_count > 0UL) {
        metric_sample_time_mean_us =
            1.0e6f * metrics->sample_time_sum_s / (float)metrics->sample_time_count;
    }
    metric_sample_time_min_us = 1.0e6f * metrics->sample_time_min_s;
    metric_sample_time_max_us = 1.0e6f * metrics->sample_time_max_s;
    metric_sample_time_delta_max_us = 1.0e6f * metrics->sample_time_delta_max_s;
    metric_theta_peak_200_deg = metrics->theta_peak_200 * RAD_TO_DEG_F;
    metric_theta_peak_200_time_ms = 1000.0f * metrics->theta_peak_200_time_s;
    metric_theta_peak_full_deg = metrics->theta_peak_full * RAD_TO_DEG_F;
    metric_theta_peak_full_time_ms = 1000.0f * metrics->theta_peak_full_time_s;
    metric_frequency_peak_200_hz = metrics->frequency_peak_200;
    metric_frequency_peak_200_time_ms = 1000.0f * metrics->frequency_peak_200_time_s;
    metric_frequency_peak_full_hz = metrics->frequency_peak_full;
    metric_frequency_peak_full_time_ms = 1000.0f * metrics->frequency_peak_full_time_s;
    metric_theta_iae_200_deg_s = metrics->theta_iae_200_deg_s;
    metric_theta_ise_200_deg2_s = metrics->theta_ise_200_deg2_s;
    metric_frequency_iae_200_hz_s = metrics->frequency_iae_200_hz_s;
    metric_frequency_ise_200_hz2_s = metrics->frequency_ise_200_hz2_s;
    metric_theta_iae_full_deg_s = metrics->theta_iae_full_deg_s;
    metric_theta_ise_full_deg2_s = metrics->theta_ise_full_deg2_s;
    metric_frequency_iae_full_hz_s = metrics->frequency_iae_full_hz_s;
    metric_frequency_ise_full_hz2_s = metrics->frequency_ise_full_hz2_s;
    metric_settle_ba_theta_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_ba_theta_s, metrics->final_ba_theta_ok,
        event_s, metrics->final_sample_time_s));
    metric_settle_ba_frequency_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_ba_frequency_s, metrics->final_ba_frequency_ok,
        event_s, metrics->final_sample_time_s));
    metric_settle_ba_joint_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_ba_joint_s, metrics->final_ba_joint_ok,
        event_s, metrics->final_sample_time_s));
    metric_settle_bp_theta_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_bp_theta_s, metrics->final_bp_theta_ok,
        event_s, metrics->final_sample_time_s));
    metric_settle_bp_frequency_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_bp_frequency_s, metrics->final_bp_frequency_ok,
        event_s, metrics->final_sample_time_s));
    metric_settle_bp_joint_ms = seconds_to_ms_or_missing(settling_time_s(
        metrics->last_bad_bp_joint_s, metrics->final_bp_joint_ok,
        event_s, metrics->final_sample_time_s));
    metric_external_lock_loss_count = metrics->external_lock_loss_count;
    metric_external_unlock_total_ms = 1000.0f * metrics->unlock_total_s;
    metric_external_unlock_max_ms = 1000.0f * metrics->unlock_max_s;
    metric_first_loss_ms = seconds_to_ms_or_missing(metrics->first_loss_s);
    metric_relock_from_event_ms = seconds_to_ms_or_missing(metrics->relock_from_event_s);
    metric_relock_from_loss_ms = seconds_to_ms_or_missing(metrics->relock_from_loss_s);
    metric_cycle_slip_count = metrics->cycle_slip_count;
}
