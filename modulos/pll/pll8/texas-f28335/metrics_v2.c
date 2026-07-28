#include "metrics_v2.h"
#include <math.h>
#include <string.h>

#define V2_BIN_COUNT 100U
#define V2_BIN_S 0.001f
#define V2_DWELL_S 0.100f
#define V2_MIN_VALID_S 0.099f
#define V2_MIN_OCCUPANCY 0.95f
#define V2_MAX_EXCURSION_S 0.020f
#define V2_TAIL_S 2.0f

#if defined(__TI_COMPILER_VERSION__)
#pragma DATA_SECTION(v2_valid_bins, "V2_RING_DATA")
#pragma DATA_SECTION(v2_lock_bins, "V2_RING_DATA")
#pragma DATA_SECTION(v2_theta_bins, "V2_RING_DATA")
#pragma DATA_SECTION(event_end_s, "V2_RING_DATA")
#pragma DATA_SECTION(post_end_s, "V2_RING_DATA")
#pragma DATA_SECTION(tail_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(bin_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(bin_valid_s, "V2_RING_DATA")
#pragma DATA_SECTION(bin_lock_s, "V2_RING_DATA")
#pragma DATA_SECTION(bin_theta_s, "V2_RING_DATA")
#pragma DATA_SECTION(sum_valid_s, "V2_RING_DATA")
#pragma DATA_SECTION(sum_lock_s, "V2_RING_DATA")
#pragma DATA_SECTION(sum_theta_s, "V2_RING_DATA")
#pragma DATA_SECTION(bin_index, "V2_RING_DATA")
#pragma DATA_SECTION(bins_seen, "V2_RING_DATA")
#pragma DATA_SECTION(previous_available, "V2_RING_DATA")
#pragma DATA_SECTION(previous_time_s, "V2_RING_DATA")
#pragma DATA_SECTION(previous_theta_deg, "V2_RING_DATA")
#pragma DATA_SECTION(previous_frequency_hz, "V2_RING_DATA")
#pragma DATA_SECTION(previous_valid, "V2_RING_DATA")
#pragma DATA_SECTION(previous_lock_good, "V2_RING_DATA")
#pragma DATA_SECTION(previous_theta_good, "V2_RING_DATA")
#pragma DATA_SECTION(lock_bad_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(theta_bad_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(lock_last_long_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(lock_last_long_end_s, "V2_RING_DATA")
#pragma DATA_SECTION(theta_last_long_start_s, "V2_RING_DATA")
#pragma DATA_SECTION(theta_last_long_end_s, "V2_RING_DATA")
#pragma DATA_SECTION(tail_weight_s, "V2_RING_DATA")
#pragma DATA_SECTION(theta_integral, "V2_RING_DATA")
#pragma DATA_SECTION(theta_square_integral, "V2_RING_DATA")
#pragma DATA_SECTION(frequency_integral, "V2_RING_DATA")
#pragma DATA_SECTION(frequency_square_integral, "V2_RING_DATA")
#pragma DATA_SECTION(theta_min, "V2_RING_DATA")
#pragma DATA_SECTION(theta_max, "V2_RING_DATA")
#pragma DATA_SECTION(frequency_min, "V2_RING_DATA")
#pragma DATA_SECTION(frequency_max, "V2_RING_DATA")
#pragma DATA_SECTION(metric_v2_contract_id, "V2_RING_DATA")
#pragma DATA_SECTION(metric_event_time_s_v2, "V2_RING_DATA")
#pragma DATA_SECTION(metric_event_end_s_v2, "V2_RING_DATA")
#pragma DATA_SECTION(metric_post_end_s_v2, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_lock95_ms, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_lock95_occupancy, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_lock95_valid_coverage, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_theta95_ms, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_theta95_occupancy, "V2_RING_DATA")
#pragma DATA_SECTION(metric_t_theta95_valid_coverage, "V2_RING_DATA")
#pragma DATA_SECTION(metric_theta_tail_bias_deg, "V2_RING_DATA")
#pragma DATA_SECTION(metric_theta_tail_total_rms_deg, "V2_RING_DATA")
#pragma DATA_SECTION(metric_theta_ripple_rms_deg, "V2_RING_DATA")
#pragma DATA_SECTION(metric_theta_ripple_pp_deg, "V2_RING_DATA")
#pragma DATA_SECTION(metric_frequency_tail_bias_hz, "V2_RING_DATA")
#pragma DATA_SECTION(metric_frequency_tail_total_rms_hz, "V2_RING_DATA")
#pragma DATA_SECTION(metric_frequency_ripple_rms_hz, "V2_RING_DATA")
#pragma DATA_SECTION(metric_frequency_ripple_pp_hz, "V2_RING_DATA")
#pragma DATA_SECTION(metric_tail_valid_coverage_v2, "V2_RING_DATA")
#pragma DATA_SECTION(metric_G_settling_v2, "V2_RING_DATA")
#pragma DATA_SECTION(metric_v2_resolution_us, "V2_RING_DATA")
#pragma CODE_SECTION(overlap, "TRANSIENT_CODE")
#pragma CODE_SECTION(long_bad_overlaps, "TRANSIENT_CODE")
#pragma CODE_SECTION(close_bad, "TRANSIENT_CODE")
#pragma CODE_SECTION(evaluate_window, "TRANSIENT_CODE")
#pragma CODE_SECTION(finish_bin, "TRANSIENT_CODE")
#pragma CODE_SECTION(add_settling_interval, "TRANSIENT_CODE")
#pragma CODE_SECTION(add_tail_interval, "TRANSIENT_CODE")
#pragma CODE_SECTION(METRICS_V2_reset, "TRANSIENT_CODE")
#pragma CODE_SECTION(METRICS_V2_record, "TRANSIENT_CODE")
#pragma CODE_SECTION(METRICS_V2_finalize, "TRANSIENT_CODE")
#endif
static float v2_valid_bins[V2_BIN_COUNT];
static float v2_lock_bins[V2_BIN_COUNT];
static float v2_theta_bins[V2_BIN_COUNT];

