%% RUN_NPP_PV_LCL_OPERATING_POINTS
% Puntos de operacion nominales del NPP FV con filtro LCL promedio.
%
% El flujo es intencionalmente conservador:
%   1) Se fija la corriente de red requerida por la compensacion reactiva.
%   2) Se calcula el PCC y la corriente del convertidor que alimenta al LCL.
%   3) Se calcula la tension fundamental del convertidor y sus moduladoras.
%   4) Se exportan figuras para comparar red vs convertidor.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'lcl_operating_points');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
ops = [
    local_lcl_operating_point(5e3, cfg)
    local_lcl_operating_point(2e3, cfg)
    local_lcl_operating_point(-2e3, cfg)
    local_lcl_operating_point(-5e3, cfg)
];

summary = local_summary_table(ops);
writetable(summary, fullfile(out_dir, 'lcl_operating_points_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'lcl_operating_points_summary.csv'));

for k = 1:numel(ops)
    fig = local_plot_lcl_operating_point(ops(k), cfg);
    local_export(fig, fullfile(fig_dir, ops(k).file_slug + ".png"));
end

fig = local_plot_lcl_average_one_phase([ops(1), ops(end)], cfg);
local_export(fig, fullfile(fig_dir, 'lcl_average_cap_ind_one_phase.png'));
copyfile(fullfile(fig_dir, 'lcl_average_cap_ind_one_phase.png'), ...
    fullfile(selected_fig_dir, 'lcl_average_cap_ind_one_phase.png'));
close(fig);

fprintf('Figuras LCL generadas en:\n  %s\n', fig_dir);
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

cfg.Rdc = 2000;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.zero_sequence_mode = "third_harmonic";
cfg.t = linspace(0, 1/cfg.fs, 5000).';
end

function op = local_lcl_operating_point(Qs, cfg)
Vsd = cfg.Vsd;
Vsq = cfg.Vsq;

A_pq = [Vsd, Vsq;
        Vsq, -Vsd];
i_grid = A_pq \ [cfg.Ps_ref; Qs];
igd = i_grid(1);
igq = i_grid(2);

v_pcc_d = Vsd + cfg.Rg*igd - cfg.ws*cfg.Lg*igq;
v_pcc_q = Vsq + cfg.Rg*igq + cfg.ws*cfg.Lg*igd;

i_cap_d = cfg.ws*cfg.Cf*v_pcc_q;
i_cap_q = -cfg.ws*cfg.Cf*v_pcc_d;
i_conv_d = igd + i_cap_d;
i_conv_q = igq + i_cap_q;

v_inv_d = v_pcc_d + cfg.Rf*i_conv_d - cfg.ws*cfg.Lf*i_conv_q;
v_inv_q = v_pcc_q + cfg.Rf*i_conv_q + cfg.ws*cfg.Lf*i_conv_d;

mrd = 2*v_inv_d/cfg.Vdc_ref;
mrq = 2*v_inv_q/cfg.Vdc_ref;
mnorm = sqrt(2/3)*hypot(mrd, mrq);

p_grid = Vsd*igd + Vsq*igq;
q_grid = Vsq*igd - Vsd*igq;
p_conv = v_inv_d*i_conv_d + v_inv_q*i_conv_q;
p_loss_dc = cfg.Vdc_ref^2/cfg.Rdc;
p_pv_req = p_conv + p_loss_dc;
[ipv, vpv] = local_panel_point_from_power(p_pv_req, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.Ps = p_grid;
op.Qs_check = q_grid;
op.Igd = igd;
op.Igq = igq;
op.Iconvd = i_conv_d;
op.Iconvq = i_conv_q;
op.Icapd = i_cap_d;
op.Icapq = i_cap_q;
op.Vpccd = v_pcc_d;
op.Vpccq = v_pcc_q;
op.Vinvd = v_inv_d;
op.Vinvq = v_inv_q;
op.Md = mrd;
op.Mq = mrq;
op.Mb = mb;
op.mnorm = mnorm;
op.Vpv = vpv;
op.Ipv = ipv;
op.Ppv = p_pv_req;
op.Lf = cfg.Lf;
op.Lg = cfg.Lg;
op.Cf = cfg.Cf;
op.label = local_q_label(Qs);
op.file_slug = local_q_slug('lcl_operating_point', Qs);
end

function fig = local_plot_lcl_operating_point(op, cfg)
t = cfg.t;
theta = cfg.ws*t;
k = sqrt(2/3);

vs_abc = local_dq_to_abc(cfg.Vsd, cfg.Vsq, theta, k);
ig_abc = local_dq_to_abc(op.Igd, op.Igq, theta, k);
iconv_abc = local_dq_to_abc(op.Iconvd, op.Iconvq, theta, k);
icap_abc = local_dq_to_abc(op.Icapd, op.Icapq, theta, k);
vpcc_abc = local_dq_to_abc(op.Vpccd, op.Vpccq, theta, k);
vinv_abc = local_dq_to_abc(op.Vinvd, op.Vinvq, theta, k);
mabc = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);

fig = figure('Name',"LCL " + op.label, 'Color','w', ...
    'Position',[70 70 1320 900]);
tiledlayout(4,2,'Padding','compact','TileSpacing','compact');

local_plot_abc(t, vs_abc, 'Voltajes de red', 'v_s^{abc} [V]');
local_plot_abc(t, ig_abc, 'Corrientes de red', 'i_g^{abc} [A]');
local_plot_abc(t, iconv_abc, 'Corrientes del convertidor', 'i_r^{abc} [A]');
local_plot_abc(t, icap_abc, 'Corriente del capacitor LCL', 'i_c^{abc} [A]');
local_plot_abc(t, vpcc_abc, 'Tension PCC promedio', 'v_{pcc}^{abc} [V]');
local_plot_abc(t, vinv_abc, 'Tension fundamental del convertidor', 'v_r^{abc} [V]');

nexttile; hold on; grid on; box on;
plot(t*1e3, mabc, 'LineWidth',1.5);
ylabel('m_r^{abc}');
title('Moduladoras con inyeccion de 3er armonico');
legend('a','b','c','Location','northeast');
local_style_axes();

nexttile; hold on; grid on; box on;
bar(categorical({'i_g^q','i_r^q','i_c^q','||m||','i_{PV}'}), ...
    [op.Igq, op.Iconvq, op.Icapq, op.mnorm, op.Ipv]);
ylabel('A / pu');
title('Resumen del punto');
local_style_axes();
xlabel('');

sgtitle("NPP FV con filtro LCL promedio - " + op.label, 'FontWeight','bold');
end

function fig = local_plot_lcl_average_one_phase(ops, cfg)
c = local_palette();
fig = figure('Name','E4 LCL promedio fase a', 'Color','w', ...
    'Position',[80 70 1180 860]);
tiledlayout(4, 2, 'Padding','compact', 'TileSpacing','compact');
for idx_op = 1:numel(ops)
    op = ops(idx_op);
    t = cfg.t;
    theta = cfg.ws*t;
    k = sqrt(2/3);
    iga = k*(op.Igd*sin(theta) + op.Igq*cos(theta));
    ira = k*(op.Iconvd*sin(theta) + op.Iconvq*cos(theta));
    ica = k*(op.Icapd*sin(theta) + op.Icapq*cos(theta));
    vpcca = k*(op.Vpccd*sin(theta) + op.Vpccq*cos(theta));
    vinva = k*(op.Vinvd*sin(theta) + op.Vinvq*cos(theta));
    mabc = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);

    nexttile(idx_op); hold on; grid on; box on;
    plot(t*1e3, iga, 'Color', c.current, 'LineWidth',1.1);
    plot(t*1e3, ira, 'Color', c.modulation, 'LineWidth',1.1);
    plot(t*1e3, ica, 'Color', c.power, 'LineWidth',1.0);
    ylabel('[A]');
    title("Corrientes fase a - " + op.label);
    legend({'$i_g^a$','$i_r^a$','$i_c^a$'}, 'Interpreter','latex', ...
        'Location','southoutside', 'NumColumns',3);
    local_style_axes();

    nexttile(idx_op + 2); hold on; grid on; box on;
    plot(t*1e3, vpcca, 'Color', c.voltage, 'LineWidth',1.1);
    plot(t*1e3, vinva, 'Color', c.voltage_dark, 'LineWidth',1.1);
    ylabel('[V]');
    title('PCC y tension fundamental del convertidor');
    legend({'$v_{pcc}^a$','$v_r^a$'}, 'Interpreter','latex', ...
        'Location','southoutside', 'NumColumns',2);
    local_style_axes();

    nexttile(idx_op + 4); hold on; grid on; box on;
    plot(t*1e3, mabc(:,1), 'Color', c.modulation, 'LineWidth',1.15);
    yline(1, '--', 'Color', [0.45 0.45 0.45]);
    yline(-1, '--', 'Color', [0.45 0.45 0.45]);
    ylabel('$m_a$', 'Interpreter','latex');
    title('Moduladora con 3er armonico');
    local_style_axes();

    nexttile(idx_op + 6); hold on; grid on; box on;
    bar(categorical({'i_g^q','i_r^q','i_c^q','||m||'}), ...
        [op.Igq, op.Iconvq, op.Icapq, op.mnorm]);
    ylabel('A / pu');
    title('Separacion dq del LCL');
    local_style_axes();
    xlabel('');
end
sgtitle('Extension E4 - LCL promedio: red, convertidor y PCC', ...
    'FontWeight','bold');
end

function local_plot_abc(t, y, ttl, ylab)
nexttile; hold on; grid on; box on;
plot(t*1e3, y, 'LineWidth',1.5);
ylabel(ylab);
title(ttl);
legend('a','b','c','Location','northeast');
local_style_axes();
end

function abc = local_dq_to_abc(d, q, theta, k)
abc = [
    k*(d*sin(theta) + q*cos(theta)), ...
    k*(d*sin(theta - 2*pi/3) + q*cos(theta - 2*pi/3)), ...
    k*(d*sin(theta + 2*pi/3) + q*cos(theta + 2*pi/3))
];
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
ipv = fzero(@(i) local_pv_power(i, cfg) - p_req, [0, max(ipv_mpp - 1e-9, 1e-9)]);
vpv = local_pv_voltage(ipv, cfg);
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function summary = local_summary_table(ops)
summary = struct2table(rmfield(ops, {'label','file_slug'}));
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
xlabel('t [ms]');
end

function c = local_palette()
c.current = [0.93 0.12 0.12];
c.modulation = [0.00 0.45 0.95];
c.power = [0.95 0.45 0.10];
c.voltage = [0.35 0.75 0.25];
c.voltage_dark = [0.20 0.55 0.15];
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
    slug = sprintf('%s_cap_%dkvar', prefix, round(abs(Qs)/1e3));
else
    slug = sprintf('%s_ind_%dkvar', prefix, round(abs(Qs)/1e3));
end
end

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
end
