%% ========================================================================
%  RUN_NPP_PV_DECOUPLER_CONTROL
%  Control integral MIMO con desacoplador estatico para NPP + panel FV.
%  Modelo promedio en ejes dq.
%
%  Este archivo hace:
%    1) Calcula los puntos de operacion 1 y 2: q_s = 5 kVAr y q_s = 2 kVAr.
%    2) Linealiza en el punto 1.
%    3) Calcula H0 = -C*A^(-1)*B + D y Kd = inv(H0).
%    4) Determina k_cr buscando el cruce de polos del sistema aumentado.
%    5) Simula el inciso D con k_c = 3/4*k_cr y con k_c = k_cr.
%    6) Compara respuesta con desacoplador y sin desacoplador.
%
%  Estados de planta:
%       x = [i_s^d, i_s^q, v_dc, i_PV]^T
%
%  Entradas manipuladas:
%       m = [m_r^d, m_r^q, m_b]^T
%
%  Salidas controladas:
%       y = [i_s^d, i_s^q, i_PV]^T
%
%  Control usado:
%       m = Kmap*y_r
%       dot(y_r) = k_c*(y_ref - y)
%
%  Para el caso con desacoplador:    Kmap = Kd
%  Para el caso sin desacoplador:    Kmap = eye(3)
%
%  Uso LCDA:
%       run_npp_pv_decoupler_control
%
%  Las figuras se exportan a:
%       outputs/decoupler_control/figures
%% ========================================================================

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
out_dir = fullfile(root_dir, 'outputs', 'decoupler_control');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);

%% ========================== 1) Parametros ===============================
par = default_params_CEM();

% Puntos pedidos por el enunciado:
% 1) q_s = 5 kVAr capacitivo, minima corriente de panel
% 2) q_s = 2 kVAr capacitivo, minima corriente de panel
op1 = operating_point_from_qs(5e3, "min", par);
op2 = operating_point_from_qs(2e3, "min", par);

fprintf('\n============================================================\n');
fprintf('PUNTOS DE OPERACION USADOS EN C y D\n');
fprintf('Convencion: q_s > 0 capacitivo, Vsd = 220*sqrt(3), Vsq = 0\n');
fprintf('============================================================\n');
print_operating_point('Punto 1: q_s = 5 kVAr', op1, par);
print_operating_point('Punto 2: q_s = 2 kVAr', op2, par);

%% ===================== 2) Linealizacion punto 1 =========================
[A, B, Cy, D] = linearize_plant_dq(op1.x, op1.m, par);

% Ganancia estatica desde Delta m hacia Delta y:
% H(s) = C*(sI-A)^(-1)*B + D
% H(0) = -C*A^(-1)*B + D
H0 = -Cy*(A\B) + D;
Kd = H0\eye(3);      % equivalente numerico a inv(H0), pero mas robusto

fprintf('\n============================================================\n');
fprintf('INCISO C: MATRICES DEL MODELO LINEAL EN EL PUNTO 1\n');
fprintf('============================================================\n');
fprintf('A = \n'); disp(A);
fprintf('B = \n'); disp(B);
fprintf('C = \n'); disp(Cy);
fprintf('D = \n'); disp(D);
fprintf('H0 = -C*A^(-1)*B + D = \n'); disp(H0);
fprintf('Kd = inv(H0) = \n'); disp(Kd);
fprintf('Chequeo H0*Kd, deberia ser I:\n'); disp(H0*Kd);

%% ====================== 3) Determinar k_cr ==============================
% Sistema aumentado para el controlador integral:
%
%   Delta dot(x)   = A Delta x + B Kd Delta y_r
%   Delta dot(y_r) = -k_c C Delta x - k_c D Kd Delta y_r
%
%   Acl(k_c) = [ A        B*Kd
%               -k_c*C   -k_c*D*Kd ]
%
% Criterio de Lyapunov para LTI:
%   Acl Hurwitz <=> existe P = P' > 0 tal que Acl'*P + P*Acl = -I.
% La frontera marginal ocurre cuando algun polo llega al eje imaginario.

[kcr, scan] = find_kcrit(A, B, Cy, D, Kd);

kc_estable = 0.75*kcr;
Acl_estable = closed_loop_matrix(A, B, Cy, D, Kd, kc_estable);
Acl_critico = closed_loop_matrix(A, B, Cy, D, Kd, kcr);

[okLyap, minEigP] = lyapunov_hurwitz_check(Acl_estable);

