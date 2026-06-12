function ang = lcda_npp_pv_eval_angle_source(source, t_query)
% LCDA_NPP_PV_EVAL_ANGLE_SOURCE
% Compatibilidad NPP FV para evaluar una fuente angular comun.
%
% La implementacion reutilizable vive fuera de convertidores, en:
%   modulos/pll/matlab/angle_source/lcda_eval_angle_source.m

root_dir = fileparts(mfilename('fullpath'));
repo_dir = fullfile(root_dir, '..', '..', '..', '..');
angle_source_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source');
if exist(angle_source_dir, 'dir')
    addpath(angle_source_dir);
end

ang = lcda_eval_angle_source(source, t_query);
end
