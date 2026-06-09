%% PLOT_NPP_PV_FEASIBILITY_REGION
% Extension E1: mapa de factibilidad del NPP FV promedio.
%
% Barre q_s y v_dc para verificar si existe un equilibrio fisico que cumpla:
% dominio del panel FV, rango del boost y limite de modulacion del NPP.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
out_dir = fullfile(root_dir, 'outputs', 'feasibility_region');
fig_dir = fullfile(out_dir, 'figures');
repo_dir = fullfile(root_dir, '..', '..', '..');
selected_fig_dir = fullfile(repo_dir, 'results_selected', 'figures');
selected_csv_dir = fullfile(repo_dir, 'results_selected', 'csv');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
qs_grid = linspace(-8e3, 8e3, 321);
vdc_grid = linspace(560, 760, 241);

[QS, VDC] = meshgrid(qs_grid, vdc_grid);
feasible = false(size(QS));
mnorm = nan(size(QS));
ipv = nan(size(QS));
mb = nan(size(QS));
failure_code = strings(size(QS));

for k = 1:numel(QS)
    op = local_equilibrium_from_refs(0, QS(k), VDC(k), cfg);
    feasible(k) = op.feasible;
    mnorm(k) = op.mnorm;
    ipv(k) = op.Ipv;
    mb(k) = op.Mb;
    failure_code(k) = op.failure_code;
end

summary = table;
summary.qs_min_kvar = min(qs_grid(:))/1e3;
summary.qs_max_kvar = max(qs_grid(:))/1e3;
summary.vdc_min_v = min(vdc_grid(:));
summary.vdc_max_v = max(vdc_grid(:));
summary.feasible_fraction = nnz(feasible)/numel(feasible);
summary.m_fis_max = cfg.m_fis_max;
summary.Ipv_max_a = cfg.Ipv_max;
writetable(summary, fullfile(out_dir, 'feasibility_region_summary.csv'));

points = local_nominal_points(cfg);
writetable(points, fullfile(out_dir, 'feasibility_nominal_points.csv'));

fig = local_plot_feasibility(QS, VDC, feasible, mnorm, ipv, mb, points, cfg);
local_export(fig, fullfile(fig_dir, 'feasibility_qs_vdc_map.png'));
local_export(fig, fullfile(selected_fig_dir, 'feasibility_qs_vdc_map.png'));

[PQ, QQ, pq] = local_scan_ps_qs_capacity(cfg);
pq_summary = local_pq_summary(PQ, QQ, pq, cfg);
writetable(pq_summary, fullfile(out_dir, 'feasibility_ps_qs_capacity_summary.csv'));
writetable(pq_summary, fullfile(selected_csv_dir, 'feasibility_ps_qs_capacity_summary.csv'));
fig_pq = local_plot_ps_qs_capacity(PQ, QQ, pq, cfg);
local_export(fig_pq, fullfile(fig_dir, 'feasibility_ps_qs_capacity_map.png'));
local_export(fig_pq, fullfile(selected_fig_dir, 'feasibility_ps_qs_capacity_map.png'));

[cut, cut_summary] = local_qs_cut(cfg);
writetable(cut, fullfile(out_dir, 'feasibility_qs_cut_ps0.csv'));
writetable(cut, fullfile(selected_csv_dir, 'feasibility_qs_cut_ps0.csv'));
writetable(cut_summary, fullfile(out_dir, 'feasibility_qs_cut_ps0_summary.csv'));
writetable(cut_summary, fullfile(selected_csv_dir, 'feasibility_qs_cut_ps0_summary.csv'));
fig_cut = local_plot_qs_cut(cut, cfg);
local_export(fig_cut, fullfile(fig_dir, 'feasibility_qs_cut_ps0.png'));
local_export(fig_cut, fullfile(selected_fig_dir, 'feasibility_qs_cut_ps0.png'));

fprintf('Mapa de factibilidad E1 generado en:\n  %s\n', fig_dir);
disp(summary);
disp(points);
disp(pq_summary);
disp(cut_summary);

function cfg = local_default_config()
cfg.Rs = 0.5;
cfg.Ls = 15e-3;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.m_fis_max = 2/sqrt(3);
end

