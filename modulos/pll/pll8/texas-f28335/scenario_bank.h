#ifndef SCENARIO_BANK_H
#define SCENARIO_BANK_H

#include "DSP2833x_Device.h"

#define SCENARIO_COUNT 15U

typedef struct {
    Uint16 id;
    float duration_s;
    float event_s;
    float ramp_end_s;
    float sag_on_s;
    float sag_off_s;
    float frequency_step_hz;
    float frequency_ramp_hz_s;
    float sag_pu;
    float thd_percent;
    /* Fundamental negative-sequence magnitude relative to positive sequence. */
    float source_negative_sequence_pu;
    Uint32 noise_seed;
} scenario_config_t;

const scenario_config_t *SCENARIO_get(Uint16 id);

#endif
