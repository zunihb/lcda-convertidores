%% ANALYZE_NPP_PV_LINEARIZATION_STABILITY
% Extension E5: linealizacion parametrica y estabilidad local del NPP FV.
%
% Flujo de lectura:
%   1) Calcula equilibrios promedio balanceados.
%   2) Linealiza el modelo promedio base en cada equilibrio.
%   3) Barre q_s, v_dc y R_dc para revisar polos y abscisa espectral.
%   4) Genera una migracion de polos sobre el rango factible de q_s.
%   5) Exporta figuras compactas para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'linearization_stability');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
nominal_qs = [5e3; 2e3; -2e3; -5e3];
nominal_ops = arrayfun(@(qs) local_operating_point_from_refs( ...
    cfg.Ps_ref, qs, cfg.Vdc_ref, cfg), nominal_qs);

nominal_summary = local_nominal_summary(nominal_ops, cfg);
writetable(nominal_summary, fullfile(out_dir, ...
    'linearization_nominal_summary.csv'));
writetable(nominal_summary, fullfile(selected_csv_dir, ...
    'linearization_nominal_summary.csv'));

qs_scan = local_scan_qs(cfg);
vdc_scan = local_scan_vdc(cfg);
rdc_scan = local_scan_rdc(cfg);
pole_migration = local_pole_migration_qs(cfg);

writetable(qs_scan, fullfile(out_dir, 'linearization_qs_scan.csv'));
writetable(vdc_scan, fullfile(out_dir, 'linearization_vdc_scan.csv'));
writetable(rdc_scan, fullfile(out_dir, 'linearization_rdc_scan.csv'));
writetable(qs_scan, fullfile(selected_csv_dir, ...
    'linearization_qs_scan.csv'));
writetable(vdc_scan, fullfile(selected_csv_dir, ...
    'linearization_vdc_scan.csv'));
writetable(rdc_scan, fullfile(selected_csv_dir, ...
    'linearization_rdc_scan.csv'));
writetable(pole_migration, fullfile(out_dir, ...
    'linearization_pole_migration_qs.csv'));
writetable(pole_migration, fullfile(selected_csv_dir, ...
    'linearization_pole_migration_qs.csv'));

fig = local_plot_e5(nominal_ops, nominal_summary, qs_scan, vdc_scan, ...
    rdc_scan, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'linearization_stability_e5.png');

fig_migration = local_plot_pole_migration(pole_migration, cfg);
local_save_selected(fig_migration, fig_dir, selected_fig_dir, ...
    'linearization_pole_migration_qs.png');

fprintf('Extension E5 generada en:\n  %s\n', fig_dir);
disp(nominal_summary);
fprintf('Peor abscisa espectral en barrido q_s: %.6g 1/s\n', ...
    max(qs_scan.alpha_plant, [], 'omitnan'));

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
cfg.Vdc_ref = 650;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.m_fis_max = 2/sqrt(3);
cfg.qs_grid = (-12e3:0.25e3:12e3).';
cfg.vdc_grid = linspace(600, 720, 181).';
cfg.rdc_grid = linspace(1200, 4000, 181).';
cfg.qs_cases = [5e3, -5e3];
cfg.qs_marker_kvar = [-5 -2 2 5];
end

function op = local_operating_point_from_refs(Ps, Qs, Vdc, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [Ps; Qs];
isd = i_dq(1);
isq = i_dq(2);

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;
p_pv_req = Vdc*(0.5*(md*isd + mq*isq) + Vdc/cfg.Rdc);
[ipv, pv_ok] = local_low_current_pv_solution(p_pv_req, cfg);

if pv_ok
    vpv = local_pv_voltage(ipv, cfg);
    mb = 1 - vpv/Vdc;
else
    vpv = nan;
    mb = nan;
end

op.Ps = Ps;
op.Qs = Qs;
op.Vdc = Vdc;
op.Isd = isd;
op.Isq = isq;
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.Md = md;
op.Mq = mq;
op.Mb = mb;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.feasible = pv_ok && ipv > 0 && ipv < cfg.Ipv_max && ...
    mb >= 0 && mb <= 1 && op.mnorm <= cfg.m_fis_max;
op.label = local_q_label(Qs);
end

function [A, B, C, D, E] = local_linearize_plant(op, cfg)
isd = op.Isd;
isq = op.Isq;
ipv = op.Ipv;
vdc = op.Vdc;
md = op.Md;
mq = op.Mq;
mb = op.Mb;
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);

