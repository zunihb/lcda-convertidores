%% VALIDATE_UNIFIED_SWITCHED
% Validacion conmutada del mejor controlador aceptado en promedio.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_csv_dir = fullfile(root_dir, '..', 'csv');
local_mkdir(selected_csv_dir);

src = fullfile(npp_dir, 'chapters', 'ch21_desacoplador_lcl', 'csv', 'lcl_decoupler_switched_summary.csv');
force_rerun = ~strcmp(getenv('LCDA_SKIP_SWITCHED_RERUN'), '1');
if force_rerun || ~isfile(src)
    run(fullfile(npp_dir, 'matlab', 'extensions', 'lcl_decoupler', ...
        'analyze_npp_pv_lcl_decoupler_switched.m'));
    root_dir = fileparts(mfilename('fullpath'));
    npp_dir = fullfile(root_dir, '..', '..', '..');
    selected_csv_dir = fullfile(root_dir, '..', 'csv');
    src = fullfile(npp_dir, 'chapters', 'ch21_desacoplador_lcl', 'csv', 'lcl_decoupler_switched_summary.csv');
end
if ~isfile(src)
    error('No se encontro %s despues de ejecutar la validacion conmutada.', src);
end

sw = readtable(src);
validation = sw;
validation.best_controller = repmat("desacoplador estatico LCL", height(sw), 1);
validation.unified_gate = validation.stationary_core & ...
    validation.within_modulation;
validation.validation_source = repmat("lcl_decoupler_switched_summary", ...
    height(sw), 1);

writetable(validation, fullfile(selected_csv_dir, ...
    'unified_lcl_switched_validation_summary.csv'));

fprintf('Validacion conmutada integrada consolidada en:\n  %s\n', selected_csv_dir);
disp(validation);

function local_mkdir(path_name)
if ~exist(path_name, 'dir')
    mkdir(path_name);
end
end
