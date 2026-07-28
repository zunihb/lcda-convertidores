function [state, output] = vsp_msdft_step(vabc, Ts_applied, state)
%VSP_MSDFT_STEP One nonuniformly sampled update of VSP-mSDFT-3ph.
%   Contract: sample vabc(t[k]) and Ts_applied[k] are known at entry;
%   output.Ts_next commands the interval ending at t[k+1].

cfg = state.cfg;
T = cfg.precision;
vabc = cast(reshape(vabc,1,3),T);
Ts_applied = cast(Ts_applied,T);

idx = double(state.write_index);
old = state.window(idx,:);
state.window(idx,:) = vabc;
delta = vabc - old;

lut_idx = double(state.ref_index) + 1;
w = state.twiddle(lut_idx);
scale = cast(2/cfg.N,T);
state.Xabc = state.Xabc + scale .* w .* delta; % TIM 2016, eq. (2), k=1

% TIM 2016, eq. (7), positive sequence row [1 a a^2]/3.
Xplus = (state.Xabc(1) + state.a*state.Xabc(2) + ...
         state.a2*state.Xabc(3)) / cast(3,T);
mag_plus = abs(Xplus);

state.sample_count = state.sample_count + uint64(1);
valid = state.sample_count >= uint64(cfg.N);
normalization_ok = mag_plus >= cast(cfg.normalization_floor_pu,T);
if valid && normalization_ok
    Xplus_norm = Xplus / mag_plus;
    phase_error = imag(Xplus_norm);
else
    Xplus_norm = complex(cast(1,T),cast(0,T));
    phase_error = cast(0,T);
end

% Paper-faithful type-I architecture, but inferred numerical gain because
% the 2016 article does not disclose its proportional coefficient.
Ts_unsat = cast(cfg.Ts_nom_s,T);
if cfg.enable_vsp && valid && normalization_ok
    Ts_unsat = cast(cfg.Ts_nom_s,T) * ...
        (cast(1,T) - cast(cfg.kp_pu,T)*phase_error);
end
Ts_next = min(max(Ts_unsat,cast(cfg.Ts_min_s,T)),cast(cfg.Ts_max_s,T));
Ts_saturated = Ts_next ~= Ts_unsat;
if Ts_saturated
    state.timer_saturation_count = state.timer_saturation_count + uint64(1);
end
if Ts_next ~= state.Ts_command_s
    state.timer_update_count = state.timer_update_count + uint64(1);
end
state.Ts_command_s = Ts_next;
state.last_phase_error = phase_error;

% Equation (3): input phase equals reference phase plus coefficient phase.
phi_ref = cast(cfg.initial_phase_rad,T) + ...
          cast(2*pi/cfg.N,T)*cast(state.ref_index,T);
theta_hat = wrap_pi(phi_ref + cast(angle(Xplus),T));
f_hat = cast(1,T) / (cast(cfg.N,T)*Ts_applied);
omega_hat = cast(2*pi,T)*f_hat;
lock = valid && normalization_ok && ...
       abs(phase_error) <= cast(cfg.lock_phase_error_rad,T) && ...
       f_hat >= cast(cfg.f_min_hz,T) && f_hat <= cast(cfg.f_max_hz,T);

output.theta_hat = theta_hat;
output.omega_hat = omega_hat;
output.f_hat = f_hat;
output.vq = phase_error; % normalized VSP phase detector, not Park v_q
output.lock = logical(lock);
output.valid = logical(valid && normalization_ok);
output.Ts_next = Ts_next;
output.Ts_saturated = logical(Ts_saturated);
output.Xplus = Xplus;
output.Xplus_norm = Xplus_norm;
output.positive_sequence_pu = mag_plus;

state.write_index = uint32(mod(idx,cfg.N) + 1);
state.ref_index = uint32(mod(double(state.ref_index)+1,cfg.N));
end

function y = wrap_pi(x)
y = mod(x + cast(pi,'like',x),cast(2*pi,'like',x)) - cast(pi,'like',x);
end
