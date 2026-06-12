%% ANALYZE_NPP_PV_LCL_DECOUPLER_SWITCHED
% Primera validacion conmutada cerrada del NPP FV + LCL con desacoplador.
%
% Este script usa el mismo controlador normal promedio del modulo
% lcl_decoupler, pero lo aplica sobre el modelo conmutado LCL. La evidencia se
% debe leer como compuerta nominal: no incluye desbalances ni CIGRE. Al final
% se agrega una compuerta liviana de acople angular con PLLs discretos.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
repo_dir = fullfile(npp_dir, '..', '..');
common_dir = fullfile(npp_dir, 'matlab', 'common');
pll_angle_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source');
pll_catalog_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'catalog');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'lcl_decoupler_switched');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);
addpath(common_dir);
addpath(pll_angle_dir);
addpath(pll_catalog_dir);

cfg = local_default_config();
cases = [
    local_case_spec("capacitivo", 5e3, 2e3)
    local_case_spec("inductivo", -5e3, -2e3)
];

summaries = table();
traces = cell(numel(cases), 1);
for k = 1:numel(cases)
    op1 = local_lcl_operating_point(cases(k).qs_initial, cfg);
    op2 = local_lcl_operating_point(cases(k).qs_final, cfg);
    ctrl_dec = local_controller_from_average(op1, cfg, "con_Kd");
    ctrl_no = local_controller_without_decoupler(op1, cfg);
    fprintf('LCL cerrado conmutado: %s, %.1f -> %.1f kVAr\n', ...
        cases(k).name, op1.Qs/1e3, op2.Qs/1e3);
    tr_dec = local_run_switched_closed_loop(op1, op2, ctrl_dec, cfg);
    tr_no = local_run_switched_closed_loop(op1, op2, ctrl_no, cfg);
    traces{k} = struct('case', cases(k), 'with_kd', tr_dec, ...
        'without_kd', tr_no);
    summaries = [summaries; ...
        local_summary_row(cases(k), op1, op2, ctrl_dec, tr_dec, cfg); ...
        local_summary_row(cases(k), op1, op2, ctrl_no, tr_no, cfg)]; %#ok<AGROW>
end

writetable(summaries, fullfile(out_dir, 'lcl_decoupler_switched_summary.csv'));
writetable(summaries, fullfile(selected_csv_dir, ...
    'lcl_decoupler_switched_summary.csv'));

fig = local_plot_switched_closed_loop(traces, cases, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'lcl_decoupler_switched_cap_ind.png');

fig = local_plot_switched_task_detail(traces, cases, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'lcl_decoupler_switched_task_detail.png');

angle_summary = local_run_angle_source_coupling_gate(cases(1), cfg);
writetable(angle_summary, fullfile(out_dir, 'lcl_pll_coupling_summary.csv'));
writetable(angle_summary, fullfile(selected_csv_dir, ...
    'lcl_pll_coupling_summary.csv'));

fprintf('Validacion LCL conmutada cerrada generada en:\n  %s\n', out_dir);
disp(summaries);
disp(angle_summary);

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
cfg.fd_step = 1e-6;

cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.zero_sequence_mode = "third_harmonic";

cfg.t_end = 0.36;
cfg.t_step = 0.020;
cfg.tail_s = 0.080;
cfg.zoom_s = 0.020;
cfg.max_step = 5e-6;
cfg.rel_tol = 1e-5;
cfg.abs_tol = 1e-7;

cfg.kc_fraction_switched = 0.12;
cfg.Ts_pll = 20e-6;
end

function s = local_case_spec(name, qs_initial, qs_final)
s.name = string(name);
s.qs_initial = qs_initial;
s.qs_final = qs_final;
end