volatile Uint32 metric_v2_contract_id = METRICS_V2_CONTRACT_ID;
volatile float metric_event_time_s_v2 = 0.0f;
volatile float metric_event_end_s_v2 = 0.0f;
volatile float metric_post_end_s_v2 = 0.0f;
volatile float metric_t_lock95_ms = -1.0f;
volatile float metric_t_lock95_occupancy = 0.0f;
volatile float metric_t_lock95_valid_coverage = 0.0f;
volatile float metric_t_theta95_ms = -1.0f;
volatile float metric_t_theta95_occupancy = 0.0f;
volatile float metric_t_theta95_valid_coverage = 0.0f;
volatile float metric_theta_tail_bias_deg = 0.0f;
volatile float metric_theta_tail_total_rms_deg = 0.0f;
volatile float metric_theta_ripple_rms_deg = 0.0f;
volatile float metric_theta_ripple_pp_deg = 0.0f;
volatile float metric_frequency_tail_bias_hz = 0.0f;
volatile float metric_frequency_tail_total_rms_hz = 0.0f;
volatile float metric_frequency_ripple_rms_hz = 0.0f;
volatile float metric_frequency_ripple_pp_hz = 0.0f;
volatile float metric_tail_valid_coverage_v2 = 0.0f;
volatile Uint16 metric_G_settling_v2 = 0U;
volatile Uint16 metric_v2_resolution_us = 1000U;

static float event_end_s;
static float post_end_s;
static float tail_start_s;
static float bin_start_s;
static float bin_valid_s;
static float bin_lock_s;
static float bin_theta_s;
static float sum_valid_s;
static float sum_lock_s;
static float sum_theta_s;
static Uint16 bin_index;
static Uint16 bins_seen;
static Uint16 previous_available;
static float previous_time_s;
static float previous_theta_deg;
static float previous_frequency_hz;
static Uint16 previous_valid;
static Uint16 previous_lock_good;
static Uint16 previous_theta_good;
static float lock_bad_start_s;
static float theta_bad_start_s;
static float lock_last_long_start_s;
static float lock_last_long_end_s;
static float theta_last_long_start_s;
static float theta_last_long_end_s;
static float tail_weight_s;
static float theta_integral;
static float theta_square_integral;
static float frequency_integral;
static float frequency_square_integral;
static float theta_min;
static float theta_max;
static float frequency_min;
static float frequency_max;

