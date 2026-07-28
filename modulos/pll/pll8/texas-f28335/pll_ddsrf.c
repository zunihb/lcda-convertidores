#include "pll_ddsrf.h"
#include "pll_internal.h"
#include <math.h>

void PLL_DDSRF_step(float va, float vb, float vc, pll_state_t *state, pll_output_t *output)
{
    float alpha, beta, dp, qp, dn, qn, c2, s2, c, s;
    float dp_dec, qp_dec, dn_dec, qn_dec, pos_a, pos_b;
    float delta, w_inst, error, omega, dot, cross;
    float lpf_a, lpf_b, fll_a, fll_b;
    const float filter_bw = PLL_TWO_PI_F * 2.00040012004001f;
    const float fll_bw = PLL_TWO_PI_F * 7.07106781186547f;

    PLL_INTERNAL_clarke(va, vb, vc, &alpha, &beta);
    PLL_INTERNAL_getNco(state, &c, &s);
    dp = c * alpha + s * beta;
    qp = -s * alpha + c * beta;
    dn = c * alpha - s * beta;
    qn = s * alpha + c * beta;
    c2 = c * c - s * s;
    s2 = 2.0f * s * c;

    /* Full DDSRF cross-decoupling. The LPFs must receive decoupled quantities;
       filtering raw dn/qn leaks the positive sequence at 2*omega and creates
       a steady phase bias even for a perfectly balanced source. */
    if (state->nco_samples == 0UL) {
        state->ddsrf_lp_dp = dp;
        state->ddsrf_lp_qp = qp;
        state->ddsrf_lp_dn = 0.0f;
        state->ddsrf_lp_qn = 0.0f;
        state->ddsrf_in_dp_prev = dp;
        state->ddsrf_in_qp_prev = qp;
        state->ddsrf_in_dn_prev = 0.0f;
        state->ddsrf_in_qn_prev = 0.0f;
        state->ddsrf_w_inst_prev = state->cfg.omega_nom;
    }
    dp_dec = dp - (state->ddsrf_lp_dn * c2 + state->ddsrf_lp_qn * s2);
    qp_dec = qp - (-state->ddsrf_lp_dn * s2 + state->ddsrf_lp_qn * c2);
    dn_dec = dn - (state->ddsrf_lp_dp * c2 - state->ddsrf_lp_qp * s2);
    qn_dec = qn - (state->ddsrf_lp_dp * s2 + state->ddsrf_lp_qp * c2);
    lpf_a = (1.0f - 0.5f * filter_bw * state->cfg.sample_time_s) /
            (1.0f + 0.5f * filter_bw * state->cfg.sample_time_s);
    lpf_b = (0.5f * filter_bw * state->cfg.sample_time_s) /
            (1.0f + 0.5f * filter_bw * state->cfg.sample_time_s);
    state->ddsrf_lp_dp = lpf_a * state->ddsrf_lp_dp + lpf_b * (dp_dec + state->ddsrf_in_dp_prev);
    state->ddsrf_lp_qp = lpf_a * state->ddsrf_lp_qp + lpf_b * (qp_dec + state->ddsrf_in_qp_prev);
    state->ddsrf_lp_dn = lpf_a * state->ddsrf_lp_dn + lpf_b * (dn_dec + state->ddsrf_in_dn_prev);
    state->ddsrf_lp_qn = lpf_a * state->ddsrf_lp_qn + lpf_b * (qn_dec + state->ddsrf_in_qn_prev);
    state->ddsrf_in_dp_prev = dp_dec;
    state->ddsrf_in_qp_prev = qp_dec;
    state->ddsrf_in_dn_prev = dn_dec;
    state->ddsrf_in_qn_prev = qn_dec;
    pos_a = c * dp_dec - s * qp_dec;
    pos_b = s * dp_dec + c * qp_dec;
    dot = state->ddsrf_pos_a_prev * pos_a + state->ddsrf_pos_b_prev * pos_b;
    cross = state->ddsrf_pos_a_prev * pos_b - state->ddsrf_pos_b_prev * pos_a;
    if (fabsf(dot) > 1.0e-6f) {
        delta = atan2f(cross, dot);
        w_inst = PLL_INTERNAL_clamp(delta / state->cfg.sample_time_s,
                                    state->cfg.omega_min, state->cfg.omega_max);
    } else {
        w_inst = state->ddsrf_w_est;
    }
    state->ddsrf_pos_a_prev = pos_a;
    state->ddsrf_pos_b_prev = pos_b;
    fll_a = (1.0f - 0.5f * fll_bw * state->cfg.sample_time_s) /
            (1.0f + 0.5f * fll_bw * state->cfg.sample_time_s);
    fll_b = (0.5f * fll_bw * state->cfg.sample_time_s) /
            (1.0f + 0.5f * fll_bw * state->cfg.sample_time_s);
    state->ddsrf_w_est = fll_a * state->ddsrf_w_est +
                         fll_b * (w_inst + state->ddsrf_w_inst_prev);
    state->ddsrf_w_inst_prev = w_inst;
    state->ddsrf_w_est = PLL_INTERNAL_clamp(state->ddsrf_w_est,
                                            state->cfg.omega_min, state->cfg.omega_max);
    error = PLL_INTERNAL_normalizedError(dp_dec, qp_dec);
    omega = PLL_INTERNAL_core(state, error, state->ddsrf_w_est, 0.0f);
    PLL_INTERNAL_output(state, omega, qp_dec, error, output);
}
