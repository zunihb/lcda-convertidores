#include "signal_generator.h"
#include "pll_config.h"
#include <math.h>

static float wrap_pi(float x)
{
    while (x > PLL_PI_F) x -= PLL_TWO_PI_F;
    while (x < -PLL_PI_F) x += PLL_TWO_PI_F;
    return x;
}

static float phase_voltage_from_cos(float cosine, float magnitude, float h5, float h7)
{
    float c2 = cosine * cosine;
    float c3 = c2 * cosine;
    float c5 = c3 * c2;
    float c7 = c5 * c2;
    float cos5 = 16.0f * c5 - 20.0f * c3 + 5.0f * cosine;
    float cos7 = 64.0f * c7 - 112.0f * c5 + 56.0f * c3 - 7.0f * cosine;
    return magnitude * (cosine + h5 * cos5 + h7 * cos7);
}

static Uint32 noise_hash(Uint32 x)
{
    x ^= x >> 16;
    x *= 0x7FEB352DUL;
    x ^= x >> 15;
    x *= 0x846CA68BUL;
    x ^= x >> 16;
    return x;
}

static float unit_uniform_noise(Uint32 index, Uint32 seed, Uint16 phase)
{
    Uint32 bits = noise_hash(index ^ seed ^ (0x9E3779B9UL * (Uint32)(phase + 1U)));
    float unit = (float)(bits & 0x00FFFFFFUL) * (1.0f / 16777216.0f);
    return 3.4641016151f * (unit - 0.5f);
}

static float interpolated_noise(const signal_generator_t *state, float t, Uint16 phase)
{
    float grid = state->source_grid_s;
    float position;
    Uint32 index;
    float fraction;
    float n0;
    float n1;
    if ((grid <= 0.0f) || (state->noise_rms_pu <= 0.0f)) return 0.0f;
    position = t / grid;
    index = (Uint32)position;
    fraction = position - (float)index;
    n0 = unit_uniform_noise(index, state->scenario->noise_seed, phase);
    n1 = unit_uniform_noise(index + 1UL, state->scenario->noise_seed, phase);
    return state->noise_rms_pu * (n0 + fraction * (n1 - n0));
}

void SIGNAL_init(signal_generator_t *state, const scenario_config_t *scenario, float sample_time_s)
{
    state->scenario = scenario;
    state->sample_time_s = sample_time_s;
    state->time_s = 0.0f;
    state->theta_grid = 0.0f;
    state->frequency_hz = PLL_NOMINAL_HZ;
    state->oscillator_cos = 1.0f;
    state->oscillator_sin = 0.0f;
    state->source_grid_s = 2.0e-6f;
    state->noise_rms_pu = 0.0f;
    state->sample_index = 0UL;
}

void SIGNAL_configureSource(signal_generator_t *state, float source_grid_s, float noise_snr_db)
{
    state->source_grid_s = (source_grid_s > 0.0f) ? source_grid_s : 2.0e-6f;
    if (noise_snr_db >= 35.0f) {
        state->noise_rms_pu = 0.0086602540f; /* 40 dB, corrected for interpolation. */
    } else if (noise_snr_db >= 25.0f) {
        state->noise_rms_pu = 0.0273861279f; /* 30 dB. */
    } else if (noise_snr_db > 0.0f) {
        state->noise_rms_pu = 0.0866025404f; /* 20 dB. */
    } else {
        state->noise_rms_pu = 0.0f;
    }
}

