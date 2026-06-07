%% PLOT_NPP_PV_OPERATING_POINTS
% Genera figuras de senales nominales para puntos de operacion del NPP FV.
%
% Las figuras son de lectura LCDA: muestran voltajes de red, corrientes,
% moduladoras, potencias y variables FV/DC para cada punto de operacion.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
out_dir = fullfile(root_dir, 'outputs', 'operating_points');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);

cfg = local_default_config();
ops = [
    local_operating_point_from_qs(5e3, cfg)
    local_operating_point_from_qs(2e3, cfg)
    local_operating_point_from_qs(-2e3, cfg)
    local_operating_point_from_qs(-5e3, cfg)
];

summary = local_summary_table(ops);
writetable(summary, fullfile(out_dir, 'operating_points_summary.csv'));

for k = 1:numel(ops)
    fig = local_plot_operating_point(ops(k), cfg);
    local_export(fig, fullfile(fig_dir, ops(k).file_slug + ".png"));
end

fprintf('Figuras de puntos de operacion generadas en:\n  %s\n', fig_dir);
disp(summary);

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
cfg.t = linspace(0, 1/cfg.fs, 5000).';
end

function op = local_operating_point_from_qs(Qs, cfg)
Vsd = cfg.Vsd;
Vsq = cfg.Vsq;
Vdc = cfg.Vdc_ref;

A_pq = [Vsd, Vsq;
        Vsq, -Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);

mrd = 2*(Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mrq = 2*(Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;

P_loss_ac = cfg.Rs*(isd^2 + isq^2);
P_loss_dc = Vdc^2/cfg.Rdc;
Ppv_req = cfg.Ps_ref + P_loss_ac + P_loss_dc;

ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, [0, max(ipv_mpp - 1e-9, 1e-9)]);
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/Vdc;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.Isd = isd;
op.Isq = isq;
op.Vdc = Vdc;
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = Ppv_req;
op.Md = mrd;
op.Mq = mrq;
op.Mb = mb;
op.mnorm = sqrt(2/3)*hypot(mrd, mrq);
op.label = local_q_label(Qs);
op.file_slug = local_q_slug('operating_point', Qs);
end

function fig = local_plot_operating_point(op, cfg)
t = cfg.t;
theta = cfg.ws*t;
k = sqrt(2/3);

vs_abc = local_dq_to_abc(cfg.Vsd, cfg.Vsq, theta, k);
is_abc = local_dq_to_abc(op.Isd, op.Isq, theta, k);
mr_fund_abc = local_dq_to_abc(op.Md, op.Mq, theta, k);
mr_abc = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);
vr_fund_abc = 0.5*op.Vdc*mr_fund_abc;

ps = cfg.Vsd*op.Isd + cfg.Vsq*op.Isq;
qs = cfg.Vsq*op.Isd - cfg.Vsd*op.Isq;

fig = figure('Name',"Punto de operacion " + op.label, ...
    'Color','w','Position',[80 80 1280 820]);
tiledlayout(4,2,'Padding','compact','TileSpacing','compact');

nexttile; hold on; grid on; box on;
plot(t*1e3, vs_abc, 'LineWidth',1.5);
ylabel('v_s^{abc} [V]');
title('Voltajes de red');
legend('a','b','c','Location','northeast');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, is_abc, 'LineWidth',1.5);
ylabel('i_s^{abc} [A]');
title('Corrientes AC balanceadas');
legend('a','b','c','Location','northeast');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, mr_abc, 'LineWidth',1.5);
ylabel('m_r^{abc}');
title('Moduladoras con inyeccion de 3er armonico');
legend('a','b','c','Location','northeast');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, vr_fund_abc, 'LineWidth',1.5);
ylabel('v_r^{abc} [V]');
title('Voltaje fundamental promedio');
legend('a','b','c','Location','northeast');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, ps*ones(size(t)), 'LineWidth',1.7);
plot(t*1e3, qs*ones(size(t))/1e3, '--', 'LineWidth',1.7);
ylabel('P [W] / Q [kVAr]');
title('Potencias de referencia');
legend('p_s','q_s','Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, op.Vdc*ones(size(t)), 'LineWidth',1.7);
plot(t*1e3, op.Vpv*ones(size(t)), '--', 'LineWidth',1.7);
ylabel('V [V]');
title('Enlace DC y panel FV');
legend('v_{dc}','v_{PV}','Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
bar(categorical({'i_s^d','i_s^q','i_{PV}'}), [op.Isd, op.Isq, op.Ipv]);
ylabel('A');
xlabel('');
title('Estados electricos del punto');
local_style_axes();
xlabel('');

nexttile; hold on; grid on; box on;
bar(categorical({'m_r^d','m_r^q','m_b','||m||'}), [op.Md, op.Mq, op.Mb, op.mnorm]);
ylabel('pu');
xlabel('');
title('Entradas estacionarias');
local_style_axes();
xlabel('');

sgtitle("NPP FV nominal - " + op.label, 'FontWeight','bold');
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
