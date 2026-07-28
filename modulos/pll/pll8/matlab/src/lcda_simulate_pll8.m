function pllOut = lcda_simulate_pll8(t,vabc,algorithmId,options)
%LCDA_SIMULATE_PLL8 Replay a three-phase trace through one promoted PLL.

arguments
    t (:,1) double {mustBeFinite}
    vabc (:,3) double {mustBeFinite}
    algorithmId (1,1) double {mustBeInteger,mustBeInRange(algorithmId,0,7)}
    options.Parameters struct = struct.empty
    options.InitialThetaRad (1,1) double {mustBeFinite} = 0
end

if numel(t) < 2 || size(vabc,1) ~= numel(t) || any(diff(t) <= 0)
    error("LCDA:PLL8:InvalidTrace", ...
        "t must be strictly increasing and match the rows of vabc.");
end

sampleTimes = [diff(t); t(end)-t(end-1)];
parameters = options.Parameters;
if isempty(parameters)
    parameters = pll8_promoted_parameters_v1(algorithmId,sampleTimes(1));
end
state = pll8_adapter_init_v1(algorithmId,sampleTimes(1),parameters, ...
    options.InitialThetaRad);

n = numel(t);
thetaHat = zeros(n,1);
omegaHat = zeros(n,1);
frequencyHat = zeros(n,1);
vq = zeros(n,1);
valid = false(n,1);
lock = false(n,1);
nextSampleTime = zeros(n,1);
for k = 1:n
    [state,output] = pll8_adapter_step_v1(state,vabc(k,:),sampleTimes(k));
    thetaHat(k) = output.theta_hat_rad;
    omegaHat(k) = output.omega_hat_rad_s;
    frequencyHat(k) = output.f_hat_hz;
    vq(k) = output.vq_internal;
    valid(k) = output.valid;
    lock(k) = output.lock_internal;
    nextSampleTime(k) = output.Ts_next_s;
end

pllOut = struct( ...
    "t",t, ...
    "theta_hat",thetaHat, ...
    "omega_hat",omegaHat, ...
    "fhat_hz",frequencyHat, ...
    "vq",vq, ...
    "valid",valid, ...
    "lock",lock, ...
    "Ts_applied",sampleTimes, ...
    "Ts_next",nextSampleTime, ...
    "meta",struct( ...
        "pll_name",parameters.algorithm_name, ...
        "pll_family","PLL8", ...
        "algorithm_id",algorithmId, ...
        "parameter_profile",parameters.profile, ...
        "interface_version","lcda-pll8-v1"));
end
