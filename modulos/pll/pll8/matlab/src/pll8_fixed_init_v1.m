function state = pll8_fixed_init_v1(algorithm_id,Ts_s,parameters,initial_theta_rad)
%PLL8_FIXED_INIT_V1 Initialize the six fixed-period audited PLL kernels.

arguments
    algorithm_id (1,1) double {mustBeInteger,mustBeInRange(algorithm_id,0,5)}
    Ts_s (1,1) double {mustBePositive,mustBeFinite}
    parameters (1,1) struct
    initial_theta_rad (1,1) double {mustBeFinite} = 0
end

state.id = algorithm_id;
state.Ts = single(Ts_s);
state.params = parameters;
state.kp = single(parameters.kp);
state.ki = single(parameters.ki);
state.canonical = true;
state.wn = single(2*pi*parameters.f_nom_hz);
state.wmin = single(2*pi*parameters.f_min_hz);
state.wmax = single(2*pi*parameters.f_max_hz);
state.delay = uint16(0);
state.theta = single(local_wrap(initial_theta_rad));
state.c = single(cos(state.theta));
state.s = single(sin(state.theta));
state.n = uint32(0);
state.e_prev = single(0);
state.u_prev = single(0);
state.theta_hist = repmat(state.theta,16,1);
state.omega = state.wn;
state.lp_dn = single(0);
state.lp_qn = single(0);
state.lp_dp = single(0);
state.lp_qp = single(0);
state.ddw = state.wn;
state.pa_prev = single(0);
state.pb_prev = single(0);
state.dd_in_dp = single(0);
state.dd_in_qp = single(0);
state.dd_in_dn = single(0);
state.dd_in_qn = single(0);
state.dd_wprev = state.wn;
state.sa = [single(0),single(0),single(0)];
state.sb = [single(0),single(0),single(0)];
state.sogi_w = state.wn;
state.rlp = single(0);
state.ff_x1 = zeros(3,1,"single");
state.ff_x2 = zeros(3,1,"single");
state.ff_up = zeros(3,1,"single");
state.ff_w = repmat(state.wn,3,1);
state.ff_prev = state.wn;
state.ff_theta = state.theta;
state.rc = zeros(1112,1,"single");
state.rc_max = uint16(1112);
state.rc_len = local_cycle_length(state.wn,state.Ts,state.rc_max);
state.rc_idx = uint16(1);
state.rc_u = single(0);
end

function n = local_cycle_length(omega,Ts,nmax)
n = uint16(fix(single(2*pi)/(omega*Ts)+single(0.5)));
n = max(uint16(8),min(nmax,n));
end

function y = local_wrap(x)
y = mod(x+pi,2*pi)-pi;
end
