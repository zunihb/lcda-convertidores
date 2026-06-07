%% ANALYZE_NPP_PV_MODULATION_STRATEGY
% Extension E3: tercer armonico vs minmax en el NPP FV.
%
% Flujo de lectura:
%   1) Modelo promedio: moduladoras y margen de saturacion.
%   2) Modelo conmutado: estado de fase a y estacionariedad.
%
% Se usan puntos nominales balanceados q_s = +5 kVAr y q_s = -5 kVAr.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
converter_dir = fullfile(npp_dir, 'matlab', 'converter');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'modulation_strategy');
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
modes = ["third_harmonic", "minmax"];

avg_summary = local_average_summary(ops, modes, cfg);
writetable(avg_summary, fullfile(out_dir, 'modulation_average_summary.csv'));
writetable(avg_summary, fullfile(selected_csv_dir, ...
    'modulation_average_summary.csv'));

fig = local_plot_average_modulation(ops, modes, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'modulation_average_cap_ind_modes.png');

addpath(converter_dir);
switched_cases = cell(numel(ops), numel(modes));
switched_summary = table();
for i_op = 1:numel(ops)
    for i_mode = 1:numel(modes)
        opts = struct('qs_ref', ops(i_op).Qs, ...
            'zero_sequence_mode', modes(i_mode), ...
            'T_sim', cfg.T_sim, 'tail_s', cfg.tail_s, ...
            'zoom_s', cfg.zoom_s, 'skip_plots', true, ...
            'x0_guess', ops(i_op).x0_guess);
        report = run_lcda_npp_pv_base_benchmark(opts);
        data = load(fullfile(report.out_dir, 'base_converter_benchmark.mat'), ...
            'cfg', 'op', 'tr');
        switched_cases{i_op, i_mode} = data;
        switched_summary = [switched_summary; ...
            local_switched_summary(data.tr, data.op, data.cfg, ...
            ops(i_op), modes(i_mode))]; %#ok<AGROW>
    end
end

writetable(switched_summary, fullfile(out_dir, ...
    'modulation_switched_summary.csv'));
writetable(switched_summary, fullfile(selected_csv_dir, ...
    'modulation_switched_summary.csv'));

fig = local_plot_switched_modulation(switched_cases, ops, modes);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'modulation_switched_cap_ind_modes.png');

fprintf('Extension E3 generada en:\n  %s\n', fig_dir);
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
cfg.t = linspace(0, 1/cfg.fs, 4000).';
cfg.T_sim = 0.8;
cfg.tail_s = 0.10;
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
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
op.x0_guess = [isq, ipv, md, mq, mb];
end

function summary = local_average_summary(ops, modes, cfg)
rows = cell(numel(ops)*numel(modes), 1);
row_idx = 0;
for i_op = 1:numel(ops)
    for i_mode = 1:numel(modes)
        row_idx = row_idx + 1;
        mabc = local_modulator_abc(cfg.ws*cfg.t, ops(i_op).Md, ...
            ops(i_op).Mq, modes(i_mode));
        max_abs_m = max(abs(mabc), [], 'all');
        margin_to_one = 1 - max_abs_m;
        zero_seq = mabc - local_modulator_abc(cfg.ws*cfg.t, ...
            ops(i_op).Md, ops(i_op).Mq, "none");
        zero_seq_peak = max(abs(zero_seq(:, 1)));
        rows{row_idx} = {string(ops(i_op).label), modes(i_mode), ...
            ops(i_op).Qs, ops(i_op).mnorm, max_abs_m, margin_to_one, ...
            zero_seq_peak, ops(i_op).Ipv, ops(i_op).Mb};
    end
end
summary = cell2table(vertcat(rows{:}), 'VariableNames', {'case_name', ...
    'zero_sequence_mode','qs_ref_var','mnorm_fis','max_abs_m', ...
    'margin_to_one','zero_sequence_peak','ipv_a','mb'});
end