function op = local_equilibrium_from_refs(Ps, Qs, Vdc, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [Ps; Qs];
isd = i_dq(1);
isq = i_dq(2);

mrd = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mrq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;
mnorm = sqrt(2/3)*hypot(mrd, mrq);

Ppv_req = Vdc*(0.5*(mrd*isd + mrq*isq) + Vdc/cfg.Rdc);
[ipv, pv_ok] = local_low_current_pv_solution(Ppv_req, cfg);
if pv_ok
    vpv = local_pv_voltage(ipv, cfg);
    mb = 1 - vpv/Vdc;
else
    vpv = nan;
    mb = nan;
end

panel_ok = pv_ok && ipv > 0 && ipv < cfg.Ipv_max;
boost_ok = panel_ok && mb >= 0 && mb <= 1;
mod_ok = mnorm <= cfg.m_fis_max;

op = struct();
op.Ps = Ps;
op.Qs = Qs;
op.Vdc = Vdc;
op.Isd = isd;
op.Isq = isq;
op.Md = mrd;
op.Mq = mrq;
op.mnorm = mnorm;
op.Ppv_req = Ppv_req;
op.Ipv = ipv;
op.Vpv = vpv;
op.Mb = mb;
op.feasible = panel_ok && boost_ok && mod_ok;
op.failure_code = local_failure_code(panel_ok, boost_ok, mod_ok);
end

function [ipv, ok] = local_low_current_pv_solution(Ppv_req, cfg)
ipv = nan;
ok = false;
if Ppv_req <= 0
    return;
end
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
Pmax = local_pv_power(ipv_mpp, cfg);
if Ppv_req > Pmax
    return;
end
lower = 0;
upper = max(ipv_mpp - 1e-9, 1e-9);
try
    ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, [lower, upper]);
    ok = isfinite(ipv);
catch
    ok = false;
end
end

function code = local_failure_code(panel_ok, boost_ok, mod_ok)
if panel_ok && boost_ok && mod_ok
    code = "ok";
elseif ~panel_ok
    code = "panel";
elseif ~boost_ok
    code = "boost";
else
    code = "modulation";
end
end

function points = local_nominal_points(cfg)
labels = ["cap_5kvar"; "cap_2kvar"; "ind_2kvar"; "ind_5kvar"];
qs_values = [5e3; 2e3; -2e3; -5e3];
vdc_values = 650*ones(size(qs_values));
feasible = false(size(qs_values));
mnorm = zeros(size(qs_values));
ipv = zeros(size(qs_values));
mb = zeros(size(qs_values));
failure_code = strings(size(qs_values));
for k = 1:numel(qs_values)
    op = local_equilibrium_from_refs(0, qs_values(k), vdc_values(k), cfg);
    feasible(k) = op.feasible;
    mnorm(k) = op.mnorm;
    ipv(k) = op.Ipv;
    mb(k) = op.Mb;
    failure_code(k) = op.failure_code;
end
points = table(labels, qs_values/1e3, vdc_values, feasible, mnorm, ipv, mb, ...
    failure_code, 'VariableNames', {'label','qs_kvar','vdc_v','feasible', ...
    'mnorm_fis','ipv_a','mb','failure_code'});
end

function fig = local_plot_feasibility(QS, VDC, feasible, mnorm, ipv, mb, points, cfg)
fig = figure('Name','E1 factibilidad NPP FV', 'Color','w', ...
    'Position',[80 80 1280 850]);
tiledlayout(2,2,'Padding','compact','TileSpacing','compact');

nexttile; hold on; box on;
imagesc(QS(1,:)/1e3, VDC(:,1), feasible);
set(gca, 'YDir','normal');
colormap(gca, [0.86 0.86 0.86; 0.12 0.50 0.22]);
contour(QS/1e3, VDC, mnorm, [cfg.m_fis_max cfg.m_fis_max], ...
    'k', 'LineWidth', 1.5);
local_plot_points(points);
title('Region factible');
xlabel('q_s [kVAr]'); ylabel('v_{dc} [V]');
legend('limite ||m||_{fis}', 'puntos nominales', 'Location','southoutside');
local_style_axes();

nexttile; hold on; grid on; box on;
contourf(QS/1e3, VDC, mnorm, 24, 'LineColor','none');
contour(QS/1e3, VDC, mnorm, [cfg.m_fis_max cfg.m_fis_max], ...
    'k', 'LineWidth', 1.5);
colorbar; clim([min(mnorm(:),[],'omitnan'), cfg.m_fis_max*1.15]);
local_plot_points(points);
title('Norma fisica de modulacion');
xlabel('q_s [kVAr]'); ylabel('v_{dc} [V]');
local_style_axes();

