%% ANALYZE_NPP_PV_OPERATING_PROFILES
% Recorrido operativo comun para rutas temporales del NPP FV.
%
% Mantiene las pruebas locales de cada extension y agrega una validacion
% transversal con la misma trayectoria:
%   q_s = 5 -> 2 -> 1 -> -1 -> -2 kVAr,
% usando tramos de asentamiento, escalon y rampa.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'operating_profiles');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
profile = local_build_profile(cfg);

routes = [
    local_route_spec("base_exact_io", "sin LCL", "exacta E/S base")
    local_route_spec("base_decoupler", "sin LCL", "desacoplador base")
    local_route_spec("lcl_decoupler", "con LCL", "desacoplador LCL")
];

sims = cell(numel(routes), 1);
summary = table();
for k = 1:numel(routes)
    sims{k} = local_simulate_route(routes(k), profile, cfg);
    summary = [summary; local_summary_row(routes(k), sims{k}, cfg)]; %#ok<AGROW>
end

writetable(summary, fullfile(out_dir, 'operating_profiles_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, ...
    'operating_profiles_summary.csv'));

fig = local_plot_operating_profiles(routes, sims, profile, summary, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'operating_profiles_comparison.png');

for k = 1:numel(routes)
    fig_route = local_plot_operating_profile_route(routes(k), sims{k}, ...
        profile, summary(k, :), cfg);
    local_save_selected(fig_route, fig_dir, selected_fig_dir, ...
        "operating_profile_" + routes(k).id + ".png");
end

fprintf('Recorridos operativos generados en:\n  %s\n', out_dir);
disp(summary);

function cfg = local_default_config()
cfg.Ls = 15e-3;
cfg.Rs = 0.5;
cfg.Rf = 0.25;
cfg.Lf = 7.5e-3;
cfg.Rg = 0.25;
cfg.Lg = 7.5e-3;
cfg.Cf = 2.2e-6;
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
cfg.profile_t_end = 0.82;
cfg.profile_tail_s = 0.040;
cfg.max_step = 1e-4;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.fd_step = 1e-6;
cfg.kc_fraction_base = 0.75;
cfg.kc_fraction_lcl = 0.25;
cfg.ky_exact = diag([90, 90, 80]);
end

function route = local_route_spec(id, family, label)
route.id = string(id);
route.family = string(family);
route.label = string(label);
end

function profile = local_build_profile(cfg)
qs_nodes = [5e3, 2e3, 1e3, -1e3, -2e3];
for k = 1:numel(qs_nodes)
    base_ops(k) = local_base_operating_point(qs_nodes(k), cfg); %#ok<AGROW>
    lcl_ops(k) = local_lcl_operating_point(qs_nodes(k), cfg); %#ok<AGROW>
end
profile.qs_nodes = qs_nodes;
profile.base_ops = base_ops;
profile.lcl_ops = lcl_ops;
profile.segments = [
    local_segment(0.00, 0.12, 1, 1, "hold")
    local_segment(0.12, 0.28, 2, 2, "hold")
    local_segment(0.28, 0.46, 2, 3, "ramp")
    local_segment(0.46, 0.62, 4, 4, "hold")
    local_segment(0.62, 0.82, 4, 5, "ramp")
];
end

function seg = local_segment(t0, t1, idx0, idx1, mode)
seg.t0 = t0;
seg.t1 = t1;
seg.idx0 = idx0;
seg.idx1 = idx1;
seg.mode = string(mode);
end

function sim = local_simulate_route(route, profile, cfg)
switch route.id
    case "base_exact_io"
        sim = local_simulate_base_exact(profile, cfg);
    case "base_decoupler"
        sim = local_simulate_base_decoupler(profile, cfg);
    case "lcl_decoupler"
        sim = local_simulate_lcl_decoupler(profile, cfg);
    otherwise
        error('Ruta no reconocida: %s', route.id);
end
end

function sim = local_simulate_base_exact(profile, cfg)
op1 = profile.base_ops(1);
opts = local_ode_options(cfg);
rhs = @(t, x) local_base_exact_rhs(t, x, profile, cfg);
[t, x] = ode15s(rhs, [0 cfg.profile_t_end], op1.x, opts);
sim = local_postprocess_base(t, x, [], @(tt, xx) ...
    local_base_exact_control(tt, xx, profile, cfg), profile, cfg);
end

function dx = local_base_exact_rhs(t, x, profile, cfg)
m = local_base_exact_control(t, x, profile, cfg);
dx = local_base_rhs(x, m, cfg);
end

