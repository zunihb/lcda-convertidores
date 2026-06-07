%% ANALYZE_NPP_PV_FCS_MPC_CANDIDATES
% Extension E13: evaluador FCS-MPC de un paso para el NPP FV conmutado.
%
% Flujo de lectura:
%   1) Calcula el punto nominal q_s = 5 kVAr capacitivo.
%   2) Enumera estados NPP {-1,0,1}^3 y estado boost {0,1}.
%   3) Predice x[k+1] con retencion de estado durante Ts.
%   4) Ordena candidatos por costo, restricciones y esfuerzo de conmutacion.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'fcs_mpc');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op = local_operating_point_from_qs(5e3, cfg);
snap = local_nominal_snapshot(op, cfg);
candidates = local_evaluate_candidates(op, snap, cfg);
summary = local_summary_table(candidates, op, snap, cfg);

writetable(candidates, fullfile(out_dir, 'fcs_mpc_candidates.csv'));
writetable(summary, fullfile(out_dir, 'fcs_mpc_summary.csv'));
writetable(candidates, fullfile(selected_csv_dir, 'fcs_mpc_candidates.csv'));
writetable(summary, fullfile(selected_csv_dir, 'fcs_mpc_summary.csv'));

fig = local_plot_e13(candidates, op, snap, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, 'fcs_mpc_e13.png');

fprintf('Extension E13 generada en:\n  %s\n', fig_dir);
disp(summary);
disp(candidates(1:min(8, height(candidates)), :));

function cfg = local_default_config()
cfg.Ls = 15e-3;
cfg.Rs = 0.5;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.Ts = 1/cfg.fsw_r;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.Vdc_ref = 650;
cfg.Vs_rms_phase = 220;
cfg.Vs_peak_phase = cfg.Vs_rms_phase*sqrt(2);
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.zero_sequence_mode = "third_harmonic";
cfg.theta0 = 0.37*pi;
cfg.t0 = cfg.theta0/cfg.ws;
cfg.i_weight = 1;
cfg.vdc_weight = 2e-3;
cfg.ipv_weight = 0.05;
cfg.vnp_weight = 1e-3;
cfg.switch_weight = 2e-2;
cfg.boost_switch_weight = 2e-2;
cfg.violation_weight = 1e6;
cfg.vdc_min = 600;
cfg.vdc_max = 710;
cfg.vnp_max_abs = 45;
cfg.ipv_min = 0;
cfg.ipv_max_guard = 0.98*cfg.Ipv_max;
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
op.Vdc = cfg.Vdc_ref;
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function snap = local_nominal_snapshot(op, cfg)
theta = cfg.theta0;
t = cfg.t0;
k = sqrt(2/3);
iabc = local_dq_to_abc(op.Isd, op.Isq, theta, k);
x = [iabc; op.Vdc/2; op.Vdc/2; op.Ipv];
m = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);
tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
s_pos = m > tri_p;
s_neg = m < tri_n;
s_now = double(s_pos) - double(s_neg);
tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t, 0.5);
boost_now = double(op.Mb > tri_b);

snap.t = t;
snap.theta = theta;
snap.x = x;
snap.iabc = iabc;
snap.s_now = s_now(:);
snap.boost_now = boost_now;
snap.i_ref_next = local_dq_to_abc(op.Isd, op.Isq, theta + cfg.ws*cfg.Ts, k);
snap.vdc_ref_next = op.Vdc;
snap.vnp_ref_next = 0;
snap.ipv_ref_next = op.Ipv;
end

function candidates = local_evaluate_candidates(op, snap, cfg)
levels = [-1 0 1];
[SA, SB, SC, BOOST] = ndgrid(levels, levels, levels, [0 1]);
n = numel(SA);
rows = cell(n, 1);
for k = 1:n
    s = [SA(k); SB(k); SC(k)];
    boost = BOOST(k);
    [x_next, aux] = local_predict_one_step(snap.x, s, boost, cfg);
    metrics = local_candidate_metrics(x_next, s, boost, op, snap, cfg);
    rows{k} = {s(1), s(2), s(3), boost, metrics.cost_total, ...
        metrics.cost_tracking, metrics.cost_dc, metrics.cost_switch, ...
        metrics.cost_violation, metrics.ierr_norm, metrics.vdc_next, ...
        metrics.vnp_next, metrics.ipv_next, metrics.constraint_ok, ...
        metrics.switch_count, metrics.boost_switch, aux.idcp, aux.idcn, ...
        aux.iD, aux.vra, aux.vrb, aux.vrc};
