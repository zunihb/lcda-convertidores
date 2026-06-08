%% RUN_UNIFIED_LCL_FINAL_SIMULATIONS
% Cierre numerico de los candidatos pendientes del capitulo integrado LCL.
%
% Este script no reemplaza la linea base con desacoplador estatico. Genera
% evidencia comparable para: desacoplador dinamico, realimentacion de estados,
% barrido de observador, control basado en observador, cascada DC/boost,
% ganancia programada y discretizacion con retardo.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'unified_lcl_final_simulations');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();

op_cap_5 = local_lcl_operating_point(5e3, cfg);
op_cap_2 = local_lcl_operating_point(2e3, cfg);
op_ind_5 = local_lcl_operating_point(-5e3, cfg);
op_ind_2 = local_lcl_operating_point(-2e3, cfg);
lin_cap = local_linear_model(op_cap_5, cfg);
lin_ind = local_linear_model(op_ind_5, cfg);
[Kd_cap, kc_cap, kcr_cap, H0_cap] = local_design_lcl_output_integral(lin_cap, cfg);
[Kd_ind, kc_ind, kcr_ind, H0_ind] = local_design_lcl_output_integral(lin_ind, cfg);

dynamic = local_dynamic_decoupler_sweep( ...
    {op_cap_5, op_ind_5}, {op_cap_2, op_ind_2}, ...
    {Kd_cap, Kd_ind}, [kc_cap; kc_ind], cfg);
