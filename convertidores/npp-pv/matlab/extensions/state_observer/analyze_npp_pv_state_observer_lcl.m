%% ANALYZE_NPP_PV_STATE_OBSERVER_LCL
% Extension E8-LCL: control de estados con integrador y observador.
%
% Flujo de lectura:
%   1) Linealiza el modelo promedio NPP FV + LCL en puntos nominales.
%   2) Verifica controlabilidad/observabilidad con escalamiento fisico.
%   3) Cierra con desacoplador/integrador y agrega observador LCL.
%   4) Audita la factibilidad de realimentacion total de estados.
%   5) Simula saltos locales capacitivos e inductivos dentro de la region
%      admisible de modulacion con inyeccion de tercer armonico.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'state_observer_lcl');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
cases = [
    local_case_spec("capacitivo", 5e3, 4.5e3)
    local_case_spec("capacitivo_medio", 2e3, 1.5e3)
    local_case_spec("inductivo_medio", -2e3, -1.5e3)
    local_case_spec("inductivo", -5e3, -4.5e3)
];

summaries = table();
sims = cell(numel(cases), 1);
for k = 1:numel(cases)
    op1 = local_lcl_operating_point(cases(k).qs_initial, cfg);
    op2 = local_lcl_operating_point(cases(k).qs_final, cfg);
    lin = local_linear_model(op1, cfg);

    [Kd, kc, kcr, H0] = local_design_lcl_output_integral(lin, cfg);
    [Kx_try, Ki_try, poles_state_try, Kaug_try, scale_aug] = ...
        local_try_state_integral_lcl(lin.A, lin.B, lin.Creg, cfg);
    L = local_design_observer_lcl(lin.A, lin.Cmeas, cfg);
    poles_obs = eig(lin.A - L*lin.Cmeas);

    sim = local_simulate_observer_loop(lin.A, lin.B, lin.Creg, lin.Cmeas, ...
        Kd, kc, L, ...
        op1, op2, cfg);
    sims{k} = struct('case', cases(k), 'op1', op1, 'op2', op2, ...
        'lin', lin, 'Kd', Kd, 'kc', kc, 'kcr', kcr, 'H0', H0, ...
        'Kx_try', Kx_try, 'Ki_try', Ki_try, 'Kaug_try', Kaug_try, ...
        'scale_aug', scale_aug, 'poles_state_try', poles_state_try, ...
        'L', L, 'poles_obs', poles_obs, 'sim', sim);
    summaries = [summaries; local_summary_row(cases(k), op1, op2, ...
        lin, Kd, kc, kcr, H0, Kx_try, Ki_try, Kaug_try, scale_aug, L, ...
        poles_state_try, poles_obs, sim, cfg)]; %#ok<AGROW>
end
lcl_q_sweep = local_lcl_qs_observer_sweep(cfg);

writetable(summaries, fullfile(out_dir, 'state_observer_lcl_summary.csv'));
writetable(summaries, fullfile(selected_csv_dir, ...
    'state_observer_lcl_summary.csv'));
writetable(lcl_q_sweep, fullfile(out_dir, 'state_observer_lcl_q_sweep.csv'));
writetable(lcl_q_sweep, fullfile(selected_csv_dir, ...
    'state_observer_lcl_q_sweep.csv'));