end

candidates = cell2table(vertcat(rows{:}), 'VariableNames', { ...
    's_a','s_b','s_c','boost_on','cost_total','cost_tracking', ...
    'cost_dc','cost_switch','cost_violation','ierr_norm_a', ...
    'vdc_next_v','vnp_next_v','ipv_next_a','constraint_ok', ...
    'switch_count','boost_switch','idcp_a','idcn_a','iD_a', ...
    'vra_v','vrb_v','vrc_v'});
candidates = sortrows(candidates, {'cost_total','cost_tracking'}, ...
    {'ascend','ascend'});
rank = (1:height(candidates)).';
candidates = addvars(candidates, rank, 'Before', 1);
end

function [x_next, aux] = local_predict_one_step(x, s, boost_on, cfg)
ia = x(1);
ib = x(2);
ic = x(3);
vdc1 = x(4);
vdc2 = x(5);
ipv = min(max(x(6), 0), 0.999999*cfg.Ipv_max);
theta = cfg.theta0;
vabc = cfg.Vs_peak_phase*[sin(theta); ...
    sin(theta - 2*pi/3); sin(theta + 2*pi/3)];

s_pos = s > 0;
s_neg = s < 0;
v_pole = s_pos*vdc1 - s_neg*vdc2;
T_ln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
vr = T_ln*v_pole;
iabc = [ia; ib; ic];
di = (vr - cfg.Rs*iabc - vabc)/cfg.Ls;

iD = (1 - boost_on)*ipv;
idcp = s_pos.'*iabc;
idcn = s_neg.'*iabc;
C_fisico = 2*cfg.Cdc;
dvdc1 = (iD - idcp - vdc1/(cfg.Rdc/2))/C_fisico;
dvdc2 = (iD - idcn - vdc2/(cfg.Rdc/2))/C_fisico;
dipv = (local_pv_voltage(ipv, cfg) - (1 - boost_on)*(vdc1 + vdc2))/cfg.Ldc;

dx = [di; dvdc1; dvdc2; dipv];
x_next = x + cfg.Ts*dx;
aux.idcp = idcp;
aux.idcn = idcn;
aux.iD = iD;
aux.vra = vr(1);
aux.vrb = vr(2);
aux.vrc = vr(3);
end

function metrics = local_candidate_metrics(x_next, s, boost, op, snap, cfg)
i_next = x_next(1:3);
vdc_next = x_next(4) + x_next(5);
vnp_next = x_next(4) - x_next(5);
ipv_next = x_next(6);
ierr = i_next - snap.i_ref_next;
vdc_err = vdc_next - snap.vdc_ref_next;
vnp_err = vnp_next - snap.vnp_ref_next;
ipv_err = ipv_next - snap.ipv_ref_next;
switch_count = sum(abs(s - snap.s_now));
boost_switch = abs(boost - snap.boost_now);

viol = 0;
viol = viol + max(0, cfg.vdc_min - vdc_next)^2;
viol = viol + max(0, vdc_next - cfg.vdc_max)^2;
viol = viol + max(0, abs(vnp_next) - cfg.vnp_max_abs)^2;
viol = viol + max(0, cfg.ipv_min - ipv_next)^2;
viol = viol + max(0, ipv_next - cfg.ipv_max_guard)^2;

metrics.ierr_norm = norm(ierr);
metrics.vdc_next = vdc_next;
metrics.vnp_next = vnp_next;
metrics.ipv_next = ipv_next;
metrics.cost_tracking = cfg.i_weight*sum(ierr.^2) + ...
    cfg.ipv_weight*ipv_err^2;
metrics.cost_dc = cfg.vdc_weight*vdc_err^2 + cfg.vnp_weight*vnp_err^2;
metrics.cost_switch = cfg.switch_weight*switch_count + ...
    cfg.boost_switch_weight*boost_switch;
metrics.cost_violation = cfg.violation_weight*viol;
metrics.cost_total = metrics.cost_tracking + metrics.cost_dc + ...
    metrics.cost_switch + metrics.cost_violation;
metrics.constraint_ok = viol == 0 && op.mnorm <= 2/sqrt(3);
metrics.switch_count = switch_count;
metrics.boost_switch = boost_switch;
end