function summary = local_switched_summary(tr, op, cfg, requested_op, mode)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
case_name = string(requested_op.label);
zero_sequence_mode = string(mode);
qs_ref_var = requested_op.Qs;
max_abs_m_tail = max(abs([tr.ma(tail); tr.mb_mod(tail); tr.mc(tail)]));
switching_events_a_last_cycle = sum(abs(diff(tr.s_a(last_cycle))) > 0);
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
ia_pp_last_cycle_a = max(tr.ia(last_cycle)) - min(tr.ia(last_cycle));
ia_pp_prev_cycle_a = max(tr.ia(prev_cycle)) - min(tr.ia(prev_cycle));
ia_pp_drift_frac = abs(ia_pp_last_cycle_a - ia_pp_prev_cycle_a) / ...
    max(ia_pp_last_cycle_a, eps);
ps_mean_w = mean(tr.ps(tail), 'omitnan');
qs_abs_mean_var = mean(abs(tr.qs(tail)), 'omitnan');
idcp_pp_last_cycle_a = max(tr.idcp(last_cycle)) - min(tr.idcp(last_cycle));
idcn_pp_last_cycle_a = max(tr.idcn(last_cycle)) - min(tr.idcn(last_cycle));
mnorm_fis = sqrt(2/3)*hypot(op.md, op.mq);
stationary_vdc = abs(vdc_slope_v_per_s) < 2.0;
stationary_phase = ia_pp_drift_frac < 0.03;
stationary_core = stationary_vdc && stationary_phase;
summary = table(case_name, zero_sequence_mode, qs_ref_var, mnorm_fis, ...
    max_abs_m_tail, switching_events_a_last_cycle, vdc_slope_v_per_s, ...
    ia_pp_last_cycle_a, ia_pp_prev_cycle_a, ia_pp_drift_frac, ...
    ps_mean_w, qs_abs_mean_var, ...
    idcp_pp_last_cycle_a, idcn_pp_last_cycle_a, stationary_vdc, ...
    stationary_phase, stationary_core);
end

