classdef pll8_adapter_v1Test < matlab.unittest.TestCase
    %PLL8_ADAPTER_V1TEST Public-interface checks for all eight adapters.

    properties (TestParameter)
        FixedAlgorithm = struct( ...
            "SRF_PLL",0, ...
            "RPLL_PURE",1, ...
            "DDSRF_FLL",2, ...
            "DSOGI_FLL",3, ...
            "FFDSOGI_PLL",4, ...
            "DSOGI_PLL_RC",5)
    end

    properties
        PathFixture
    end

    methods (TestMethodSetup)
        function addSourcePath(testCase)
            sourceDirectory = fileparts(fileparts(mfilename("fullpath")));
            testCase.PathFixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.PathFixture(sourceDirectory, ...
                "IncludingSubfolders",true));
        end
    end

    methods (Test)
        function fixedAlgorithmsRemainFinite(testCase,FixedAlgorithm)
            result = runBalancedSmoke(FixedAlgorithm,20e-6,0.12);
            testCase.verifyTrue(result.all_finite);
            testCase.verifyEqual(result.last.Ts_applied_s,20e-6,"AbsTol",eps(20e-6));
            testCase.verifyGreaterThan(result.last.f_hat_hz,44.9);
            testCase.verifyLessThan(result.last.f_hat_hz,55.1);
        end

        function vspfUsesPhysicalAppliedPeriod(testCase)
            result = runBalancedSmoke(6,20e-6,0.12);
            testCase.verifyTrue(result.all_finite);
            testCase.verifyEqual(result.last.Ts_applied_s,result.last_applied,"AbsTol",eps(result.last_applied));
            testCase.verifyGreaterThanOrEqual(result.last.Ts_next_s,result.lower_period_bound);
            testCase.verifyLessThanOrEqual(result.last.Ts_next_s,result.upper_period_bound);
        end

        function msdftUsesPhysicalAppliedPeriod(testCase)
            result = runBalancedSmoke(7,20e-6,0.12);
            testCase.verifyTrue(result.all_finite);
            testCase.verifyEqual(result.last.Ts_applied_s,result.last_applied,"AbsTol",eps(result.last_applied));
            testCase.verifyGreaterThanOrEqual(result.last.Ts_next_s,result.lower_period_bound);
            testCase.verifyLessThanOrEqual(result.last.Ts_next_s,result.upper_period_bound);
        end

        function rejectsIncompleteParameters(testCase)
            testCase.verifyError(@initializeWithMissingParameter,"PLL8:MissingParameter");
        end
    end
end

function result = runBalancedSmoke(algorithmId,initialTs,duration)
parameters = pll8_default_parameters_v1(algorithmId);
state = pll8_adapter_init_v1(algorithmId,initialTs,parameters,0);
time = 0;
appliedTs = initialTs;
allFinite = true;
while time < duration
    angle = 2*pi*parameters.f_nom_hz*time;
    vabc = [cos(angle),cos(angle-2*pi/3),cos(angle+2*pi/3)];
    [state,last] = pll8_adapter_step_v1(state,vabc,appliedTs);
    allFinite = allFinite && all(isfinite([last.theta_hat_rad,last.omega_hat_rad_s, ...
        last.f_hat_hz,last.vq_internal,last.Ts_applied_s,last.Ts_next_s]));
    time = time+appliedTs;
    appliedTs = last.Ts_next_s;
end
result = struct( ...
    "last",last, ...
    "last_applied",last.Ts_applied_s, ...
    "all_finite",allFinite, ...
    "lower_period_bound",localLowerPeriodBound(algorithmId,parameters), ...
    "upper_period_bound",localUpperPeriodBound(algorithmId,parameters));
end

function value = localLowerPeriodBound(algorithmId,parameters)
if algorithmId == 6
    value = 1/(parameters.Npll*parameters.f_max_hz);
elseif algorithmId == 7
    value = 1/(parameters.N*parameters.f_max_hz);
else
    value = 0;
end
end

function value = localUpperPeriodBound(algorithmId,parameters)
if algorithmId == 6
    value = 1/(parameters.Npll*parameters.f_min_hz);
elseif algorithmId == 7
    value = 1/(parameters.N*parameters.f_min_hz);
else
    value = inf;
end
end

function initializeWithMissingParameter()
parameters = pll8_default_parameters_v1(0);
parameters = rmfield(parameters,"kp");
pll8_adapter_init_v1(0,20e-6,parameters,0);
end
