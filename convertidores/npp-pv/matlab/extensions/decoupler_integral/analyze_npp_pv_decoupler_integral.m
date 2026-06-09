%% ANALYZE_NPP_PV_DECOUPLER_INTEGRAL
% Extension E7: desacoplador estatico e integral diagonal del NPP FV.
%
% Flujo de lectura:
%   1) Linealiza el modelo promedio en q_s = 5 kVAr capacitivo.
%   2) Calcula H0, Kd = inv(H0), k_cr y polos del sistema aumentado.
%   3) Barre el LGR aumentado para q_s = {-5,-2,2,5} kVAr.
%   4) Simula el salto nominal q_s = 5 kVAr -> 2 kVAr.
%   5) Compara respuesta con Kd y sin Kd para evidenciar el desacoplo.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'decoupler_integral');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
op1 = local_operating_point_from_qs(5e3, cfg);
op2 = local_operating_point_from_qs(2e3, cfg);

[A, B, C, D] = local_linearize_plant(op1, cfg);
H0 = -C*(A\B) + D;
Kd = H0\eye(3);
[kcr, scan] = local_find_kcrit(A, B, C, D, Kd);
kc = 0.75*kcr;

Acl_075 = local_closed_loop_matrix(A, B, C, D, Kd, kc);
Acl_100 = local_closed_loop_matrix(A, B, C, D, Kd, kcr);
[lyap_ok, lyap_min_eig_p] = local_lyapunov_hurwitz_check(Acl_075);

sim_dec = local_simulate_closed_loop("con Kd", Kd, kc, op1, op2, cfg);
sim_no = local_simulate_closed_loop("sin Kd", eye(3), kc, op1, op2, cfg);
lgr = local_decoupler_lgr_sweep(cfg);

summary = local_summary_table(op1, op2, H0, Kd, kcr, kc, Acl_075, ...
    Acl_100, lyap_ok, lyap_min_eig_p, sim_dec, sim_no, cfg);
