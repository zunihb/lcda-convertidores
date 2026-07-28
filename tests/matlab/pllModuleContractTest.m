classdef pllModuleContractTest < matlab.unittest.TestCase
    %PLLMODULECONTRACTTEST Contract of the common angle-source interface.

    methods (TestClassSetup)
        function addModulePaths(testCase)
            repoRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(repoRoot,"modulos","pll","matlab"), ...
                IncludingSubfolders=true));
        end
    end

    methods (Test)
        function rpllProducesCommonOutput(testCase)
            pllOut = localRunCatalog(@lcda_pll_rpll_discrete);
            localVerifyPllOutput(testCase,pllOut);
        end

        function dsogiProducesCommonOutput(testCase)
            pllOut = localRunCatalog(@lcda_pll_dsogi_fll_discrete);
            localVerifyPllOutput(testCase,pllOut);
        end

        function oracleAngleSourceHasZeroError(testCase)
            source = localOracleSource();
            angle = lcda_eval_angle_source(source,source.t_ref);
            testCase.verifyEqual(angle.theta_err,zeros(size(angle.theta_err)), ...
                AbsTol=1e-12);
            testCase.verifyEqual(source.interface_version,'lcda-angle-source-v1');
            testCase.verifyEqual(source.error_sign,'reference_minus_estimated');
        end
    end
end

function pllOut = localRunCatalog(pllFunction)
sampleTime = 20e-6;
t = (0:sampleTime:0.08).';
angle = 2*pi*50*t;
vabc = sqrt(2)*220*[sin(angle),sin(angle-2*pi/3),sin(angle+2*pi/3)];
pllOut = pllFunction(t,vabc,struct( ...
    "omega_nom",2*pi*50,"Ts_pll",sampleTime,"k_sogi",sqrt(2)));
end

function localVerifyPllOutput(testCase,pllOut)
testCase.verifySize(pllOut.theta_hat,size(pllOut.t));
testCase.verifySize(pllOut.omega_hat,size(pllOut.t));
testCase.verifyTrue(all(isfinite(pllOut.theta_hat)));
testCase.verifyTrue(all(isfinite(pllOut.omega_hat)));
testCase.verifyEqual(pllOut.Ts_pll,20e-6,AbsTol=eps(20e-6));
testCase.verifyTrue(isfield(pllOut.meta,"pll_name"));
end

function source = localOracleSource()
t = (0:20e-6:0.02).';
source = lcda_make_angle_source(struct( ...
    "mode","oracle","tag","balanced-grid","t",t, ...
    "theta_grid",2*pi*50*t,"omega_grid",2*pi*50*ones(size(t))));
end
