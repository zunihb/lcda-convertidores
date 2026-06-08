%% ANALYZE_NPP_PV_UNIFIED_LAYERS_CONTROL_NORMAL
% Cierre por capas del NPP FV + LCL con control normal.
%
% La prueba integra el LCL promedio con control normal, desacoplador estatico
% e integradores de salida. El PLL nominal se conserva como capa auditada con
% un contrato theta/omega, pero no reemplaza el angulo ideal del benchmark.
% El objetivo es validar el modelo unificado con control normal y compuertas fisicas.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'unified_layers_control_normal');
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
sweep = local_modulation_sweep(cfg);

summary = table();
sims = cell(numel(cases), 1);
for k = 1:numel(cases)
    op1 = local_lcl_operating_point(cases(k).qs_initial, cfg);
    op2 = local_lcl_operating_point(cases(k).qs_final, cfg);
    lin1 = local_linear_model(op1, cfg);
    lin2 = local_linear_model(op2, cfg);
    H0 = -lin1.C*(lin1.A\lin1.B) + lin1.D;
    Kd = H0\eye(3);
    [kcr, scan] = local_find_kcrit(lin1.A, lin1.B, lin1.C, lin1.D, Kd);
    kc = cfg.kc_fraction*kcr;

    acl_final = local_closed_loop_matrix(lin2.A, lin2.B, lin2.C, lin2.D, Kd, kc);
    apll = local_pll_matrix(cfg);
    atot = blkdiag(acl_final, apll);
    [P, lyap] = local_lyapunov_certificate(atot);
    sim = local_simulate_unified(Kd, kc, P, op1, op2, cfg);

    sims{k} = struct('case', cases(k), 'op1', op1, 'op2', op2, ...
        'lin1', lin1, 'lin2', lin2, 'H0', H0, 'Kd', Kd, ...
        'kcr', kcr, 'kc', kc, 'scan', scan, 'AclFinal', acl_final, ...
        'Apll', apll, 'Atot', atot, 'P', P, 'lyap', lyap, 'sim', sim);
    summary = [summary; local_summary_row(cases(k), op1, op2, H0, Kd, ...
        kcr, kc, acl_final, apll, atot, lyap, sim, cfg)]; %#ok<AGROW>
end

