function pll_out = lcda_pll_rpll_discrete(t, vabc, cfg)
% LCDA_PLL_RPLL_DISCRETE
% RPLL discreto acoplable al convertidor mediante pll_out.
%
% Estructura basada en el banco Avance SIMU: error normalizado en SRF, filtro
% pasa-bajos/pasa-altos para robustecer el error y PI discreto trapezoidal.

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
rpll = struct('e_lp', 0.0);

for k = 1:n
    [alpha, beta] = local_clarke_sample(vabc(k, :));
    [vd, vq_k] = local_park(alpha, beta, theta);
    vmag = max(hypot(vd, vq_k), 1e-6);
    e = vq_k / vmag;
    rpll.e_lp = rpll.e_lp + par.Ts_pll*par.rpll_lp_bw*(e - rpll.e_lp);
    e_hp = e - rpll.e_lp;
    w_base = local_clamp(par.w_nom + par.rpll_hp_gain*e_hp, ...
        par.w_min, par.w_max);
    [pll, omega] = local_pll_core_update(pll, e, par.Ts_pll, w_base, par);

    theta_hat(k) = theta;
    omega_hat(k) = omega;
    e_raw(k) = e;
    e_proc(k) = e;
    vq(k) = vq_k;
    theta = theta + par.Ts_pll*omega;
end

pll_out = local_pack_pll_out(t, theta_hat, omega_hat, e_raw, e_proc, vq, ...
    'RPLL', 'rpll_discrete', par);
end

function par = local_default_par(cfg)
par.Ts_pll = local_field(cfg, 'Ts_pll', 20e-6);
par.w_nom = local_field(cfg, 'omega_nom', 2*pi*50);
par.w_min = local_field(cfg, 'w_min', 2*pi*35);
par.w_max = local_field(cfg, 'w_max', 2*pi*65);
par.Kp_pll = local_field(cfg, 'Kp_pll', 120);
par.Ki_pll = local_field(cfg, 'Ki_pll', 4500);
par.rpll_lp_bw = local_field(cfg, 'rpll_lp_bw', 2*pi*25);
par.rpll_hp_gain = local_field(cfg, 'rpll_hp_gain', 2*pi*4);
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
    'note', 'RPLL discreto con PI trapezoidal y Ts_pll explicito.');
end