static float overlap(float a0, float a1, float b0, float b1)
{
    float lo = (a0 > b0) ? a0 : b0;
    float hi = (a1 < b1) ? a1 : b1;
    return (hi > lo) ? (hi - lo) : 0.0f;
}

static Uint16 long_bad_overlaps(float window_start_s, float window_end_s,
                                float current_start_s,
                                float last_start_s, float last_end_s)
{
    if ((current_start_s >= 0.0f) &&
        (overlap(current_start_s, window_end_s,
                 window_start_s, window_end_s) > V2_MAX_EXCURSION_S)) return 1U;
    if ((last_start_s >= 0.0f) &&
        (overlap(last_start_s, last_end_s,
                 window_start_s, window_end_s) > V2_MAX_EXCURSION_S)) return 1U;
    return 0U;
}

static void close_bad(float end_s, float *start_s,
                      float *last_start_s, float *last_end_s)
{
    if (*start_s < 0.0f) return;
    if (end_s - *start_s > V2_MAX_EXCURSION_S) {
        *last_start_s = *start_s;
        *last_end_s = end_s;
    }
    *start_s = -1.0f;
}

static void evaluate_window(float window_end_s)
{
    float window_start_s;
    float coverage;
    if (bins_seen < V2_BIN_COUNT) return;
    window_start_s = window_end_s - V2_DWELL_S;
    coverage = sum_valid_s / V2_DWELL_S;
    if ((metric_t_lock95_ms < 0.0f) && (sum_valid_s >= V2_MIN_VALID_S) &&
        (sum_lock_s / sum_valid_s >= V2_MIN_OCCUPANCY) &&
        (long_bad_overlaps(window_start_s, window_end_s, lock_bad_start_s,
                           lock_last_long_start_s, lock_last_long_end_s) == 0U)) {
        metric_t_lock95_ms = 1000.0f * (window_start_s - event_end_s);
        if (metric_t_lock95_ms < 0.0f) metric_t_lock95_ms = 0.0f;
        metric_t_lock95_occupancy = sum_lock_s / sum_valid_s;
        metric_t_lock95_valid_coverage = coverage;
    }
    if ((metric_t_theta95_ms < 0.0f) && (sum_valid_s >= V2_MIN_VALID_S) &&
        (sum_theta_s / sum_valid_s >= V2_MIN_OCCUPANCY) &&
        (long_bad_overlaps(window_start_s, window_end_s, theta_bad_start_s,
                           theta_last_long_start_s, theta_last_long_end_s) == 0U)) {
        metric_t_theta95_ms = 1000.0f * (window_start_s - event_end_s);
        if (metric_t_theta95_ms < 0.0f) metric_t_theta95_ms = 0.0f;
        metric_t_theta95_occupancy = sum_theta_s / sum_valid_s;
        metric_t_theta95_valid_coverage = coverage;
    }
}

static void finish_bin(float end_s)
{
    if (bins_seen >= V2_BIN_COUNT) {
        sum_valid_s -= v2_valid_bins[bin_index];
        sum_lock_s -= v2_lock_bins[bin_index];
        sum_theta_s -= v2_theta_bins[bin_index];
    }
    v2_valid_bins[bin_index] = bin_valid_s;
    v2_lock_bins[bin_index] = bin_lock_s;
    v2_theta_bins[bin_index] = bin_theta_s;
    sum_valid_s += bin_valid_s;
    sum_lock_s += bin_lock_s;
    sum_theta_s += bin_theta_s;
    bin_index = (Uint16)((bin_index + 1U) % V2_BIN_COUNT);
    if (bins_seen < V2_BIN_COUNT) bins_seen++;
    bin_valid_s = 0.0f;
    bin_lock_s = 0.0f;
    bin_theta_s = 0.0f;
    evaluate_window(end_s);
}

static void add_settling_interval(float a, float b, Uint16 valid,
                                  Uint16 lock_good, Uint16 theta_good)
{
    float cursor = (a > event_end_s) ? a : event_end_s;
    float stop = (b < post_end_s) ? b : post_end_s;
    while (cursor < stop) {
        float bin_end = bin_start_s + V2_BIN_S;
        float segment_end = (stop < bin_end) ? stop : bin_end;
        float dt = segment_end - cursor;
        if (valid != 0U) bin_valid_s += dt;
        if (lock_good != 0U) bin_lock_s += dt;
        if (theta_good != 0U) bin_theta_s += dt;
        cursor = segment_end;
        if (cursor + 1.0e-9f >= bin_end) {
            finish_bin(bin_end);
            bin_start_s = bin_end;
        }
    }
}

