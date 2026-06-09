%% ANALYZE_NPP_PV_STATE_OBSERVER
% Extension E8: control de estados con integrador y observador.
%
% Flujo de lectura:
%   1) Linealiza el modelo promedio alrededor de q_s = 5 kVAr capacitivo.
%   2) Verifica controlabilidad y observabilidad.
%   3) Disena realimentacion de estados con integrador y observador.
%   4) Simula un salto lineal local q_s = 5 kVAr -> 4.5 kVAr.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'state_observer');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op1 = local_operating_point_from_qs(5e3, cfg);
op2 = local_operating_point_from_qs(4.5e3, cfg);
[A, B, C, D] = local_linearize_plant(op1, cfg);

Co = local_ctrb(A, B);
Ob = local_obsv(A, C);
rank_ctrb = rank(Co);
rank_obsv = rank(Ob);

[Kx, Ki, poles_cl, Kaug, scale_aug] = local_design_state_integral(A, B, C, cfg);
L = local_design_observer(A, C, poles_cl, cfg);
poles_obs = eig(A - L*C);

sim = local_simulate_observer_loop(A, B, C, Kx, Ki, L, op1, op2, cfg);
sweep = local_observer_pole_sweep(A, B, C, Kx, Ki, poles_cl, op1, op2, cfg);
multi = local_observer_operating_point_tests(cfg);
qs_sweep = local_qs_observer_sweep(cfg);
summary = local_summary_table(op1, op2, A, B, C, Kx, Ki, Kaug, scale_aug, L, ...
    poles_cl, poles_obs, rank_ctrb, rank_obsv, sim, cfg);
