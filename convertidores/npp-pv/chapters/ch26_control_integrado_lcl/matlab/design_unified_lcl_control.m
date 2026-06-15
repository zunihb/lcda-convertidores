%% DESIGN_UNIFIED_LCL_CONTROL
% Diseno integrado del control normal sobre NPP FV + LCL.
%
% Este punto de entrada consolida el flujo de cierre:
%   1) puntos de operacion LCL;
%   2) desacoplador estatico Kd = H0^{-1};
%   3) barrido de kc y certificado local de Lyapunov;
%   4) compuerta PLL nominal;
%   5) registro CSV comun para el manual.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_csv_dir = fullfile(root_dir, '..', 'csv');
local_mkdir(selected_csv_dir);

run(fullfile(root_dir, 'analyze_npp_pv_unified_layers_control_normal.m'));

op_csv = fullfile(npp_dir, 'chapters', 'ch16_modelo_promedio_lcl', 'csv', 'lcl_operating_points_summary.csv');
summary_csv = fullfile(selected_csv_dir, 'unified_layers_control_normal_summary.csv');
if ~isfile(op_csv)
    run(fullfile(npp_dir, 'matlab', 'filter', 'lcl', ...
        'run_npp_pv_lcl_operating_points.m'));
end
if ~isfile(summary_csv)
    error('No se encontro %s despues de ejecutar el cierre integrado.', summary_csv);
end

op = readtable(op_csv);
summary = readtable(summary_csv);
limit = 2/sqrt(3);
selected_qs = [-5; -2; 2; 5]*1e3;
design_points = table();
for k = 1:numel(selected_qs)
    [~, idx] = min(abs(op.Qs - selected_qs(k)));
    row = op(idx, :);
    design_points = [design_points; table( ... %#ok<AGROW>
        row.Qs/1e3, row.Igd, row.Igq, row.Ipv, 650, ...
        row.Md, row.Mq, row.Mb, row.mnorm, limit - row.mnorm, ...
        string('baja'), ...
        'VariableNames', {'qs_kvar','ig_d_a','ig_q_a','ipv_a', ...
        'vdc_v','m_d','m_q','m_b','mnorm_fis','modulation_margin', ...
        'pv_branch'})];
end

control_design = table();
for k = 1:height(summary)
    control_design = [control_design; table( ... %#ok<AGROW>
        string(summary.case_name{k}), summary.qs_initial_kvar(k), ...
        summary.qs_final_kvar(k), summary.kcr_value(k), ...
        summary.kc_value(k), summary.kc_fraction(k), ...
        summary.alpha_lcl_aug(k), summary.lyapunov_min_eig_P(k), ...
        summary.lyapunov_residual_inf(k), summary.max_mnorm_fis(k), ...
        summary.within_modulation(k), summary.stationary_tail(k), ...
        summary.V_ratio_final(k), ...
        'VariableNames', {'case_name','qs_initial_kvar','qs_final_kvar', ...
        'kcr','kc','gamma','alpha_Aaug','lambda_min_P', ...
        'lyapunov_residual_inf','max_mnorm_fis','within_modulation', ...
        'stationary_core','V_ratio_final'})];
end

writetable(design_points, fullfile(selected_csv_dir, ...
    'unified_lcl_design_points.csv'));
writetable(control_design, fullfile(selected_csv_dir, ...
    'unified_lcl_control_design_summary.csv'));

fprintf('Diseno integrado LCL consolidado en:\n  %s\n', selected_csv_dir);
disp(design_points);
disp(control_design);

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