A = [ -cfg.Rs/cfg.Ls,       cfg.ws,          md/(2*cfg.Ls),                  0;
      -cfg.ws,             -cfg.Rs/cfg.Ls,   mq/(2*cfg.Ls),                  0;
      -md/(2*cfg.Cdc),     -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc),    (1-mb)/cfg.Cdc;
       0,                   0,              -(1-mb)/cfg.Ldc,        g_pv/cfg.Ldc ];

B = [ vdc/(2*cfg.Ls),       0,                    0;
      0,                    vdc/(2*cfg.Ls),       0;
     -isd/(2*cfg.Cdc),     -isq/(2*cfg.Cdc),     -ipv/cfg.Cdc;
      0,                    0,                    vdc/cfg.Ldc ];

E = [ -1/cfg.Ls, 0;
       0,       -1/cfg.Ls;
       0,        0;
       0,        0 ];

C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function summary = local_nominal_summary(ops, cfg)
n = numel(ops);
case_name = strings(n, 1);
qs_kvar = zeros(n, 1);
vdc_v = zeros(n, 1);
ipv_a = zeros(n, 1);
mnorm_fis = zeros(n, 1);
alpha_plant = zeros(n, 1);
dominant_pole_real = zeros(n, 1);
dominant_pole_imag = zeros(n, 1);
is_hurwitz = false(n, 1);
min_damping_ratio = zeros(n, 1);

for k = 1:n
    op = ops(k);
    [A, ~, ~, ~, ~] = local_linearize_plant(op, cfg);
    poles = eig(A);
    [alpha_plant(k), idx] = max(real(poles));
    case_name(k) = string(op.label);
    qs_kvar(k) = op.Qs/1e3;
    vdc_v(k) = op.Vdc;
    ipv_a(k) = op.Ipv;
    mnorm_fis(k) = op.mnorm;
    dominant_pole_real(k) = real(poles(idx));
    dominant_pole_imag(k) = imag(poles(idx));
    is_hurwitz(k) = alpha_plant(k) < 0;
    min_damping_ratio(k) = local_min_damping_ratio(poles);
end

summary = table(case_name, qs_kvar, vdc_v, ipv_a, mnorm_fis, ...
    alpha_plant, dominant_pole_real, dominant_pole_imag, is_hurwitz, ...
    min_damping_ratio);
end

function scan = local_scan_qs(cfg)
qs_kvar = cfg.qs_grid/1e3;
alpha_plant = nan(size(qs_kvar));
mnorm_fis = nan(size(qs_kvar));
dominant_freq_hz = nan(size(qs_kvar));
feasible = false(size(qs_kvar));

for k = 1:numel(cfg.qs_grid)
    op = local_operating_point_from_refs(cfg.Ps_ref, cfg.qs_grid(k), ...
        cfg.Vdc_ref, cfg);
    feasible(k) = op.feasible;
    mnorm_fis(k) = op.mnorm;
    if op.feasible
        A = local_linearize_plant(op, cfg);
        poles = eig(A);
        [alpha_plant(k), idx] = max(real(poles));
        dominant_freq_hz(k) = abs(imag(poles(idx)))/(2*pi);
    end
end

scan = table(qs_kvar, feasible, alpha_plant, dominant_freq_hz, ...
    mnorm_fis);
end

function migration = local_pole_migration_qs(cfg)
qs_kvar_col = [];
pole_index_col = [];
pole_real_col = [];
pole_imag_col = [];
alpha_plant_col = [];
mnorm_fis_col = [];

