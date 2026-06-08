%% ANALYZE_NPP_PV_GAIN_SCHEDULING
% Extension E9: ganancia programada sobre la region de operacion.
%
% Flujo de lectura:
%   1) Barre nodos (q_s, v_dc) factibles del modelo promedio.
%   2) Calcula H0(rho), Kd(rho), k_cr(rho) y margen local.
%   3) Resume donde el desacoplador estatico es numericamente razonable.
%   4) Busca una matriz de Lyapunov comun para los nodos aceptados.
%   5) Exporta figura y tablas livianas para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'gain_scheduling');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
[QS, VDC] = meshgrid(cfg.qs_grid, cfg.vdc_grid);
scan = local_scan_gain_schedule(QS, VDC, cfg);
[common_lyap, common_P] = local_common_lyapunov_gate(scan, cfg);
summary = local_summary_table(scan, common_lyap, cfg);

writetable(scan, fullfile(out_dir, 'gain_scheduling_grid.csv'));
writetable(summary, fullfile(out_dir, 'gain_scheduling_summary.csv'));
writetable(scan, fullfile(selected_csv_dir, 'gain_scheduling_grid.csv'));
writetable(summary, fullfile(selected_csv_dir, 'gain_scheduling_summary.csv'));
if ~isempty(common_P)
    P_table = array2table(common_P, 'VariableNames', "p" + string(1:size(common_P, 2)));
    writetable(P_table, fullfile(out_dir, 'gain_scheduling_common_lyapunov_P.csv'));
    writetable(P_table, fullfile(selected_csv_dir, ...
        'gain_scheduling_common_lyapunov_P.csv'));
end

fig = local_plot_e9(scan);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'gain_scheduling_e9.png');

fprintf('Extension E9 generada en:\n  %s\n', fig_dir);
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
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.m_fis_max = 2/sqrt(3);
cfg.qs_grid = linspace(-5e3, 5e3, 41);
cfg.vdc_grid = linspace(620, 700, 33);
cfg.kcr_grid = logspace(-4, 4, 600);
cfg.cond_warn = 1e3;
cfg.common_lyap_decay = 1e-6;
cfg.common_lyap_pmin = 1.0;
cfg.common_lyap_pmax = 1e10;
end

function scan = local_scan_gain_schedule(QS, VDC, cfg)
n = numel(QS);
qs_kvar = QS(:)/1e3;
vdc_v = VDC(:);
feasible = false(n, 1);
mnorm_fis = nan(n, 1);
ipv_a = nan(n, 1);
mb = nan(n, 1);
h0_condition = nan(n, 1);
kd_inf_norm = nan(n, 1);
kcr_value = nan(n, 1);
kc_value = nan(n, 1);
alpha_kc = nan(n, 1);
is_local_hurwitz = false(n, 1);
schedule_ok = false(n, 1);

for k = 1:n
    op = local_operating_point_from_refs(cfg.Ps_ref, QS(k), VDC(k), cfg);
    feasible(k) = op.feasible;
    mnorm_fis(k) = op.mnorm;
    ipv_a(k) = op.Ipv;
    mb(k) = op.Mb;
    if ~op.feasible
        continue;
    end

    [A, B, C, D] = local_linearize_plant(op, cfg);
    H0 = -C*(A\B) + D;
    h0_condition(k) = cond(H0);
    Kd = H0\eye(3);
    kd_inf_norm(k) = norm(Kd, inf);
    [kcr, found] = local_find_kcrit(A, B, C, D, Kd, cfg);
    if found
        kcr_value(k) = kcr;
        kc_value(k) = 0.75*kcr;
        Acl = local_closed_loop_matrix(A, B, C, D, Kd, kc_value(k));
        alpha_kc(k) = max(real(eig(Acl)));
        is_local_hurwitz(k) = alpha_kc(k) < 0;
    end
    schedule_ok(k) = is_local_hurwitz(k) && h0_condition(k) < cfg.cond_warn;
end

scan = table(qs_kvar, vdc_v, feasible, schedule_ok, mnorm_fis, ipv_a, mb, ...
    h0_condition, kd_inf_norm, kcr_value, kc_value, alpha_kc, ...
    is_local_hurwitz);
end

function summary = local_summary_table(scan, common_lyap, cfg)
feasible_idx = scan.feasible;
ok_idx = scan.schedule_ok;
summary = table();
summary.num_nodes = height(scan);
summary.num_feasible = nnz(feasible_idx);
summary.num_schedule_ok = nnz(ok_idx);
summary.feasible_fraction = nnz(feasible_idx)/height(scan);
summary.schedule_ok_fraction_of_feasible = nnz(ok_idx)/max(nnz(feasible_idx), 1);
summary.min_kcr = min(scan.kcr_value(feasible_idx), [], 'omitnan');
summary.max_kcr = max(scan.kcr_value(feasible_idx), [], 'omitnan');
summary.max_h0_condition = max(scan.h0_condition(feasible_idx), [], 'omitnan');
summary.max_kd_inf_norm = max(scan.kd_inf_norm(feasible_idx), [], 'omitnan');
summary.cond_warn = cfg.cond_warn;
summary.min_alpha_kc = min(scan.alpha_kc(feasible_idx), [], 'omitnan');
summary.max_alpha_kc = max(scan.alpha_kc(feasible_idx), [], 'omitnan');
summary.common_lyap_checked_nodes = common_lyap.checked_nodes;
summary.common_lyap_feasible = common_lyap.feasible;
summary.common_lyap_tmin = common_lyap.tmin;
summary.common_lyap_max_eig = common_lyap.max_eig;
summary.common_lyap_cond_p = common_lyap.cond_p;
summary.common_lyap_decay = cfg.common_lyap_decay;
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
end

