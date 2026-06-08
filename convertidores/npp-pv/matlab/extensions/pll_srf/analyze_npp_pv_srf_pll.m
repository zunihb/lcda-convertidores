%% ANALYZE_NPP_PV_SRF_PLL
% Extension E12: SRF-PLL nominal sobre tension de red y tension PCC.
%
% Flujo de lectura:
%   1) Calcula el punto LCL promedio q_s = 5 kVAr capacitivo.
%   2) Simula un SRF-PLL balanceado midiendo v_s o v_pcc.
%   3) Agrega casos con filtro de medicion para separar red/PCC/rizado.
%   4) Exporta figura y tabla liviana para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'pll_srf');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op = local_lcl_operating_point(5e3, cfg);
cases = local_measurement_cases(op, cfg);
sims = arrayfun(@(c) local_simulate_pll(c, cfg), cases);
summary = local_summary_table(sims, cases, op, cfg);
route_summary = local_route_summary_table(summary, cfg);

writetable(summary, fullfile(out_dir, 'srf_pll_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'srf_pll_summary.csv'));
writetable(route_summary, fullfile(out_dir, 'srf_pll_route_summary.csv'));
writetable(route_summary, fullfile(selected_csv_dir, ...
    'srf_pll_route_summary.csv'));

fig = local_plot_e12(sims, cases, op, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, 'srf_pll_e12.png');

fprintf('Extension E12 generada en:\n  %s\n', fig_dir);
disp(summary);

function cfg = local_default_config()
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.Lg = 2e-3;
cfg.Rg = 0.15;
cfg.Lf = 3e-3;
cfg.Rf = 0.10;
cfg.Cf = 8e-6;
cfg.Vdc_ref = 650;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.Rdc = 2000;
cfg.m_fis_max = 2/sqrt(3);
cfg.pll_zeta = 0.707;
cfg.pll_bw_hz = 35;
cfg.t_end = 0.18;
cfg.tail_s = 0.040;
cfg.delta0_deg = 8;
cfg.max_step = 2e-5;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.ripple_hz = 72*cfg.fs;
cfg.ripple_vq_v = 4.0;
cfg.measurement_filter_hz = 500;
cfg.phase_gate_deg = 0.05;
cfg.frequency_gate_hz = 0.10;
end

function op = local_lcl_operating_point(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_grid = A_pq \ [cfg.Ps_ref; Qs];
igd = i_grid(1);
igq = i_grid(2);

vpcc_d = cfg.Vsd + cfg.Rg*igd - cfg.ws*cfg.Lg*igq;
vpcc_q = cfg.Vsq + cfg.Rg*igq + cfg.ws*cfg.Lg*igd;
i_cap_d = cfg.ws*cfg.Cf*vpcc_q;
i_cap_q = -cfg.ws*cfg.Cf*vpcc_d;
i_conv_d = igd + i_cap_d;
i_conv_q = igq + i_cap_q;
v_inv_d = vpcc_d + cfg.Rf*i_conv_d - cfg.ws*cfg.Lf*i_conv_q;
v_inv_q = vpcc_q + cfg.Rf*i_conv_q + cfg.ws*cfg.Lf*i_conv_d;
md = 2*v_inv_d/cfg.Vdc_ref;
mq = 2*v_inv_q/cfg.Vdc_ref;
p_pv_req = cfg.Vdc_ref*(0.5*(md*i_conv_d + mq*i_conv_q) + ...
    cfg.Vdc_ref/cfg.Rdc);
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto FV para q_s = %.4g VAR.', Qs);
end

op.Qs = Qs;
op.Igd = igd;
op.Igq = igq;
op.Vpccd = vpcc_d;
op.Vpccq = vpcc_q;
op.Iconvd = i_conv_d;
op.Iconvq = i_conv_q;
op.Md = md;
op.Mq = mq;
op.Ipv = ipv;
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function cases = local_measurement_cases(op, cfg)
cases(1) = local_case("red", cfg.Vsd, cfg.Vsq, 0, 0, cfg);
cases(2) = local_case("red filtrada", cfg.Vsd, cfg.Vsq, 0, ...
    cfg.measurement_filter_hz, cfg);
cases(3) = local_case("PCC promedio", op.Vpccd, op.Vpccq, 0, 0, cfg);
cases(4) = local_case("PCC con rizado", op.Vpccd, op.Vpccq, ...
    cfg.ripple_vq_v, 0, cfg);
cases(5) = local_case("PCC rizado filtrado", op.Vpccd, op.Vpccq, ...
    cfg.ripple_vq_v, cfg.measurement_filter_hz, cfg);
end

function c = local_case(name, vd, vq, ripple_vq, filter_hz, cfg)
vabs = hypot(vd, vq);
wn = 2*pi*cfg.pll_bw_hz;
c.name = string(name);
c.vd = vd;
c.vq = vq;
c.vabs = vabs;
c.phase_deg = atan2(vq, vd)*180/pi;
c.delta_eq = -atan2(vq, vd);
c.ripple_vq = ripple_vq;
c.filter_hz = filter_hz;
c.kp = 2*cfg.pll_zeta*wn/vabs;
c.ki = wn^2/vabs;
end

function sim = local_simulate_pll(c, cfg)
delta0 = c.delta_eq + cfg.delta0_deg*pi/180;
vq0 = local_vq_raw(0, delta0, c, cfg);
z0 = [delta0; 0; vq0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, z) local_pll_rhs(t, z, c, cfg);
[t, z] = ode45(rhs, [0 cfg.t_end], z0, opts);
sim.name = c.name;
sim.t = t;
sim.delta = z(:, 1);
sim.xi = z(:, 2);
sim.filter_state = z(:, 3);
sim = local_postprocess_sim(sim, c, cfg);
end

function dz = local_pll_rhs(t, z, c, cfg)
delta = z(1);
xi = z(2);
vq_filter = z(3);
vq_raw = local_vq_raw(t, delta, c, cfg);
if c.filter_hz > 0
    vq_used = vq_filter;
    vq_filter_dot = 2*pi*c.filter_hz*(vq_raw - vq_filter);
else
    vq_used = vq_raw;
    vq_filter_dot = 0;
end
omega_hat = cfg.ws + c.kp*vq_used + c.ki*xi;
delta_dot = cfg.ws - omega_hat;
xi_dot = vq_used;
dz = [delta_dot; xi_dot; vq_filter_dot];
end

function vq_raw = local_vq_raw(t, delta, c, cfg)
vq_raw = c.vd*sin(delta) + c.vq*cos(delta);
if c.ripple_vq ~= 0
    vq_raw = vq_raw + c.ripple_vq*sin(2*pi*cfg.ripple_hz*t);
end
end

function sim = local_postprocess_sim(sim, c, cfg)
n = numel(sim.t);
sim.vq_raw = zeros(n, 1);
sim.vq_hat = zeros(n, 1);
sim.omega_hat = zeros(n, 1);
sim.phase_error_deg = zeros(n, 1);
sim.frequency_error_hz = zeros(n, 1);
sim.va = zeros(n, 1);
for k = 1:n
    t = sim.t(k);
    delta = sim.delta(k);
    sim.vq_raw(k) = local_vq_raw(t, delta, c, cfg);
    if c.filter_hz > 0
        sim.vq_hat(k) = sim.filter_state(k);
    else
        sim.vq_hat(k) = sim.vq_raw(k);
    end
    sim.omega_hat(k) = cfg.ws + c.kp*sim.vq_hat(k) + c.ki*sim.xi(k);
    sim.phase_error_deg(k) = (delta - c.delta_eq)*180/pi;
    sim.frequency_error_hz(k) = (sim.omega_hat(k) - cfg.ws)/(2*pi);
    theta = cfg.ws*t;
    sim.va(k) = sqrt(2/3)*(c.vd*sin(theta) + c.vq*cos(theta));
    if c.ripple_vq ~= 0
        sim.va(k) = sim.va(k) + sqrt(2/3)*c.ripple_vq* ...
            sin(2*pi*cfg.ripple_hz*t);
    end
end
end

function summary = local_summary_table(sims, cases, op, cfg)
n = numel(sims);
case_name = strings(n, 1);
route_name = strings(n, 1);
measurement_point = strings(n, 1);
error_sign = strings(n, 1);
measured_phase_deg = zeros(n, 1);
ripple_vq_v = zeros(n, 1);
filter_hz = zeros(n, 1);
kp = zeros(n, 1);
ki = zeros(n, 1);
tail_phase_error_mean_deg = zeros(n, 1);
tail_phase_error_pp_deg = zeros(n, 1);
tail_frequency_error_rms_hz = zeros(n, 1);
tail_vq_rms_v = zeros(n, 1);
tail_vq_raw_rms_v = zeros(n, 1);
settling_time_ms = zeros(n, 1);

for k = 1:n
    sim = sims(k);
    c = cases(k);
    tail_idx = sim.t >= (cfg.t_end - cfg.tail_s);
    case_name(k) = c.name;
    route_name(k) = local_route_name(c.name);
    measurement_point(k) = local_measurement_point(c.name);
    error_sign(k) = "reference_minus_estimated";
    measured_phase_deg(k) = c.phase_deg;
    ripple_vq_v(k) = c.ripple_vq;
    filter_hz(k) = c.filter_hz;
    kp(k) = c.kp;
    ki(k) = c.ki;
    tail_phase_error_mean_deg(k) = mean(sim.phase_error_deg(tail_idx));
    tail_phase_error_pp_deg(k) = max(sim.phase_error_deg(tail_idx)) - ...
        min(sim.phase_error_deg(tail_idx));
    tail_frequency_error_rms_hz(k) = local_rms(sim.frequency_error_hz(tail_idx));
    tail_vq_rms_v(k) = local_rms(sim.vq_hat(tail_idx));
    tail_vq_raw_rms_v(k) = local_rms(sim.vq_raw(tail_idx));
    settling_time_ms(k) = local_settling_time_ms(sim.t, ...
        sim.phase_error_deg, 0.1);
end

qs_kvar = repmat(op.Qs/1e3, n, 1);
vpcc_phase_deg = repmat(atan2(op.Vpccq, op.Vpccd)*180/pi, n, 1);
mnorm_fis = repmat(op.mnorm, n, 1);
pll_bw_hz = repmat(cfg.pll_bw_hz, n, 1);
summary = table(case_name, qs_kvar, measured_phase_deg, vpcc_phase_deg, ...
    route_name, measurement_point, error_sign, mnorm_fis, pll_bw_hz, ...
    ripple_vq_v, filter_hz, kp, ki, ...
    tail_phase_error_mean_deg, tail_phase_error_pp_deg, ...
    tail_frequency_error_rms_hz, tail_vq_rms_v, tail_vq_raw_rms_v, ...
    settling_time_ms);
end

function route_summary = local_route_summary_table(summary, cfg)
route_name = ["sin_lcl"; "con_lcl"; "con_lcl"];
measurement_point = ["red_base"; "pcc_promedio"; "pcc_rizado_filtrado"];
source_case = ["red"; "PCC promedio"; "PCC rizado filtrado"];
tail_phase_error_mean_deg = zeros(3, 1);
tail_phase_error_pp_deg = zeros(3, 1);
tail_frequency_error_rms_hz = zeros(3, 1);
tail_vq_rms_v = zeros(3, 1);
settling_time_ms = zeros(3, 1);
passes_nominal_gate = false(3, 1);
for k = 1:3
    idx = summary.case_name == source_case(k);
    tail_phase_error_mean_deg(k) = summary.tail_phase_error_mean_deg(idx);
    tail_phase_error_pp_deg(k) = summary.tail_phase_error_pp_deg(idx);
    tail_frequency_error_rms_hz(k) = summary.tail_frequency_error_rms_hz(idx);
    tail_vq_rms_v(k) = summary.tail_vq_rms_v(idx);
    settling_time_ms(k) = summary.settling_time_ms(idx);
    passes_nominal_gate(k) = ...
        abs(tail_phase_error_mean_deg(k)) < cfg.phase_gate_deg && ...
        tail_frequency_error_rms_hz(k) < cfg.frequency_gate_hz;
end
error_sign = repmat("reference_minus_estimated", 3, 1);
pll_type = repmat("continuous_srf_pll", 3, 1);
Ts_pll_us = nan(3, 1);
route_summary = table(route_name, measurement_point, source_case, pll_type, ...
    error_sign, Ts_pll_us, tail_phase_error_mean_deg, ...
    tail_phase_error_pp_deg, tail_frequency_error_rms_hz, tail_vq_rms_v, ...
    settling_time_ms, passes_nominal_gate);
end

function route_name = local_route_name(case_name)
if startsWith(case_name, "red")
    route_name = "sin_lcl";
else
    route_name = "con_lcl";
end
end

function point = local_measurement_point(case_name)
if case_name == "red" || case_name == "red filtrada"
    point = "red_base";
elseif case_name == "PCC promedio"
    point = "pcc_promedio";
elseif case_name == "PCC con rizado"
    point = "pcc_rizado";
else
    point = "pcc_rizado_filtrado";
end
end

function value = local_rms(x)
value = sqrt(mean(x.^2));
end

function ts_ms = local_settling_time_ms(t, e, band_deg)
idx = find(abs(e) > band_deg, 1, 'last');
if isempty(idx)
    ts_ms = 0;
elseif idx == numel(t)
    ts_ms = nan;
else
    ts_ms = 1e3*t(idx + 1);
end
end

function fig = local_plot_e12(sims, cases, op, cfg)
c = local_palette();
fig = figure('Name','E12 SRF PLL', 'Color','w', ...
    'Position',[70 70 1280 860]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims(k).t, sims(k).phase_error_deg, ...
        'Color', c.lines(k, :), 'LineWidth', 1.2);
end
yline(0, '--', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\delta-\delta_o$ [deg]', 'Interpreter','latex');
title('Error de fase respecto de la senal medida', 'Interpreter','latex');
legend({cases.name}, 'Location','best');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims(k).t, sims(k).frequency_error_hz, ...
        'Color', c.lines(k, :), 'LineWidth', 1.2);
end
yline(0, '--', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\hat f-f_0$ [Hz]', 'Interpreter','latex');
title('Error de frecuencia estimada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims(k).t, sims(k).vq_hat, ...
        'Color', c.lines(k, :), 'LineWidth', 1.0);
end
yline(0, '--', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$v_q^{\hat\theta}$ [V]', 'Interpreter','latex');
title('Variable de error del SRF--PLL', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    tail_idx = sims(k).t >= (cfg.t_end - 0.020);
    t0 = sims(k).t(find(tail_idx, 1, 'first'));
    plot(1e3*(sims(k).t(tail_idx) - t0), sims(k).va(tail_idx), ...
        'Color', c.lines(k, :), 'LineWidth', 1.0);
end
grid on;
xlabel('$t$ relativo [ms]', 'Interpreter','latex');
ylabel('$v_a$ medido [V]', 'Interpreter','latex');
title('Ventana final de tension medida', 'Interpreter','latex');
local_style_axes();

sgtitle(sprintf(['Extension E12 - SRF--PLL nominal balanceado, ', ...
    'q_s = %.1f kVAr, fase PCC = %.2f deg'], ...
    op.Qs/1e3, atan2(op.Vpccq, op.Vpccd)*180/pi), ...
    'FontWeight','bold');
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
c.lines = [0.0000 0.4470 0.7410;
           0.3010 0.7450 0.9330;
           0.8500 0.3250 0.0980;
           0.9290 0.6940 0.1250;
           0.4660 0.6740 0.1880];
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
