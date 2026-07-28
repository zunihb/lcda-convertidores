function [state,output] = pll8_fixed_step_v1(state,vabc)
%PLL8_FIXED_STEP_V1 One C-parity step for fixed-period PLL ids 0--5.
% Parameter values are supplied by state.params; no benchmark-dependent
% tuning or candidate normalization is performed in this kernel.

arguments
    state (1,1) struct
    vabc (1,3) double {mustBeFinite}
end

va = single(vabc(1));
vb = single(vabc(2));
vc = single(vabc(3));
[alpha,beta] = local_clarke(va,vb,vc);

switch state.id
    case 0
        [d,q] = local_park(alpha,beta,state);
        error_pu = local_normalized_error(d,q);
        [state,omega] = local_core(state,error_pu,state.wn,single(0));
    case 1
        [d,q] = local_park(alpha,beta,state);
        error_pu = local_normalized_error(d,q);
        bandwidth = single(2*pi*state.params.rpll_lpf_hz);
        state.rlp = state.rlp+state.Ts*bandwidth*(error_pu-state.rlp);
        hp_gain = single(2*pi*state.params.rpll_hp_gain_hz_per_pu);
        omega_base = local_clamp(state.wn+hp_gain*(error_pu-state.rlp),state.wmin,state.wmax);
        [state,omega] = local_core(state,error_pu,omega_base,single(0));
    case 2
        [state,~,q,error_pu,omega] = local_ddsrf_step(state,alpha,beta);
    case 3
        omega_sogi = local_clamp(state.sogi_w,state.wmin,state.wmax);
        [state.sa,alpha_p,alpha_q,error_alpha] = local_sogi(state.sa,alpha,omega_sogi,state);
        [state.sb,beta_p,beta_q,error_beta] = local_sogi(state.sb,beta,omega_sogi,state);
        [positive_alpha,positive_beta] = local_positive_sequence(alpha_p,alpha_q,beta_p,beta_q);
        [d,q] = local_park(positive_alpha,positive_beta,state);
        error_pu = local_normalized_error(d,q);
        adaptation = (alpha_q*error_alpha+beta_q*error_beta)/max(alpha*alpha+beta*beta,single(1e-6));
        gamma = single(state.params.dsogi_gamma);
        state.sogi_w = local_clamp(omega_sogi-state.Ts*gamma*adaptation,state.wmin,state.wmax);
        [state,omega] = local_core(state,error_pu,state.sogi_w,single(0));
    case 4
        [state,omega_base] = local_ff_step(state,va,vb,vc);
        [state.sa,alpha_p,alpha_q,~] = local_sogi(state.sa,alpha,state.wn,state);
        [state.sb,beta_p,beta_q,~] = local_sogi(state.sb,beta,state.wn,state);
        [positive_alpha,positive_beta] = local_positive_sequence(alpha_p,alpha_q,beta_p,beta_q);
        [d,q] = local_park(positive_alpha,positive_beta,state);
        error_pu = local_normalized_error(d,q);
        [state,omega] = local_core(state,error_pu,omega_base,single(0));
    case 5
        state.sogi_w = local_clamp(state.omega,state.wmin,state.wmax);
        omega_sogi = state.sogi_w;
        [state.sa,alpha_p,alpha_q,~] = local_sogi(state.sa,alpha,omega_sogi,state);
        [state.sb,beta_p,beta_q,~] = local_sogi(state.sb,beta,omega_sogi,state);
        [positive_alpha,positive_beta] = local_positive_sequence(alpha_p,alpha_q,beta_p,beta_q);
        [d,q] = local_park(positive_alpha,positive_beta,state);
        error_pu = local_normalized_error(d,q);
        state.rc_len = local_cycle_length(omega_sogi,state.Ts,state.rc_max);
        delayed_index = double(state.rc_idx)-double(state.rc_len);
        if delayed_index < 1
            delayed_index = delayed_index+double(state.rc_max);
        end
        delayed_error = state.rc(delayed_index);
        state.rc_u = single(state.params.q_rc)*state.rc_u+single(state.params.k_rc)*delayed_error;
        state.rc_u = local_clamp(state.rc_u,-single(4*pi),single(4*pi));
        state.rc(state.rc_idx) = error_pu;
        state.rc_idx = state.rc_idx+1;
        if state.rc_idx > state.rc_max
            state.rc_idx = uint16(1);
        end
        [state,omega] = local_core(state,error_pu,state.wn,state.rc_u);
    otherwise
        error("PLL8:UnsupportedFixedAlgorithm","Fixed algorithm id must be in [0,5].");
end

[state,output] = local_output_step(state,omega,q,error_pu);
end

