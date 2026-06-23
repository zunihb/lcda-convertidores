% skeleton_fig_convertidor.m
% Esqueleto de figura de convertidor en formato IEEE/MDT.
% Convencion de color por magnitud fisica:
%   rojo = corrientes, verde = voltajes, azul = moduladoras, naranjo = potencias.
% Referencias en marron punteado, limites en gris.
% Copiar a la carpeta de la campania y rellenar los datos.

%% --- estilo base IEEE ---
set(groot, 'defaultAxesFontName','Times New Roman', ...
           'defaultTextFontName','Times New Roman', ...
           'defaultAxesFontSize',8, ...
           'defaultLineLineWidth',0.9);

%% --- paleta por magnitud ---
col.blue       = [0.000 0.447 0.741];   % moduladoras  (m_r^dqb, m_b, d_boost)
col.red        = [0.820 0.160 0.110];   % corrientes   (i_s, i_PV, i_a, i_D)
col.orange     = [0.930 0.460 0.120];   % potencias    (p_s, q_s, p_PV)
col.green      = [0.200 0.620 0.170];   % voltajes (tono fuerte)
col.lightgreen = [0.430 0.760 0.320];   % voltajes (v_dc, v_r,a)
col.gray       = [0.28 0.28 0.28];      % limites / saturacion
col.purp       = [0.494 0.184 0.556];   % norma de modulacion ||m||
col.brown      = [0.45 0.25 0.16];      % referencias punteadas (q*, p*)

% Color ESTANDAR de fase para trifasicas instantaneas (excepcion a la familia):
ph.a = [1 0 0];      % fase a -> rojo
ph.b = [0 0.6 0];    % fase b -> verde
ph.c = [0 0 1];      % fase c -> azul

%% --- ventana de tiempo centrada en el evento ---
% event_t : instante del evento [s];  pre/post en ms.
pre_ms = 60; post_ms = 100;
idx = t >= event_t - pre_ms/1000 & t <= event_t + post_ms/1000;
tms = (t(idx) - event_t)*1e3;        % eje: t - t_f [ms]
keep = 1:8:numel(tms);               % submuestreo para PDF liviano

%% --- FIGURA AC (lado de red), 5 paneles ---
fig = figure('Units','inches', 'Position',[1 1 7.16 4.85], 'Color','w');
tiledlayout(5,1, 'TileSpacing','compact', 'Padding','compact');

% (a) v_r,a e i_s,a superpuestas en p.u. (ver desfase)
ax = nexttile; hold(ax,'on'); box(ax,'on');
plot(ax, tms(keep), vra_pu(keep), 'Color', col.lightgreen);   % voltaje -> verde
plot(ax, tms(keep), ia_pu(keep),  'Color', col.red);          % corriente -> rojo
yline(ax, 0, '-', 'Color', [0.78 0.78 0.78], 'HandleVisibility','off');
ylabel(ax, {'$v_{r,a}$','$i_{s,a}$'}, 'Interpreter','latex');
legend(ax, {'$v_{r,a}$ [p.u.]','$i_{s,a}$ [p.u.]'}, 'Interpreter','latex', ...
       'Box','off', 'Location','northeast', 'Orientation','horizontal');
panel_label(ax, '(a)');

% (b) corrientes trifasicas -> color estandar de fase (a rojo, b verde, c azul)
ax = nexttile; hold(ax,'on'); box(ax,'on');
plot(ax, tms(keep), ia(keep), 'Color', ph.a);
plot(ax, tms(keep), ib(keep), 'Color', ph.b);
plot(ax, tms(keep), ic(keep), 'Color', ph.c);
ylabel(ax, '$i_s^{abc}$ [A]', 'Interpreter','latex');
legend(ax, {'$i_a$','$i_b$','$i_c$'}, 'Interpreter','latex', ...
       'Box','off', 'Location','northeast', 'Orientation','horizontal');
panel_label(ax, '(b)');

% (c) reactiva con referencia (marron punteado)
ax = nexttile; hold(ax,'on'); box(ax,'on');
plot(ax, tms(keep), q_kvar(keep), 'Color', col.orange);
plot(ax, tms(keep), qref(keep), ':', 'Color', col.brown, 'LineWidth',1.1);
ylabel(ax, '$q_s$ [kVAr]', 'Interpreter','latex');
panel_label(ax, '(c)');

% (d) activa con referencia
ax = nexttile; hold(ax,'on'); box(ax,'on');
plot(ax, tms(keep), ps_kw(keep), 'Color', col.orange);
plot(ax, tms(keep), pref_kw(keep), ':', 'Color', col.brown, 'LineWidth',1.1);
ylabel(ax, '$p_s$ [kW]', 'Interpreter','latex');
panel_label(ax, '(d)');

% (e) norma fisica de modulacion + limite
ax = nexttile; hold(ax,'on'); box(ax,'on');
plot(ax, tms(keep), mnorm(keep), 'Color', col.purp);
yline(ax, m_phys_max, '--', 'Color', col.gray, 'LineWidth',1.0);
ylabel(ax, '$\|m\|_{\mathrm{fis}}$', 'Interpreter','latex');
xlabel(ax, '$t-t_f$ [ms]', 'Interpreter','latex');
legend(ax, {'$\|m\|_{\mathrm{fis}}$','$2/\sqrt{3}$'}, 'Interpreter','latex', ...
       'Box','off', 'Location','northeast', 'Orientation','horizontal');
panel_label(ax, '(e)');

format_axes(fig, event_t, [min(tms) max(tms)]);
exportgraphics(fig, 'fig_convertidor_ac.pdf', 'ContentType','vector');
exportgraphics(fig, 'fig_convertidor_ac.png', 'Resolution',300);

%% =====================================================================
function panel_label(ax, txt)
    text(ax, 0.012, 0.82, txt, 'Units','normalized', ...
         'FontSize',8, 'FontWeight','normal');
end

function format_axes(fig, ~, xlimv)
    axs = flipud(findall(fig, 'Type','axes'));
    for k = 1:numel(axs)
        ax = axs(k);
        grid(ax,'on'); ax.GridAlpha = 0.24; ax.Layer = 'top'; ax.LineWidth = 0.6;
        xlim(ax, xlimv);
        xline(ax, 0, '--', '$t_f$', 'Interpreter','latex', ...
              'Color',[0.22 0.22 0.22], 'LabelVerticalAlignment','bottom');
    end
end