static void add_tail_interval(float a, float b, float theta0, float theta1,
                              float frequency0, float frequency1, Uint16 valid)
{
    float lo;
    float hi;
    float alpha0;
    float alpha1;
    float x0;
    float x1;
    float f0;
    float f1;
    float dt;
    if ((valid == 0U) || (b <= a)) return;
    lo = (a > tail_start_s) ? a : tail_start_s;
    hi = (b < post_end_s) ? b : post_end_s;
    if (hi <= lo) return;
    alpha0 = (lo - a) / (b - a);
    alpha1 = (hi - a) / (b - a);
    x0 = theta0 + alpha0 * (theta1 - theta0);
    x1 = theta0 + alpha1 * (theta1 - theta0);
    f0 = frequency0 + alpha0 * (frequency1 - frequency0);
    f1 = frequency0 + alpha1 * (frequency1 - frequency0);
    dt = hi - lo;
    tail_weight_s += dt;
    theta_integral += 0.5f * (x0 + x1) * dt;
    theta_square_integral += (x0*x0 + x0*x1 + x1*x1) * dt / 3.0f;
    frequency_integral += 0.5f * (f0 + f1) * dt;
    frequency_square_integral += (f0*f0 + f0*f1 + f1*f1) * dt / 3.0f;
    if (x0 < theta_min) theta_min = x0;
    if (x1 < theta_min) theta_min = x1;
    if (x0 > theta_max) theta_max = x0;
    if (x1 > theta_max) theta_max = x1;
    if (f0 < frequency_min) frequency_min = f0;
    if (f1 < frequency_min) frequency_min = f1;
    if (f0 > frequency_max) frequency_max = f0;
    if (f1 > frequency_max) frequency_max = f1;
}

void METRICS_V2_reset(float event_time, float event_end, float post_end)
{
    memset(v2_valid_bins, 0, sizeof(v2_valid_bins));
    memset(v2_lock_bins, 0, sizeof(v2_lock_bins));
    memset(v2_theta_bins, 0, sizeof(v2_theta_bins));
    metric_v2_contract_id = METRICS_V2_CONTRACT_ID;
    metric_event_time_s_v2 = event_time;
    metric_event_end_s_v2 = event_end;
    metric_post_end_s_v2 = post_end;
    metric_t_lock95_ms = -1.0f;
    metric_t_lock95_occupancy = 0.0f;
    metric_t_lock95_valid_coverage = 0.0f;
    metric_t_theta95_ms = -1.0f;
    metric_t_theta95_occupancy = 0.0f;
    metric_t_theta95_valid_coverage = 0.0f;
    metric_theta_tail_bias_deg = 0.0f;
    metric_theta_tail_total_rms_deg = 0.0f;
    metric_theta_ripple_rms_deg = 0.0f;
    metric_theta_ripple_pp_deg = 0.0f;
    metric_frequency_tail_bias_hz = 0.0f;
    metric_frequency_tail_total_rms_hz = 0.0f;
    metric_frequency_ripple_rms_hz = 0.0f;
    metric_frequency_ripple_pp_hz = 0.0f;
    metric_tail_valid_coverage_v2 = 0.0f;
    metric_G_settling_v2 = 0U;
    event_end_s = event_end;
    post_end_s = post_end;
    tail_start_s = post_end - V2_TAIL_S;
    if (tail_start_s < event_end_s) tail_start_s = event_end_s;
    bin_start_s = event_end_s;
    bin_valid_s = bin_lock_s = bin_theta_s = 0.0f;
    sum_valid_s = sum_lock_s = sum_theta_s = 0.0f;
    bin_index = bins_seen = 0U;
    previous_available = 0U;
    previous_time_s = 0.0f;
    previous_theta_deg = previous_frequency_hz = 0.0f;
    previous_valid = previous_lock_good = previous_theta_good = 0U;
    lock_bad_start_s = theta_bad_start_s = -1.0f;
    lock_last_long_start_s = lock_last_long_end_s = -1.0f;
    theta_last_long_start_s = theta_last_long_end_s = -1.0f;
    tail_weight_s = theta_integral = theta_square_integral = 0.0f;
    frequency_integral = frequency_square_integral = 0.0f;
    theta_min = frequency_min = 1.0e30f;
    theta_max = frequency_max = -1.0e30f;
}