function op = local_lcl_operating_point(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_grid = A_pq \ [cfg.Ps_ref; Qs];
igd = i_grid(1);
igq = i_grid(2);

v_pcc_d = cfg.Vsd + cfg.Rg*igd - cfg.ws*cfg.Lg*igq;
v_pcc_q = cfg.Vsq + cfg.Rg*igq + cfg.ws*cfg.Lg*igd;

i_cap_d = cfg.ws*cfg.Cf*v_pcc_q;
i_cap_q = -cfg.ws*cfg.Cf*v_pcc_d;
i_conv_d = igd + i_cap_d;
i_conv_q = igq + i_cap_q;

v_inv_d = v_pcc_d + cfg.Rf*i_conv_d - cfg.ws*cfg.Lf*i_conv_q;
v_inv_q = v_pcc_q + cfg.Rf*i_conv_q + cfg.ws*cfg.Lf*i_conv_d;

md = 2*v_inv_d/cfg.Vdc_ref;
mq = 2*v_inv_q/cfg.Vdc_ref;
p_conv = v_inv_d*i_conv_d + v_inv_q*i_conv_q;
p_pv_req = p_conv + cfg.Vdc_ref^2/cfg.Rdc;
[ipv, vpv] = local_panel_point_from_power(p_pv_req, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.x = [i_conv_d; i_conv_q; v_pcc_d; v_pcc_q; igd; igq; cfg.Vdc_ref; ipv];
op.m = [md; mq; mb];
op.y = [igd; igq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
end

function ctrl = local_controller_from_average(op, cfg, controller_mode)
lin = local_linear_model(op, cfg);
H0 = -lin.C*(lin.A\lin.B) + lin.D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(lin.A, lin.B, lin.C, lin.D, Kd);
ctrl.mode = string(controller_mode);
ctrl.lin = lin;
ctrl.H0 = H0;
ctrl.Kd = Kd;
ctrl.kcr = kcr;
ctrl.kc = cfg.kc_fraction_switched*kcr;
ctrl.eta0 = Kd\op.m;
end

function ctrl = local_controller_without_decoupler(op, cfg)
lin = local_linear_model(op, cfg);
H0 = -lin.C*(lin.A\lin.B) + lin.D;
Kd = eye(3);
[kcr, ~] = local_find_kcrit(lin.A, lin.B, lin.C, lin.D, Kd);
ctrl.mode = "sin_Kd";
ctrl.lin = lin;
ctrl.H0 = H0;
ctrl.Kd = Kd;
ctrl.kcr = kcr;
ctrl.kc = cfg.kc_fraction_switched*kcr;
ctrl.eta0 = op.m;
end

function lin = local_linear_model(op, cfg)
x0 = op.x;
u0 = op.m;
nx = numel(x0);
nu = numel(u0);
A = zeros(nx, nx);
B = zeros(nx, nu);
for k = 1:nx
    h = cfg.fd_step*max(1, abs(x0(k)));
    xp = x0; xm = x0;
    xp(k) = xp(k) + h;
    xm(k) = xm(k) - h;
    A(:, k) = (local_lcl_average_rhs(xp, u0, cfg) - ...
        local_lcl_average_rhs(xm, u0, cfg))/(2*h);
end
for k = 1:nu
    h = cfg.fd_step*max(1, abs(u0(k)));
    up = u0; um = u0;
    up(k) = up(k) + h;
    um(k) = um(k) - h;
    B(:, k) = (local_lcl_average_rhs(x0, up, cfg) - ...
        local_lcl_average_rhs(x0, um, cfg))/(2*h);
end
C = [0 0 0 0 1 0 0 0;
     0 0 0 0 0 1 0 0;
     0 0 0 0 0 0 0 1];
D = zeros(3, 3);
lin.A = A;
lin.B = B;
lin.C = C;
lin.D = D;
end

function dx = local_lcl_average_rhs(x, u, cfg)
ird = x(1);
irq = x(2);
vpccd = x(3);
vpccq = x(4);
igd = x(5);
igq = x(6);
vdc = x(7);
ipv = min(max(x(8), 0), 0.999999*cfg.Ipv_max);
md = u(1);
mq = u(2);
mb = u(3);
vinvd = 0.5*md*vdc;
vinvq = 0.5*mq*vdc;
vpv = local_pv_voltage(ipv, cfg);
dx = zeros(8, 1);
dx(1) = (vinvd - cfg.Rf*ird - vpccd + cfg.ws*cfg.Lf*irq)/cfg.Lf;
dx(2) = (vinvq - cfg.Rf*irq - vpccq - cfg.ws*cfg.Lf*ird)/cfg.Lf;
dx(3) = (ird - igd - cfg.ws*cfg.Cf*vpccq)/cfg.Cf;
dx(4) = (irq - igq + cfg.ws*cfg.Cf*vpccd)/cfg.Cf;
dx(5) = (vpccd - cfg.Rg*igd - cfg.Vsd + cfg.ws*cfg.Lg*igq)/cfg.Lg;
dx(6) = (vpccq - cfg.Rg*igq - cfg.Vsq - cfg.ws*cfg.Lg*igd)/cfg.Lg;
dx(7) = ((1-mb)*ipv - 0.5*(md*ird + mq*irq) - vdc/cfg.Rdc)/cfg.Cdc;
dx(8) = (vpv - (1-mb)*vdc)/cfg.Ldc;
end

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kd)
kgrid = logspace(-5, 5, 1600);
alpha = zeros(size(kgrid));
for k = 1:numel(kgrid)
    Acl = [A, B*Kd; -kgrid(k)*C, -kgrid(k)*D*Kd];
    alpha(k) = max(real(eig(Acl)));
end
idx = find(alpha(1:end-1) < 0 & alpha(2:end) >= 0, 1, 'first');
if isempty(idx)
    stable_idx = find(alpha < 0, 1, 'last');
    if isempty(stable_idx)
        kcr = nan;
    else
        kcr = kgrid(stable_idx);
    end
else
    fun = @(kc) max(real(eig([A, B*Kd; -kc*C, -kc*D*Kd])));
    kcr = fzero(fun, [kgrid(idx), kgrid(idx + 1)]);
end
scan.k = kgrid;
scan.alpha = alpha;
end

function tr = local_run_switched_closed_loop(op1, op2, ctrl, cfg, angle_source)
if nargin < 5 || isempty(angle_source)
    angle_source = local_oracle_angle_source(cfg);
end
x0 = local_initial_state(op1, ctrl, cfg);
opts = odeset('MaxStep', cfg.max_step, 'RelTol', cfg.rel_tol, ...
    'AbsTol', cfg.abs_tol);
[t, x] = ode15s(@(tt, xx) local_switched_closed_rhs(tt, xx, op1, op2, ...
    ctrl, cfg, angle_source), [0 cfg.t_end], x0, opts);
tr = local_postprocess(t, x, op1, op2, ctrl, cfg, angle_source);
end

function x0 = local_initial_state(op, ctrl, cfg)
theta0 = 0;
k = sqrt(2/3);
ir0 = local_dq_to_abc_vec(op.x(1), op.x(2), theta0, k);
vc0 = local_dq_to_abc_vec(op.x(3), op.x(4), theta0, k);
ig0 = local_dq_to_abc_vec(op.x(5), op.x(6), theta0, k);
x0 = [ir0; vc0; ig0; cfg.Vdc_ref/2; cfg.Vdc_ref/2; op.x(8); ctrl.eta0];
end

function dx = local_switched_closed_rhs(t, x, op1, op2, ctrl, cfg, angle_source)
ir = x(1:3);
vc = x(4:6);
ig = x(7:9);
vdc1 = x(10);
vdc2 = x(11);
ipv = min(max(x(12), 0), 0.999999*cfg.Ipv_max);
eta = x(13:15);

ang = lcda_npp_pv_eval_angle_source(angle_source, t);
theta_grid = ang.theta_grid(1);
theta_ctrl = ang.theta_ctrl(1);
vscale = ang.voltage_scale(1);
vgrid = vscale*cfg.Vs_peak_phase*[sin(theta_grid); ...
    sin(theta_grid - 2*pi/3); sin(theta_grid + 2*pi/3)];
[igd, igq] = local_abc_to_dq(ig, theta_ctrl);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [igd; igq; ipv];
u = ctrl.Kd*eta;
u = local_limit_modulation(u, cfg);

m = local_modulator_abc(theta_ctrl, u(1), u(2), cfg.zero_sequence_mode);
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
deta = ctrl.kc*(yref - y);

dx = [dir; dvc; dig; dvdc1; dvdc2; dipv; deta];
end

function u = local_limit_modulation(u, cfg)
mnorm = sqrt(2/3)*hypot(u(1), u(2));
if mnorm > cfg.m_fis_max
    scale = cfg.m_fis_max/mnorm;
    u(1:2) = scale*u(1:2);
end
u(3) = min(max(u(3), 0), 1);
end

function tr = local_postprocess(t, x, op1, op2, ctrl, cfg, angle_source)
if nargin < 7 || isempty(angle_source)
    angle_source = local_oracle_angle_source(cfg);
end
n = numel(t);
tr.t = t(:);
tr.ira = x(:,1); tr.irb = x(:,2); tr.irc = x(:,3);
tr.vpcca = x(:,4); tr.vpccb = x(:,5); tr.vpccc = x(:,6);
tr.iga = x(:,7); tr.igb = x(:,8); tr.igc = x(:,9);
tr.vdc1 = x(:,10); tr.vdc2 = x(:,11); tr.ipv = x(:,12);
tr.eta = x(:,13:15);
tr.vdc = tr.vdc1 + tr.vdc2;
tr.vnp = tr.vdc1 - tr.vdc2;
tr.vpv = local_pv_voltage(tr.ipv, cfg);
tr.ma = zeros(n, 1); tr.mb_mod = zeros(n, 1); tr.mc = zeros(n, 1);
tr.s_a = zeros(n, 1);
tr.idcp = zeros(n, 1); tr.idcn = zeros(n, 1); tr.iD = zeros(n, 1);
tr.igd = zeros(n, 1); tr.igq = zeros(n, 1); tr.ird = zeros(n, 1);
tr.irq = zeros(n, 1); tr.qs = zeros(n, 1); tr.ps = zeros(n, 1);
tr.mnorm = zeros(n, 1); tr.md = zeros(n, 1); tr.mq = zeros(n, 1);
tr.qref = zeros(n, 1);
ang_trace = lcda_npp_pv_eval_angle_source(angle_source, tr.t);
tr.theta_grid = ang_trace.theta_grid(:);
tr.theta_ctrl = ang_trace.theta_ctrl(:);
tr.omega_grid = ang_trace.omega_grid(:);
tr.omega_ctrl = ang_trace.omega_ctrl(:);
tr.theta_err = ang_trace.theta_err(:);
tr.freq_err_hz = (tr.omega_grid - tr.omega_ctrl)/(2*pi);
for k = 1:n
    theta_ctrl = tr.theta_ctrl(k);
    ig = [tr.iga(k); tr.igb(k); tr.igc(k)];
    ir = [tr.ira(k); tr.irb(k); tr.irc(k)];
    [tr.igd(k), tr.igq(k)] = local_abc_to_dq(ig, theta_ctrl);
    [tr.ird(k), tr.irq(k)] = local_abc_to_dq(ir, theta_ctrl);
    if t(k) < cfg.t_step
        yref = op1.y;
    else
        yref = op2.y;
    end
    tr.qref(k) = cfg.Vsq*yref(1) - cfg.Vsd*yref(2);
    u = local_limit_modulation(ctrl.Kd*tr.eta(k, :).', cfg);
    tr.md(k) = u(1);
    tr.mq(k) = u(2);
    tr.mnorm(k) = sqrt(2/3)*hypot(u(1), u(2));
    m = local_modulator_abc(theta_ctrl, u(1), u(2), cfg.zero_sequence_mode);
    tr.ma(k) = m(1); tr.mb_mod(k) = m(2); tr.mc(k) = m(3);
    tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    s_rp = m > tri_p;
    s_rn = m < tri_n;
    tr.s_a(k) = double(s_rp(1)) - double(s_rn(1));
    tr.idcp(k) = s_rp.'*ir;
    tr.idcn(k) = s_rn.'*ir;
    tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t(k), 0.5);
    sb = u(3) > tri_b;
    tr.iD(k) = (1 - sb)*tr.ipv(k);
    tr.qs(k) = cfg.Vsq*tr.igd(k) - cfg.Vsd*tr.igq(k);
    tr.ps(k) = cfg.Vsd*tr.igd(k) + cfg.Vsq*tr.igq(k);
end
end

function summary = local_run_angle_source_coupling_gate(case_spec, cfg)
op1 = local_lcl_operating_point(case_spec.qs_initial, cfg);
op2 = local_lcl_operating_point(case_spec.qs_final, cfg);
ctrl = local_controller_from_average(op1, cfg, "con_Kd");
sources = local_angle_sources_for_gate(cfg);
summary = table();
for idx = 1:numel(sources)
    fprintf('LCL cerrado + fuente angular: %s\n', sources(idx).tag);
    tr = local_run_switched_closed_loop(op1, op2, ctrl, cfg, ...
        sources(idx).source);
    summary = [summary; local_angle_source_summary_row(case_spec, ...
        sources(idx), op1, op2, ctrl, tr, cfg)]; %#ok<AGROW>
end
end

function sources = local_angle_sources_for_gate(cfg)
t = (0:cfg.Ts_pll:cfg.t_end).';
theta_grid = cfg.ws*t;
omega_grid = cfg.ws*ones(size(t));
vabc = cfg.Vs_peak_phase*[sin(theta_grid), ...
    sin(theta_grid - 2*pi/3), sin(theta_grid + 2*pi/3)];

oracle_source = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'oracle', ...
    'tag', 'oracle_grid', ...
    't', t, ...
    'omega_nom', cfg.ws, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid));

