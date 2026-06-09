%% ANALYZE_NPP_PV_DECOUPLER_SWITCHED
% Validacion conmutada del desacoplador nominal sin LCL.
%
% Se comparan saltos capacitivos e inductivos con y sin Kd usando el mismo
% modelo NPP conmutado del benchmark base: f_sw,r = 3.6 kHz, f_sw,b = 4.0 kHz
% e inyeccion de tercer armonico. La figura reporta el ultimo ciclo de red.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'decoupler_switched');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
case_specs = [
    local_case_spec("capacitivo", 5e3, 2e3)
    local_case_spec("inductivo", -5e3, -2e3)
];

summary = table();
traces = struct([]);
for idx = 1:numel(case_specs)
    spec = case_specs(idx);
    op1 = local_operating_point_from_qs(spec.qs_initial, cfg);
    op2 = local_operating_point_from_qs(spec.qs_final, cfg);
    ctrl_kd = local_controller(op1, cfg, "con_Kd");
    ctrl_no = local_controller_without_kd(op1, cfg, ctrl_kd.kc);

    fprintf('NPP conmutado nominal: %s %.1f -> %.1f kVAr con Kd\n', ...
        spec.name, spec.qs_initial/1e3, spec.qs_final/1e3);
    tr_kd = local_run_switched_closed_loop(op1, op2, ctrl_kd, cfg);

    fprintf('NPP conmutado nominal: %s %.1f -> %.1f kVAr sin Kd\n', ...
        spec.name, spec.qs_initial/1e3, spec.qs_final/1e3);
    tr_no = local_run_switched_closed_loop(op1, op2, ctrl_no, cfg);

    traces(idx).spec = spec; %#ok<SAGROW>
    traces(idx).with_kd = tr_kd; %#ok<SAGROW>
    traces(idx).without_kd = tr_no; %#ok<SAGROW>
    summary = [summary; ...
        local_summary_row(spec, op1, op2, ctrl_kd, tr_kd, cfg); ...
        local_summary_row(spec, op1, op2, ctrl_no, tr_no, cfg)]; %#ok<AGROW>
end

writetable(summary, fullfile(out_dir, 'decoupler_switched_nominal_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'decoupler_switched_nominal_summary.csv'));

fig = local_plot_switched_validation(traces, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'decoupler_switched_nominal.png');

fprintf('Validacion conmutada del desacoplador nominal generada en:\n  %s\n', out_dir);
disp(summary);

function cfg = local_default_config()
cfg.Ls = 15e-3;
cfg.Rs = 0.5;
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
cfg.Vs_peak_phase = cfg.Vs_rms_phase*sqrt(2);
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.m_fis_max = 2/sqrt(3);
cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.zero_sequence_mode = "third_harmonic";
cfg.t_end = 0.80;
cfg.t_step = 0.050;
cfg.tail_s = 0.080;
cfg.zoom_s = 1/cfg.fs;
cfg.max_step = 1e-5;
cfg.rel_tol = 1e-5;
cfg.abs_tol = 1e-7;
cfg.fd_step = 1e-6;
cfg.kc_fraction_switched = 0.30;
cfg.thd_max_h = 80;
end

function s = local_case_spec(name, qs_initial, qs_final)
s.name = string(name);
s.qs_initial = qs_initial;
s.qs_final = qs_final;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);
Vdc = cfg.Vdc_ref;
md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;
p_pv_req = Vdc*(0.5*(md*isd + mq*isq) + Vdc/cfg.Rdc);
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/Vdc;
op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.x = [isd; isq; Vdc; ipv];
op.m = [md; mq; mb];
op.y = [isd; isq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function ctrl = local_controller(op, cfg, mode)
[A, B, C, D] = local_linearize_plant(op, cfg);
H0 = -C*(A\B) + D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(A, B, C, D, Kd);
ctrl.mode = string(mode);
ctrl.Kmap = Kd;
ctrl.kcr = kcr;
ctrl.kc = cfg.kc_fraction_switched*kcr;
ctrl.yr0 = Kd\op.m;
ctrl.H0 = H0;
end

function ctrl = local_controller_without_kd(op, cfg, kc)
[A, B, C, D] = local_linearize_plant(op, cfg);
H0 = -C*(A\B) + D;
ctrl.mode = "sin_Kd";
ctrl.Kmap = eye(3);
ctrl.kcr = NaN;
ctrl.kc = kc;
ctrl.yr0 = op.m;
ctrl.H0 = H0;
end

function [A, B, C, D] = local_linearize_plant(op, cfg)
isd = op.x(1);
isq = op.x(2);
vdc = op.x(3);
ipv = op.x(4);
md = op.m(1);
mq = op.m(2);
mb = op.m(3);
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);
A = [ -cfg.Rs/cfg.Ls,       cfg.ws,          md/(2*cfg.Ls),                  0;
      -cfg.ws,             -cfg.Rs/cfg.Ls,   mq/(2*cfg.Ls),                  0;
      -md/(2*cfg.Cdc),     -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc),    (1-mb)/cfg.Cdc;
       0,                   0,              -(1-mb)/cfg.Ldc,        g_pv/cfg.Ldc ];
