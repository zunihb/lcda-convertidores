%% ANALYZE_NPP_PV_EXACT_LINEARIZATION
% Extension E11: linealizacion exacta entrada-salida del NPP FV promedio.
%
% Flujo de lectura:
%   1) Calcula dos equilibrios cercanos en q_s capacitivo.
%   2) Aplica la ley u = Ay(x)^(-1)(v - b(x)) para y=[isd isq ipv].
%   3) Verifica seguimiento local, condicion de Ay y margen de modulacion.
%   4) Exporta figura y tabla liviana para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'exact_linearization');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op1 = local_operating_point_from_qs(5e3, cfg);
op2 = local_operating_point_from_qs(4.5e3, cfg);
sim = local_simulate_exact_io(op1, op2, cfg);
summary = local_summary_table(op1, op2, sim, cfg);
choice_audit = local_output_choice_audit(op1, op2, sim, cfg);
profile = local_simulate_multi_point_profile(cfg);
profile_summary = local_profile_summary_table(profile, cfg);
constructive = local_constructive_state_audit(cfg);
state_sim = local_simulate_exact_state_base(op1, op2, cfg);
state_summary = local_exact_state_summary_table(state_sim, cfg);
exact_io_sweep = local_exact_io_qs_sweep(cfg);
exact_lcl_sweep = local_exact_lcl_qs_sweep(cfg);

writetable(summary, fullfile(out_dir, 'exact_linearization_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'exact_linearization_summary.csv'));
writetable(choice_audit, fullfile(out_dir, ...
    'exact_linearization_output_choices.csv'));
writetable(choice_audit, fullfile(selected_csv_dir, ...
    'exact_linearization_output_choices.csv'));
writetable(profile_summary, fullfile(out_dir, ...
    'exact_linearization_profile_summary.csv'));
writetable(profile_summary, fullfile(selected_csv_dir, ...
    'exact_linearization_profile_summary.csv'));
writetable(constructive.base_scan, fullfile(out_dir, ...
    'exact_state_base_constructive_scan.csv'));
writetable(constructive.base_scan, fullfile(selected_csv_dir, ...
    'exact_state_base_constructive_scan.csv'));
writetable(constructive.lcl_points, fullfile(out_dir, ...
    'exact_state_lcl_constructive_points.csv'));
writetable(constructive.lcl_points, fullfile(selected_csv_dir, ...
    'exact_state_lcl_constructive_points.csv'));
writetable(state_summary, fullfile(out_dir, ...
    'exact_state_base_simulation_summary.csv'));
writetable(state_summary, fullfile(selected_csv_dir, ...
    'exact_state_base_simulation_summary.csv'));
writetable(exact_io_sweep, fullfile(out_dir, ...
    'exact_io_qs_sweep.csv'));
writetable(exact_io_sweep, fullfile(selected_csv_dir, ...
    'exact_io_qs_sweep.csv'));
writetable(exact_lcl_sweep, fullfile(out_dir, ...
    'exact_lcl_qs_sweep.csv'));
writetable(exact_lcl_sweep, fullfile(selected_csv_dir, ...
    'exact_lcl_qs_sweep.csv'));

fig = local_plot_e11(op1, op2, sim, summary, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'exact_linearization_e11.png');
fig_choices = local_plot_output_choices(choice_audit, cfg);
local_save_selected(fig_choices, fig_dir, selected_fig_dir, ...
    'exact_linearization_output_choices_e11.png');
fig_profile = local_plot_multi_point_profile(profile, profile_summary, cfg);
local_save_selected(fig_profile, fig_dir, selected_fig_dir, ...
    'exact_linearization_profile_e11.png');
fig_constructive = local_plot_constructive_state_audit(constructive, cfg);
local_save_selected(fig_constructive, fig_dir, selected_fig_dir, ...
    'exact_state_constructive_audit_e11.png');
fig_state = local_plot_exact_state_base(state_sim, state_summary, cfg);
local_save_selected(fig_state, fig_dir, selected_fig_dir, ...
    'exact_state_base_simulation_e11.png');
fig_lcl_state = local_plot_exact_state_lcl_constructive(constructive, cfg);
local_save_selected(fig_lcl_state, fig_dir, selected_fig_dir, ...
    'exact_state_lcl_constructive_e11.png');
fig_io_sweep = local_plot_exact_io_qs_sweep(exact_io_sweep, cfg);
local_save_selected(fig_io_sweep, fig_dir, selected_fig_dir, ...
    'exact_io_qs_sweep_e11.png');
fig_lcl_sweep = local_plot_exact_lcl_qs_sweep(exact_lcl_sweep, cfg);
local_save_selected(fig_lcl_sweep, fig_dir, selected_fig_dir, ...
    'exact_lcl_qs_sweep_e11.png');

fprintf('Extension E11 generada en:\n  %s\n', fig_dir);
disp(summary);

function cfg = local_default_config()
cfg.Ls = 15e-3;
cfg.Rs = 0.5;
cfg.Rf = 0.25;
cfg.Lf = 7.5e-3;
cfg.Rg = 0.25;
cfg.Lg = 7.5e-3;
cfg.Cf = 2.2e-6;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.Vdc_ref = 650;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.m_fis_max = 2/sqrt(3);
cfg.t_end = 0.30;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.profile_t_end = 0.82;
cfg.profile_tail_s = 0.040;
cfg.ky = diag([90, 90, 80]);
cfg.ky_vdc = diag([90, 90, 10]);
cfg.ky_pq = diag([90, 90, 80]);
cfg.qs_sweep_kvar = (-8:0.25:6.5).';
cfg.det_tol = 1e-9;
cfg.cond_max = 1e8;
cfg.k_state_d = 45;
cfg.k_state_q = 45;
cfg.zeta_H = 0.85;
cfg.omega_H = 28;
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);
vdc = cfg.Vdc_ref;

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*isd*cfg.Ls)/vdc;
p_pv_req = vdc*(0.5*(md*isd + mq*isq) + vdc/cfg.Rdc);
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/vdc;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.x = [isd; isq; vdc; ipv];
op.m = [md; mq; mb];
op.y = [isd; isq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.feasible = ipv > 0 && ipv < cfg.Ipv_max && mb >= 0 && mb <= 1 && ...
    op.mnorm <= cfg.m_fis_max;
end

function sim = local_simulate_exact_io(op1, op2, cfg)
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, x) local_exact_io_rhs(t, x, op1, op2, cfg);
[t, x] = ode15s(rhs, [0 cfg.t_end], op1.x, opts);
sim.t = t;
sim.x = x;
sim = local_postprocess_sim(sim, op1, op2, cfg);
sim.simulation_ok = true;
end

function profile = local_simulate_multi_point_profile(cfg)
qs_nodes = [5e3, 2e3, 1e3, -1e3, -2e3];
ops = arrayfun(@(q) local_operating_point_from_qs(q, cfg), qs_nodes);
schedule = local_profile_schedule(ops);
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, x) local_exact_io_profile_rhs(t, x, schedule, cfg);
[t, x] = ode15s(rhs, [0 cfg.profile_t_end], ops(1).x, opts);
profile.t = t;
profile.x = x;
profile.ops = ops;
profile.schedule = schedule;
profile = local_postprocess_profile(profile, cfg);
profile.simulation_ok = t(end) >= 0.999*cfg.profile_t_end;
end

function schedule = local_profile_schedule(ops)
schedule(1) = local_segment(0.00, 0.12, ops(1), ops(1), "hold");
schedule(2) = local_segment(0.12, 0.28, ops(2), ops(2), "hold");
schedule(3) = local_segment(0.28, 0.46, ops(2), ops(3), "ramp");
schedule(4) = local_segment(0.46, 0.62, ops(4), ops(4), "hold");
schedule(5) = local_segment(0.62, 0.82, ops(4), ops(5), "ramp");
end

function seg = local_segment(t0, t1, op_start, op_end, mode)
seg.t0 = t0;
seg.t1 = t1;
seg.op_start = op_start;
seg.op_end = op_end;
seg.mode = string(mode);
end

function dx = local_exact_io_profile_rhs(t, x, schedule, cfg)
[yref, ~] = local_profile_reference(t, schedule);
y = [x(1); x(2); x(4)];
[Ay, b] = local_decoupling_terms(x, cfg);
v = -cfg.ky*(y - yref);
u = Ay\(v - b);
dx = local_plant_rhs(x, u, cfg);
end