pll_cfg = struct('omega_nom', cfg.ws, 'Ts_pll', cfg.Ts_pll);
rpll_out = lcda_pll_rpll_discrete(t, vabc, pll_cfg);
dsogi_out = lcda_pll_dsogi_fll_discrete(t, vabc, pll_cfg);

rpll_source = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'rpll_discrete', ...
    't', t, ...
    'omega_nom', cfg.ws, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', rpll_out));

dsogi_source = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'dsogi_fll_discrete', ...
    't', t, ...
    'omega_nom', cfg.ws, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', dsogi_out));

sources = [
    struct('tag', "oracle_grid", 'pll_name', "oracle", ...
        'pll_family', "oracle", 'Ts_pll_us', NaN, ...
        'source', oracle_source)
    struct('tag', "rpll_discrete", 'pll_name', "RPLL", ...
        'pll_family', "rpll_discrete", 'Ts_pll_us', cfg.Ts_pll*1e6, ...
        'source', rpll_source)
    struct('tag', "dsogi_fll_discrete", 'pll_name', "DSOGI-FLL", ...
        'pll_family', "dsogi_fll_discrete", 'Ts_pll_us', cfg.Ts_pll*1e6, ...
        'source', dsogi_source)
];
end

function source = local_oracle_angle_source(cfg)
t_ref = (0:cfg.Ts_pll:cfg.t_end).';
source = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'oracle', ...
    'tag', 'oracle_grid', ...
    't', t_ref, ...
    'omega_nom', cfg.ws, ...
    'theta_grid', cfg.ws*t_ref, ...
    'omega_grid', cfg.ws*ones(size(t_ref))));
