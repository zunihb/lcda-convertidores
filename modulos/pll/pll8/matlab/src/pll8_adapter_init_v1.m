function state = pll8_adapter_init_v1(algorithm_id,Ts_applied_s,parameters,initial_theta_rad)
%PLL8_ADAPTER_INIT_V1 Initialize one of the eight PLL implementations.

arguments
    algorithm_id (1,1) double {mustBeInteger,mustBeInRange(algorithm_id,0,7)}
    Ts_applied_s (1,1) double {mustBePositive,mustBeFinite}
    parameters struct = struct.empty
    initial_theta_rad (1,1) double {mustBeFinite} = 0
end

if isempty(parameters)
    parameters = pll8_default_parameters_v1(algorithm_id);
end
local_require_fields(parameters,algorithm_id);

state = struct();
state.contract = "PLL8_ADAPTER_V1";
state.algorithm_id = algorithm_id;
state.algorithm_name = string(parameters.algorithm_name);
state.parameters = parameters;

if algorithm_id <= 5
    state.kind = "fixed";
    state.kernel = pll8_fixed_init_v1(algorithm_id,Ts_applied_s,parameters,initial_theta_rad);
elseif algorithm_id == 6
    local_add_vendor_path();
    state.kind = "vspf";
    state.cfg = local_vspf_config(parameters);
    state.kernel = vspf_init(state.cfg,initial_theta_rad);
else
    local_add_vendor_path();
    state.kind = "vsp_msdft";
    state.cfg = vsp_msdft_config("bench1000","double");
    state.cfg.N = parameters.N;
    state.cfg.f_nom_hz = parameters.f_nom_hz;
    state.cfg.fs_nom_hz = state.cfg.N*state.cfg.f_nom_hz;
    state.cfg.Ts_nom_s = 1/state.cfg.fs_nom_hz;
    state.cfg.f_min_hz = parameters.f_min_hz;
    state.cfg.f_max_hz = parameters.f_max_hz;
    state.cfg.Ts_min_s = 1/(state.cfg.N*state.cfg.f_max_hz);
    state.cfg.Ts_max_s = 1/(state.cfg.N*state.cfg.f_min_hz);
    state.cfg.kp_pu = parameters.kp_pu;
    state.cfg.initial_phase_rad = initial_theta_rad;
    state.kernel = vsp_msdft_init(state.cfg);
end
end

function cfg = local_vspf_config(p)
cfg = struct();
cfg.name = "VSPF_PLL_SGT";
cfg.profile = "bench1000";
cfg.discretization = "tustin_comparable";
cfg.f_nom_hz = p.f_nom_hz;
cfg.Npll = p.Npll;
cfg.Nsgt = p.Nsgt;
cfg.Ts_nom = 1/(cfg.Npll*cfg.f_nom_hz);
cfg.Ts_min = 1/(cfg.Npll*p.f_max_hz);
cfg.Ts_max = 1/(cfg.Npll*p.f_min_hz);
wz = 2*pi*p.zero_hz;
cfg.a = (1-0.5*wz*cfg.Ts_nom)/(1+0.5*wz*cfg.Ts_nom);
cfg.K = p.K_base*((1-cfg.a)/(1-exp(-wz*cfg.Ts_nom)))^2;
cfg.lock_phase_rad = deg2rad(5);
cfg.mag_valid_min = 0.05;
cfg.timer_quantum_s = 0;
cfg.antiwindup = "back_calculation_to_applied_limit";
end

function local_require_fields(p,id)
common = ["algorithm_name","f_nom_hz","f_min_hz","f_max_hz"];
if id <= 5
    required = [common,"kp","ki","k_sogi","rpll_lpf_hz", ...
        "rpll_hp_gain_hz_per_pu","ddsrf_decouple_lpf_hz", ...
        "ddsrf_fll_smoothing_hz","dsogi_gamma","zeta_ff", ...
        "gamma_ff","q_rc","k_rc"];
elseif id == 6
    required = [common,"Npll","Nsgt","zero_hz","K_base"];
else
    required = [common,"N","kp_pu"];
end
missing = required(~isfield(p,required));
if ~isempty(missing)
    error("PLL8:MissingParameter","Missing parameter fields: %s",strjoin(missing,", "));
end
end

function local_add_vendor_path()
vendor = fullfile(fileparts(mfilename("fullpath")),"vendor_snapshot");
if exist("vspf_step","file") ~= 2 || exist("vsp_msdft_step","file") ~= 2
    addpath(vendor);
end
end