void SIGNAL_sample(const signal_generator_t *state, signal_sample_t *sample)
{
    const scenario_config_t *s = state->scenario;
    float t = state->time_s;
    float f = PLL_NOMINAL_HZ;
    float magnitude = 1.0f;
    float thd = 0.01f * s->thd_percent;
    float h5 = thd * 0.81923192f; /* 1/sqrt(1+0.7^2) */
    float h7 = h5 * 0.7f;
    float negative_sequence = s->source_negative_sequence_pu;
    float cosine;
    float sine;
    float cosine_b;
    float cosine_c;

    if ((s->frequency_step_hz != 0.0f) && (t >= s->event_s)) {
        f += s->frequency_step_hz;
    }
    if ((s->frequency_ramp_hz_s != 0.0f) && (t >= s->event_s)) {
        float elapsed = t - s->event_s;
        float ramp_duration = s->ramp_end_s - s->event_s;
        if (elapsed > ramp_duration) elapsed = ramp_duration;
        f += s->frequency_ramp_hz_s * elapsed;
    }
    if ((s->sag_pu > 0.0f) && (t >= s->sag_on_s) && (t <= s->sag_off_s)) {
        magnitude -= s->sag_pu;
    }

    cosine = state->oscillator_cos;
    sine = state->oscillator_sin;
    cosine_b = -0.5f * cosine + 0.8660254038f * sine;
    cosine_c = -0.5f * cosine - 0.8660254038f * sine;

    sample->theta_grid = state->theta_grid;
    sample->frequency_hz = f;
    sample->fundamental_va = magnitude * cosine;
    sample->fundamental_vb = magnitude * cosine_b;
    sample->fundamental_vc = magnitude * cosine_c;
    /* Add an explicit fundamental negative sequence. This makes the configured
       per-unit value equal to |V-|/|V+|, as stated in the report. */
    sample->va = phase_voltage_from_cos(cosine, magnitude, h5, h7) +
                 magnitude * negative_sequence * cosine;
    sample->vb = phase_voltage_from_cos(cosine_b, magnitude, h5, h7) +
                 magnitude * negative_sequence * cosine_c;
    sample->vc = phase_voltage_from_cos(cosine_c, magnitude, h5, h7) +
                 magnitude * negative_sequence * cosine_b;
    sample->noise_va = interpolated_noise(state, t, 0U);
    sample->noise_vb = interpolated_noise(state, t, 1U);
    sample->noise_vc = interpolated_noise(state, t, 2U);
    sample->va += sample->noise_va;
    sample->vb += sample->noise_vb;
    sample->vc += sample->noise_vc;
}

void SIGNAL_advance(signal_generator_t *state, float sample_time_s, float frequency_hz)
{
    float cosine = state->oscillator_cos;
    float sine = state->oscillator_sin;
    float delta;
    float delta2;
    float delta4;
    float sin_delta;
    float cos_delta;
    float next_cosine;
    float next_sine;

    state->sample_time_s = sample_time_s;
    state->frequency_hz = frequency_hz;
    delta = PLL_TWO_PI_F * frequency_hz * sample_time_s;
    delta2 = delta * delta;
    delta4 = delta2 * delta2;
    sin_delta = delta * (1.0f - delta2 * 0.1666666667f + delta4 * 0.0083333333f -
                         delta4 * delta2 * 0.0001984127f);
    cos_delta = 1.0f - delta2 * 0.5f + delta4 * 0.0416666667f -
                delta4 * delta2 * 0.0013888889f + delta4 * delta4 * 0.0000248016f;
    next_cosine = cosine * cos_delta - sine * sin_delta;
    next_sine = sine * cos_delta + cosine * sin_delta;
    if ((state->sample_index & 63UL) == 63UL) {
        float norm2 = next_cosine * next_cosine + next_sine * next_sine;
        float scale = 1.5f - 0.5f * norm2;
        next_cosine *= scale;
        next_sine *= scale;
    }
    state->oscillator_cos = next_cosine;
    state->oscillator_sin = next_sine;
    state->theta_grid = wrap_pi(state->theta_grid + PLL_TWO_PI_F * frequency_hz * sample_time_s);
    state->time_s += sample_time_s;
    state->sample_index++;
}

void SIGNAL_step(signal_generator_t *state, signal_sample_t *sample)
{
    float sample_time_s = state->sample_time_s;
    SIGNAL_sample(state, sample);
    SIGNAL_advance(state, sample_time_s, sample->frequency_hz);
}
