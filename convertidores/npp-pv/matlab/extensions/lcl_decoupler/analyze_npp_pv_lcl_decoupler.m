%% ANALYZE_NPP_PV_LCL_DECOUPLER
% Control normal con desacoplador sobre el modelo promedio NPP FV + LCL.
%
% Este modulo no reemplaza el benchmark conmutado. Su rol es cerrar el
% siguiente paso natural despues de E4/E7: probar el desacoplador sobre las
% salidas de red del LCL en puntos nominales capacitivos e inductivos.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'lcl_decoupler');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
cases = [
    local_case_spec("capacitivo", 5e3, 2e3)
    local_case_spec("inductivo", -5e3, -2e3)
];

summaries = table();
sims = cell(numel(cases), 1);
for k = 1:numel(cases)
    op1 = local_lcl_operating_point(cases(k).qs_initial, cfg);
    op2 = local_lcl_operating_point(cases(k).qs_final, cfg);
    lin = local_linear_model(op1, cfg);
    H0 = -lin.C*(lin.A\lin.B) + lin.D;
    Kd = H0\eye(3);
    [kcr, scan] = local_find_kcrit(lin.A, lin.B, lin.C, lin.D, Kd);
    kc = cfg.kc_fraction*kcr;

    sim_dec = local_simulate_closed_loop(Kd, kc, op1, op2, cfg);
    sim_no = local_simulate_closed_loop(eye(3), kc, op1, op2, cfg);
    sims{k} = struct('case', cases(k), 'op1', op1, 'op2', op2, ...
        'lin', lin, 'H0', H0, 'Kd', Kd, 'kcr', kcr, 'kc', kc, ...
        'scan', scan, 'sim_dec', sim_dec, 'sim_no', sim_no);
    summaries = [summaries; local_summary_row(cases(k), op1, op2, ...
        H0, Kd, kcr, kc, lin, sim_dec, sim_no, cfg)]; %#ok<AGROW>
end

writetable(summaries, fullfile(out_dir, 'lcl_decoupler_summary.csv'));
writetable(summaries, fullfile(selected_csv_dir, ...
    'lcl_decoupler_summary.csv'));

fig = local_plot_lcl_decoupler(sims, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'lcl_decoupler_cap_ind_evidence.png');

fprintf('Modulo LCL + desacoplador generado en:\n  %s\n', out_dir);
disp(summaries);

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
cfg.m_fis_max = 2/sqrt(3);

cfg.t_end = 0.45;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.fd_step = 1e-6;
cfg.kc_fraction = 0.25;
end

function s = local_case_spec(name, qs_initial, qs_final)
s.name = string(name);
s.qs_initial = qs_initial;
s.qs_final = qs_final;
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
op.y = [igd; igq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
end

function lin = local_linear_model(op, cfg)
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
C = [0 0 0 0 1 0 0 0;
     0 0 0 0 0 1 0 0;
     0 0 0 0 0 0 0 1];
D = zeros(3, 3);
lin.A = A;
lin.B = B;
lin.C = C;
lin.D = D;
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

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kd)
kgrid = logspace(-5, 5, 2200);
alpha = zeros(size(kgrid));
for k = 1:numel(kgrid)
    alpha(k) = local_spectral_abscissa(A, B, C, D, Kd, kgrid(k));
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
    kcr = fzero(@(kc) local_spectral_abscissa(A, B, C, D, Kd, kc), ...
        [kgrid(idx), kgrid(idx + 1)]);
end
scan.k = kgrid;
scan.alpha = alpha;
end

function alpha = local_spectral_abscissa(A, B, C, D, Kmap, kc)
Acl = [A, B*Kmap;
       -kc*C, -kc*D*Kmap];
alpha = max(real(eig(Acl)));
end