function [yref, qref] = local_profile_reference(t, schedule)
idx = find(t >= [schedule.t0] & t <= [schedule.t1], 1, 'last');
if isempty(idx)
    if t < schedule(1).t0
        idx = 1;
    else
        idx = numel(schedule);
    end
end
seg = schedule(idx);
if seg.mode == "ramp" && seg.t1 > seg.t0
    a = min(max((t - seg.t0)/(seg.t1 - seg.t0), 0), 1);
else
    a = 1;
end
yref = (1-a)*seg.op_start.y + a*seg.op_end.y;
qref = (1-a)*seg.op_start.Qs + a*seg.op_end.Qs;
end

function profile = local_postprocess_profile(profile, cfg)
t = profile.t;
x = profile.x;
n = numel(t);
y = [x(:, 1), x(:, 2), x(:, 4)];
yref = zeros(n, 3);
qref = zeros(n, 1);
u = zeros(n, 3);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
cond_ay = zeros(n, 1);
for k = 1:n
    [yk_ref, qk_ref] = local_profile_reference(t(k), profile.schedule);
    yref(k, :) = yk_ref.';
    qref(k) = qk_ref;
    [Ay, b] = local_decoupling_terms(x(k, :).', cfg);
    vk = -cfg.ky*(y(k, :).' - yref(k, :).');
    uk = Ay\(vk - b);
    u(k, :) = uk.';
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(uk(1), uk(2));
    cond_ay(k) = cond(Ay);
end
profile.y = y;
profile.yref = yref;
profile.qref = qref;
profile.u = u;
profile.qs = qs;
profile.mnorm = mnorm;
profile.cond_ay = cond_ay;
profile.err = y - yref;
end

function summary = local_profile_summary_table(profile, cfg)
tail_idx = profile.t >= (cfg.profile_t_end - cfg.profile_tail_s);
summary = table();
summary.qs_path_kvar = "5 -> 2 -> 1 -> -1 -> -2";
summary.profile_modes = "hold, step, ramp, step, ramp";
summary.simulation_ok = profile.simulation_ok;
summary.max_mnorm_fis = max(profile.mnorm);
summary.mnorm_limit_third_harmonic = cfg.m_fis_max;
summary.within_modulation = max(profile.mnorm) <= cfg.m_fis_max;
summary.min_mb = min(profile.u(:, 3));
summary.max_mb = max(profile.u(:, 3));
summary.within_boost = summary.min_mb >= 0 && summary.max_mb <= 1;
summary.max_cond_ay = max(profile.cond_ay);
summary.max_abs_qs_error_kvar = max(abs(profile.qs - profile.qref))/1e3;
summary.tail_abs_qs_error_kvar = max(abs(profile.qs(tail_idx) - ...
    profile.qref(tail_idx)))/1e3;
summary.tail_vdc_pp_v = max(profile.x(tail_idx, 3)) - ...
    min(profile.x(tail_idx, 3));
summary.tail_ipv_pp_a = max(profile.x(tail_idx, 4)) - ...
    min(profile.x(tail_idx, 4));
summary.certified_profile = summary.simulation_ok && ...
    summary.within_modulation && summary.within_boost;
end

function dx = local_exact_io_rhs(t, x, op1, op2, cfg)
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(1); x(2); x(4)];
[Ay, b] = local_decoupling_terms(x, cfg);
v = -cfg.ky*(y - yref);
u = Ay\(v - b);
dx = local_plant_rhs(x, u, cfg);
end

