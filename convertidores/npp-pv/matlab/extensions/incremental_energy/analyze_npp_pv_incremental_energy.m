%% ANALYZE_NPP_PV_INCREMENTAL_ENERGY
% Extension E10: energia incremental local del modelo promedio NPP FV.
%
% Flujo de lectura:
%   1) Calcula el equilibrio promedio q_s = 5 kVAr capacitivo.
%   2) Evalua una funcion de energia incremental alrededor del equilibrio.
%   3) Mapea Vdot en cortes locales de corriente, enlace DC y rama FV.
%   4) Exporta una figura compacta y tablas livianas para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'incremental_energy');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op = local_operating_point_from_qs(5e3, cfg);
[iq_map, ipv_map, pv_curve, cloud] = local_energy_scan(op, cfg);
summary = local_summary_table(op, iq_map, ipv_map, pv_curve, cloud, cfg);

writetable(summary, fullfile(out_dir, 'incremental_energy_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'incremental_energy_summary.csv'));
writetable(local_cloud_table(cloud), fullfile(out_dir, ...
    'incremental_energy_cloud.csv'));

fig = local_plot_e10(op, iq_map, ipv_map, pv_curve, cloud, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'incremental_energy_e10.png');

fprintf('Extension E10 generada en:\n  %s\n', fig_dir);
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
cfg.diq_grid = linspace(-2.5, 2.5, 121);
cfg.dvdc_grid = linspace(-18, 18, 121);
cfg.dipv_grid = linspace(-0.35, 0.35, 121);
cfg.cloud_points = 2500;
cfg.cloud_current_radius = 2.5;
cfg.cloud_vdc_radius = 18;
cfg.cloud_ipv_radius = 0.35;
cfg.eps_energy = 1e-12;
cfg.rng_seed = 20260607;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);
vdc = cfg.Vdc_ref;

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/vdc;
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

function [iq_map, ipv_map, pv_curve, cloud] = local_energy_scan(op, cfg)
[DIQ, DVDC] = meshgrid(cfg.diq_grid, cfg.dvdc_grid);
vdot_iq = zeros(size(DIQ));
energy_iq = zeros(size(DIQ));
for k = 1:numel(DIQ)
    x = op.x + [0; DIQ(k); DVDC(k); 0];
    [energy_iq(k), vdot_iq(k)] = local_energy_and_vdot(x, op, cfg);
end
iq_map.diq = DIQ;
iq_map.dvdc = DVDC;
iq_map.vdot = vdot_iq;
iq_map.sigma = vdot_iq ./ max(energy_iq, cfg.eps_energy);

[DIPV, DVDC2] = meshgrid(cfg.dipv_grid, cfg.dvdc_grid);
vdot_ipv = zeros(size(DIPV));
energy_ipv = zeros(size(DIPV));
for k = 1:numel(DIPV)
    x = op.x + [0; 0; DVDC2(k); DIPV(k)];
    [energy_ipv(k), vdot_ipv(k)] = local_energy_and_vdot(x, op, cfg);
end
ipv_map.dipv = DIPV;
ipv_map.dvdc = DVDC2;
ipv_map.vdot = vdot_ipv;
ipv_map.sigma = vdot_ipv ./ max(energy_ipv, cfg.eps_energy);

pv_curve.dipv = cfg.dipv_grid(:);
pv_curve.term = zeros(numel(cfg.dipv_grid), 1);
for k = 1:numel(cfg.dipv_grid)
    ipv = op.x(4) + cfg.dipv_grid(k);
    pv_curve.term(k) = cfg.dipv_grid(k)* ...
        (local_pv_voltage(ipv, cfg) - op.Vpv);
end

rng(cfg.rng_seed);
raw = 2*rand(cfg.cloud_points, 4) - 1;
delta = [cfg.cloud_current_radius*raw(:, 1), ...
         cfg.cloud_current_radius*raw(:, 2), ...
         cfg.cloud_vdc_radius*raw(:, 3), ...
         cfg.cloud_ipv_radius*raw(:, 4)];
cloud.energy = zeros(cfg.cloud_points, 1);
cloud.vdot = zeros(cfg.cloud_points, 1);
cloud.sigma = zeros(cfg.cloud_points, 1);
cloud.radius = sqrt(sum(raw.^2, 2));
for k = 1:cfg.cloud_points
    x = op.x + delta(k, :).';
    [cloud.energy(k), cloud.vdot(k)] = local_energy_and_vdot(x, op, cfg);
    cloud.sigma(k) = cloud.vdot(k)/max(cloud.energy(k), cfg.eps_energy);
end
cloud.delta = delta;
end

function [energy, vdot] = local_energy_and_vdot(x, op, cfg)
dx = x - op.x;
energy = 0.5*cfg.Ls*(dx(1)^2 + dx(2)^2) + ...
    0.5*cfg.Cdc*dx(3)^2 + 0.5*cfg.Ldc*dx(4)^2;
grad = [cfg.Ls*dx(1); cfg.Ls*dx(2); cfg.Cdc*dx(3); cfg.Ldc*dx(4)];
xdot = local_plant_rhs(x, op.m, cfg);
vdot = grad.'*xdot;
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

function summary = local_summary_table(op, iq_map, ipv_map, pv_curve, ...
    cloud, cfg)
summary = table();
summary.qs_kvar = op.Qs/1e3;
summary.vdc_v = op.x(3);
summary.ipv_a = op.x(4);
summary.mnorm_fis = op.mnorm;
summary.max_abs_diq_a = max(abs(cfg.diq_grid));
summary.max_abs_dvdc_v = max(abs(cfg.dvdc_grid));
summary.max_abs_dipv_a = max(abs(cfg.dipv_grid));
summary.iq_map_fraction_vdot_nonpositive = ...
    mean(iq_map.vdot(:) <= 0);
summary.ipv_map_fraction_vdot_nonpositive = ...
    mean(ipv_map.vdot(:) <= 0);
summary.cloud_fraction_vdot_nonpositive = ...
    mean(cloud.vdot <= 0);
summary.cloud_max_sigma = max(cloud.sigma);
summary.cloud_p95_sigma = prctile(cloud.sigma, 95);
summary.cloud_min_sigma = min(cloud.sigma);
summary.pv_monotone_fraction = mean(pv_curve.term <= 1e-12);
summary.max_pv_monotonicity_term = max(pv_curve.term);
summary.rng_seed = cfg.rng_seed;
end

function cloud_table = local_cloud_table(cloud)
delta_isd_a = cloud.delta(:, 1);
delta_isq_a = cloud.delta(:, 2);
delta_vdc_v = cloud.delta(:, 3);
delta_ipv_a = cloud.delta(:, 4);
energy = cloud.energy;
vdot = cloud.vdot;
sigma = cloud.sigma;
cloud_table = table(delta_isd_a, delta_isq_a, delta_vdc_v, delta_ipv_a, ...
    energy, vdot, sigma);
end

function fig = local_plot_e10(op, iq_map, ipv_map, pv_curve, cloud, ~)
c = local_palette();
fig = figure('Name','E10 energia incremental', 'Color','w', ...
    'Position',[70 70 1280 860]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile;
local_contour_panel(iq_map.diq, iq_map.dvdc, iq_map.vdot, ...
    '$\Delta i_s^q$ [A]', '$\Delta v_{dc}$ [V]');
title('$\dot V$: corte $\Delta i_s^q$--$\Delta v_{dc}$', ...
    'Interpreter','latex');

nexttile;
local_contour_panel(ipv_map.dipv, ipv_map.dvdc, ipv_map.vdot, ...
    '$\Delta i_{PV}$ [A]', '$\Delta v_{dc}$ [V]');
title('$\dot V$: corte $\Delta i_{PV}$--$\Delta v_{dc}$', ...
    'Interpreter','latex');

nexttile; hold on; box on;
plot(pv_curve.dipv, pv_curve.term, 'Color', c.blue, 'LineWidth', 1.4);
yline(0, '--', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
xlabel('$\Delta i_{PV}$ [A]', 'Interpreter','latex');
ylabel('$(i_{PV}-i_o)(v_{PV}-v_o)$ [W]', 'Interpreter','latex');
title('Monotonicidad local del panel FV', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
idx_neg = cloud.vdot <= 0;
scatter(cloud.energy(idx_neg), cloud.sigma(idx_neg), 12, c.green, ...
    'filled', 'MarkerFaceAlpha', 0.35);
scatter(cloud.energy(~idx_neg), cloud.sigma(~idx_neg), 14, c.orange, ...
    'filled', 'MarkerFaceAlpha', 0.55);
yline(0, '--', 'Color', c.gray, 'LineWidth', 1.0);
grid on;
xlabel('$V$ [J]', 'Interpreter','latex');
ylabel('$\dot V/V$ [1/s]', 'Interpreter','latex');
title('Nube local alrededor del equilibrio', 'Interpreter','latex');
legend({'$\dot V\le0$', '$\dot V>0$'}, 'Interpreter','latex', ...
    'Location','best');
local_style_axes();

sgtitle(sprintf(['Extension E10 - Energia incremental local, ', ...
    'q_s = %.1f kVAr, v_{dc}=%.0f V'], op.Qs/1e3, op.x(3)), ...
    'FontWeight','bold');
end

function local_contour_panel(x, y, z, x_label, y_label)
scale = max(abs(z(:)));
if scale <= 0
    scale = 1;
end
levels = linspace(-scale, scale, 33);
contourf(x, y, z, levels, 'LineColor','none');
hold on;
contour(x, y, z, [0 0], 'k', 'LineWidth', 1.1);
colormap(gca, redbluecmap(256));
clim([-scale scale]);
colorbar;
grid on;
xlabel(x_label, 'Interpreter','latex');
ylabel(y_label, 'Interpreter','latex');
local_style_axes();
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
c.gray = [0.3500 0.3500 0.3500];
end

function map = redbluecmap(n)
if nargin < 1
    n = 256;
end
half = floor(n/2);
blue = [linspace(0.2, 1, half).', linspace(0.35, 1, half).', ...
    ones(half, 1)];
red = [ones(n-half, 1), linspace(1, 0.25, n-half).', ...
    linspace(1, 0.20, n-half).'];
map = [blue; red];
end

function local_style_axes()
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
end

function local_save_selected(fig, fig_dir, selected_fig_dir, name)
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
exportgraphics(fig, fullfile(fig_dir, name), 'Resolution', 220);
exportgraphics(fig, fullfile(selected_fig_dir, name), 'Resolution', 220);
end

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
