classdef pll8PromotedComponentTest < matlab.unittest.TestCase
    %PLL8PROMOTEDCOMPONENTTEST Public contract of the promoted PLL8 package.

    properties (TestParameter)
        Algorithm = struct( ...
            "SRF_PLL",0,"RPLL_PURE",1,"DDSRF_FLL",2, ...
            "DSOGI_FLL",3,"FFDSOGI_PLL",4,"DSOGI_PLL_RC",5, ...
            "VSPF_SGT",6,"VSP_MSDFT",7)
    end

    methods (TestClassSetup)
        function addSourcePath(testCase)
            componentRoot = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(componentRoot,"src"),IncludingSubfolders=true));
        end
    end

    methods (Test)
        function promotedParametersExposeFrozenProfile(testCase,Algorithm)
            parameters = pll8_promoted_parameters_v1(Algorithm,20e-6);
            testCase.verifyEqual(parameters.algorithm_id,Algorithm);
            testCase.verifyEqual(parameters.profile,"FROZEN_MANIFEST_LEVEL_A");
            testCase.verifyEqual(parameters.f_nom_hz,50,AbsTol=eps(50));
            testCase.verifyEqual([parameters.f_min_hz parameters.f_max_hz], ...
                [40 70],AbsTol=eps(70));
        end

        function balancedReplayStaysFinite(testCase,Algorithm)
            pllOut = localBalancedReplay(Algorithm);
            if Algorithm < 6
                testCase.verifyTrue(all(pllOut.valid));
            else
                firstValid = find(pllOut.valid,1,"first");
                testCase.verifyNotEmpty(firstValid, ...
                    "Variable-sampling PLL did not finish its acquisition window.");
                testCase.verifyTrue(all(pllOut.valid(firstValid:end)));
            end
            testCase.verifyTrue(all(isfinite(pllOut.theta_hat)));
            testCase.verifyTrue(all(isfinite(pllOut.omega_hat)));
            testCase.verifyGreaterThan(pllOut.fhat_hz(end),39.9);
            testCase.verifyLessThan(pllOut.fhat_hz(end),70.1);
        end

        function rcParametersFollowTexasSamplingBranch(testCase)
            fast = pll8_promoted_parameters_v1(5,20e-6);
            slow = pll8_promoted_parameters_v1(5,500e-6);
            testCase.verifyEqual(fast.q_rc,0.99880242475684,AbsTol=1e-15);
            testCase.verifyEqual(slow.q_rc,0.97048695039296,AbsTol=1e-15);
        end
    end
end

function pllOut = localBalancedReplay(algorithmId)
sampleTime = 20e-6;
t = (0:sampleTime:0.06).';
angle = 2*pi*50*t;
vabc = [cos(angle),cos(angle-2*pi/3),cos(angle+2*pi/3)];
pllOut = lcda_simulate_pll8(t,vabc,algorithmId);
end
