function ang = lcda_npp_pv_eval_angle_source(source, t_query)
% LCDA_NPP_PV_EVAL_ANGLE_SOURCE
% Evalua el contrato comun de fase/frecuencia para control y modulacion.
% Convencion: theta_err = theta_grid - theta_ctrl.

t_query = t_query(:);
ang = struct();
ang.t = t_query;
ang.theta_grid = interp1(source.t_ref, source.theta_grid_ref, t_query, ...
    'linear', 'extrap');
ang.omega_grid = interp1(source.t_ref, source.omega_grid_ref, t_query, ...
    'linear', 'extrap');
ang.theta_ctrl = interp1(source.t_ref, source.theta_ctrl_ref, t_query, ...
    'linear', 'extrap');
ang.omega_ctrl = interp1(source.t_ref, source.omega_ctrl_ref, t_query, ...
    'linear', 'extrap');
ang.theta_err = local_wrap_to_pi(ang.theta_grid - ang.theta_ctrl);
ang.voltage_scale = interp1(source.t_ref, source.voltage_scale_ref, ...
    t_query, 'linear', 'extrap');
ang.voltage_scale = max(ang.voltage_scale, 0);
end

function y = local_wrap_to_pi(x)
y = mod(x + pi, 2*pi) - pi;
end
