%% ANALYZE_NPP_PV_LCL_MIMO_FREQUENCY
% Analisis MIMO en frecuencia del modelo promedio NPP FV + LCL.
%
% Flujo de lectura:
%   1) Linealiza el LCL en q_s = +5 kVAr y q_s = -5 kVAr.
%   2) Compara dos salidas: y1 = [i_r^d i_r^q i_PV] y
%      y2 = [i_g^d i_g^q i_PV].
%   3) Reporta sigma_max, sigma_min y kappa(H(jw)).
%   4) Marca 50 Hz, frecuencia resonante LCL y f_sw,r.
%   5) Exporta figuras y CSVs para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'lcl_mimo_frequency');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
ops = [
    local_lcl_operating_point(5e3, cfg)
    local_lcl_operating_point(-5e3, cfg)
];

cases = cell(numel(ops), 1);
summary = table();
for k = 1:numel(ops)
    cases{k} = local_frequency_case(ops(k), cfg);
    summary = [summary; local_summary_rows(cases{k}, cfg)]; %#ok<AGROW>
end

freq_table = local_frequency_table(cases, cfg);
writetable(summary, fullfile(out_dir, 'lcl_mimo_frequency_summary.csv'));
writetable(freq_table, fullfile(out_dir, 'lcl_mimo_frequency_curves.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'lcl_mimo_frequency_summary.csv'));
writetable(freq_table, fullfile(selected_csv_dir, ...
    'lcl_mimo_frequency_curves.csv'));

fig_y1 = local_plot_bode(cases, "y1", cfg);
local_save_selected(fig_y1, fig_dir, selected_fig_dir, ...
    'lcl_mimo_bode_converter_current.png');

fig_y2 = local_plot_bode(cases, "y2", cfg);
local_save_selected(fig_y2, fig_dir, selected_fig_dir, ...
    'lcl_mimo_bode_grid_current.png');

fig_cmp = local_plot_conditioning_comparison(cases, cfg);
local_save_selected(fig_cmp, fig_dir, selected_fig_dir, ...
    'lcl_mimo_conditioning_comparison.png');

fprintf('Modulo MIMO LCL generado en:\n  %s\n', out_dir);
fprintf('f_res = %.3f Hz, omega_res = %.3g rad/s\n', ...
    cfg.f_res_hz, cfg.w_res);
disp(summary);

function cfg = local_default_config()
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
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
cfg.fd_step = 1e-6;
cfg.fsw_r = 3.6e3;
cfg.f_hz = logspace(0, log10(5e4), 1200).';
cfg.w = 2*pi*cfg.f_hz;
cfg.w_res = sqrt((cfg.Lf + cfg.Lg)/(cfg.Lf*cfg.Lg*cfg.Cf));
cfg.f_res_hz = cfg.w_res/(2*pi);
cfg.marker_freqs_hz = [50, cfg.f_res_hz, cfg.fsw_r];
cfg.marker_labels = ["50 Hz", "f_{res}", "f_{sw,r}"];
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
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = string(local_q_label(Qs));
end

function data = local_frequency_case(op, cfg)
[A, B] = local_linear_model(op, cfg);
C_y1 = [1 0 0 0 0 0 0 0;
        0 1 0 0 0 0 0 0;
        0 0 0 0 0 0 0 1];
C_y2 = [0 0 0 0 1 0 0 0;
        0 0 0 0 0 1 0 0;
        0 0 0 0 0 0 0 1];
D = zeros(3, 3);

data.op = op;
data.A = A;
data.B = B;
data.y1 = local_frequency_metrics(A, B, C_y1, D, cfg);
data.y2 = local_frequency_metrics(A, B, C_y2, D, cfg);
data.label = op.label;
data.qs_kvar = op.Qs/1e3;
end

function metrics = local_frequency_metrics(A, B, C, D, cfg)
nw = numel(cfg.w);
nout = size(C, 1);
sigma_max = zeros(nw, 1);
sigma_min = zeros(nw, 1);
kappa = zeros(nw, 1);
for k = 1:nw
    H = C*((1i*cfg.w(k)*eye(size(A)) - A)\B) + D;
    s = svd(H);
    sigma_max(k) = s(1);
    sigma_min(k) = s(end);
    kappa(k) = sigma_max(k)/max(sigma_min(k), eps);
end
metrics.C = C;
metrics.D = D;
metrics.sigma_max = sigma_max;
metrics.sigma_min = sigma_min;
metrics.kappa = kappa;
end

function [A, B] = local_linear_model(op, cfg)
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

function summary = local_summary_rows(data, cfg)
freqs = [50, cfg.f_res_hz, cfg.fsw_r];
freq_name = ["50_Hz"; "f_res"; "f_sw_r"];
rows = cell(2*numel(freqs), 1);
row = 0;
for y_name = ["y1", "y2"]
    metrics = data.(y_name);
    for k = 1:numel(freqs)
        row = row + 1;
        idx = local_nearest(cfg.f_hz, freqs(k));
        rows{row} = {data.label, data.qs_kvar, y_name, freq_name(k), ...
            cfg.f_hz(idx), metrics.sigma_max(idx), ...
            metrics.sigma_min(idx), metrics.kappa(idx), data.op.mnorm};
    end
end
summary = cell2table(vertcat(rows{:}), 'VariableNames', {'case_name', ...
    'qs_kvar','output_set','frequency_label','frequency_hz', ...
    'sigma_max','sigma_min','kappa','mnorm_fis'});
end

function freq_table = local_frequency_table(cases, cfg)
rows = {};
for i = 1:numel(cases)
    data = cases{i};
    for y_name = ["y1", "y2"]
        metrics = data.(y_name);
        for k = 1:numel(metrics.kappa)
            rows(end+1, :) = {data.label, data.qs_kvar, y_name, ...
                k, cfg.f_hz(k), metrics.sigma_max(k), metrics.sigma_min(k), ...
                metrics.kappa(k)}; %#ok<AGROW>
        end
    end
end
freq_table = cell2table(rows, 'VariableNames', {'case_name','qs_kvar', ...
    'output_set','freq_index','frequency_hz','sigma_max','sigma_min', ...
    'kappa'});
end

function fig = local_plot_bode(cases, output_set, cfg)
c = local_palette();
if output_set == "y1"
    fig_name = 'Bode MIMO LCL salida corriente convertidor';
    sg = 'Bode MIMO LCL - y_1 = [i_r^d, i_r^q, i_{PV}]';
else
    fig_name = 'Bode MIMO LCL salida corriente red';
    sg = 'Bode MIMO LCL - y_2 = [i_g^d, i_g^q, i_{PV}]';
end

fig = figure('Name', fig_name, 'Color','w', 'Position',[70 70 1180 860]);
tiledlayout(3, 1, 'Padding','compact', 'TileSpacing','compact');
labels = strings(numel(cases), 1);

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    metrics = cases{i}.(output_set);
    plot(cfg.f_hz, metrics.sigma_max, local_line_style(i), ...
        'Color', local_case_color(cases{i}.qs_kvar, c), 'LineWidth', 1.6);
    labels(i) = cases{i}.label;
end
set(gca, 'XScale','log', 'YScale','log');
local_frequency_markers(cfg);
ylabel('\sigma_{max}(H)');
ylim([1e-2, 1e3]);
title('Ganancia maxima');
legend(labels, 'Location','best', 'Interpreter','none');
local_style_axes();

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    metrics = cases{i}.(output_set);
    plot(cfg.f_hz, metrics.sigma_min, local_line_style(i), ...
        'Color', local_case_color(cases{i}.qs_kvar, c), 'LineWidth', 1.6);
end
set(gca, 'XScale','log', 'YScale','log');
local_frequency_markers(cfg);
ylim([1e-4, 1e2]);
ylabel('\sigma_{min}(H)');
title('Ganancia minima');
local_style_axes();

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    metrics = cases{i}.(output_set);
    plot(cfg.f_hz, metrics.kappa, local_line_style(i), ...
        'Color', local_case_color(cases{i}.qs_kvar, c), 'LineWidth', 1.6);
end
set(gca, 'XScale','log', 'YScale','log');
local_frequency_markers(cfg);
ylim([1, 1e3]);
xlabel('f [Hz]');
ylabel('\kappa(H)');
title('Condicionamiento MIMO');
local_style_axes();

sgtitle(sg, 'FontWeight','bold');
end

function fig = local_plot_conditioning_comparison(cases, cfg)
c = local_palette();
fig = figure('Name','Comparacion condicionamiento LCL', 'Color','w', ...
    'Position',[70 70 1180 660]);
tiledlayout(1, 2, 'Padding','compact', 'TileSpacing','compact');
for i = 1:numel(cases)
    nexttile; hold on; grid on; box on;
    plot(cfg.f_hz, cases{i}.y1.kappa, '-', 'Color', c.curr, ...
        'LineWidth', 1.7, 'DisplayName', 'y_1: i_r');
    plot(cfg.f_hz, cases{i}.y2.kappa, '--', 'Color', c.grid, ...
        'LineWidth', 1.7, 'DisplayName', 'y_2: i_g');
    set(gca, 'XScale','log', 'YScale','log');
    local_frequency_markers(cfg);
    xlabel('f [Hz]');
    ylabel('\kappa(H)');
    title(sprintf('%s', cases{i}.label));
    legend('Location','best', 'Interpreter','tex');
    local_style_axes();
end
sgtitle('Condicionamiento MIMO con salidas internas y de red', ...
    'FontWeight','bold');
end

function local_frequency_markers(cfg)
colors = [0.15 0.15 0.15; 0.55 0.15 0.65; 0.95 0.45 0.10];
for k = 1:numel(cfg.marker_freqs_hz)
    xline(cfg.marker_freqs_hz(k), ':', cfg.marker_labels(k), ...
        'Color', colors(k, :), 'LineWidth', 1.0, ...
        'LabelOrientation','horizontal', 'HandleVisibility','off');
end
xlim([cfg.f_hz(1), cfg.f_hz(end)]);
end

function color = local_case_color(qs_kvar, c)
if qs_kvar >= 0
    color = c.cap;
else
    color = c.ind;
end
end

function style = local_line_style(idx)
styles = {'-', '--', '-.', ':'};
style = styles{min(idx, numel(styles))};
end

function idx = local_nearest(x, value)
[~, idx] = min(abs(x - value));
end

function [ipv, vpv] = local_panel_point_from_power(Ppv_req, cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, ...
    0.999999*cfg.Ipv_max);
Pmax = local_pv_power(ipv_mpp, cfg);
if Ppv_req <= 0 || Ppv_req > Pmax
    error('Punto FV fuera de rango: Ppv_req = %.4g W, Pmax = %.4g W.', ...
        Ppv_req, Pmax);
end
ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, ...
    [0, max(ipv_mpp - 1e-9, 1e-9)]);
vpv = local_pv_voltage(ipv, cfg);
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', Qs/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function c = local_palette()
c.cap = [0.00 0.45 0.95];
c.ind = [0.95 0.45 0.10];
c.curr = [0.93 0.12 0.12];
c.grid = [0.00 0.55 0.25];
end

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
path_out = fullfile(fig_dir, file_name);
local_export(fig, path_out);
copyfile(path_out, fullfile(selected_fig_dir, file_name));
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
