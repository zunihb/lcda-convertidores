#include "scenario_bank.h"

/* C0-C14 transient replay.  The historical event at 0.08 s is shifted to
 * 2.0 s, so the physical record covers [-2.0, +5.4] s around the event.
 * Perturbation magnitudes and relative timings are unchanged. */
static const scenario_config_t scenarios[SCENARIO_COUNT] = {
    { 0U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.00f, 3.5f, 0.00f, 1000UL },
    { 1U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.5f, 0.0f, 0.00f, 3.5f, 0.00f, 1001UL },
    { 2U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.4f, 0.00f, 3.5f, 0.00f, 1002UL },
    { 3U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.00f, 2.5f, 0.00f, 1003UL },
    { 4U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.00f, 3.8f, 0.00f, 1004UL },
    { 5U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.00f, 5.0f, 0.00f, 1005UL },
    { 6U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.00f, 3.8f, 0.01f, 1006UL },
    { 7U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.10f, 3.8f, 0.00f, 1007UL },
    { 8U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.10f, 5.0f, 0.02f, 1008UL },
    { 9U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.5f, 0.0f, 0.10f, 5.0f, 0.04f, 1009UL },
    {10U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 1.0f, 0.0f, 0.25f, 6.0f, 0.03f, 1010UL },
    {11U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 1.2f, 0.00f, 7.0f, 0.02f, 1011UL },
    {12U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.0f, 0.0f, 0.20f, 8.0f, 0.05f, 1012UL },
    {13U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 1.2f, 0.0f, 0.25f, 9.0f, 0.05f, 1013UL },
    {14U, 7.40f, 2.00f, 2.10f, 2.02f, 2.10f, 0.8f, 0.8f, 0.15f, 9.5f, 0.05f, 1014UL }
};

const scenario_config_t *SCENARIO_get(Uint16 id)
{
    if (id >= SCENARIO_COUNT) {
        id = 0U;
    }
    return &scenarios[id];
}
