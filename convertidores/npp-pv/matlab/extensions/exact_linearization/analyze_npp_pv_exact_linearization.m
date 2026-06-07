%% ANALYZE_NPP_PV_EXACT_LINEARIZATION
% Extension E11: linealizacion exacta entrada-salida del NPP FV promedio.
%
% Flujo de lectura:
%   1) Calcula dos equilibrios cercanos en q_s capacitivo.
%   2) Aplica la ley u = Ay(x)^(-1)(v - b(x)) para y=[isd isq ipv].
%   3) Verifica seguimiento local, condicion de Ay y margen de modulacion.
%   4) Exporta figura y tabla liviana para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'exact_linearization');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op1 = local_operating_point_from_qs(5e3, cfg);
op2 = local_operating_point_from_qs(4.5e3, cfg);
sim = local_simulate_exact_io(op1, op2, cfg);
summary = local_summary_table(op1, op2, sim, cfg);

writetable(summary, fullfile(out_dir, 'exact_linearization_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'exact_linearization_summary.csv'));

fig = local_plot_e11(op1, op2, sim, summary, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'exact_linearization_e11.png');

fprintf('Extension E11 generada en:\n  %s\n', fig_dir);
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
cfg.t_end = 0.30;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.ky = diag([90, 90, 80]);
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);
vdc = cfg.Vdc_ref;

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*isd*cfg.Ls)/vdc;
p_pv_req = vdc*(0.5*(md*isd + mq*isq) + vdc/cfg.Rdc);
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/vdc;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.x = [isd; isq; vdc; ipv];
op.m = [md; mq; mb];
op.y = [isd; isq; ipv];
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.feasible = ipv > 0 && ipv < cfg.Ipv_max && mb >= 0 && mb <= 1 && ...
    op.mnorm <= cfg.m_fis_max;
end

function sim = local_simulate_exact_io(op1, op2, cfg)
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, x) local_exact_io_rhs(t, x, op1, op2, cfg);
[t, x] = ode15s(rhs, [0 cfg.t_end], op1.x, opts);
sim.t = t;
sim.x = x;
sim = local_postprocess_sim(sim, op1, op2, cfg);
end

function dx = local_exact_io_rhs(t, x, op1, op2, cfg)
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(1); x(2); x(4)];
[Ay, b] = local_decoupling_terms(x, cfg);
v = -cfg.ky*(y - yref);
u = Ay\(v - b);
dx = local_plant_rhs(x, u, cfg);
end