function summary = local_summary_table(candidates, op, snap, cfg)
best = candidates(1, :);
summary = table();
summary.qs_kvar = op.Qs/1e3;
summary.theta0_deg = snap.theta*180/pi;
summary.ts_us = cfg.Ts*1e6;
summary.num_candidates = height(candidates);
summary.num_constraint_ok = nnz(candidates.constraint_ok);
summary.best_s_a = best.s_a;
summary.best_s_b = best.s_b;
summary.best_s_c = best.s_c;
summary.best_boost_on = best.boost_on;
summary.best_cost_total = best.cost_total;
summary.best_ierr_norm_a = best.ierr_norm_a;
summary.best_vdc_next_v = best.vdc_next_v;
summary.best_vnp_next_v = best.vnp_next_v;
summary.best_ipv_next_a = best.ipv_next_a;
summary.best_switch_count = best.switch_count;
summary.best_boost_switch = best.boost_switch;
summary.mnorm_fis = op.mnorm;
summary.mnorm_limit_third_harmonic = 2/sqrt(3);
end

function fig = local_plot_e13(candidates, op, snap, cfg)
c = local_palette();
top_n = min(12, height(candidates));
top = candidates(1:top_n, :);
best = candidates(1, :);
[x_best, ~] = local_predict_one_step(snap.x, ...
    [best.s_a; best.s_b; best.s_c], best.boost_on, cfg);

fig = figure('Name','E13 FCS MPC candidates', 'Color','w', ...
    'Position',[70 70 1280 880]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
bar(top.rank, top.cost_total, 'FaceColor', c.blue);
grid on;
xlabel('ranking de candidato');
ylabel('$J$ [-]', 'Interpreter','latex');
title('Costo total de los mejores candidatos', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(1:3, snap.iabc, 'o-', 'Color', c.gray, 'LineWidth', 1.1);
plot(1:3, snap.i_ref_next, 's--', 'Color', c.orange, 'LineWidth', 1.1);
plot(1:3, x_best(1:3), 'd-', 'Color', c.blue, 'LineWidth', 1.2);
grid on;
xticks(1:3);
xticklabels({'a','b','c'});
ylabel('$i^{abc}$ [A]', 'Interpreter','latex');
title('Corrientes: actual, referencia y prediccion', 'Interpreter','latex');
legend({'$i[k]$', '$i_{ref}[k+1]$', '$i_{best}[k+1]$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(top.rank, top.ierr_norm_a, 'o-', 'Color', c.blue, 'LineWidth', 1.1);
ylabel('$\|e_i[k+1]\|$ [A]', 'Interpreter','latex');
yyaxis right;
plot(top.rank, top.switch_count + top.boost_switch, 's-', ...
    'Color', c.orange, 'LineWidth', 1.1);
ylabel('conmutaciones candidatas');
grid on;
xlabel('ranking de candidato');
title('Seguimiento vs esfuerzo de conmutacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
stem(top.rank, top.vnp_next_v, 'Color', c.green, 'LineWidth', 1.1);
yline(cfg.vnp_max_abs, '--', 'Color', c.gray);
yline(-cfg.vnp_max_abs, '--', 'Color', c.gray);
grid on;
xlabel('ranking de candidato');
ylabel('$v_{np}[k+1]$ [V]', 'Interpreter','latex');
title('Restriccion de punto neutro', 'Interpreter','latex');
local_style_axes();

sgtitle(sprintf(['Extension E13 - Evaluador FCS--MPC de un paso, ', ...
    'q_s = %.1f kVAr, Ts = %.1f us'], op.Qs/1e3, cfg.Ts*1e6), ...
    'FontWeight','bold');
end

function abc = local_dq_to_abc(d, q, theta, k)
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
elseif mode == "none"
    m = mr;
else
    error('zero_sequence_mode no reconocido.');
end
end

function v = local_pv_voltage(ipv, cfg)
den = max(cfg.Ipv_max - ipv, 1e-6);
v = cfg.Vpv_max - cfg.k_pv*log(cfg.Ipv_max./den);
end

function [ipv, vpv] = local_panel_point_from_power(power, cfg)
pv_power = @(i) i.*local_pv_voltage(i, cfg);
grid = linspace(1e-6, cfg.Ipv_max - 1e-6, 4000);
vals = pv_power(grid) - power;
idx = find(vals(1:end-1).*vals(2:end) <= 0, 1, 'first');
if isempty(idx)
    error('No se encontro punto FV para %.3f W.', power);
end
ipv = fzero(@(i) pv_power(i) - power, [grid(idx), grid(idx + 1)]);
vpv = local_pv_voltage(ipv, cfg);
end

function c = local_palette()
c.blue = [0.0000 0.4470 0.7410];
c.orange = [0.8500 0.3250 0.0980];
c.green = [0.4660 0.6740 0.1880];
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
