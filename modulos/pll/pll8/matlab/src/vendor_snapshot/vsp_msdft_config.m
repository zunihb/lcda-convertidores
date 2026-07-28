function cfg = vsp_msdft_config(mode_name, precision)
%VSP_MSDFT_CONFIG Configuration for the three-phase VSP-mSDFT candidate.
%   mode_name: "paper128" (N=128, fs=6.4 kHz) or
%              "bench1000" (N=1000, fs=50 kHz).
%   precision: "double" or "single".

% Paper-backed architecture: Carugati et al., IEEE TIM 65(8), 2016,
% equations (2), (3), (7), (10), Section IV-D and page 1766.
% The numerical proportional gain is not disclosed in that paper; kp_pu
% is therefore an explicit engineering inference (see README.md).

arguments
    mode_name (1,1) string {mustBeMember(mode_name,["paper128","bench1000"])}
    precision (1,1) string {mustBeMember(precision,["double","single"])} = "double"
end

cfg.name = "VSP-mSDFT-3ph";
cfg.mode = mode_name;
cfg.precision = precision;
cfg.f_nom_hz = 50.0;
switch mode_name
    case "paper128"
        cfg.N = 128;
    case "bench1000"
        cfg.N = 1000;
end
cfg.fs_nom_hz = cfg.N * cfg.f_nom_hz;
cfg.Ts_nom_s = 1.0 / cfg.fs_nom_hz;

% Inferred type-I VSP controller:
% Ts[k+1] = Ts_nom * (1 - kp_pu * Im{X1+ / |X1+|}).
% kp_pu=0.4 gives a small-signal time constant near 8.0 ms
% and is independent of N in physical time.
cfg.kp_pu = 0.4;
cfg.f_min_hz = 40.0;
cfg.f_max_hz = 70.0;
cfg.Ts_min_s = 1.0 / (cfg.N * cfg.f_max_hz);
cfg.Ts_max_s = 1.0 / (cfg.N * cfg.f_min_hz);
cfg.normalization_floor_pu = 0.05;
cfg.lock_phase_error_rad = deg2rad(5.0);
cfg.enable_vsp = true;
cfg.initial_phase_rad = 0.0;
end
