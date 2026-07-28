classdef controllerComponentsTest < matlab.unittest.TestCase
    %CONTROLLERCOMPONENTSTEST Public interfaces of reusable controllers.

    methods (TestClassSetup)
        function addControllerPaths(testCase)
            repoRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(repoRoot,"controladores"),IncludingSubfolders=true));
        end
    end

    methods (Test)
        function staticDecouplerInvertsKnownGain(testCase)
            design = lcda_static_decoupler(-eye(2),eye(2),eye(2),zeros(2));
            testCase.verifyEqual(design.H0,eye(2),AbsTol=1e-14);
            testCase.verifyEqual(design.Kd,eye(2),AbsTol=1e-14);
            testCase.verifyLessThan(design.identity_residual_inf,1e-14);
        end

        function staticDecouplerRejectsSingularGain(testCase)
            testCase.verifyError(@localSingularDecoupler, ...
                "LCDA:Controller:IllConditionedSteadyStateGain");
        end

        function dcCascadeReturnsFiniteGains(testCase)
            design = lcda_design_dc_cascade(localDcConfiguration(),[0.5;1.0]);
            testCase.verifyTrue(isfinite(design.dc_link.kp));
            testCase.verifyTrue(isfinite(design.dc_link.ki));
            testCase.verifyTrue(all(isfinite(design.pv_current.kp)));
            testCase.verifyTrue(all(isfinite(design.pv_current.ki)));
        end

        function dcCascadeRejectsCurrentAtLimit(testCase)
            testCase.verifyError(@localInvalidPvCurrent, ...
                "LCDA:Controller:InvalidPvCurrent");
        end
    end
end

function localSingularDecoupler()
lcda_static_decoupler(-eye(2),eye(2),zeros(2),zeros(2));
end

function localInvalidPvCurrent()
cfg = localDcConfiguration();
lcda_design_dc_cascade(cfg,cfg.Ipv_max);
end

function cfg = localDcConfiguration()
cfg = struct( ...
    "Cdc",47e-3,"Vdc",650,"Rdc",2000,"Ldc",50e-3, ...
    "k_pv_curve",50,"Ipv_max",8,"zeta_v",0.707,"f_v",5, ...
    "zeta_pv",0.707,"f_pv",30);
end