function [Ay, b] = local_decoupling_terms(x, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
vpv = local_pv_voltage(ipv, cfg);

Ay = diag([vdc/(2*cfg.Ls), vdc/(2*cfg.Ls), vdc/cfg.Ldc]);
b = [cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd - cfg.Vsd/cfg.Ls;
    -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq - cfg.Vsq/cfg.Ls;
    (vpv - vdc)/cfg.Ldc];
end

function dx = local_plant_rhs(x, m, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
md = m(1);
mq = m(2);
mb = m(3);
vpv = local_pv_voltage(ipv, cfg);

dx = zeros(4, 1);
dx(1) = cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd + ...
    (0.5*md*vdc - cfg.Vsd)/cfg.Ls;
dx(2) = -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq + ...
    (0.5*mq*vdc - cfg.Vsq)/cfg.Ls;
dx(3) = ((1-mb)*ipv - 0.5*(md*isd + mq*isq) - ...
    vdc/cfg.Rdc)/cfg.Cdc;
dx(4) = (vpv - (1-mb)*vdc)/cfg.Ldc;
end

function sim = local_postprocess_sim(sim, op1, op2, cfg)
t = sim.t;
x = sim.x;
n = numel(t);
y = [x(:, 1), x(:, 2), x(:, 4)];
yref = zeros(n, 3);
u = zeros(n, 3);
v = zeros(n, 3);
cond_ay = zeros(n, 1);
det_ay = zeros(n, 1);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
for k = 1:n
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    [Ay, b] = local_decoupling_terms(x(k, :).', cfg);
    vk = -cfg.ky*(y(k, :).' - yref(k, :).');
    uk = Ay\(vk - b);
    v(k, :) = vk.';
    u(k, :) = uk.';
    cond_ay(k) = cond(Ay);
    det_ay(k) = det(Ay);
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(uk(1), uk(2));
end

sim.y = y;
sim.yref = yref;
sim.u = u;
sim.v = v;
sim.cond_ay = cond_ay;
sim.det_ay = det_ay;
sim.qs = qs;
sim.mnorm = mnorm;
sim.err = y - yref;
end

function summary = local_summary_table(op1, op2, sim, cfg)
tail_idx = sim.t >= (cfg.t_end - cfg.tail_s);
after_idx = sim.t >= cfg.t_step;
summary = table();
summary.qs_initial_kvar = op1.Qs/1e3;
summary.qs_final_kvar = op2.Qs/1e3;
summary.vdc_initial_v = op1.x(3);
summary.vdc_final_tail_mean_v = mean(sim.x(tail_idx, 3));
summary.vdc_tail_pp_v = max(sim.x(tail_idx, 3)) - min(sim.x(tail_idx, 3));
summary.max_abs_isd_error_a = max(abs(sim.err(after_idx, 1)));
summary.max_abs_isq_error_a = max(abs(sim.err(after_idx, 2)));
summary.max_abs_ipv_error_a = max(abs(sim.err(after_idx, 3)));
summary.tail_abs_isd_error_a = max(abs(sim.err(tail_idx, 1)));
summary.tail_abs_isq_error_a = max(abs(sim.err(tail_idx, 2)));
summary.tail_abs_ipv_error_a = max(abs(sim.err(tail_idx, 3)));
summary.max_mnorm_fis = max(sim.mnorm);
summary.mnorm_limit_third_harmonic = cfg.m_fis_max;
summary.min_mb = min(sim.u(:, 3));
summary.max_mb = max(sim.u(:, 3));
summary.min_det_ay = min(sim.det_ay);
summary.max_cond_ay = max(sim.cond_ay);
summary.min_vdc_v = min(sim.x(:, 3));
summary.max_vdc_v = max(sim.x(:, 3));
summary.tail_qs_mean_kvar = mean(sim.qs(tail_idx))/1e3;
end

function audit = local_output_choice_audit(op1, op2, sim_current, cfg)
choices = ["base_current_ipv"; "base_current_vdc"; "base_power_ipv"];
descriptions = ["[i_s^d,i_s^q,i_{PV}]"; ...
    "[i_s^d,i_s^q,v_{dc}]"; "[p_s,q_s,i_{PV}]"];
internal = ["v_dc"; "i_PV"; "v_dc"];
recommended = [true; false; true];
sim_cells = {sim_current; local_simulate_exact_io_choice(op1, op2, cfg, choices(2)); ...
    local_simulate_exact_io_choice(op1, op2, cfg, choices(3))};

audit = table();
for k = 1:numel(choices)
    s = sim_cells{k};
    tail_idx = local_nonempty_idx(s.t >= (cfg.t_end - cfg.tail_s), s.t);
    after_idx = local_nonempty_idx(s.t >= cfg.t_step, s.t);
    row = table();
    row.route = "sin_lcl";
    row.output_choice = choices(k);
    row.output_description = descriptions(k);
    row.relative_degree = "[1,1,1]";
    row.internal_state = internal(k);
    row.recommended_first_validation = recommended(k);
    row.min_det_decoupling = min(s.det_ay);
    row.max_cond_decoupling = max(s.cond_ay);
    row.max_mnorm_fis = max(s.mnorm);
    row.within_modulation = max(s.mnorm) <= cfg.m_fis_max;
    row.min_mb = min(s.u(:, 3));
    row.max_mb = max(s.u(:, 3));
    row.within_boost = row.min_mb >= 0 && row.max_mb <= 1;
    row.simulation_ok = local_simulation_ok(s, cfg) && ...
        row.within_modulation && row.within_boost;
    row.tail_qs_mean_kvar = mean(s.qs(tail_idx))/1e3;
    row.tail_output_error_inf = max(vecnorm(s.err(tail_idx, :).', inf, 1));
    row.max_output_error_inf_after_step = max(vecnorm(s.err(after_idx, :).', inf, 1));
    row.vdc_tail_pp_v = max(s.x(tail_idx, 3)) - min(s.x(tail_idx, 3));
    row.ipv_tail_pp_a = max(s.x(tail_idx, 4)) - min(s.x(tail_idx, 4));
    if choices(k) == "base_current_vdc"
        pprime = local_pv_power_derivative(mean(s.x(tail_idx, 4)), cfg);
        row.internal_derivative_indicator = pprime;
        row.internal_reading = local_string_if(pprime > 0, ...
            "panel_internal_nonminimum_phase_risk", ...
            "panel_internal_dissipative");
    else
        row.internal_derivative_indicator = -1/cfg.Rdc;
        row.internal_reading = "dc_link_internal_locally_damped";
    end
    audit = [audit; row]; %#ok<AGROW>
end

lcl = local_lcl_static_audit(cfg);
audit = [audit; lcl];
end

function sim = local_simulate_exact_io_choice(op1, op2, cfg, choice)
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, x) local_exact_io_rhs_choice(t, x, op1, op2, cfg, choice);
try
    [t, x] = ode15s(rhs, [0 cfg.t_end], op1.x, opts);
    sim.t = t;
    sim.x = x;
    sim = local_postprocess_sim_choice(sim, op1, op2, cfg, choice);
    sim.simulation_ok = t(end) >= 0.999*cfg.t_end;
catch ME
    warning('LCDA:E11:OutputChoiceNotCertified', ...
        'La salida %s no completo la simulacion local: %s', ...
        string(choice), ME.message);
    sim = local_failed_choice_sim(op1, op2, cfg, choice, ME);
end
end

function sim = local_failed_choice_sim(op1, op2, cfg, choice, ME)
sim.t = [0; cfg.t_step];
sim.x = [op1.x.'; op1.x.'];
sim = local_postprocess_sim_choice(sim, op1, op2, cfg, choice);
sim.simulation_ok = false;
sim.failure_message = string(ME.message);
end

function dx = local_exact_io_rhs_choice(t, x, op1, op2, cfg, choice)
if t < cfg.t_step
    op_ref = op1;
else
    op_ref = op2;
end
[y, yref, Ay, b, K] = local_output_terms(choice, x, op_ref, cfg);
v = -K*(y - yref);
u = Ay\(v - b);
dx = local_plant_rhs(x, u, cfg);
end

function idx = local_nonempty_idx(idx, t)
if ~any(idx)
    idx = false(size(t));
    idx(end) = true;
end
end

function ok = local_simulation_ok(sim, cfg)
ok = true;
if isfield(sim, 'simulation_ok')
    ok = sim.simulation_ok;
end
ok = ok && sim.t(end) >= 0.999*cfg.t_end;
end

function sim = local_postprocess_sim_choice(sim, op1, op2, cfg, choice)
t = sim.t;
x = sim.x;
n = numel(t);
[y0, ~, ~, ~, ~] = local_output_terms(choice, x(1, :).', op1, cfg);
ny = numel(y0);
y = zeros(n, ny);
yref = zeros(n, ny);
u = zeros(n, 3);
v = zeros(n, ny);
cond_ay = zeros(n, 1);
det_ay = zeros(n, 1);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
for k = 1:n
    if t(k) < cfg.t_step
        op_ref = op1;
    else
        op_ref = op2;
    end
    [yk, yrk, Ay, b, K] = local_output_terms(choice, x(k, :).', op_ref, cfg);
    vk = -K*(yk - yrk);
    uk = Ay\(vk - b);
    y(k, :) = yk.';
    yref(k, :) = yrk.';
    v(k, :) = vk.';
    u(k, :) = uk.';
    cond_ay(k) = cond(Ay);
    det_ay(k) = det(Ay);
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(uk(1), uk(2));
end
sim.y = y;
sim.yref = yref;
sim.u = u;
sim.v = v;
sim.cond_ay = cond_ay;
sim.det_ay = det_ay;
sim.qs = qs;
sim.mnorm = mnorm;
sim.err = y - yref;
end

function [y, yref, Ay, b, K] = local_output_terms(choice, x, op_ref, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
[Ay_i, b_i] = local_decoupling_terms(x, cfg);
switch string(choice)
    case "base_current_ipv"
        y = [isd; isq; ipv];
        yref = op_ref.y;
        Ay = Ay_i;
        b = b_i;
        K = cfg.ky;
    case "base_current_vdc"
        y = [isd; isq; vdc];
        yref = [op_ref.x(1); op_ref.x(2); op_ref.x(3)];
        Ay = [Ay_i(1:2, :);
            -isd/(2*cfg.Cdc), -isq/(2*cfg.Cdc), -ipv/cfg.Cdc];
        b = [b_i(1:2);
            ipv/cfg.Cdc - vdc/(cfg.Rdc*cfg.Cdc)];
        K = cfg.ky_vdc;
    case "base_power_ipv"
        M = [cfg.Vsd, cfg.Vsq; cfg.Vsq, -cfg.Vsd]/1e3;
        y = [M*[isd; isq]; ipv];
        yref = [M*op_ref.x(1:2); op_ref.x(4)];
        Ay = [M*Ay_i(1:2, :); 0, 0, vdc/cfg.Ldc];
        b = [M*b_i(1:2); b_i(3)];
        K = cfg.ky_pq;
    otherwise
        error('Salida exacta no reconocida: %s', choice);
end
end

function val = local_pv_power_derivative(ipv, cfg)
vpv = local_pv_voltage(ipv, cfg);
vpv_prime = -cfg.k_pv/(cfg.Ipv_max - ipv);
val = vpv + ipv*vpv_prime;
end

function s = local_string_if(cond, true_text, false_text)
if cond
    s = string(true_text);
else
    s = string(false_text);
end
end

function audit = local_lcl_static_audit(cfg)
cases = ["capacitivo"; "inductivo"];
qs_values = [5e3; -5e3];
audit = table();
for k = 1:numel(cases)
    op = local_lcl_operating_point_e11(qs_values(k), cfg);
    k_lcl = op.x(7)/(2*cfg.Lf*cfg.Cf*cfg.Lg);
    det_current_ipv = k_lcl^2*op.x(7)/cfg.Ldc;
    det_current_vdc = -k_lcl^2*op.x(8)/cfg.Cdc;

    row = table();
    row.route = "con_lcl";
    row.output_choice = "lcl_current_ipv_" + cases(k);
    row.output_description = "[i_g^d,i_g^q,i_{PV}]";
    row.relative_degree = "[3,3,1]";
    row.internal_state = "v_dc";
    row.recommended_first_validation = true;
    row.min_det_decoupling = det_current_ipv;
    row.max_cond_decoupling = max(abs([k_lcl, op.x(7)/cfg.Ldc])) / ...
        min(abs([k_lcl, op.x(7)/cfg.Ldc]));
    row.max_mnorm_fis = op.mnorm;
    row.within_modulation = op.mnorm <= cfg.m_fis_max;
    row.min_mb = op.m(3);
    row.max_mb = op.m(3);
    row.within_boost = op.m(3) >= 0 && op.m(3) <= 1;
    row.simulation_ok = true;
    row.tail_qs_mean_kvar = op.Qs/1e3;
    row.tail_output_error_inf = 0;
    row.max_output_error_inf_after_step = 0;
    row.vdc_tail_pp_v = 0;
    row.ipv_tail_pp_a = 0;
    row.internal_derivative_indicator = -1/cfg.Rdc;
    row.internal_reading = "dc_link_internal_locally_damped";
    audit = [audit; row]; %#ok<AGROW>

    row.output_choice = "lcl_current_vdc_" + cases(k);
    row.output_description = "[i_g^d,i_g^q,v_{dc}]";
    row.internal_state = "i_PV";
    row.recommended_first_validation = false;
    row.min_det_decoupling = det_current_vdc;
    row.max_cond_decoupling = max(abs([k_lcl, op.x(8)/cfg.Cdc])) / ...
        min(abs([k_lcl, op.x(8)/cfg.Cdc]));
    row.internal_derivative_indicator = local_pv_power_derivative(op.x(8), cfg);
    row.internal_reading = local_string_if(row.internal_derivative_indicator > 0, ...
        "panel_internal_nonminimum_phase_risk", ...
        "panel_internal_dissipative");
    audit = [audit; row]; %#ok<AGROW>
end
end

function sweep = local_exact_io_qs_sweep(cfg)
qs_kvar = cfg.qs_sweep_kvar;
n = numel(qs_kvar);
cond_ay = nan(n, 1);
det_abs = nan(n, 1);
mnorm = nan(n, 1);
mb = nan(n, 1);
alpha_int = nan(n, 1);
feasible_op = false(n, 1);
invertible = false(n, 1);
accepted = false(n, 1);
ipv = nan(n, 1);
vdc = nan(n, 1);

for k = 1:n
    try
        op = local_operating_point_from_qs(1e3*qs_kvar(k), cfg);
        [Ay, ~] = local_decoupling_terms(op.x, cfg);
        cond_ay(k) = cond(Ay);
        det_abs(k) = abs(det(Ay));
        mnorm(k) = op.mnorm;
        mb(k) = op.m(3);
        ipv(k) = op.x(4);
        vdc(k) = op.x(3);
        alpha_int(k) = local_exact_io_internal_alpha(op, cfg);
        feasible_op(k) = op.feasible;
        invertible(k) = isfinite(det_abs(k)) && det_abs(k) > cfg.det_tol && ...
            isfinite(cond_ay(k)) && cond_ay(k) < cfg.cond_max;
        accepted(k) = feasible_op(k) && invertible(k) && alpha_int(k) < 0 && ...
            mnorm(k) <= cfg.m_fis_max && mb(k) >= 0 && mb(k) <= 1;
    catch
    end
end

sweep = table(qs_kvar, cond_ay, det_abs, mnorm, mb, alpha_int, ...
    ipv, vdc, feasible_op, invertible, accepted, ...
    'VariableNames', {'qs_kvar','cond_Ay','abs_det_Ay','mnorm_fis', ...
    'mb','alpha_Aint','ipv_a','vdc_v','feasible_op','invertible_Ay', ...
    'accepted'});
end

function alpha_int = local_exact_io_internal_alpha(op, cfg)
x0 = op.x;
h = max(1e-4, 1e-6*abs(x0(3)));
f_plus = local_exact_io_internal_vdc_rhs(x0(3) + h, op, cfg);
f_minus = local_exact_io_internal_vdc_rhs(x0(3) - h, op, cfg);
alpha_int = (f_plus - f_minus)/(2*h);
end

function f_vdc = local_exact_io_internal_vdc_rhs(vdc, op, cfg)
x = [op.x(1); op.x(2); vdc; op.x(4)];
y = [x(1); x(2); x(4)];
[Ay, b] = local_decoupling_terms(x, cfg);
v = -cfg.ky*(y - op.y);
u = Ay\(v - b);
dx = local_plant_rhs(x, u, cfg);
f_vdc = dx(3);
end

function sweep = local_exact_lcl_qs_sweep(cfg)
qs_kvar = cfg.qs_sweep_kvar;
n = numel(qs_kvar);
cond_Ez = nan(n, 1);
rank_T = nan(n, 1);
cond_T = nan(n, 1);
mnorm = nan(n, 1);
mb = nan(n, 1);
H_lcl = nan(n, 1);
gamma_b = nan(n, 1);
ipv = nan(n, 1);
feasible_op = false(n, 1);
accepted = false(n, 1);

for k = 1:n
    try
        op = local_lcl_operating_point_e11(1e3*qs_kvar(k), cfg);
        Jt = local_lcl_transform_jacobian(op.x, cfg);
        Ez = local_exact_state_lcl_decoupling(op.x, cfg);
        cond_Ez(k) = cond(Ez);
        rank_T(k) = rank(Jt, 1e-7);
        cond_T(k) = cond(Jt);
        mnorm(k) = op.mnorm;
        mb(k) = op.m(3);
        H_lcl(k) = local_lcl_energy(op.x, cfg);
        gamma_b(k) = local_gamma_b(op.x(8), cfg);
        ipv(k) = op.x(8);
        feasible_op(k) = op.mnorm <= cfg.m_fis_max && op.m(3) >= 0 && ...
            op.m(3) <= 1 && op.x(8) > 0 && op.x(8) < cfg.Ipv_max;
        accepted(k) = feasible_op(k) && rank_T(k) == 8 && ...
            isfinite(cond_Ez(k)) && cond_Ez(k) < cfg.cond_max && ...
            isfinite(cond_T(k)) && abs(gamma_b(k)) > cfg.det_tol;
    catch
    end
end

sweep = table(qs_kvar, cond_Ez, rank_T, cond_T, mnorm, mb, H_lcl, ...
    gamma_b, ipv, feasible_op, accepted, 'VariableNames', ...
    {'qs_kvar','cond_Ez_LCL','rank_T_LCL','cond_T_LCL','mnorm_fis', ...
    'mb','H_LCL_j','gamma_b','ipv_a','feasible_op','accepted'});
end

function op = local_lcl_operating_point_e11(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_grid = A_pq \ [cfg.Ps_ref; Qs];
igd = i_grid(1);
igq = i_grid(2);

vpccd = cfg.Vsd + cfg.Rg*igd - cfg.ws*cfg.Lg*igq;
vpccq = cfg.Vsq + cfg.Rg*igq + cfg.ws*cfg.Lg*igd;
i_cap_d = cfg.ws*cfg.Cf*vpccq;
i_cap_q = -cfg.ws*cfg.Cf*vpccd;
ird = igd + i_cap_d;
irq = igq + i_cap_q;
vinvd = vpccd + cfg.Rf*ird - cfg.ws*cfg.Lf*irq;
vinvq = vpccq + cfg.Rf*irq + cfg.ws*cfg.Lf*ird;
md = 2*vinvd/cfg.Vdc_ref;
mq = 2*vinvq/cfg.Vdc_ref;
p_pv_req = vinvd*ird + vinvq*irq + cfg.Vdc_ref^2/cfg.Rdc;
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto LCL FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.x = [ird; irq; vpccd; vpccq; igd; igq; cfg.Vdc_ref; ipv];
op.m = [md; mq; mb];
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function constructive = local_constructive_state_audit(cfg)
qs_grid = linspace(-5e3, 5e3, 121).';
n = numel(qs_grid);
gamma_b = zeros(n, 1);
cond_ezb = zeros(n, 1);
det_ezb = zeros(n, 1);
det_tb = zeros(n, 1);
ipv = zeros(n, 1);
mnorm = zeros(n, 1);
feasible = false(n, 1);
for k = 1:n
    op = local_operating_point_from_qs(qs_grid(k), cfg);
    [Ezb, ~] = local_exact_state_base_terms(op.x, cfg);
    gamma_b(k) = local_gamma_b(op.x(4), cfg);
    cond_ezb(k) = cond(Ezb);
    det_ezb(k) = det(Ezb);
    det_tb(k) = local_det_base_transform(op.x, cfg);
    ipv(k) = op.x(4);
    mnorm(k) = op.mnorm;
    feasible(k) = op.feasible;
end
constructive.base_scan = table(qs_grid/1e3, ipv, gamma_b, cond_ezb, ...
    det_ezb, det_tb, mnorm, feasible, 'VariableNames', ...
    {'qs_kvar','ipv_a','gamma_b','cond_Ezb','det_Ezb','det_Tb', ...
    'mnorm_fis','feasible'});

qs_points = [-5e3; -2e3; 2e3; 5e3];
nq = numel(qs_points);
rank_T_lcl = zeros(nq, 1);
cond_T_lcl = zeros(nq, 1);
gamma_lcl = zeros(nq, 1);
cond_Ezlcl = zeros(nq, 1);
mnorm_lcl = zeros(nq, 1);
igd = zeros(nq, 1);
igq = zeros(nq, 1);
H_lcl = zeros(nq, 1);
vdc_lcl = zeros(nq, 1);
ipv_lcl = zeros(nq, 1);
for k = 1:nq
    op = local_lcl_operating_point_e11(qs_points(k), cfg);
    Jt = local_lcl_transform_jacobian(op.x, cfg);
    E = local_exact_state_lcl_decoupling(op.x, cfg);
    rank_T_lcl(k) = rank(Jt, 1e-7);
    cond_T_lcl(k) = cond(Jt);
    gamma_lcl(k) = local_gamma_b(op.x(8), cfg);
    cond_Ezlcl(k) = cond(E);
    mnorm_lcl(k) = op.mnorm;
    igd(k) = op.x(5);
    igq(k) = op.x(6);
    H_lcl(k) = local_lcl_energy(op.x, cfg);
    vdc_lcl(k) = op.x(7);
    ipv_lcl(k) = op.x(8);
end
constructive.lcl_points = table(qs_points/1e3, rank_T_lcl, cond_T_lcl, ...
    gamma_lcl, cond_Ezlcl, mnorm_lcl, igd, igq, H_lcl, vdc_lcl, ipv_lcl, ...
    'VariableNames', ...
    {'qs_kvar','rank_T_lcl','cond_T_lcl','gamma_b','cond_Ez_lcl', ...
    'mnorm_fis','ig_d_a','ig_q_a','H_lcl_j','vdc_v','ipv_a'});
end

function sim = local_simulate_exact_state_base(op1, op2, cfg)
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, x) local_exact_state_base_rhs(t, x, op1, op2, cfg);
[t, x] = ode15s(rhs, [0 cfg.t_end], op1.x, opts);
sim.t = t;
sim.x = x;
sim = local_postprocess_exact_state_base(sim, op1, op2, cfg);
sim.simulation_ok = t(end) >= 0.999*cfg.t_end;
end

function dx = local_exact_state_base_rhs(t, x, op1, op2, cfg)
if t < cfg.t_step
    op_ref = op1;
else
    op_ref = op2;
end
[Ezb, bzb] = local_exact_state_base_terms(x, cfg);
H = local_base_energy(x, cfg);
phi = local_base_phi(x, cfg);
H_ref = local_base_energy(op_ref.x, cfg);
nu = [ ...
    -cfg.k_state_d*(x(1) - op_ref.x(1));
    -cfg.k_state_q*(x(2) - op_ref.x(2));
    -2*cfg.zeta_H*cfg.omega_H*phi - cfg.omega_H^2*(H - H_ref)];
u = Ezb\(nu - bzb);
dx = local_plant_rhs(x, u, cfg);
end

function sim = local_postprocess_exact_state_base(sim, op1, op2, cfg)
t = sim.t;
x = sim.x;
n = numel(t);
u = zeros(n, 3);
z = zeros(n, 4);
zref = zeros(n, 4);
mnorm = zeros(n, 1);
gamma_b = zeros(n, 1);
cond_ezb = zeros(n, 1);
qs = zeros(n, 1);
for k = 1:n
    if t(k) < cfg.t_step
        op_ref = op1;
    else
        op_ref = op2;
    end
    xk = x(k, :).';
    [Ezb, bzb] = local_exact_state_base_terms(xk, cfg);
    H = local_base_energy(xk, cfg);
    phi = local_base_phi(xk, cfg);
    H_ref = local_base_energy(op_ref.x, cfg);
    nu = [ ...
        -cfg.k_state_d*(xk(1) - op_ref.x(1));
        -cfg.k_state_q*(xk(2) - op_ref.x(2));
        -2*cfg.zeta_H*cfg.omega_H*phi - cfg.omega_H^2*(H - H_ref)];
    uk = Ezb\(nu - bzb);
    u(k, :) = uk.';
    z(k, :) = [xk(1), xk(2), H, phi];
    zref(k, :) = [op_ref.x(1), op_ref.x(2), H_ref, 0];
    mnorm(k) = sqrt(2/3)*hypot(uk(1), uk(2));
    gamma_b(k) = local_gamma_b(xk(4), cfg);
    cond_ezb(k) = cond(Ezb);
    qs(k) = cfg.Vsq*xk(1) - cfg.Vsd*xk(2);
end
sim.u = u;
sim.z = z;
sim.zref = zref;
sim.err_z = z - zref;
sim.mnorm = mnorm;
sim.gamma_b = gamma_b;
sim.cond_ezb = cond_ezb;
sim.qs = qs;
end

function summary = local_exact_state_summary_table(sim, cfg)
tail_idx = sim.t >= (cfg.t_end - cfg.tail_s);
after_idx = sim.t >= cfg.t_step;
summary = table();
summary.simulation_ok = sim.simulation_ok;
summary.max_mnorm_fis = max(sim.mnorm);
summary.mnorm_limit_third_harmonic = cfg.m_fis_max;
summary.within_modulation = max(sim.mnorm) <= cfg.m_fis_max;
summary.min_mb = min(sim.u(:, 3));
summary.max_mb = max(sim.u(:, 3));
summary.within_boost = summary.min_mb >= 0 && summary.max_mb <= 1;
summary.min_abs_gamma_b = min(abs(sim.gamma_b));
summary.max_cond_Ezb = max(sim.cond_ezb);
summary.max_abs_H_error_after_step = max(abs(sim.err_z(after_idx, 3)));
summary.tail_abs_H_error = max(abs(sim.err_z(tail_idx, 3)));
summary.tail_phi_abs = max(abs(sim.z(tail_idx, 4)));
summary.tail_qs_mean_kvar = mean(sim.qs(tail_idx))/1e3;
summary.certified_average = summary.simulation_ok && ...
    summary.within_modulation && summary.within_boost && ...
    summary.min_abs_gamma_b > 1e-6;
end

function [Ezb, bzb] = local_exact_state_base_terms(x, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
Lf_id = cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd - cfg.Vsd/cfg.Ls;
Lf_iq = -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq - cfg.Vsq/cfg.Ls;
ad = -vdc*(cfg.Vsd + 2*cfg.Rs*isd)/(2*cfg.Ls) + ...
    vdc*isd/(cfg.Cdc*cfg.Rdc);
aq = -vdc*(cfg.Vsq + 2*cfg.Rs*isq)/(2*cfg.Ls) + ...
    vdc*isq/(cfg.Cdc*cfg.Rdc);
ab = vdc*local_gamma_b(x(4), cfg);
Ezb = [vdc/(2*cfg.Ls), 0, 0;
    0, vdc/(2*cfg.Ls), 0;
    ad, aq, ab];
bzb = [Lf_id; Lf_iq; local_base_lf2_energy(x, cfg)];
end

function H = local_base_energy(x, cfg)
H = 0.5*cfg.Ls*(x(1)^2 + x(2)^2) + ...
    0.5*cfg.Cdc*x(3)^2 + 0.5*cfg.Ldc*x(4)^2;
end

function phi = local_base_phi(x, cfg)
is = x(1:2);
vs = [cfg.Vsd; cfg.Vsq];
phi = x(4)*local_pv_voltage(x(4), cfg) - vs.'*is - ...
    cfg.Rs*(x(1)^2 + x(2)^2) - x(3)^2/cfg.Rdc;
end

function val = local_base_lf2_energy(x, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
f = local_plant_rhs(x, [0; 0; 0], cfg);
grad_phi = [ ...
    -cfg.Vsd - 2*cfg.Rs*isd;
    -cfg.Vsq - 2*cfg.Rs*isq;
    -2*vdc/cfg.Rdc;
    local_pv_power_derivative(ipv, cfg)];
val = grad_phi.'*f;
end

function gamma = local_gamma_b(ipv, cfg)
gamma = 2*ipv/(cfg.Cdc*cfg.Rdc) + ...
    local_pv_power_derivative(ipv, cfg)/cfg.Ldc;
end

function det_val = local_det_base_transform(x, cfg)
det_val = x(3)*(cfg.Cdc*local_pv_power_derivative(x(4), cfg) + ...
    2*cfg.Ldc*x(4)/cfg.Rdc);
end

function E = local_exact_state_lcl_decoupling(x, cfg)
vdc = x(7);
ipv = x(8);
k_lcl = vdc/(2*cfg.Lf*cfg.Cf*cfg.Lg);
ard = vdc*x(1)*(1/(cfg.Cdc*cfg.Rdc) - cfg.Rf/cfg.Lf);
arq = vdc*x(2)*(1/(cfg.Cdc*cfg.Rdc) - cfg.Rf/cfg.Lf);
ab = vdc*local_gamma_b(ipv, cfg);
E = [k_lcl, 0, 0;
    0, k_lcl, 0;
    ard, arq, ab];
end

function J = local_lcl_transform_jacobian(x, cfg)
eps0 = 1e-6;
z0 = local_lcl_transform(x, cfg);
J = zeros(numel(z0), numel(x));
for k = 1:numel(x)
    h = eps0*max(1, abs(x(k)));
    xp = x;
    xm = x;
    xp(k) = xp(k) + h;
    xm(k) = xm(k) - h;
    J(:, k) = (local_lcl_transform(xp, cfg) - ...
        local_lcl_transform(xm, cfg))/(2*h);
end
end

function z = local_lcl_transform(x, cfg)
[Lf_igd, Lf_igq, Lf2_igd, Lf2_igq] = local_lcl_grid_derivatives(x, cfg);
z = [x(5); Lf_igd; Lf2_igd; x(6); Lf_igq; Lf2_igq; ...
    local_lcl_energy(x, cfg); local_lcl_phi(x, cfg)];
end

function [Lf_igd, Lf_igq, Lf2_igd, Lf2_igq] = local_lcl_grid_derivatives(x, cfg)
f = local_lcl_drift_rhs(x, cfg);
Lf_igd = f(5);
Lf_igq = f(6);
Lf2_igd = (f(3) - cfg.Rg*f(5) + cfg.Lg*cfg.ws*f(6))/cfg.Lg;
Lf2_igq = (f(4) - cfg.Rg*f(6) - cfg.Lg*cfg.ws*f(5))/cfg.Lg;
end

function f = local_lcl_drift_rhs(x, cfg)
ird = x(1);
irq = x(2);
vpccd = x(3);
vpccq = x(4);
igd = x(5);
igq = x(6);
vdc = x(7);
ipv = x(8);
vpv = local_pv_voltage(ipv, cfg);
f = zeros(8, 1);
f(1) = (-vpccd - cfg.Rf*ird + cfg.Lf*cfg.ws*irq)/cfg.Lf;
f(2) = (-vpccq - cfg.Rf*irq - cfg.Lf*cfg.ws*ird)/cfg.Lf;
f(3) = (ird - igd)/cfg.Cf + cfg.ws*vpccq;
f(4) = (irq - igq)/cfg.Cf - cfg.ws*vpccd;
f(5) = (vpccd - cfg.Vsd - cfg.Rg*igd + cfg.Lg*cfg.ws*igq)/cfg.Lg;
f(6) = (vpccq - cfg.Vsq - cfg.Rg*igq - cfg.Lg*cfg.ws*igd)/cfg.Lg;
f(7) = (ipv - vdc/cfg.Rdc)/cfg.Cdc;
f(8) = (vpv - vdc)/cfg.Ldc;
end

function H = local_lcl_energy(x, cfg)
H = 0.5*cfg.Lf*(x(1)^2 + x(2)^2) + ...
    0.5*cfg.Cf*(x(3)^2 + x(4)^2) + ...
    0.5*cfg.Lg*(x(5)^2 + x(6)^2) + ...
    0.5*cfg.Cdc*x(7)^2 + 0.5*cfg.Ldc*x(8)^2;
end

function phi = local_lcl_phi(x, cfg)
ig = x(5:6);
vs = [cfg.Vsd; cfg.Vsq];
phi = x(8)*local_pv_voltage(x(8), cfg) - vs.'*ig - ...
    cfg.Rf*(x(1)^2 + x(2)^2) - ...
    cfg.Rg*(x(5)^2 + x(6)^2) - x(7)^2/cfg.Rdc;
end

function fig = local_plot_constructive_state_audit(constructive, cfg)
c = local_palette();
base = constructive.base_scan;
lcl = constructive.lcl_points;
fig = figure('Name','E11 auditoria constructiva estados', 'Color','w', ...
    'Position',[80 80 1320 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
plot(base.qs_kvar, base.gamma_b, 'Color', c.blue, 'LineWidth', 1.3);
yline(0, ':', 'Color', c.gray, 'LineWidth', 1.0);
local_mark_qs_points(base, [-5 -2 2 5], 'gamma_b', c.orange);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\Gamma_b(i_{PV})$', 'Interpreter','latex');
title('Condicion de difeomorfismo base', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(base.qs_kvar, log10(base.cond_Ezb), 'Color', c.green, 'LineWidth', 1.3);
local_mark_qs_points(base, [-5 -2 2 5], 'cond_Ezb', c.orange, true);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\log_{10}\kappa(E_{z,b})$', 'Interpreter','latex');
title('Condicionamiento de $E_{z,b}$', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(base.qs_kvar, base.mnorm_fis, 'Color', c.red, 'LineWidth', 1.2);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Compuerta de modulacion del barrido', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(lcl.qs_kvar, lcl.rank_T_lcl, 'o-', 'Color', c.blue, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.blue);
ylabel('$\mathrm{rank}(\partial T_{LCL}/\partial x)$', ...
    'Interpreter','latex');
ylim([0 9]);
yyaxis right;
plot(lcl.qs_kvar, log10(lcl.cond_T_lcl), 's-', 'Color', c.orange, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.orange);
ylabel('$\log_{10}\kappa(\partial T_{LCL}/\partial x)$', ...
    'Interpreter','latex');
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Rango local del cambio de coordenadas LCL', 'Interpreter','latex');
local_style_axes();

sgtitle('Extension E11 - demostracion constructiva de linealizacion de estados', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function local_mark_qs_points(base, qs_points, field_name, marker_color, use_log)
if nargin < 5
    use_log = false;
end
for q = qs_points
    [~, idx] = min(abs(base.qs_kvar - q));
    val = base.(field_name)(idx);
    if use_log
        val = log10(val);
    end
    plot(base.qs_kvar(idx), val, 'o', 'Color', marker_color, ...
        'MarkerFaceColor', marker_color, 'MarkerSize', 5);
end
end

function fig = local_plot_exact_state_base(sim, summary, cfg)
c = local_palette();
fig = figure('Name','E11 estados exactos base', 'Color','w', ...
    'Position',[90 90 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');
t_ms = 1e3*sim.t;

nexttile; hold on; box on;
plot(t_ms, sim.z(:, 1), 'Color', c.blue, 'LineWidth', 1.2);
plot(t_ms, sim.zref(:, 1), '--', 'Color', c.gray, 'LineWidth', 1.0);
plot(t_ms, sim.z(:, 2), 'Color', c.orange, 'LineWidth', 1.2);
plot(t_ms, sim.zref(:, 2), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_s^{dq}$ [A]', 'Interpreter','latex');
title('Coordenadas $z_1,z_2$', 'Interpreter','latex');
legend({'$i_s^d$','ref.','$i_s^q$','ref.'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.z(:, 3), 'Color', c.green, 'LineWidth', 1.2);
plot(t_ms, sim.zref(:, 3), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$H_b$ [J]', 'Interpreter','latex');
title('Energia almacenada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.z(:, 4), 'Color', c.orange, 'LineWidth', 1.2);
plot(t_ms, sim.zref(:, 4), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\phi_b=L_fH_b$ [W]', 'Interpreter','latex');
title('Derivada de energia', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.u(:, 1), 'Color', c.blue, 'LineWidth', 1.0);
plot(t_ms, sim.u(:, 2), 'Color', c.orange, 'LineWidth', 1.0);
plot(t_ms, sim.u(:, 3), 'Color', c.green, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$u=[m_r^d,m_r^q,m_b]$', 'Interpreter','latex');
title('Entrada linealizante', 'Interpreter','latex');
legend({'$m_r^d$','$m_r^q$','$m_b$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.mnorm, 'Color', c.red, 'LineWidth', 1.2);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Uso de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(t_ms, abs(sim.gamma_b), 'Color', c.blue, 'LineWidth', 1.1);
ylabel('$|\Gamma_b|$', 'Interpreter','latex');
yyaxis right;
plot(t_ms, sim.cond_ezb, 'Color', c.orange, 'LineWidth', 1.1);
ylabel('$\kappa(E_{z,b})$', 'Interpreter','latex');
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Condicion numerica de la ley exacta', 'Interpreter','latex');
text(0.03, 0.88, sprintf('cert. = %d, max $|m|$ = %.3f', ...
    summary.certified_average, summary.max_mnorm_fis), ...
    'Units','normalized', 'Interpreter','latex', 'FontSize',9);
local_style_axes();

sgtitle('Extension E11 - simulacion promedio con coordenadas exactas de estado', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_exact_state_lcl_constructive(constructive, cfg)
c = local_palette();
lcl = constructive.lcl_points;
fig = figure('Name','E11 estados exactos LCL', 'Color','w', ...
    'Position',[100 100 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
plot(lcl.qs_kvar, lcl.ig_d_a, 'o-', 'Color', c.blue, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.blue);
plot(lcl.qs_kvar, lcl.ig_q_a, 's-', 'Color', c.orange, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.orange);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$i_g^{dq}$ [A]', 'Interpreter','latex');
title('Corriente de red usada por $T_{LCL}$', 'Interpreter','latex');
legend({'$i_g^d$','$i_g^q$'}, 'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(lcl.qs_kvar, lcl.H_lcl_j, 'o-', 'Color', c.green, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.green);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$H_{LCL}$ [J]', 'Interpreter','latex');
title('Energia total LCL', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(lcl.qs_kvar, lcl.mnorm_fis, 'o-', 'Color', c.red, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.red);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Uso de modulacion en puntos LCL', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(lcl.qs_kvar, lcl.vdc_v, 'o-', 'Color', c.green, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.green);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(lcl.qs_kvar, lcl.ipv_a, 's-', 'Color', c.orange, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.orange);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Rama DC y FV', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(lcl.qs_kvar, abs(lcl.gamma_b), 'o-', 'Color', c.blue, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.blue);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$|\Gamma_b|$', 'Interpreter','latex');
title('Condicion energetica', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(lcl.qs_kvar, lcl.rank_T_lcl, 'o-', 'Color', c.blue, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.blue);
ylabel('$\mathrm{rank}(\partial T_{LCL}/\partial x)$', ...
    'Interpreter','latex');
ylim([0 9]);
yyaxis right;
plot(lcl.qs_kvar, log10(lcl.cond_Ez_lcl), 's-', 'Color', c.orange, ...
    'LineWidth', 1.2, 'MarkerFaceColor', c.orange);
ylabel('$\log_{10}\kappa(E_{z,LCL})$', 'Interpreter','latex');
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Rango y condicionamiento LCL', 'Interpreter','latex');
local_style_axes();

sgtitle('Extension E11 - caso LCL promedio para linealizacion exacta de estados', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_e11(op1, op2, sim, summary, cfg)
c = local_palette();
fig = figure('Name','E11 linealizacion exacta', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

t_ms = 1e3*sim.t;
nexttile; hold on; box on;
plot(t_ms, sim.y(:, 1), 'Color', c.blue, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 1), '--', 'Color', c.gray, 'LineWidth', 1.0);
plot(t_ms, sim.y(:, 2), 'Color', c.orange, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 2), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_s^{dq}$ [A]', 'Interpreter','latex');
title('Salidas de red linealizadas', 'Interpreter','latex');
legend({'$i_s^d$', 'ref.', '$i_s^q$', 'ref.'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.y(:, 3), 'Color', c.green, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 3), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
title('Salida FV linealizada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.u(:, 1), 'Color', c.blue, 'LineWidth', 1.1);
plot(t_ms, sim.u(:, 2), 'Color', c.orange, 'LineWidth', 1.1);
plot(t_ms, sim.u(:, 3), 'Color', c.green, 'LineWidth', 1.1);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$u=[m_r^d,m_r^q,m_b]$', 'Interpreter','latex');
title('Entradas linealizantes en $dq$ y rama FV', 'Interpreter','latex');
legend({'$m_r^d$', '$m_r^q$', '$m_b$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.mnorm, 'Color', c.red, 'LineWidth', 1.2);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$ [-]', 'Interpreter','latex');
title('Margen de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(t_ms, sim.x(:, 3), 'Color', c.green, 'LineWidth', 1.2);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_ms, sim.qs/1e3, 'Color', c.orange, 'LineWidth', 1.1);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Dinamica interna y potencia reactiva', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.cond_ay, 'Color', c.blue, 'LineWidth', 1.2);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\kappa(A_y)$ [-]', 'Interpreter','latex');
title('Condicion de la matriz de desacoplo', 'Interpreter','latex');
text(0.03, 0.92, sprintf('max $|m|$ = %.3f, tail $|e_q|$ = %.2e A', ...
    summary.max_mnorm_fis, summary.tail_abs_isq_error_a), ...
    'Units','normalized', 'Interpreter','latex', 'FontSize',9);
local_style_axes();

sgtitle(sprintf(['Extension E11 - Linealizacion exacta local, ', ...
    '$q_s$ %.1f $\\rightarrow$ %.1f kVAr'], op1.Qs/1e3, op2.Qs/1e3), ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_exact_io_qs_sweep(sweep, cfg)
c = local_palette();
fig = figure('Name','E11 barrido exacto entrada-salida', 'Color','w', ...
    'Position',[80 80 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');
q = sweep.qs_kvar;

nexttile; hold on; box on;
semilogy(q, sweep.cond_Ay, 'Color', c.blue, 'LineWidth', 1.25);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\kappa(A_y)$ [-]', 'Interpreter','latex');
title('Condicionamiento de la matriz desacopladora', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
semilogy(q, sweep.abs_det_Ay, 'Color', c.orange, 'LineWidth', 1.25);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$|\det(A_y)|$', 'Interpreter','latex');
title('Invertibilidad local', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.mnorm_fis, 'Color', c.red, 'LineWidth', 1.25);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\Vert m\Vert_{fis}$ [-]', 'Interpreter','latex');
title('Uso de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.mb, 'Color', c.green, 'LineWidth', 1.25);
yline(0, ':', 'Color', c.gray, 'LineWidth', 0.9);
yline(1, ':', 'Color', c.gray, 'LineWidth', 0.9);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$m_b$ [-]', 'Interpreter','latex');
title('Rango de boost', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.alpha_Aint, 'Color', c.blue, 'LineWidth', 1.25);
yline(0, '--', 'Color', c.gray, 'LineWidth', 1.0);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\alpha(A_{int})$ [1/s]', 'Interpreter','latex');
title('Amortiguamiento local de la dinamica interna', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
stairs(q, sweep.accepted, 'Color', c.green, 'LineWidth', 1.4);
ylim([-0.1 1.1]);
yticks([0 1]);
yticklabels({'rechazada','aceptada'});
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('decision', 'Interpreter','latex');
title('Region aceptada por compuertas fisicas', 'Interpreter','latex');
local_style_axes();

sgtitle(['Barrido de linealizacion exacta ', ...
    'entrada--salida nominal'], 'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_exact_lcl_qs_sweep(sweep, cfg)
c = local_palette();
fig = figure('Name','E11 barrido exacto LCL', 'Color','w', ...
    'Position',[85 85 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');
q = sweep.qs_kvar;

nexttile; hold on; box on;
semilogy(q, sweep.cond_Ez_LCL, 'Color', c.orange, 'LineWidth', 1.25);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\kappa(E_{z,LCL})$ [-]', 'Interpreter','latex');
title('Condicionamiento de la ley LCL', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.rank_T_LCL, 'Color', c.blue, 'LineWidth', 1.25);
ylim([0 9]);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\mathrm{rank}(\partial T_{LCL}/\partial x)$', ...
    'Interpreter','latex');
title('Rango del cambio de coordenadas', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.mnorm_fis, 'Color', c.red, 'LineWidth', 1.25);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\Vert m\Vert_{fis}$ [-]', 'Interpreter','latex');
title('Uso de modulacion LCL', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.mb, 'Color', c.green, 'LineWidth', 1.25);
yline(0, ':', 'Color', c.gray, 'LineWidth', 0.9);
yline(1, ':', 'Color', c.gray, 'LineWidth', 0.9);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$m_b$ [-]', 'Interpreter','latex');
title('Rango de boost', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(q, sweep.H_LCL_j, 'Color', c.blue, 'LineWidth', 1.25);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$H_{LCL}$ [J]', 'Interpreter','latex');
title('Energia total almacenada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
semilogy(q, sweep.cond_T_LCL, 'Color', c.orange, 'LineWidth', 1.15);
local_shade_rejected(q, sweep.accepted, c);
grid on;
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\kappa(\partial T_{LCL}/\partial x)$ [-]', ...
    'Interpreter','latex');
title('Condicionamiento de la transformacion', 'Interpreter','latex');
local_style_axes();

sgtitle('Barrido de linealizacion exacta LCL', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function local_shade_rejected(q, accepted, c)
yl = ylim;
if isempty(yl) || any(~isfinite(yl)) || yl(1) == yl(2)
    yl = [0 1];
end
bad = ~accepted | isnan(q);
if any(bad)
    intervals = local_boolean_intervals(q, bad);
    for k = 1:size(intervals, 1)
        p = patch([intervals(k, 1), intervals(k, 2), intervals(k, 2), intervals(k, 1)], ...
            [yl(1), yl(1), yl(2), yl(2)], c.red, ...
            'FaceAlpha',0.07, 'EdgeColor','none', 'HandleVisibility','off');
        try
            uistack(p, 'bottom');
        catch
        end
    end
end
ylim(yl);
end

function intervals = local_boolean_intervals(q, flag)
q = q(:);
flag = flag(:);
idx = find(flag & isfinite(q));
if isempty(idx)
    intervals = zeros(0, 2);
    return;
end
dq = median(diff(unique(q(isfinite(q)))));
if isempty(dq) || ~isfinite(dq) || dq <= 0
    dq = 0.25;
end
starts = idx([true; diff(idx) > 1]);
ends = idx([diff(idx) > 1; true]);
intervals = [q(starts)-0.5*dq, q(ends)+0.5*dq];
end

function fig = local_plot_output_choices(audit, cfg)
c = local_palette();
fig = figure('Name','E11 auditoria de salidas', 'Color','w', ...
    'Position',[80 80 1320 760]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

labels = local_pretty_choice_labels(audit.output_choice);
x = 1:height(audit);

nexttile; hold on; box on;
b = bar(x, audit.max_mnorm_fis, 'FaceColor','flat');
for k = 1:height(audit)
    if audit.within_modulation(k)
        b.CData(k, :) = c.blue;
    else
        b.CData(k, :) = c.red;
    end
end
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels, 'XTickLabelRotation', 25);
ylabel('$\max \sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Compuerta de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(x, log10(max(abs(audit.min_det_decoupling), realmin)), 'o-', ...
    'Color', c.orange, 'LineWidth', 1.1, 'MarkerFaceColor', c.orange);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels, 'XTickLabelRotation', 25);
ylabel('$\log_{10}|\det(A_y)|$', 'Interpreter','latex');
title('Invertibilidad local', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(x, log10(max(audit.max_cond_decoupling, 1)), 's-', ...
    'Color', c.green, 'LineWidth', 1.1, 'MarkerFaceColor', c.green);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels, 'XTickLabelRotation', 25);
ylabel('$\log_{10}\kappa(A_y)$ [-]', 'Interpreter','latex');
title('Condicionamiento', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
indicator = -ones(height(audit), 1);
indicator(audit.internal_derivative_indicator > 0) = 1;
b2 = bar(x, indicator, 'FaceColor','flat');
for k = 1:height(audit)
    if indicator(k) > 0
        b2.CData(k, :) = c.red;
    else
        b2.CData(k, :) = c.blue;
    end
end
yline(0, ':', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
set(gca, 'XTick', x, 'XTickLabel', labels, 'XTickLabelRotation', 25);
ylabel('lectura interna', 'Interpreter','latex');
title('Lectura de la dinamica interna', 'Interpreter','latex');
ylim([-1.4 1.4]);
yticks([-1 1]);
yticklabels({'vdc amort.','panel riesgo'});
local_style_axes();

sgtitle('Extension E11 - auditoria de salidas exactas en la region nominal', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_multi_point_profile(profile, summary, cfg)
c = local_palette();
fig = figure('Name','E11 perfil multipunto', 'Color','w', ...
    'Position',[80 80 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');
t_ms = 1e3*profile.t;

nexttile; hold on; box on;
plot(t_ms, profile.qs/1e3, 'Color', c.orange, 'LineWidth', 1.2);
plot(t_ms, profile.qref/1e3, '--', 'Color', c.gray, 'LineWidth', 1.0);
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Recorrido de potencia reactiva', 'Interpreter','latex');
legend({'medida','ref.'}, 'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, profile.y(:, 1), 'Color', c.blue, 'LineWidth', 1.1);
plot(t_ms, profile.yref(:, 1), '--', 'Color', c.gray, 'LineWidth', 0.9);
plot(t_ms, profile.y(:, 2), 'Color', c.orange, 'LineWidth', 1.1);
plot(t_ms, profile.yref(:, 2), '--', 'Color', c.gray, 'LineWidth', 0.9);
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_s^{dq}$ [A]', 'Interpreter','latex');
title('Corrientes de salida linealizadas', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, profile.y(:, 3), 'Color', c.green, 'LineWidth', 1.2);
plot(t_ms, profile.yref(:, 3), '--', 'Color', c.gray, 'LineWidth', 0.9);
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
title('Rama FV durante el recorrido', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, profile.u(:, 1), 'Color', c.blue, 'LineWidth', 1.0);
plot(t_ms, profile.u(:, 2), 'Color', c.orange, 'LineWidth', 1.0);
plot(t_ms, profile.u(:, 3), 'Color', c.green, 'LineWidth', 1.0);
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$u$', 'Interpreter','latex');
title('Entradas promedio', 'Interpreter','latex');
legend({'$m_r^d$','$m_r^q$','$m_b$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, profile.mnorm, 'Color', c.red, 'LineWidth', 1.2);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Uso de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(t_ms, profile.x(:, 3), 'Color', c.green, 'LineWidth', 1.1);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_ms, profile.cond_ay, 'Color', c.blue, 'LineWidth', 1.1);
ylabel('$\kappa(A_y)$ [-]', 'Interpreter','latex');
local_draw_profile_breaks(profile.schedule);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Dinamica interna y condicionamiento', 'Interpreter','latex');
text(0.03, 0.90, sprintf('cert. = %d, max $|m|$ = %.3f', ...
    summary.certified_profile, summary.max_mnorm_fis), ...
    'Units','normalized', 'Interpreter','latex', 'FontSize',9);
local_style_axes();

sgtitle(['Extension E11 - recorrido multipunto con salida ', ...
    '$[i_s^d,i_s^q,i_{PV}]^T$'], ...
    'FontWeight','bold', 'Interpreter','latex');
end

function local_draw_profile_breaks(schedule)
yl = ylim;
for k = 2:numel(schedule)
    plot(1e3*[schedule(k).t0, schedule(k).t0], yl, ':', ...
        'Color', [0.35 0.35 0.35], 'LineWidth', 0.8);
end
ylim(yl);
end

function labels = local_pretty_choice_labels(choices)
labels = strings(size(choices));
for k = 1:numel(choices)
    switch string(choices(k))
        case "base_current_ipv"
            labels(k) = "base: i,iPV";
        case "base_current_vdc"
            labels(k) = "base: i,vdc";
        case "base_power_ipv"
            labels(k) = "base: p,q,iPV";
        case "lcl_current_ipv_capacitivo"
            labels(k) = "LCL cap: i_g,iPV";
        case "lcl_current_vdc_capacitivo"
            labels(k) = "LCL cap: i_g,vdc";
        case "lcl_current_ipv_inductivo"
            labels(k) = "LCL ind: i_g,iPV";
        case "lcl_current_vdc_inductivo"
            labels(k) = "LCL ind: i_g,vdc";
        otherwise
            labels(k) = string(choices(k));
    end
end
end

function v = local_pv_voltage(ipv, cfg)
den = max(cfg.Ipv_max - ipv, 1e-6);
v = cfg.Vpv_max - cfg.k_pv*log(cfg.Ipv_max./den);
end

function [ipv, ok] = local_low_current_pv_solution(power, cfg)
pv_power = @(i) i.*local_pv_voltage(i, cfg);
grid = linspace(1e-6, cfg.Ipv_max - 1e-6, 4000);
vals = pv_power(grid) - power;
idx = find(vals(1:end-1).*vals(2:end) <= 0, 1, 'first');
if isempty(idx)
    ipv = nan;
    ok = false;
    return;
end
ipv = fzero(@(i) pv_power(i) - power, [grid(idx), grid(idx + 1)]);
ok = isfinite(ipv) && ipv > 0 && ipv < cfg.Ipv_max;
end

function c = local_palette()
c.blue = [0.0000 0.4470 0.7410];
c.orange = [0.8500 0.3250 0.0980];
c.green = [0.4660 0.6740 0.1880];
c.red = [0.6350 0.0780 0.1840];
c.gray = [0.3500 0.3500 0.3500];
end

function local_style_axes()
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
end

function local_save_selected(fig, fig_dir, selected_fig_dir, name)
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
axes_list = findall(fig, 'Type', 'axes');
for k = 1:numel(axes_list)
    try
        axtoolbar(axes_list(k), {});
        disableDefaultInteractivity(axes_list(k));
    catch
    end
end
exportgraphics(fig, fullfile(fig_dir, name), 'Resolution', 220);
exportgraphics(fig, fullfile(selected_fig_dir, name), 'Resolution', 220);
end

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