B = [ vdc/(2*cfg.Ls),       0,                    0;
      0,                    vdc/(2*cfg.Ls),       0;
     -isd/(2*cfg.Cdc),     -isq/(2*cfg.Cdc),     -ipv/cfg.Cdc;
      0,                    0,                    vdc/cfg.Ldc ];
C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kmap)
kgrid = logspace(-5, 5, 1400);
alpha = zeros(size(kgrid));
for k = 1:numel(kgrid)
    alpha(k) = max(real(eig([A, B*Kmap; -kgrid(k)*C, -kgrid(k)*D*Kmap])));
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
    fun = @(kc) max(real(eig([A, B*Kmap; -kc*C, -kc*D*Kmap])));
    kcr = fzero(fun, [kgrid(idx), kgrid(idx + 1)]);
end
scan.k = kgrid;
scan.alpha = alpha;
end

function tr = local_run_switched_closed_loop(op1, op2, ctrl, cfg)
x0 = local_initial_state(op1, ctrl);
opts = odeset('MaxStep', cfg.max_step, 'RelTol', cfg.rel_tol, ...
    'AbsTol', cfg.abs_tol);
[t, x] = ode15s(@(tt, xx) local_switched_closed_rhs(tt, xx, op1, op2, ...
    ctrl, cfg), [0 cfg.t_end], x0, opts);
tr = local_postprocess(t, x, op1, op2, ctrl, cfg);
end

function x0 = local_initial_state(op, ctrl)
theta0 = 0;
iabc0 = local_dq_to_abc(op.x(1), op.x(2), theta0);
x0 = [iabc0; op.x(3)/2; op.x(3)/2; op.x(4); ctrl.yr0];
end

function dx = local_switched_closed_rhs(t, x, op1, op2, ctrl, cfg)
ia = x(1);
ib = x(2);
ic = x(3);
vdc1 = x(4);
vdc2 = x(5);
ipv = min(max(x(6), 0), 0.999999*cfg.Ipv_max);
yr = x(7:9);
theta = cfg.ws*t;
iabc = [ia; ib; ic];
[isd, isq] = local_abc_to_dq(iabc, theta);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [isd; isq; ipv];
u_cmd = ctrl.Kmap*yr;
u_applied = u_cmd;
u_applied(3) = min(max(u_applied(3), 0), 1);

vabc = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); ...
    sin(theta + 2*pi/3)];
mabc = local_modulator_abc(theta, u_applied(1), u_applied(2), ...
    cfg.zero_sequence_mode);
tri_p = local_tri_p(t, cfg);
tri_n = local_tri_n(t, cfg);
s_rp = mabc > tri_p;
s_rn = mabc < tri_n;
v_pole = s_rp*vdc1 - s_rn*vdc2;
T_ln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
vr = T_ln*v_pole;
di = (vr - cfg.Rs*iabc - vabc)/cfg.Ls;

tri_b = local_tri_b(t, cfg);
sb = u_applied(3) > tri_b;
iD = (1 - sb)*ipv;
idcp = s_rp.'*iabc;
idcn = s_rn.'*iabc;
C_fisico = 2*cfg.Cdc;
dvdc1 = (iD - idcp - vdc1/(cfg.Rdc/2))/C_fisico;
dvdc2 = (iD - idcn - vdc2/(cfg.Rdc/2))/C_fisico;
dipv = (local_pv_voltage(ipv, cfg) - (1 - sb)*(vdc1 + vdc2))/cfg.Ldc;
dyr = ctrl.kc*(yref - y);
dx = [di; dvdc1; dvdc2; dipv; dyr];
end

