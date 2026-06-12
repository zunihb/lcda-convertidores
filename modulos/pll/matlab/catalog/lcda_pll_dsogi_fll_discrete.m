function pll_out = lcda_pll_dsogi_fll_discrete(t, vabc, cfg)
% LCDA_PLL_DSOGI_FLL_DISCRETE
% DSOGI-FLL discreto acoplable al convertidor mediante pll_out.
%
% Estructura basada en el banco Avance SIMU: SOGI por alpha/beta, secuencia
% positiva, FLL interno y PI discreto trapezoidal.

arguments
    t (:,1) double
    vabc (:,3) double
    cfg struct = struct()
end

par = local_default_par(cfg);
local_assert_sample_time(t, par.Ts_pll);

n = numel(t);
theta_hat = zeros(n, 1);
omega_hat = zeros(n, 1);
e_raw = zeros(n, 1);
e_proc = zeros(n, 1);
vq = zeros(n, 1);

theta = local_initial_theta(vabc(1, :));
pll = struct('e_prev', 0.0, 'u_prev_pi', 0.0);
dsogi = struct( ...
    'alpha', struct('x1', 0.0, 'x2', 0.0), ...
    'beta', struct('x1', 0.0, 'x2', 0.0), ...
    'w_res', par.w_nom);

for k = 1:n
    [alpha, beta] = local_clarke_sample(vabc(k, :));
    wres = local_clamp(dsogi.w_res, par.w_min, par.w_max);
    [dsogi.alpha, alpha_p, qalpha_p, eps_alpha] = ...
        local_sogi_step(dsogi.alpha, alpha, wres, par.k_sogi, par.Ts_pll);
    [dsogi.beta, beta_p, qbeta_p, eps_beta] = ...
        local_sogi_step(dsogi.beta, beta, wres, par.k_sogi, par.Ts_pll);
    alpha_pos = 0.5*(alpha_p - qbeta_p);
    beta_pos = 0.5*(qalpha_p + beta_p);

    [vd, vq_k] = local_park(alpha_pos, beta_pos, theta);
    vmag = max(hypot(vd, vq_k), 1e-6);
    e = vq_k / vmag;

    eps_f = qalpha_p*eps_alpha + qbeta_p*eps_beta;
    dsogi.w_res = local_clamp(wres - par.Ts_pll*par.gamma_fll*eps_f, ...
        par.w_min, par.w_max);

    [pll, omega] = local_pll_core_update(pll, e, par.Ts_pll, ...
        dsogi.w_res, par);

    theta_hat(k) = theta;
    omega_hat(k) = omega;
    e_raw(k) = e;
    e_proc(k) = e;
    vq(k) = vq_k;
    theta = theta + par.Ts_pll*omega;
end

pll_out = local_pack_pll_out(t, theta_hat, omega_hat, e_raw, e_proc, vq, ...
    'DSOGI-FLL', 'dsogi_fll_discrete', par);
end

function par = local_default_par(cfg)
par.Ts_pll = local_field(cfg, 'Ts_pll', 20e-6);
par.w_nom = local_field(cfg, 'omega_nom', 2*pi*50);
par.w_min = local_field(cfg, 'w_min', 2*pi*35);
par.w_max = local_field(cfg, 'w_max', 2*pi*65);
par.Kp_pll = local_field(cfg, 'Kp_pll', 90);
par.Ki_pll = local_field(cfg, 'Ki_pll', 3200);
par.k_sogi = local_field(cfg, 'k_sogi', sqrt(2));
par.gamma_fll = local_field(cfg, 'gamma_fll', 3e-5);
end

function value = local_field(s, name, default_value)
if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
    value = s.(name);
else
    value = default_value;
end
end

function local_assert_sample_time(t, Ts)
dt = median(diff(t));
if abs(dt - Ts) > max(1e-12, 1e-6*Ts)
    error('La traza debe estar muestreada con Ts_pll = %.9g s.', Ts);
end
end

function theta0 = local_initial_theta(vrow)
[alpha, beta] = local_clarke_sample(vrow);
theta0 = atan2(alpha, -beta);
end

function [alpha, beta] = local_clarke_sample(vrow)
va = vrow(1);
vb = vrow(2);
vc = vrow(3);
alpha = (2/3)*(va - 0.5*vb - 0.5*vc);
beta = (2/3)*(sqrt(3)/2)*(vb - vc);
end

function [d, q] = local_park(alpha, beta, theta)
d = alpha*sin(theta) - beta*cos(theta);
q = alpha*cos(theta) + beta*sin(theta);
end

function [branch, vprime, qv, eps_v] = local_sogi_step(branch, vin, wres, k_sogi, Ts)
dx1 = -k_sogi*wres*branch.x1 - (wres^2)*branch.x2 + ...
    k_sogi*wres*vin;
dx2 = branch.x1;
branch.x1 = branch.x1 + Ts*dx1;
branch.x2 = branch.x2 + Ts*dx2;
vprime = branch.x1;
qv = wres*branch.x2;
eps_v = vin - vprime;
end

function [pll, omega_hat] = local_pll_core_update(pll, e, Ts, w_base, par)
b0 = par.Kp_pll + 0.5*par.Ki_pll*Ts;
b1 = -par.Kp_pll + 0.5*par.Ki_pll*Ts;
u_pi = pll.u_prev_pi + b0*e + b1*pll.e_prev;
u_pi = local_clamp(u_pi, par.w_min - w_base, par.w_max - w_base);
omega_hat = local_clamp(w_base + u_pi, par.w_min, par.w_max);
pll.e_prev = e;
pll.u_prev_pi = u_pi;
end

function y = local_clamp(x, xmin, xmax)
y = min(max(x, xmin), xmax);
end

function pll_out = local_pack_pll_out(t, theta_hat, omega_hat, e_raw, e_proc, vq, name, family, par)
pll_out = struct();
pll_out.t = t(:);
pll_out.theta_hat = unwrap(theta_hat(:));
pll_out.omega_hat = omega_hat(:);
pll_out.fhat_hz = omega_hat(:)/(2*pi);
pll_out.e_raw = e_raw(:);
pll_out.e_proc = e_proc(:);
pll_out.vq = vq(:);
pll_out.Ts_pll = par.Ts_pll;
pll_out.meta = struct( ...
    'pll_name', name, ...
    'pll_family', family, ...
    'Ts_pll', par.Ts_pll, ...
    'error_sign', 'reference_minus_estimated_in_metrics', ...
    'note', 'DSOGI-FLL discreto con PI trapezoidal y Ts_pll explicito.');
end