function m = local_base_exact_control(t, x, profile, cfg)
[yref, ~] = local_profile_reference(t, profile, "base");
y = [x(1); x(2); x(4)];
[Ay, b] = local_base_exact_terms(x, cfg);
v = -cfg.ky_exact*(y - yref);
m = Ay\(v - b);
end

function sim = local_simulate_base_decoupler(profile, cfg)
op1 = profile.base_ops(1);
[A, B, C, D] = local_base_linear_model(op1, cfg);
H0 = -C*(A\B) + D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(A, B, C, D, Kd);
kc = cfg.kc_fraction_base*kcr;
yr0 = Kd\op1.m;
z0 = [op1.x; yr0];
opts = local_ode_options(cfg);
rhs = @(t, z) local_base_decoupler_rhs(t, z, Kd, kc, profile, cfg);
[t, z] = ode15s(rhs, [0 cfg.profile_t_end], z0, opts);
sim = local_postprocess_base(t, z(:, 1:4), z(:, 5:7), @(tt, zz) ...
    local_base_decoupler_control_from_state(zz, Kd), profile, cfg);
sim.kcr = kcr;
sim.kc = kc;
end

function dz = local_base_decoupler_rhs(t, z, Kd, kc, profile, cfg)
x = z(1:4);
yr = z(5:7);
[yref, ~] = local_profile_reference(t, profile, "base");
y = [x(1); x(2); x(4)];
m = Kd*yr;
dx = local_base_rhs(x, m, cfg);
dyr = kc*(yref - y);
dz = [dx; dyr];
end

function m = local_base_decoupler_control_from_state(z, Kd)
m = Kd*z(5:7).';
end

function sim = local_simulate_lcl_decoupler(profile, cfg)
op1 = profile.lcl_ops(1);
lin = local_lcl_linear_model(op1, cfg);
H0 = -lin.C*(lin.A\lin.B) + lin.D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(lin.A, lin.B, lin.C, lin.D, Kd);
kc = cfg.kc_fraction_lcl*kcr;
yr0 = Kd\op1.m;
z0 = [op1.x; yr0];
opts = local_ode_options(cfg);
rhs = @(t, z) local_lcl_decoupler_rhs(t, z, Kd, kc, profile, cfg);
[t, z] = ode15s(rhs, [0 cfg.profile_t_end], z0, opts);
sim = local_postprocess_lcl(t, z(:, 1:8), z(:, 9:11), @(~, zz) ...
    local_lcl_decoupler_control_from_state(zz, Kd), profile, cfg);
sim.kcr = kcr;
sim.kc = kc;
end

function dz = local_lcl_decoupler_rhs(t, z, Kd, kc, profile, cfg)
x = z(1:8);
yr = z(9:11);
[yref, ~] = local_profile_reference(t, profile, "lcl");
y = [x(5); x(6); x(8)];
m = Kd*yr;
dx = local_lcl_rhs(x, m, cfg);
dyr = kc*(yref - y);
dz = [dx; dyr];
end

function m = local_lcl_decoupler_control_from_state(z, Kd)
m = Kd*z(9:11).';
end