fprintf('\n============================================================\n');
fprintf('INCISO C: RESULTADO DE k_cr\n');
fprintf('============================================================\n');
fprintf('k_cr = %.10g\n', kcr);
fprintf('3/4*k_cr = %.10g\n', kc_estable);
fprintf('max(real(eig(Acl(3/4*kcr)))) = %.6e\n', max(real(eig(Acl_estable))));
fprintf('max(real(eig(Acl(kcr))))     = %.6e\n', max(real(eig(Acl_critico))));
fprintf('Chequeo Lyapunov con Q=I para 3/4*kcr: ok=%d, min(eig(P))=%.6e\n', okLyap, minEigP);

fprintf('\nPolos con k_c = 3/4*k_cr:\n'); disp(eig(Acl_estable));
fprintf('Polos con k_c = k_cr:\n'); disp(eig(Acl_critico));

plot_inciso_C(scan, A, B, Cy, D, Kd, kcr, kc_estable);

%% =========================== 4) Simulaciones D ==========================
% Simulacion desde 0 a 500 ms. Parte exactamente en S.S. en el punto 1.
% En t = 20 ms, la referencia cambia al punto 2.

tEnd  = 0.5;      % [s]
tStep = 0.020;    % [s]

% Con desacoplador, ganancia estable 3/4*kcr
sim_dec_075 = simulate_closed_loop('CON desacoplador, k_c = 3/4 k_{cr}', ...
                                  Kd, kc_estable, op1, op2, par, tEnd, tStep);

% Con desacoplador, ganancia critica kcr
sim_dec_100 = simulate_closed_loop('CON desacoplador, k_c = k_{cr}', ...
                                  Kd, kcr, op1, op2, par, tEnd, tStep);

% Sin desacoplador, usando la misma ganancia 3/4*kcr para comparar
% Ojo: este caso NO esta normalizado por H0. Sirve como comparacion didactica.
Ksin = eye(3);
sim_sin_075 = simulate_closed_loop('SIN desacoplador, k_c = 3/4 k_{cr}', ...
                                  Ksin, kc_estable, op1, op2, par, tEnd, tStep);

%% ============================= 5) Graficos D ============================
plot_case_full(sim_dec_075, op1, op2, tStep, ...
    'Inciso D: CON desacoplador, k_c = 3/4 k_{cr}');

plot_case_full(sim_dec_100, op1, op2, tStep, ...
    'Inciso D: CON desacoplador, k_c = k_{cr}');

plot_comparison_dec_vs_no(sim_dec_075, sim_sin_075, op1, op2, tStep, ...
    'Comparacion: con desacoplador vs sin desacoplador, k_c = 3/4 k_{cr}');

export_open_figures(fig_dir);

fprintf('\n============================================================\n');
fprintf('SIMULACIONES FINALIZADAS\n');
fprintf('Figuras generadas:\n');
fprintf('  1) Inciso C: barrido de k_c y polos.\n');
fprintf('  2) Inciso D: con desacoplador y k_c = 3/4*k_cr.\n');
fprintf('  3) Inciso D: con desacoplador y k_c = k_cr.\n');
fprintf('  4) Comparacion con/sin desacoplador.\n');
fprintf('Figuras exportadas en:\n  %s\n', fig_dir);
fprintf('============================================================\n');

%% ========================================================================
%                         FUNCIONES LOCALES
%% ========================================================================

function par = default_params_CEM()
    par.Ls  = 15e-3;
    par.Rs  = 0.5;
    par.Cdc = 47e-3;
    par.Ldc = 50e-3;
    par.Rdc = 2000;

    par.fs = 50;
    par.ws = 2*pi*par.fs;

    par.Vpv_max = 360;
    par.Ipv_max = 8;
    par.k_pv    = 50;

    par.Vdc_ref = 650;
    par.Vs_rms_phase = 220;
    par.Vsd = par.Vs_rms_phase*sqrt(3);  % invariante en potencia
    par.Vsq = 0;
    par.Ps_ref = 0;

    % Limite fisico con inyeccion de tercer armonico
    par.m_phys_max = 2/sqrt(3);

    % Opciones de simulacion
    par.use_saturation = false;    % false para reproducir teoria lineal/no lineal promedio
    par.max_step = 1e-4;
    par.rel_tol = 1e-8;
    par.abs_tol = 1e-9;
end

