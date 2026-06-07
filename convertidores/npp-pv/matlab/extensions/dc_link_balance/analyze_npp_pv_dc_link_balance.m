%% ANALYZE_NPP_PV_DC_LINK_BALANCE
% Extension E2: enlace DC partido y punto neutro del NPP FV.
%
% Flujo de lectura:
%   1) Modelo promedio en puntos capacitivo e inductivo.
%   2) Modelo conmutado en los mismos puntos.
%   3) Resumen de estacionariedad de la ventana final.
%
% Como el caso es balanceado, las figuras muestran solo la fase a.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
converter_dir = fullfile(npp_dir, 'matlab', 'converter');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'dc_link_balance');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
ops = [
    local_operating_point_from_qs(5e3, cfg)
    local_operating_point_from_qs(-5e3, cfg)
];

avg_summary = local_average_summary(ops, cfg);
writetable(avg_summary, fullfile(out_dir, 'dc_link_average_summary.csv'));
writetable(avg_summary, fullfile(selected_csv_dir, 'dc_link_average_summary.csv'));

fig = local_plot_average_cases(ops, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'dc_link_average_cap_ind_one_phase.png');

addpath(converter_dir);
switched_cases = cell(numel(ops), 1);
switched_summary = table();
for k = 1:numel(ops)
    opts = struct('qs_ref', ops(k).Qs, ...
        'zero_sequence_mode', cfg.zero_sequence_mode, ...
        'T_sim', cfg.T_sim, 'tail_s', cfg.tail_s, ...
        'zoom_s', cfg.zoom_s, 'skip_plots', true, ...
        'x0_guess', ops(k).x0_guess);
    report = run_lcda_npp_pv_base_benchmark(opts);
    data = load(fullfile(report.out_dir, 'base_converter_benchmark.mat'), ...
        'cfg', 'op', 'tr');
    switched_cases{k} = data;
    switched_summary = [switched_summary; ...
        local_switched_summary(data.tr, data.op, data.cfg, ops(k))]; %#ok<AGROW>
end

writetable(switched_summary, fullfile(out_dir, 'dc_link_switched_summary.csv'));
writetable(switched_summary, fullfile(selected_csv_dir, ...
    'dc_link_switched_summary.csv'));

fig = local_plot_switched_cases(switched_cases, ops);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'dc_link_switched_cap_ind_one_phase.png');

fprintf('Extension E2 generada en:\n  %s\n', fig_dir);
disp(avg_summary);
disp(switched_summary);

