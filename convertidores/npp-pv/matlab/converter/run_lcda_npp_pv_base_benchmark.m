function report = run_lcda_npp_pv_base_benchmark(opts)
% RUN_LCDA_NPP_PV_BASE_BENCHMARK
% Benchmark base para verificar el convertidor NPP conmutado con panel FV.
% Este archivo es la compuerta de sanidad del paquete LCDA: si el modelo no
% reproduce pulsos DC, potencia pulsante y una ventana final estacionaria en
% el punto nominal de potencia reactiva, no debe usarse como base para
% extensiones de control predictivo o PLL.
if nargin < 1
    opts = struct();
end

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'base_converter_benchmark');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_base_cfg(opts);
[op, fval] = local_operating_point(cfg);
x0 = local_initial_state(op, cfg);

fprintf('Benchmark base LCDA NPP FV: T_sim = %.3f s, MaxStep = %.2g s\n', ...
    cfg.T_sim, cfg.max_step);
fprintf('OP: qs_ref = %.1f VAr, Isq = %.4f A, Ipv = %.4f A, md = %.4f, mq = %.4f, mb = %.4f\n', ...
    cfg.qs_ref, op.Isq, op.Ipv, op.md, op.mq, op.mb);

ode_opts = odeset('MaxStep', cfg.max_step, 'RelTol', cfg.rel_tol, ...
    'AbsTol', cfg.abs_tol);
[t, x] = ode15s(@(tt, xx) local_model_switched_npp(tt, xx, op, cfg), ...
    [0 cfg.T_sim], x0, ode_opts);

