repo_dir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_dir, 'tests', 'matlab'));

fprintf('LCDA MATLAB tests: repo = %s\n', repo_dir);

test_pll_module_contract(repo_dir);
test_npp_pv_pll_integration(repo_dir);

fprintf('LCDA MATLAB tests passed.\n');