writetable(summary, fullfile(out_dir, 'state_observer_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'state_observer_summary.csv'));
writetable(sweep.summary, fullfile(out_dir, 'observer_pole_sweep_nominal_summary.csv'));
writetable(sweep.summary, fullfile(selected_csv_dir, ...
    'observer_pole_sweep_nominal_summary.csv'));
writetable(multi.summary, fullfile(out_dir, ...
    'state_observer_operating_points_summary.csv'));
writetable(multi.summary, fullfile(selected_csv_dir, ...
    'state_observer_operating_points_summary.csv'));
writetable(qs_sweep, fullfile(out_dir, 'state_observer_q_sweep.csv'));
writetable(qs_sweep, fullfile(selected_csv_dir, 'state_observer_q_sweep.csv'));

fig = local_plot_e8(A, poles_cl, poles_obs, sim, op1, op2, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_e8.png');

fig = local_plot_observer_pole_sweep(A, poles_cl, sweep, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'observer_pole_sweep_nominal.png');

fig = local_plot_observer_operating_points(multi, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_operating_points.png');

fig = local_plot_qs_observer_sweep(qs_sweep, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_q_sweep.png');

fprintf('Extension E8 generada en:\n  %s\n', fig_dir);
disp(summary);
disp(sweep.summary);
disp(multi.summary);

function cfg = local_default_config()
cfg.Ls = 15e-3;
cfg.Rs = 0.5;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.Vdc_ref = 650;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.m_fis_max = 2/sqrt(3);
cfg.t_end = 0.80;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.xhat0_error = [0.01; -0.01; 0.20; 0.002];
cfg.observer_alpha_list = [3 5 8 10];
cfg.observer_alpha_nominal = 5;
cfg.validation_qs_kvar = [-5, -2, 2, 5];
cfg.validation_step_kvar = 0.5;
cfg.qs_scan_min_kvar = -12;
cfg.qs_scan_max_kvar = 12;
cfg.qs_scan_step_kvar = 0.25;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);
Vdc = cfg.Vdc_ref;

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;
p_pv_req = Vdc*(0.5*(md*isd + mq*isq) + Vdc/cfg.Rdc);
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/Vdc;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.x = [isd; isq; Vdc; ipv];
op.m = [md; mq; mb];
op.y = [isd; isq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
end

function [A, B, C, D] = local_linearize_plant(op, cfg)
isd = op.x(1);
isq = op.x(2);
vdc = op.x(3);
ipv = op.x(4);
md = op.m(1);
mq = op.m(2);
mb = op.m(3);
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);

A = [ -cfg.Rs/cfg.Ls,       cfg.ws,          md/(2*cfg.Ls),                  0;
      -cfg.ws,             -cfg.Rs/cfg.Ls,   mq/(2*cfg.Ls),                  0;
      -md/(2*cfg.Cdc),     -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc),    (1-mb)/cfg.Cdc;
       0,                   0,              -(1-mb)/cfg.Ldc,        g_pv/cfg.Ldc ];

B = [ vdc/(2*cfg.Ls),       0,                    0;
      0,                    vdc/(2*cfg.Ls),       0;
     -isd/(2*cfg.Cdc),     -isq/(2*cfg.Cdc),     -ipv/cfg.Cdc;
      0,                    0,                    vdc/cfg.Ldc ];

C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function [Kx, Ki, poles_cl, Kaug, scale_aug] = local_design_state_integral(A, B, C, cfg)
nx = size(A, 1);
ny = size(C, 1);
Aaug = [A, zeros(nx, ny);
       -C, zeros(ny, ny)];
Baug = [B; zeros(ny, size(B, 2))];

scale_aug = diag([10, 10, 650, 1, 10, 10, 1]);
Aaug_s = scale_aug\Aaug*scale_aug;
Baug_s = scale_aug\Baug;

desired_poles = [-6, -8, -10, -12, -15, -18, -22];
Kaug_s = place(Aaug_s, Baug_s, desired_poles);
Kaug = Kaug_s/scale_aug;
Kx = Kaug(:, 1:nx);
Ki = -Kaug(:, nx+1:end);
poles_cl = eig(Aaug - Baug*Kaug);

% Rechazo simple si el diseno local pide una modulacion no razonable.
if any(~isfinite(Kaug), 'all')
    error('El diseno de estados genero valores no finitos.');
end
if cfg.m_fis_max <= 0
    error('Limite fisico de modulacion invalido.');
end
end

function L = local_design_observer(A, C, poles_cl, cfg)
[L, ~] = local_design_observer_alpha(A, C, poles_cl, cfg.observer_alpha_nominal);
end

function [L, poles_desired] = local_design_observer_alpha(A, C, poles_cl, alpha)
lambda_dom = local_dominant_control_pole(poles_cl);
shape = [1.00, 1.25, 1.60, 2.10];
poles_desired = alpha*real(lambda_dom)*shape;
scale_x = diag([10, 10, 650, 1]);
As = scale_x\A*scale_x;
Cs = C*scale_x;
Ls = place(As', Cs', poles_desired).';
L = scale_x*Ls;
if any(~isfinite(L), 'all')
    error('El observador genero valores no finitos.');
end
end

function lambda_dom = local_dominant_control_pole(poles_cl)
stable = poles_cl(real(poles_cl) < -1e-8);
if isempty(stable)
    lambda_dom = -6;
    return;
end
[~, idx] = max(real(stable));
lambda_dom = stable(idx);
end

function sim = local_simulate_observer_loop(A, B, C, Kx, Ki, L, op1, op2, cfg)
nx = size(A, 1);
ny = size(C, 1);
dx0 = zeros(nx, 1);
xhat0 = cfg.xhat0_error;
eta0 = zeros(ny, 1);
z0 = [dx0; xhat0; eta0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, z) local_observer_loop_rhs(t, z, A, B, C, Kx, Ki, L, op1, op2, cfg);
[t, z] = ode15s(rhs, [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim = local_postprocess_sim(sim, A, B, C, Kx, Ki, op1, op2, cfg);
end

function dz = local_observer_loop_rhs(t, z, A, B, C, Kx, Ki, L, op1, op2, cfg)
nx = size(A, 1);
ny = size(C, 1);
dx = z(1:nx);
xhat = z(nx+1:2*nx);
eta = z(2*nx+1:2*nx+ny);

if t < cfg.t_step
    r = zeros(ny, 1);
else
    r = op2.y - op1.y;
end
y = C*dx;
du = -Kx*xhat + Ki*eta;
ddx = A*dx + B*du;
dxhat = A*xhat + B*du + L*(y - C*xhat);
deta = r - y;
dz = [ddx; dxhat; deta];
end

function sim = local_postprocess_sim(sim, A, B, C, Kx, Ki, op1, op2, cfg) %#ok<INUSD>
t = sim.t;
z = sim.z;
nx = size(A, 1);
ny = size(C, 1);
dx = z(:, 1:nx);
xhat = z(:, nx+1:2*nx);
eta = z(:, 2*nx+1:2*nx+ny);
N = numel(t);
y = (C*dx.').';
yhat = (C*xhat.').';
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
    du(k, :) = (-Kx*xhat(k, :).'+Ki*eta(k, :).').';
    m(k, :) = (op1.m + du(k, :).').';
    mnorm(k) = sqrt(2/3)*hypot(m(k, 1), m(k, 2));
    x_abs = op1.x + dx(k, :).';
    qs(k) = cfg.Vsq*x_abs(1) - cfg.Vsd*x_abs(2);
end
tail = t >= t(end) - cfg.tail_s;
sim.dx = dx;
sim.xhat = xhat;
sim.eta = eta;
sim.y = y;
sim.y_abs = y + op1.y.';
sim.yhat = yhat;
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
end

function sweep = local_observer_pole_sweep(A, B, C, Kx, Ki, poles_cl, op1, op2, cfg)
alphas = cfg.observer_alpha_list(:);
n = numel(alphas);
sims = cell(n, 1);
summary = table();
for k = 1:n
    alpha = alphas(k);
    [L, poles_desired] = local_design_observer_alpha(A, C, poles_cl, alpha);
    sim = local_simulate_observer_loop(A, B, C, Kx, Ki, L, op1, op2, cfg);
    sims{k} = sim;
    poles_obs = eig(A - L*C);
    ts_ex_s = local_settling_time(sim.t, sim.observer_error_norm, 0.02);
    overshoot_ex = local_overshoot_ratio(sim.observer_error_norm);
    eig_condition = local_eig_condition(A - L*C);
    alpha_observer = max(real(poles_obs));
    L_inf_norm = norm(L, inf);
    max_mnorm = sim.max_mnorm;
    accepted = sim.tail_observer_error < sim.tail_tracking_error && ...
        max_mnorm <= cfg.m_fis_max + 1e-9 && eig_condition < 1e6;
    summary = [summary; table(alpha, alpha_observer, L_inf_norm, ...
        ts_ex_s, overshoot_ex, eig_condition, max_mnorm, ...
        sim.tail_tracking_error, sim.tail_observer_error, accepted, ...
        {poles_desired(:).'}, 'VariableNames', {'alpha_o', ...
        'alpha_observer','L_inf_norm','ts_ex_s','overshoot_ex', ...
        'eig_condition','max_mnorm_fis','tail_tracking_error', ...
        'tail_observer_error','accepted','poles_desired'})]; %#ok<AGROW>
end
sweep.alphas = alphas;
sweep.sims = sims;
sweep.summary = summary;
end

function multi = local_observer_operating_point_tests(cfg)
qs_list = cfg.validation_qs_kvar(:)*1e3;
n = numel(qs_list);
sims = cell(n, 1);
summary = table();
for k = 1:n
    qs0 = qs_list(k);
    qs1 = qs0 - sign(qs0)*cfg.validation_step_kvar*1e3;
    if qs0 == 0
        qs1 = qs0 + cfg.validation_step_kvar*1e3;
    end
    op_a = local_operating_point_from_qs(qs0, cfg);
    op_b = local_operating_point_from_qs(qs1, cfg);
    [A, B, C, ~] = local_linearize_plant(op_a, cfg);
    [Kx, Ki, poles_cl, ~, ~] = local_design_state_integral(A, B, C, cfg);
    L = local_design_observer(A, C, poles_cl, cfg);
    sim = local_simulate_observer_loop(A, B, C, Kx, Ki, L, op_a, op_b, cfg);
    sims{k} = struct('op1', op_a, 'op2', op_b, 'sim', sim, ...
        'poles_cl', poles_cl, 'poles_obs', eig(A - L*C), 'A', A, 'L', L);
    tail_ok = sim.tail_observer_error < sim.tail_tracking_error;
    within_modulation = sim.max_mnorm <= cfg.m_fis_max + 1e-9;
    row = table(op_a.Qs/1e3, op_b.Qs/1e3, op_a.mnorm, ...
        max(real(eig(A))), max(real(poles_cl)), max(real(eig(A - L*C))), ...
        norm(L, inf), sim.tail_tracking_error, sim.tail_observer_error, ...
        sim.max_mnorm, within_modulation, tail_ok, sim.final_qs_kvar, ...
        'VariableNames', {'initial_qs_kvar','target_qs_kvar', ...
        'equilibrium_mnorm_fis','alpha_plant','alpha_state_integral', ...
        'alpha_observer','L_inf_norm','tail_tracking_error', ...
        'tail_observer_error','max_mnorm_fis','within_modulation', ...
        'observer_tail_ok','final_qs_kvar'});
    summary = [summary; row]; %#ok<AGROW>
end
multi.qs_list = qs_list;
multi.sims = sims;
multi.summary = summary;
end

function sweep = local_qs_observer_sweep(cfg)
qgrid = (cfg.qs_scan_min_kvar:cfg.qs_scan_step_kvar:cfg.qs_scan_max_kvar).';
rows = table();
for k = 1:numel(qgrid)
    qs_kvar = qgrid(k);
    try
        op = local_operating_point_from_qs(qs_kvar*1e3, cfg);
        [A, B, C, ~] = local_linearize_plant(op, cfg);
        Co = local_ctrb(A, B);
        Ob = local_obsv(A, C);
        [~, ~, poles_cl, ~, ~] = local_design_state_integral(A, B, C, cfg);
        L = local_design_observer(A, C, poles_cl, cfg);
        poles_obs = eig(A - L*C);
        valid = op.mnorm <= cfg.m_fis_max && op.m(3) >= 0 && op.m(3) <= 1 && ...
            op.x(4) > 0 && op.x(4) < cfg.Ipv_max;
        reason = "ok";
        row = table(qs_kvar, valid, reason, op.mnorm, op.m(1), op.m(2), ...
            op.m(3), op.x(4), op.Ppv, max(real(eig(A))), ...
            max(real(poles_cl)), max(real(poles_obs)), rank(Co), rank(Ob), ...
            cond(Ob), norm(L, inf), ...
            'VariableNames', {'qs_kvar','valid','reason','mnorm_fis', ...
            'mrd','mrq','mb','iPV','Ppv_W','alpha_plant', ...
            'alpha_state_integral','alpha_observer','rank_ctrb', ...
            'rank_obsv','obsv_condition','L_inf_norm'});
    catch ME
        row = table(qs_kvar, false, string(ME.identifier), nan, nan, nan, ...
            nan, nan, nan, nan, nan, nan, nan, nan, nan, nan, ...
            'VariableNames', {'qs_kvar','valid','reason','mnorm_fis', ...
            'mrd','mrq','mb','iPV','Ppv_W','alpha_plant', ...
            'alpha_state_integral','alpha_observer','rank_ctrb', ...
            'rank_obsv','obsv_condition','L_inf_norm'});
    end
    rows = [rows; row]; %#ok<AGROW>
end
sweep = rows;
end

function ts = local_settling_time(t, y, frac)
t = t(:);
y = y(:);
valid = isfinite(t) & isfinite(y);
t = t(valid);
y = y(valid);
if isempty(t) || isempty(y)
    ts = NaN;
    return;
end
y0 = max(y(1), eps);
tol = frac*y0;
idx = find(y > tol, 1, 'last');
if isempty(idx)
    ts = 0;
elseif idx == numel(t)
    ts = NaN;
else
    ts = t(idx + 1);
end
end

function ov = local_overshoot_ratio(y)
y = y(:);
y = y(isfinite(y));
if numel(y) < 2
    ov = NaN;
    return;
end
ov = max(y)/max(y(1), eps);
end

function cnd = local_eig_condition(A)
[V, ~] = eig(A);
cnd = cond(V);
end

function summary = local_summary_table(op1, op2, A, B, C, Kx, Ki, Kaug, scale_aug, L, ...
    poles_cl, poles_obs, rank_ctrb, rank_obsv, sim, cfg)
case_name = "q_s 5 kVAr -> 4.5 kVAr capacitivo";
nx = size(A, 1);
ny = size(C, 1);
nu = size(B, 2);
rank_ctrb_x = rank_ctrb;
rank_obsv_x = rank_obsv;
Aaug = [A, zeros(nx, ny); -C, zeros(ny, ny)];
Baug = [B; zeros(ny, nu)];
rank_ctrb_aug_raw = rank(local_ctrb(Aaug, Baug));
rank_ctrb_aug_scaled = rank(local_ctrb(scale_aug\Aaug*scale_aug, ...
    scale_aug\Baug), 1e-8);
rank_aug_expected = nx + ny;
rank_obsv_expected = nx;
state_integral_alpha = max(real(poles_cl));
observer_alpha = max(real(poles_obs));
Kx_inf_norm = norm(Kx, inf);
Ki_inf_norm = norm(Ki, inf);
Kaug_inf_norm = norm(Kaug, inf);
L_inf_norm = norm(L, inf);
tail_tracking_error = sim.tail_tracking_error;
tail_observer_error = sim.tail_observer_error;
max_mnorm = sim.max_mnorm;
final_qs_kvar = sim.final_qs_kvar;
target_qs_kvar = op2.Qs/1e3;
initial_qs_kvar = op1.Qs/1e3;
t_step_ms = cfg.t_step*1e3;
summary = table(case_name, initial_qs_kvar, target_qs_kvar, t_step_ms, ...
    rank_ctrb_x, rank_obsv_x, rank_ctrb_aug_raw, rank_ctrb_aug_scaled, rank_aug_expected, ...
    rank_obsv_expected, state_integral_alpha, observer_alpha, Kx_inf_norm, ...
    Ki_inf_norm, Kaug_inf_norm, L_inf_norm, tail_tracking_error, ...
    tail_observer_error, max_mnorm, final_qs_kvar);
end

function fig = local_plot_e8(A, poles_cl, poles_obs, sim, op1, op2, cfg)
c = local_palette();
fig = figure('Name','E8 control de estados y observador', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
plot(real(eig(A)), imag(eig(A)), 's', 'Color', c.neutral, ...
    'MarkerFaceColor', c.neutral, 'MarkerSize', 6, 'DisplayName','planta');
plot(real(poles_cl), imag(poles_cl), 'o', 'Color', c.mod, ...
    'MarkerFaceColor', c.mod, 'MarkerSize', 5, 'DisplayName','estado+I');
plot(real(poles_obs), imag(poles_obs), 'x', 'Color', c.curr, ...
    'LineWidth', 1.5, 'MarkerSize', 7, 'DisplayName','observador');
xline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
yline(0, ':', 'Color', c.neutral, 'HandleVisibility','off');
xlabel('Re\{\lambda\}');
ylabel('Im\{\lambda\} [rad/s]');
title('Polos: planta, estado+I y observador');
legend('Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
tms = sim.t*1e3;
plot(tms, sim.y_abs(:, 2), 'Color', c.curr, 'LineWidth', 1.6);
plot(tms, sim.yref_abs(:, 2), ':', 'Color', c.ref, 'LineWidth', 1.3);
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$i_s^q$ [A]', 'Interpreter','latex');
title('Seguimiento local del canal q');
legend('medida lineal','ref', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
semilogy(tms, sim.observer_error_norm, 'Color', c.mod, 'LineWidth', 1.6);
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$\|\Delta x-\Delta \hat{x}\|_2$', 'Interpreter','latex');
title('Convergencia del observador');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(tms, sim.mnorm, 'Color', c.mod, 'LineWidth', 1.6);
yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2);
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
title('Uso de modulacion del control local');
legend('estado+I local','limite 3er armonico', 'Location','best');
local_style_axes();

sgtitle(sprintf(['Extension E8 - Control de estados y observador local ' ...
    '(%s -> %s)'], op1.label, op2.label), 'FontWeight','bold');
end

function fig = local_plot_observer_pole_sweep(A, poles_cl, sweep, cfg)
c = local_palette();
fig = figure('Name','Barrido de rapidez del observador nominal', 'Color','w', ...
    'Position',[60 50 1320 980]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
plot(real(eig(A)), imag(eig(A)), 's', 'Color', c.neutral, ...
    'MarkerFaceColor', c.neutral, 'MarkerSize', 5, 'DisplayName','planta');
plot(real(poles_cl), imag(poles_cl), 'o', 'Color', c.mod, ...
    'MarkerFaceColor', c.mod, 'MarkerSize', 5, 'DisplayName','estado+I');
for k = 1:numel(sweep.alphas)
    sim = sweep.sims{k}; %#ok<NASGU>
    alpha = sweep.alphas(k);
    poles_obs = sweep.summary.poles_desired{k};
    plot(real(poles_obs), imag(poles_obs), 'x', 'LineWidth', 1.3, ...
        'MarkerSize', 7, 'DisplayName', sprintf('$\\alpha=%g$', alpha));
end
xline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
yline(0, ':', 'Color', c.neutral, 'HandleVisibility','off');
xlabel('Re\{\lambda\}');
ylabel('Im\{\lambda\} [rad/s]');
title('Polos de $A-LC$', 'Interpreter','latex');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(sweep.alphas)
    sim = sweep.sims{k};
    semilogy(sim.t*1e3, sim.observer_error_norm, 'LineWidth', 1.25, ...
        'DisplayName', sprintf('$\\alpha=%g$', sweep.alphas(k)));
end
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$\|e_x(t)\|_2$', 'Interpreter','latex');
title('Error de estimacion');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
[~, idx_nom] = min(abs(sweep.alphas - cfg.observer_alpha_nominal));
sim = sweep.sims{idx_nom};
tms = sim.t*1e3;
plot(tms, sim.y_abs(:, 1), 'Color', c.curr, 'LineWidth', 1.2);
plot(tms, sim.yhat(:, 1) + sim.y_abs(1, 1), '--', 'Color', c.curr, 'LineWidth', 1.0);
plot(tms, sim.y_abs(:, 2), 'Color', c.mod, 'LineWidth', 1.2);
plot(tms, sim.yhat(:, 2) + sim.y_abs(1, 2), '--', 'Color', c.mod, 'LineWidth', 1.0);
plot(tms, sim.y_abs(:, 3), 'Color', c.pv, 'LineWidth', 1.2);
plot(tms, sim.yhat(:, 3) + sim.y_abs(1, 3), '--', 'Color', c.pv, 'LineWidth', 1.0);
xlabel('t [ms]');
ylabel('salidas');
title('Estimadas vs reales, $\alpha=5$', 'Interpreter','latex');
legend({'$i_s^d$','$\hat{i}_s^d$','$i_s^q$','$\hat{i}_s^q$', ...
    '$i_{PV}$','$\hat{i}_{PV}$'}, 'Interpreter','latex', 'Location','best', ...
    'NumColumns', 2);
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(sweep.alphas)
    sim = sweep.sims{k};
    plot(sim.t*1e3, sim.mnorm, 'LineWidth', 1.2, ...
        'DisplayName', sprintf('$\\alpha=%g$', sweep.alphas(k)));
end
yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2, ...
    'DisplayName','limite');
xlabel('t [ms]');
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
title('Modulacion durante el salto');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile([1 2]); axis off;
rows = min(height(sweep.summary), 4);
txt = "Tabla de seleccion:  ";
txt = txt + "$\alpha$ \quad $t_s(e_x)$ [ms] \quad sobrepaso \quad $\kappa(V_o)$ \quad $\max\|m\|_{fis}$";
text(0.02, 0.86, txt, 'Interpreter','latex', 'FontName','Times New Roman', ...
    'FontSize', 11);
y0 = 0.64;
for k = 1:rows
    row = sweep.summary(k, :);
    ts_ms = 1e3*row.ts_ex_s;
    if row.accepted
        status = 'aceptado';
    else
        status = 'borde';
    end
    line = sprintf(['$%g\\quad %.2f\\quad %.2f\\quad %.2g\\quad %.3f' ...
        '\\quad \\mathrm{%s}$'], row.alpha_o, ts_ms, row.overshoot_ex, ...
        row.eig_condition, row.max_mnorm_fis, status);
    text(0.06, y0 - 0.16*(k-1), line, 'Interpreter','latex', ...
        'FontName','Times New Roman', 'FontSize', 10);
end
text(0.02, 0.08, ['Criterio: escoger el observador mas rapido que no castigue ' ...
    'modulacion ni condicionamiento.'], 'Interpreter','none', ...
    'FontName','Times New Roman', 'FontSize', 10);
sgtitle('Seleccion de polos del observador nominal', 'FontWeight','bold');
end

function fig = local_plot_observer_operating_points(multi, cfg)
c = local_palette();
fig = figure('Name','Observador nominal en multiples puntos', 'Color','w', ...
    'Position',[60 60 1320 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile([1 2]); hold on; grid on; box on;
for k = 1:numel(multi.sims)
    data = multi.sims{k};
    plot(data.sim.t*1e3, data.sim.qs/1e3, 'LineWidth', 1.25, ...
        'DisplayName', sprintf('$%+.0f\\rightarrow%+.1f$ kVAr', ...
        data.op1.Qs/1e3, data.op2.Qs/1e3));
end
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Seguimiento reactivo local');
legend('Interpreter','latex', 'Location','bestoutside', 'NumColumns', 2);
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(multi.sims)
    data = multi.sims{k};
    semilogy(data.sim.t*1e3, data.sim.observer_error_norm, 'LineWidth', 1.25, ...
        'DisplayName', sprintf('$q_s=%+.0f$', data.op1.Qs/1e3));
end
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
ylabel('$\|e_x(t)\|_2$', 'Interpreter','latex');
title('Error de observacion');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
for k = 1:numel(multi.sims)
    data = multi.sims{k};
    plot(data.sim.t*1e3, data.sim.mnorm, 'LineWidth', 1.25, ...
        'DisplayName', sprintf('$q_s=%+.0f$', data.op1.Qs/1e3));
end
yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2, ...
    'DisplayName','limite');
xlabel('t [ms]');
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
title('Uso de modulacion');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
bar(1:height(multi.summary), multi.summary.tail_observer_error);
set(gca, 'YScale','log');
xticks(1:height(multi.summary));
xticklabels(compose('%g', multi.summary.initial_qs_kvar));
xlabel('$q_s$ inicial [kVAr]', 'Interpreter','latex');
ylabel('error de cola');
title('Error final del observador');
local_style_axes();

nexttile; hold on; grid on; box on;
bar(1:height(multi.summary), multi.summary.max_mnorm_fis);
yline(cfg.m_fis_max, ':', 'Color', c.ref, 'LineWidth', 1.2);
xticks(1:height(multi.summary));
xticklabels(compose('%g', multi.summary.initial_qs_kvar));
xlabel('$q_s$ inicial [kVAr]', 'Interpreter','latex');
ylabel('$\max\|m\|_{fis}$', 'Interpreter','latex');
title('Margen fisico por punto');
local_style_axes();

sgtitle('Observador nominal: pruebas locales en cuatro puntos de operacion', ...
    'FontWeight','bold');
end

function fig = local_plot_qs_observer_sweep(sweep, cfg)
c = local_palette();
valid = sweep.valid & isfinite(sweep.mnorm_fis);
fig = figure('Name','Barrido q_s observador nominal', 'Color','w', ...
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
title('Factibilidad de modulacion');
legend('Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.mrd, 'Color', c.curr, 'LineWidth', 1.2);
plot(sweep.qs_kvar, sweep.mrq, 'Color', c.mod, 'LineWidth', 1.2);
plot(sweep.qs_kvar, sweep.mb, 'Color', c.pv, 'LineWidth', 1.2);
yline(0, ':', 'Color', c.neutral);
ylabel('moduladoras');
title('Entradas promedio');
legend({'$m_r^d$','$m_r^q$','$m_b$'}, 'Interpreter','latex', ...
    'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.iPV, 'Color', c.pv, 'LineWidth', 1.25);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
title('Rama FV seleccionada');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.alpha_plant, 'Color', c.neutral, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.alpha_state_integral, 'Color', c.mod, 'LineWidth', 1.1);
plot(sweep.qs_kvar, sweep.alpha_observer, 'Color', c.curr, 'LineWidth', 1.1);
yline(0, ':', 'Color', c.ref);
ylabel('$\alpha(A)$', 'Interpreter','latex');
title('Abscisa espectral local');
legend({'planta','estado+I','observador'}, 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.obsv_condition, 'Color', c.power, 'LineWidth', 1.1);
set(gca, 'YScale','log');
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\kappa(\mathcal{O})$', 'Interpreter','latex');
title('Condicionamiento de observabilidad');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(sweep.qs_kvar, sweep.L_inf_norm, 'Color', c.mod, 'LineWidth', 1.1);
set(gca, 'YScale','log');
xlabel('$q_s$ [kVAr]', 'Interpreter','latex');
ylabel('$\|L\|_{\infty}$', 'Interpreter','latex');
title('Esfuerzo del observador');
local_style_axes();

sgtitle('Observador nominal: barrido reactivo cada 0.25 kVAr', ...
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

function [ipv, ok] = local_low_current_pv_solution(Ppv_req, cfg)
ipv = nan;
ok = false;
if Ppv_req <= 0
    return;
end
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, ...
    0.999999*cfg.Ipv_max);
Pmax = local_pv_power(ipv_mpp, cfg);
if Ppv_req > Pmax
    return;
end
upper = max(ipv_mpp - 1e-9, 1e-9);
try
    ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, [0, upper]);
    ok = isfinite(ipv);
catch
    ok = false;
end
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.1f kVAr capacitivo', Qs/1e3);
else
    label = sprintf('q_s = %.1f kVAr inductivo', abs(Qs)/1e3);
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
c.mod = [0.00 0.45 0.95];
c.curr = [0.93 0.12 0.12];
c.pv = [0.20 0.55 0.15];
c.power = [0.95 0.45 0.10];
c.ref = [0.10 0.10 0.10];
c.neutral = [0.40 0.40 0.40];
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