function tr = local_postprocess(t, x, op1, op2, ctrl, cfg)
n = numel(t);
tr.t = t(:);
tr.ia = x(:, 1); tr.ib = x(:, 2); tr.ic = x(:, 3);
tr.vdc1 = x(:, 4); tr.vdc2 = x(:, 5); tr.ipv = x(:, 6);
tr.yr = x(:, 7:9);
tr.vdc = tr.vdc1 + tr.vdc2;
tr.vnp = tr.vdc1 - tr.vdc2;
tr.vpv = local_pv_voltage(tr.ipv, cfg);
tr.idcp = zeros(n, 1); tr.idcn = zeros(n, 1); tr.iD = zeros(n, 1);
tr.qs = zeros(n, 1); tr.ps = zeros(n, 1); tr.qref = zeros(n, 1);
tr.isd = zeros(n, 1); tr.isq = zeros(n, 1);
tr.md = zeros(n, 1); tr.mq = zeros(n, 1); tr.mb_cmd = zeros(n, 1);
tr.mnorm = zeros(n, 1); tr.ma = zeros(n, 1); tr.mb_mod = zeros(n, 1);
tr.mc = zeros(n, 1); tr.cp = zeros(n, 1); tr.cn = zeros(n, 1);
tr.s_a = zeros(n, 1); tr.s_b = zeros(n, 1); tr.s_c = zeros(n, 1);
tr.sb = zeros(n, 1);
for k = 1:n
    theta = cfg.ws*t(k);
    iabc = [tr.ia(k); tr.ib(k); tr.ic(k)];
    [tr.isd(k), tr.isq(k)] = local_abc_to_dq(iabc, theta);
    if t(k) < cfg.t_step
        yref = op1.y;
    else
        yref = op2.y;
    end
    tr.qref(k) = cfg.Vsq*yref(1) - cfg.Vsd*yref(2);
    u_cmd = ctrl.Kmap*tr.yr(k, :).';
    tr.md(k) = u_cmd(1);
    tr.mq(k) = u_cmd(2);
    tr.mb_cmd(k) = u_cmd(3);
    tr.mnorm(k) = sqrt(2/3)*hypot(u_cmd(1), u_cmd(2));
    u_applied = u_cmd;
    u_applied(3) = min(max(u_applied(3), 0), 1);
    mabc = local_modulator_abc(theta, u_applied(1), u_applied(2), ...
        cfg.zero_sequence_mode);
    tr.ma(k) = mabc(1); tr.mb_mod(k) = mabc(2); tr.mc(k) = mabc(3);
    tr.cp(k) = local_tri_p(t(k), cfg);
    tr.cn(k) = local_tri_n(t(k), cfg);
    s_rp = mabc > tr.cp(k);
    s_rn = mabc < tr.cn(k);
    levels = double(s_rp) - double(s_rn);
    tr.s_a(k) = levels(1);
    tr.s_b(k) = levels(2);
    tr.s_c(k) = levels(3);
    tr.idcp(k) = s_rp.'*iabc;
    tr.idcn(k) = s_rn.'*iabc;
    tr.sb(k) = u_applied(3) > local_tri_b(t(k), cfg);
    tr.iD(k) = (1 - tr.sb(k))*tr.ipv(k);
    tr.qs(k) = cfg.Vsq*tr.isd(k) - cfg.Vsd*tr.isq(k);
    tr.ps(k) = cfg.Vsd*tr.isd(k) + cfg.Vsq*tr.isq(k);
end
end