function sim = local_postprocess_base(t, x, yr, control_fun, profile, cfg)
n = numel(t);
y = [x(:, 1), x(:, 2), x(:, 4)];
yref = zeros(n, 3);
qref = zeros(n, 1);
m = zeros(n, 3);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
for k = 1:n
    [yk_ref, qk_ref] = local_profile_reference(t(k), profile, "base");
    yref(k, :) = yk_ref.';
    qref(k) = qk_ref;
    if isempty(yr)
        mk = control_fun(t(k), x(k, :).');
    else
        mk = control_fun(t(k), [x(k, :), yr(k, :)]);
    end
    m(k, :) = mk.';
    qs(k) = cfg.Vsq*x(k, 1) - cfg.Vsd*x(k, 2);
    mnorm(k) = sqrt(2/3)*hypot(m(k, 1), m(k, 2));
end
sim.t = t;
sim.x = x;
sim.yr = yr;
sim.y = y;
sim.yref = yref;
sim.qref = qref;
sim.qs = qs;
sim.m = m;
sim.mnorm = mnorm;
sim.vdc = x(:, 3);
sim.ipv = x(:, 4);
sim.err = y - yref;
sim.simulation_ok = t(end) >= 0.999*cfg.profile_t_end;
end

function sim = local_postprocess_lcl(t, x, yr, control_fun, profile, cfg)
n = numel(t);
y = [x(:, 5), x(:, 6), x(:, 8)];
yref = zeros(n, 3);
qref = zeros(n, 1);
m = zeros(n, 3);
qs = zeros(n, 1);
mnorm = zeros(n, 1);
for k = 1:n
    [yk_ref, qk_ref] = local_profile_reference(t(k), profile, "lcl");
    yref(k, :) = yk_ref.';
    qref(k) = qk_ref;
    mk = control_fun(t(k), [x(k, :), yr(k, :)]);
    m(k, :) = mk.';
    qs(k) = cfg.Vsq*x(k, 5) - cfg.Vsd*x(k, 6);
    mnorm(k) = sqrt(2/3)*hypot(m(k, 1), m(k, 2));
end
sim.t = t;
sim.x = x;
sim.yr = yr;
sim.y = y;
sim.yref = yref;
sim.qref = qref;
sim.qs = qs;
sim.m = m;
sim.mnorm = mnorm;
sim.vdc = x(:, 7);
sim.ipv = x(:, 8);
sim.ig_a = x(:, 5);
sim.ir_a = x(:, 1);
sim.vpcc_a = x(:, 3);
sim.err = y - yref;
sim.simulation_ok = t(end) >= 0.999*cfg.profile_t_end;
end

function row = local_summary_row(route, sim, cfg)
tail_idx = sim.t >= (cfg.profile_t_end - cfg.profile_tail_s);
row = table();
row.route_id = route.id;
row.family = route.family;
row.label = route.label;
row.qs_path_kvar = "5 -> 2 -> 1 -> -1 -> -2";
row.profile_modes = "hold, step, ramp, step, ramp";
row.simulation_ok = sim.simulation_ok;
row.max_mnorm_fis = max(sim.mnorm);
row.mnorm_limit_third_harmonic = cfg.m_fis_max;
row.within_modulation = row.max_mnorm_fis <= cfg.m_fis_max;
row.min_mb = min(sim.m(:, 3));
row.max_mb = max(sim.m(:, 3));
row.within_boost = row.min_mb >= 0 && row.max_mb <= 1;
row.max_abs_qs_error_kvar = max(abs(sim.qs - sim.qref))/1e3;
row.tail_abs_qs_error_kvar = max(abs(sim.qs(tail_idx) - ...
    sim.qref(tail_idx)))/1e3;
row.tail_vdc_pp_v = max(sim.vdc(tail_idx)) - min(sim.vdc(tail_idx));
row.tail_ipv_pp_a = max(sim.ipv(tail_idx)) - min(sim.ipv(tail_idx));
row.certified_profile = row.simulation_ok && row.within_modulation && ...
    row.within_boost;
end

function fig = local_plot_operating_profiles(routes, sims, profile, summary, cfg)
c = local_palette();
fig = figure('Name','Recorridos operativos comunes', 'Color','w', ...
    'Position',[80 80 1400 920]);
tiledlayout(3, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims{k}.t, sims{k}.qs/1e3, 'Color', c.lines(k, :), ...
        'LineWidth', 1.3, 'DisplayName', routes(k).label);
end
plot(1e3*sims{1}.t, sims{1}.qref/1e3, '--', 'Color', c.gray, ...
    'LineWidth', 1.0, 'DisplayName','ref.');
local_draw_profile_breaks(profile.segments);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Recorrido comun de potencia reactiva', 'Interpreter','latex');
legend('Location','best', 'Interpreter','none');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims{k}.t, sims{k}.mnorm, 'Color', c.lines(k, :), ...
        'LineWidth', 1.3, 'DisplayName', routes(k).label);
end
yline(cfg.m_fis_max, '--', 'Color', c.gray, 'LineWidth', 1.0, ...
    'DisplayName','limite');
local_draw_profile_breaks(profile.segments);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\sqrt{2/3}\Vert m_r^{dq}\Vert$', 'Interpreter','latex');
title('Uso de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims{k}.t, sims{k}.m(:, 3), 'Color', c.lines(k, :), ...
        'LineWidth', 1.3);