tr = local_postprocess(t, x, op, cfg);
summary = local_stationarity_summary(tr, cfg);
writetable(summary, fullfile(out_dir, 'base_converter_stationarity_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'base_converter_stationarity_summary.csv'));
save(fullfile(out_dir, 'base_converter_benchmark.mat'), 'cfg', 'op', ...
    'fval', 'tr', 'summary', '-v7.3');

if ~cfg.skip_plots
    local_plot_last_window(tr, cfg, fig_dir);
    local_plot_dc_pulse_detail(tr, cfg, fig_dir);
    local_plot_compact_panel(tr, cfg, fig_dir);
    local_plot_ac_converter_voltages(tr, cfg, fig_dir);
    local_plot_standard_one_phase(tr, op, cfg, fig_dir);
    local_copy_selected(fig_dir, selected_fig_dir, ...
        ["base_dc_pulse_detail_last20ms.png", ...
        "base_ac_converter_voltages_last20ms.png", ...
        "base_compact_last20ms.png", ...
        "base_standard_one_phase_last20ms.png"]);
end

report = struct('cfg', cfg, 'op', op, 'fval', fval, 'summary', summary, ...
    'out_dir', out_dir);
fprintf('Benchmark base LCDA listo: %s\n', out_dir);
disp(summary);
end

function cfg = local_base_cfg(opts)
cfg.Ls = local_get(opts, 'Ls', 15e-3);
cfg.Rs = local_get(opts, 'Rs', 0.5);
cfg.Cdc = local_get(opts, 'Cdc', 47e-3);
cfg.Ldc = local_get(opts, 'Ldc', 50e-3);
cfg.Rdc = local_get(opts, 'Rdc', 2000);
cfg.fs = local_get(opts, 'fs', 50);
cfg.ws = 2*pi*cfg.fs;
cfg.Vpv_max = local_get(opts, 'Vpv_max', 360);
cfg.Ipv_max = local_get(opts, 'Ipv_max', 8);
cfg.k_pv = local_get(opts, 'k_pv', 50);
% 72 es par y multiplo de 3: portadora sincronizada trifasica a 3.6 kHz
% para fs = 50 Hz. Mantiene simetria de fases y reproduce la figura tipo benchmark.
cfg.fn_r = local_get(opts, 'fn_r', 72);
cfg.fn_b = local_get(opts, 'fn_b', 80);
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.zero_sequence_mode = string(local_get(opts, 'zero_sequence_mode', 'third_harmonic'));
cfg.Vdc_ref = local_get(opts, 'Vdc_ref', 650);
cfg.Vs_rms_phase = local_get(opts, 'Vs_rms_phase', 220);
cfg.Vs_peak_phase = cfg.Vs_rms_phase*sqrt(2);
cfg.Vsd_op = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq_op = 0;
cfg.Isd_ref = local_get(opts, 'Isd_ref', 0);
cfg.qs_ref = local_get(opts, 'qs_ref', 5000);
cfg.T_sim = local_get(opts, 'T_sim', 2.0);
cfg.tail_s = local_get(opts, 'tail_s', 0.25);
cfg.zoom_s = local_get(opts, 'zoom_s', 0.02);
cfg.max_step = local_get(opts, 'max_step', 1e-5);
cfg.rel_tol = local_get(opts, 'rel_tol', 1e-5);
cfg.abs_tol = local_get(opts, 'abs_tol', 1e-7);
cfg.x0_guess = local_get(opts, 'x0_guess', [-13, 4, 1.2, 0.1, 0.5]);
cfg.skip_plots = local_get(opts, 'skip_plots', false);
end

function [op, fval] = local_operating_point(cfg)
f = @(x) local_equations_steady_dq(x, cfg);
options = optimoptions('fsolve', 'Display', 'off', 'MaxFunctionEvaluations', 10000);
[x_sol, fval] = fsolve(f, cfg.x0_guess, options);
op.Isd = cfg.Isd_ref;
op.Isq = x_sol(1);
op.Ipv = x_sol(2);
op.md = x_sol(3);
op.mq = x_sol(4);
op.mb = x_sol(5);
op.Vdc = cfg.Vdc_ref;
end

function F = local_equations_steady_dq(x, cfg)
Isq = x(1);
Ipv = x(2);
Md = x(3);
Mq = x(4);
Mb = x(5);
Isd = cfg.Isd_ref;
eq1 = (Md*cfg.Vdc_ref/2) - cfg.Vsd_op - cfg.Rs*Isd + cfg.ws*cfg.Ls*Isq;
eq2 = (Mq*cfg.Vdc_ref/2) - cfg.Vsq_op - cfg.Rs*Isq - cfg.ws*cfg.Ls*Isd;
Idc_inv = 0.5*(Md*Isd + Mq*Isq);
eq3 = (1 - Mb)*Ipv - Idc_inv - cfg.Vdc_ref/cfg.Rdc;
Vpv = local_pv_voltage(Ipv, cfg);
eq4 = Vpv - (1 - Mb)*cfg.Vdc_ref;
eq5 = cfg.Vsq_op*Isd - cfg.Vsd_op*Isq - cfg.qs_ref;
F = [eq1; eq2; eq3; eq4; eq5];
end

function x0 = local_initial_state(op, ~)
k_inv = sqrt(2/3);
theta0 = 0;
ia0 = k_inv*(op.Isd*sin(theta0) + op.Isq*cos(theta0));
ib0 = k_inv*(op.Isd*sin(theta0 - 2*pi/3) + op.Isq*cos(theta0 - 2*pi/3));
ic0 = k_inv*(op.Isd*sin(theta0 + 2*pi/3) + op.Isq*cos(theta0 + 2*pi/3));
x0 = [ia0; ib0; ic0; op.Vdc/2; op.Vdc/2; op.Ipv];
end

function dx = local_model_switched_npp(t, x, op, cfg)
ia = x(1); ib = x(2); ic = x(3);
vdc1 = x(4); vdc2 = x(5); ipv = min(max(x(6), 0), 0.999999*cfg.Ipv_max);
theta = cfg.ws*t;
vabc = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); sin(theta + 2*pi/3)];

m = local_modulator_abc(theta, op.md, op.mq, cfg.zero_sequence_mode);
tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
s_rp = m > tri_p;
s_rn = m < tri_n;
v_rn = s_rp*vdc1 - s_rn*vdc2;
T_ln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
vr = T_ln*v_rn;

iabc = [ia; ib; ic];
di = (vr - cfg.Rs*iabc - vabc)/cfg.Ls;

tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t, 0.5);
sb = op.mb > tri_b;
iD = (1 - sb)*ipv;
idcp = s_rp.'*iabc;
idcn = s_rn.'*iabc;
C_fisico = 2*cfg.Cdc;
dvdc1 = (iD - idcp - vdc1/(cfg.Rdc/2))/C_fisico;
dvdc2 = (iD - idcn - vdc2/(cfg.Rdc/2))/C_fisico;
dipv = (local_pv_voltage(ipv, cfg) - (1 - sb)*(vdc1 + vdc2))/cfg.Ldc;

