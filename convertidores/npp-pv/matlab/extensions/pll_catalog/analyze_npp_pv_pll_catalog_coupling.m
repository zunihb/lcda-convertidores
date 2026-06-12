%% ANALYZE_NPP_PV_PLL_CATALOG_COUPLING
% Verifica dos PLLs discretos acoplables al contrato comun del convertidor.
%
% Se usa Ts_pll = 20 us y la convencion de error referencia - estimado.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
repo_dir = fullfile(npp_dir, '..', '..');
common_dir = fullfile(npp_dir, 'matlab', 'common');
pll_angle_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source');
pll_catalog_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'catalog');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'pll_catalog');
local_mkdir(out_dir);
local_mkdir(selected_csv_dir);
addpath(common_dir);
addpath(pll_angle_dir);
addpath(pll_catalog_dir);

cfg = local_default_config();
[t, vabc, theta_grid, omega_grid] = local_nominal_voltage(cfg);

pll_rpll = lcda_pll_rpll_discrete(t, vabc, struct( ...
    'omega_nom', cfg.ws, ...
    'Ts_pll', cfg.Ts_pll));
pll_dsogi = lcda_pll_dsogi_fll_discrete(t, vabc, struct( ...
    'omega_nom', cfg.ws, ...
    'Ts_pll', cfg.Ts_pll, ...
    'k_sogi', sqrt(2)));

sources(1) = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'rpll_discrete', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', pll_rpll));
sources(2) = lcda_npp_pv_make_angle_source(struct( ...
    'mode', 'pll_out', ...
    'tag', 'dsogi_fll_discrete', ...
    't', t, ...
    'theta_grid', theta_grid, ...
    'omega_grid', omega_grid, ...
    'pll_out', pll_dsogi));

t_eval = t(1:5:end);
summary = local_summary_table(sources, t_eval, cfg);

writetable(summary, fullfile(out_dir, 'pll_catalog_coupling_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'pll_catalog_coupling_summary.csv'));

fprintf('Catalogo PLL acoplable generado en:\n  %s\n', out_dir);
disp(summary);

function cfg = local_default_config()
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Ts = 50e-6;
cfg.Ts_pll = 20e-6;
cfg.t_end = 0.25;
cfg.tail_s = 0.050;
cfg.ripple_hz = 72*cfg.fs;
cfg.ripple_v = 3.0;
end

function [t, vabc, theta, omega] = local_nominal_voltage(cfg)
t = (0:cfg.Ts_pll:cfg.t_end).';
theta = cfg.ws*t;
omega = cfg.ws*ones(size(t));
V = sqrt(2)*cfg.Vs_rms_phase;
ripple = cfg.ripple_v*sin(2*pi*cfg.ripple_hz*t);
vabc = [ ...
    V*sin(theta) + ripple, ...
    V*sin(theta - 2*pi/3) - 0.5*ripple, ...
    V*sin(theta + 2*pi/3) - 0.5*ripple];
end

function summary = local_summary_table(sources, t_eval, cfg)
n = numel(sources);
pll_name = strings(n, 1);
pll_family = strings(n, 1);
interface_version = strings(n, 1);
Ts_pll_us = zeros(n, 1);
error_sign = strings(n, 1);
theta_tail_rms_deg = zeros(n, 1);
freq_tail_rms_hz = zeros(n, 1);
control_dq_ready = true(n, 1);
modulation_ready = true(n, 1);

for k = 1:n
    ang = lcda_npp_pv_eval_angle_source(sources(k), t_eval);
    tail_idx = ang.t >= (max(ang.t) - cfg.tail_s);
    pll_name(k) = string(sources(k).pll_meta.pll_name);
    pll_family(k) = string(sources(k).pll_meta.pll_family);
    interface_version(k) = string(sources(k).interface_version);
    Ts_pll_us(k) = 1e6*sources(k).pll_meta.Ts_pll;
    error_sign(k) = string(sources(k).error_sign);
    theta_tail_rms_deg(k) = local_rms(ang.theta_err(tail_idx))*180/pi;
    freq_tail_rms_hz(k) = local_rms((ang.omega_grid(tail_idx) - ...
        ang.omega_ctrl(tail_idx))/(2*pi));
end

summary = table(pll_name, pll_family, interface_version, ...
    Ts_pll_us, error_sign, control_dq_ready, modulation_ready, theta_tail_rms_deg, ...
    freq_tail_rms_hz);
end

function value = local_rms(x)
value = sqrt(mean(x.^2));
end

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
