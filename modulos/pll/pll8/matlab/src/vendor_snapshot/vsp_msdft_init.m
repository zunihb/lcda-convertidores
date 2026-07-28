function state = vsp_msdft_init(cfg)
%VSP_MSDFT_INIT Initialize candidate state without grid truth inputs.

T = cfg.precision;
state.cfg = cfg;
state.window = zeros(cfg.N,3,T);
state.Xabc = complex(zeros(1,3,T),zeros(1,3,T));
state.write_index = uint32(1);
state.sample_count = uint64(0);
state.ref_index = uint32(0);
state.Ts_command_s = cast(cfg.Ts_nom_s,T);
state.last_phase_error = cast(0,T);
state.timer_saturation_count = uint64(0);
state.timer_update_count = uint64(0);

% Store a single periodic LUT. Reusing exactly the same entries every N
% samples preserves the periodic modulation required by equation (2).
n = cast(0:cfg.N-1,T);
angle = cast(2*pi/cfg.N,T) .* n;
state.twiddle = complex(cos(angle),-sin(angle)); % W_N^(-n)

state.a = complex(cast(cos(2*pi/3),T),cast(sin(2*pi/3),T));
state.a2 = state.a * state.a;
end
