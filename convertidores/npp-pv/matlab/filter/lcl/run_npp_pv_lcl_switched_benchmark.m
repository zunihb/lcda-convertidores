%% RUN_NPP_PV_LCL_SWITCHED_BENCHMARK
% Benchmark conmutado del NPP FV con filtro LCL para puntos nominales.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'lcl_switched_benchmark');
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

summaries = table();
traces = cell(numel(ops), 1);
for k = 1:numel(ops)
    fprintf('LCL conmutado: %s, T_sim = %.3f s\n', ops(k).label, cfg.T_sim);
    tr = local_run_switched_case(ops(k), cfg);
    traces{k} = tr;
    summary_k = local_summary(tr, ops(k), cfg);
    summaries = [summaries; summary_k]; %#ok<AGROW>
    local_plot_switched_case(tr, ops(k), cfg, fig_dir);
    local_plot_task_detail(tr, ops(k), cfg, fig_dir);
end

writetable(summaries, fullfile(out_dir, 'lcl_switched_summary.csv'));
writetable(summaries, fullfile(selected_csv_dir, 'lcl_switched_summary.csv'));
fig = local_plot_switched_one_phase(traces([1, numel(traces)]), ...
    [ops(1), ops(end)], cfg);
local_export(fig, fullfile(fig_dir, 'lcl_switched_cap_ind_one_phase.png'));
copyfile(fullfile(fig_dir, 'lcl_switched_cap_ind_one_phase.png'), ...
    fullfile(selected_fig_dir, 'lcl_switched_cap_ind_one_phase.png'));
close(fig);
fig_std = local_plot_standard_lcl_one_phase(traces{1}, ops(1), cfg);
local_export(fig_std, fullfile(fig_dir, 'lcl_standard_one_phase_last20ms.png'));
copyfile(fullfile(fig_dir, 'lcl_standard_one_phase_last20ms.png'), ...
    fullfile(selected_fig_dir, 'lcl_standard_one_phase_last20ms.png'));
close(fig_std);
fprintf('Benchmark LCL conmutado listo:\n  %s\n', out_dir);
disp(summaries);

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
% 72 es par y multiplo de 3: portadora sincronizada trifasica a 3.6 kHz
% para fs = 50 Hz. Usar el mismo criterio que el NPP conmutado base.
cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.zero_sequence_mode = "third_harmonic";

cfg.T_sim = 0.35;
cfg.tail_s = 0.08;
cfg.zoom_s = 0.02;
cfg.max_step = 3e-6;
cfg.rel_tol = 1e-5;
cfg.abs_tol = 1e-7;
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

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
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
op.Md = 2*v_inv_d/cfg.Vdc_ref;
op.Mq = 2*v_inv_q/cfg.Vdc_ref;
op.mnorm = sqrt(2/3)*hypot(op.Md, op.Mq);

p_conv = v_inv_d*i_conv_d + v_inv_q*i_conv_q;
p_pv_req = p_conv + cfg.Vdc_ref^2/cfg.Rdc;
[op.Ipv, op.Vpv] = local_panel_point_from_power(p_pv_req, cfg);
op.Ppv = p_pv_req;
op.Mb = 1 - op.Vpv/cfg.Vdc_ref;
op.label = local_q_label(Qs);
op.file_slug = local_q_slug('lcl_switched', Qs);
end

function tr = local_run_switched_case(op, cfg)
x0 = local_initial_state(op, cfg);
ode_opts = odeset('MaxStep', cfg.max_step, 'RelTol', cfg.rel_tol, ...
    'AbsTol', cfg.abs_tol);
[t, x] = ode15s(@(tt, xx) local_model_switched_lcl(tt, xx, op, cfg), ...
    [0 cfg.T_sim], x0, ode_opts);
tr = local_postprocess(t, x, op, cfg);
end