function summary = local_summary_row(spec, op1, op2, ctrl, tr, cfg)
last = tr.t >= tr.t(end) - 1/cfg.fs;
tail = tr.t >= tr.t(end) - cfg.tail_s;
case_name = spec.name;
controller_mode = ctrl.mode;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
q_s_tf_kvar = tr.qs(end)/1e3;
q_s_tail_mean_kvar = mean(tr.qs(tail), 'omitnan')/1e3;
max_m_fis = max(tr.mnorm, [], 'omitnan');
max_mabc_inf = max(max(abs([tr.ma, tr.mb_mod, tr.mc]), [], 2), [], 'omitnan');
delta_vdc_v = max(tr.vdc(last), [], 'omitnan') - min(tr.vdc(last), [], 'omitnan');
e_tail = mean(vecnorm([tr.isd(tail), tr.isq(tail), tr.ipv(tail)] - ...
    repmat(op2.y.', nnz(tail), 1), 2, 2), 'omitnan');
thd_isa_pct = local_current_thd(tr.t(last), tr.ia(last), cfg);
N_sw_r = local_count_switching([tr.s_a(last), tr.s_b(last), tr.s_c(last)]);
N_sw_b = local_count_switching(tr.sb(last));
within_modulation = max_m_fis <= cfg.m_fis_max + 1e-9;
within_mabc = max_mabc_inf <= 1 + 1e-9;
within_boost = min(tr.mb_cmd, [], 'omitnan') >= -1e-9 && ...
    max(tr.mb_cmd, [], 'omitnan') <= 1 + 1e-9;
summary = table(case_name, controller_mode, qs_initial_kvar, ...
    qs_final_kvar, q_s_tf_kvar, q_s_tail_mean_kvar, max_m_fis, ...
    max_mabc_inf, delta_vdc_v, e_tail, thd_isa_pct, N_sw_r, N_sw_b, ...
    within_modulation, within_mabc, within_boost);
end

function fig = local_plot_switched_validation(traces, cfg)
c = local_palette();
fig = figure('Name', 'Validacion conmutada del desacoplador nominal', ...
    'Color', 'w', 'Position', [40 40 1500 1180]);
tiledlayout(6, 4, 'Padding', 'compact', 'TileSpacing', 'compact');
plot_items = [
    struct('trace', traces(1).with_kd, 'title', "Cap. con $K_d$")
    struct('trace', traces(1).without_kd, 'title', "Cap. sin $K_d$")
    struct('trace', traces(2).with_kd, 'title', "Ind. con $K_d$")
    struct('trace', traces(2).without_kd, 'title', "Ind. sin $K_d$")
];
for col = 1:4
    tr = plot_items(col).trace;
    idx = tr.t >= tr.t(end) - cfg.zoom_s;
    t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));

    nexttile(col); hold on; grid on; box on;
    plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth', 0.85);
    title(plot_items(col).title, 'Interpreter', 'latex');
    ylabel('$i_s^a$ [A]', 'Interpreter', 'latex');
    xlim([0 cfg.zoom_s]);
    ylim(local_limits(tr.ia(idx), 0.10));
    local_style_axes();

    nexttile(col + 4); hold on; grid on; box on;
    plot(t_rel, tr.qs(idx)/1e3, 'Color', c.power, 'LineWidth', 0.95);
    plot(t_rel, tr.qref(idx)/1e3, '--', 'Color', c.reference, 'LineWidth', 0.75);
    ylabel('$q_s$ [kVAr]', 'Interpreter', 'latex');
    xlim([0 cfg.zoom_s]);
    ylim(local_limits([tr.qs(idx); tr.qref(idx)]/1e3, 0.10));
    local_style_axes();

    nexttile(col + 8); hold on; grid on; box on;
    plot(t_rel, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth', 0.95);
    ylabel('$v_{dc}$ [V]', 'Interpreter', 'latex');
    xlim([0 cfg.zoom_s]);
    ylim(local_limits(tr.vdc(idx), 0.10));
    local_style_axes();

    nexttile(col + 12); hold on; grid on; box on;
    plot(t_rel, tr.mnorm(idx), 'Color', c.modulation, 'LineWidth', 0.95);
    yline(cfg.m_fis_max, '--', 'Color', c.reference, 'LineWidth', 0.8);
    ylabel('$\|m\|_{fis}$', 'Interpreter', 'latex');
    xlim([0 cfg.zoom_s]);
    ylim([0, max(1.22, 1.08*max(tr.mnorm(idx), [], 'omitnan'))]);
    local_style_axes();

    nexttile(col + 16); hold on; grid on; box on;
    plot(t_rel, tr.ma(idx), 'Color', c.modulation, 'LineWidth', 0.85);
    plot(t_rel, tr.cp(idx), 'Color', c.reference, 'LineWidth', 0.65);
    plot(t_rel, tr.cn(idx), 'Color', c.reference, 'LineWidth', 0.65);
    ylabel('$m_r^a,c_p,c_n$', 'Interpreter', 'latex');
    xlim([0 cfg.zoom_s]);
    ylim([-1.15 1.15]);
    local_style_axes();

    nexttile(col + 20); hold on; grid on; box on;
    plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth', 0.85);
    plot(t_rel, tr.iD(idx), 'Color', c.power, 'LineWidth', 0.85);
    ylabel('[A]');
    xlabel('Tiempo relativo [s]');
    xlim([0 cfg.zoom_s]);
    ylim(local_limits([tr.idcp(idx); tr.iD(idx)], 0.12));
    local_style_axes('Tiempo relativo [s]');
end
sgtitle('NPP FV nominal conmutado: desacoplador estatico e integral diagonal', ...
    'FontWeight', 'bold');
end

function thd_pct = local_current_thd(t, i, cfg)
t = t(:);
i = i(:) - mean(i, 'omitnan');
valid = isfinite(t) & isfinite(i);
t = t(valid);
i = i(valid);
if numel(t) < 10
    thd_pct = NaN;
    return;
end
N = numel(i);
dt = median(diff(t));
fsamp = 1/dt;
Y = fft(i.*hann(N));
freq = (0:N-1).'*(fsamp/N);
[~, idx1] = min(abs(freq - cfg.fs));
fund = abs(Y(idx1));
if fund < eps
    thd_pct = NaN;
    return;
end
harm_sq = 0;
for h = 2:cfg.thd_max_h
    [~, idxh] = min(abs(freq - h*cfg.fs));
    if idxh <= numel(Y)
        harm_sq = harm_sq + abs(Y(idxh))^2;
    end
end
thd_pct = 100*sqrt(harm_sq)/fund;
end

function nsw = local_count_switching(x)
x = double(x);
if isvector(x)
    nsw = sum(abs(diff(x(:))) > 0);
else
    nsw = sum(sum(abs(diff(x, 1, 1)) > 0));
end
end

function [d, q] = local_abc_to_dq(abc, theta)
k = sqrt(2/3);
alpha = k*(abc(1) - 0.5*abc(2) - 0.5*abc(3));
beta = k*(sqrt(3)/2*abc(2) - sqrt(3)/2*abc(3));
d = alpha*sin(theta) - beta*cos(theta);
q = alpha*cos(theta) + beta*sin(theta);
end

function abc = local_dq_to_abc(d, q, theta)
k = sqrt(2/3);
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

function tri = local_tri_p(t, cfg)
tri = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
end

function tri = local_tri_n(t, cfg)
tri = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
end

function tri = local_tri_b(t, cfg)
tri = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t, 0.5);
end

function [ipv, ok] = local_low_current_pv_solution(p_req, cfg)
ok = false;
ipv = NaN;
if p_req < 0
    return;
end
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, ...
    0.999999*cfg.Ipv_max);