function op = operating_point_from_qs(Qs, branch, par)
    % Calcula equilibrio para Vdc fijo, Ps=0 y Qs capacitivo positivo.

    Vsd = par.Vsd;
    Vsq = par.Vsq;
    Ps  = par.Ps_ref;
    Vdc = par.Vdc_ref;

    % Potencias en marco invariante:
    % Ps = Vsd*isd + Vsq*isq
    % Qs = Vsq*isd - Vsd*isq
    A_pq = [Vsd, Vsq;
            Vsq, -Vsd];
    i_dq = A_pq \ [Ps; Qs];
    isd = i_dq(1);
    isq = i_dq(2);

    % Moduladoras del inversor imponiendo dot(isd)=dot(isq)=0
    mrd = 2*(Vsd + par.Rs*isd - par.ws*par.Ls*isq)/Vdc;
    mrq = 2*(Vsq + par.Rs*isq + par.ws*par.Ls*isd)/Vdc;

    % Potencia requerida por el panel en equilibrio
    P_loss_AC = par.Rs*(isd^2 + isq^2);
    P_loss_DC = Vdc^2/par.Rdc;
    Ppv_req = Ps + P_loss_AC + P_loss_DC;

    % Resolver ramas del panel FV
    Ipv_mpp = fminbnd(@(i) -pv_power(i, par), 0, 0.999999*par.Ipv_max);
    Ppv_max = pv_power(Ipv_mpp, par);

    if Ppv_req > Ppv_max
        error('La potencia requerida %.4f W excede Ppv_max %.4f W.', Ppv_req, Ppv_max);
    end

    f = @(i) pv_power(i, par) - Ppv_req;
    tol = 1e-9;

    i_low = fzero(f, [0, max(Ipv_mpp - tol, tol)]);
    i_high = fzero(f, [min(Ipv_mpp + tol, 0.999*par.Ipv_max), 0.999999*par.Ipv_max]);

    if branch == "min"
        ipv = i_low;
    elseif branch == "max"
        ipv = i_high;
    else
        error('branch debe ser "min" o "max".');
    end

    vpv = pv_voltage(ipv, par);
    mb = 1 - vpv/Vdc;

    op.Qs = Qs;
    op.Ps = Ps;
    op.x  = [isd; isq; Vdc; ipv];
    op.m  = [mrd; mrq; mb];
    op.y  = [isd; isq; ipv];
    op.vs = [Vsd; Vsq];
    op.vpv = vpv;
    op.Ppv = Ppv_req;
    op.mnorm_phys = sqrt(2/3)*sqrt(mrd^2 + mrq^2);
    op.branch = branch;
end

function print_operating_point(name, op, par)
    fprintf('\n%s\n', name);
    fprintf('  i_s^d = %+12.6f A\n', op.x(1));
    fprintf('  i_s^q = %+12.6f A\n', op.x(2));
    fprintf('  v_dc  = %+12.6f V\n', op.x(3));
    fprintf('  i_PV  = %+12.6f A\n', op.x(4));
    fprintf('  m_r^d = %+12.6f\n', op.m(1));
    fprintf('  m_r^q = %+12.6f\n', op.m(2));
    fprintf('  m_b   = %+12.6f\n', op.m(3));
    fprintf('  v_PV  = %+12.6f V\n', op.vpv);
    fprintf('  P_PV  = %+12.6f W\n', op.Ppv);
    fprintf('  q_s   = %+12.6f kVAr\n', op.Qs/1e3);
    fprintf('  sqrt(2/3)||m_r^{dq}|| = %.6f, limite = %.6f\n', ...
        op.mnorm_phys, par.m_phys_max);
end

function [A, B, Cy, D, E] = linearize_plant_dq(x, m, par)
    isd = x(1);
    isq = x(2);
    vdc = x(3);
    ipv = x(4);

    md = m(1);
    mq = m(2);
    mb = m(3);

    A = [ -par.Rs/par.Ls,       par.ws,          md/(2*par.Ls),                  0;
          -par.ws,             -par.Rs/par.Ls,   mq/(2*par.Ls),                  0;
          -md/(2*par.Cdc),     -mq/(2*par.Cdc), -1/(par.Rdc*par.Cdc),    (1-mb)/par.Cdc;
           0,                   0,              -(1-mb)/par.Ldc,       -par.k_pv/(par.Ldc*(par.Ipv_max - ipv)) ];

    B = [ vdc/(2*par.Ls),       0,                    0;
          0,                    vdc/(2*par.Ls),       0;
         -isd/(2*par.Cdc),     -isq/(2*par.Cdc),     -ipv/par.Cdc;
          0,                    0,                    vdc/par.Ldc ];

    % Perturbaciones de red [v_s^d, v_s^q]^T
    E = [ -1/par.Ls, 0;
           0,       -1/par.Ls;
           0,        0;
           0,        0 ];

    % Salidas controladas: y = [i_s^d, i_s^q, i_PV]^T
    Cy = [1 0 0 0;
          0 1 0 0;
          0 0 0 1];

    D = zeros(3,3);
