#ifndef SIGNAL_GENERATOR_H
#define SIGNAL_GENERATOR_H

#include "scenario_bank.h"

typedef struct {
    const scenario_config_t *scenario;
    float sample_time_s;
    float time_s;
    float theta_grid;
    float frequency_hz;
    float oscillator_cos;
    float oscillator_sin;
    float source_grid_s;
    float noise_rms_pu;
    Uint32 sample_index;
} signal_generator_t;

typedef struct {
    float va;
    float vb;
    float vc;
    float theta_grid;
    float frequency_hz;
    float fundamental_va;
    float fundamental_vb;
    float fundamental_vc;
    float noise_va;
    float noise_vb;
    float noise_vc;
} signal_sample_t;

void SIGNAL_init(signal_generator_t *state, const scenario_config_t *scenario, float sample_time_s);
void SIGNAL_configureSource(signal_generator_t *state, float source_grid_s, float noise_snr_db);
void SIGNAL_sample(const signal_generator_t *state, signal_sample_t *sample);
void SIGNAL_advance(signal_generator_t *state, float sample_time_s, float frequency_hz);
void SIGNAL_step(signal_generator_t *state, signal_sample_t *sample);

#endif