function [A, B, C, D] = local_linearize_plant(op, cfg)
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

C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function [kcr, found] = local_find_kcrit(A, B, C, D, Kd, cfg)
alpha = zeros(size(cfg.kcr_grid));
for k = 1:numel(cfg.kcr_grid)
    Acl = local_closed_loop_matrix(A, B, C, D, Kd, cfg.kcr_grid(k));
    alpha(k) = max(real(eig(Acl)));
end
idx = find(alpha(1:end-1) < 0 & alpha(2:end) >= 0, 1, 'first');
if isempty(idx)
    kcr = nan;
    found = false;
    return;
end
fun = @(kc) max(real(eig(local_closed_loop_matrix(A, B, C, D, Kd, kc))));
kcr = fzero(fun, [cfg.kcr_grid(idx), cfg.kcr_grid(idx + 1)]);
found = isfinite(kcr);
end

function Acl = local_closed_loop_matrix(A, B, C, D, Kmap, kc)
Acl = [ A,        B*Kmap;
       -kc*C,    -kc*D*Kmap ];
end

function [result, P] = local_common_lyapunov_gate(scan, cfg)
result = struct( ...
    'checked_nodes', 0, ...
    'feasible', false, ...
    'tmin', NaN, ...
    'max_eig', NaN, ...
    'cond_p', NaN);
P = [];

idx = find(scan.schedule_ok);
result.checked_nodes = numel(idx);
if isempty(idx)
    return;
end
if exist('setlmis', 'file') ~= 2
    warning('Robust Control Toolbox LMI functions not available. Skipping common Lyapunov gate.');
    return;
end

Acl_set = cell(numel(idx), 1);
nx = [];
for k = 1:numel(idx)
    row = idx(k);
    op = local_operating_point_from_refs(cfg.Ps_ref, ...
        1e3*scan.qs_kvar(row), scan.vdc_v(row), cfg);
    [A, B, C, D] = local_linearize_plant(op, cfg);
    H0 = -C*(A\B) + D;
    Kd = H0\eye(3);
    Acl = local_closed_loop_matrix(A, B, C, D, Kd, scan.kc_value(row));
    Acl_set{k} = Acl;
    nx = size(Acl, 1);
end

setlmis([]);
Pvar = lmivar(1, [nx 1]);
for k = 1:numel(Acl_set)
    lmiterm([k 1 1 Pvar], Acl_set{k}', 1, 's');
    lmiterm([k 1 1 0], cfg.common_lyap_decay*eye(nx));
end
lmi_pmin = numel(Acl_set) + 1;
lmiterm([lmi_pmin 1 1 Pvar], -1, 1);
lmiterm([lmi_pmin 1 1 0], cfg.common_lyap_pmin*eye(nx));
lmi_pmax = numel(Acl_set) + 2;
lmiterm([lmi_pmax 1 1 Pvar], 1, 1);
lmiterm([lmi_pmax 1 1 0], -cfg.common_lyap_pmax*eye(nx));
lmisys = getlmis();

options = [0, 0, 1e-7, 0, 1];
[tmin, xfeas] = feasp(lmisys, options);
if isempty(tmin)
    tmin = NaN;
end
result.tmin = tmin;
if isempty(xfeas) || ~isfinite(tmin) || tmin >= 0
    return;
end

P = dec2mat(lmisys, xfeas, Pvar);
P = 0.5*(P + P.');
max_eig = -Inf;
for k = 1:numel(Acl_set)
    M = Acl_set{k}'*P + P*Acl_set{k};
    max_eig = max(max_eig, max(real(eig(M))));
end
result.feasible = max_eig < 0 && min(eig(P)) > 0;
result.max_eig = max_eig;
result.cond_p = cond(P);
end

function fig = local_plot_e9(scan)
c = local_palette();
fig = figure('Name','E9 ganancia programada', 'Color','w', ...
    'Position',[70 70 1280 860]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
local_scatter_map(scan, log10(scan.h0_condition), c);
title('$\log_{10}\kappa(H_0)$', 'Interpreter','latex');
local_style_map_axes();

nexttile; hold on; box on;
local_scatter_map(scan, scan.kd_inf_norm, c);
title('$\|K_d\|_{\infty}$', 'Interpreter','latex');
local_style_map_axes();

nexttile; hold on; box on;
local_scatter_map(scan, scan.kcr_value, c);
title('$k_{cr}(\rho)$', 'Interpreter','latex');
local_style_map_axes();

nexttile; hold on; box on;
vals = double(scan.schedule_ok);
vals(~scan.feasible) = nan;
local_scatter_map(scan, vals, c);
colormap(gca, [0.85 0.85 0.85; c.ok]);
clim([-0.5 1.5]);
title('Nodo aceptado: Hurwitz y $\kappa(H_0)<10^3$', 'Interpreter','latex');
local_style_map_axes();

sgtitle('Extension E9 - Ganancia programada K_d(q_s,v_{dc})', ...
    'FontWeight','bold');
end

function local_scatter_map(scan, values, c)
idx = scan.feasible & isfinite(values);
scatter(scan.qs_kvar(idx), scan.vdc_v(idx), 30, values(idx), 'filled');
bad = ~scan.feasible;
scatter(scan.qs_kvar(bad), scan.vdc_v(bad), 12, c.bad, 'x');
colorbar;
grid on;
end

function local_style_map_axes()
xlabel('q_s [kVAr]');
ylabel('v_{dc} [V]');
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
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

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function c = local_palette()
c.ok = [0.12 0.50 0.22];
c.bad = [0.45 0.45 0.45];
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

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
end
