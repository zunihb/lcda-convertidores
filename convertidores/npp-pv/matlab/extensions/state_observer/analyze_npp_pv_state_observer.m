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
summary = local_summary_table(op1, op2, A, B, C, Kx, Ki, Kaug, scale_aug, L, ...
    poles_cl, poles_obs, rank_ctrb, rank_obsv, sim, cfg);
writetable(summary, fullfile(out_dir, 'state_observer_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'state_observer_summary.csv'));

fig = local_plot_e8(A, poles_cl, poles_obs, sim, op1, op2, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'state_observer_e8.png');

fprintf('Extension E8 generada en:\n  %s\n', fig_dir);
disp(summary);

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

function L = local_design_observer(A, C, poles_cl, ~)
real_parts = sort(real(poles_cl));
slowest = min(-real_parts(real_parts < -1e-6));
if isempty(slowest) || ~isfinite(slowest)
    slowest = 20;
end
obs_speed = max(5*slowest, 80);
poles_desired = -obs_speed*[1.0, 1.35, 1.8, 2.35];
L = place(A', C', poles_desired).';
if any(~isfinite(L), 'all')
    error('El observador genero valores no finitos.');
end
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