function [state,d,q,error_pu,omega] = local_ddsrf_step(state,alpha,beta)
[c,s] = local_nco(state);
d_pos = c*alpha+s*beta;
q_pos = -s*alpha+c*beta;
d_neg = c*alpha-s*beta;
q_neg = s*alpha+c*beta;
c2 = c*c-s*s;
s2 = single(2)*s*c;
bandwidth = single(2*pi*state.params.ddsrf_decouple_lpf_hz);
if state.n == 0
    state.lp_dp = d_pos;
    state.lp_qp = q_pos;
    state.lp_dn = single(0);
    state.lp_qn = single(0);
    state.dd_in_dp = d_pos;
    state.dd_in_qp = q_pos;
    state.dd_in_dn = single(0);
    state.dd_in_qn = single(0);
    state.dd_wprev = state.wn;
end
d_pos_dec = d_pos-(state.lp_dn*c2+state.lp_qn*s2);
q_pos_dec = q_pos-(-state.lp_dn*s2+state.lp_qn*c2);
d_neg_dec = d_neg-(state.lp_dp*c2-state.lp_qp*s2);
q_neg_dec = q_neg-(state.lp_dp*s2+state.lp_qp*c2);
a = (single(1)-single(.5)*bandwidth*state.Ts)/(single(1)+single(.5)*bandwidth*state.Ts);
b = (single(.5)*bandwidth*state.Ts)/(single(1)+single(.5)*bandwidth*state.Ts);
state.lp_dp = a*state.lp_dp+b*(d_pos_dec+state.dd_in_dp);
state.lp_qp = a*state.lp_qp+b*(q_pos_dec+state.dd_in_qp);
state.lp_dn = a*state.lp_dn+b*(d_neg_dec+state.dd_in_dn);
state.lp_qn = a*state.lp_qn+b*(q_neg_dec+state.dd_in_qn);
state.dd_in_dp = d_pos_dec;
state.dd_in_qp = q_pos_dec;
state.dd_in_dn = d_neg_dec;
state.dd_in_qn = q_neg_dec;
positive_alpha = c*d_pos_dec-s*q_pos_dec;
positive_beta = s*d_pos_dec+c*q_pos_dec;
dot_product = state.pa_prev*positive_alpha+state.pb_prev*positive_beta;
cross_product = state.pa_prev*positive_beta-state.pb_prev*positive_alpha;
if abs(dot_product) > single(1e-6)
    frequency_instantaneous = local_clamp(atan2(cross_product,dot_product)/state.Ts,state.wmin,state.wmax);
else
    frequency_instantaneous = state.ddw;
end
state.pa_prev = positive_alpha;
state.pb_prev = positive_beta;
smoothing = single(2*pi*state.params.ddsrf_fll_smoothing_hz);
fa = (single(1)-single(.5)*smoothing*state.Ts)/(single(1)+single(.5)*smoothing*state.Ts);
fb = (single(.5)*smoothing*state.Ts)/(single(1)+single(.5)*smoothing*state.Ts);
state.ddw = fa*state.ddw+fb*(frequency_instantaneous+state.dd_wprev);
state.dd_wprev = frequency_instantaneous;
state.ddw = local_clamp(state.ddw,state.wmin,state.wmax);
d = d_pos_dec;
q = q_pos_dec;
error_pu = local_normalized_error(d,q);
[state,omega] = local_core(state,error_pu,state.ddw,single(0));
end

function [state,omega] = local_ff_step(state,va,vb,vc)
norm_squared = va*va+vb*vb+vc*vc;
if norm_squared < single(1)
    norm_squared = single(1);
end
scale = single(1.2247448714)/sqrt(norm_squared);
u = [scale*va;scale*vb;scale*vc];
for channel = 1:3
    [state.ff_x1(channel),state.ff_x2(channel),state.ff_up(channel),state.ff_w(channel)] = ...
        local_ff_channel(u(channel),state.ff_x1(channel),state.ff_x2(channel), ...
        state.ff_up(channel),state.ff_w(channel),state);
end
omega = sum(state.ff_w)/single(3);
state.ff_theta = local_wrap(state.ff_theta+single(.5)*state.Ts*(omega+state.ff_prev));
state.ff_prev = omega;
end

function [x1,x2,u_previous,omega] = local_ff_channel(u,x1,x2,u_previous,omega,state)
omega = local_clamp(omega,state.wmin,state.wmax);
a = single(.5)*state.Ts;
zeta = single(state.params.zeta_ff);
gamma = single(state.params.gamma_ff);
m12 = -a;
m21 = a*omega*omega;
m22 = single(1)+a*single(2)*zeta*omega;
n12 = a;
n21 = -a*omega*omega;
n22 = single(1)-a*single(2)*zeta*omega;
r1 = x1+n12*x2;
r2 = n21*x1+n22*x2+a*(single(2)*zeta*omega)*(u+u_previous);
determinant = m22-m12*m21;
if abs(determinant) < single(1e-12)
    next_x1 = x1+state.Ts*x2;
    next_x2 = x2+state.Ts*(-omega*omega*x1-single(2)*zeta*omega*x2+single(2)*zeta*omega*u);
