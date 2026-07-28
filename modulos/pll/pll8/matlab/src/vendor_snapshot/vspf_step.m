function [state, output] = vspf_step(vabc, Ts_applied, state, cfg)
%VSPF_STEP Paso discreto del VSPF-PLL con periodo fisico variable.
% Entrada: vabc(t[k]) y periodo que condujo a la muestra actual.
% Salida: Ts_next ordenado para el siguiente intervalo.

va = vabc(1); vb = vabc(2); vc = vabc(3);
alpha = (2/3)*(va - 0.5*vb - 0.5*vc);
beta = (sqrt(3)/3)*(vb-vc);
mag = hypot(alpha,beta);

s = sin(state.theta);
c = cos(state.theta);
vq = -s*alpha + c*beta;
e = -vq; % e = sin(theta_hat)*alpha-cos(theta_hat)*beta

old = state.sgt_hist(state.sgt_index);
state.sgt_hist(state.sgt_index) = e;
state.sgt_index = state.sgt_index + 1;
if state.sgt_index > cfg.Nsgt
    state.sgt_index = 1;
end
state.sgt_y = state.sgt_y + e - old;
state.sgt_count = min(state.sgt_count+1,cfg.Nsgt);
valid = (state.sgt_count >= cfg.Nsgt) && (mag >= cfg.mag_valid_min);

Ts_unsat = state.Ts_cmd;
if valid
    delta = cfg.K*(state.sgt_y - 2*cfg.a*state.y1 + cfg.a^2*state.y2);
    Ts_unsat = state.Ts_cmd + delta;
end

Ts_limited = min(max(Ts_unsat,cfg.Ts_min),cfg.Ts_max);
if cfg.timer_quantum_s > 0
    Ts_next = round(Ts_limited/cfg.timer_quantum_s)*cfg.timer_quantum_s;
    Ts_next = min(max(Ts_next,cfg.Ts_min),cfg.Ts_max);
else
    Ts_next = Ts_limited;
end
sat = abs(Ts_next-Ts_unsat) > max(1e-15,eps(Ts_next));

% Antiwindup documentado: el estado del periodo sigue el valor aplicable.
state.Ts_cmd = Ts_next;
state.y2 = state.y1;
state.y1 = state.sgt_y;
state.saturation_count = state.saturation_count + uint32(sat);
state.update_count = state.update_count + uint32(1);
state.sample_count = state.sample_count + uint32(1);

theta_now = state.theta;
state.theta = wrap_pi(state.theta + 2*pi/cfg.Npll);

output.theta_hat = theta_now;
output.omega_hat = 2*pi/(cfg.Npll*Ts_applied);
output.f_hat = 1/(cfg.Npll*Ts_applied);
output.vq = vq;
output.lock = valid && abs(state.sgt_y/cfg.Nsgt) <= sin(cfg.lock_phase_rad) && ~sat;
output.valid = valid;
output.Ts_next = Ts_next;
output.Ts_saturated = sat;
output.alpha = alpha;
output.beta = beta;
output.sgt = state.sgt_y;
output.magnitude = mag;
end

function y = wrap_pi(x)
y = mod(x+pi,2*pi)-pi;
end