end

function summary = local_angle_source_summary_row(case_spec, source_item, ...
    op1, op2, ctrl, tr, cfg)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
case_name = case_spec.name;
angle_source_tag = source_item.tag;
pll_name = source_item.pll_name;
pll_family = source_item.pll_family;
Ts_pll_us = source_item.Ts_pll_us;
controller_mode = ctrl.mode;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
theta_tail_rms_deg = rms(tr.theta_err(tail), 'omitnan')*180/pi;
freq_tail_rms_hz = rms(tr.freq_err_hz(tail), 'omitnan');
qs_tail_mean_var = mean(tr.qs(tail), 'omitnan');
qs_tail_error_frac = abs(qs_tail_mean_var - op2.Qs)/max(abs(op2.Qs), 1);
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
vnp_slope_v_per_s = local_slope(tr.t(tail), tr.vnp(tail));
ig_pp_a = max(tr.iga(last_cycle)) - min(tr.iga(last_cycle));
ir_pp_a = max(tr.ira(last_cycle)) - min(tr.ira(last_cycle));
ig_pp_prev_a = max(tr.iga(prev_cycle)) - min(tr.iga(prev_cycle));
ir_pp_prev_a = max(tr.ira(prev_cycle)) - min(tr.ira(prev_cycle));
ig_pp_drift_frac = abs(ig_pp_a - ig_pp_prev_a)/max(ig_pp_a, eps);
ir_pp_drift_frac = abs(ir_pp_a - ir_pp_prev_a)/max(ir_pp_a, eps);
max_mnorm = max(tr.mnorm, [], 'omitnan');
stationary_vdc = abs(vdc_slope_v_per_s) < 10;
stationary_vnp = abs(vnp_slope_v_per_s) < 10;
stationary_grid_current = ig_pp_drift_frac < 0.05;
stationary_converter_current = ir_pp_drift_frac < 0.05;
stationary_qs = qs_tail_error_frac < 0.08;
within_modulation = max_mnorm <= cfg.m_fis_max + 1e-9;
stationary_core = stationary_vdc && stationary_grid_current && ...
    stationary_converter_current && stationary_qs && within_modulation;