end
yline(0, ':', 'Color', c.gray);
yline(1, ':', 'Color', c.gray);
local_draw_profile_breaks(profile.segments);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$m_b$', 'Interpreter','latex');
title('Rama boost', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
for k = 1:numel(sims)
    plot(1e3*sims{k}.t, sims{k}.vdc, 'Color', c.lines(k, :), ...
        'LineWidth', 1.3);
end
local_draw_profile_breaks(profile.segments);
grid on;
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
title('Dinamica interna DC', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
cats = categorical(cellstr(summary.label));
cats = reordercats(cats, cellstr(summary.label));
bar(cats, summary.tail_abs_qs_error_kvar, 'FaceColor', c.lines(1, :));
grid on;
ylabel('cola $|e_q|$ [kVAr]', 'Interpreter','latex');
title('Error de cola del ultimo tramo', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on;
cert = double(summary.certified_profile);
b = bar(cats, cert, 'FaceColor','flat');
for k = 1:height(summary)
    if summary.certified_profile(k)
        b.CData(k, :) = c.ok;
    else
        b.CData(k, :) = c.bad;
    end
end
ylim([0 1.2]);
yticks([0 1]);
yticklabels({'no','si'});
grid on;
ylabel('certificado', 'Interpreter','latex');
title('Criterio de recorrido', 'Interpreter','latex');
local_style_axes();

sgtitle('Recorrido operativo comun: escalones y rampas en puntos nominales', ...
    'FontWeight','bold', 'Interpreter','latex');
end

function fig = local_plot_operating_profile_route(route, sim, profile, row, cfg)
c = local_palette();
fig = figure('Name', "Recorrido " + route.id, 'Color','w', ...
    'Position',[80 60 1320 980]);
tiledlayout(4, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; box on; grid on;
plot(1e3*sim.t, sim.qref/1e3, '--', 'Color', c.reference, ...
    'LineWidth', 1.0, 'DisplayName','ref.');
plot(1e3*sim.t, sim.qs/1e3, 'Color', c.power, ...
    'LineWidth', 1.35, 'DisplayName','medida');
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Potencia reactiva', 'Interpreter','latex');
legend('Location','best', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(1e3*sim.t, sim.mnorm, 'Color', c.modulation, 'LineWidth', 1.35);
yline(cfg.m_fis_max, '--', 'Color', c.reference, 'LineWidth', 1.0);
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
title('Margen de modulacion', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(1e3*sim.t, sim.m(:, 3), 'Color', c.modulation_dark, 'LineWidth', 1.35);
yline(0, ':', 'Color', c.reference);
yline(1, ':', 'Color', c.reference);
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('$m_b$', 'Interpreter','latex');
title('Rama FV-boost', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
yyaxis left;
plot(1e3*sim.t, sim.vdc, 'Color', c.voltage, 'LineWidth', 1.25);
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
yyaxis right;
plot(1e3*sim.t, sim.ipv, 'Color', c.current, 'LineWidth', 1.05);
ylabel('$i_{PV}$ [A]', 'Interpreter','latex');
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
title('Estado interno DC', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
if route.family == "con LCL"
    yyaxis left;
    plot(1e3*sim.t, sim.ig_a, 'Color', c.current, 'LineWidth', 1.05, ...
        'DisplayName','$i_g^a$');
    plot(1e3*sim.t, sim.ir_a, 'Color', c.current_dark, 'LineWidth', 1.05, ...
        'DisplayName','$i_r^a$');
    ylabel('[A]', 'Interpreter','latex');
    yyaxis right;
    plot(1e3*sim.t, sim.vpcc_a, 'Color', c.voltage, 'LineWidth', 1.05, ...
        'DisplayName','$v_{pcc}^a$');
    ylabel('[V]', 'Interpreter','latex');
    title('Separacion fisica LCL en fase a', 'Interpreter','latex');
    legend('Location','best', 'Interpreter','latex');
else
    plot(1e3*sim.t, sim.y(:, 1), 'Color', c.current_dark, 'LineWidth', 1.05, ...
        'DisplayName','$i_s^d$');
    plot(1e3*sim.t, sim.y(:, 2), 'Color', c.current, 'LineWidth', 1.05, ...
        'DisplayName','$i_s^q$');
    plot(1e3*sim.t, sim.yref(:, 1), '--', 'Color', c.reference, ...
        'LineWidth', 0.85, 'DisplayName','$i_{s,ref}^d$');
    plot(1e3*sim.t, sim.yref(:, 2), ':', 'Color', c.reference, ...
        'LineWidth', 0.85, 'DisplayName','$i_{s,ref}^q$');
    ylabel('[A]', 'Interpreter','latex');
    title('Corrientes reguladas sin LCL', 'Interpreter','latex');
    legend('Location','best', 'Interpreter','latex');
end
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(1e3*sim.t, sim.m(:, 1), 'Color', c.modulation_dark, 'LineWidth', 1.05, ...
    'DisplayName','$m_d$');
plot(1e3*sim.t, sim.m(:, 2), 'Color', c.modulation, 'LineWidth', 1.05, ...
    'DisplayName','$m_q$');
plot(1e3*sim.t, sim.m(:, 3), 'Color', c.modulation_light, 'LineWidth', 1.05, ...
    'DisplayName','$m_b$');
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('entrada promedio', 'Interpreter','latex');
title('Comandos promedio', 'Interpreter','latex');
legend('Location','best', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; box on; grid on;
plot(1e3*sim.t, (sim.qs - sim.qref)/1e3, 'Color', c.power, ...
    'LineWidth', 1.1, 'DisplayName','$e_q$');
plot(1e3*sim.t, sim.err(:, 3), 'Color', c.current, ...
    'LineWidth', 1.1, 'DisplayName','$e_{PV}$');
local_draw_profile_breaks(profile.segments);
xlabel('$t$ [ms]', 'Interpreter','latex');
ylabel('[kVAr] / [A]', 'Interpreter','latex');
title('Errores principales', 'Interpreter','latex');
legend('Location','best', 'Interpreter','latex');
local_style_axes();

nexttile; axis off;
status = "aceptado";
status_color = c.ok;
if ~row.certified_profile
    status = "no aceptado";
    status_color = c.bad;
end
summary_txt = sprintf(['Ruta: %s\n', ...
    'Familia: %s\n', ...
    'Estado del recorrido: %s\n', ...
    'max ||m||_fis = %.3f / %.3f\n', ...
    'm_b en [%.3f, %.3f]\n', ...
    'cola |e_q| = %.3f kVAr\n', ...
    'cola v_dc pp = %.4f V'], ...
    char(route.label), char(route.family), char(status), ...
    row.max_mnorm_fis, row.mnorm_limit_third_harmonic, ...
    row.min_mb, row.max_mb, row.tail_abs_qs_error_kvar, row.tail_vdc_pp_v);
text(0.04, 0.92, summary_txt, 'Units','normalized', ...
    'VerticalAlignment','top', 'FontName','Times New Roman', ...
    'FontSize', 12, 'Color', status_color, 'Interpreter','none');
text(0.04, 0.12, ['$q_s: 5\rightarrow2\rightarrow1\rightarrow-1\rightarrow-2$ kVAr'], ...
    'Units','normalized', 'Interpreter','latex', ...
    'FontName','Times New Roman', 'FontSize', 12, 'Color', c.reference);

sgtitle("Recorrido operativo - " + route.label, ...
    'FontWeight','bold', 'Interpreter','none');
end

function [yref, qref] = local_profile_reference(t, profile, plant)
segments = profile.segments;
idx = find(t >= [segments.t0] & t <= [segments.t1], 1, 'last');
if isempty(idx)
    if t < segments(1).t0
        idx = 1;
    else
        idx = numel(segments);
    end
end
seg = segments(idx);
if seg.mode == "ramp" && seg.t1 > seg.t0
    a = min(max((t - seg.t0)/(seg.t1 - seg.t0), 0), 1);
else
    a = 1;
end
if plant == "base"
    ops = profile.base_ops;
else
    ops = profile.lcl_ops;
end
yref = (1-a)*ops(seg.idx0).y + a*ops(seg.idx1).y;
qref = (1-a)*ops(seg.idx0).Qs + a*ops(seg.idx1).Qs;
end

function op = local_base_operating_point(Qs, cfg)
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
op.x = [isd; isq; vdc; ipv];
op.m = [md; mq; mb];
op.y = [isd; isq; ipv];
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function op = local_lcl_operating_point(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_grid = A_pq \ [cfg.Ps_ref; Qs];
igd = i_grid(1);
igq = i_grid(2);
vpccd = cfg.Vsd + cfg.Rg*igd - cfg.ws*cfg.Lg*igq;
vpccq = cfg.Vsq + cfg.Rg*igq + cfg.ws*cfg.Lg*igd;
i_cap_d = cfg.ws*cfg.Cf*vpccq;
i_cap_q = -cfg.ws*cfg.Cf*vpccd;
ird = igd + i_cap_d;
irq = igq + i_cap_q;
vinvd = vpccd + cfg.Rf*ird - cfg.ws*cfg.Lf*irq;
vinvq = vpccq + cfg.Rf*irq + cfg.ws*cfg.Lf*ird;
md = 2*vinvd/cfg.Vdc_ref;
mq = 2*vinvq/cfg.Vdc_ref;
p_pv_req = vinvd*ird + vinvq*irq + cfg.Vdc_ref^2/cfg.Rdc;
[ipv, ok] = local_low_current_pv_solution(p_pv_req, cfg);
if ~ok
    error('No se encontro punto LCL FV para q_s = %.4g VAR.', Qs);
end
vpv = local_pv_voltage(ipv, cfg);
mb = 1 - vpv/cfg.Vdc_ref;
op.Qs = Qs;
op.x = [ird; irq; vpccd; vpccq; igd; igq; cfg.Vdc_ref; ipv];
op.m = [md; mq; mb];
op.y = [igd; igq; ipv];
op.mnorm = sqrt(2/3)*hypot(md, mq);
end

function [A, B, C, D] = local_base_linear_model(op, cfg)
isd = op.x(1);
isq = op.x(2);
vdc = op.x(3);
ipv = op.x(4);
md = op.m(1);
mq = op.m(2);
mb = op.m(3);
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);
A = [-cfg.Rs/cfg.Ls, cfg.ws, md/(2*cfg.Ls), 0;
     -cfg.ws, -cfg.Rs/cfg.Ls, mq/(2*cfg.Ls), 0;
     -md/(2*cfg.Cdc), -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc), (1-mb)/cfg.Cdc;
     0, 0, -(1-mb)/cfg.Ldc, g_pv/cfg.Ldc];
B = [vdc/(2*cfg.Ls), 0, 0;
     0, vdc/(2*cfg.Ls), 0;
     -isd/(2*cfg.Cdc), -isq/(2*cfg.Cdc), -ipv/cfg.Cdc;
     0, 0, vdc/cfg.Ldc];
C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function lin = local_lcl_linear_model(op, cfg)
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
    A(:, k) = (local_lcl_rhs(xp, u0, cfg) - local_lcl_rhs(xm, u0, cfg))/(2*h);
end
for k = 1:nu
    h = cfg.fd_step*max(1, abs(u0(k)));
    up = u0; um = u0;
    up(k) = up(k) + h;
    um(k) = um(k) - h;
    B(:, k) = (local_lcl_rhs(x0, up, cfg) - local_lcl_rhs(x0, um, cfg))/(2*h);
end
C = [0 0 0 0 1 0 0 0;
     0 0 0 0 0 1 0 0;
     0 0 0 0 0 0 0 1];
lin.A = A;
lin.B = B;
lin.C = C;
lin.D = zeros(3, 3);
end

function dx = local_base_rhs(x, m, cfg)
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

function dx = local_lcl_rhs(x, m, cfg)
ird = x(1);
irq = x(2);
vpccd = x(3);
vpccq = x(4);
igd = x(5);
igq = x(6);
vdc = x(7);
ipv = min(max(x(8), 0), 0.999999*cfg.Ipv_max);
md = m(1);
mq = m(2);
mb = m(3);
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

function [Ay, b] = local_base_exact_terms(x, cfg)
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

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kd)
kgrid = logspace(-6, 6, 2400);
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
Acl = [A, B*Kmap; -kc*C, -kc*D*Kmap];
alpha = max(real(eig(Acl)));
end

function opts = local_ode_options(cfg)
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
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

function v = local_pv_voltage(ipv, cfg)
ipv = min(max(ipv, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - ipv/cfg.Ipv_max);
end

function c = local_palette()
c.lines = [0.0000 0.4470 0.7410;
           0.8500 0.3250 0.0980;
           0.4660 0.6740 0.1880;
           0.4940 0.1840 0.5560];
c.gray = [0.3500 0.3500 0.3500];
c.reference = [0.1000 0.1000 0.1000];
c.current = [0.9300 0.1200 0.1200];
c.current_dark = [0.7500 0.0000 0.0500];
c.voltage = [0.2500 0.6500 0.1800];
c.modulation = [0.0000 0.4500 0.9500];
c.modulation_light = [0.2000 0.6000 0.9500];
c.modulation_dark = [0.0000 0.2500 0.7000];
c.power = [0.9500 0.4500 0.1000];
c.ok = [0.2000 0.6000 0.2500];
c.bad = [0.7000 0.1000 0.1500];
end

function local_draw_profile_breaks(schedule)
yl = ylim;
for k = 2:numel(schedule)
    plot(1e3*[schedule(k).t0, schedule(k).t0], yl, ':', ...
        'Color', [0.35 0.35 0.35], 'LineWidth', 0.8, ...
        'HandleVisibility','off');
end
ylim(yl);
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
close(fig);
end

function local_style_axes()
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
end

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
