function source = lcda_npp_pv_make_angle_source(cfg)
% LCDA_NPP_PV_MAKE_ANGLE_SOURCE
% Fuente angular comun para acoplar PLLs al convertidor NPP FV.
%
% El contrato separa la red fisica de la referencia usada por control:
%   theta_grid, omega_grid: fase/frecuencia real o de escenario.
%   theta_ctrl, omega_ctrl: fase/frecuencia entregada al control.
%
% Convencion de error en esta interfaz:
%   theta_err = theta_grid - theta_ctrl  (referencia - estimado)
%
% Modos soportados:
%   oracle : theta_ctrl = theta_grid y omega_ctrl = omega_grid.
%   pll_out: usa una traza externa con t, theta_hat y omega_hat.

arguments
    cfg struct
end

mode = lower(string(local_field(cfg, 'mode', 'oracle')));
tag = string(local_field(cfg, 'tag', mode));
t_ref = local_field(cfg, 't', []);
if isempty(t_ref)
    t_ref = linspace(0, local_field(cfg, 't_end', 0.1), 1001).';
else
    t_ref = t_ref(:);
end

[theta_grid, omega_grid] = local_grid_reference(cfg, t_ref);

switch mode
    case "oracle"
        theta_ctrl = theta_grid;
        omega_ctrl = omega_grid;
        pll_meta = struct('pll_name', 'oracle', 'pll_family', 'oracle');

    case "pll_out"
        pll_out = local_field(cfg, 'pll_out', []);
        local_validate_pll_out(pll_out);
        t_pll = pll_out.t(:);
        omega_ctrl = interp1(t_pll, pll_out.omega_hat(:), t_ref, ...
            'linear', 'extrap');
        if isfield(pll_out, 'theta_hat') && ~isempty(pll_out.theta_hat)
            theta_ctrl = interp1(t_pll, unwrap(pll_out.theta_hat(:)), ...
                t_ref, 'linear', 'extrap');
        else
            theta_ctrl = cumtrapz(t_ref, omega_ctrl);
        end
        pll_meta = local_field(pll_out, 'meta', struct());
        if ~isfield(pll_meta, 'pll_name')
            pll_meta.pll_name = 'external_pll';
        end
        if ~isfield(pll_meta, 'pll_family')
            pll_meta.pll_family = pll_meta.pll_name;
        end

    otherwise
        error('Modo de fuente angular no soportado: %s.', mode);
end

voltage_scale = local_voltage_scale(cfg, t_ref);

source = struct();
source.mode = char(mode);
source.tag = char(tag);
source.t_ref = t_ref;
source.theta_grid_ref = unwrap(theta_grid(:));
source.omega_grid_ref = omega_grid(:);
source.theta_ctrl_ref = unwrap(theta_ctrl(:));
source.omega_ctrl_ref = omega_ctrl(:);
source.theta_err_ref = local_wrap_to_pi(source.theta_grid_ref - ...
    source.theta_ctrl_ref);
source.voltage_scale_ref = voltage_scale(:);
source.pll_meta = pll_meta;
source.interface_version = 'lcda-angle-source-v1';
source.error_sign = 'reference_minus_estimated';
end

function [theta_grid, omega_grid] = local_grid_reference(cfg, t_ref)
omega_nom = local_field(cfg, 'omega_nom', 2*pi*50);
t_grid = local_field(cfg, 'grid_t', local_field(cfg, 't', t_ref));
theta_grid = local_field(cfg, 'theta_grid', []);
omega_grid = local_field(cfg, 'omega_grid', []);

if isempty(theta_grid) && isempty(omega_grid)
    omega_grid = omega_nom * ones(size(t_ref));
    theta_grid = omega_nom * t_ref;
    return;
end

t_grid = t_grid(:);
if ~isempty(theta_grid)
    theta_grid = unwrap(theta_grid(:));
    if numel(theta_grid) ~= numel(t_grid)
        error('theta_grid y su eje temporal deben tener la misma longitud.');
    end
    theta_grid = interp1(t_grid, theta_grid, t_ref, 'linear', 'extrap');
else
    omega_grid = omega_grid(:);
    if numel(omega_grid) ~= numel(t_grid)
        error('omega_grid y su eje temporal deben tener la misma longitud.');
    end
    theta_grid = cumtrapz(t_grid, omega_grid);
    theta_grid = interp1(t_grid, theta_grid, t_ref, 'linear', 'extrap');
end

if isempty(omega_grid)
    omega_grid = gradient(theta_grid) ./ max(gradient(t_ref), eps);
else
    omega_grid = interp1(t_grid, omega_grid(:), t_ref, 'linear', 'extrap');
end
end

function voltage_scale = local_voltage_scale(cfg, t_ref)
voltage_scale = local_field(cfg, 'voltage_scale', []);
if isempty(voltage_scale)
    voltage_scale = ones(size(t_ref));
elseif isscalar(voltage_scale)
    voltage_scale = voltage_scale * ones(size(t_ref));
else
    voltage_t = local_field(cfg, 'voltage_scale_t', local_field(cfg, 't', t_ref));
    voltage_scale = interp1(voltage_t(:), voltage_scale(:), t_ref, ...
        'linear', 'extrap');
end
voltage_scale = max(voltage_scale(:), 0);
end

function local_validate_pll_out(pll_out)
if ~isstruct(pll_out) || ~isfield(pll_out, 't') || ...
        ~isfield(pll_out, 'omega_hat')
    error('pll_out debe ser struct con campos t y omega_hat.');
end
if numel(pll_out.t) ~= numel(pll_out.omega_hat)
    error('pll_out.t y pll_out.omega_hat deben tener igual longitud.');
end
if isfield(pll_out, 'theta_hat') && ~isempty(pll_out.theta_hat) && ...
        numel(pll_out.theta_hat) ~= numel(pll_out.t)
    error('pll_out.theta_hat debe tener igual longitud que pll_out.t.');
end
end

function value = local_field(s, name, default_value)
if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
    value = s.(name);
else
    value = default_value;
end
end

function y = local_wrap_to_pi(x)
y = mod(x + pi, 2*pi) - pi;
end