angle_ready = theta_tail_rms_deg < 1 && freq_tail_rms_hz < 1;
control_angle_ready = stationary_core && angle_ready;
error_sign = "reference_minus_estimated";
summary = table(case_name, angle_source_tag, pll_name, pll_family, ...
    Ts_pll_us, controller_mode, qs_initial_kvar, qs_final_kvar, ...
    theta_tail_rms_deg, freq_tail_rms_hz, qs_tail_mean_var, ...
    qs_tail_error_frac, vdc_slope_v_per_s, vnp_slope_v_per_s, ...
    ig_pp_drift_frac, ir_pp_drift_frac, max_mnorm, stationary_vdc, ...
    stationary_vnp, stationary_grid_current, stationary_converter_current, ...
    stationary_qs, within_modulation, stationary_core, angle_ready, ...
    control_angle_ready, error_sign);
end

function summary = local_summary_row(case_spec, op1, op2, ctrl, tr, cfg)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
case_name = case_spec.name;
controller_mode = ctrl.mode;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
kc_value = ctrl.kc;
kcr_value = ctrl.kcr;
qs_tail_mean_var = mean(tr.qs(tail), 'omitnan');
qs_tail_error_frac = abs(qs_tail_mean_var - op2.Qs)/max(abs(op2.Qs), 1);
vdc_tail_mean_v = mean(tr.vdc(tail), 'omitnan');
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
vnp_tail_mean_v = mean(tr.vnp(tail), 'omitnan');
vnp_slope_v_per_s = local_slope(tr.t(tail), tr.vnp(tail));
ig_pp_a = max(tr.iga(last_cycle)) - min(tr.iga(last_cycle));
ir_pp_a = max(tr.ira(last_cycle)) - min(tr.ira(last_cycle));
ig_pp_prev_a = max(tr.iga(prev_cycle)) - min(tr.iga(prev_cycle));
ir_pp_prev_a = max(tr.ira(prev_cycle)) - min(tr.ira(prev_cycle));
ig_pp_drift_frac = abs(ig_pp_a - ig_pp_prev_a)/max(ig_pp_a, eps);
ir_pp_drift_frac = abs(ir_pp_a - ir_pp_prev_a)/max(ir_pp_a, eps);
max_mnorm = max(tr.mnorm, [], 'omitnan');
idcp_pp_a = max(tr.idcp(last_cycle)) - min(tr.idcp(last_cycle));
idcn_pp_a = max(tr.idcn(last_cycle)) - min(tr.idcn(last_cycle));
stationary_vdc = abs(vdc_slope_v_per_s) < 10;
stationary_vnp = abs(vnp_slope_v_per_s) < 10;
stationary_grid_current = ig_pp_drift_frac < 0.05;
stationary_converter_current = ir_pp_drift_frac < 0.05;
stationary_qs = qs_tail_error_frac < 0.08;
within_modulation = max_mnorm <= cfg.m_fis_max + 1e-9;
stationary_core = stationary_vdc && stationary_grid_current && ...
    stationary_converter_current && stationary_qs && within_modulation;