dx = [di; dvdc1; dvdc2; dipv];
end

function tr = local_postprocess(t, x, op, cfg)
n = numel(t);
tr.t = t(:);
tr.ia = x(:,1); tr.ib = x(:,2); tr.ic = x(:,3);
tr.vdc1 = x(:,4); tr.vdc2 = x(:,5); tr.ipv = x(:,6);
tr.vdc = tr.vdc1 + tr.vdc2;
tr.vnp = tr.vdc1 - tr.vdc2;
tr.vpv = local_pv_voltage(tr.ipv, cfg);
tr.p_pv = tr.vpv.*tr.ipv;
tr.idcp = zeros(n,1); tr.idcn = zeros(n,1); tr.iD = zeros(n,1);
tr.vsb = zeros(n,1); tr.ps = zeros(n,1); tr.qs = zeros(n,1);
tr.vsa = zeros(n,1); tr.vsb_grid = zeros(n,1); tr.vsc = zeros(n,1);
tr.vra = zeros(n,1); tr.vrb = zeros(n,1); tr.vrc = zeros(n,1);
tr.vpa = zeros(n,1); tr.vpb = zeros(n,1); tr.vpc = zeros(n,1);
tr.s_a = zeros(n,1); tr.s_b = zeros(n,1); tr.s_c = zeros(n,1);
tr.ma = zeros(n,1); tr.mb_mod = zeros(n,1); tr.mc = zeros(n,1);

k_clarke = sqrt(2/3);
for k = 1:n
    theta = cfg.ws*t(k);
    vabc = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); sin(theta + 2*pi/3)];
    tr.vsa(k) = vabc(1);
    tr.vsb_grid(k) = vabc(2);
    tr.vsc(k) = vabc(3);
    m = local_modulator_abc(theta, op.md, op.mq, cfg.zero_sequence_mode);
    tr.ma(k) = m(1); tr.mb_mod(k) = m(2); tr.mc(k) = m(3);
    tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(k) - pi/2, 0.5);
    s_rp = m > tri_p;
    s_rn = m < tri_n;
    levels = double(s_rp) - double(s_rn);
    v_pole = s_rp*tr.vdc1(k) - s_rn*tr.vdc2(k);
    T_ln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
    vr = T_ln*v_pole;
    tr.vpa(k) = v_pole(1);
    tr.vpb(k) = v_pole(2);
    tr.vpc(k) = v_pole(3);
    tr.vra(k) = vr(1);
    tr.vrb(k) = vr(2);
    tr.vrc(k) = vr(3);
    tr.s_a(k) = levels(1); tr.s_b(k) = levels(2); tr.s_c(k) = levels(3);
    tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t(k), 0.5);
    sb = op.mb > tri_b;
    iabc = [tr.ia(k); tr.ib(k); tr.ic(k)];
    tr.idcp(k) = s_rp.'*iabc;
    tr.idcn(k) = s_rn.'*iabc;
    tr.iD(k) = (1 - sb)*tr.ipv(k);
    tr.vsb(k) = (1 - sb)*tr.vdc(k);
    i_alpha = k_clarke*(tr.ia(k) - 0.5*tr.ib(k) - 0.5*tr.ic(k));
    i_beta = k_clarke*(sqrt(3)/2*tr.ib(k) - sqrt(3)/2*tr.ic(k));
    v_alpha = k_clarke*(vabc(1) - 0.5*vabc(2) - 0.5*vabc(3));
    v_beta = k_clarke*(sqrt(3)/2*vabc(2) - sqrt(3)/2*vabc(3));
    tr.ps(k) = v_alpha*i_alpha + v_beta*i_beta;
    tr.qs(k) = v_beta*i_alpha - v_alpha*i_beta;
end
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