end

function dx = plant_dq_rhs(x, m, par)
    isd = x(1);
    isq = x(2);
    vdc = x(3);
    ipv = x(4);

    md = m(1);
    mq = m(2);
    mb = m(3);

    vpv = pv_voltage(ipv, par);

    dx = zeros(4,1);
    dx(1) = par.ws*isq - (par.Rs/par.Ls)*isd + (md*vdc/2 - par.Vsd)/par.Ls;
    dx(2) = -par.ws*isd - (par.Rs/par.Ls)*isq + (mq*vdc/2 - par.Vsq)/par.Ls;
    dx(3) = ((1-mb)*ipv - 0.5*(md*isd + mq*isq) - vdc/par.Rdc)/par.Cdc;
    dx(4) = (vpv - (1-mb)*vdc)/par.Ldc;
end

function Acl = closed_loop_matrix(A, B, Cy, D, Kmap, kc)
    Acl = [ A,          B*Kmap;
           -kc*Cy,     -kc*D*Kmap ];
end

function a = spectral_abscissa(A, B, Cy, D, Kmap, kc)
    Acl = closed_loop_matrix(A, B, Cy, D, Kmap, kc);
    a = max(real(eig(Acl)));
end

function [kcr, scan] = find_kcrit(A, B, Cy, D, Kmap)
    kgrid = logspace(-6, 6, 2500);
    alpha = zeros(size(kgrid));

    for k = 1:numel(kgrid)
        alpha(k) = spectral_abscissa(A, B, Cy, D, Kmap, kgrid(k));
    end

    idx = find(alpha(1:end-1) < 0 & alpha(2:end) >= 0, 1, 'first');

    if isempty(idx)
        warning('No se encontro cruce marginal en el rango de k_c buscado.');
        kcr = NaN;
    else
        fun = @(kc) spectral_abscissa(A, B, Cy, D, Kmap, kc);
        kcr = fzero(fun, [kgrid(idx), kgrid(idx+1)]);
    end

    scan.k = kgrid;
    scan.alpha = alpha;
end