function x0 = local_initial_state(op, cfg)
theta0 = 0;
k = sqrt(2/3);
ir0 = local_dq_to_abc_vec(op.Iconvd, op.Iconvq, theta0, k);
vc0 = local_dq_to_abc_vec(op.Vpccd, op.Vpccq, theta0, k);
ig0 = local_dq_to_abc_vec(op.Igd, op.Igq, theta0, k);
x0 = [ir0; vc0; ig0; cfg.Vdc_ref/2; cfg.Vdc_ref/2; op.Ipv];
end

function dx = local_model_switched_lcl(t, x, op, cfg)
ir = x(1:3);
vc = x(4:6);
ig = x(7:9);
vdc1 = x(10);
vdc2 = x(11);
ipv = min(max(x(12), 0), 0.999999*cfg.Ipv_max);

theta = cfg.ws*t;
vgrid = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); sin(theta + 2*pi/3)];

m = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);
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
sb = op.Mb > tri_b;
iD = (1 - sb)*ipv;
idcp = s_rp.'*ir;
idcn = s_rn.'*ir;
C_fisico = 2*cfg.Cdc;
dvdc1 = (iD - idcp - vdc1/(cfg.Rdc/2))/C_fisico;
dvdc2 = (iD - idcn - vdc2/(cfg.Rdc/2))/C_fisico;
dipv = (local_pv_voltage(ipv, cfg) - (1 - sb)*(vdc1 + vdc2))/cfg.Ldc;

dx = [dir; dvc; dig; dvdc1; dvdc2; dipv];
end

function tr = local_postprocess(t, x, op, cfg)
n = numel(t);
tr.t = t(:);
tr.ira = x(:,1); tr.irb = x(:,2); tr.irc = x(:,3);
tr.vpcca = x(:,4); tr.vpccb = x(:,5); tr.vpccc = x(:,6);
tr.iga = x(:,7); tr.igb = x(:,8); tr.igc = x(:,9);
tr.vdc1 = x(:,10); tr.vdc2 = x(:,11); tr.ipv = x(:,12);
tr.vdc = tr.vdc1 + tr.vdc2;
tr.vpv = local_pv_voltage(tr.ipv, cfg);
tr.p_pv = tr.vpv.*tr.ipv;
tr.ma = zeros(n,1); tr.mb_mod = zeros(n,1); tr.mc = zeros(n,1);
tr.s_a = zeros(n,1); tr.s_b = zeros(n,1); tr.s_c = zeros(n,1);
tr.idcp = zeros(n,1); tr.idcn = zeros(n,1); tr.iD = zeros(n,1);
tr.ps = zeros(n,1); tr.qs = zeros(n,1);

k_clarke = sqrt(2/3);
for idx = 1:n
    theta = cfg.ws*t(idx);
    vgrid = cfg.Vs_peak_phase*[sin(theta); sin(theta - 2*pi/3); sin(theta + 2*pi/3)];
    m = local_modulator_abc(theta, op.Md, op.Mq, cfg.zero_sequence_mode);
    tr.ma(idx) = m(1); tr.mb_mod(idx) = m(2); tr.mc(idx) = m(3);
    tri_p = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(idx) - pi/2, 0.5);
    tri_n = -0.5 + 0.5*sawtooth(2*pi*cfg.fsw_r*t(idx) - pi/2, 0.5);
    s_rp = m > tri_p;
    s_rn = m < tri_n;
    levels = double(s_rp) - double(s_rn);
    tr.s_a(idx) = levels(1); tr.s_b(idx) = levels(2); tr.s_c(idx) = levels(3);
    ir = [tr.ira(idx); tr.irb(idx); tr.irc(idx)];
    tr.idcp(idx) = s_rp.'*ir;
    tr.idcn(idx) = s_rn.'*ir;
    tri_b = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t(idx), 0.5);
    sb = op.Mb > tri_b;
    tr.iD(idx) = (1 - sb)*tr.ipv(idx);

    ig = [tr.iga(idx); tr.igb(idx); tr.igc(idx)];
    i_alpha = k_clarke*(ig(1) - 0.5*ig(2) - 0.5*ig(3));
    i_beta = k_clarke*(sqrt(3)/2*ig(2) - sqrt(3)/2*ig(3));
    v_alpha = k_clarke*(vgrid(1) - 0.5*vgrid(2) - 0.5*vgrid(3));
    v_beta = k_clarke*(sqrt(3)/2*vgrid(2) - sqrt(3)/2*vgrid(3));
    tr.ps(idx) = v_alpha*i_alpha + v_beta*i_beta;
    tr.qs(idx) = v_beta*i_alpha - v_alpha*i_beta;
