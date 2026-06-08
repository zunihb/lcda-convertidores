%% DESIGN_CASCADE_DC_BOOST
% Parametros iniciales de cascada DC y control de corriente FV.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_csv_dir = fullfile(npp_dir, 'results_selected', 'csv');
local_mkdir(selected_csv_dir);

cfg.Cdc = 47e-3;
cfg.Vdc = 650;
cfg.Rdc = 2000;
cfg.Ldc = 50e-3;
cfg.k_pv_curve = 50;
cfg.Ipv_max = 8;
cfg.zeta_v = 0.707;
cfg.f_v = 5;
cfg.zeta_pv = 0.707;
cfg.f_pv = 30;

omega_v = 2*pi*cfg.f_v;
a_v = 2*cfg.Vdc/cfg.Rdc;
k_pv_dc = 2*cfg.zeta_v*omega_v*cfg.Cdc*cfg.Vdc - a_v;
k_iv_dc = omega_v^2*cfg.Cdc*cfg.Vdc;

points_csv = fullfile(selected_csv_dir, 'lcl_operating_points_summary.csv');
if isfile(points_csv)
    points = readtable(points_csv);
else
    points = table([5;2;-2;-5]*1e3, [0.844;0.634;0.630;0.834], ...
        'VariableNames', {'Qs','Ipv'});
end

boost_design = table();
for k = 1:height(points)
    ipv = min(max(points.Ipv(k), 1e-6), 0.999*cfg.Ipv_max);
    a_pv = -cfg.k_pv_curve/(cfg.Ldc*(cfg.Ipv_max - ipv));
    b_pv = cfg.Vdc/cfg.Ldc;
    omega_pv = 2*pi*cfg.f_pv;
    kp_pv = (2*cfg.zeta_pv*omega_pv + a_pv)/b_pv;
    ki_pv = omega_pv^2/b_pv;
    boost_design = [boost_design; table( ... %#ok<AGROW>
        points.Qs(k)/1e3, ipv, a_pv, b_pv, kp_pv, ki_pv, ...
        'VariableNames', {'qs_kvar','ipv_a','a_pv','b_pv', ...
        'kp_ipv','ki_ipv'})];
end

dc_design = table(cfg.f_v, cfg.zeta_v, k_pv_dc, k_iv_dc, ...
    cfg.f_pv, cfg.zeta_pv, ...
    'VariableNames', {'f_v_hz','zeta_v','kp_vdc_w_per_v', ...
    'ki_vdc_w_per_vs','f_ipv_hz','zeta_ipv'});

writetable(dc_design, fullfile(selected_csv_dir, ...
    'unified_lcl_dc_cascade_design_summary.csv'));
writetable(boost_design, fullfile(selected_csv_dir, ...
    'unified_lcl_boost_design_summary.csv'));

fprintf('Cascada DC y boost consolidados en:\n  %s\n', selected_csv_dir);
disp(dc_design);
disp(boost_design);

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