fig = local_plot_lcl_state_observer(sims, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_lcl_e8.png');

fig = local_plot_lcl_qs_observer_sweep(lcl_q_sweep, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_lcl_q_sweep.png');

fprintf('Extension E8-LCL generada en:\n  %s\n', fig_dir);
disp(summaries);
disp(lcl_q_sweep);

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

cfg.t_end = 0.50;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.max_step = 2e-5;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.fd_step = 1e-6;
cfg.kc_fraction = 0.25;
cfg.xhat0_error = [0.08; -0.08; 2.0; -2.0; 0.05; -0.05; 0.5; 0.02];
cfg.qs_scan_min_kvar = -12;
cfg.qs_scan_max_kvar = 12;
cfg.qs_scan_step_kvar = 0.25;
end

function s = local_case_spec(name, qs_initial, qs_final)
s.name = string(name);
s.display_name = strrep(string(name), "_", " ");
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
Creg = [0 0 0 0 1 0 0 0;
        0 0 0 0 0 1 0 0;
        0 0 0 0 0 0 0 1];
Cmeas = [0 0 1 0 0 0 0 0;
         0 0 0 1 0 0 0 0;
         0 0 0 0 1 0 0 0;
         0 0 0 0 0 1 0 0;
         0 0 0 0 0 0 1 0;
         0 0 0 0 0 0 0 1];
D = zeros(3, 3);
lin.A = A;
lin.B = B;
lin.C = Creg;
lin.Creg = Creg;
lin.Cmeas = Cmeas;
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

function [Kd, kc, kcr, H0] = local_design_lcl_output_integral(lin, cfg)
H0 = -lin.Creg*(lin.A\lin.B) + lin.D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(lin.A, lin.B, lin.Creg, lin.D, Kd);
kc = cfg.kc_fraction*kcr;
end

function [Kx, Ki, poles_cl, Kaug, scale_aug] = ...
        local_try_state_integral_lcl(A, B, C, cfg)
nx = size(A, 1);
ny = size(C, 1);
Aaug = [A, zeros(nx, ny);
       -C, zeros(ny, ny)];
Baug = [B; zeros(ny, size(B, 2))];

scale_aug = diag([10, 10, 400, 400, 10, 10, 650, 1, 10, 10, 1]);
Aaug_s = scale_aug\Aaug*scale_aug;
Baug_s = scale_aug\Baug;

desired_poles = [-2.5, -3.5, -4.8, -6.2, -8.0, -10.5, ...
    -13.5, -17.0, -21.0, -26.0, -32.0];
Kaug_s = place(Aaug_s, Baug_s, desired_poles);
Kaug = Kaug_s/scale_aug;
Kx = Kaug(:, 1:nx);
Ki = -Kaug(:, nx+1:end);
poles_cl = eig(Aaug - Baug*Kaug);

if any(~isfinite(Kaug), 'all') || cfg.m_fis_max <= 0
    Kx = nan(size(B, 2), nx);
    Ki = nan(size(B, 2), ny);
    poles_cl = nan(nx + ny, 1);
    Kaug = nan(size(B, 2), nx + ny);
end
end

function L = local_design_observer_lcl(A, C, ~)
scale_x = diag([10, 10, 400, 400, 10, 10, 650, 1]);
As = scale_x\A*scale_x;
Cs = C*scale_x;
desired_poles = [-650, -830, -1050, -1320, -1650, -2050, -2550, -3150];
Ls = place(As', Cs', desired_poles).';
L = scale_x*Ls;
if any(~isfinite(L), 'all')
    error('El observador LCL genero valores no finitos.');
end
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

function sim = local_simulate_observer_loop(A, B, Creg, Cmeas, Kd, kc, L, ...
        op1, op2, cfg)
nx = size(A, 1);
ny = size(Creg, 1);
dx0 = zeros(nx, 1);
xhat0 = cfg.xhat0_error;
eta0 = zeros(ny, 1);
z0 = [dx0; xhat0; eta0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, z) local_observer_loop_rhs(t, z, A, B, Creg, Cmeas, Kd, kc, L, ...
    op1, op2, cfg);
[t, z] = ode15s(rhs, [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim = local_postprocess_sim(sim, A, Creg, Kd, op1, op2, cfg);
end

function dz = local_observer_loop_rhs(t, z, A, B, Creg, Cmeas, Kd, kc, L, ...
        op1, op2, cfg)
nx = size(A, 1);
ny = size(Creg, 1);
dx = z(1:nx);
xhat = z(nx+1:2*nx);
eta = z(2*nx+1:2*nx+ny);

if t < cfg.t_step
    r = zeros(ny, 1);
else
    r = op2.y - op1.y;
end
y = Creg*dx;
ymeas = Cmeas*dx;
du = Kd*eta;
ddx = A*dx + B*du;
dxhat = A*xhat + B*du + L*(ymeas - Cmeas*xhat);
deta = kc*(r - y);
dz = [ddx; dxhat; deta];
end

function sim = local_postprocess_sim(sim, A, C, Kd, op1, op2, cfg)
t = sim.t;
z = sim.z;
nx = size(A, 1);
ny = size(C, 1);
dx = z(:, 1:nx);
xhat = z(:, nx+1:2*nx);
eta = z(:, 2*nx+1:2*nx+ny);
N = numel(t);
y = (C*dx.').';
yref = zeros(N, ny);
du = zeros(N, 3);
m = zeros(N, 3);
mnorm = zeros(N, 1);
qs = zeros(N, 1);
observer_error_norm = vecnorm(dx - xhat, 2, 2);
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = zeros(1, ny);
    else
        yref(k, :) = (op2.y - op1.y).';
    end
    du(k, :) = (Kd*eta(k, :).').';
    m(k, :) = (op1.m + du(k, :).').';
    mnorm(k) = sqrt(2/3)*hypot(m(k, 1), m(k, 2));
    x_abs = op1.x + dx(k, :).';
    qs(k) = cfg.Vsq*x_abs(5) - cfg.Vsd*x_abs(6);
end
tail = t >= t(end) - cfg.tail_s;
sim.dx = dx;
sim.x_abs = dx + op1.x.';
sim.xhat = xhat;
sim.y = y;
sim.y_abs = y + op1.y.';
sim.yref = yref;
sim.yref_abs = yref + op1.y.';
sim.du = du;
sim.m = m;
sim.mnorm = mnorm;
sim.qs = qs;
sim.observer_error_norm = observer_error_norm;
sim.tail_tracking_error = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.tail_observer_error = mean(observer_error_norm(tail), 'omitnan');
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.final_qs_kvar = qs(end)/1e3;
sim.stationary_tail = sim.tail_tracking_error < 1e-3 && ...
    abs(qs(end) - op2.Qs) < 0.01*max(abs(op2.Qs), 1);
end

function row = local_summary_row(case_spec, op1, op2, lin, Kd, kc, kcr, H0, ...
        Kx_try, Ki_try, Kaug_try, scale_aug, L, poles_state_try, poles_obs, ...
        sim, cfg)
nx = size(lin.A, 1);
ny = size(lin.Creg, 1);
Aaug = [lin.A, zeros(nx, ny); -lin.Creg, zeros(ny, ny)];
Baug = [lin.B; zeros(ny, size(lin.B, 2))];
case_name = case_spec.name;
state_dimension = nx;
augmented_dimension = nx + ny;
control_choice = "LCL_decoupler_integral";
observer_measurements = "v_pcc_i_g_vdc_iPV";
initial_qs_kvar = op1.Qs/1e3;
target_qs_kvar = op2.Qs/1e3;
rank_ctrb_x_scaled = rank(local_ctrb(lin.A, lin.B), 1e-8);
rank_obsv_reg_scaled = rank(local_obsv(lin.A, lin.Creg), 1e-8);
rank_obsv_meas_scaled = rank(local_obsv(lin.A, lin.Cmeas), 1e-8);
rank_ctrb_aug_scaled = rank(local_ctrb(scale_aug\Aaug*scale_aug, ...
    scale_aug\Baug), 1e-8);
alpha_plant = max(real(eig(lin.A)));
alpha_output_integral = local_spectral_abscissa(lin.A, lin.B, lin.Creg, ...
    lin.D, Kd, kc);
alpha_state_try = max(real(poles_state_try));
alpha_observer = max(real(poles_obs));
H0_condition = cond(H0);
Kd_inf_norm = norm(Kd, inf);
kc_value = kc;
kcr_value = kcr;
Kx_try_inf_norm = norm(Kx_try, inf);
Ki_try_inf_norm = norm(Ki_try, inf);
Kaug_try_inf_norm = norm(Kaug_try, inf);
L_inf_norm = norm(L, inf);
tail_tracking_error = sim.tail_tracking_error;
tail_observer_error = sim.tail_observer_error;
max_mnorm = sim.max_mnorm;
within_modulation = max_mnorm < cfg.m_fis_max;
stationary_tail = sim.stationary_tail;
final_qs_kvar = sim.final_qs_kvar;
t_step_ms = cfg.t_step*1e3;
output_observer_certified = within_modulation && stationary_tail && ...
    rank_obsv_meas_scaled == state_dimension;
state_feedback_candidate_applied = false;
row = table(case_name, control_choice, observer_measurements, ...
    state_dimension, augmented_dimension, initial_qs_kvar, target_qs_kvar, ...
    t_step_ms, rank_ctrb_x_scaled, rank_obsv_reg_scaled, ...
    rank_obsv_meas_scaled, rank_ctrb_aug_scaled, alpha_plant, ...
    alpha_output_integral, alpha_state_try, alpha_observer, H0_condition, ...
    Kd_inf_norm, kc_value, kcr_value, Kx_try_inf_norm, Ki_try_inf_norm, ...
    Kaug_try_inf_norm, L_inf_norm, tail_tracking_error, ...
    tail_observer_error, max_mnorm, within_modulation, stationary_tail, ...
    output_observer_certified, state_feedback_candidate_applied, final_qs_kvar);
end

function sweep = local_lcl_qs_observer_sweep(cfg)
qgrid = (cfg.qs_scan_min_kvar:cfg.qs_scan_step_kvar:cfg.qs_scan_max_kvar).';
rows = table();
for k = 1:numel(qgrid)
    qs_kvar = qgrid(k);
    try
        op = local_lcl_operating_point(qs_kvar*1e3, cfg);
        lin = local_linear_model(op, cfg);
        [Kd, kc, kcr, H0] = local_design_lcl_output_integral(lin, cfg);
        L = local_design_observer_lcl(lin.A, lin.Cmeas, cfg);
        poles_obs = eig(lin.A - L*lin.Cmeas);
        alpha_output_integral = local_spectral_abscissa(lin.A, lin.B, ...
            lin.Creg, lin.D, Kd, kc);
        valid = op.mnorm <= cfg.m_fis_max && op.m(3) >= 0 && op.m(3) <= 1 && ...
            op.x(8) > 0 && op.x(8) < cfg.Ipv_max;
        reason = "ok";
        row = table(qs_kvar, valid, reason, op.mnorm, op.m(1), op.m(2), ...
            op.m(3), op.x(8), op.Ppv, max(real(eig(lin.A))), ...
            alpha_output_integral, max(real(poles_obs)), cond(H0), ...
            kcr, kc, rank(local_ctrb(lin.A, lin.B), 1e-8), ...
            rank(local_obsv(lin.A, lin.Cmeas), 1e-8), ...
            cond(local_obsv(lin.A, lin.Cmeas)), norm(L, inf), ...
            'VariableNames', {'qs_kvar','valid','reason','mnorm_fis', ...
            'mrd','mrq','mb','iPV','Ppv_W','alpha_plant', ...
            'alpha_output_integral','alpha_observer','H0_condition', ...
            'kcr','kc','rank_ctrb','rank_obsv_meas','obsv_condition', ...
            'L_inf_norm'});
    catch ME
        row = table(qs_kvar, false, string(ME.identifier), nan, nan, nan, ...
            nan, nan, nan, nan, nan, nan, nan, nan, nan, nan, nan, nan, nan, ...
            'VariableNames', {'qs_kvar','valid','reason','mnorm_fis', ...
            'mrd','mrq','mb','iPV','Ppv_W','alpha_plant', ...
            'alpha_output_integral','alpha_observer','H0_condition', ...
            'kcr','kc','rank_ctrb','rank_obsv_meas','obsv_condition', ...
            'L_inf_norm'});
    end
    rows = [rows; row]; %#ok<AGROW>
end
sweep = rows;
end

function fig = local_plot_lcl_state_observer(sims, cfg)
c = local_palette();
fig = figure('Name','E8-LCL control de estados y observador', 'Color','w', ...
    'Position',[40 60 1480 920]);
n = numel(sims);
tiledlayout(3, n, 'Padding','compact', 'TileSpacing','compact');

for k = 1:numel(sims)
    data = sims{k};
    sim = data.sim;
    tms = sim.t*1e3;

    nexttile(k); hold on; grid on; box on;
    plot(tms, sim.qs/1e3, 'Color', c.power, 'LineWidth', 1.6);
    plot(tms, (cfg.Vsq*sim.yref_abs(:, 1) - ...
        cfg.Vsd*sim.yref_abs(:, 2))/1e3, ':', ...
        'Color', c.ref, 'LineWidth', 1.3);
    xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
    ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
    title("Seguimiento LCL - " + data.case.display_name);
    legend('medida lineal','ref', 'Location','best');
    local_style_axes();

    nexttile(k + n); hold on; grid on; box on;
    semilogy(tms, sim.observer_error_norm, 'Color', c.mod, 'LineWidth', 1.6);
    xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
    ylabel('$\|\Delta x_{LCL}-\Delta \hat{x}_{LCL}\|_2$', ...
        'Interpreter','latex');
    title('Convergencia del observador LCL');
    local_style_axes();

    nexttile(k + 2*n); hold on; grid on; box on;
    plot(tms, sim.mnorm, 'Color', c.mod, 'LineWidth', 1.6);
    yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2);
    xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
    ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
    xlabel('t [ms]');
    title('Uso de modulacion del control local');
    legend('estado+I LCL','limite 3er armonico', 'Location','best');
    local_style_axes();
end

sgtitle('Extension E8-LCL - Control de estados y observador local', ...
    'FontWeight','bold');
end

function fig = local_plot_lcl_qs_observer_sweep(sweep, cfg)
c = local_palette();
valid = sweep.valid & isfinite(sweep.mnorm_fis);
fig = figure('Name','Barrido q_s observador LCL', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
area(sweep.qs_kvar, double(valid), 'FaceColor', [0.85 0.93 0.85], ...
    'EdgeColor','none', 'DisplayName','factible');
plot(sweep.qs_kvar, sweep.mnorm_fis, 'Color', c.mod, 'LineWidth', 1.4, ...
    'DisplayName','$\|m\|_{fis}$');
yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2, ...
    'DisplayName','limite');
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
title('Factibilidad de modulacion LCL');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.mrd, 'Color', c.curr, 'LineWidth', 1.2);
plot(sweep.qs_kvar, sweep.mrq, 'Color', c.mod, 'LineWidth', 1.2);
plot(sweep.qs_kvar, sweep.mb, 'Color', c.power, 'LineWidth', 1.2);
yline(0, ':', 'Color', c.neutral);
ylabel('moduladoras');
title('Entradas promedio LCL');
legend({'$m_r^d$','$m_r^q$','$m_b$'}, 'Interpreter','latex', ...
    'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.iPV, 'Color', c.power, 'LineWidth', 1.25);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
title('Rama FV seleccionada');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.alpha_plant, 'Color', c.neutral, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.alpha_output_integral, 'Color', c.mod, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.alpha_observer, 'Color', c.curr, 'LineWidth', 1.1);
yline(0, ':', 'Color', c.ref);
ylabel('$\alpha(A)$', 'Interpreter','latex');
title('Abscisa espectral local LCL');
legend({'planta','salida+I','observador'}, 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.H0_condition, 'Color', c.power, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.obsv_condition, 'Color', c.mod, 'LineWidth', 1.1);
set(gca, 'YScale','log');
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('condicionamiento');
title('Condicionamiento MIMO y observador');
legend({'$\kappa(H_0)$','$\kappa(\mathcal{O})$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.kc, 'Color', c.curr, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.L_inf_norm, 'Color', c.mod, 'LineWidth', 1.1);
set(gca, 'YScale','log');
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('ganancia');
title('Esfuerzo de control/observador');
legend({'$k_c$','$\|L\|_\infty$'}, 'Interpreter','latex', ...
    'Location','best');
local_style_axes();

sgtitle('Observador LCL: barrido reactivo cada 0.25 kVAr', ...
    'FontWeight','bold');
end

function Co = local_ctrb(A, B)
n = size(A, 1);
Co = B;
Ak = eye(n);
for k = 1:n-1
    Ak = Ak*A;
    Co = [Co, Ak*B]; %#ok<AGROW>
end
end

function Ob = local_obsv(A, C)
n = size(A, 1);
Ob = C;
Ak = eye(n);
for k = 1:n-1
    Ak = Ak*A;
    Ob = [Ob; C*Ak]; %#ok<AGROW>
end
end

function [ipv, vpv] = local_panel_point_from_power(p_req, cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, ...
    0.999999*cfg.Ipv_max);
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

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.1f kVAr capacitivo', Qs/1e3);
else
    label = sprintf('q_s = %.1f kVAr inductivo', abs(Qs)/1e3);
end
end

function c = local_palette()
c.mod = [0.00 0.45 0.95];
c.curr = [0.93 0.12 0.12];
c.power = [0.95 0.45 0.10];
c.ref = [0.10 0.10 0.10];
c.neutral = [0.40 0.40 0.40];
end

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
path_out = fullfile(fig_dir, file_name);
local_export(fig, path_out);
copyfile(path_out, fullfile(selected_fig_dir, file_name));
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