summary = table(case_name, controller_mode, qs_initial_kvar, ...
    qs_final_kvar, kc_value, kcr_value, qs_tail_mean_var, ...
    qs_tail_error_frac, vdc_tail_mean_v, vdc_slope_v_per_s, ...
    vnp_tail_mean_v, vnp_slope_v_per_s, ig_pp_a, ir_pp_a, ...
    ig_pp_drift_frac, ir_pp_drift_frac, max_mnorm, idcp_pp_a, idcn_pp_a, ...
    stationary_vdc, stationary_vnp, stationary_grid_current, ...
    stationary_converter_current, stationary_qs, within_modulation, ...
    stationary_core);
end

function fig = local_plot_switched_closed_loop(traces, cases, cfg)
c = local_palette();
fig = figure('Name','LCL conmutado cerrado con y sin Kd', 'Color','w', ...
    'Position',[70 70 1280 920]);
tiledlayout(4, 2, 'Padding','compact', 'TileSpacing','compact');
for idx_case = 1:numel(traces)
    tr = traces{idx_case}.with_kd;
    tr_no = traces{idx_case}.without_kd;
    tail = tr.t >= tr.t(end) - cfg.tail_s;
    zoom = tr.t >= tr.t(end) - cfg.zoom_s;
    tms = tr.t*1e3;
    tms_no = tr_no.t*1e3;
    ttail = tr.t(tail) - tr.t(find(tail, 1, 'first'));
    tzoom = tr.t(zoom) - tr.t(find(zoom, 1, 'first'));

    nexttile(idx_case); hold on; grid on; box on;
    plot(tms, tr.qs/1e3, 'Color', c.power, 'LineWidth', 1.2);
    plot(tms_no, tr_no.qs/1e3, '--', 'Color', c.neutral, 'LineWidth', 1.0);
    plot(tms, tr.qref/1e3, ':', 'Color', c.reference, 'LineWidth', 1.1);
    xline(cfg.t_step*1e3, ':', 'Color', c.reference, 'HandleVisibility','off');
    ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
    title("Seguimiento conmutado - " + cases(idx_case).name);
    legend('con $K_d$','sin $K_d$','ref', 'Interpreter','latex', ...
        'Location','best');
    local_style_axes();

    nexttile(idx_case + 2); hold on; grid on; box on;
    plot(ttail, tr.iga(tail), 'Color', c.current, 'LineWidth', 0.85);
    plot(ttail, tr.ira(tail), 'Color', c.modulation, 'LineWidth', 0.85);
    ylabel('[A]');
    title('Ultima ventana: red y convertidor fase a');
    legend({'$i_g^a$','$i_r^a$'}, 'Interpreter','latex', 'Location','best');
    local_style_axes('Tiempo relativo [s]');

    nexttile(idx_case + 4); hold on; grid on; box on;
    plot(tzoom, tr.ma(zoom), 'Color', c.modulation, 'LineWidth', 0.9);
    stairs(tzoom, tr.s_a(zoom), 'Color', c.reference, 'LineWidth', 0.75);
    ylim([-1.2 1.2]);
    ylabel('$m_a/s_a$', 'Interpreter','latex');
    title('Moduladora y estado NPP');
    local_style_axes('Tiempo relativo [s]');

    nexttile(idx_case + 6); hold on; grid on; box on;
    plot(tms, tr.vdc, 'Color', c.voltage, 'LineWidth', 1.0);
    plot(tms_no, tr_no.vdc, '--', 'Color', c.neutral, 'LineWidth', 0.85);
    yyaxis right;
    plot(tms, tr.vnp, 'Color', c.power, 'LineWidth', 0.9);
    ylabel('$v_{np}$ [V]', 'Interpreter','latex');
    yyaxis left;
    ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
    title('Enlace DC y punto neutro');
    local_style_axes();