nexttile; hold on; grid on; box on;
contourf(QS/1e3, VDC, ipv, 24, 'LineColor','none');
colorbar;
local_plot_points(points);
title('Corriente FV requerida, rama baja');
xlabel('q_s [kVAr]'); ylabel('v_{dc} [V]');
local_style_axes();

nexttile; hold on; grid on; box on;
contourf(QS/1e3, VDC, mb, 24, 'LineColor','none');
contour(QS/1e3, VDC, mb, [0 1], 'k', 'LineWidth', 1.2);
colorbar; clim([0 1]);
local_plot_points(points);
title('Duty promedio del boost: m_b');
xlabel('q_s [kVAr]'); ylabel('v_{dc} [V]');
local_style_axes();

sgtitle('Extension E1 - Region de factibilidad NPP FV', 'FontWeight','bold');
end

function [cut, summary] = local_qs_cut(cfg)
qs = linspace(-12e3, 8e3, 501).';
n = numel(qs);
cut = table;
cut.qs_kvar = qs/1e3;
cut.mnorm_fis = nan(n,1);
cut.md = nan(n,1);
cut.mq = nan(n,1);
cut.ipv_low_a = nan(n,1);
cut.ipv_high_a = nan(n,1);
cut.mb_low = nan(n,1);
cut.mb_high = nan(n,1);
cut.ppv_req_kw = nan(n,1);
cut.p_mpp_kw = nan(n,1);
cut.alpha_A = nan(n,1);
cut.feasible_low = false(n,1);
[~, p_mpp] = local_pv_mpp(cfg);
for k = 1:n
    op = local_equilibrium_from_refs(0, qs(k), 650, cfg);
    cut.mnorm_fis(k) = op.mnorm;
    cut.md(k) = op.Md;
    cut.mq(k) = op.Mq;
    cut.ppv_req_kw(k) = op.Ppv_req/1e3;
    cut.p_mpp_kw(k) = p_mpp/1e3;
    cut.ipv_low_a(k) = op.Ipv;
    cut.mb_low(k) = op.Mb;
    cut.feasible_low(k) = op.feasible;

    [ipv_high, high_ok] = local_high_current_pv_solution(op.Ppv_req, cfg);
    if high_ok
        vpv_high = local_pv_voltage(ipv_high, cfg);
        cut.ipv_high_a(k) = ipv_high;
        cut.mb_high(k) = 1 - vpv_high/650;
    end

    if isfinite(op.Ipv) && isfinite(op.Mb)
        A = local_base_A(op, cfg);
        cut.alpha_A(k) = max(real(eig(A)));
    end
end
feas = cut.feasible_low;
summary = table;
summary.vdc_v = 650;
summary.ps_kw = 0;
summary.qs_min_feasible_kvar = min(cut.qs_kvar(feas));
summary.qs_max_feasible_kvar = max(cut.qs_kvar(feas));
[~, idx5] = min(abs(cut.qs_kvar - 5));
summary.mnorm_at_5kvar = cut.mnorm_fis(idx5);
summary.alpha_at_5kvar = cut.alpha_A(idx5);
summary.p_mpp_kw = p_mpp/1e3;
end

function fig = local_plot_qs_cut(cut, cfg)
fig = figure('Name','Corte q_s con p_s=0', 'Color','w', ...
    'Position',[80 80 1250 920]);
tiledlayout(3,2,'Padding','compact','TileSpacing','compact');
q = cut.qs_kvar;
blue = [0.00 0.35 0.85];
red = [0.85 0.15 0.10];
green = [0.20 0.55 0.20];
orange = [0.88 0.45 0.05];
purple = [0.45 0.20 0.65];
gray = [0.25 0.25 0.25];