function sim = local_simulate_closed_loop(Kmap, kc, op1, op2, cfg)
eta0 = Kmap\op1.m;
z0 = [op1.x; eta0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_closed_loop_rhs(tt, zz, Kmap, kc, ...
    op1, op2, cfg), [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim.Kmap = Kmap;
sim.kc = kc;
sim = local_postprocess_sim(sim, op1, op2, cfg);
end

function dz = local_closed_loop_rhs(t, z, Kmap, kc, op1, op2, cfg)
x = z(1:8);
eta = z(9:11);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(5); x(6); x(8)];
u = Kmap*eta;
dx = local_lcl_average_rhs(x, u, cfg);
deta = kc*(yref - y);
dz = [dx; deta];
end

function sim = local_postprocess_sim(sim, op1, op2, cfg)
t = sim.t;
z = sim.z;
N = numel(t);
x = z(:, 1:8);
eta = z(:, 9:11);
y = [x(:, 5), x(:, 6), x(:, 8)];
yref = zeros(N, 3);
u = zeros(N, 3);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    uk = sim.Kmap*eta(k, :).';
    u(k, :) = uk.';
    qs(k) = cfg.Vsq*x(k, 5) - cfg.Vsd*x(k, 6);
    mnorm(k) = sqrt(2/3)*hypot(u(k, 1), u(k, 2));
end
tail = t >= t(end) - cfg.tail_s;
sim.x = x;
sim.y = y;
sim.yref = yref;
sim.u = u;
sim.qs = qs;
sim.mnorm = mnorm;
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.final_qs_var = qs(end);
sim.final_vdc_v = x(end, 7);
sim.final_ipv_a = x(end, 8);
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.stationary_tail = sim.tail_error_norm < 1e-3 && ...
    abs(sim.final_qs_var - op2.Qs) < 0.01*max(abs(op2.Qs), 1);
end

function row = local_summary_row(case_spec, op1, op2, H0, Kd, kcr, kc, ...
    lin, sim_dec, sim_no, cfg)
case_name = case_spec.name;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
output_choice = "grid_current_and_ipv";
h0_condition = cond(H0);
kd_inf_norm = norm(Kd, inf);
h0kd_error_inf = norm(H0*Kd - eye(3), inf);
kcr_value = kcr;
kc_value = kc;
kc_fraction = cfg.kc_fraction;
alpha_plant = max(real(eig(lin.A)));
alpha_cl = local_spectral_abscissa(lin.A, lin.B, lin.C, lin.D, Kd, kc);
tail_error_dec = sim_dec.tail_error_norm;
tail_error_no_dec = sim_no.tail_error_norm;
final_qs_dec_var = sim_dec.final_qs_var;
final_qs_no_dec_var = sim_no.final_qs_var;
max_mnorm_dec = sim_dec.max_mnorm;
max_mnorm_no_dec = sim_no.max_mnorm;
stationary_dec = sim_dec.stationary_tail;
stationary_no_dec = sim_no.stationary_tail;
within_modulation_dec = max_mnorm_dec < cfg.m_fis_max;
within_modulation_no_dec = max_mnorm_no_dec < cfg.m_fis_max;
row = table(case_name, qs_initial_kvar, qs_final_kvar, output_choice, ...
    h0_condition, kd_inf_norm, h0kd_error_inf, kcr_value, kc_value, ...
    kc_fraction, alpha_plant, alpha_cl, tail_error_dec, tail_error_no_dec, ...
    final_qs_dec_var, final_qs_no_dec_var, max_mnorm_dec, max_mnorm_no_dec, ...
    stationary_dec, stationary_no_dec, within_modulation_dec, ...
    within_modulation_no_dec);
end

function fig = local_plot_lcl_decoupler(sims, cfg)
c = local_palette();
fig = figure('Name','LCL con desacoplador promedio', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

for k = 1:numel(sims)
    data = sims{k};
    tms = data.sim_dec.t*1e3;
    tms_no = data.sim_no.t*1e3;

    nexttile(k); hold on; grid on; box on;
    plot(tms, data.sim_dec.qs/1e3, 'Color', c.power, 'LineWidth', 1.6);
    plot(tms_no, data.sim_no.qs/1e3, '--', 'Color', c.neutral, ...
        'LineWidth', 1.4);
    plot(tms, (cfg.Vsq*data.sim_dec.yref(:, 1) - ...
        cfg.Vsd*data.sim_dec.yref(:, 2))/1e3, ':', ...
        'Color', c.reference, 'LineWidth', 1.2);
    xline(cfg.t_step*1e3, ':', 'Color', c.reference, ...
        'HandleVisibility','off');
    ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
    title("Seguimiento LCL - " + data.case.name);
    legend('con K_d','sin K_d','ref', 'Location','best');
    local_style_axes();

    nexttile(k + 2); hold on; grid on; box on;
    plot(tms, data.sim_dec.x(:, 5), 'Color', c.current, 'LineWidth', 1.4);
    plot(tms, data.sim_dec.x(:, 1), 'Color', c.modulation, 'LineWidth', 1.4);
    plot(tms, data.sim_dec.x(:, 8), 'Color', c.voltage, 'LineWidth', 1.2);
    xline(cfg.t_step*1e3, ':', 'Color', c.reference, ...
        'HandleVisibility','off');
    ylabel('A');
    title('Estados medidos: red, convertidor y FV');
    legend({'$i_g^d$','$i_r^d$','$i_{PV}$'}, 'Interpreter','latex', ...
        'Location','best');
    local_style_axes();

    nexttile(k + 4); hold on; grid on; box on;
    plot(tms, data.sim_dec.mnorm, 'Color', c.modulation, 'LineWidth', 1.5);
    plot(tms_no, data.sim_no.mnorm, '--', 'Color', c.neutral, ...
        'LineWidth', 1.3);
    yline(cfg.m_fis_max, ':', 'Color', c.reference, 'LineWidth', 1.2);
    xline(cfg.t_step*1e3, ':', 'Color', c.reference, ...
        'HandleVisibility','off');
    ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
    xlabel('t [ms]');
    title('Uso de modulacion');
    legend('con K_d','sin K_d','limite', 'Location','best');
    local_style_axes();
end
sgtitle('NPP FV + LCL promedio: control normal con desacoplador', ...
    'FontWeight','bold');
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

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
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

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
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
c.reference = [0.10 0.10 0.10];
c.neutral = [0.45 0.45 0.45];
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', abs(Qs)/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end