else
    next_x1 = (r1*m22-m12*r2)/determinant;
    next_x2 = (r2-m21*r1)/determinant;
end
omega = local_clamp(omega-state.Ts*gamma*single(sign(next_x1))*(u-next_x2),state.wmin,state.wmax);
x1 = next_x1;
x2 = next_x2;
u_previous = u;
end

function [branch,positive,quadrature,error_value] = local_sogi(branch,u,omega,state)
x1 = branch(1);
x2 = branch(2);
u_previous = branch(3);
k = single(state.params.k_sogi);
a = single(.5)*state.Ts;
a11 = -k*omega;
a12 = -omega*omega;
a21 = single(1);
b1 = k*omega;
m11 = single(1)-a*a11;
m12 = -a*a12;
m21 = -a*a21;
n11 = single(1)+a*a11;
n12 = a*a12;
n21 = a*a21;
r1 = n11*x1+n12*x2+a*b1*(u+u_previous);
r2 = n21*x1+x2;
determinant = m11-m12*m21;
next_x1 = (r1-m12*r2)/determinant;
next_x2 = (-m21*r1+m11*r2)/determinant;
branch = [next_x1,next_x2,u];
positive = next_x1;
quadrature = omega*next_x2;
error_value = u-positive;
end

function [state,omega] = local_core(state,error_pu,omega_base,auxiliary)
b0 = state.kp+single(.5)*state.ki*state.Ts;
b1 = -state.kp+single(.5)*state.ki*state.Ts;
unclamped = state.u_prev+b0*error_pu+b1*state.e_prev;
correction = local_clamp(unclamped+auxiliary,state.wmin-omega_base,state.wmax-omega_base);
state.e_prev = error_pu;
state.u_prev = correction-auxiliary;
omega = local_clamp(omega_base+correction,state.wmin,state.wmax);
state.omega = omega;
end

function [state,output] = local_output_step(state,omega,q,error_pu)
state.theta_hist(2:end) = state.theta_hist(1:end-1);
state.theta_hist(1) = state.theta;
output.theta_hat = state.theta_hist(double(state.delay)+1);
output.omega_hat = omega;
output.f_hat = omega/single(2*pi);
output.vq = q;
output.valid = isfinite(output.theta_hat) && isfinite(omega) && isfinite(q);
output.lock = output.valid && abs(error_pu) < single(sind(10)) && ...
    output.f_hat > single(state.params.f_min_hz+0.01) && ...
    output.f_hat < single(state.params.f_max_hz-0.01);
increment = state.Ts*omega;
increment2 = increment*increment;
increment4 = increment2*increment2;
sin_increment = increment*(single(1)-increment2*single(1/6)+increment4*single(1/120)-increment4*increment2*single(1/5040));
cos_increment = single(1)-increment2*single(1/2)+increment4*single(1/24)-increment4*increment2*single(1/720)+increment4*increment4*single(1/40320);
next_c = state.c*cos_increment-state.s*sin_increment;
next_s = state.s*cos_increment+state.c*sin_increment;
state.n = state.n+1;
if bitand(state.n,uint32(63)) == 0
    scale = single(1.5)-single(.5)*(next_c*next_c+next_s*next_s);
    next_c = next_c*scale;
    next_s = next_s*scale;
end
state.c = next_c;
state.s = next_s;
state.theta = local_wrap(state.theta+increment);
end

function [alpha,beta] = local_clarke(va,vb,vc)
alpha = single(2/3)*(va-single(.5)*vb-single(.5)*vc);
beta = single(2/3)*(single(.8660254038)*(vb-vc));
end

function [d,q] = local_park(alpha,beta,state)
[c,s] = local_nco(state);
d = c*alpha+s*beta;
q = -s*alpha+c*beta;
end

function [c,s] = local_nco(state)
c = state.c;
s = state.s;
end

function error_pu = local_normalized_error(d,q)
magnitude_squared = max(d*d+q*q,single(1e-12));
error_pu = q/sqrt(magnitude_squared);
end

function [alpha,beta] = local_positive_sequence(alpha_p,alpha_q,beta_p,beta_q)
alpha = single(.5)*(alpha_p-beta_q);
beta = single(.5)*(alpha_q+beta_p);
end

function value = local_clamp(value,lower,upper)
value = min(max(value,lower),upper);
end

function angle = local_wrap(angle)
pi_single = single(pi);
two_pi = single(2*pi);
while angle > pi_single
    angle = angle-two_pi;
end
while angle < -pi_single
    angle = angle+two_pi;
end
end

function n = local_cycle_length(omega,Ts,nmax)
n = uint16(fix(single(2*pi)/(omega*Ts)+single(.5)));
n = max(uint16(8),min(nmax,n));
end