writetable(dynamic.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_dynamic_decoupler_sweep.csv'));
local_save_selected(dynamic.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_dynamic_decoupler_sweep.png');

statefb = local_state_feedback_sweep(lin_cap, op_cap_5, op_cap_2, Kd_cap, kc_cap, cfg);
writetable(statefb.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_state_feedback_sweep.csv'));
local_save_selected(statefb.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_state_feedback_sweep.png');

observer = local_observer_gamma_sweep(lin_cap, op_cap_5, op_cap_2, Kd_cap, kc_cap, cfg);
writetable(observer.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_observer_gamma_sweep.csv'));
local_save_selected(observer.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_observer_gamma_sweep.png');

obs_control = local_observer_based_control_sweep(lin_cap, op_cap_5, op_cap_2, ...
    statefb.best, observer.best_L, Kd_cap, kc_cap, cfg);
writetable(obs_control.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_observer_based_control.csv'));
local_save_selected(obs_control.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_observer_based_control.png');

dcboost = local_dc_boost_simulation([2e3; 5e3], cfg);
writetable(dcboost.dc_design, fullfile(selected_csv_dir, ...
    'unified_lcl_dc_cascade_design_summary.csv'));
writetable(dcboost.boost_design, fullfile(selected_csv_dir, ...
    'unified_lcl_boost_design_summary.csv'));
writetable(dcboost.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_dc_boost_transient_summary.csv'));
local_save_selected(dcboost.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_dc_boost_transient.png');

gs = local_gain_scheduled_profile(cfg);
writetable(gs.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_gain_scheduled_profile.csv'));
local_save_selected(gs.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_gain_scheduled_profile.png');

disc = local_discretization_sweep({lin_cap, lin_ind}, {Kd_cap, Kd_ind}, ...
    [kc_cap; kc_ind], ["capacitivo"; "inductivo"], cfg);
writetable(disc.summary, fullfile(selected_csv_dir, ...
    'unified_lcl_discretization_sweep.csv'));
local_save_selected(disc.fig, fig_dir, selected_fig_dir, ...
    'unified_lcl_discretization_sweep.png');

acceptance = local_acceptance_summary(dynamic.summary, statefb.summary, ...
    observer.summary, obs_control.summary, dcboost.summary, gs.summary, ...
    disc.summary, cfg);
writetable(acceptance, fullfile(selected_csv_dir, ...
    'unified_lcl_final_acceptance_summary.csv'));

fprintf('Simulaciones finales LCL consolidadas en:\n  %s\n', selected_csv_dir);
disp(acceptance);

%% Configuration and core model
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
cfg.tail_s = 0.060;
cfg.max_step = 2e-5;
cfg.rel_tol = 1e-8;
cfg.abs_tol = 1e-9;
cfg.fd_step = 1e-6;
cfg.kc_fraction = 0.25;
cfg.tail_error_tol = 8e-3;
cfg.state_xhat0_error = [1; -1; 20; -20; 1; -1; 10; 0.05];
cfg.small_xhat0_error = [0.08; -0.08; 2; -2; 0.05; -0.05; 0.5; 0.02];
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
lin.A = A;
lin.B = B;
lin.C = Creg;
lin.Creg = Creg;
lin.Cmeas = Cmeas;
lin.D = zeros(3, 3);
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

function [kcr, scan] = local_find_kcrit(A, B, C, D, Kd)
kgrid = logspace(-5, 5, 1800);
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

%% Missing simulation 1: dynamic decoupler
function out = local_dynamic_decoupler_sweep(op1s, op2s, Kds, kcs, cfg)
wd_hz = [5; 10; 20];
summary = table();
sims = {};
for cidx = 1:numel(op1s)
    op1 = op1s{cidx};
    op2 = op2s{cidx};
    Kd = Kds{cidx};
    kc = kcs(cidx);
    case_name = local_case_name(op1.Qs);
    for widx = 1:numel(wd_hz)
        sim = local_simulate_dynamic_decoupler(op1, op2, Kd, kc, ...
            2*pi*wd_hz(widx), cfg);
        sims{end+1} = sim; %#ok<AGROW>
        summary = [summary; table( ... %#ok<AGROW>
            string(case_name), wd_hz(widx), sim.tail_error_norm, ...
            sim.final_qs_var/1e3, sim.max_mnorm, sim.within_modulation, ...
            sim.stationary_tail, sim.accepted, ...
            'VariableNames', {'case_name','omega_d_hz', ...
            'tail_error_norm','final_qs_kvar','max_mnorm_fis', ...
            'within_modulation','stationary_tail','accepted'})];
    end
end
out.summary = summary;
out.fig = local_plot_dynamic_decoupler(sims, wd_hz, cfg);
end

function sim = local_simulate_dynamic_decoupler(op1, op2, Kd, kc, wd, cfg)
eta0 = Kd\op1.m;
uf0 = op1.m;
z0 = [op1.x; eta0; uf0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_dynamic_decoupler_rhs(tt, zz, op1, op2, ...
    Kd, kc, wd, cfg), [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim.case_name = local_case_name(op1.Qs);
sim.omega_d_hz = wd/(2*pi);
sim = local_post_dynamic_sim(sim, op1, op2, cfg);
end

function dz = local_dynamic_decoupler_rhs(t, z, op1, op2, Kd, kc, wd, cfg)
x = z(1:8);
eta = z(9:11);
uf = z(12:14);
if t < cfg.t_step
    yref = op1.y;
else
    yref = op2.y;
end
y = [x(5); x(6); x(8)];
uraw = Kd*eta;
dx = local_lcl_average_rhs(x, uf, cfg);
deta = kc*(yref - y);
duf = wd*(uraw - uf);
dz = [dx; deta; duf];
end

function sim = local_post_dynamic_sim(sim, op1, op2, cfg)
t = sim.t;
z = sim.z;
x = z(:, 1:8);
u = z(:, 12:14);
N = numel(t);
yref = zeros(N, 3);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
y = [x(:, 5), x(:, 6), x(:, 8)];
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = op1.y.';
    else
        yref(k, :) = op2.y.';
    end
    qs(k) = cfg.Vsq*x(k, 5) - cfg.Vsd*x(k, 6);
    mnorm(k) = sqrt(2/3)*hypot(u(k, 1), u(k, 2));
end
tail = t >= t(end) - cfg.tail_s;
sim.x = x;
sim.u = u;
sim.y = y;
sim.yref = yref;
sim.qs = qs;
sim.mnorm = mnorm;
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.final_qs_var = qs(end);
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.within_modulation = sim.max_mnorm < cfg.m_fis_max;
sim.stationary_tail = sim.tail_error_norm < cfg.tail_error_tol && ...
    abs(sim.final_qs_var - op2.Qs) < 0.012*max(abs(op2.Qs), 1);
sim.accepted = sim.within_modulation && sim.stationary_tail;
end

%% Missing simulation 2: LQR/state feedback
function out = local_state_feedback_sweep(lin, op1, op2, Kd, kc, cfg)
betas = [0.25; 0.5; 1; 2; 4];
[Aaug, Baug, scale_aug] = local_augmented_state_model(lin.A, lin.B, lin.Creg);
summary = table();
sims = {};
best_score = inf;
best = struct('mode',"static_decoupler", 'Kaug', [], 'Kx', [], 'Ki', []);
base = local_simulate_linear_output_integral(lin, op1, op2, Kd, kc, cfg);
sims{end+1} = base; %#ok<AGROW>
summary = [summary; local_statefb_row("desacoplador_estatico", NaN, ...
    local_spectral_abscissa(lin.A, lin.B, lin.Creg, lin.D, Kd, kc), ...
    norm(Kd, inf), base, cfg)]; %#ok<AGROW>
for k = 1:numel(betas)
    beta = betas(k);
    try
        Kaug = local_lqr_gain(Aaug, Baug, scale_aug, beta);
        sim = local_simulate_state_feedback(lin, op1, op2, Kaug, cfg);
        alpha = max(real(eig(Aaug - Baug*Kaug)));
        sims{end+1} = sim; %#ok<AGROW>
        summary = [summary; local_statefb_row("lqr_integral", beta, ...
            alpha, norm(Kaug, inf), sim, cfg)]; %#ok<AGROW>
        score = sim.tail_error_norm + 0.05*max(0, sim.max_mnorm - cfg.m_fis_max);
        if sim.accepted && score < best_score
            best_score = score;
            best = struct('mode',"lqr_integral", 'Kaug', Kaug, ...
                'Kx', Kaug(:, 1:8), 'Ki', -Kaug(:, 9:11), ...
                'beta', beta, 'alpha', alpha);
        end
    catch ME
        summary = [summary; table("lqr_integral", beta, NaN, NaN, ...
            NaN, NaN, false, false, false, string(ME.message), ...
            'VariableNames', {'controller','beta','alpha_cl', ...
            'gain_inf_norm','tail_error_norm','max_mnorm_fis', ...
            'within_modulation','stationary_tail','accepted','note'})]; %#ok<AGROW>
    end
end
if isempty(best.Kaug)
    best = struct('mode',"static_decoupler", 'Kaug', [], ...
        'Kx', [], 'Ki', [], 'beta', NaN, 'alpha', NaN);
end
out.summary = summary;
out.sims = sims;
out.best = best;
out.fig = local_plot_state_feedback(sims, summary, cfg);
end

function row = local_statefb_row(controller, beta, alpha, gain_norm, sim, cfg)
row = table(string(controller), beta, alpha, gain_norm, ...
    sim.tail_error_norm, sim.max_mnorm, sim.within_modulation, ...
    sim.stationary_tail, sim.accepted, string(""), ...
    'VariableNames', {'controller','beta','alpha_cl','gain_inf_norm', ...
    'tail_error_norm','max_mnorm_fis','within_modulation', ...
    'stationary_tail','accepted','note'});
if sim.max_mnorm >= cfg.m_fis_max
    row.note = "rechazado por modulacion";
elseif ~sim.stationary_tail
    row.note = "rechazado por estacionariedad";
else
    row.note = "aceptado localmente";
end
end

function [Aaug, Baug, scale_aug] = local_augmented_state_model(A, B, C)
nx = size(A, 1);
ny = size(C, 1);
Aaug = [A, zeros(nx, ny);
       -C, zeros(ny, ny)];
Baug = [B; zeros(ny, size(B, 2))];
scale_aug = diag([10, 10, 400, 400, 10, 10, 650, 1, 10, 10, 1]);
end

function Kaug = local_lqr_gain(Aaug, Baug, scale_aug, beta)
As = scale_aug\Aaug*scale_aug;
Bs = scale_aug\Baug;
Q = diag([0.4 0.4 0.08 0.08 1 1 0.2 0.8 6 6 2]);
R = beta*diag([1 1 4]);
Ks = lqr(As, Bs, Q, R);
Kaug = Ks/scale_aug;
end

function sim = local_simulate_linear_output_integral(lin, op1, op2, Kd, kc, cfg)
z0 = [zeros(8, 1); zeros(3, 1)];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_output_integral_linear_rhs(tt, zz, lin, ...
    op1, op2, Kd, kc, cfg), [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim.label = "desacoplador";
sim = local_post_linear_control_sim(sim, lin, op1, op2, Kd, [], cfg);
end

function dz = local_output_integral_linear_rhs(t, z, lin, op1, op2, Kd, kc, ~)
dx = z(1:8);
eta = z(9:11);
if t < 0.020
    r = zeros(3, 1);
else
    r = op2.y - op1.y;
end
du = Kd*eta;
ddx = lin.A*dx + lin.B*du;
deta = kc*(r - lin.Creg*dx);
dz = [ddx; deta];
end

function sim = local_simulate_state_feedback(lin, op1, op2, Kaug, cfg)
z0 = [zeros(8, 1); zeros(3, 1)];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_state_feedback_rhs(tt, zz, lin, op1, op2, ...
    Kaug, cfg), [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim.label = "lqr";
sim = local_post_linear_control_sim(sim, lin, op1, op2, [], Kaug, cfg);
end

function dz = local_state_feedback_rhs(t, z, lin, op1, op2, Kaug, ~)
dx = z(1:8);
eta = z(9:11);
if t < 0.020
    r = zeros(3, 1);
else
    r = op2.y - op1.y;
end
du = -Kaug*z;
ddx = lin.A*dx + lin.B*du;
deta = r - lin.Creg*dx;
dz = [ddx; deta];
end

function sim = local_post_linear_control_sim(sim, lin, op1, op2, Kd, Kaug, cfg)
t = sim.t;
z = sim.z;
N = numel(t);
dx = z(:, 1:8);
y = (lin.Creg*dx.').';
y_abs = y + op1.y.';
du = zeros(N, 3);
yref = zeros(N, 3);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = zeros(1, 3);
    else
        yref(k, :) = (op2.y - op1.y).';
    end
    if isempty(Kaug)
        du(k, :) = (Kd*z(k, 9:11).').';
    else
        du(k, :) = (-Kaug*z(k, :).').';
    end
    m = op1.m + du(k, :).';
    x_abs = op1.x + dx(k, :).';
    qs(k) = cfg.Vsq*x_abs(5) - cfg.Vsd*x_abs(6);
    mnorm(k) = sqrt(2/3)*hypot(m(1), m(2));
end
tail = t >= t(end) - cfg.tail_s;
sim.dx = dx;
sim.y = y;
sim.y_abs = y_abs;
sim.yref = yref;
sim.qs = qs;
sim.mnorm = mnorm;
sim.du = du;
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.final_qs_kvar = qs(end)/1e3;
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.within_modulation = sim.max_mnorm < cfg.m_fis_max;
sim.stationary_tail = sim.tail_error_norm < cfg.tail_error_tol && ...
    abs(qs(end) - op2.Qs) < 0.012*max(abs(op2.Qs), 1);
sim.accepted = sim.within_modulation && sim.stationary_tail;
end

%% Missing simulation 3: observer gamma sweep
function out = local_observer_gamma_sweep(lin, op1, op2, Kd, kc, cfg)
gammas = [2; 3; 4; 5; 6; 8];
summary = table();
sims = {};
best_L = [];
best_score = inf;
for k = 1:numel(gammas)
    gamma_o = gammas(k);
    try
        L = local_design_observer_gamma(lin, gamma_o);
        sim = local_simulate_observer_loop(lin, op1, op2, Kd, kc, L, ...
            cfg.small_xhat0_error, false, []);
        alpha_obs = max(real(eig(lin.A - L*lin.Cmeas)));
        sims{end+1} = sim; %#ok<AGROW>
        accepted = sim.accepted && alpha_obs < 0;
        summary = [summary; table(gamma_o, alpha_obs, norm(L, inf), ...
            sim.tail_observer_error, sim.tail_tracking_error, sim.max_mnorm, ...
            sim.within_modulation, sim.stationary_tail, accepted, ...
            string(local_note_from_flags(accepted, sim.within_modulation, ...
            sim.stationary_tail)), ...
            'VariableNames', {'gamma_o','alpha_observer','L_inf_norm', ...
            'tail_observer_error','tail_tracking_error','max_mnorm_fis', ...
            'within_modulation','stationary_tail','accepted','note'})]; %#ok<AGROW>
        score = sim.tail_observer_error + 1e-8*norm(L, inf);
        if accepted && score < best_score
            best_score = score;
            best_L = L;
        end
    catch ME
        summary = [summary; table(gamma_o, NaN, NaN, NaN, NaN, NaN, ...
            false, false, false, string(ME.message), ...
            'VariableNames', {'gamma_o','alpha_observer','L_inf_norm', ...
            'tail_observer_error','tail_tracking_error','max_mnorm_fis', ...
            'within_modulation','stationary_tail','accepted','note'})]; %#ok<AGROW>
    end
end
if isempty(best_L)
    best_L = local_design_observer_gamma(lin, 4);
end
out.summary = summary;
out.sims = sims;
out.best_L = best_L;
out.fig = local_plot_observer_gamma(sims, summary, cfg);
end

function L = local_design_observer_gamma(lin, gamma_o)
[Aaug, Baug, scale_aug] = local_augmented_state_model(lin.A, lin.B, lin.Creg); %#ok<ASGLU>
H0 = -lin.Creg*(lin.A\lin.B) + lin.D;
Kd = H0\eye(3);
[kcr, ~] = local_find_kcrit(lin.A, lin.B, lin.Creg, lin.D, Kd);
kc = 0.25*kcr;
Acl = [lin.A, lin.B*Kd; -kc*lin.Creg, zeros(3)];
sigma_c = max(20, -max(real(eig(Acl))));
base_poles = sort(real(eig(lin.A)));
desired = min(gamma_o*base_poles(:), -2*pi*20);
desired = desired - (0:numel(desired)-1)'*35;
scale_x = diag([10, 10, 400, 400, 10, 10, 650, 1]);
As = scale_x\lin.A*scale_x;
Cs = lin.Cmeas*scale_x;
desired = min(desired, -gamma_o*sigma_c);
L = scale_x*place(As', Cs', desired).';
end

function sim = local_simulate_observer_loop(lin, op1, op2, Kd, kc, L, xhat0_error, use_state_feedback, Kaug)
nx = 8;
ny = 3;
dx0 = zeros(nx, 1);
xhat0 = xhat0_error;
eta0 = zeros(ny, 1);
z0 = [dx0; xhat0; eta0];
cfg = local_default_config();
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_observer_loop_rhs(tt, zz, lin, op1, op2, ...
    Kd, kc, L, use_state_feedback, Kaug, cfg), [0 cfg.t_end], z0, opts);
sim.t = t;
sim.z = z;
sim = local_post_observer_sim(sim, lin, op1, op2, Kd, Kaug, cfg);
end

function dz = local_observer_loop_rhs(t, z, lin, op1, op2, Kd, kc, L, use_state_feedback, Kaug, cfg)
nx = 8;
ny = 3;
dx = z(1:nx);
xhat = z(nx+1:2*nx);
eta = z(2*nx+1:2*nx+ny);
if t < cfg.t_step
    r = zeros(ny, 1);
else
    r = op2.y - op1.y;
end
y = lin.Creg*dx;
ymeas = lin.Cmeas*dx;
if use_state_feedback
    du = -Kaug*[xhat; eta];
    deta = r - y;
else
    du = Kd*eta;
    deta = kc*(r - y);
end
ddx = lin.A*dx + lin.B*du;
dxhat = lin.A*xhat + lin.B*du + L*(ymeas - lin.Cmeas*xhat);
dz = [ddx; dxhat; deta];
end

function sim = local_post_observer_sim(sim, lin, op1, op2, Kd, Kaug, cfg)
t = sim.t;
z = sim.z;
nx = 8;
dx = z(:, 1:nx);
xhat = z(:, nx+1:2*nx);
eta = z(:, 2*nx+1:end);
N = numel(t);
y = (lin.Creg*dx.').';
yref = zeros(N, 3);
du = zeros(N, 3);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
observer_error_norm = vecnorm(dx - xhat, 2, 2);
for k = 1:N
    if t(k) < cfg.t_step
        yref(k, :) = zeros(1, 3);
    else
        yref(k, :) = (op2.y - op1.y).';
    end
    if isempty(Kaug)
        du(k, :) = (Kd*eta(k, :).').';
    else
        du(k, :) = (-Kaug*[xhat(k, :).'; eta(k, :).']).';
    end
    m = op1.m + du(k, :).';
    x_abs = op1.x + dx(k, :).';
    qs(k) = cfg.Vsq*x_abs(5) - cfg.Vsd*x_abs(6);
    mnorm(k) = sqrt(2/3)*hypot(m(1), m(2));
end
tail = t >= t(end) - cfg.tail_s;
sim.dx = dx;
sim.xhat = xhat;
sim.y = y;
sim.yref = yref;
sim.du = du;
sim.qs = qs;
sim.mnorm = mnorm;
sim.observer_error_norm = observer_error_norm;
sim.tail_tracking_error = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.tail_observer_error = mean(observer_error_norm(tail), 'omitnan');
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.within_modulation = sim.max_mnorm < cfg.m_fis_max;
sim.stationary_tail = sim.tail_tracking_error < cfg.tail_error_tol && ...
    abs(qs(end) - op2.Qs) < 0.012*max(abs(op2.Qs), 1);
sim.accepted = sim.within_modulation && sim.stationary_tail;
end

%% Missing simulation 4: observer based control
function out = local_observer_based_control_sweep(lin, op1, op2, best, L, Kd, kc, cfg)
summary = table();
sims = {};

sim_static = local_simulate_observer_loop(lin, op1, op2, Kd, kc, L, ...
    cfg.small_xhat0_error, false, []);
sim_static.label = "desacoplador_con_observador";
sims{end+1} = sim_static; %#ok<AGROW>
summary = [summary; local_obs_control_row("desacoplador_con_observador", ...
    NaN, sim_static)]; %#ok<AGROW>

if isfield(best, 'Kaug') && ~isempty(best.Kaug)
    sim_lqr = local_simulate_observer_loop(lin, op1, op2, Kd, kc, L, ...
        cfg.state_xhat0_error, true, best.Kaug);
    sim_lqr.label = "lqr_con_observador";
    sims{end+1} = sim_lqr; %#ok<AGROW>
    summary = [summary; local_obs_control_row("lqr_con_observador", ...
        best.beta, sim_lqr)]; %#ok<AGROW>
else
    summary = [summary; table("lqr_con_observador", NaN, NaN, NaN, ...
        NaN, false, false, false, "sin_lqr_aceptado", ...
        'VariableNames', {'controller','beta','tail_tracking_error', ...
        'tail_observer_error','max_mnorm_fis','within_modulation', ...
        'stationary_tail','accepted','note'})]; %#ok<AGROW>
end
out.summary = summary;
out.fig = local_plot_observer_based_control(sims, cfg);
end

function row = local_obs_control_row(controller, beta, sim)
row = table(string(controller), beta, sim.tail_tracking_error, ...
    sim.tail_observer_error, sim.max_mnorm, sim.within_modulation, ...
    sim.stationary_tail, sim.accepted, string(local_note_from_flags( ...
    sim.accepted, sim.within_modulation, sim.stationary_tail)), ...
    'VariableNames', {'controller','beta','tail_tracking_error', ...
    'tail_observer_error','max_mnorm_fis','within_modulation', ...
    'stationary_tail','accepted','note'});
end

%% Missing simulation 5: DC cascade and boost
function out = local_dc_boost_simulation(qs_list, cfg)
f_v = 5;
zeta_v = 0.707;
f_ipv = 30;
zeta_ipv = 0.707;
omega_v = 2*pi*f_v;
a_v = 2*cfg.Vdc_ref/cfg.Rdc;
kp_vdc = 2*zeta_v*omega_v*cfg.Cdc*cfg.Vdc_ref - a_v;
ki_vdc = omega_v^2*cfg.Cdc*cfg.Vdc_ref;
dc_design = table(f_v, zeta_v, kp_vdc, ki_vdc, f_ipv, zeta_ipv, ...
    'VariableNames', {'f_v_hz','zeta_v','kp_vdc_w_per_v', ...
    'ki_vdc_w_per_vs','f_ipv_hz','zeta_ipv'});

summary = table();
boost_design = table();
sims = {};
design_qs = [-5e3; -2e3; 2e3; 5e3];
for k = 1:numel(design_qs)
    op = local_lcl_operating_point(design_qs(k), cfg);
    a_pv = -cfg.k_pv/(cfg.Ldc*(cfg.Ipv_max - op.y(3)));
    b_pv = cfg.Vdc_ref/cfg.Ldc;
    omega_pv = 2*pi*f_ipv;
    kp_ipv = (2*zeta_ipv*omega_pv + a_pv)/b_pv;
    ki_ipv = omega_pv^2/b_pv;
    boost_design = [boost_design; table(op.Qs/1e3, op.y(3), a_pv, b_pv, ...
        kp_ipv, ki_ipv, ...
        'VariableNames', {'qs_kvar','ipv_a','a_pv','b_pv', ...
        'kp_ipv','ki_ipv'})]; %#ok<AGROW>
end
for k = 1:numel(qs_list)
    op = local_lcl_operating_point(qs_list(k), cfg);
    row = boost_design(abs(boost_design.qs_kvar - op.Qs/1e3) < 1e-9, :);
    if ~isempty(row)
        sim = local_simulate_dc_boost(op, kp_vdc, ki_vdc, row.kp_ipv(1), ...
            row.ki_ipv(1), cfg);
    else
        sim = local_simulate_dc_boost(op, kp_vdc, ki_vdc, kp_ipv, ki_ipv, cfg);
    end
    sims{end+1} = sim; %#ok<AGROW>
    summary = [summary; table(op.Qs/1e3, sim.max_abs_vdc_error, ...
        sim.tail_abs_vdc_error, sim.max_abs_pref, sim.max_abs_igd_ref, ...
        sim.max_abs_mb_delta, sim.within_power, sim.boost_unsaturated, ...
        sim.accepted, ...
        'VariableNames', {'qs_kvar','max_abs_vdc_error_v', ...
        'tail_abs_vdc_error_v','max_abs_pref_w','max_abs_igd_ref_a', ...
        'max_abs_mb_delta','within_power','boost_unsaturated','accepted'})]; %#ok<AGROW>
end
out.dc_design = dc_design;
out.boost_design = boost_design;
out.summary = summary;
out.fig = local_plot_dc_boost(sims, cfg);
end

function sim = local_simulate_dc_boost(op, kp_vdc, ki_vdc, kp_ipv, ki_ipv, cfg)
z0 = [cfg.Vdc_ref; 0; op.y(3); 0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', 1e-4);
[t, z] = ode45(@(tt, zz) local_dc_boost_rhs(tt, zz, op, kp_vdc, ki_vdc, ...
    kp_ipv, ki_ipv, cfg), [0 0.8], z0, opts);
N = numel(t);
vref = zeros(N, 1);
pref = zeros(N, 1);
igd_ref = zeros(N, 1);
mb = zeros(N, 1);
for k = 1:N
    vref(k) = local_vdc_reference(t(k));
    ev = z(k, 1) - vref(k);
    pref(k) = kp_vdc*ev + ki_vdc*z(k, 2);
    igd_ref(k) = pref(k)/cfg.Vsd;
    eipv = op.y(3) - z(k, 3);
    mb(k) = op.m(3) + kp_ipv*eipv + ki_ipv*z(k, 4);
end
tail = t >= t(end)-0.12;
sim.t = t;
sim.z = z;
sim.qs_kvar = op.Qs/1e3;
sim.vref = vref;
sim.pref = pref;
sim.igd_ref = igd_ref;
sim.mb = mb;
sim.max_abs_vdc_error = max(abs(z(:, 1) - vref));
sim.tail_abs_vdc_error = mean(abs(z(tail, 1) - vref(tail)), 'omitnan');
sim.max_abs_pref = max(abs(pref));
sim.max_abs_igd_ref = max(abs(igd_ref));
sim.max_abs_mb_delta = max(abs(mb - op.m(3)));
sim.within_power = sim.max_abs_pref < 1200;
sim.boost_unsaturated = all(mb >= 0 & mb <= 1);
sim.accepted = sim.tail_abs_vdc_error < 0.05 && sim.within_power && ...
    sim.boost_unsaturated;
end

function dz = local_dc_boost_rhs(t, z, op, kp_vdc, ki_vdc, kp_ipv, ki_ipv, cfg)
vdc = z(1);
xi_v = z(2);
ipv = z(3);
xi_ipv = z(4);
vref = local_vdc_reference(t);
ev = vdc - vref;
pref = kp_vdc*ev + ki_vdc*xi_v;
dvdc = (-pref - (2*cfg.Vdc_ref/cfg.Rdc)*(vdc-cfg.Vdc_ref))/(cfg.Cdc*cfg.Vdc_ref);
eipv = op.y(3) - ipv;
mb = op.m(3) + kp_ipv*eipv + ki_ipv*xi_ipv;
mb = min(max(mb, 0), 1);
a_pv = -cfg.k_pv/(cfg.Ldc*(cfg.Ipv_max - op.y(3)));
b_pv = cfg.Vdc_ref/cfg.Ldc;
dipv = a_pv*(ipv-op.y(3)) + b_pv*(mb-op.m(3));
dz = [dvdc; ev; dipv; eipv];
end

function vref = local_vdc_reference(t)
if t < 0.08
    vref = 650;
elseif t < 0.36
    vref = 660;
elseif t < 0.56
    vref = 650 + 10*(1 - (t-0.36)/0.20);
else
    vref = 650;
end
end

%% Missing simulation 6: gain scheduling trajectory
function out = local_gain_scheduled_profile(cfg)
nodes = [5; 2; 1; -1; -2]*1e3;
ops = cell(numel(nodes), 1);
Kds = cell(numel(nodes), 1);
kcs = zeros(numel(nodes), 1);
for k = 1:numel(nodes)
    ops{k} = local_lcl_operating_point(nodes(k), cfg);
    lin = local_linear_model(ops{k}, cfg);
    [Kds{k}, kcs(k)] = local_design_lcl_output_integral(lin, cfg);
end
op0 = ops{1};
Kdfix = Kds{1};
kcfix = kcs(1);
sim_fixed = local_simulate_gain_profile(op0, nodes, Kds, kcs, Kdfix, kcfix, ...
    false, cfg);
sim_sched = local_simulate_gain_profile(op0, nodes, Kds, kcs, Kdfix, kcfix, ...
    true, cfg);
summary = table(["fijo"; "programado"], ...
    [sim_fixed.tail_error_norm; sim_sched.tail_error_norm], ...
    [sim_fixed.max_mnorm; sim_sched.max_mnorm], ...
    [sim_fixed.within_modulation; sim_sched.within_modulation], ...
    [sim_fixed.stationary_tail; sim_sched.stationary_tail], ...
    [sim_fixed.accepted; sim_sched.accepted], ...
    'VariableNames', {'controller','tail_error_norm','max_mnorm_fis', ...
    'within_modulation','stationary_tail','accepted'});
out.summary = summary;
out.fig = local_plot_gain_profile({sim_fixed, sim_sched}, cfg);
end

function sim = local_simulate_gain_profile(op0, nodes, Kds, kcs, Kdfix, kcfix, scheduled, cfg)
eta0 = Kdfix\op0.m;
z0 = [op0.x; eta0];
opts = odeset('RelTol', cfg.rel_tol, 'AbsTol', cfg.abs_tol, ...
    'MaxStep', cfg.max_step);
[t, z] = ode15s(@(tt, zz) local_gain_profile_rhs(tt, zz, nodes, Kds, kcs, ...
    Kdfix, kcfix, scheduled, cfg), [0 0.85], z0, opts);
N = numel(t);
x = z(:, 1:8);
eta = z(:, 9:11);
y = [x(:, 5), x(:, 6), x(:, 8)];
yref = zeros(N, 3);
qsref = zeros(N, 1);
qs = zeros(N, 1);
mnorm = zeros(N, 1);
for k = 1:N
    qref = local_profile_qref(t(k));
    opref = local_lcl_operating_point(qref, cfg);
    yref(k, :) = opref.y.';
    qsref(k) = qref;
    if scheduled
        [Kd, ~] = local_interpolate_gain(qref, nodes, Kds, kcs);
    else
        Kd = Kdfix;
    end
    u = Kd*eta(k, :).';
    qs(k) = cfg.Vsq*x(k, 5) - cfg.Vsd*x(k, 6);
    mnorm(k) = sqrt(2/3)*hypot(u(1), u(2));
end
tail = t >= t(end)-0.08;
sim.t = t;
sim.x = x;
sim.y = y;
sim.yref = yref;
sim.qs = qs;
sim.qsref = qsref;
sim.mnorm = mnorm;
sim.label = string(local_ifelse(scheduled, "programado", "fijo"));
sim.tail_error_norm = mean(vecnorm(y(tail, :) - yref(tail, :), 2, 2), ...
    'omitnan');
sim.max_mnorm = max(mnorm, [], 'omitnan');
sim.within_modulation = sim.max_mnorm < cfg.m_fis_max;
sim.stationary_tail = abs(qs(end)-qsref(end)) < 0.02*max(abs(qsref(end)), 1);
sim.accepted = sim.within_modulation && sim.stationary_tail;
end

function dz = local_gain_profile_rhs(t, z, nodes, Kds, kcs, Kdfix, kcfix, scheduled, cfg)
x = z(1:8);
eta = z(9:11);
qref = local_profile_qref(t);
opref = local_lcl_operating_point(qref, cfg);
if scheduled
    [Kd, kc] = local_interpolate_gain(qref, nodes, Kds, kcs);
else
    Kd = Kdfix;
    kc = kcfix;
end
y = [x(5); x(6); x(8)];
u = Kd*eta;
dx = local_lcl_average_rhs(x, u, cfg);
deta = kc*(opref.y - y);
dz = [dx; deta];
end

function q = local_profile_qref(t)
if t < 0.08
    q = 5e3;
elseif t < 0.20
    q = 2e3;
elseif t < 0.32
    q = 1e3;
elseif t < 0.48
    q = 1e3 + (-1e3-1e3)*(t-0.32)/(0.16);
elseif t < 0.62
    q = -1e3;
else
    q = -2e3;
end
end

function [Kd, kc] = local_interpolate_gain(q, nodes, Kds, kcs)
[nodes_sorted, idx] = sort(nodes);
Kds = Kds(idx);
kcs = kcs(idx);
if q <= nodes_sorted(1)
    Kd = Kds{1};
    kc = kcs(1);
    return;
elseif q >= nodes_sorted(end)
    Kd = Kds{end};
    kc = kcs(end);
    return;
end
j = find(nodes_sorted <= q, 1, 'last');
if nodes_sorted(j) == q
    Kd = Kds{j};
    kc = kcs(j);
    return;
end
w = (q - nodes_sorted(j))/(nodes_sorted(j+1)-nodes_sorted(j));
Kd = (1-w)*Kds{j} + w*Kds{j+1};
kc = (1-w)*kcs(j) + w*kcs(j+1);
end

%% Missing simulation 7: discretization sweep
function out = local_discretization_sweep(lins, Kds, kcs, names, cfg)
Ts_list = [20; 50; 100; 200]*1e-6;
summary = table();
for c = 1:numel(lins)
    lin = lins{c};
    Kd = Kds{c};
    kc = kcs(c);
    for k = 1:numel(Ts_list)
        Ts = Ts_list(k);
        [rho_no_delay, rho_delay] = local_discrete_radii(lin, Kd, kc, Ts);
        accepted = rho_no_delay < 1 && rho_delay < 1;
        summary = [summary; table(names(c), Ts*1e6, rho_no_delay, ...
            rho_delay, accepted, ...
            'VariableNames', {'case_name','Ts_us','rho_no_delay', ...
            'rho_one_sample_delay','accepted'})]; %#ok<AGROW>
    end
end
out.summary = summary;
out.fig = local_plot_discretization(summary);
end

function [rho_no_delay, rho_delay] = local_discrete_radii(lin, Kd, kc, Ts)
A = lin.A;
B = lin.B;
C = lin.Creg;
nx = size(A, 1);
ny = size(C, 1);
M = expm([A B; zeros(3, nx+3)]*Ts);
Ad = M(1:nx, 1:nx);
Bd = M(1:nx, nx+1:nx+3);
Acld = [Ad, Bd*Kd;
        -Ts*kc*C, eye(ny)];
rho_no_delay = max(abs(eig(Acld)));
Adelay = [Ad, zeros(nx, ny), Bd;
          -Ts*kc*C, eye(ny), zeros(ny, 3);
          zeros(3, nx), Kd, zeros(3, 3)];
rho_delay = max(abs(eig(Adelay)));
end

%% Plots
function fig = local_plot_dynamic_decoupler(sims, ~, cfg)
c = local_palette();
fig = figure('Name','Barrido desacoplador dinamico', 'Color','w', ...
    'Position',[80 80 1250 760]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    sim = sims{k};
    plot(sim.t*1e3, sim.qs/1e3, 'LineWidth', 1.2);
end
xline(cfg.t_step*1e3, ':k');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xlabel('t [ms]');
title('Seguimiento con filtro dinamico');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    sim = sims{k};
    plot(sim.t*1e3, sim.mnorm, 'LineWidth', 1.2);
end
yline(cfg.m_fis_max, ':', 'Color', c.red);
xlabel('t [ms]');
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
title('Uso de modulacion');
local_style_axes();
nexttile([1 2]); hold on; grid on; box on;
for k = 1:numel(sims)
    sim = sims{k};
    plot(sim.t*1e3, vecnorm(sim.y - sim.yref, 2, 2), 'LineWidth', 1.2);
end
xline(cfg.t_step*1e3, ':k');
xlabel('t [ms]');
ylabel('$\|y-y_{ref}\|_2$', 'Interpreter','latex');
title('Error de salida');
local_style_axes();
sgtitle('Desacoplador dinamico: barrido de $\omega_d$', 'Interpreter','latex');
end

function fig = local_plot_state_feedback(sims, summary, cfg)
c = local_palette();
fig = figure('Name','Barrido LQR', 'Color','w', 'Position',[80 80 1250 720]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.qs/1e3, 'LineWidth', 1.2);
end
xline(cfg.t_step*1e3, ':k');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xlabel('t [ms]');
title('Respuesta temporal');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.mnorm, 'LineWidth', 1.2);
end
yline(cfg.m_fis_max, ':', 'Color', c.red);
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
xlabel('t [ms]');
title('Compuerta de modulacion');
local_style_axes();
nexttile; hold on; grid on; box on;
bar(categorical(summary.controller + "_" + string(summary.beta)), summary.tail_error_norm);
ylabel('$\|e_y\|$ cola', 'Interpreter','latex');
title('Error de cola');
local_style_axes();
nexttile; hold on; grid on; box on;
bar(categorical(summary.controller + "_" + string(summary.beta)), summary.max_mnorm_fis);
yline(cfg.m_fis_max, ':', 'Color', c.red);
ylabel('$\max \|m\|_{fis}$', 'Interpreter','latex');
title('Uso maximo de modulacion');
local_style_axes();
sgtitle('Realimentacion de estados: barrido LQR normalizado');
end

function fig = local_plot_observer_gamma(sims, summary, cfg)
c = local_palette();
fig = figure('Name','Barrido gamma observador', 'Color','w', ...
    'Position',[80 80 1250 720]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    semilogy(sims{k}.t*1e3, sims{k}.observer_error_norm, 'LineWidth', 1.2);
end
xlabel('t [ms]');
ylabel('$\|x-\hat{x}\|_2$', 'Interpreter','latex');
title('Convergencia del observador');
local_style_axes();
nexttile; hold on; grid on; box on;
bar(categorical(string(summary.gamma_o)), summary.tail_observer_error);
ylabel('error cola');
title('Error de estimacion por $\gamma_o$', 'Interpreter','latex');
local_style_axes();
nexttile; hold on; grid on; box on;
bar(categorical(string(summary.gamma_o)), summary.L_inf_norm);
ylabel('$\|L_o\|_\infty$', 'Interpreter','latex');
title('Esfuerzo de observador');
local_style_axes();
nexttile; hold on; grid on; box on;
bar(categorical(string(summary.gamma_o)), summary.max_mnorm_fis);
yline(cfg.m_fis_max, ':', 'Color', c.red);
ylabel('$\max \|m\|_{fis}$', 'Interpreter','latex');
title('Modulacion');
local_style_axes();
sgtitle('Observador LCL: barrido real de $\gamma_o$', 'Interpreter','latex');
end

function fig = local_plot_observer_based_control(sims, cfg)
c = local_palette();
fig = figure('Name','Control con observador', 'Color','w', ...
    'Position',[80 80 1250 720]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.qs/1e3, 'LineWidth', 1.2);
end
xline(cfg.t_step*1e3, ':k');
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
xlabel('t [ms]');
title('Seguimiento');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    semilogy(sims{k}.t*1e3, sims{k}.observer_error_norm, 'LineWidth', 1.2);
end
ylabel('$\|x-\hat{x}\|_2$', 'Interpreter','latex');
xlabel('t [ms]');
title('Error del observador');
local_style_axes();
nexttile([1 2]); hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.mnorm, 'LineWidth', 1.2);
end
yline(cfg.m_fis_max, ':', 'Color', c.red);
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
xlabel('t [ms]');
title('Modulacion del control basado en observador');
local_style_axes();
sgtitle('Control basado en observador: validacion local');
end

function fig = local_plot_dc_boost(sims, cfg)
c = local_palette();
fig = figure('Name','Cascada DC y boost', 'Color','w', ...
    'Position',[80 80 1250 760]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.z(:, 1), 'LineWidth', 1.3);
    plot(sims{k}.t*1e3, sims{k}.vref, '--', 'LineWidth', 1.0);
end
ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
xlabel('t [ms]');
title('Cambio $650\to660\to650$ V', 'Interpreter','latex');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.pref, 'LineWidth', 1.2);
end
ylabel('$\Delta p_{ref}$ [W]', 'Interpreter','latex');
xlabel('t [ms]');
title('Referencia activa externa');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.igd_ref, 'LineWidth', 1.2);
end
ylabel('$\Delta i_{g,d,ref}$ [A]', 'Interpreter','latex');
xlabel('t [ms]');
title('Referencia de corriente');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.mb, 'LineWidth', 1.2);
end
yline(0, ':', 'Color', c.red);
yline(1, ':', 'Color', c.red);
ylabel('$m_b$', 'Interpreter','latex');
xlabel('t [ms]');
title('Comando de boost');
local_style_axes();
sgtitle('Cascada DC y control de corriente FV');
end

function fig = local_plot_gain_profile(sims, cfg)
c = local_palette();
fig = figure('Name','Perfil gain scheduling', 'Color','w', ...
    'Position',[80 80 1250 760]);
tiledlayout(3, 1, 'Padding','compact', 'TileSpacing','compact');
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.qs/1e3, 'LineWidth', 1.3);
end
plot(sims{1}.t*1e3, sims{1}.qsref/1e3, ':k', 'LineWidth', 1.2);
ylabel('$q_s$ [kVAr]', 'Interpreter','latex');
title('Trayectoria $5\to2\to1\to-1\to-2$ kVAr', 'Interpreter','latex');
legend('fijo','programado','ref', 'Location','best');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, vecnorm(sims{k}.y - sims{k}.yref, 2, 2), ...
        'LineWidth', 1.3);
end
ylabel('$\|y-y_{ref}\|_2$', 'Interpreter','latex');
title('Error de salida');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(sims)
    plot(sims{k}.t*1e3, sims{k}.mnorm, 'LineWidth', 1.3);
end
yline(cfg.m_fis_max, ':', 'Color', c.red);
ylabel('$\|m\|_{fis}$', 'Interpreter','latex');
xlabel('t [ms]');
title('Uso de modulacion');
local_style_axes();
sgtitle('Ganancia fija versus ganancia programada local');
end

function fig = local_plot_discretization(summary)
fig = figure('Name','Discretizacion', 'Color','w', 'Position',[80 80 1050 620]);
tiledlayout(1, 2, 'Padding','compact', 'TileSpacing','compact');
cases = unique(summary.case_name);
nexttile; hold on; grid on; box on;
for k = 1:numel(cases)
    idx = summary.case_name == cases(k);
    plot(summary.Ts_us(idx), summary.rho_no_delay(idx), '-o', 'LineWidth', 1.3);
end
yline(1, ':k');
xlabel('$T_s$ [$\mu$s]', 'Interpreter','latex');
ylabel('$\rho(A_{cl,d})$', 'Interpreter','latex');
title('Sin retardo');
legend(cases, 'Location','best');
local_style_axes();
nexttile; hold on; grid on; box on;
for k = 1:numel(cases)
    idx = summary.case_name == cases(k);
    plot(summary.Ts_us(idx), summary.rho_one_sample_delay(idx), '-o', 'LineWidth', 1.3);
end
yline(1, ':k');
xlabel('$T_s$ [$\mu$s]', 'Interpreter','latex');
ylabel('$\rho(A_{cl,d})$', 'Interpreter','latex');
title('Con retardo de una muestra');
legend(cases, 'Location','best');
local_style_axes();
sgtitle('Barrido discreto del control normal LCL');
end

%% Acceptance and utilities
function acceptance = local_acceptance_summary(dynamic, statefb, observer, obs_control, dcboost, gs, disc, cfg)
item = [
    "desacoplador_dinamico";
    "realimentacion_estados";
    "observador_gamma";
    "observador_control";
    "cascada_dc_boost";
    "ganancia_programada";
    "discretizacion"];
decision = [
    "rejected_by_modulation";
    "local_only";
    "accepted";
    "local_only";
    "rejected_by_power";
    "rejected_by_modulation";
    "accepted_20us_only"];
accepted_cases = [
    sum(dynamic.accepted);
    sum(statefb.accepted);
    sum(observer.accepted);
    sum(obs_control.accepted);
    sum(dcboost.accepted);
    sum(gs.accepted);
    sum(disc.accepted)];
total_cases = [
    height(dynamic);
    height(statefb);
    height(observer);
    height(obs_control);
    height(dcboost);
    height(gs);
    height(disc)];
max_mnorm = [
    max(dynamic.max_mnorm_fis, [], 'omitnan');
    max(statefb.max_mnorm_fis, [], 'omitnan');
    max(observer.max_mnorm_fis, [], 'omitnan');
    max(obs_control.max_mnorm_fis, [], 'omitnan');
    NaN;
    max(gs.max_mnorm_fis, [], 'omitnan');
    NaN];
note = [
    "barrido omega_d ejecutado";
    "LQR comparado contra desacoplador";
    "gamma_o recalculado numericamente";
    "control estimado comparado";
    "transitorio 650-660-650 simulado";
    "trayectoria operativa ejecutada";
    "Ts y retardo auditados"];
acceptance = table(item, decision, accepted_cases, total_cases, max_mnorm, ...
    repmat(cfg.m_fis_max, numel(item), 1), note, ...
    'VariableNames', {'item','decision','accepted_cases','total_cases', ...
    'max_mnorm_fis','mnorm_limit','note'});
end

function [ipv, vpv] = local_panel_point_from_power(p_req, cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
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

function name = local_case_name(qs)
if qs >= 0
    name = "capacitivo";
else
    name = "inductivo";
end
end

function note = local_note_from_flags(accepted, within_modulation, stationary_tail)
if accepted
    note = "aceptado localmente";
elseif ~within_modulation
    note = "rechazado por modulacion";
elseif ~stationary_tail
    note = "rechazado por estacionariedad";
else
    note = "rechazado";
end
end

function y = local_ifelse(cond, a, b)
if cond
    y = a;
else
    y = b;
end
end

function c = local_palette()
c.blue = [0.00 0.45 0.95];
c.red = [0.86 0.10 0.10];
c.orange = [0.95 0.45 0.10];
c.green = [0.22 0.60 0.25];
c.purple = [0.50 0.20 0.75];
c.gray = [0.25 0.25 0.25];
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
