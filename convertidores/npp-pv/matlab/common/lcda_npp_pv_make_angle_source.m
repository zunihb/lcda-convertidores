function source = lcda_npp_pv_make_angle_source(cfg)
% LCDA_NPP_PV_MAKE_ANGLE_SOURCE
% Compatibilidad NPP FV para el contrato comun de fuente angular.
%
% La implementacion reutilizable vive fuera de convertidores, en:
%   modulos/pll/matlab/angle_source/lcda_make_angle_source.m

root_dir = fileparts(mfilename('fullpath'));
repo_dir = fullfile(root_dir, '..', '..', '..', '..');
angle_source_dir = fullfile(repo_dir, 'modulos', 'pll', 'matlab', 'angle_source');
if exist(angle_source_dir, 'dir')
    addpath(angle_source_dir);
end

source = lcda_make_angle_source(cfg);
end
