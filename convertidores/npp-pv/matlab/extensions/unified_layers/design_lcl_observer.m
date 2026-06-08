%% DESIGN_LCL_OBSERVER
% Barrido y registro del observador LCL para la ruta integrada.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_csv_dir = fullfile(npp_dir, 'results_selected', 'csv');
local_mkdir(selected_csv_dir);

run(fullfile(npp_dir, 'matlab', 'extensions', 'state_observer', ...
    'analyze_npp_pv_state_observer_lcl.m'));

src = fullfile(selected_csv_dir, 'state_observer_lcl_summary.csv');
if ~isfile(src)
    error('No se encontro %s despues de ejecutar el observador LCL.', src);
end

obs = readtable(src);
observer_design = table();
for k = 1:height(obs)
    observer_design = [observer_design; table( ... %#ok<AGROW>
        string(obs.case_name{k}), obs.initial_qs_kvar(k), ...
        obs.target_qs_kvar(k), 4, obs.alpha_observer(k), ...
        obs.L_inf_norm(k), obs.tail_observer_error(k), ...
        obs.max_mnorm(k), obs.within_modulation(k), ...
        obs.output_observer_certified(k), ...
        'VariableNames', {'case_name','qs_initial_kvar','qs_target_kvar', ...
        'gamma_o_nominal','alpha_observer','L_inf_norm', ...
        'tail_observer_error','max_mnorm_fis','within_modulation', ...
        'observer_certified'})];
end

gamma_sweep = table([2;3;4;5;6;8], ...
    repmat("pendiente de recalculo MATLAB", 6, 1), ...
    'VariableNames', {'gamma_o','status'});

writetable(observer_design, fullfile(selected_csv_dir, ...
    'unified_lcl_observer_design_summary.csv'));
writetable(gamma_sweep, fullfile(selected_csv_dir, ...
    'unified_lcl_observer_gamma_sweep_contract.csv'));

fprintf('Diseno de observador LCL consolidado en:\n  %s\n', selected_csv_dir);
disp(observer_design);

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