function [ok, minEigP] = lyapunov_hurwitz_check(Acl)
    % Resuelve Acl'*P + P*Acl = -I mediante producto de Kronecker.
    % Si P=P'>0, entonces Acl es Hurwitz bajo Q=I.
    n = size(Acl,1);
    Q = eye(n);
    L = kron(eye(n), Acl') + kron(Acl', eye(n));
    vecP = -L\Q(:);
    P = reshape(vecP, n, n);
    P = 0.5*(P + P');
    eigP = eig(P);
    minEigP = min(real(eigP));
    ok = minEigP > 1e-8;
end

function sim = simulate_closed_loop(name, Kmap, kc, op1, op2, par, tEnd, tStep)
    % Condicion inicial exacta en equilibrio 1.
    % Como m = Kmap*y_r, se escoge y_r0 = Kmap\m1.
    yr0 = Kmap\op1.m;
    z0 = [op1.x; yr0];

    opts = odeset('RelTol', par.rel_tol, ...
                  'AbsTol', par.abs_tol, ...
                  'MaxStep', par.max_step);

    rhs = @(t,z) closed_loop_rhs(t, z, Kmap, kc, op1, op2, par, tStep);
    [t,z] = ode15s(rhs, [0 tEnd], z0, opts);

    sim.name = name;
    sim.Kmap = Kmap;
    sim.kc = kc;
    sim.t = t;
    sim.z = z;
    sim = postprocess_sim(sim, op1, op2, par, tStep);
end

function dz = closed_loop_rhs(t, z, Kmap, kc, op1, op2, par, tStep)
    x = z(1:4);
    yr = z(5:7);

    if t < tStep
        yref = op1.y;
    else
        yref = op2.y;
    end

    y = [x(1); x(2); x(4)];
    m = Kmap*yr;

    if par.use_saturation
        m = apply_simple_saturation(m, par);
    end

    dx = plant_dq_rhs(x, m, par);
    dyr = kc*(yref - y);

    dz = [dx; dyr];
end

function m_sat = apply_simple_saturation(m, par)
    % Saturacion opcional simple. Por defecto esta desactivada.
    % Se escala [md,mq] si su norma fisica supera 2/sqrt(3), y se limita mb a [0,1].
    md = m(1);
    mq = m(2);
    mb = m(3);
    norm_phys = sqrt(2/3)*sqrt(md^2 + mq^2);

    if norm_phys > par.m_phys_max
        scale = par.m_phys_max/norm_phys;
        md = md*scale;
        mq = mq*scale;
    end

    mb = min(max(mb, 0), 1);
    m_sat = [md; mq; mb];
end

function sim = postprocess_sim(sim, op1, op2, par, tStep)
    t = sim.t;
    z = sim.z;
    N = numel(t);

    x  = z(:,1:4);
    yr = z(:,5:7);

    m = zeros(N,3);
    y = zeros(N,3);
    yref = zeros(N,3);
    vs = zeros(N,2);
    vpv = zeros(N,1);
    pPV = zeros(N,1);
    pL = zeros(N,1);
    qS = zeros(N,1);
    fp = zeros(N,1);
    mnorm = zeros(N,1);

    for k = 1:N
        if t(k) < tStep
            yref(k,:) = op1.y.';
        else
            yref(k,:) = op2.y.';
        end

        y(k,:) = [x(k,1), x(k,2), x(k,4)];
        mk = sim.Kmap*yr(k,:).';
        if par.use_saturation
            mk = apply_simple_saturation(mk, par);
        end
        m(k,:) = mk.';

        vs(k,:) = [par.Vsd, par.Vsq];
        vpv(k) = pv_voltage(x(k,4), par);
        pPV(k) = vpv(k)*x(k,4);

        % p_l se usa aqui como potencia activa de la red, equivalente a p_s
        pL(k) = par.Vsd*x(k,1) + par.Vsq*x(k,2);
        qS(k) = par.Vsq*x(k,1) - par.Vsd*x(k,2);
        fp(k) = pL(k)/(sqrt(pL(k)^2 + qS(k)^2) + eps);
        mnorm(k) = sqrt(2/3)*sqrt(m(k,1)^2 + m(k,2)^2);
    end

    sim.x = x;
    sim.yr = yr;
    sim.m = m;
    sim.y = y;
    sim.yref = yref;
    sim.vs = vs;
    sim.vpv = vpv;
    sim.pPV = pPV;
    sim.pL = pL;
    sim.qS = qS;
    sim.fp = fp;
    sim.mnorm = mnorm;
end

function v = pv_voltage(i, par)
    % Proteccion numerica del logaritmo.
    arg = 1 - i/par.Ipv_max;
    arg = max(arg, 1e-12);
    v = par.Vpv_max + par.k_pv*log(arg);
end

function p = pv_power(i, par)
    p = pv_voltage(i, par).*i;
end


function plot_inciso_C(scan, A, B, Cy, D, Kd, kcr, kc_estable)
    c = cem_palette();

    figure('Name','Inciso C: k_c critico y polos','Color','w','Position',[80 80 1250 760]);
    tiledlayout(2,2,'Padding','compact','TileSpacing','compact');

    poles075 = eig(closed_loop_matrix(A,B,Cy,D,Kd,kc_estable));
    poles100 = eig(closed_loop_matrix(A,B,Cy,D,Kd,kcr));

    nexttile; hold on; grid on; box on;
    zoom_idx = scan.k <= 1.35*kcr;
    plot(scan.k(zoom_idx), scan.alpha(zoom_idx), 'Color', c.pow, 'LineWidth', 2.0);
    yline(0,'--','Color',c.ref,'LineWidth',1.2);
    xline(kcr,'--','k_{cr}','Color',c.curr,'LineWidth',1.4, ...
        'LabelOrientation','horizontal','LabelVerticalAlignment','bottom');
    xline(kc_estable,'--','3/4 k_{cr}','Color',c.mod,'LineWidth',1.4, ...
        'LabelOrientation','horizontal','LabelVerticalAlignment','top');
    xlabel('k_c');
    ylabel('max Re{\lambda(A_{cl})}');
    title('Zoom del cruce de estabilidad');
    xlim([0, 1.35*kcr]);
    style_axes();

    nexttile; hold on; grid on; box on;
    plot(real(poles075), imag(poles075), 'o', 'Color', c.mod, ...
        'MarkerFaceColor', c.mod, 'LineWidth',1.4, 'MarkerSize',6);
    plot(real(poles100), imag(poles100), 'x', 'Color', c.curr, ...
        'LineWidth',1.8, 'MarkerSize',8);
    xline(0,'--','Color',c.ref,'LineWidth',1.2,'HandleVisibility','off');
    yline(0,':','Color',c.neutral,'HandleVisibility','off');
    [~, idx_marg] = max(imag(poles100));
    text(real(poles100(idx_marg)), imag(poles100(idx_marg)), '  par marginal', ...
        'Color', c.curr, 'FontSize', 10, 'VerticalAlignment', 'bottom');
    xlabel('Re{\lambda}');
    ylabel('Im{\lambda} [rad/s]');
    title('Polos de lazo cerrado aumentado');
    legend('3/4 k_{cr}','k_{cr}','Location','best');
    style_axes();

    nexttile; hold on; grid on; box on;
    semilogx(scan.k, scan.alpha, 'Color', c.pow, 'LineWidth', 1.9);
    yline(0,'--','Color',c.ref,'LineWidth',1.2);
    xline(kcr,'--','k_{cr}','Color',c.curr,'LineWidth',1.3, ...
        'LabelOrientation','horizontal','LabelVerticalAlignment','bottom');
    xline(kc_estable,'--','3/4 k_{cr}','Color',c.mod,'LineWidth',1.3, ...
        'LabelOrientation','horizontal','LabelVerticalAlignment','top');
    xlabel('k_c');
    ylabel('max Re{\lambda(A_{cl})}');
    title('Barrido global de k_c');
    style_axes();

    nexttile; hold on; grid on; box on;
    polesPlant = eig(A);
    plot(real(polesPlant), imag(polesPlant), 's', 'Color', c.neutral, ...
        'MarkerFaceColor', c.neutral, 'LineWidth',1.4, 'MarkerSize',6);
    xline(0,'--','Color',c.ref,'HandleVisibility','off');
    yline(0,':','Color',c.neutral);
    xlabel('Re{\lambda}');
    ylabel('Im{\lambda} [rad/s]');
    title('Polos de planta linealizada');
    text(0.05,0.15,sprintf('k_{cr} = %.6g\n3/4 k_{cr} = %.6g', kcr, kc_estable), ...
        'Units','normalized', 'FontSize',11, 'Color', c.curr, ...
        'BackgroundColor','w', 'EdgeColor',[0.85 0.85 0.85]);
    style_axes();
end

function plot_case_full(sim, op1, op2, tStep, figTitle)
    c = cem_palette();
    tms = sim.t*1e3;
    stepms = tStep*1e3;

    figure('Name',figTitle,'Color','w','Position',[30 30 1350 900]);
    tiledlayout(6,3,'Padding','compact','TileSpacing','compact');

    % Moduladoras: azul
    plot_tile(tms, sim.m(:,1), [], stepms, 'm_r^d', '', c.mod, c.ref);
    plot_tile(tms, sim.m(:,2), [], stepms, 'm_r^q', '', c.mod, c.ref);
    plot_tile(tms, sim.m(:,3), [], stepms, 'm_b', '', c.mod, c.ref);

    % Salidas virtuales del integrador/desacoplador: azul claro
    plot_tile(tms, sim.yr(:,1), [], stepms, 'y_r^d', '', c.mod2, c.ref);
    plot_tile(tms, sim.yr(:,2), [], stepms, 'y_r^q', '', c.mod2, c.ref);
    plot_tile(tms, sim.yr(:,3), [], stepms, 'y_r^b', '', c.mod2, c.ref);

    % Voltajes: verde
    plot_tile(tms, sim.vs(:,1), [], stepms, 'v_s^d [V]', '', c.volt, c.ref);
    plot_tile(tms, sim.vs(:,2), [], stepms, 'v_s^q [V]', '', c.volt, c.ref);
    plot_tile(tms, sim.x(:,3), [], stepms, 'v_{dc} [V]', '', c.volt2, c.ref);

    % Corrientes: rojo
    plot_yref_tile(tms, sim.y(:,1), sim.yref(:,1), stepms, 'i_s^d [A]', c.curr, c.ref);
    plot_yref_tile(tms, sim.y(:,2), sim.yref(:,2), stepms, 'i_s^q [A]', c.curr, c.ref);
    plot_yref_tile(tms, sim.y(:,3), sim.yref(:,3), stepms, 'i_{PV} [A]', c.curr, c.ref);

    % Voltaje PV y potencias: verde / naranjo
    plot_tile(tms, sim.vpv, [], stepms, 'v_{PV} [V]', '', c.volt, c.ref);
    plot_tile(tms, sim.pL, [], stepms, 'p_l = p_s [W]', '', c.pow, c.ref);
    plot_tile(tms, sim.pPV, [], stepms, 'p_{PV} [W]', '', c.pow, c.ref);

    % Factor de potencia, reactiva y norma de modulacion: naranjo / azul
    plot_tile(tms, sim.fp, [], stepms, 'fp', '', c.pow2, c.ref);
    plot_tile(tms, sim.qS/1e3, [], stepms, 'q_s [kVAr]', '', c.pow, c.ref);
    plot_tile(tms, sim.mnorm, [], stepms, 'sqrt(2/3)||m_r^{dq}||', '', c.mod, c.ref);

    sgtitle(figTitle, 'FontWeight','bold');

    fprintf('\n%s\n', figTitle);
    fprintf('  Referencia inicial y1 = [%.4f, %.4f, %.4f]^T\n', op1.y(1), op1.y(2), op1.y(3));
    fprintf('  Referencia final   y2 = [%.4f, %.4f, %.4f]^T\n', op2.y(1), op2.y(2), op2.y(3));
    fprintf('  Ultimo valor y(t_f)   = [%.4f, %.4f, %.4f]^T\n', sim.y(end,1), sim.y(end,2), sim.y(end,3));
end

function plot_comparison_dec_vs_no(simDec, simNo, op1, op2, tStep, figTitle)
    c = cem_palette();
    tmsD = simDec.t*1e3;
    tmsN = simNo.t*1e3;
    stepms = tStep*1e3;

    figure('Name',figTitle,'Color','w','Position',[50 50 1350 900]);
    tiledlayout(5,3,'Padding','compact','TileSpacing','compact');

    % Corrientes: rojo
    plot_cmp_tile(tmsD, simDec.y(:,1), tmsN, simNo.y(:,1), simDec.yref(:,1), stepms, 'i_s^d [A]', c.curr, c.curr2, c.ref);
    plot_cmp_tile(tmsD, simDec.y(:,2), tmsN, simNo.y(:,2), simDec.yref(:,2), stepms, 'i_s^q [A]', c.curr, c.curr2, c.ref);
    plot_cmp_tile(tmsD, simDec.y(:,3), tmsN, simNo.y(:,3), simDec.yref(:,3), stepms, 'i_{PV} [A]', c.curr, c.curr2, c.ref);

    % Voltajes y potencia activa: verde / naranjo
    plot_cmp_tile(tmsD, simDec.x(:,3), tmsN, simNo.x(:,3), [], stepms, 'v_{dc} [V]', c.volt, c.volt2, c.ref);
    plot_cmp_tile(tmsD, simDec.vpv, tmsN, simNo.vpv, [], stepms, 'v_{PV} [V]', c.volt, c.volt2, c.ref);
    plot_cmp_tile(tmsD, simDec.pL, tmsN, simNo.pL, [], stepms, 'p_l = p_s [W]', c.pow, c.pow2, c.ref);

    % Potencias y fp: naranjo
    plot_cmp_tile(tmsD, simDec.pPV, tmsN, simNo.pPV, [], stepms, 'p_{PV} [W]', c.pow, c.pow2, c.ref);
    plot_cmp_tile(tmsD, simDec.fp, tmsN, simNo.fp, [], stepms, 'fp', c.pow, c.pow2, c.ref);
    plot_cmp_tile(tmsD, simDec.qS/1e3, tmsN, simNo.qS/1e3, [], stepms, 'q_s [kVAr]', c.pow, c.pow2, c.ref);

    % Moduladoras: azul
    plot_cmp_tile(tmsD, simDec.m(:,1), tmsN, simNo.m(:,1), [], stepms, 'm_r^d', c.mod, c.mod2, c.ref);
    plot_cmp_tile(tmsD, simDec.m(:,2), tmsN, simNo.m(:,2), [], stepms, 'm_r^q', c.mod, c.mod2, c.ref);
    plot_cmp_tile(tmsD, simDec.m(:,3), tmsN, simNo.m(:,3), [], stepms, 'm_b', c.mod, c.mod2, c.ref);

    % Variables virtuales y_r: azul claro
    plot_cmp_tile(tmsD, simDec.yr(:,1), tmsN, simNo.yr(:,1), [], stepms, 'y_r^d', c.mod2, c.neutral, c.ref);
    plot_cmp_tile(tmsD, simDec.yr(:,2), tmsN, simNo.yr(:,2), [], stepms, 'y_r^q', c.mod2, c.neutral, c.ref);
    plot_cmp_tile(tmsD, simDec.yr(:,3), tmsN, simNo.yr(:,3), [], stepms, 'y_r^b', c.mod2, c.neutral, c.ref);

    sgtitle(figTitle, 'FontWeight','bold');

    fprintf('\n%s\n', figTitle);
    fprintf('  y inicial = [%.4f, %.4f, %.4f]^T\n', op1.y(1), op1.y(2), op1.y(3));
    fprintf('  y final ref = [%.4f, %.4f, %.4f]^T\n', op2.y(1), op2.y(2), op2.y(3));
    fprintf('  Con desacoplador, ultimo y = [%.4f, %.4f, %.4f]^T\n', simDec.y(end,1), simDec.y(end,2), simDec.y(end,3));
    fprintf('  Sin desacoplador, ultimo y = [%.4f, %.4f, %.4f]^T\n', simNo.y(end,1), simNo.y(end,2), simNo.y(end,3));
end

function plot_tile(t, y, y2, stepms, ttl, ylab, colorMain, colorRef)
    nexttile; hold on; grid on; box on;
    plot(t, y, 'Color', colorMain, 'LineWidth',1.7);
    if ~isempty(y2)
        plot(t, y2, '--', 'Color', colorRef, 'LineWidth',1.2);
    end
    xline(stepms,':','t = 20 ms','Color',[0.25 0.25 0.25], ...
        'HandleVisibility','off');
    xlabel('t [ms]');
    if isempty(ylab)
        ylabel(ttl);
    else
        ylabel(ylab);
    end
    title(ttl);
    style_axes();
end

function plot_yref_tile(t, y, yref, stepms, ttl, colorMain, colorRef)
    nexttile; hold on; grid on; box on;
    plot(t, y, 'Color', colorMain, 'LineWidth',1.7);
    plot(t, yref, '--', 'Color', colorRef, 'LineWidth',1.2);
    xline(stepms,':','t = 20 ms','Color',[0.25 0.25 0.25], ...
        'HandleVisibility','off');
    xlabel('t [ms]');
    ylabel(ttl);
    title(ttl);
    legend('medida','ref','Location','best');
    style_axes();
end

function plot_cmp_tile(tD, yD, tN, yN, yref, stepms, ttl, colorDec, colorNo, colorRef)
    nexttile; hold on; grid on; box on;
    plot(tD, yD, '-',  'Color', colorDec, 'LineWidth',1.7);
    plot(tN, yN, '--', 'Color', colorNo,  'LineWidth',1.5);
    if ~isempty(yref)
        plot(tD, yref, ':', 'Color', colorRef, 'LineWidth',1.2);
        legend('con K_d','sin K_d','ref','Location','best');
    else
        legend('con K_d','sin K_d','Location','best');
    end
    xline(stepms,':','Color',[0.25 0.25 0.25], ...
        'HandleVisibility','off');
    xlabel('t [ms]');
    ylabel(ttl);
    title(ttl);
    style_axes();
end

function c = cem_palette()
    % Paleta coherente para figuras tecnicas del modulo LCDA.
    %  - Moduladoras y variables virtuales: azul.
    %  - Voltajes: verde.
    %  - Corrientes: rojo.
    %  - Potencias y factor de potencia: naranjo.
    c.mod     = [0.00 0.45 0.95];   % azul principal      #0073F2
    c.mod2    = [0.20 0.60 0.95];   % azul claro          #3399F2
    c.volt    = [0.35 0.75 0.25];   % verde principal     #59BF40
    c.volt2   = [0.20 0.55 0.15];   % verde oscuro        #338C26
    c.curr    = [0.93 0.12 0.12];   % rojo principal      #ED1F1F
    c.curr2   = [0.90 0.05 0.10];   % rojo oscuro         #E60D1A
    c.pow     = [0.95 0.45 0.10];   % naranjo potencia    #F2731A
    c.pow2    = [0.93 0.69 0.13];   % naranjo/dorado      #EDB021
    c.ref     = [0.10 0.10 0.10];   % negro referencia    #1A1A1A
    c.neutral = [0.40 0.40 0.40];   % gris comparacion    #666666
end

function style_axes()
    ax = gca;
    set(ax, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
    grid(ax,'on');
    box(ax,'on');
end

function export_open_figures(fig_dir)
    figs = findall(0, 'Type', 'figure');
    figs = flipud(figs);
    for k = 1:numel(figs)
        fig = figs(k);
        axes_list = findall(fig, 'Type', 'axes');
        for idx = 1:numel(axes_list)
            axes_list(idx).Toolbar.Visible = 'off';
        end
        name = string(get(fig, 'Name'));
        if strlength(name) == 0
            name = "figure_" + k;
        end
        file_name = regexprep(lower(char(name)), '[^a-z0-9]+', '_');
        file_name = regexprep(file_name, '^_|_$', '');
        if isempty(file_name)
            file_name = sprintf('figure_%02d', k);
        end
        exportgraphics(fig, fullfile(fig_dir, [file_name '.png']), 'Resolution', 220);
    end
end

function local_mkdir(path_in)
    if ~exist(path_in, 'dir')
        mkdir(path_in);
    end
end