for k = 1:numel(cfg.qs_grid)
    op = local_operating_point_from_refs(cfg.Ps_ref, cfg.qs_grid(k), ...
        cfg.Vdc_ref, cfg);
    if ~op.feasible
        continue;
    end
    A = local_linearize_plant(op, cfg);
    poles = eig(A);
    n_poles = numel(poles);
    alpha_k = max(real(poles));
    qs_kvar_col = [qs_kvar_col; repmat(op.Qs/1e3, n_poles, 1)]; %#ok<AGROW>
    pole_index_col = [pole_index_col; (1:n_poles).']; %#ok<AGROW>
    pole_real_col = [pole_real_col; real(poles)]; %#ok<AGROW>
    pole_imag_col = [pole_imag_col; imag(poles)]; %#ok<AGROW>
    alpha_plant_col = [alpha_plant_col; repmat(alpha_k, n_poles, 1)]; %#ok<AGROW>
    mnorm_fis_col = [mnorm_fis_col; repmat(op.mnorm, n_poles, 1)]; %#ok<AGROW>
end

migration = table(qs_kvar_col, pole_index_col, pole_real_col, ...
    pole_imag_col, alpha_plant_col, mnorm_fis_col, 'VariableNames', ...
    {'qs_kvar','pole_index','pole_real','pole_imag','alpha_plant', ...
    'mnorm_fis'});
end

function scan = local_scan_vdc(cfg)
rows = cell(numel(cfg.qs_cases)*numel(cfg.vdc_grid), 1);
row = 0;
for i_q = 1:numel(cfg.qs_cases)
    for i_v = 1:numel(cfg.vdc_grid)
        row = row + 1;
        op = local_operating_point_from_refs(cfg.Ps_ref, cfg.qs_cases(i_q), ...
            cfg.vdc_grid(i_v), cfg);
        [alpha_plant, dom_freq_hz] = local_alpha_from_op(op, cfg);
        rows{row} = {string(op.label), op.Qs/1e3, op.Vdc, op.feasible, ...
            alpha_plant, dom_freq_hz, op.mnorm, op.Ipv, op.Mb};
    end
end
scan = cell2table(vertcat(rows{:}), 'VariableNames', {'case_name', ...
    'qs_kvar','vdc_v','feasible','alpha_plant','dominant_freq_hz', ...
    'mnorm_fis','ipv_a','mb'});
end

function scan = local_scan_rdc(cfg)
rows = cell(numel(cfg.qs_cases)*numel(cfg.rdc_grid), 1);
row = 0;
for i_q = 1:numel(cfg.qs_cases)
    for i_r = 1:numel(cfg.rdc_grid)
        row = row + 1;
        cfg_i = cfg;
        cfg_i.Rdc = cfg.rdc_grid(i_r);
        op = local_operating_point_from_refs(cfg_i.Ps_ref, ...
            cfg_i.qs_cases(i_q), cfg_i.Vdc_ref, cfg_i);
        [alpha_plant, dom_freq_hz] = local_alpha_from_op(op, cfg_i);
        rows{row} = {string(op.label), op.Qs/1e3, cfg_i.Rdc, ...
            op.feasible, alpha_plant, dom_freq_hz, op.mnorm, op.Ipv, op.Mb};
    end
end
scan = cell2table(vertcat(rows{:}), 'VariableNames', {'case_name', ...
    'qs_kvar','rdc_ohm','feasible','alpha_plant','dominant_freq_hz', ...
    'mnorm_fis','ipv_a','mb'});
end

function [alpha_plant, dominant_freq_hz] = local_alpha_from_op(op, cfg)
alpha_plant = nan;
dominant_freq_hz = nan;
if ~op.feasible
    return;
end
A = local_linearize_plant(op, cfg);
poles = eig(A);
[alpha_plant, idx] = max(real(poles));
dominant_freq_hz = abs(imag(poles(idx)))/(2*pi);
end

function fig = local_plot_e5(ops, nominal_summary, qs_scan, vdc_scan, ...
    rdc_scan, cfg)
c = local_palette();
fig = figure('Name','E5 linealizacion y estabilidad local', 'Color','w', ...
    'Position',[70 70 1280 860]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
for k = 1:numel(ops)
    A = local_linearize_plant(ops(k), cfg);
    poles = eig(A);
    if ops(k).Qs > 0
        marker = 'o';
        color = c.cap;
    else
        marker = 's';
        color = c.ind;
    end
    plot(real(poles), imag(poles), marker, 'Color', color, ...
        'MarkerFaceColor', color, 'MarkerSize', 6, 'LineWidth', 1.1);
end
xline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
yline(0, ':', 'Color', c.aux, 'HandleVisibility','off');
xlabel('Re\{\lambda\} [1/s]');
ylabel('Im\{\lambda\} [rad/s]');
title('Polos del modelo promedio en puntos nominales');
legend(nominal_summary.case_name, 'Location','southoutside', ...
    'NumColumns', 2, 'Interpreter','none');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(qs_scan.qs_kvar, qs_scan.alpha_plant, 'Color', c.alpha, ...
    'LineWidth', 1.7);
yline(0, '--', 'Color', c.ref);
xline(5, ':', 'Color', c.cap);
xline(-5, ':', 'Color', c.ind);
xlabel('q_s [kVAr]');
ylabel('\alpha(A) [1/s]');
title('Barrido de potencia reactiva');
local_style_axes();

nexttile; hold on; grid on; box on;
local_plot_grouped_scan(vdc_scan, 'vdc_v', c);
xlabel('v_{dc} [V]');
ylabel('\alpha(A) [1/s]');
title('Sensibilidad a v_{dc}');
local_style_axes();

nexttile; hold on; grid on; box on;
local_plot_grouped_scan(rdc_scan, 'rdc_ohm', c);
xlabel('R_{dc} [\Omega]');
ylabel('\alpha(A) [1/s]');
title('Sensibilidad a R_{dc}');
local_style_axes();

sgtitle('Extension E5 - Linealizacion parametrica y estabilidad local', ...
    'FontWeight','bold');
end

function fig = local_plot_pole_migration(migration, cfg)
c = local_palette();
fig = figure('Name','Migracion de polos nominal sobre q_s', 'Color','w', ...
    'Position',[90 90 1080 760]);
hold on; grid on; box on;

scatter(migration.pole_real, migration.pole_imag, 26, ...
    migration.qs_kvar, 'filled', 'MarkerFaceAlpha', 0.72, ...
    'MarkerEdgeColor', 'none', 'HandleVisibility', 'off');
colormap(turbo);
cb = colorbar;
cb.Label.String = 'q_s [kVAr]';
xline(0, '--', 'Color', c.ref, 'LineWidth', 1.2, ...
    'DisplayName','Re\{\lambda\}=0');
yline(0, ':', 'Color', c.aux, 'HandleVisibility','off');

markers = {'o','s','^','d'};
for k = 1:numel(cfg.qs_marker_kvar)
    qs = cfg.qs_marker_kvar(k);
    op = local_operating_point_from_refs(cfg.Ps_ref, qs*1e3, ...
        cfg.Vdc_ref, cfg);
    if ~op.feasible
        continue;
    end
    A = local_linearize_plant(op, cfg);
    poles = eig(A);
    plot(real(poles), imag(poles), markers{k}, 'Color', c.ref, ...
        'MarkerFaceColor', 'w', 'MarkerSize', 8, 'LineWidth', 1.4, ...
        'DisplayName', sprintf('q_s = %+g kVAr', qs));
end

xlabel('Re\{\lambda\} [1/s]');
ylabel('Im\{\lambda\} [rad/s]');
title('Migracion de polos del equilibrio nominal');
legend('Location','southoutside', 'NumColumns', 3);
local_style_axes();
end

function local_plot_grouped_scan(scan, xvar, c)
case_names = unique(scan.case_name, 'stable');
for k = 1:numel(case_names)
    idx = scan.case_name == case_names(k) & scan.feasible;
    if contains(case_names(k), "capacitivo")
        color = c.cap;
    else
        color = c.ind;
    end
    plot(scan.(xvar)(idx), scan.alpha_plant(idx), 'Color', color, ...
        'LineWidth', 1.7, 'DisplayName', case_names(k));
end
yline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
legend('Location','best', 'Interpreter','none');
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

function zeta = local_min_damping_ratio(poles)
stable_poles = poles(real(poles) < 0);
if isempty(stable_poles)
    zeta = nan;
    return;
end
zeta_all = -real(stable_poles)./max(abs(stable_poles), eps);
zeta = min(zeta_all);
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', Qs/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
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
c.cap = [0.00 0.45 0.95];
c.ind = [0.95 0.45 0.10];
c.alpha = [0.50 0.15 0.65];
c.ref = [0.10 0.10 0.10];
c.aux = [0.45 0.45 0.45];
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