function cfg = local_default_config()
cfg.Rs = 0.5;
cfg.Ls = 15e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Vdc_ref = 650;
cfg.Ps_ref = 0;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.zero_sequence_mode = "third_harmonic";
cfg.t = linspace(0, 1/cfg.fs, 4000).';
cfg.T_sim = 1.0;
cfg.tail_s = 0.12;
cfg.zoom_s = 0.02;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/cfg.Vdc_ref;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/cfg.Vdc_ref;
idc_inv = 0.5*(md*isd + mq*isq);
p_pv_req = cfg.Vdc_ref*(idc_inv + cfg.Vdc_ref/cfg.Rdc);
[ipv, vpv] = local_panel_point_from_power(p_pv_req, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.Isd = isd;
op.Isq = isq;
op.Md = md;
op.Mq = mq;
op.Mb = mb;
op.Vdc = cfg.Vdc_ref;
op.Vdc1 = cfg.Vdc_ref/2;
op.Vdc2 = cfg.Vdc_ref/2;
op.delta_vdc = 0;
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
op.file_slug = local_q_slug("dc_link", Qs);
op.x0_guess = [isq, ipv, md, mq, mb];
end

function summary = local_average_summary(ops, cfg)
n = numel(ops);
case_name = strings(n, 1);
qs_ref_var = zeros(n, 1);
vdc1_mean_v = zeros(n, 1);
vdc2_mean_v = zeros(n, 1);
vdc_mean_v = zeros(n, 1);
delta_mean_v = zeros(n, 1);
vdc_slope_v_per_s = zeros(n, 1);
delta_slope_v_per_s = zeros(n, 1);
mnorm_fis = zeros(n, 1);
ipv_a = zeros(n, 1);
mb = zeros(n, 1);
stationary = true(n, 1);
for k = 1:n
    case_name(k) = string(ops(k).label);
    qs_ref_var(k) = ops(k).Qs;
    vdc1_mean_v(k) = ops(k).Vdc1;
    vdc2_mean_v(k) = ops(k).Vdc2;
    vdc_mean_v(k) = ops(k).Vdc;
    delta_mean_v(k) = ops(k).delta_vdc;
    mnorm_fis(k) = ops(k).mnorm;
    ipv_a(k) = ops(k).Ipv;
    mb(k) = ops(k).Mb;
end
summary = table(case_name, qs_ref_var, vdc1_mean_v, vdc2_mean_v, ...
    vdc_mean_v, delta_mean_v, vdc_slope_v_per_s, ...
    delta_slope_v_per_s, mnorm_fis, ipv_a, mb, stationary);
summary.Properties.UserData.fs_hz = cfg.fs;
end

function summary = local_switched_summary(tr, op, cfg, requested_op)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
case_name = string(requested_op.label);
qs_ref_var = requested_op.Qs;
vdc1_mean_v = mean(tr.vdc1(tail), 'omitnan');
vdc2_mean_v = mean(tr.vdc2(tail), 'omitnan');
vdc_mean_v = mean(tr.vdc(tail), 'omitnan');
delta = tr.vdc1 - tr.vdc2;
delta_mean_v = mean(delta(tail), 'omitnan');
delta_pp_last_cycle_v = max(delta(last_cycle)) - min(delta(last_cycle));
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
delta_slope_v_per_s = local_slope(tr.t(tail), delta(tail));
ia_slope_a_per_s = local_slope(tr.t(tail), tr.ia(tail));
ps_mean_w = mean(tr.ps(tail), 'omitnan');
qs_abs_mean_var = mean(abs(tr.qs(tail)), 'omitnan');
mnorm_fis = sqrt(2/3)*hypot(op.md, op.mq);
ipv_mean_a = mean(tr.ipv(tail), 'omitnan');
stationary_vdc = abs(vdc_slope_v_per_s) < 2.0;
stationary_phase = abs(ia_slope_a_per_s) < 1.0;
stationary_delta = abs(delta_slope_v_per_s) < 2.0;
stationary_core = stationary_vdc && stationary_phase;
summary = table(case_name, qs_ref_var, vdc1_mean_v, vdc2_mean_v, ...
    vdc_mean_v, delta_mean_v, delta_pp_last_cycle_v, ...
    vdc_slope_v_per_s, delta_slope_v_per_s, ia_slope_a_per_s, ...
    ps_mean_w, qs_abs_mean_var, mnorm_fis, ipv_mean_a, stationary_vdc, ...
    stationary_phase, stationary_delta, stationary_core);
end

function fig = local_plot_average_cases(ops, cfg)
c = local_palette();
fig = figure('Name','E2 modelo promedio', 'Color','w', ...
    'Position',[80 70 1180 820]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');
for k = 1:numel(ops)
    op = ops(k);
    t = cfg.t;
    theta = cfg.ws*t;
    scale = sqrt(2/3);
    vsa = scale*(cfg.Vsd*sin(theta) + cfg.Vsq*cos(theta));
    isa = scale*(op.Isd*sin(theta) + op.Isq*cos(theta));
    ma = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);
    ma = ma(:, 1);

    nexttile(k); hold on; grid on; box on;
    yyaxis left;
    plot(t*1e3, vsa, 'Color', c.voltage, 'LineWidth', 1.1);
    ylabel('$v_s^a$ [V]', 'Interpreter','latex');
    yyaxis right;
    plot(t*1e3, isa, 'Color', c.current, 'LineWidth', 1.1);
    ylabel('$i_s^a$ [A]', 'Interpreter','latex');
    title("Fase a promedio - " + op.label);
    local_style_axes();

    nexttile(k + 2); hold on; grid on; box on;
    plot(t*1e3, ma, 'Color', c.modulation, 'LineWidth', 1.2);
    yline(1, '--', 'Color', c.aux);
    yline(-1, '--', 'Color', c.aux);
    ylabel('$m_a$', 'Interpreter','latex');
    title('Moduladora con 3er armonico');
    local_style_axes();

    nexttile(k + 4); hold on; grid on; box on;
    plot(t*1e3, op.Vdc1*ones(size(t)), 'Color', c.voltage, 'LineWidth', 1.2);
    plot(t*1e3, op.Vdc2*ones(size(t)), 'Color', c.voltage_dark, 'LineWidth', 1.2);
    plot(t*1e3, op.Vdc*ones(size(t)), 'Color', c.reference, 'LineWidth', 1.1);
    ylabel('[V]');
    title('Enlace DC promedio');
    legend({'$v_{dc1}$','$v_{dc2}$','$v_{dc}$'}, 'Interpreter','latex', ...
        'Location','eastoutside');
    local_style_axes();

    nexttile(k + 6); hold on; grid on; box on;
    bar(categorical({'q_s','||m||','i_{PV}','m_b'}), ...
        [op.Qs/1e3, op.mnorm, op.Ipv, op.Mb]);
    ylabel('kVAr / pu / A');
    title('Punto estacionario');
    local_style_axes();
end
sgtitle('Extension E2 - Modelo promedio del enlace DC partido', ...
    'FontWeight','bold');
end

function fig = local_plot_switched_cases(cases, ops)
c = local_palette();
fig = figure('Name','E2 modelo conmutado', 'Color','w', ...
    'Position',[80 60 1200 900]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');
for k = 1:numel(cases)
    tr = cases{k}.tr;
    cfg = cases{k}.cfg;
    idx_tail = tr.t >= tr.t(end) - cfg.tail_s;
    t_tail = tr.t(idx_tail) - tr.t(find(idx_tail, 1, 'first'));
    idx_zoom = tr.t >= tr.t(end) - cfg.zoom_s;
    t_zoom = tr.t(idx_zoom) - tr.t(find(idx_zoom, 1, 'first'));
    delta = tr.vdc1 - tr.vdc2;

    nexttile(k); hold on; grid on; box on;
    plot(t_tail, tr.ia(idx_tail), 'Color', c.current, 'LineWidth', 0.9);
    ylabel('$i_s^a$ [A]', 'Interpreter','latex');
    title("Corriente fase a - " + ops(k).label);
    local_style_axes();

    nexttile(k + 2); hold on; grid on; box on;
    plot(t_tail, tr.vdc1(idx_tail), 'Color', c.voltage, 'LineWidth', 0.95);
    plot(t_tail, tr.vdc2(idx_tail), 'Color', c.voltage_dark, 'LineWidth', 0.95);
    ylabel('[V]');
    title('Semienlaces DC');
    legend({'$v_{dc1}$','$v_{dc2}$'}, 'Interpreter','latex', ...
        'Location','eastoutside');
    local_style_axes();

    nexttile(k + 4); hold on; grid on; box on;
    plot(t_tail, delta(idx_tail), 'Color', c.modulation, 'LineWidth', 0.95);
    yline(0, '--', 'Color', c.aux);
    ylabel('$\delta v_{dc}$ [V]', 'Interpreter','latex');
    title('Punto neutro');
    local_style_axes();

    nexttile(k + 6); hold on; grid on; box on;
    plot(t_zoom, tr.idcp(idx_zoom), 'Color', c.current, 'LineWidth', 0.85);
    plot(t_zoom, tr.idcn(idx_zoom), 'Color', c.current_dark, 'LineWidth', 0.85);
    plot(t_zoom, abs(tr.qs(idx_zoom))/1000, 'Color', c.power, 'LineWidth', 0.85);
    xlabel('Tiempo relativo al ultimo ciclo [s]');
    ylabel('[A] / [kVAr]');
    title('Pulsos DC y |q_s|');
    legend({'$i_{dcp}$','$i_{dcn}$','$|q_s|$'}, 'Interpreter','latex', ...
        'Location','eastoutside');
    local_style_axes();
end
sgtitle('Extension E2 - Modelo conmutado en ventana final', ...
    'FontWeight','bold');
end

function m = local_modulator_abc(theta, md, mq, mode)
M_dq = hypot(md, mq);
M_phys = M_dq*sqrt(2/3);
phi = atan2(mq, md);
mr = M_phys*[
    sin(theta + phi), ...
    sin(theta - 2*pi/3 + phi), ...
    sin(theta + 2*pi/3 + phi)
];
if mode == "third_harmonic"
    m = mr + (1/6)*M_phys*sin(3*(theta + phi));
elseif mode == "minmax"
    seq0 = 0.5*(max(mr, [], 2) + min(mr, [], 2));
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

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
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

function local_style_axes()
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
end

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', abs(Qs)/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end

function slug = local_q_slug(prefix, Qs)
if Qs >= 0
    suffix = sprintf('cap_%.0fkvar', abs(Qs)/1e3);
else
    suffix = sprintf('ind_%.0fkvar', abs(Qs)/1e3);
end
slug = prefix + "_" + suffix;
end

function c = local_palette()
c.modulation = [0.00 0.45 0.95];
c.voltage = [0.35 0.75 0.25];
c.voltage_dark = [0.20 0.55 0.15];
c.current = [0.93 0.12 0.12];
c.current_dark = [0.90 0.05 0.10];
c.power = [0.95 0.45 0.10];
c.reference = [0.10 0.10 0.10];
c.aux = [0.40 0.40 0.40];
end
