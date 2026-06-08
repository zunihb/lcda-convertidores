%% VALIDATE_LCL_EXACT_STATE_SWITCHED
% Validacion realizable de la linealizacion exacta de estados LCL.
%
% La ley se evalua sobre senales dq filtradas, se discretiza a Ts = 20 us,
% usa retencion de orden cero, retardo computacional de una muestra y satura
% tanto moduladoras como rama boost antes de entrar al NPP conmutado.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'exact_lcl_switched');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op1 = local_lcl_operating_point(5e3, cfg);
op2 = local_lcl_operating_point(4.5e3, cfg);

fprintf('Exacta LCL promedio/discreta: %.1f -> %.1f kVAr\n', ...
    op1.Qs/1e3, op2.Qs/1e3);
avg = local_run_average_candidate(op1, op2, cfg);

fprintf('Exacta LCL conmutada/discreta: %.1f -> %.1f kVAr\n', ...
    op1.Qs/1e3, op2.Qs/1e3);
sw = local_run_switched_candidate(op1, op2, cfg);

summary = local_summary_table(avg, sw, op1, op2, cfg);
writetable(summary, fullfile(out_dir, 'exact_lcl_switched_validation_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'exact_lcl_switched_validation_summary.csv'));

fig = local_plot_candidate(avg, sw, summary, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'exact_lcl_switched_validation_e11.png');

fig = local_plot_last_cycle(sw, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'exact_lcl_switched_last_cycle_e11.png');

fprintf('Validacion exacta LCL conmutada generada en:\n  %s\n', out_dir);
disp(summary);

function cfg = local_default_config()
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vs_peak_phase = cfg.Vs_rms_phase*sqrt(2);
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.Vdc_ref = 650;

cfg.Rf = 0.25;
cfg.Lf = 7.5e-3;
cfg.Rg = 0.25;
cfg.Lg = 7.5e-3;
cfg.Cf = 2.2e-6;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;

cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.m_fis_max = 2/sqrt(3);

cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.zero_sequence_mode = "third_harmonic";

cfg.t_end = 0.12;
cfg.t_step = 0.020;
cfg.tail_s = 0.040;
cfg.zoom_s = 0.020;
cfg.dt = 2e-6;
cfg.Ts_ctrl = 20e-6;
cfg.filter_tau = 2.0e-3;

cfg.omega_i = 1800;
cfg.zeta_H = 0.85;
cfg.omega_H = 22;
cfg.fd_eps = 2e-6;
end

function op = local_lcl_operating_point(Qs, cfg)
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
[ipv, vpv] = local_panel_point_from_power(p_pv_req, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.x = [ird; irq; vpccd; vpccq; igd; igq; cfg.Vdc_ref; ipv];
op.m = [md; mq; mb];
op.y = [igd; igq; ipv];
op.H = local_lcl_energy(op.x, cfg);
op.phi = local_lcl_phi(op.x, cfg);
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function tr = local_run_average_candidate(op1, op2, cfg)
t = (0:cfg.dt:cfg.t_end).';
n = numel(t);
x = zeros(n, 8);
xhat = zeros(n, 8);
u_applied = zeros(n, 3);
u_cmd = zeros(n, 3);
sat = false(n, 1);
x(1, :) = op1.x.';
xhat(1, :) = op1.x.';
u_apply = op1.m;
u_pending = op1.m;
sample_count = max(1, round(cfg.Ts_ctrl/cfg.dt));
for k = 1:n-1
    if mod(k-1, sample_count) == 0
        u_apply = u_pending;
        op_ref = local_ref_op(t(k), op1, op2, cfg);
        [u_new, sat_k] = local_exact_lcl_control(xhat(k, :).', op_ref, cfg);
        u_pending = u_new;
        sat(k) = sat_k;
    end
    u_applied(k, :) = u_apply.';
    dx = local_lcl_average_rhs(x(k, :).', u_apply, cfg);
    x_next = x(k, :).' + cfg.dt*dx;
    x_next(7) = max(x_next(7), 1);
    x_next(8) = min(max(x_next(8), 1e-6), 0.999999*cfg.Ipv_max);
    x(k+1, :) = x_next.';
    xmeas = x(k+1, :).';
    xhat(k+1, :) = local_filter_state(xhat(k, :).', xmeas, cfg).';
    u_cmd(k, :) = u_pending.';
end
u_applied(end, :) = u_applied(end-1, :);
u_cmd(end, :) = u_cmd(end-1, :);
sat(end) = sat(end-1);
tr = local_postprocess_average(t, x, xhat, u_applied, u_cmd, sat, op1, op2, cfg);
end

function tr = local_run_switched_candidate(op1, op2, cfg)
t = (0:cfg.dt:cfg.t_end).';
n = numel(t);
x = zeros(n, 12);
xhat = zeros(n, 8);
u_applied = zeros(n, 3);
u_cmd = zeros(n, 3);
sat = false(n, 1);
theta0 = 0;
kabc = sqrt(2/3);
ir0 = local_dq_to_abc_vec(op1.x(1), op1.x(2), theta0, kabc);
vc0 = local_dq_to_abc_vec(op1.x(3), op1.x(4), theta0, kabc);
ig0 = local_dq_to_abc_vec(op1.x(5), op1.x(6), theta0, kabc);
x(1, :) = [ir0; vc0; ig0; cfg.Vdc_ref/2; cfg.Vdc_ref/2; op1.x(8)].';
xhat(1, :) = op1.x.';
u_apply = op1.m;
u_pending = op1.m;
sample_count = max(1, round(cfg.Ts_ctrl/cfg.dt));
for k = 1:n-1
    if mod(k-1, sample_count) == 0
        u_apply = u_pending;
        op_ref = local_ref_op(t(k), op1, op2, cfg);
        [u_new, sat_k] = local_exact_lcl_control(xhat(k, :).', op_ref, cfg);
        u_pending = u_new;
        sat(k) = sat_k;
    end
    u_applied(k, :) = u_apply.';
    dx = local_lcl_switched_rhs(t(k), x(k, :).', u_apply, cfg);
    x_next = x(k, :).' + cfg.dt*dx;
    x_next(10) = max(x_next(10), 1);
    x_next(11) = max(x_next(11), 1);
    x_next(12) = min(max(x_next(12), 1e-6), 0.999999*cfg.Ipv_max);
    x(k+1, :) = x_next.';
    xmeas = local_measure_switched_state(t(k+1), x(k+1, :).', cfg);
    xhat(k+1, :) = local_filter_state(xhat(k, :).', xmeas, cfg).';
    u_cmd(k, :) = u_pending.';
end
u_applied(end, :) = u_applied(end-1, :);
u_cmd(end, :) = u_cmd(end-1, :);
sat(end) = sat(end-1);
tr = local_postprocess_switched(t, x, xhat, u_applied, u_cmd, sat, op1, op2, cfg);
end

function op_ref = local_ref_op(t, op1, op2, cfg)
if t < cfg.t_step
    op_ref = op1;
else
    op_ref = op2;
end
end

function xhat_next = local_filter_state(xhat, xmeas, cfg)
a = min(1, cfg.dt/cfg.filter_tau);
xhat_next = xhat + a*(xmeas - xhat);
xhat_next(7) = max(xhat_next(7), 1);
xhat_next(8) = min(max(xhat_next(8), 1e-6), 0.999999*cfg.Ipv_max);
end

function [u_sat, saturated] = local_exact_lcl_control(xhat, op_ref, cfg)
[E, b] = local_exact_lcl_terms(xhat, cfg);
z = local_lcl_transform(xhat, cfg);
H_ref = local_lcl_energy(op_ref.x, cfg);
nu_d = -3*cfg.omega_i*z(3) - 3*cfg.omega_i^2*z(2) - ...
    cfg.omega_i^3*(z(1) - op_ref.x(5));
nu_q = -3*cfg.omega_i*z(6) - 3*cfg.omega_i^2*z(5) - ...
    cfg.omega_i^3*(z(4) - op_ref.x(6));
nu_H = -2*cfg.zeta_H*cfg.omega_H*z(8) - ...
    cfg.omega_H^2*(z(7) - H_ref);
u_raw = E\([nu_d; nu_q; nu_H] - b);
[u_sat, saturated] = local_saturate_u(u_raw, cfg);
end

function [u, saturated] = local_saturate_u(u, cfg)
u0 = u;
mnorm = sqrt(2/3)*hypot(u(1), u(2));
if mnorm > cfg.m_fis_max
    u(1:2) = u(1:2)*(cfg.m_fis_max/mnorm);
end
u(3) = min(max(u(3), 0), 1);
saturated = any(abs(u - u0) > 1e-10);
end

function [E, b] = local_exact_lcl_terms(x, cfg)
vdc = x(7);
ipv = x(8);
k_lcl = vdc/(2*cfg.Lf*cfg.Cf*cfg.Lg);
ard = vdc*x(1)*(1/(cfg.Cdc*cfg.Rdc) - cfg.Rf/cfg.Lf);
arq = vdc*x(2)*(1/(cfg.Cdc*cfg.Rdc) - cfg.Rf/cfg.Lf);
ab = vdc*local_gamma_b(ipv, cfg);
E = [k_lcl, 0, 0;
    0, k_lcl, 0;
    ard, arq, ab];
b = [local_lf3_igd(x, cfg);
    local_lf3_igq(x, cfg);
    local_lf2_energy(x, cfg)];
end

function val = local_lf3_igd(x, cfg)
f = local_lcl_drift_rhs(x, cfg);
val = local_grad_dot(@(xx) local_lcl_grid_derivatives(xx, cfg, 1), x, f, cfg);
end

function val = local_lf3_igq(x, cfg)
f = local_lcl_drift_rhs(x, cfg);
val = local_grad_dot(@(xx) local_lcl_grid_derivatives(xx, cfg, 2), x, f, cfg);
end

function val = local_lf2_energy(x, cfg)
f = local_lcl_drift_rhs(x, cfg);
val = local_grad_dot(@(xx) local_lcl_phi(xx, cfg), x, f, cfg);
end

function val = local_grad_dot(fun, x, vec, cfg)
grad = zeros(1, numel(x));
for j = 1:numel(x)
    h = cfg.fd_eps*max(1, abs(x(j)));
    xp = x; xm = x;
    xp(j) = xp(j) + h;
    xm(j) = xm(j) - h;
    grad(j) = (fun(xp) - fun(xm))/(2*h);
end
val = grad*vec;
end

function val = local_lcl_grid_derivatives(x, cfg, which_component)
f = local_lcl_drift_rhs(x, cfg);
if which_component == 1
    val = (f(3) - cfg.Rg*f(5) + cfg.Lg*cfg.ws*f(6))/cfg.Lg;
else
    val = (f(4) - cfg.Rg*f(6) - cfg.Lg*cfg.ws*f(5))/cfg.Lg;
end
end

function z = local_lcl_transform(x, cfg)
f = local_lcl_drift_rhs(x, cfg);
Lf_igd = f(5);
Lf_igq = f(6);
Lf2_igd = local_lcl_grid_derivatives(x, cfg, 1);
Lf2_igq = local_lcl_grid_derivatives(x, cfg, 2);
z = [x(5); Lf_igd; Lf2_igd; x(6); Lf_igq; Lf2_igq; ...
    local_lcl_energy(x, cfg); local_lcl_phi(x, cfg)];
end

function dx = local_lcl_average_rhs(x, u, cfg)
ird = x(1); irq = x(2); vpccd = x(3); vpccq = x(4);
igd = x(5); igq = x(6); vdc = x(7);
ipv = min(max(x(8), 0), 0.999999*cfg.Ipv_max);
md = u(1); mq = u(2); mb = u(3);
vpv = local_pv_voltage(ipv, cfg);
dx = zeros(8, 1);
dx(1) = (0.5*md*vdc - cfg.Rf*ird - vpccd + cfg.ws*cfg.Lf*irq)/cfg.Lf;
dx(2) = (0.5*mq*vdc - cfg.Rf*irq - vpccq - cfg.ws*cfg.Lf*ird)/cfg.Lf;
dx(3) = (ird - igd - cfg.ws*cfg.Cf*vpccq)/cfg.Cf;
dx(4) = (irq - igq + cfg.ws*cfg.Cf*vpccd)/cfg.Cf;
dx(5) = (vpccd - cfg.Rg*igd - cfg.Vsd + cfg.ws*cfg.Lg*igq)/cfg.Lg;
dx(6) = (vpccq - cfg.Rg*igq - cfg.Vsq - cfg.ws*cfg.Lg*igd)/cfg.Lg;
dx(7) = ((1-mb)*ipv - 0.5*(md*ird + mq*irq) - vdc/cfg.Rdc)/cfg.Cdc;
dx(8) = (vpv - (1-mb)*vdc)/cfg.Ldc;
end

function f = local_lcl_drift_rhs(x, cfg)
f = local_lcl_average_rhs(x, [0; 0; 0], cfg);
end

function dx = local_lcl_switched_rhs(t, x, u, cfg)
ir = x(1:3);
vc = x(4:6);
ig = x(7:9);
vdc1 = max(x(10), 1);
vdc2 = max(x(11), 1);
ipv = min(max(x(12), 0), 0.999999*cfg.Ipv_max);
theta = cfg.ws*t;
vgrid = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); ...
    sin(theta + 2*pi/3)];
m = local_modulator_abc(theta, u(1), u(2), cfg.zero_sequence_mode);
tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
s_rp = m > tri_p;
s_rn = m < tri_n;
v_pole = s_rp*vdc1 - s_rn*vdc2;
T_ln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
vr = T_ln*v_pole;
dir = (vr - cfg.Rf*ir - vc)/cfg.Lf;
dvc = (ir - ig)/cfg.Cf;
dig = (vc - cfg.Rg*ig - vgrid)/cfg.Lg;
tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t, 0.5);
mb = min(max(u(3), 0), 1);
sb = mb > tri_b;
iD = (1 - sb)*ipv;
idcp = s_rp.'*ir;
idcn = s_rn.'*ir;
C_fisico = 2*cfg.Cdc;
dvdc1 = (iD - idcp - vdc1/(cfg.Rdc/2))/C_fisico;
dvdc2 = (iD - idcn - vdc2/(cfg.Rdc/2))/C_fisico;
dipv = (local_pv_voltage(ipv, cfg) - (1 - sb)*(vdc1 + vdc2))/cfg.Ldc;
dx = [dir; dvc; dig; dvdc1; dvdc2; dipv];
end

function xmeas = local_measure_switched_state(t, x, cfg)
theta = cfg.ws*t;
[ird, irq] = local_abc_to_dq(x(1:3), theta);
[vpccd, vpccq] = local_abc_to_dq(x(4:6), theta);
[igd, igq] = local_abc_to_dq(x(7:9), theta);
xmeas = [ird; irq; vpccd; vpccq; igd; igq; x(10)+x(11); x(12)];
end

function tr = local_postprocess_average(t, x, xhat, u, ucmd, sat, op1, op2, cfg)
tr.kind = "promedio";
tr.t = t;
tr.x = x;
tr.xhat = xhat;
tr.u = u;
tr.ucmd = ucmd;
tr.saturated = sat;
tr.ird = x(:, 1); tr.irq = x(:, 2);
tr.vpccd = x(:, 3); tr.vpccq = x(:, 4);
tr.igd = x(:, 5); tr.igq = x(:, 6);
tr.vdc = x(:, 7); tr.ipv = x(:, 8);
tr.qs = cfg.Vsq*tr.igd - cfg.Vsd*tr.igq;
tr.ps = cfg.Vsd*tr.igd + cfg.Vsq*tr.igq;
tr.qref = local_qref_trace(t, op1, op2, cfg);
tr.mnorm = sqrt(2/3)*hypot(u(:, 1), u(:, 2));
end

function tr = local_postprocess_switched(t, x, xhat, u, ucmd, sat, op1, op2, cfg)
tr.kind = "conmutado";
tr.t = t;
tr.x = x;
tr.xhat = xhat;
tr.u = u;
tr.ucmd = ucmd;
tr.saturated = sat;
tr.ira = x(:,1); tr.irb = x(:,2); tr.irc = x(:,3);
tr.vpcca = x(:,4); tr.vpccb = x(:,5); tr.vpccc = x(:,6);
tr.iga = x(:,7); tr.igb = x(:,8); tr.igc = x(:,9);
tr.vdc = x(:,10) + x(:,11); tr.vnp = x(:,10) - x(:,11);
tr.ipv = x(:,12);
n = numel(t);
tr.ird = zeros(n, 1); tr.irq = zeros(n, 1);
tr.vpccd = zeros(n, 1); tr.vpccq = zeros(n, 1);
tr.igd = zeros(n, 1); tr.igq = zeros(n, 1);
tr.ma = zeros(n, 1); tr.sa = zeros(n, 1);
for k = 1:n
    theta = cfg.ws*t(k);
    [tr.ird(k), tr.irq(k)] = local_abc_to_dq(x(k, 1:3).', theta);
    [tr.vpccd(k), tr.vpccq(k)] = local_abc_to_dq(x(k, 4:6).', theta);
    [tr.igd(k), tr.igq(k)] = local_abc_to_dq(x(k, 7:9).', theta);
    m = local_modulator_abc(theta, u(k, 1), u(k, 2), cfg.zero_sequence_mode);
    tr.ma(k) = m(1);
    tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    tr.sa(k) = double(m(1) > tri_p) - double(m(1) < tri_n);
end
tr.qs = cfg.Vsq*tr.igd - cfg.Vsd*tr.igq;
tr.ps = cfg.Vsd*tr.igd + cfg.Vsq*tr.igq;
tr.qref = local_qref_trace(t, op1, op2, cfg);
tr.mnorm = sqrt(2/3)*hypot(u(:, 1), u(:, 2));
end

function qref = local_qref_trace(t, op1, op2, cfg)
qref = op1.Qs*ones(size(t));
qref(t >= cfg.t_step) = op2.Qs;
end

function summary = local_summary_table(avg, sw, op1, op2, cfg)
row_avg = local_summary_row(avg, op1, op2, cfg);
row_sw = local_summary_row(sw, op1, op2, cfg);
summary = [row_avg; row_sw];
end

function row = local_summary_row(tr, op1, op2, cfg)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
case_name = tr.kind;
Ts_ctrl_us = cfg.Ts_ctrl*1e6;
filter_tau_us = cfg.filter_tau*1e6;
one_sample_delay = true;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
qs_tail_mean_kvar = mean(tr.qs(tail), 'omitnan')/1e3;
qs_tail_error_kvar = abs(qs_tail_mean_kvar - qs_final_kvar);
max_mnorm_fis = max(tr.mnorm, [], 'omitnan');
within_modulation = max_mnorm_fis <= cfg.m_fis_max + 1e-9;
min_mb = min(tr.u(:, 3), [], 'omitnan');
max_mb = max(tr.u(:, 3), [], 'omitnan');
within_boost = min_mb >= -1e-12 && max_mb <= 1 + 1e-12;
min_ipv = min(tr.ipv, [], 'omitnan');
max_ipv = max(tr.ipv, [], 'omitnan');
within_panel = min_ipv > 0 && max_ipv < cfg.Ipv_max;
saturation_fraction = mean(tr.saturated);
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
if tr.kind == "promedio"
    ig_pp_drift_frac = abs(local_slope(tr.t(tail), tr.igd(tail)));
    ir_pp_drift_frac = abs(local_slope(tr.t(tail), tr.ird(tail)));
else
    ig_pp = max(tr.igd(last_cycle)) - min(tr.igd(last_cycle));
    ig_pp_prev = max(tr.igd(prev_cycle)) - min(tr.igd(prev_cycle));
    ir_pp = max(tr.ird(last_cycle)) - min(tr.ird(last_cycle));
    ir_pp_prev = max(tr.ird(prev_cycle)) - min(tr.ird(prev_cycle));
    ig_pp_drift_frac = abs(ig_pp - ig_pp_prev)/max(abs(ig_pp), eps);
    ir_pp_drift_frac = abs(ir_pp - ir_pp_prev)/max(abs(ir_pp), eps);
end
stationary_vdc = abs(vdc_slope_v_per_s) < 15;
if tr.kind == "promedio"
    stationary_grid_current = ig_pp_drift_frac < 25;
    stationary_converter_current = ir_pp_drift_frac < 25;
else
    stationary_grid_current = ig_pp_drift_frac < 0.08;
    stationary_converter_current = ir_pp_drift_frac < 0.08;
end
stationary_qs = qs_tail_error_kvar < 0.35;
no_lcl_excitation = stationary_grid_current && stationary_converter_current;
accepted_candidate = within_modulation && within_boost && within_panel && ...
    stationary_vdc && stationary_qs && no_lcl_excitation && ...
    saturation_fraction < 0.02;
decision = "accepted_switched_candidate";
if case_name == "promedio" && accepted_candidate
    decision = "accepted_average_candidate";
elseif case_name == "promedio"
    decision = "rejected_average_pre_gate";
elseif ~within_modulation
    decision = "rejected_by_modulation";
elseif ~within_boost
    decision = "rejected_by_boost";
elseif ~within_panel
    decision = "rejected_by_panel_domain";
elseif saturation_fraction >= 0.02
    decision = "rejected_by_saturation_activity";
elseif ~no_lcl_excitation
    decision = "rejected_by_lcl_excitation";
elseif ~stationary_qs
    decision = "local_only_tracking_error";
end
row = table(case_name, Ts_ctrl_us, filter_tau_us, one_sample_delay, ...
    qs_initial_kvar, qs_final_kvar, qs_tail_mean_kvar, qs_tail_error_kvar, ...
    max_mnorm_fis, min_mb, max_mb, min_ipv, max_ipv, saturation_fraction, ...
    vdc_slope_v_per_s, ig_pp_drift_frac, ir_pp_drift_frac, ...
    within_modulation, within_boost, within_panel, stationary_vdc, ...
    stationary_qs, no_lcl_excitation, accepted_candidate, decision);
end

function fig = local_plot_candidate(avg, sw, summary, cfg)
c = local_palette();
fig = figure('Name','LCL exacta conmutada validacion', 'Color','w', ...
    'Position',[80 80 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');
tms = avg.t*1e3;

nexttile; hold on; box on; grid on;
plot(tms, avg.qs/1e3, 'Color', c.blue, 'LineWidth', 1.2);
plot(sw.t*1e3, sw.qs/1e3, 'Color', c.orange, 'LineWidth', 1.0);
plot(tms, avg.qref/1e3, '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Seguimiento promedio vs conmutado', 'Interpreter','latex');
legend({'promedio','conmutado','ref.'}, 'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(tms, avg.igd, 'Color', c.blue, 'LineWidth', 1.1);
plot(sw.t*1e3, sw.igd, 'Color', c.orange, 'LineWidth', 0.9);
plot(tms, avg.igq, '--', 'Color', c.blue, 'LineWidth', 1.0);
plot(sw.t*1e3, sw.igq, '--', 'Color', c.orange, 'LineWidth', 0.8);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylabel('$i_g^{dq}$ [A]', 'Interpreter','latex');
title('Corriente de red filtrada/estimada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(tms, avg.mnorm, 'Color', c.blue, 'LineWidth', 1.1);
plot(sw.t*1e3, sw.mnorm, 'Color', c.orange, 'LineWidth', 0.9);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylabel('$\Vert m\Vert_{fis}$ [-]', 'Interpreter','latex');
title('Saturacion de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(tms, avg.u(:, 3), 'Color', c.blue, 'LineWidth', 1.1);
plot(sw.t*1e3, sw.u(:, 3), 'Color', c.orange, 'LineWidth', 0.9);
yline(0, '--', 'Color', c.gray);
yline(1, '--', 'Color', c.gray);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylabel('$m_b$ [-]', 'Interpreter','latex');
title('Saturacion del boost', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(tms, avg.vdc, 'Color', c.blue, 'LineWidth', 1.0);
plot(sw.t*1e3, sw.vdc, 'Color', c.orange, 'LineWidth', 0.9);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Enlace DC', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
stairs(tms, avg.saturated, 'Color', c.blue, 'LineWidth', 1.0);
stairs(sw.t*1e3, sw.saturated, 'Color', c.orange, 'LineWidth', 0.9);
xline(cfg.t_step*1e3, ':', 'Color', c.gray);
ylim([-0.1 1.1]);
ylabel('sat.', 'Interpreter','latex');
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Actividad del saturador', 'Interpreter','latex');
text(0.03, 0.87, "sw: " + summary.decision(2), 'Units','normalized', ...
    'Interpreter','none', 'FontSize',9);
local_style_axes();

sgtitle('Linealizacion exacta LCL con filtro, Ts=20 us y retardo', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_last_cycle(sw, cfg)
c = local_palette();
idx = sw.t >= sw.t(end) - cfg.zoom_s;
t_rel = sw.t(idx) - sw.t(find(idx, 1, 'first'));
fig = figure('Name','LCL exacta conmutada ultimo ciclo', 'Color','w', ...
    'Position',[90 80 1180 900]);
tiledlayout(5, 1, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on; grid on;
plot(t_rel, sw.iga(idx), 'Color', c.red, 'LineWidth', 0.8);
plot(t_rel, sw.ira(idx), 'Color', c.blue, 'LineWidth', 0.8);
ylabel('[A]');
title('Corrientes fase a');
legend({'$i_g^a$','$i_r^a$'}, 'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(t_rel, sw.vpcca(idx), 'Color', c.green, 'LineWidth', 0.8);
ylabel('$v_{pcc}^a$ [V]', 'Interpreter','latex');
title('Tension PCC');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(t_rel, sw.ma(idx), 'Color', c.blue, 'LineWidth', 0.9);
stairs(t_rel, sw.sa(idx), 'Color', c.gray, 'LineWidth', 0.7);
ylim([-1.2 1.2]);
ylabel('$m_a/s_a$', 'Interpreter','latex');
title('Moduladora y estado NPP');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(t_rel, sw.qs(idx)/1e3, 'Color', c.orange, 'LineWidth', 0.8);
plot(t_rel, sw.qref(idx)/1e3, '--', 'Color', c.gray, 'LineWidth', 0.8);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Potencia reactiva');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(t_rel, sw.vdc(idx), 'Color', c.green, 'LineWidth', 0.8);
yyaxis right;
plot(t_rel, sw.ipv(idx), 'Color', c.orange, 'LineWidth', 0.8);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
yyaxis left;
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
xlabel('Tiempo relativo [s]');
title('Enlace DC y rama FV');
local_style_axes();

sgtitle('Ultimo ciclo conmutado de la candidata exacta LCL', ...
    'FontWeight','bold', 'Interpreter','latex');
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

function gamma = local_gamma_b(ipv, cfg)
gamma = 2*ipv/(cfg.Cdc*cfg.Rdc) + ...
    local_pv_power_derivative(ipv, cfg)/cfg.Ldc;
end

function val = local_pv_power_derivative(ipv, cfg)
vpv = local_pv_voltage(ipv, cfg);
vpv_prime = -cfg.k_pv/(cfg.Ipv_max - ipv);
val = vpv + ipv*vpv_prime;
end

function [ipv, vpv] = local_panel_point_from_power(p_req, cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
p_max = local_pv_power(ipv_mpp, cfg);
if p_req > p_max
    error('Potencia requerida %.3f W excede Ppv,max %.3f W.', p_req, p_max);
end
ipv = fzero(@(i) local_pv_power(i, cfg) - p_req, ...
    [0, max(ipv_mpp - 1e-9, 1e-9)]);
vpv = local_pv_voltage(ipv, cfg);
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function [d, q] = local_abc_to_dq(abc, theta)
k = sqrt(2/3);
alpha = k*(abc(1) - 0.5*abc(2) - 0.5*abc(3));
beta = k*(sqrt(3)/2*abc(2) - sqrt(3)/2*abc(3));
d = alpha*sin(theta) - beta*cos(theta);
q = alpha*cos(theta) + beta*sin(theta);
end

function abc = local_dq_to_abc_vec(d, q, theta, k)
abc = [
    k*(d*sin(theta) + q*cos(theta));
    k*(d*sin(theta - 2*pi/3) + q*cos(theta - 2*pi/3));
    k*(d*sin(theta + 2*pi/3) + q*cos(theta + 2*pi/3))
];
end

function m = local_modulator_abc(theta, md, mq, mode)
M_dq = hypot(md, mq);
M_phys = M_dq*sqrt(2/3);
phi = atan2(mq, md);
mr = M_phys*[sin(theta + phi); ...
    sin(theta - 2*pi/3 + phi); ...
    sin(theta + 2*pi/3 + phi)];
if mode == "third_harmonic"
    m = mr + (1/6)*M_phys*sin(3*(theta + phi));
elseif mode == "minmax"
    seq0 = 0.5*(max(mr) + min(mr));
    m = mr - seq0;
else
    error('zero_sequence_mode debe ser "third_harmonic" o "minmax".');
end
end

function s = local_slope(t, y)
t = t(:); y = y(:);
valid = isfinite(t) & isfinite(y);
if nnz(valid) < 2
    s = NaN;
    return;
end
p = polyfit(t(valid) - t(find(valid, 1, 'first')), y(valid), 1);
s = p(1);
end

function c = local_palette()
c.blue = [0.0000 0.4470 0.7410];
c.orange = [0.8500 0.3250 0.0980];
c.green = [0.4660 0.6740 0.1880];
c.red = [0.6350 0.0780 0.1840];
c.gray = [0.3500 0.3500 0.3500];
end

function local_style_axes(xlabel_text)
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
if nargin > 0
    xlabel(xlabel_text);
end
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