p_max = local_pv_power(ipv_mpp, cfg);
if p_req > p_max
    return;
end
if p_req < 1e-9
    ipv = 0;
    ok = true;
    return;
end
lo = 0;
hi = max(ipv_mpp - 1e-9, 1e-9);
ipv = fzero(@(i) local_pv_power(i, cfg) - p_req, [lo, hi]);
ok = true;
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i.*local_pv_voltage(i, cfg);
end

function lim = local_limits(y, pad_frac)
y = y(:);
y = y(isfinite(y));
if isempty(y)
    lim = [-1 1];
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

function local_style_axes(xlab)
if nargin > 0 && strlength(string(xlab)) > 0
    xlabel(xlab);
end
set(gca, 'FontName', 'Times New Roman', 'FontSize', 8, ...
    'TickLabelInterpreter', 'latex');
end

function local_save_selected(fig, fig_dir, selected_fig_dir, basename)
local_export(fig, fullfile(fig_dir, basename));
local_export(fig, fullfile(selected_fig_dir, basename));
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

function c = local_palette()
c.modulation = [0.00 0.45 0.95];
c.voltage_dark = [0.20 0.55 0.15];
c.current = [0.93 0.12 0.12];
c.power = [0.95 0.45 0.10];
c.reference = [0.10 0.10 0.10];
end
