classdef nppPvPllIntegrationTest < matlab.unittest.TestCase
    %NPPP VPLLINTEGRATIONTEST NPP wrappers consume the common PLL contract.

    methods (TestClassSetup)
        function addIntegrationPaths(testCase)
            repoRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
            paths = [ ...
                fullfile(repoRoot,"modulos","pll","matlab"); ...
                fullfile(repoRoot,"convertidores","npp-pv","common","matlab")];
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                paths,IncludingSubfolders=true));
        end
    end

    methods (Test)
        function wrapperPreservesCommonContract(testCase)
            [source,t] = localNppAngleSource();
            angle = lcda_npp_pv_eval_angle_source(source,t(1:10:end));
            testCase.verifyEqual(source.interface_version,'lcda-angle-source-v1');
            testCase.verifyEqual(source.error_sign,'reference_minus_estimated');
            testCase.verifyTrue(all(isfinite(angle.theta_ctrl)));
            testCase.verifyTrue(all(isfinite(angle.omega_ctrl)));
            testCase.verifyTrue(all(isfinite(angle.theta_err)));
        end
    end
end

function [source,t] = localNppAngleSource()
t = (0:20e-6:0.04).';
theta = 2*pi*50*t;
pllOut = struct( ...
    "t",t,"theta_hat",theta,"omega_hat",2*pi*50*ones(size(t)), ...
    "meta",struct("pll_name","synthetic-contract","pll_family","test"));
source = lcda_npp_pv_make_angle_source(struct( ...
    "mode","pll_out","tag","npp-integration","t",t, ...
    "theta_grid",theta,"omega_grid",2*pi*50*ones(size(t)), ...
    "pll_out",pllOut));
end