end
sgtitle('NPP FV + LCL conmutado: control normal con y sin desacoplador', ...
    'FontWeight','bold');
end

function fig = local_plot_switched_task_detail(traces, cases, cfg)
c = local_palette();
fig = figure('Name','Detalle tipo benchmark LCL conmutado cerrado', 'Color','w', ...
    'Position',[70 60 1180 900]);
tiledlayout(4, 2, 'Padding','compact', 'TileSpacing','compact');
for idx_case = 1:numel(traces)
    tr = traces{idx_case}.with_kd;
    idx = tr.t >= tr.t(end) - cfg.zoom_s;
    t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));

    nexttile(idx_case); hold on; grid on; box on;
    plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth',0.95);
    plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth',0.95);
    xlim([0 cfg.zoom_s]);
    ylim(local_limits([tr.idcp(idx); tr.idcn(idx)], 0.12));
    ylabel('[A]');
    title("Ramas DC - " + cases(idx_case).name);
    legend({'$i_{dcp}$','$i_{dcn}$'}, 'Interpreter','latex', ...
        'Location','best', 'NumColumns',2);
    local_style_axes('Tiempo relativo [s]');

    nexttile(idx_case + 2); hold on; grid on; box on;
    plot(t_rel, tr.iD(idx), 'Color', c.current, 'LineWidth',0.95);
    xlim([0 cfg.zoom_s]);
    ylim(local_limits(tr.iD(idx), 0.12));
    ylabel('$i_D$ [A]', 'Interpreter','latex');
    title('Rama FV-boost');
    local_style_axes('Tiempo relativo [s]');

    nexttile(idx_case + 4); hold on; grid on; box on;
    plot(t_rel, tr.ps(idx), 'Color', c.power, 'LineWidth',0.9);
    xlim([0 cfg.zoom_s]);
    ylim(local_limits(tr.ps(idx), 0.12));
    ylabel('$p_s$ [W]', 'Interpreter','latex');
    title('Potencia activa instantanea');
    local_style_axes('Tiempo relativo [s]');

    nexttile(idx_case + 6); hold on; grid on; box on;
    plot(t_rel, abs(tr.qs(idx)), 'Color', c.power, 'LineWidth',0.9);
    xlim([0 cfg.zoom_s]);
    ylim(local_limits(abs(tr.qs(idx)), 0.12));
    ylabel('$|q_s|$ [VAR]', 'Interpreter','latex');
    title('Magnitud de potencia reactiva');
    local_style_axes('Tiempo relativo [s]');