writetable(summary, fullfile(out_dir, 'unified_layers_control_normal_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'unified_layers_control_normal_summary.csv'));
writetable(sweep, fullfile(out_dir, ...
    'unified_layers_control_normal_modulation_sweep.csv'));
writetable(sweep, fullfile(selected_csv_dir, ...
    'unified_layers_control_normal_modulation_sweep.csv'));

fig = local_plot_unified_layers(sims, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'unified_layers_control_normal_e14.png');
fig = local_plot_modulation_sweep(sweep, cases, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'unified_layers_modulation_range_e14.png');

fprintf('Modelo unificado con control normal generado en:\n  %s\n', out_dir);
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
cfg.m_fis_max = 2/sqrt(3);

cfg.t_end = 0.35;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.tail_error_tol = 5e-3;
cfg.max_step = 2e-5;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.fd_step = 1e-6;
cfg.kc_fraction = 0.25;

cfg.pll_wn = 2*pi*80;
cfg.pll_zeta = 0.707;
cfg.pll_kp = 2*cfg.pll_zeta*cfg.pll_wn/cfg.Vsd;
cfg.pll_ki = cfg.pll_wn^2/cfg.Vsd;
cfg.pll_theta_error0 = deg2rad(5);
cfg.pll_xi0 = 0;
cfg.qs_sweep = linspace(-8e3, 8e3, 801);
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
    alpha(k) = max(real(eig(local_closed_loop_matrix(A, B, C, D, Kd, kgrid(k)))));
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
    kcr = fzero(@(kc) max(real(eig(local_closed_loop_matrix(A, B, C, D, Kd, kc)))), ...
        [kgrid(idx), kgrid(idx + 1)]);
end
scan.k = kgrid;
scan.alpha = alpha;
end

function Acl = local_closed_loop_matrix(A, B, C, D, Kd, kc)
Acl = [A, B*Kd;
       -kc*C, -kc*D*Kd];
end

function Apll = local_pll_matrix(cfg)
V = cfg.Vsd;
Apll = [-cfg.pll_kp*V, cfg.pll_ki;
        -V, 0];
end

function [P, info] = local_lyapunov_certificate(A)
n = size(A, 1);
Q = eye(n);
P = reshape((kron(eye(n), A') + kron(A', eye(n))) \ (-Q(:)), n, n);
P = 0.5*(P + P');
residual = A'*P + P*A + Q;
info.alpha = max(real(eig(A)));
info.min_eig_P = min(eig(P));
info.max_abs_residual = max(abs(residual(:)));
info.cond_P = cond(P);
info.pass = info.alpha < 0 && info.min_eig_P > 0 && ...
    info.max_abs_residual < 1e-6;
end

function sim = local_simulate_unified(Kd, kc, P, op1, op2, cfg)
eta0 = Kd\op1.m;
z0 = [op1.x; eta0; cfg.pll_theta_error0; cfg.pll_xi0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_unified_rhs(tt, zz, Kd, kc, op1, op2, cfg), ...
    [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim.Kd = Kd;
sim.kc = kc;
sim = local_postprocess_sim(sim, P, op1, op2, cfg);
end

function dz = local_unified_rhs(t, z, Kd, kc, op1, op2, cfg)
x = z(1:8);
eta = z(9:11);
theta_err = z(12);
xi_pll = z(13);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(5); x(6); x(8)];
u = Kd*eta;
dx = local_lcl_average_rhs(x, u, cfg);
deta = kc*(yref - y);
vq_pll = -cfg.Vsd*theta_err;
dtheta_err = cfg.pll_kp*vq_pll + cfg.pll_ki*xi_pll;
dxi_pll = vq_pll;
dz = [dx; deta; dtheta_err; dxi_pll];
end

function sim = local_postprocess_sim(sim, P, op1, op2, cfg)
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
V = zeros(N, 1);
z_final = [op2.x; sim.Kd\op2.m; 0; 0];
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    uk = sim.Kd*eta(k, :).';
    u(k, :) = uk.';
    qs(k) = cfg.Vsq*x(k, 5) - cfg.Vsd*x(k, 6);
    mnorm(k) = sqrt(2/3)*hypot(u(k, 1), u(k, 2));
    dz = z(k, :).'-z_final;
    V(k) = dz.'*P*dz;
end
tail = t >= t(end) - cfg.tail_s;
after = t >= cfg.t_step;
sim.x = x;
sim.eta = eta;
sim.theta_error = z(:, 12);
sim.xi_pll = z(:, 13);
sim.y = y;
sim.yref = yref;
sim.u = u;
sim.qs = qs;
sim.mnorm = mnorm;
sim.V = V;
sim.V_ratio_final = V(end)/max(V(find(after, 1, 'first')), eps);
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.final_qs_var = qs(end);
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.max_theta_error_deg = max(abs(rad2deg(sim.theta_error)), [], 'omitnan');
sim.final_theta_error_deg = rad2deg(sim.theta_error(end));
sim.stationary_tail = sim.tail_error_norm < cfg.tail_error_tol && ...
    abs(sim.final_qs_var - op2.Qs) < 0.01*max(abs(op2.Qs), 1);
sim.within_modulation = sim.max_mnorm < cfg.m_fis_max;
end

function row = local_summary_row(case_spec, op1, op2, H0, Kd, kcr, kc, ...
    acl_final, apll, atot, lyap, sim, cfg)
case_name = case_spec.name;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
h0_condition = cond(H0);
kd_inf_norm = norm(Kd, inf);
kcr_value = kcr;
kc_value = kc;
kc_fraction = cfg.kc_fraction;
alpha_lcl_aug = max(real(eig(acl_final)));
alpha_pll = max(real(eig(apll)));
alpha_total = max(real(eig(atot)));
lyapunov_min_eig_P = lyap.min_eig_P;
lyapunov_residual_inf = lyap.max_abs_residual;
lyapunov_pass = lyap.pass;
tail_error_norm = sim.tail_error_norm;
final_qs_kvar = sim.final_qs_var/1e3;
max_mnorm_fis = sim.max_mnorm;
within_modulation = sim.within_modulation;
stationary_tail = sim.stationary_tail;
V_ratio_final = sim.V_ratio_final;
max_theta_error_deg = sim.max_theta_error_deg;
final_theta_error_deg = sim.final_theta_error_deg;
row = table(case_name, qs_initial_kvar, qs_final_kvar, h0_condition, ...
    kd_inf_norm, kcr_value, kc_value, kc_fraction, alpha_lcl_aug, ...
    alpha_pll, alpha_total, lyapunov_min_eig_P, lyapunov_residual_inf, ...
    lyapunov_pass, tail_error_norm, final_qs_kvar, max_mnorm_fis, ...
    within_modulation, stationary_tail, V_ratio_final, max_theta_error_deg, ...
    final_theta_error_deg);
end

function sweep = local_modulation_sweep(cfg)
qs_kvar = cfg.qs_sweep(:)/1e3;
mnorm_fis = nan(numel(qs_kvar), 1);
p_pv_req_w = nan(numel(qs_kvar), 1);
feasible = false(numel(qs_kvar), 1);
for k = 1:numel(cfg.qs_sweep)
    try
        op = local_lcl_operating_point(cfg.qs_sweep(k), cfg);
        mnorm_fis(k) = op.mnorm;
        p_pv_req_w(k) = op.Ppv;
        feasible(k) = op.mnorm <= cfg.m_fis_max;
    catch
        feasible(k) = false;
    end
end
sweep = table(qs_kvar, mnorm_fis, p_pv_req_w, feasible);
end

function fig = local_plot_unified_layers(sims, cfg)
c = local_palette();
fig = figure('Name','Modelo unificado con control normal', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    data = sims{k};
    plot(data.sim.t*1e3, data.sim.qs/1e3, 'Color', c(k).power, ...
        'LineWidth', 1.5);
    ref = (cfg.Vsq*data.sim.yref(:, 1) - cfg.Vsd*data.sim.yref(:, 2))/1e3;
    plot(data.sim.t*1e3, ref, '--', 'Color', c(k).reference, 'LineWidth', 1.0);
end
xline(cfg.t_step*1e3, ':k', 'HandleVisibility','off');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xlabel('t [ms]');
title('Seguimiento por capas: control normal');
legend('cap medido','cap ref','ind medido','ind ref', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    data = sims{k};
    plot(data.sim.t*1e3, data.sim.mnorm, 'Color', c(k).modulation, ...
        'LineWidth', 1.4);
end
yline(cfg.m_fis_max, ':k', 'LineWidth', 1.0);
xline(cfg.t_step*1e3, ':k', 'HandleVisibility','off');
ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
xlabel('t [ms]');
title('Compuerta de modulacion');
legend('capacitivo','inductivo','limite', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    data = sims{k};
    Vn = data.sim.V/max(data.sim.V(find(data.sim.t >= cfg.t_step, 1, 'first')), eps);
    semilogy(data.sim.t*1e3, Vn, 'Color', c(k).lyap, 'LineWidth', 1.5);
end
xline(cfg.t_step*1e3, ':k', 'HandleVisibility','off');
ylabel('$V/V(t_s^+)$', 'Interpreter','latex');
xlabel('t [ms]');
title('Lyapunov local del aumentado');
legend('capacitivo','inductivo', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    data = sims{k};
    plot(data.sim.t*1e3, rad2deg(data.sim.theta_error), ...
        'Color', c(k).pll, 'LineWidth', 1.5);
end
xline(cfg.t_step*1e3, ':k', 'HandleVisibility','off');
ylabel('$\tilde{\theta}$ [deg]', 'Interpreter','latex');
xlabel('t [ms]');
title('Capa PLL nominal auditada');
legend('capacitivo','inductivo', 'Location','best');
local_style_axes();

sgtitle('NPP FV + LCL: modelo unificado con control normal', ...
    'FontWeight','bold');
end

function fig = local_plot_modulation_sweep(sweep, cases, cfg)
c = local_palette();
fig = figure('Name','Rango real por modulacion', 'Color','w', ...
    'Position',[90 90 1100 620]);
hold on; grid on; box on;
feas = sweep.feasible;
if any(feas)
    qmin = min(sweep.qs_kvar(feas));
    qmax = max(sweep.qs_kvar(feas));
    patch([qmin qmax qmax qmin], [0 0 cfg.m_fis_max cfg.m_fis_max], ...
        [0.85 0.95 0.88], 'FaceAlpha',0.35, 'EdgeColor','none', ...
        'HandleVisibility','off');
end
plot(sweep.qs_kvar, sweep.mnorm_fis, 'Color',[0.1 0.1 0.1], ...
    'LineWidth',1.5);
yline(cfg.m_fis_max, ':', 'Color',[0.6 0.0 0.0], 'LineWidth',1.6);
for k = 1:numel(cases)
    xline(cases(k).qs_initial/1e3, '--', 'Color', c(k).power, ...
        'LineWidth',1.2, 'HandleVisibility','off');
    xline(cases(k).qs_final/1e3, '-', 'Color', c(k).power, ...
        'LineWidth',1.2, 'HandleVisibility','off');
end
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
title('Rango real de operacion por capacidad de modulacion');
legend('modulacion requerida','limite $2/\sqrt{3}$', ...
    'Interpreter','latex', 'Location','best');
local_style_axes();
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
end

function c = local_palette()
c(1).power = [0.85 0.33 0.10];
c(1).reference = [0.55 0.20 0.05];
c(1).modulation = [0.93 0.69 0.13];
c(1).lyap = [0.49 0.18 0.56];
c(1).pll = [0.00 0.45 0.74];
c(2).power = [0.00 0.45 0.74];
c(2).reference = [0.00 0.25 0.45];
c(2).modulation = [0.47 0.67 0.19];
c(2).lyap = [0.30 0.45 0.90];
c(2).pll = [0.64 0.08 0.18];
end