function summary = local_stationarity_summary(tr, cfg)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
vdc_slope = local_slope(tr.t(tail), tr.vdc(tail));
vpv_slope = local_slope(tr.t(tail), tr.vpv(tail));
ipv_slope = local_slope(tr.t(tail), tr.ipv(tail));
p_pv_slope = local_slope(tr.t(tail), tr.p_pv(tail));
vdc_mean_v = mean(tr.vdc(tail), 'omitnan');
vpv_mean_v = mean(tr.vpv(tail), 'omitnan');
ipv_mean_a = mean(tr.ipv(tail), 'omitnan');
p_pv_mean_w = mean(tr.p_pv(tail), 'omitnan');
ps_mean_w = mean(tr.ps(tail), 'omitnan');
qs_abs_mean_var = mean(abs(tr.qs(tail)), 'omitnan');
idcp_pp_a = max(tr.idcp(last_cycle)) - min(tr.idcp(last_cycle));
idcn_pp_a = max(tr.idcn(last_cycle)) - min(tr.idcn(last_cycle));
iD_pp_a = max(tr.iD(last_cycle)) - min(tr.iD(last_cycle));
ia_pp_last_cycle_a = max(tr.ia(last_cycle)) - min(tr.ia(last_cycle));
ia_pp_prev_cycle_a = max(tr.ia(prev_cycle)) - min(tr.ia(prev_cycle));
ia_pp_drift_frac = abs(ia_pp_last_cycle_a - ia_pp_prev_cycle_a) / ...
    max(ia_pp_last_cycle_a, eps);
qs_ref_var = cfg.qs_ref;
qs_error_frac = abs(qs_abs_mean_var - abs(cfg.qs_ref)) / max(abs(cfg.qs_ref), eps);
stationary_vdc = abs(vdc_slope) < 2.0;
stationary_phase = ia_pp_drift_frac < 0.03;
stationary_qs = qs_error_frac < 0.05;
stationary_core = stationary_vdc && stationary_phase && stationary_qs;
summary = table(qs_ref_var, qs_abs_mean_var, qs_error_frac, ...
    vdc_slope, vpv_slope, ipv_slope, p_pv_slope, ...
    vdc_mean_v, vpv_mean_v, ipv_mean_a, p_pv_mean_w, ps_mean_w, ...
    ia_pp_last_cycle_a, ia_pp_prev_cycle_a, ia_pp_drift_frac, ...
    idcp_pp_a, idcn_pp_a, iD_pp_a, stationary_vdc, stationary_phase, ...
    stationary_qs, stationary_core);
end

function local_plot_last_window(tr, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.tail_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name','Task-like last window', 'Color','w', ...
    'Position',[80 60 980 900]);