nexttile; hold on; grid on; box on;
plot(q, cut.mnorm_fis, 'Color', blue, 'LineWidth',1.6);
yline(cfg.m_fis_max, 'k--', 'LineWidth',1.2, 'Label','2/sqrt(3)', ...
    'LabelHorizontalAlignment','left');
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('||m||_{fis}');
title('Norma física de modulación');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(q, cut.md, 'Color', blue, 'LineWidth',1.5);
plot(q, cut.mq, 'Color', red, 'LineWidth',1.5);
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('m_r^{dq}');
legend('m_r^d','m_r^q','Location','best');
title('Moduladoras promedio');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(q, cut.ipv_low_a, 'Color', red, 'LineWidth',1.5);
plot(q, cut.ipv_high_a, '--', 'Color', purple, 'LineWidth',1.5);
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('i_{PV} [A]');
legend('rama baja','rama alta','Location','best');
title('Corriente FV por rama');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(q, cut.mb_low, 'Color', blue, 'LineWidth',1.5);
plot(q, cut.mb_high, '--', 'Color', purple, 'LineWidth',1.5);
yline(0, 'k:', 'LineWidth',1.0);
yline(1, 'k:', 'LineWidth',1.0);
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('m_b');
legend('rama baja','rama alta','límites','Location','best');
title('Duty promedio del boost');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(q, cut.ppv_req_kw, 'Color', orange, 'LineWidth',1.5);
plot(q, cut.p_mpp_kw, '--', 'Color', green, 'LineWidth',1.5);
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('P [kW]');
xlabel('q_s [kVAr]');
legend('P_{PV,req}','P_{MPP}','Location','best');
title('Potencia requerida y MPP');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(q, cut.alpha_A, 'Color', purple, 'LineWidth',1.5);
yline(0, 'k--', 'LineWidth',1.0);
xline(5, ':', 'Color', gray, 'LineWidth',1.0);
ylabel('\alpha(A) [1/s]');
xlabel('q_s [kVAr]');
title('Abscisa espectral local');
local_style_axes();

sgtitle('Corte de operación nominal con p_s=0 y v_{dc}=650 V', ...
    'FontWeight','bold');
end

function A = local_base_A(op, cfg)
md = op.Md;
mq = op.Mq;
isd = op.Isd;
isq = op.Isq;
vdc = op.Vdc;
ipv = op.Ipv;
mb = op.Mb;
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);
A = [...
    -cfg.Rs/cfg.Ls,       cfg.ws,       md/(2*cfg.Ls),      0;
    -cfg.ws,             -cfg.Rs/cfg.Ls, mq/(2*cfg.Ls),      0;
    -md/(2*cfg.Cdc),     -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc), (1-mb)/cfg.Cdc;
     0,                   0,             -(1-mb)/cfg.Ldc,   g_pv/cfg.Ldc];
end

function [PS, QS, data] = local_scan_ps_qs_capacity(cfg)
ps_grid = linspace(-2.5e3, 2.5e3, 401);
qs_grid = linspace(-12e3, 10e3, 441);
[PS, QS] = meshgrid(ps_grid, qs_grid);
data.feasible = false(size(PS));
data.mnorm = nan(size(PS));
data.ppv_req = nan(size(PS));
data.mb = nan(size(PS));
data.ipv = nan(size(PS));
data.failure_code = strings(size(PS));
for k = 1:numel(PS)
    op = local_equilibrium_from_refs(PS(k), QS(k), 650, cfg);
    data.feasible(k) = op.feasible;
    data.mnorm(k) = op.mnorm;
    data.ppv_req(k) = op.Ppv_req;
    data.mb(k) = op.Mb;
    data.ipv(k) = op.Ipv;
    data.failure_code(k) = op.failure_code;
end
end

function summary = local_pq_summary(PS, QS, data, cfg)
q_at_p0 = QS(:, abs(PS(1,:)) == min(abs(PS(1,:))));
feas_at_p0 = data.feasible(:, abs(PS(1,:)) == min(abs(PS(1,:))));
if any(feas_at_p0)
    q_valid = q_at_p0(feas_at_p0);
    qs_min = min(q_valid)/1e3;
    qs_max = max(q_valid)/1e3;
else
    qs_min = nan;
    qs_max = nan;
end
[ipv_mpp, p_mpp] = local_pv_mpp(cfg);
summary = table;
summary.vdc_v = 650;
summary.ps_min_kw = min(PS(:))/1e3;
summary.ps_max_kw = max(PS(:))/1e3;
summary.qs_min_kvar_at_ps0 = qs_min;
summary.qs_max_kvar_at_ps0 = qs_max;
summary.feasible_fraction = nnz(data.feasible)/numel(data.feasible);
summary.m_fis_max = cfg.m_fis_max;
summary.ipv_mpp_a = ipv_mpp;
summary.p_mpp_kw = p_mpp/1e3;
end

function fig = local_plot_ps_qs_capacity(PS, QS, data, cfg)
[~, p_mpp] = local_pv_mpp(cfg);
fig = figure('Name','Mapa p-q NPP FV nominal', 'Color','w', ...
    'Position',[100 100 1050 760]);
ax = axes(fig); hold(ax, 'on'); box(ax, 'on');
valid_rgb = [0.63 0.88 0.66];
invalid_rgb = [0.92 0.92 0.92];
contourf(ax, PS/1e3, QS/1e3, double(data.feasible), ...
    [-0.5 0.5 1.5], 'LineStyle','none');