end
sgtitle('Detalle tipo benchmark del NPP FV + LCL conmutado cerrado con K_d', ...
    'FontWeight','bold');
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

function lim = local_limits(y, pad_frac)
y = y(isfinite(y));
if isempty(y)
    lim = [0 1];
    return;
end
ymin = min(y);
ymax = max(y);
span = ymax - ymin;
if span < eps
    span = max(abs(ymax), 1);
end
lim = [ymin - pad_frac*span, ymax + pad_frac*span];
end

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
local_export(fig, fullfile(fig_dir, file_name));
copyfile(fullfile(fig_dir, file_name), fullfile(selected_fig_dir, file_name));
close(fig);
end

function local_export(fig, path_out)
drawnow limitrate;
axes_list = findall(fig, 'Type', 'axes');
for idx = 1:numel(axes_list)
    axes_list(idx).Toolbar.Visible = 'off';
end
exportgraphics(fig, path_out, 'Resolution', 220);
end

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
end

function local_style_axes(xlabel_text)
if nargin < 1
    xlabel_text = 't [ms]';
end
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
xlabel(xlabel_text);
end

function c = local_palette()
c.current = [0.93 0.12 0.12];
c.modulation = [0.00 0.45 0.95];
c.power = [0.95 0.45 0.10];
c.voltage = [0.35 0.75 0.25];
c.reference = [0.10 0.10 0.10];
c.neutral = [0.42 0.42 0.42];
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', abs(Qs)/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end