tiledlayout(4, 1, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth', 0.9);
plot(t_rel, tr.ib(idx), 'Color', c.current_dark, 'LineWidth', 0.9);
plot(t_rel, tr.ic(idx), 'Color', c.current_light, 'LineWidth', 0.9);
xlim([0 cfg.tail_s]); ylabel('[A]');
ylim(local_limits([tr.ia(idx); tr.ib(idx); tr.ic(idx)], 0.08));
legend({'$i_s^a$','$i_s^b$','$i_s^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth', 1.0);
xlim([0 cfg.tail_s]); ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
ylim(local_limits(tr.vdc(idx), 0.10));
legend({'$v_{dc}$'}, 'Interpreter','latex', 'Location','northeast');

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vpv(idx), 'Color', c.voltage, 'LineWidth', 1.0);
ylabel('$v_{PV}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.ipv(idx), 'Color', c.current, 'LineWidth', 1.0);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
ax = gca;
ax.YAxis(1).Color = c.voltage;
ax.YAxis(2).Color = c.current;
xlim([0 cfg.tail_s]);
legend({'$v_{PV}$','$i_{PV}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ps(idx)/1000, 'Color', c.power, 'LineWidth', 0.9);
plot(t_rel, tr.p_pv(idx)/1000, 'Color', c.power_secondary, ...
    'LineWidth', 1.0, 'LineStyle','--');
xlim([0 cfg.tail_s]); ylabel('[kW]'); xlabel('Tiempo relativo [s]');
ylim(local_limits([tr.ps(idx); tr.p_pv(idx)]/1000, 0.10));
legend({'$p_s$','$p_{PV}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

local_export(fig, fullfile(fig_dir, 'base_converter_last_250ms.png'));
close(fig);
end

function local_plot_dc_pulse_detail(tr, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name','Task-like DC pulse detail', 'Color','w', ...
    'Position',[80 60 980 900]);
tiledlayout(4, 1, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth', 0.95);
plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth', 0.95);
xlim([0 cfg.zoom_s]); ylabel('[A]');
ylim(local_limits([tr.idcp(idx); tr.idcn(idx)], 0.12));
legend({'$i_{dcp}$','$i_{dcn}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.iD(idx), 'Color', c.current, 'LineWidth', 0.95);
xlim([0 cfg.zoom_s]); ylabel('$i_D$ [A]', 'Interpreter','latex');
ylim(local_limits(tr.iD(idx), 0.12));

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ps(idx), 'Color', c.power, 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('$p_s$ [W]', 'Interpreter','latex');
ylim(local_limits(tr.ps(idx), 0.12));

nexttile; hold on; grid on; box on;
plot(t_rel, abs(tr.qs(idx)), 'Color', c.power, 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('$|q_s|$ [VAR]', 'Interpreter','latex');
xlabel('Tiempo relativo al ultimo ciclo [s]');
ylim(local_limits(abs(tr.qs(idx)), 0.12));

local_export(fig, fullfile(fig_dir, 'base_dc_pulse_detail_last20ms.png'));
close(fig);
end

function local_plot_compact_panel(tr, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name','Task-like compact panel', 'Color','w', ...
    'Position',[70 40 1220 980]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ma(idx), 'Color', c.modulation, 'LineWidth', 1.0);
plot(t_rel, tr.mb_mod(idx), 'Color', c.modulation_light, 'LineWidth', 1.0);
plot(t_rel, tr.mc(idx), 'Color', c.modulation_dark, 'LineWidth', 1.0);
xlim([0 cfg.zoom_s]); ylim([-1.1 1.1]); title('Moduladoras');
legend({'$m_a$','$m_b$','$m_c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
stairs(t_rel, tr.s_a(idx), 'Color', c.reference, 'LineWidth', 0.85);
stairs(t_rel, tr.s_b(idx), 'Color', c.aux, 'LineWidth', 0.85);
stairs(t_rel, tr.s_c(idx), 'Color', c.modulation, 'LineWidth', 0.85);
xlim([0 cfg.zoom_s]); ylim([-1.2 1.2]); title('Estados NPP');
legend({'$s_a$','$s_b$','$s_c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vsa(idx), 'Color', c.voltage_dark, 'LineWidth', 0.95);
ylabel('$v_s^a$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth', 0.95);
ylabel('$i_s^a$ [A]', 'Interpreter','latex');
xlim([0 cfg.zoom_s]); title('Fase a: tension y corriente');
ax = gca;
ax.YAxis(1).Color = c.voltage_dark;
ax.YAxis(2).Color = c.current;
legend({'$v_s^a$','$i_s^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth', 0.9);
plot(t_rel, tr.ib(idx), 'Color', c.current_dark, 'LineWidth', 0.9);
plot(t_rel, tr.ic(idx), 'Color', c.current_light, 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('[A]'); title('Corrientes AC');
legend({'$i_s^a$','$i_s^b$','$i_s^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth', 0.9);
plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('[A]'); title('Corrientes DC inverter');
legend({'$i_{dcp}$','$i_{dcn}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vsb(idx), 'Color', c.voltage_dark, 'LineWidth', 0.9);
plot(t_rel, tr.vpv(idx), 'Color', c.voltage, 'LineWidth', 1.0);
xlim([0 cfg.zoom_s]); ylabel('[V]'); title('Rama FV-boost');
legend({'$v_{Sb}$','$v_{PV}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.ps(idx), 'Color', c.power, 'LineWidth', 0.9);
plot(t_rel, tr.p_pv(idx), 'Color', c.power_secondary, 'LineWidth', 0.9);
ylabel('[W]');
yyaxis right;
plot(t_rel, tr.qs(idx)/1000, 'Color', c.modulation, 'LineWidth', 0.9);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xlim([0 cfg.zoom_s]); title('Potencias');
ax = gca;
ax.YAxis(1).Color = c.power;
ax.YAxis(2).Color = c.modulation;
legend({'$p_s$','$p_{PV}$','$q_s$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth', 0.95);
plot(t_rel, tr.vnp(idx), 'Color', c.voltage, 'LineWidth', 0.85);
xlim([0 cfg.zoom_s]); ylabel('[V]'); title('Enlace DC');
xlabel('Tiempo relativo al ultimo ciclo [s]');
legend({'$v_{dc}$','$\delta v_{dc}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

local_export(fig, fullfile(fig_dir, 'base_compact_last20ms.png'));
close(fig);
end

function local_plot_ac_converter_voltages(tr, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name','Task-like AC converter voltages', 'Color','w', ...
    'Position',[90 60 1120 820]);
tiledlayout(4, 1, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vsa(idx), 'Color', c.voltage, 'LineWidth', 0.95);
plot(t_rel, tr.vsb_grid(idx), 'Color', c.voltage_dark, 'LineWidth', 0.95);
plot(t_rel, tr.vsc(idx), 'Color', [0.55 0.82 0.38], 'LineWidth', 0.95);
xlim([0 cfg.zoom_s]); ylabel('$v_s^{abc}$ [V]', 'Interpreter','latex');
ylim(local_limits([tr.vsa(idx); tr.vsb_grid(idx); tr.vsc(idx)], 0.08));
legend({'$v_s^a$','$v_s^b$','$v_s^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
stairs(t_rel, tr.vpa(idx), 'Color', c.voltage, 'LineWidth', 0.9);
stairs(t_rel, tr.vpb(idx), 'Color', c.voltage_dark, 'LineWidth', 0.9);
stairs(t_rel, tr.vpc(idx), 'Color', [0.55 0.82 0.38], 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('$v_{p}^{abc}$ [V]', 'Interpreter','latex');
ylim(local_limits([tr.vpa(idx); tr.vpb(idx); tr.vpc(idx)], 0.08));
legend({'$v_{p}^a$','$v_{p}^b$','$v_{p}^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vra(idx), 'Color', c.voltage, 'LineWidth', 0.9);
plot(t_rel, tr.vrb(idx), 'Color', c.voltage_dark, 'LineWidth', 0.9);
plot(t_rel, tr.vrc(idx), 'Color', [0.55 0.82 0.38], 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('$v_r^{abc}$ [V]', 'Interpreter','latex');
ylim(local_limits([tr.vra(idx); tr.vrb(idx); tr.vrc(idx)], 0.08));
legend({'$v_r^a$','$v_r^b$','$v_r^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth', 0.9);
plot(t_rel, tr.ib(idx), 'Color', c.current_dark, 'LineWidth', 0.9);
plot(t_rel, tr.ic(idx), 'Color', c.current_light, 'LineWidth', 0.9);
xlim([0 cfg.zoom_s]); ylabel('$i_s^{abc}$ [A]', 'Interpreter','latex');
xlabel('Tiempo relativo al ultimo ciclo [s]');
ylim(local_limits([tr.ia(idx); tr.ib(idx); tr.ic(idx)], 0.08));
legend({'$i_s^a$','$i_s^b$','$i_s^c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

local_export(fig, fullfile(fig_dir, 'base_ac_converter_voltages_last20ms.png'));
close(fig);
end

function local_plot_standard_one_phase(tr, op, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t0 = tr.t(find(idx, 1, 'first'));
t_rel = tr.t(idx) - t0;
tri_p = local_carrier_positive(tr.t(idx), cfg);
tri_n = local_carrier_negative(tr.t(idx), cfg);
mnorm = sqrt(2/3)*hypot(op.md, op.mq)*ones(nnz(idx), 1);

fig = figure('Name','Panel estandar nominal fase a', 'Color','w', ...
    'Position',[70 30 1150 1450]);
tiledlayout(8, 1, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vsa(idx), 'Color', c.voltage_dark, 'LineWidth',0.95);
ylabel('$v_s^a$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.ia(idx), 'Color', c.current, 'LineWidth',0.95);
ylabel('$i_s^a$ [A]', 'Interpreter','latex');
xlim([0 cfg.zoom_s]);
title('Fase a: tension de red y corriente nominal');
legend({'$v_s^a$','$i_s^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);
local_match_axis_colors(c.voltage_dark, c.current);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.qs(idx)/1e3, 'Color', c.power, 'LineWidth',0.95);
xlim([0 cfg.zoom_s]); ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Potencia reactiva instantanea');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.vdc1(idx), 'Color', c.voltage, 'LineWidth',0.9);
plot(t_rel, tr.vdc2(idx), 'Color', c.voltage_light, 'LineWidth',0.9);
plot(t_rel, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth',1.0);
xlim([0 cfg.zoom_s]); ylabel('[V]');
title('Enlace DC partido');
legend({'$v_{dc1}$','$v_{dc2}$','$v_{dc}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ma(idx), 'Color', c.modulation, 'LineWidth',1.0);
plot(t_rel, tri_p, 'Color', c.reference, 'LineWidth',0.8);
plot(t_rel, tri_n, 'Color', c.reference, 'LineWidth',0.8);
xlim([0 cfg.zoom_s]); ylim([-1.15 1.15]);
ylabel('$m_r^a/c$', 'Interpreter','latex');
title('Moduladora de fase a y portadoras NPP');
legend({'$m_r^a$','$c_p$','$c_n$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
stairs(t_rel, tr.s_a(idx), 'Color', [0.10 0.10 0.10], 'LineWidth',0.75);
xlim([0 cfg.zoom_s]); ylim([-1.2 1.2]);
ylabel('$s_a$', 'Interpreter','latex');
title('Estado NPP de fase a');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth',0.85);
plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth',0.85);
plot(t_rel, tr.iD(idx), 'Color', c.current_dark, 'LineWidth',0.85);
xlim([0 cfg.zoom_s]); ylabel('[A]');
title('Corrientes DC pulsantes');
legend({'$i_{dcp}$','$i_{dcn}$','$i_D$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.ipv(idx), 'Color', c.current, 'LineWidth',0.9);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.vpv(idx), 'Color', c.voltage_dark, 'LineWidth',0.9);
ylabel('$v_{PV}$ [V]', 'Interpreter','latex');
xlim([0 cfg.zoom_s]);
title('Rama FV');
legend({'$i_{PV}$','$v_{PV}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);
local_match_axis_colors(c.current, c.voltage_dark);

nexttile; hold on; grid on; box on;
plot(t_rel, mnorm, 'Color', c.modulation_dark, 'LineWidth',1.0);
yline(2/sqrt(3), '--', 'Color', c.reference, 'LineWidth',0.9);
xlim([0 cfg.zoom_s]); ylim([0, 1.25]);
ylabel('$\Vert m\Vert_{fis}$', 'Interpreter','latex');
xlabel('Tiempo relativo al ultimo ciclo [s]');
title('Norma fisica de modulacion');
legend({'$|m|_{fis}$','$2/\sqrt{3}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

sgtitle('Panel estandar nominal: NPP FV conmutado, fase a', ...
    'FontWeight','bold');
local_export(fig, fullfile(fig_dir, 'base_standard_one_phase_last20ms.png'));
close(fig);
end

function y = local_carrier_positive(t, cfg)
y = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
end

function y = local_carrier_negative(t, cfg)
y = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
end

function local_match_axis_colors(left_color, right_color)
ax = gca;
ax.YAxis(1).Color = left_color;
ax.YAxis(2).Color = right_color;
end

function vpv = local_pv_voltage(ipv, cfg)
arg = max(1 - ipv./cfg.Ipv_max, 1e-12);
vpv = cfg.Vpv_max + cfg.k_pv.*log(arg);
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

function yl = local_limits(y, margin_frac)
y = y(:);
y = y(isfinite(y));
if isempty(y)
    yl = [-1 1];
    return;
end
ymin = min(y); ymax = max(y);
span = max(ymax - ymin, 1e-9);
yl = [ymin - margin_frac*span, ymax + margin_frac*span];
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

function local_copy_selected(fig_dir, selected_fig_dir, names)
for k = 1:numel(names)
    src = fullfile(fig_dir, names(k));
    if exist(src, 'file')
        copyfile(src, fullfile(selected_fig_dir, names(k)));
    end
end
end

function val = local_get(s, name, default_value)
if isstruct(s) && isfield(s, name)
    val = s.(name);
else
    val = default_value;
end
end

function c = local_palette()
c.modulation = [0.00 0.45 0.95];
c.modulation_light = [0.20 0.60 0.95];
c.modulation_dark = [0.00 0.25 0.70];
c.voltage = [0.35 0.75 0.25];
c.voltage_dark = [0.20 0.55 0.15];
c.voltage_light = [0.55 0.85 0.32];
c.current = [0.93 0.12 0.12];
c.current_dark = [0.90 0.05 0.10];
c.current_light = [1.00 0.38 0.34];
c.power = [0.95 0.45 0.10];
c.power_secondary = [0.93 0.69 0.13];
c.reference = [0.10 0.10 0.10];
c.aux = [0.40 0.40 0.40];
end
