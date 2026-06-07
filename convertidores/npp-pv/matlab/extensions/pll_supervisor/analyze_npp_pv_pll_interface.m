%% ANALYZE_NPP_PV_PLL_INTERFACE
% Contrato E12-IF: interfaz comun para acoplar PLLs futuros.
%
% Este script no implementa RPLL, DSOGI, DDSRF ni Perez-RWF. Solo verifica que
% cualquier PLL futuro pueda entregar la misma salida hacia el convertidor:
% theta_ctrl, omega_ctrl, theta_grid y omega_grid. Las metricas de error usan
% referencia - estimado.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
common_dir = fullfile(npp_dir, 'matlab', 'common');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'pll_interface');
local_mkdir(out_dir);
local_mkdir(selected_csv_dir);
addpath(common_dir);

cfg = local_default_config();
t = (0:cfg.Ts_pll:cfg.t_end).';
theta_grid = cfg.ws*t;
omega_grid = cfg.ws*ones(size(t));

oracle = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'oracle', ...
    'tag', 'oracle_grid', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid));

pll_out = local_synthetic_pll_out(t, theta_grid, omega_grid, cfg);
pll_source = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'external_pll_trace', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', pll_out));

t_eval = t(1:10:end);
ang_oracle = lcda_npp_pv_eval_angle_source(oracle, t_eval);
ang_pll = lcda_npp_pv_eval_angle_source(pll_source, t_eval);
summary = local_summary_table(oracle, pll_source, ang_oracle, ang_pll, cfg);

writetable(summary, fullfile(out_dir, 'pll_interface_contract.csv'));
writetable(summary, fullfile(selected_csv_dir, 'pll_interface_contract.csv'));

fprintf('Contrato PLL/control generado en:\n  %s\n', out_dir);
disp(summary);

function cfg = local_default_config()
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Ts_pll = 20e-6;
cfg.t_end = 0.20;
cfg.theta_bias_deg = 1.2;
cfg.freq_ripple_hz = 0.08;
cfg.freq_ripple_rate_hz = 25;
cfg.tail_s = 0.040;
end

function pll_out = local_synthetic_pll_out(t, theta_grid, omega_grid, cfg)
freq_err_rad = 2*pi*cfg.freq_ripple_hz*sin(2*pi*cfg.freq_ripple_rate_hz*t);
omega_hat = omega_grid + freq_err_rad;
theta_hat = theta_grid + cfg.theta_bias_deg*pi/180 + ...
    cumtrapz(t, omega_hat - omega_grid);
pll_out = struct();
pll_out.t = t;
pll_out.theta_hat = theta_hat;
pll_out.omega_hat = omega_hat;
pll_out.meta = struct( ...
    'pll_name', 'synthetic_external_pll', ...
    'pll_family', 'interface_test', ...
    'Ts_pll', cfg.Ts_pll, ...
    'error_sign', 'reference_minus_estimated', ...
    'note', 'Traza sintetica para validar contrato; no es topologia PLL.');
end

function summary = local_summary_table(oracle, pll_source, ang_oracle, ang_pll, cfg)
tail_idx = ang_pll.t >= (max(ang_pll.t) - cfg.tail_s);
source_tag = ["oracle_grid"; "external_pll_trace"];
mode = string({oracle.mode; pll_source.mode});
interface_version = string({oracle.interface_version; pll_source.interface_version});
requires_theta_ctrl = [true; true];
requires_omega_ctrl = [true; true];
control_dq_ready = [true; true];
modulation_ready = [true; true];
theta_tail_rms_deg = [local_rms(ang_oracle.theta_err(tail_idx))*180/pi; ...
    local_rms(ang_pll.theta_err(tail_idx))*180/pi];
freq_tail_rms_hz = [local_rms((ang_oracle.omega_ctrl(tail_idx) - ...
    ang_oracle.omega_grid(tail_idx))/(2*pi)); ...
    local_rms((ang_pll.omega_grid(tail_idx) - ...
    ang_pll.omega_ctrl(tail_idx))/(2*pi))];
summary = table(source_tag, mode, interface_version, requires_theta_ctrl, ...
    requires_omega_ctrl, control_dq_ready, modulation_ready, ...
    theta_tail_rms_deg, freq_tail_rms_hz);
end

function value = local_rms(x)
value = sqrt(mean(x.^2));
end

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