end
end

function summary = local_summary(tr, op, cfg)
tail = tr.t >= tr.t(end) - cfg.tail_s;
last_cycle = tr.t >= tr.t(end) - 1/cfg.fs;
prev_cycle = tr.t >= tr.t(end) - 2/cfg.fs & tr.t < tr.t(end) - 1/cfg.fs;
case_name = string(op.label);
qs_ref_var = op.Qs;
qs_signed_mean_var = mean(tr.qs(tail), 'omitnan');
qs_abs_mean_var = mean(abs(tr.qs(tail)), 'omitnan');
ps_mean_w = mean(tr.ps(tail), 'omitnan');
vdc_mean_v = mean(tr.vdc(tail), 'omitnan');
vpv_mean_v = mean(tr.vpv(tail), 'omitnan');
ipv_mean_a = mean(tr.ipv(tail), 'omitnan');
ig_pp_a = max(tr.iga(last_cycle)) - min(tr.iga(last_cycle));
ir_pp_a = max(tr.ira(last_cycle)) - min(tr.ira(last_cycle));
vpcc_pp_v = max(tr.vpcca(last_cycle)) - min(tr.vpcca(last_cycle));
ig_pp_prev_a = max(tr.iga(prev_cycle)) - min(tr.iga(prev_cycle));
ir_pp_prev_a = max(tr.ira(prev_cycle)) - min(tr.ira(prev_cycle));
vpcc_pp_prev_v = max(tr.vpcca(prev_cycle)) - min(tr.vpcca(prev_cycle));
ig_pp_drift_frac = abs(ig_pp_a - ig_pp_prev_a) / max(ig_pp_a, eps);
ir_pp_drift_frac = abs(ir_pp_a - ir_pp_prev_a) / max(ir_pp_a, eps);
vpcc_pp_drift_frac = abs(vpcc_pp_v - vpcc_pp_prev_v) / max(vpcc_pp_v, eps);
vdc_slope_v_per_s = local_slope(tr.t(tail), tr.vdc(tail));
idcp_pp_a = max(tr.idcp(last_cycle)) - min(tr.idcp(last_cycle));
idcn_pp_a = max(tr.idcn(last_cycle)) - min(tr.idcn(last_cycle));
mnorm = op.mnorm;
modulation_limit = 2/sqrt(3);
stationary_modulation = mnorm <= modulation_limit;
stationary_vdc = abs(vdc_slope_v_per_s) < 10.0;
stationary_grid_current = ig_pp_drift_frac < 0.05;
stationary_converter_current = ir_pp_drift_frac < 0.05;
stationary_pcc_voltage = vpcc_pp_drift_frac < 0.05;
stationary_core = stationary_vdc && stationary_grid_current && ...
    stationary_converter_current && stationary_pcc_voltage && ...
    stationary_modulation;
summary = table(case_name, qs_ref_var, qs_signed_mean_var, qs_abs_mean_var, ps_mean_w, ...
    vdc_mean_v, vpv_mean_v, ipv_mean_a, ig_pp_a, ir_pp_a, ...
    vpcc_pp_v, ig_pp_drift_frac, ir_pp_drift_frac, vpcc_pp_drift_frac, ...
    vdc_slope_v_per_s, idcp_pp_a, idcn_pp_a, mnorm, modulation_limit, ...
    stationary_vdc, stationary_grid_current, stationary_converter_current, ...
    stationary_pcc_voltage, stationary_modulation, stationary_core);
end

function fig = local_plot_switched_one_phase(traces, ops, cfg)
c = local_palette();
fig = figure('Name','LCL conmutado fase a', 'Color','w', ...
    'Position',[80 60 1180 900]);