void METRICS_V2_record(float time_s, float theta_error_deg,
                       float frequency_error_hz, Uint16 valid)
{
    Uint16 finite = (Uint16)(isfinite(theta_error_deg) &&
                             isfinite(frequency_error_hz));
    Uint16 sample_valid = (Uint16)((valid != 0U) && (finite != 0U));
    Uint16 lock_good = (Uint16)(sample_valid && fabsf(theta_error_deg) <= 8.0f &&
                                fabsf(frequency_error_hz) <= 0.20f);
    Uint16 theta_good = (Uint16)(sample_valid && fabsf(theta_error_deg) <= 1.0f);
    if (previous_available != 0U && time_s > previous_time_s) {
        Uint16 valid_interval = (Uint16)(previous_valid && sample_valid);
        Uint16 lock_interval = (Uint16)(valid_interval && previous_lock_good && lock_good);
        Uint16 theta_interval = (Uint16)(valid_interval && previous_theta_good && theta_good);
        float a = previous_time_s;
        float b = time_s;
        if (b > event_end_s && a < post_end_s) {
            float start = (a > event_end_s) ? a : event_end_s;
            if (lock_interval == 0U) {
                if (lock_bad_start_s < 0.0f) lock_bad_start_s = start;
            } else close_bad(start, &lock_bad_start_s,
                             &lock_last_long_start_s, &lock_last_long_end_s);
            if (theta_interval == 0U) {
                if (theta_bad_start_s < 0.0f) theta_bad_start_s = start;
            } else close_bad(start, &theta_bad_start_s,
                             &theta_last_long_start_s, &theta_last_long_end_s);
            add_settling_interval(a, b, valid_interval, lock_interval, theta_interval);
        }
        add_tail_interval(a, b, previous_theta_deg, theta_error_deg,
                          previous_frequency_hz, frequency_error_hz,
                          valid_interval);
    }
    previous_available = 1U;
    previous_time_s = time_s;
    previous_theta_deg = theta_error_deg;
    previous_frequency_hz = frequency_error_hz;
    previous_valid = sample_valid;
    previous_lock_good = lock_good;
    previous_theta_good = theta_good;
}

void METRICS_V2_finalize(void)
{
    if (tail_weight_s > 0.0f) {
        float theta_mean = theta_integral / tail_weight_s;
        float theta_ms = theta_square_integral / tail_weight_s;
        float frequency_mean = frequency_integral / tail_weight_s;
        float frequency_ms = frequency_square_integral / tail_weight_s;
        metric_theta_tail_bias_deg = theta_mean;
        metric_theta_tail_total_rms_deg = sqrtf((theta_ms > 0.0f) ? theta_ms : 0.0f);
        metric_theta_ripple_rms_deg = sqrtf((theta_ms > theta_mean*theta_mean) ?
                                            theta_ms-theta_mean*theta_mean : 0.0f);
        metric_theta_ripple_pp_deg = theta_max - theta_min;
        metric_frequency_tail_bias_hz = frequency_mean;
        metric_frequency_tail_total_rms_hz = sqrtf((frequency_ms > 0.0f) ? frequency_ms : 0.0f);
        metric_frequency_ripple_rms_hz = sqrtf((frequency_ms > frequency_mean*frequency_mean) ?
            frequency_ms-frequency_mean*frequency_mean : 0.0f);
        metric_frequency_ripple_pp_hz = frequency_max - frequency_min;
        metric_tail_valid_coverage_v2 = tail_weight_s / (post_end_s-tail_start_s);
    }
    metric_G_settling_v2 = (Uint16)((metric_t_lock95_ms >= 0.0f) &&
        (metric_t_lock95_ms <= 200.0f) && (metric_t_theta95_ms >= 0.0f) &&
        (metric_t_theta95_ms <= 200.0f));
}
