function cfg = vspf_config(profile, discretization)
%VSPF_CONFIG Configuracion reproducible del candidato VSPF-PLL trifasico.
%   PROFILE: "paper128" o "bench1000".
%   DISCRETIZATION: "impulse_invariant" o "tustin_comparable".

% La estructura (detector dq, SGT y controlador de periodo) sigue a
% Carugati et al. Los articulos no tabulan a y K finales. Por ello, a se
% reconstruye desde el cero doble en 30 Hz y K se rediseña para tension en
% p.u. mediante una busqueda determinista documentada en README.md.

arguments
    profile (1,1) string {mustBeMember(profile,["paper128","bench1000"])}
    discretization (1,1) string {mustBeMember(discretization, ...
        ["impulse_invariant","tustin_comparable"])}
end

cfg.name = "VSPF_PLL_SGT";
cfg.profile = profile;
cfg.discretization = discretization;
cfg.f_nom_hz = 50.0;
cfg.zero_hz = 30.0;

switch profile
    case "paper128"
        cfg.Npll = 128;
        cfg.Nsgt = 64;
        cfg.Ts_nom = 1/(cfg.Npll*cfg.f_nom_hz); % 156.25 us a 50 Hz
        cfg.Ts_min = 100e-6;
        cfg.Ts_max = 400e-6;
        % Rediseño p.u. alrededor del valor -130 dB publicado para 100 V.
        cfg.K = 3.20e-5;
    case "bench1000"
        cfg.Npll = 1000;
        cfg.Nsgt = 500;
        cfg.Ts_nom = 20e-6;
        % Rango 45-65 Hz, apropiado para el banco y físicamente realizable.
        cfg.Ts_min = 1/(cfg.Npll*65.0);
        cfg.Ts_max = 1/(cfg.Npll*45.0);
        % Ganancia retunada para conservar dinámica en segundos al cambiar N.
        cfg.K = 6.80e-6;
end

wz = 2*pi*cfg.zero_hz;
switch discretization
    case "impulse_invariant"
        % Mapeo exponencial coherente con la realizacion publicada.
        cfg.a = exp(-wz*cfg.Ts_nom);
    case "tustin_comparable"
        % Variante separada: cero continuo mapeado por transformacion bilineal.
        cfg.a = (1 - 0.5*wz*cfg.Ts_nom)/(1 + 0.5*wz*cfg.Ts_nom);
        % Correccion leve y explicita para igualar la ganancia de baja frecuencia.
        cfg.K = cfg.K*((1-cfg.a)/(1-exp(-wz*cfg.Ts_nom)))^2;
end

cfg.lock_phase_rad = deg2rad(5.0);
cfg.mag_valid_min = 0.05;
cfg.timer_quantum_s = 0.0; % MATLAB ideal; use 1/150e6 para paridad F28335.
cfg.antiwindup = "back_calculation_to_applied_limit";
end