tiledlayout(4, 2, 'Padding','compact', 'TileSpacing','compact');
for idx_op = 1:numel(ops)
    tr = traces{idx_op};
    idx_tail = tr.t >= tr.t(end) - cfg.tail_s;
    t_tail = tr.t(idx_tail) - tr.t(find(idx_tail, 1, 'first'));
    idx_zoom = tr.t >= tr.t(end) - cfg.zoom_s;
    t_zoom = tr.t(idx_zoom) - tr.t(find(idx_zoom, 1, 'first'));

    nexttile(idx_op); hold on; grid on; box on;
    plot(t_tail, tr.iga(idx_tail), 'Color', c.current, 'LineWidth',0.9);
    plot(t_tail, tr.ira(idx_tail), 'Color', c.modulation, 'LineWidth',0.9);
    ylabel('[A]');
    title("Corrientes fase a - " + ops(idx_op).label);
    legend({'$i_g^a$','$i_r^a$'}, 'Interpreter','latex', ...
        'Location','southoutside', 'NumColumns',2);

    nexttile(idx_op + 2); hold on; grid on; box on;
    plot(t_tail, tr.vpcca(idx_tail), 'Color', c.voltage, 'LineWidth',0.9);
    ylabel('$v_{pcc}^a$ [V]', 'Interpreter','latex');
    title('Tension PCC fase a');

    nexttile(idx_op + 4); hold on; grid on; box on;
    plot(t_zoom, tr.ma(idx_zoom), 'Color', c.modulation, 'LineWidth',0.9);
    stairs(t_zoom, tr.s_a(idx_zoom), 'Color', [0.1 0.1 0.1], ...
        'LineWidth',0.75);
    ylim([-1.2 1.2]);
    ylabel('$m_a / s_a$', 'Interpreter','latex');
    title('Moduladora y estado NPP');

    nexttile(idx_op + 6); hold on; grid on; box on;
    plot(t_zoom, tr.idcp(idx_zoom), 'Color', c.current, 'LineWidth',0.85);
    plot(t_zoom, tr.idcn(idx_zoom), 'Color', c.modulation, 'LineWidth',0.85);
    plot(t_zoom, abs(tr.qs(idx_zoom))/1e3, 'Color', c.power, 'LineWidth',0.85);
    xlabel('Tiempo relativo al ultimo ciclo [s]');
    ylabel('[A] / [kVAr]');
    title('Pulsos DC y |q_s|');
    legend({'$i_{dcp}$','$i_{dcn}$','$|q_s|$'}, 'Interpreter','latex', ...
        'Location','southoutside', 'NumColumns',3);
end
sgtitle('NPP FV con LCL conmutado: red, convertidor y PCC', ...
    'FontWeight','bold');
end

function fig = local_plot_standard_lcl_one_phase(tr, op, cfg)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t0 = tr.t(find(idx, 1, 'first'));
t_rel = tr.t(idx) - t0;
tri_p = local_carrier_positive(tr.t(idx), cfg);
tri_n = local_carrier_negative(tr.t(idx), cfg);
ic_a = tr.ira(idx) - tr.iga(idx);
mnorm = op.mnorm*ones(nnz(idx), 1);

fig = figure('Name','Panel estandar LCL fase a', 'Color','w', ...
    'Position',[70 30 1150 1450]);
