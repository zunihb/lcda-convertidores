function state = vspf_init(cfg, theta0)
%VSPF_INIT Inicializa estados sin usar fase ni frecuencia verdaderas.
arguments
    cfg (1,1) struct
    theta0 (1,1) double = 0
end

state.theta = wrap_pi(theta0);
state.Ts_cmd = cfg.Ts_nom;
state.sgt_hist = zeros(cfg.Nsgt,1);
state.sgt_index = 1;
state.sgt_count = 0;
state.sgt_y = 0;
state.y1 = 0;
state.y2 = 0;
state.saturation_count = uint32(0);
state.update_count = uint32(0);
state.sample_count = uint32(0);
end

function y = wrap_pi(x)
y = mod(x+pi,2*pi)-pi;
end
