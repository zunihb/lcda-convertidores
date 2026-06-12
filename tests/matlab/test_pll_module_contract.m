function test_pll_module_contract(repo_dir)
%TEST_PLL_MODULE_CONTRACT Verifica el modulo comun PLL sin depender del NPP FV.

addpath(fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'catalog'));
addpath(fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source'));

cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Ts_pll = 20e-6;
cfg.t_end = 0.08;
cfg.Vs_rms_phase = 220;

t = (0:cfg.Ts_pll:cfg.t_end).';
theta_grid = cfg.ws*t;
omega_grid = cfg.ws*ones(size(t));
vabc = sqrt(2)*cfg.Vs_rms_phase*[ ...
    sin(theta_grid), ...
    sin(theta_grid - 2*pi/3), ...
    sin(theta_grid + 2*pi/3)];

rpll = lcda_pll_rpll_discrete(t, vabc, struct( ...
    'omega_nom', cfg.ws, ...
    'Ts_pll', cfg.Ts_pll));
dsogi = lcda_pll_dsogi_fll_discrete(t, vabc, struct( ...
    'omega_nom', cfg.ws, ...
    'Ts_pll', cfg.Ts_pll, ...
    'k_sogi', sqrt(2)));

local_assert_pll_out(rpll, numel(t), cfg.Ts_pll, "RPLL");
local_assert_pll_out(dsogi, numel(t), cfg.Ts_pll, "DSOGI-FLL");

oracle = lcda_make_angle_source(struct( ...
    'mode', 'oracle', ...
    'tag', 'oracle_grid', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid));
local_assert_angle_source(oracle, t, "oracle");

rpll_source = lcda_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'rpll_discrete', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', rpll));
local_assert_angle_source(rpll_source, t, "rpll_discrete");

ang = lcda_eval_angle_source(rpll_source, t(1:10:end));
local_assert(isfield(ang, 'theta_ctrl'), 'angle_source missing theta_ctrl.');
local_assert(isfield(ang, 'omega_ctrl'), 'angle_source missing omega_ctrl.');
local_assert(all(isfinite(ang.theta_err)), 'angle_source theta_err has non-finite values.');

fprintf('PASS test_pll_module_contract\n');
end

function local_assert_pll_out(pll_out, n, Ts, expected_name)
local_assert(isstruct(pll_out), expected_name + " did not return struct.");
required = ["t", "theta_hat", "omega_hat", "fhat_hz", "Ts_pll", "meta"];
for k = 1:numel(required)
    local_assert(isfield(pll_out, required(k)), expected_name + " missing " + required(k));
end
local_assert(numel(pll_out.t) == n, expected_name + " t length mismatch.");
local_assert(numel(pll_out.theta_hat) == n, expected_name + " theta length mismatch.");
local_assert(numel(pll_out.omega_hat) == n, expected_name + " omega length mismatch.");
local_assert(all(isfinite(pll_out.theta_hat)), expected_name + " theta has non-finite values.");
local_assert(all(isfinite(pll_out.omega_hat)), expected_name + " omega has non-finite values.");
local_assert(abs(pll_out.Ts_pll - Ts) < 1e-12, expected_name + " Ts_pll mismatch.");
local_assert(isfield(pll_out.meta, 'pll_name'), expected_name + " meta missing pll_name.");
end

function local_assert_angle_source(source, t, tag)
required = ["mode", "tag", "t_ref", "theta_grid_ref", "omega_grid_ref", ...
    "theta_ctrl_ref", "omega_ctrl_ref", "theta_err_ref", "voltage_scale_ref", ...
    "pll_meta", "interface_version", "error_sign"];
for k = 1:numel(required)
    local_assert(isfield(source, required(k)), tag + " source missing " + required(k));
end
local_assert(numel(source.t_ref) == numel(t), tag + " t_ref length mismatch.");
local_assert(strcmp(source.error_sign, 'reference_minus_estimated'), ...
    tag + " error_sign mismatch.");
local_assert(all(isfinite(source.theta_ctrl_ref)), tag + " theta_ctrl_ref has non-finite values.");
local_assert(all(isfinite(source.omega_ctrl_ref)), tag + " omega_ctrl_ref has non-finite values.");
end

function local_assert(condition, message)
if ~condition
    error('%s', message);
end
end