colormap(ax, [invalid_rgb; valid_rgb]);
clim(ax, [-0.5 1.5]);
contour(ax, PS/1e3, QS/1e3, data.mnorm, [1 1], ...
    'Color',[0.10 0.35 0.85], 'LineWidth',1.25, 'LineStyle','--');
contour(ax, PS/1e3, QS/1e3, data.mnorm, [cfg.m_fis_max cfg.m_fis_max], ...
    'Color',[0 0 0], 'LineWidth',1.6);
contour(ax, PS/1e3, QS/1e3, data.ppv_req, [p_mpp p_mpp], ...
    'Color',[0.88 0.45 0.05], 'LineWidth',1.5);
if min(data.mb(:), [], 'omitnan') <= 0 && max(data.mb(:), [], 'omitnan') >= 0
    contour(ax, PS/1e3, QS/1e3, data.mb, [0 0], ...
        'Color',[0.20 0.55 0.20], 'LineWidth',1.2, 'LineStyle',':');
end
if min(data.mb(:), [], 'omitnan') <= 1 && max(data.mb(:), [], 'omitnan') >= 1
    contour(ax, PS/1e3, QS/1e3, data.mb, [1 1], ...
        'Color',[0.45 0.20 0.55], 'LineWidth',1.2, 'LineStyle',':');
end
pts = [0 5; 0 2; 0 -2; 0 -5];
h_pts = scatter(ax, pts(:,1), pts(:,2), 52, 'w', 'filled', ...
    'MarkerEdgeColor','k', 'LineWidth',1.0);
text(ax, pts(:,1)+0.06, pts(:,2), {'(0,5)','(0,2)','(0,-2)','(0,-5)'}, ...
    'FontName','Times New Roman', 'FontSize',9, 'Color','k');
xlabel(ax, 'p_s [kW]');
ylabel(ax, 'q_s [kVAr]');
title(ax, 'Mapa máximo de operación nominal a v_{dc}=650 V');
grid(ax, 'on');
set(ax, 'FontName','Times New Roman', 'FontSize',11, 'LineWidth',0.9);
h_valid = patch(ax, nan, nan, valid_rgb, 'EdgeColor','none');
h_invalid = patch(ax, nan, nan, invalid_rgb, 'EdgeColor','none');
h_m1 = plot(ax, nan, nan, '--', 'Color',[0.10 0.35 0.85], 'LineWidth',1.25);
h_mmax = plot(ax, nan, nan, '-', 'Color',[0 0 0], 'LineWidth',1.6);
h_pmpp = plot(ax, nan, nan, '-', 'Color',[0.88 0.45 0.05], 'LineWidth',1.5);
h_mb0 = plot(ax, nan, nan, ':', 'Color',[0.20 0.55 0.20], 'LineWidth',1.2);
h_mb1 = plot(ax, nan, nan, ':', 'Color',[0.45 0.20 0.55], 'LineWidth',1.2);
legend(ax, [h_valid h_invalid h_m1 h_mmax h_pmpp h_mb0 h_mb1 h_pts], ...
    {'región aceptada', 'no válida', '||m||_{fis}=1', ...
    '||m||_{fis}=2/sqrt(3)', 'P_{PV}=P_{MPP}', ...
    'm_b=0', 'm_b=1', 'puntos de diseño'}, ...
    'Location','southoutside', 'NumColumns',2);
end

function [ipv_mpp, p_mpp] = local_pv_mpp(cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
p_mpp = local_pv_power(ipv_mpp, cfg);
end

function [ipv, ok] = local_high_current_pv_solution(Ppv_req, cfg)
ipv = nan;
ok = false;
if Ppv_req <= 0
    return;
end
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
Pmax = local_pv_power(ipv_mpp, cfg);
if Ppv_req > Pmax
    return;
end
if abs(Ppv_req - Pmax) <= 1e-8*max(Pmax, 1)
    ipv = ipv_mpp;
    ok = true;
    return;
end
lower = min(ipv_mpp + 1e-8, 0.999999*cfg.Ipv_max);
upper = 0.999999*cfg.Ipv_max;
try
    ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, [lower, upper]);
    ok = isfinite(ipv);
catch
    ok = false;
end
end

function local_plot_points(points)
scatter(points.qs_kvar, points.vdc_v, 34, 'w', 'filled', ...
    'MarkerEdgeColor','k', 'LineWidth', 0.9);
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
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