tiledlayout(8, 1, 'TileSpacing','compact', 'Padding','compact');

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vpcca(idx), 'Color', c.voltage_dark, 'LineWidth',0.95);
ylabel('$v_{pcc}^a$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.iga(idx), 'Color', c.current, 'LineWidth',0.95);
ylabel('$i_g^a$ [A]', 'Interpreter','latex');
xlim([0 cfg.zoom_s]);
title('Fase a: tension PCC y corriente de red');
legend({'$v_{pcc}^a$','$i_g^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);
local_match_axis_colors(c.voltage_dark, c.current);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ira(idx), 'Color', c.current_dark, 'LineWidth',0.9);
plot(t_rel, tr.iga(idx), 'Color', c.current, 'LineWidth',0.9);
plot(t_rel, ic_a, 'Color', c.modulation, 'LineWidth',0.9);
xlim([0 cfg.zoom_s]); ylabel('[A]');
title('Separacion LCL de fase a');
legend({'$i_r^a$','$i_g^a$','$i_c^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.qs(idx)/1e3, 'Color', c.power, 'LineWidth',0.95);
xlim([0 cfg.zoom_s]); ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Potencia reactiva medida en red');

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
plot(t_rel, mnorm, 'Color', c.modulation_dark, 'LineWidth',1.0);
yline(2/sqrt(3), '--', 'Color', c.reference, 'LineWidth',0.9);
xlim([0 cfg.zoom_s]); ylim([0, 1.25]);
ylabel('$\Vert m\Vert_{fis}$', 'Interpreter','latex');
xlabel('Tiempo relativo al ultimo ciclo [s]');
title('Norma fisica de modulacion');
legend({'$|m|_{fis}$','$2/\sqrt{3}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

sgtitle('Panel estandar LCL: NPP FV conmutado, fase a', ...
    'FontWeight','bold');
end

function local_plot_switched_case(tr, op, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name',"LCL switched " + op.label, 'Color','w', ...
    'Position',[70 40 1220 980]);
tiledlayout(4,2,'Padding','compact','TileSpacing','compact');

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vpcca(idx), 'Color', c.voltage, 'LineWidth',0.9);
ylabel('$v_{pcc}^a$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.iga(idx), 'Color', c.current, 'LineWidth',0.9);
ylabel('$i_g^a$ [A]', 'Interpreter','latex');
title('Fase a: tension PCC y corriente de red');
legend({'$v_{pcc}^a$','$i_g^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ma(idx), 'Color', c.modulation, 'LineWidth',1.0);
plot(t_rel, tr.mb_mod(idx), 'Color', c.modulation_light, 'LineWidth',1.0);
plot(t_rel, tr.mc(idx), 'Color', c.modulation_dark, 'LineWidth',1.0);
ylabel('$m_{abc}$', 'Interpreter','latex');
ylim([-1.15 1.15]);
title('Moduladoras con tercer armonico');
legend({'$m_a$','$m_b$','$m_c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.iga(idx), 'Color', c.current, 'LineWidth',0.9);
plot(t_rel, tr.ira(idx), 'Color', c.current_dark, 'LineWidth',0.9);
ylabel('$i^a$ [A]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.vpcca(idx), 'Color', c.voltage, 'LineWidth',0.9);
ylabel('$v_{pcc}^a$ [V]', 'Interpreter','latex');
title('Separacion LCL en fase a');
legend({'$i_g^a$','$i_r^a$','$v_{pcc}^a$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
stairs(t_rel, tr.s_a(idx), 'Color', [0.1 0.1 0.1], 'LineWidth',0.75);
stairs(t_rel, tr.s_b(idx), 'Color', c.modulation, 'LineWidth',0.75);
stairs(t_rel, tr.s_c(idx), 'Color', c.modulation_dark, 'LineWidth',0.75);
ylabel('$s_{abc}$', 'Interpreter','latex');
ylim([-1.2 1.2]);
title('Estados NPP');
legend({'$s_a$','$s_b$','$s_c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.iga(idx), 'Color', c.current, 'LineWidth',0.9);
plot(t_rel, tr.igb(idx), 'Color', c.current_dark, 'LineWidth',0.9);
plot(t_rel, tr.igc(idx), 'Color', c.current_light, 'LineWidth',0.9);
ylabel('$i_g^{abc}$ [A]', 'Interpreter','latex');
title('Corrientes de red balanceadas');
legend({'a','b','c'}, 'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth',0.85);
plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth',0.85);
ylabel('[A]');
title('Corrientes DC del inversor');
legend({'$i_{dcp}$','$i_{dcn}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.ps(idx), 'Color', c.power, 'LineWidth',0.85);
plot(t_rel, tr.p_pv(idx), 'Color', c.power_secondary, 'LineWidth',0.85);
ylabel('[W]');
yyaxis right;
plot(t_rel, tr.qs(idx)/1e3, 'Color', c.power, 'LineWidth',0.85);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Potencias instantaneas');
xlabel('Tiempo relativo [s]');
legend({'$p_s$','$p_{PV}$','$q_s$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);

nexttile; hold on; grid on; box on;
yyaxis left;
plot(t_rel, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth',1.0);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_rel, tr.iD(idx), 'Color', c.current, 'LineWidth',0.85);
ylabel('$i_D$ [A]', 'Interpreter','latex');
title('Enlace DC y rama FV-boost');
xlabel('Tiempo relativo [s]');
legend({'$v_{dc}$','$i_D$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

sgtitle("NPP FV con LCL conmutado - " + op.label, 'FontWeight','bold');
local_export(fig, fullfile(fig_dir, op.file_slug + ".png"));
close(fig);
end

function local_plot_task_detail(tr, op, cfg, fig_dir)
c = local_palette();
idx = tr.t >= tr.t(end) - cfg.zoom_s;
t_rel = tr.t(idx) - tr.t(find(idx, 1, 'first'));
fig = figure('Name',"LCL task detail " + op.label, 'Color','w', ...
    'Position',[80 60 980 900]);
tiledlayout(4,1,'Padding','compact','TileSpacing','compact');

nexttile; hold on; grid on; box on;
plot(t_rel, tr.idcp(idx), 'Color', c.current, 'LineWidth',0.95);
plot(t_rel, tr.idcn(idx), 'Color', c.modulation, 'LineWidth',0.95);
xlim([0 cfg.zoom_s]); ylabel('[A]');
ylim(local_limits([tr.idcp(idx); tr.idcn(idx)], 0.12));
legend({'$i_{dcp}$','$i_{dcn}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);

nexttile; hold on; grid on; box on;
plot(t_rel, tr.iD(idx), 'Color', c.current, 'LineWidth',0.95);
xlim([0 cfg.zoom_s]); ylabel('$i_D$ [A]', 'Interpreter','latex');
ylim(local_limits(tr.iD(idx), 0.12));

nexttile; hold on; grid on; box on;
plot(t_rel, tr.ps(idx), 'Color', c.power, 'LineWidth',0.9);
xlim([0 cfg.zoom_s]); ylabel('$p_s$ [W]', 'Interpreter','latex');
ylim(local_limits(tr.ps(idx), 0.12));

nexttile; hold on; grid on; box on;
plot(t_rel, abs(tr.qs(idx)), 'Color', c.power, 'LineWidth',0.9);
xlim([0 cfg.zoom_s]); ylabel('$|q_s|$ [VAR]', 'Interpreter','latex');
xlabel('Tiempo relativo al ultimo ciclo [s]');
ylim(local_limits(abs(tr.qs(idx)), 0.12));

sgtitle("Detalle tipo benchmark - " + op.label, 'FontWeight','bold');
local_export(fig, fullfile(fig_dir, op.file_slug + "_task_detail.png"));
close(fig);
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

function c = local_palette()
c.current = [0.93 0.12 0.12];
c.current_dark = [0.75 0.00 0.05];
c.current_light = [1.00 0.35 0.32];
c.voltage = [0.35 0.75 0.25];
c.voltage_dark = [0.20 0.55 0.15];
c.voltage_light = [0.55 0.85 0.32];
c.power = [0.95 0.45 0.10];
c.power_secondary = [0.93 0.69 0.13];
c.modulation = [0.00 0.45 0.95];
c.modulation_light = [0.20 0.60 0.95];
c.modulation_dark = [0.00 0.25 0.70];
c.reference = [0.10 0.10 0.10];
c.aux = [0.40 0.40 0.40];
end

function lim = local_limits(values, margin)
values = values(:);
values = values(isfinite(values));
if isempty(values)
    lim = [-1 1];
    return;
end
vmin = min(values);
vmax = max(values);
span = vmax - vmin;
if span < 1e-9
    span = max(abs(vmax), 1);
end
lim = [vmin - margin*span, vmax + margin*span];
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