writetable(summary, fullfile(out_dir, 'decoupler_integral_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'decoupler_integral_summary.csv'));
writetable(lgr.summary, fullfile(out_dir, ...
    'decoupler_augmented_lgr_summary.csv'));
writetable(lgr.poles, fullfile(out_dir, ...
    'decoupler_augmented_lgr_poles.csv'));
writetable(lgr.summary, fullfile(selected_csv_dir, ...
    'decoupler_augmented_lgr_summary.csv'));
writetable(lgr.poles, fullfile(selected_csv_dir, ...
    'decoupler_augmented_lgr_poles.csv'));

fig = local_plot_e7(scan, kcr, kc, A, Acl_075, Acl_100, sim_dec, sim_no, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'decoupler_integral_e7.png');

fig_lgr = local_plot_decoupler_lgr(lgr, cfg);
local_save_selected(fig_lgr, fig_dir, selected_fig_dir, ...
    'decoupler_augmented_lgr_kd.png');

fprintf('Extension E7 generada en:\n  %s\n', fig_dir);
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
cfg.t_end = 0.50;
cfg.t_step = 0.020;
cfg.tail_s = 0.050;
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.lgr_qs_kvar = [-5 -2 2 5];
cfg.lgr_points = 280;
cfg.lgr_fraction_marks = [0.2 0.5 0.8];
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

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kd)
kgrid = logspace(-6, 6, 2500);
alpha = zeros(size(kgrid));
for k = 1:numel(kgrid)
    alpha(k) = local_spectral_abscissa(A, B, C, D, Kd, kgrid(k));
end
idx = find(alpha(1:end-1) < 0 & alpha(2:end) >= 0, 1, 'first');
if isempty(idx)
    kcr = nan;
else
    fun = @(kc) local_spectral_abscissa(A, B, C, D, Kd, kc);
    kcr = fzero(fun, [kgrid(idx), kgrid(idx + 1)]);
end
scan.k = kgrid;
scan.alpha = alpha;
end

function alpha = local_spectral_abscissa(A, B, C, D, Kmap, kc)
Acl = local_closed_loop_matrix(A, B, C, D, Kmap, kc);
alpha = max(real(eig(Acl)));
end

function Acl = local_closed_loop_matrix(A, B, C, D, Kmap, kc)
Acl = [ A,        B*Kmap;
       -kc*C,    -kc*D*Kmap ];
end

function lgr = local_decoupler_lgr_sweep(cfg)
qs_cases = cfg.lgr_qs_kvar(:);
cases = repmat(struct('qs_kvar', nan, 'A', [], 'B', [], 'C', [], ...
    'D', [], 'Kd', [], 'kcr', nan), numel(qs_cases), 1);

qs_col = [];
kc_col = [];
ratio_col = [];
kcr_col = [];
pole_index_col = [];
pole_real_col = [];
pole_imag_col = [];

summary_rows = cell(numel(qs_cases), 1);

for i = 1:numel(qs_cases)
    qs_kvar = qs_cases(i);
    op = local_operating_point_from_qs(qs_kvar*1e3, cfg);
    [A, B, C, D] = local_linearize_plant(op, cfg);
    H0 = -C*(A\B) + D;
    Kd = H0\eye(3);
    [kcr, ~] = local_find_kcrit(A, B, C, D, Kd);
    if ~isfinite(kcr) || kcr <= 0
        error('No se encontro kcr valido para q_s = %.2f kVAr.', qs_kvar);
    end

    cases(i).qs_kvar = qs_kvar;
    cases(i).A = A;
    cases(i).B = B;
    cases(i).C = C;
    cases(i).D = D;
    cases(i).Kd = Kd;
    cases(i).kcr = kcr;

    ratios = linspace(0, 1, cfg.lgr_points).';
    for j = 1:numel(ratios)
        ratio = ratios(j);
        kc = ratio*kcr;
        poles = eig(local_closed_loop_matrix(A, B, C, D, Kd, kc));
        n_poles = numel(poles);
        qs_col = [qs_col; repmat(qs_kvar, n_poles, 1)]; %#ok<AGROW>
        kc_col = [kc_col; repmat(kc, n_poles, 1)]; %#ok<AGROW>
        ratio_col = [ratio_col; repmat(ratio, n_poles, 1)]; %#ok<AGROW>
        kcr_col = [kcr_col; repmat(kcr, n_poles, 1)]; %#ok<AGROW>
        pole_index_col = [pole_index_col; (1:n_poles).']; %#ok<AGROW>
        pole_real_col = [pole_real_col; real(poles)]; %#ok<AGROW>
        pole_imag_col = [pole_imag_col; imag(poles)]; %#ok<AGROW>
    end

    alpha_02 = local_spectral_abscissa(A, B, C, D, Kd, 0.2*kcr);
    alpha_05 = local_spectral_abscissa(A, B, C, D, Kd, 0.5*kcr);
    alpha_08 = local_spectral_abscissa(A, B, C, D, Kd, 0.8*kcr);
    alpha_075 = local_spectral_abscissa(A, B, C, D, Kd, 0.75*kcr);
    summary_rows{i} = {qs_kvar, kcr, alpha_02, alpha_05, ...
        alpha_075, alpha_08, cond(H0), norm(H0*Kd - eye(3), inf)};
end

lgr.poles = table(qs_col, kc_col, ratio_col, kcr_col, pole_index_col, ...
    pole_real_col, pole_imag_col, 'VariableNames', {'qs_kvar','kc', ...
    'kc_over_kcr','kcr','pole_index','pole_real','pole_imag'});
lgr.summary = cell2table(vertcat(summary_rows{:}), 'VariableNames', ...
    {'qs_kvar','kcr','alpha_02kcr','alpha_05kcr','alpha_075kcr', ...
    'alpha_08kcr','cond_h0','h0kd_error_inf'});
lgr.cases = cases;
end

function [ok, min_eig_p] = local_lyapunov_hurwitz_check(Acl)
n = size(Acl, 1);
Q = eye(n);
L = kron(eye(n), Acl') + kron(Acl', eye(n));
vec_p = -L\Q(:);
P = reshape(vec_p, n, n);
P = 0.5*(P + P');
min_eig_p = min(real(eig(P)));
ok = min_eig_p > 1e-8;
end

function sim = local_simulate_closed_loop(name, Kmap, kc, op1, op2, cfg)
yr0 = Kmap\op1.m;
z0 = [op1.x; yr0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
rhs = @(t, z) local_closed_loop_rhs(t, z, Kmap, kc, op1, op2, cfg);
[t, z] = ode15s(rhs, [0 cfg.t_end], z0, opts);
sim.name = name;
sim.t = t;
sim.z = z;
sim.Kmap = Kmap;
sim.kc = kc;
sim = local_postprocess_sim(sim, op1, op2, cfg);
end

function dz = local_closed_loop_rhs(t, z, Kmap, kc, op1, op2, cfg)
x = z(1:4);
yr = z(5:7);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(1); x(2); x(4)];
m = Kmap*yr;
dx = local_plant_rhs(x, m, cfg);
dyr = kc*(yref - y);
dz = [dx; dyr];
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
dx(1) = cfg.ws*isq - (cfg.Rs/cfg.Ls)*isd + (0.5*md*vdc - cfg.Vsd)/cfg.Ls;
dx(2) = -cfg.ws*isd - (cfg.Rs/cfg.Ls)*isq + (0.5*mq*vdc - cfg.Vsq)/cfg.Ls;
dx(3) = ((1-mb)*ipv - 0.5*(md*isd + mq*isq) - vdc/cfg.Rdc)/cfg.Cdc;
dx(4) = (vpv - (1-mb)*vdc)/cfg.Ldc;
end

function sim = local_postprocess_sim(sim, op1, op2, cfg)
t = sim.t;
z = sim.z;
N = numel(t);
x = z(:, 1:4);
yr = z(:, 5:7);
y = [x(:, 1), x(:, 2), x(:, 4)];
yref = zeros(N, 3);
m = zeros(N, 3);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    mk = sim.Kmap*yr(k, :).';
    m(k, :) = mk.';
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(m(k, 1), m(k, 2));
end
sim.x = x;
sim.yr = yr;
sim.y = y;
sim.yref = yref;
sim.m = m;
sim.qs = qs;
sim.mnorm = mnorm;
sim.final_error_norm = norm(y(end, :) - op2.y.');
tail = t >= t(end) - cfg.tail_s;
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.max_mnorm = max(mnorm, [], 'omitnan');
end

function summary = local_summary_table(op1, op2, H0, Kd, kcr, kc, Acl075, ...
    Acl100, lyap_ok, lyap_min_eig_p, sim_dec, sim_no, cfg)
case_name = "q_s 5 kVAr -> 2 kVAr capacitivo";
h0_condition = cond(H0);
kd_inf_norm = norm(Kd, inf);
h0kd_error_inf = norm(H0*Kd - eye(3), inf);
kcr_value = kcr;
kc_value = kc;
alpha_kc = max(real(eig(Acl075)));
alpha_kcr = max(real(eig(Acl100)));
lyapunov_ok = lyap_ok;
lyapunov_min_eig_p = lyap_min_eig_p;
final_error_dec = sim_dec.final_error_norm;
final_error_no_dec = sim_no.final_error_norm;
tail_error_dec = sim_dec.tail_error_norm;
tail_error_no_dec = sim_no.tail_error_norm;
max_mnorm_dec = sim_dec.max_mnorm;
max_mnorm_no_dec = sim_no.max_mnorm;
qs_initial_kvar = op1.Qs/1e3;
qs_final_kvar = op2.Qs/1e3;
t_step_ms = cfg.t_step*1e3;
summary = table(case_name, qs_initial_kvar, qs_final_kvar, t_step_ms, ...
    h0_condition, kd_inf_norm, h0kd_error_inf, kcr_value, kc_value, ...
    alpha_kc, alpha_kcr, lyapunov_ok, lyapunov_min_eig_p, ...
    final_error_dec, final_error_no_dec, tail_error_dec, tail_error_no_dec, ...
    max_mnorm_dec, max_mnorm_no_dec);
end

function fig = local_plot_e7(scan, kcr, kc, A, Acl075, Acl100, sim_dec, ...
    sim_no, cfg)
c = local_palette();
fig = figure('Name','E7 desacoplador estatico e integral diagonal', ...
    'Color','w', 'Position',[70 70 1280 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
idx = scan.k <= 1.35*kcr;
plot(scan.k(idx), scan.alpha(idx), 'Color', c.pow, 'LineWidth', 1.8);
yline(0, '--', 'Color', c.ref);
xline(kc, '--', '3/4 k_{cr}', 'Color', c.mod, 'LineWidth', 1.2, ...
    'LabelOrientation','horizontal');
xline(kcr, '--', 'k_{cr}', 'Color', c.curr, 'LineWidth', 1.2, ...
    'LabelOrientation','horizontal');
xlabel('k_c');
ylabel('$\alpha(A_{cl})$', 'Interpreter','latex');
title('Margen de estabilidad del integrador');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(real(eig(A)), imag(eig(A)), 's', 'Color', c.neutral, ...
    'MarkerFaceColor', c.neutral, 'MarkerSize', 6, 'DisplayName','planta');
plot(real(eig(Acl075)), imag(eig(Acl075)), 'o', 'Color', c.mod, ...
    'MarkerFaceColor', c.mod, 'MarkerSize', 5, 'DisplayName','3/4 kcr');
plot(real(eig(Acl100)), imag(eig(Acl100)), 'x', 'Color', c.curr, ...
    'LineWidth', 1.6, 'MarkerSize', 7, 'DisplayName','kcr');
xline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
yline(0, ':', 'Color', c.neutral, 'HandleVisibility','off');
xlabel('Re\{\lambda\}');
ylabel('Im\{\lambda\} [rad/s]');
title('Polos de planta y lazo aumentado');
legend('Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
tms_d = sim_dec.t*1e3;
tms_n = sim_no.t*1e3;
plot(tms_d, sim_dec.y(:, 2), 'Color', c.curr, 'LineWidth', 1.6);
plot(tms_n, sim_no.y(:, 2), '--', 'Color', c.neutral, 'LineWidth', 1.5);
plot(tms_d, sim_dec.yref(:, 2), ':', 'Color', c.ref, 'LineWidth', 1.2);
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$i_s^q$ [A]', 'Interpreter','latex');
title('Canal principal de potencia reactiva');
legend('con K_d','sin K_d','ref', 'Location','best');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(tms_d, sim_dec.mnorm, 'Color', c.mod, 'LineWidth', 1.6);
plot(tms_n, sim_no.mnorm, '--', 'Color', c.neutral, 'LineWidth', 1.5);
yline(2/sqrt(3), ':', 'Color', c.ref, 'LineWidth', 1.2);
xline(cfg.t_step*1e3, ':', 'Color', c.ref, 'HandleVisibility','off');
xlabel('t [ms]');
ylabel('$\sqrt{2/3}\|m_r^{dq}\|$', 'Interpreter','latex');
title('Uso de modulacion durante el salto');
legend('con K_d','sin K_d','limite 3er armonico', 'Location','best');
local_style_axes();

sgtitle('Extension E7 - Desacoplador estatico e integral diagonal', ...
    'FontWeight','bold');
end

function fig = local_plot_decoupler_lgr(lgr, cfg)
c = local_palette();
fig = figure('Name','LGR aumentado con Kd', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

for i = 1:numel(lgr.cases)
    case_i = lgr.cases(i);
    nexttile; hold on; grid on; box on;
    rows = lgr.poles.qs_kvar == case_i.qs_kvar;
    scatter(lgr.poles.pole_real(rows), lgr.poles.pole_imag(rows), 12, ...
        lgr.poles.kc_over_kcr(rows), 'filled', 'MarkerFaceAlpha', 0.55, ...
        'MarkerEdgeColor', 'none', 'HandleVisibility', 'off');
    colormap(turbo);
    caxis([0 1]);
    xline(0, '--', 'Color', c.ref, 'LineWidth', 1.1, ...
        'HandleVisibility','off');
    yline(0, ':', 'Color', c.neutral, 'HandleVisibility','off');

    for j = 1:numel(cfg.lgr_fraction_marks)
        frac = cfg.lgr_fraction_marks(j);
        poles = eig(local_closed_loop_matrix(case_i.A, case_i.B, ...
            case_i.C, case_i.D, case_i.Kd, frac*case_i.kcr));
        plot(real(poles), imag(poles), local_fraction_marker(j), ...
            'Color', c.ref, 'MarkerFaceColor', 'w', 'MarkerSize', 7, ...
            'LineWidth', 1.2, 'DisplayName', ...
            sprintf('%.1f k_{cr}', frac));
    end

    title(sprintf('q_s = %+g kVAr, k_{cr}=%.2f s^{-1}', ...
        case_i.qs_kvar, case_i.kcr));
    xlabel('Re\{\lambda\} [1/s]');
    ylabel('Im\{\lambda\} [rad/s]');
    legend('Location','best');
    local_style_axes();
end

cb = colorbar;
cb.Layout.Tile = 'east';
cb.Label.String = 'k_c/k_{cr}';
sgtitle('LGR del sistema aumentado con K_d', 'FontWeight','bold');
end

function marker = local_fraction_marker(idx)
markers = {'o','s','d','^','v'};
marker = markers{min(idx, numel(markers))};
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
c.mod = [0.00 0.45 0.95];
c.curr = [0.93 0.12 0.12];
c.pow = [0.95 0.45 0.10];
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
