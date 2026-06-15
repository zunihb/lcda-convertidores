function test_npp_pv_pll_integration(repo_dir)
%TEST_NPP_PV_PLL_INTEGRATION Verifica que NPP FV consume modulos/pll.

script_dir = fullfile(repo_dir, 'convertidores', 'npp-pv', 'chapters', ...
    'ch13_pll_nominal', 'matlab');
selected_csv = fullfile(repo_dir, 'convertidores', 'npp-pv', ...
    'chapters', 'ch13_pll_nominal', 'csv', 'pll_catalog_coupling_summary.csv');
local_csv = fullfile(script_dir, 'outputs', 'pll_catalog', ...
    'pll_catalog_coupling_summary.csv');

old_dir = pwd;
cleanup = onCleanup(@() cd(old_dir));
local_run_clearing_script(script_dir);

local_assert(isfile(selected_csv), "Missing selected CSV: " + selected_csv);
local_assert(isfile(local_csv), "Missing local CSV: " + local_csv);

summary = readtable(selected_csv, 'TextType', 'string');
local_assert(height(summary) == 2, 'Expected exactly two PLL rows.');

families = string(summary.pll_family);
local_assert(any(families == "rpll_discrete"), 'Missing rpll_discrete row.');
local_assert(any(families == "dsogi_fll_discrete"), 'Missing dsogi_fll_discrete row.');
local_assert(all(summary.Ts_pll_us == 20), 'Unexpected Ts_pll_us.');
local_assert(all(summary.error_sign == "reference_minus_estimated"), ...
    'Unexpected error_sign.');
local_assert(all(summary.control_dq_ready == 1), 'control_dq_ready failed.');
local_assert(all(summary.modulation_ready == 1), 'modulation_ready failed.');
local_assert(all(isfinite(summary.theta_tail_rms_deg)), ...
    'theta_tail_rms_deg has non-finite values.');
local_assert(all(isfinite(summary.freq_tail_rms_hz)), ...
    'freq_tail_rms_hz has non-finite values.');

fprintf('PASS test_npp_pv_pll_integration\n');
end

function local_assert(condition, message)
if ~condition
    error('%s', message);
end
end

function local_run_clearing_script(script_dir)
cd(script_dir);
analyze_npp_pv_pll_catalog_coupling;
end
