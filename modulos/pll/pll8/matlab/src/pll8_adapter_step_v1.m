function [state,output] = pll8_adapter_step_v1(state,vabc,Ts_applied_s)
%PLL8_ADAPTER_STEP_V1 Execute one sample using physical applied time.

arguments
    state (1,1) struct
    vabc (1,3) double {mustBeFinite}
    Ts_applied_s (1,1) double {mustBePositive,mustBeFinite}
end

switch string(state.kind)
    case "fixed"
        state.kernel.Ts = single(Ts_applied_s);
        [state.kernel,raw] = pll8_fixed_step_v1(state.kernel,vabc);
        Ts_next = Ts_applied_s;
        saturated = false;
    case "vspf"
        [state.kernel,raw] = vspf_step(vabc,Ts_applied_s,state.kernel,state.cfg);
        Ts_next = double(raw.Ts_next);
        saturated = logical(raw.Ts_saturated);
    case "vsp_msdft"
        [state.kernel,raw] = vsp_msdft_step(vabc,Ts_applied_s,state.kernel);
        Ts_next = double(raw.Ts_next);
        saturated = logical(raw.Ts_saturated);
    otherwise
        error("PLL8:UnknownAdapterKind","Unknown adapter kind %s",string(state.kind));
end

output = struct( ...
    "theta_hat_rad",double(raw.theta_hat), ...
    "omega_hat_rad_s",double(raw.omega_hat), ...
    "f_hat_hz",double(raw.f_hat), ...
    "vq_internal",double(raw.vq), ...
    "valid",logical(raw.valid), ...
    "lock_internal",logical(raw.lock), ...
    "Ts_applied_s",Ts_applied_s, ...
    "Ts_next_s",Ts_next, ...
    "Ts_saturated",saturated);
end