function [Ay, b] = local_decoupling_terms(x, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
vpv = local_pv_voltage(ipv, cfg);

Ay = diag([vdc/(2*cfg.Ls), vdc/(2*cfg.Ls), vdc/cfg.Ldc]);
b = [cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd - cfg.Vsd/cfg.Ls;
    -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq - cfg.Vsq/cfg.Ls;
    (vpv - vdc)/cfg.Ldc];
end

function dx = local_plant_rhs(x, m, cfg)
isd = x(1);
isq = x(2);
vdc = x(3);
ipv = x(4);
md = m(1);
mq = m(2);
mb = m(3);
vpv = local_pv_voltage(ipv, cfg);

dx = zeros(4, 1);
dx(1) = cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd + ...
    (0.5*md*vdc - cfg.Vsd)/cfg.Ls;
dx(2) = -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq + ...
    (0.5*mq*vdc - cfg.Vsq)/cfg.Ls;
dx(3) = ((1-mb)*ipv - 0.5*(md*isd + mq*isq) - ...
    vdc/cfg.Rdc)/cfg.Cdc;
dx(4) = (vpv - (1-mb)*vdc)/cfg.Ldc;
end

function sim = local_postprocess_sim(sim, op1, op2, cfg)
t = sim.t;
x = sim.x;
n = numel(t);
y = [x(:, 1), x(:, 2), x(:, 4)];
yref = zeros(n, 3);
u = zeros(n, 3);
v = zeros(n, 3);
cond_ay = zeros(n, 1);
det_ay = zeros(n, 1);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
for k = 1:n
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    [Ay, b] = local_decoupling_terms(x(k, :).', cfg);
    vk = -cfg.ky*(y(k, :).' - yref(k, :).');
    uk = Ay\(vk - b);
    v(k, :) = vk.';
    u(k, :) = uk.';
    cond_ay(k) = cond(Ay);
    det_ay(k) = det(Ay);
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(uk(1), uk(2));
end

sim.y = y;
sim.yref = yref;
sim.u = u;
sim.v = v;
sim.cond_ay = cond_ay;
sim.det_ay = det_ay;
sim.qs = qs;
sim.mnorm = mnorm;
sim.err = y - yref;
end

function summary = local_summary_table(op1, op2, sim, cfg)
tail_idx = sim.t >= (cfg.t_end - cfg.tail_s);
after_idx = sim.t >= cfg.t_step;
summary = table();
summary.qs_initial_kvar = op1.Qs/1e3;
summary.qs_final_kvar = op2.Qs/1e3;
summary.vdc_initial_v = op1.x(3);
summary.vdc_final_tail_mean_v = mean(sim.x(tail_idx, 3));
summary.vdc_tail_pp_v = max(sim.x(tail_idx, 3)) - min(sim.x(tail_idx, 3));
summary.max_abs_isd_error_a = max(abs(sim.err(after_idx, 1)));
summary.max_abs_isq_error_a = max(abs(sim.err(after_idx, 2)));
summary.max_abs_ipv_error_a = max(abs(sim.err(after_idx, 3)));
summary.tail_abs_isd_error_a = max(abs(sim.err(tail_idx, 1)));
summary.tail_abs_isq_error_a = max(abs(sim.err(tail_idx, 2)));
summary.tail_abs_ipv_error_a = max(abs(sim.err(tail_idx, 3)));
summary.max_mnorm_fis = max(sim.mnorm);
summary.mnorm_limit_third_harmonic = cfg.m_fis_max;
summary.min_mb = min(sim.u(:, 3));
summary.max_mb = max(sim.u(:, 3));
summary.min_det_ay = min(sim.det_ay);
summary.max_cond_ay = max(sim.cond_ay);
summary.min_vdc_v = min(sim.x(:, 3));
summary.max_vdc_v = max(sim.x(:, 3));
summary.tail_qs_mean_kvar = mean(sim.qs(tail_idx))/1e3;
end

function fig = local_plot_e11(op1, op2, sim, summary, cfg)
c = local_palette();
fig = figure('Name','E11 linealizacion exacta', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

t_ms = 1e3*sim.t;
nexttile; hold on; box on;
plot(t_ms, sim.y(:, 1), 'Color', c.blue, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 1), '--', 'Color', c.gray, 'LineWidth', 1.0);
plot(t_ms, sim.y(:, 2), 'Color', c.orange, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 2), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_s^{dq}$ [A]', 'Interpreter','latex');
title('Salidas de red linealizadas', 'Interpreter','latex');
legend({'$i_s^d$', 'ref.', '$i_s^q$', 'ref.'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.y(:, 3), 'Color', c.green, 'LineWidth', 1.2);
plot(t_ms, sim.yref(:, 3), '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
title('Salida FV linealizada', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.u(:, 1), 'Color', c.blue, 'LineWidth', 1.1);
plot(t_ms, sim.u(:, 2), 'Color', c.orange, 'LineWidth', 1.1);
plot(t_ms, sim.u(:, 3), 'Color', c.green, 'LineWidth', 1.1);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$u=[m_r^d,m_r^q,m_b]$', 'Interpreter','latex');
title('Entradas linealizantes en $dq$ y rama FV', 'Interpreter','latex');
legend({'$m_r^d$', '$m_r^q$', '$m_b$'}, ...
    'Interpreter','latex', 'Location','best');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.mnorm, 'Color', c.red, 'LineWidth', 1.2);
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$ [-]', 'Interpreter','latex');
title('Margen de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
yyaxis left;
plot(t_ms, sim.x(:, 3), 'Color', c.green, 'LineWidth', 1.2);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(t_ms, sim.qs/1e3, 'Color', c.orange, 'LineWidth', 1.1);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Dinamica interna y potencia reactiva', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
plot(t_ms, sim.cond_ay, 'Color', c.blue, 'LineWidth', 1.2);
xline(1e3*cfg.t_step, ':', 'Color', c.gray);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\kappa(A_y)$ [-]', 'Interpreter','latex');
title('Condicion de la matriz de desacoplo', 'Interpreter','latex');
text(0.03, 0.92, sprintf('max $|m|$ = %.3f, tail $|e_q|$ = %.2e A', ...
    summary.max_mnorm_fis, summary.tail_abs_isq_error_a), ...
    'Units','normalized', 'Interpreter','latex', 'FontSize',9);
local_style_axes();

sgtitle(sprintf(['Extension E11 - Linealizacion exacta local, ', ...
    '$q_s$ %.1f $\\rightarrow$ %.1f kVAr'], op1.Qs/1e3, op2.Qs/1e3), ...
    'FontWeight','bold', 'Interpreter','latex');
end

function v = local_pv_voltage(ipv, cfg)
den = max(cfg.Ipv_max - ipv, 1e-6);
v = cfg.Vpv_max - cfg.k_pv*log(cfg.Ipv_max./den);
end

function [ipv, ok] = local_low_current_pv_solution(power, cfg)
pv_power = @(i) i.*local_pv_voltage(i, cfg);
grid = linspace(1e-6, cfg.Ipv_max - 1e-6, 4000);
vals = pv_power(grid) - power;
idx = find(vals(1:end-1).*vals(2:end) <= 0, 1, 'first');
if isempty(idx)
    ipv = nan;
    ok = false;
    return;
end
ipv = fzero(@(i) pv_power(i) - power, [grid(idx), grid(idx + 1)]);
ok = isfinite(ipv) && ipv > 0 && ipv < cfg.Ipv_max;
end

function c = local_palette()
c.blue = [0.0000 0.4470 0.7410];
c.orange = [0.8500 0.3250 0.0980];
c.green = [0.4660 0.6740 0.1880];
c.red = [0.6350 0.0780 0.1840];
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