function fig = local_plot_average_modulation(ops, modes, cfg)
c = local_palette();
mode_labels = local_mode_labels();
fig = figure('Name','E3 modulacion promedio', 'Color','w', ...
    'Position',[80 70 1200 820]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');
for i_op = 1:numel(ops)
    op = ops(i_op);
    theta = cfg.ws*cfg.t;
    scale = sqrt(2/3);
    isa = scale*(op.Isd*sin(theta) + op.Isq*cos(theta));
    nexttile(i_op); hold on; grid on; box on;
    plot(cfg.t*1e3, isa, 'Color', c.current, 'LineWidth', 1.1);
    ylabel('$i_s^a$ [A]', 'Interpreter','latex');
    title("Corriente promedio - " + op.label);
    local_style_axes();

    nexttile(i_op + 2); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        mabc = local_modulator_abc(theta, op.Md, op.Mq, modes(i_mode));
        plot(cfg.t*1e3, mabc(:, 1), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 1.15);
    end
    yline(1, '--', 'Color', c.aux);
    yline(-1, '--', 'Color', c.aux);
    ylabel('$m_a$', 'Interpreter','latex');
    title('Moduladora de fase a');
    legend(mode_labels, 'Interpreter','none', 'Location','southoutside', ...
        'NumColumns',2);
    local_style_axes();

    nexttile(i_op + 4); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        mabc = local_modulator_abc(theta, op.Md, op.Mq, modes(i_mode));
        plot(cfg.t*1e3, max(abs(mabc), [], 2), ...
            'Color', local_mode_color(i_mode, c), 'LineWidth', 1.15);
    end
    yline(1, '--', 'Color', c.aux);
    ylabel('$\max |m^{abc}|$', 'Interpreter','latex');
    title('Uso instantaneo del rango PWM');
    local_style_axes();

    nexttile(i_op + 6); hold on; grid on; box on;
    vals = zeros(1, numel(modes));
    for i_mode = 1:numel(modes)
        mabc = local_modulator_abc(theta, op.Md, op.Mq, modes(i_mode));
        vals(i_mode) = 1 - max(abs(mabc), [], 'all');
    end
    bar(1:numel(modes), vals);
    xticks(1:numel(modes));
    xticklabels(mode_labels);
    ylabel('Margen a |m|=1');
    title('Margen de modulacion');
    local_style_axes();
end
sgtitle('Extension E3 - Modelo promedio: tercer armonico vs minmax', ...
    'FontWeight','bold');
end

function fig = local_plot_switched_modulation(cases, ops, modes)
c = local_palette();
mode_labels = local_mode_labels();
fig = figure('Name','E3 modulacion conmutada', 'Color','w', ...
    'Position',[80 60 1200 900]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');
for i_op = 1:numel(ops)
    nexttile(i_op); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        tr = cases{i_op, i_mode}.tr;
        cfg = cases{i_op, i_mode}.cfg;
        idx_tail = tr.t >= tr.t(end) - cfg.tail_s;
        t_tail = tr.t(idx_tail) - tr.t(find(idx_tail, 1, 'first'));
        plot(t_tail, tr.ia(idx_tail), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.9);
    end
    ylabel('$i_s^a$ [A]', 'Interpreter','latex');
    title("Corriente fase a - " + ops(i_op).label);
    legend(mode_labels, 'Interpreter','none', 'Location','southoutside', ...
        'NumColumns',2);
    local_style_axes();

    nexttile(i_op + 2); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        tr = cases{i_op, i_mode}.tr;
        cfg = cases{i_op, i_mode}.cfg;
        idx_zoom = tr.t >= tr.t(end) - cfg.zoom_s;
        t_zoom = tr.t(idx_zoom) - tr.t(find(idx_zoom, 1, 'first'));
        plot(t_zoom, tr.ma(idx_zoom), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.9);
    end
    yline(1, '--', 'Color', c.aux);
    yline(-1, '--', 'Color', c.aux);
    ylabel('$m_a$', 'Interpreter','latex');
    title('Moduladora en ultimo ciclo');
    local_style_axes();

    nexttile(i_op + 4); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        tr = cases{i_op, i_mode}.tr;
        cfg = cases{i_op, i_mode}.cfg;
        idx_zoom = tr.t >= tr.t(end) - cfg.zoom_s;
        t_zoom = tr.t(idx_zoom) - tr.t(find(idx_zoom, 1, 'first'));
        stairs(t_zoom, tr.s_a(idx_zoom), 'Color', ...
            local_mode_color(i_mode, c), 'LineWidth', 0.8);
    end
    ylim([-1.2 1.2]);
    ylabel('$s_a$', 'Interpreter','latex');
    title('Estado NPP fase a');
    local_style_axes();

    nexttile(i_op + 6); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        tr = cases{i_op, i_mode}.tr;
        cfg = cases{i_op, i_mode}.cfg;
        idx_zoom = tr.t >= tr.t(end) - cfg.zoom_s;
        t_zoom = tr.t(idx_zoom) - tr.t(find(idx_zoom, 1, 'first'));
        plot(t_zoom, tr.idcp(idx_zoom), 'Color', ...
            local_mode_color(i_mode, c), 'LineWidth', 0.85);
    end
    xlabel('Tiempo relativo al ultimo ciclo [s]');
    ylabel('$i_{dcp}$ [A]', 'Interpreter','latex');
    title('Pulso DC positivo');
    local_style_axes();
end
sgtitle('Extension E3 - Modelo conmutado: tercer armonico vs minmax', ...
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
elseif mode == "none"
    m = mr;
else
    error('zero_sequence_mode debe ser "third_harmonic", "minmax" o "none".');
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

function color = local_mode_color(i_mode, c)
if i_mode == 1
    color = c.modulation;
else
    color = c.power;
end
end

function labels = local_mode_labels()
labels = {'3er armonico', 'minmax'};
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

function c = local_palette()
c.modulation = [0.00 0.45 0.95];
c.current = [0.93 0.12 0.12];
c.power = [0.95 0.45 0.10];
c.aux = [0.40 0.40 0.40];
end
