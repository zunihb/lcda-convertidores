%% ANALYZE_NPP_PV_MIMO_FREQUENCY
% Extension E6: analisis MIMO en frecuencia del modelo promedio NPP FV.
%
% Flujo de lectura:
%   1) Linealiza el modelo promedio en q_s = +5 kVAr y q_s = -5 kVAr.
%   2) Calcula H(jw), AGR dinamico, valores singulares y condicion.
%   3) Compara planta base y planta desacoplada con Kd = inv(H(0)).
%   4) Exporta figura compacta y resumen numerico para el manual LCDA.

clear; close all; clc;

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'frequency_mimo');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
ops = [
    local_operating_point_from_refs(cfg.Ps_ref, 5e3, cfg.Vdc_ref, cfg)
    local_operating_point_from_refs(cfg.Ps_ref, -5e3, cfg.Vdc_ref, cfg)
];

cases = cell(numel(ops), 1);
summary = table();
for k = 1:numel(ops)
    cases{k} = local_frequency_case(ops(k), cfg);
    summary = [summary; local_case_summary(cases{k})]; %#ok<AGROW>
end

writetable(summary, fullfile(out_dir, 'mimo_frequency_summary.csv'));
writetable(summary, fullfile(selected_csv_dir, 'mimo_frequency_summary.csv'));

fig = local_plot_e6(cases, cfg);
local_save_selected(fig, fig_dir, selected_fig_dir, ...
    'mimo_frequency_e6.png');

fprintf('Extension E6 generada en:\n  %s\n', fig_dir);
disp(summary);

function cfg = local_default_config()
cfg.Rs = 0.5;
cfg.Ls = 15e-3;
cfg.Cdc = 47e-3;
cfg.Ldc = 50e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Ps_ref = 0;
cfg.Vdc_ref = 650;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.m_fis_max = 2/sqrt(3);
cfg.w = logspace(-3, 4, 800);
cfg.low_w = 1e-1;
cfg.cross_w = 2*pi*50;
end

function op = local_operating_point_from_refs(Ps, Qs, Vdc, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [Ps; Qs];
isd = i_dq(1);
isq = i_dq(2);

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/Vdc;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/Vdc;
p_pv_req = Vdc*(0.5*(md*isd + mq*isq) + Vdc/cfg.Rdc);
[ipv, pv_ok] = local_low_current_pv_solution(p_pv_req, cfg);

if pv_ok
    vpv = local_pv_voltage(ipv, cfg);
    mb = 1 - vpv/Vdc;
else
    vpv = nan;
    mb = nan;
end

op.Ps = Ps;
op.Qs = Qs;
op.Vdc = Vdc;
op.Isd = isd;
op.Isq = isq;
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.Md = md;
op.Mq = mq;
op.Mb = mb;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.feasible = pv_ok && ipv > 0 && ipv < cfg.Ipv_max && ...
    mb >= 0 && mb <= 1 && op.mnorm <= cfg.m_fis_max;
op.label = local_q_label(Qs);
end

function [A, B, C, D] = local_linearize_plant(op, cfg)
isd = op.Isd;
isq = op.Isq;
ipv = op.Ipv;
vdc = op.Vdc;
md = op.Md;
mq = op.Mq;
mb = op.Mb;
g_pv = -cfg.k_pv/(cfg.Ipv_max - ipv);

A = [ -cfg.Rs/cfg.Ls,       cfg.ws,          md/(2*cfg.Ls),                  0;
      -cfg.ws,             -cfg.Rs/cfg.Ls,   mq/(2*cfg.Ls),                  0;
      -md/(2*cfg.Cdc),     -mq/(2*cfg.Cdc), -1/(cfg.Rdc*cfg.Cdc),    (1-mb)/cfg.Cdc;
       0,                   0,              -(1-mb)/cfg.Ldc,        g_pv/cfg.Ldc ];

B = [ vdc/(2*cfg.Ls),       0,                    0;
      0,                    vdc/(2*cfg.Ls),       0;
     -isd/(2*cfg.Cdc),     -isq/(2*cfg.Cdc),     -ipv/cfg.Cdc;
      0,                    0,                    vdc/cfg.Ldc ];

C = [1 0 0 0;
     0 1 0 0;
     0 0 0 1];
D = zeros(3, 3);
end

function out = local_frequency_case(op, cfg)
[A, B, C, D] = local_linearize_plant(op, cfg);
H0 = -C*(A\B) + D;
Kd = H0\eye(size(H0));

nw = numel(cfg.w);
nout = size(C, 1);
H = zeros(nout, nout, nw);
Hd = zeros(nout, nout, nw);
RGA = zeros(nout, nout, nw);
RGAd = zeros(nout, nout, nw);
sigma = zeros(nout, nw);
sigmad = zeros(nout, nw);
cond_h = zeros(1, nw);
cond_hd = zeros(1, nw);
eig_h = zeros(nout, nw);
eig_hd = zeros(nout, nw);

I = eye(size(A));
for k = 1:nw
    jw = 1i*cfg.w(k);
    Hk = C*((jw*I - A)\B) + D;
    Hdk = Hk*Kd;
    H(:, :, k) = Hk;
    Hd(:, :, k) = Hdk;
    RGA(:, :, k) = local_rga(Hk);
    RGAd(:, :, k) = local_rga(Hdk);
    sigma(:, k) = svd(Hk);
    sigmad(:, k) = svd(Hdk);
    cond_h(k) = sigma(1, k)/max(sigma(end, k), eps);
    cond_hd(k) = sigmad(1, k)/max(sigmad(end, k), eps);
    eig_h(:, k) = eig(Hk);
    eig_hd(:, k) = eig(Hdk);
end

out.op = op;
out.A = A;
out.B = B;
out.C = C;
out.D = D;
out.H0 = H0;
out.Kd = Kd;
out.w = cfg.w;
out.H = H;
out.Hd = Hd;
out.RGA = RGA;
out.RGAd = RGAd;
out.sigma = sigma;
out.sigmad = sigmad;
out.cond_h = cond_h;
out.cond_hd = cond_hd;
out.eig_h = eig_h;
out.eig_hd = eig_hd;
out.label = string(op.label);
out.rga_offdiag = local_offdiag_norm(RGA);
out.rga_offdiag_d = local_offdiag_norm(RGAd);
end

function L = local_rga(H)
L = H .* transpose(inv(H));
end

function y = local_offdiag_norm(RGA)
n = size(RGA, 1);
mask = ~eye(n);
y = zeros(1, size(RGA, 3));
for k = 1:size(RGA, 3)
    R = abs(RGA(:, :, k));
    y(k) = norm(R(mask), 2);
end
end

function summary = local_case_summary(data)
idx_low = local_nearest(data.w, data.w(1));
idx_1hz = local_nearest(data.w, 2*pi);
idx_50hz = local_nearest(data.w, 2*pi*50);
idx_1khz = local_nearest(data.w, 2*pi*1000);

case_name = data.label;
qs_kvar = data.op.Qs/1e3;
mnorm_fis = data.op.mnorm;
h0_cond = cond(data.H0);
kd_inf_norm = norm(data.Kd, inf);
rga_offdiag_low = data.rga_offdiag(idx_low);
rga_offdiag_dec_low = data.rga_offdiag_d(idx_low);
rga_offdiag_1hz = data.rga_offdiag(idx_1hz);
rga_offdiag_dec_1hz = data.rga_offdiag_d(idx_1hz);
rga_offdiag_50hz = data.rga_offdiag(idx_50hz);
rga_offdiag_dec_50hz = data.rga_offdiag_d(idx_50hz);
cond_low = data.cond_h(idx_low);
cond_dec_low = data.cond_hd(idx_low);
cond_1hz = data.cond_h(idx_1hz);
cond_dec_1hz = data.cond_hd(idx_1hz);
cond_50hz = data.cond_h(idx_50hz);
cond_dec_50hz = data.cond_hd(idx_50hz);
cond_1khz = data.cond_h(idx_1khz);
cond_dec_1khz = data.cond_hd(idx_1khz);

summary = table(case_name, qs_kvar, mnorm_fis, h0_cond, kd_inf_norm, ...
    rga_offdiag_low, rga_offdiag_dec_low, rga_offdiag_1hz, ...
    rga_offdiag_dec_1hz, rga_offdiag_50hz, rga_offdiag_dec_50hz, ...
    cond_low, cond_dec_low, cond_1hz, cond_dec_1hz, cond_50hz, ...
    cond_dec_50hz, cond_1khz, cond_dec_1khz);
end

function idx = local_nearest(x, value)
[~, idx] = min(abs(x - value));
end

function fig = local_plot_e6(cases, cfg)
c = local_palette();
fig = figure('Name','E6 analisis MIMO en frecuencia', 'Color','w', ...
    'Position',[70 70 1280 900]);
tiledlayout(2, 2, 'Padding','compact', 'TileSpacing','compact');

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    data = cases{i};
    color = local_case_color(data, c);
    loglog(data.w/(2*pi), data.rga_offdiag, '-', 'Color', color, ...
        'LineWidth', 1.7, 'DisplayName', data.label + " base");
    loglog(data.w/(2*pi), data.rga_offdiag_d, '--', 'Color', color, ...
        'LineWidth', 1.7, 'DisplayName', data.label + " Kd");
end
xline(cfg.fs, ':', 'Color', c.ref, 'HandleVisibility','off');
xlim([cfg.w(1), cfg.w(end)]/(2*pi));
set(gca, 'XScale','log', 'YScale','log');
xlabel('f [Hz]');
ylabel('$\|\Lambda_{off}\|_2$', 'Interpreter','latex');
title('Acoplamiento AGR fuera de diagonal');
legend('Location','southoutside', 'Interpreter','none', 'NumColumns', 2);
local_style_axes();

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    data = cases{i};
    color = local_case_color(data, c);
    loglog(data.w/(2*pi), data.sigma(1, :), '-', 'Color', color, ...
        'LineWidth', 1.6, 'DisplayName', data.label + " sigma max");
    loglog(data.w/(2*pi), data.sigma(end, :), ':', 'Color', color, ...
        'LineWidth', 1.6, 'DisplayName', data.label + " sigma min");
end
xline(cfg.fs, ':', 'Color', c.ref, 'HandleVisibility','off');
xlim([cfg.w(1), cfg.w(end)]/(2*pi));
set(gca, 'XScale','log', 'YScale','log');
xlabel('f [Hz]');
ylabel('$\sigma(H)$', 'Interpreter','latex');
title('Valores singulares de planta base');
legend('Location','southoutside', 'Interpreter','none', 'NumColumns', 2);
local_style_axes();

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    data = cases{i};
    color = local_case_color(data, c);
    loglog(data.w/(2*pi), data.cond_h, '-', 'Color', color, ...
        'LineWidth', 1.7, 'DisplayName', data.label + " base");
    loglog(data.w/(2*pi), data.cond_hd, '--', 'Color', color, ...
        'LineWidth', 1.7, 'DisplayName', data.label + " Kd");
end
xline(cfg.fs, ':', 'Color', c.ref, 'HandleVisibility','off');
xlim([cfg.w(1), cfg.w(end)]/(2*pi));
set(gca, 'XScale','log', 'YScale','log');
xlabel('f [Hz]');
ylabel('$\kappa$', 'Interpreter','latex');
title('Condicionamiento MIMO');
legend('Location','southoutside', 'Interpreter','none', 'NumColumns', 2);
local_style_axes();

nexttile; hold on; grid on; box on;
for i = 1:numel(cases)
    data = cases{i};
    color = local_case_color(data, c);
    plot(real(data.eig_h(:)), imag(data.eig_h(:)), '.', 'Color', ...
        local_lighten(color, 0.25), 'MarkerSize', 7, ...
        'DisplayName', data.label + " base");
    plot(real(data.eig_hd(:)), imag(data.eig_hd(:)), '.', 'Color', ...
        color, 'MarkerSize', 7, 'DisplayName', data.label + " Kd");
end
xline(0, '--', 'Color', c.ref, 'HandleVisibility','off');
yline(0, ':', 'Color', c.aux, 'HandleVisibility','off');
xlabel('Re\{\mu_i(j\omega)\}');
ylabel('Im\{\mu_i(j\omega)\}');
title('Lugar caracteristico: H y H K_d');
legend('Location','southoutside', 'Interpreter','none', 'NumColumns', 2);
local_style_axes();

sgtitle('Extension E6 - AGR, valores singulares y lugar caracteristico', ...
    'FontWeight','bold');
end

function color = local_case_color(data, c)
if data.op.Qs >= 0
    color = c.cap;
else
    color = c.ind;
end
end

function [ipv, ok] = local_low_current_pv_solution(Ppv_req, cfg)
ipv = nan;
ok = false;
if Ppv_req <= 0
    return;
end
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, ...
    0.999999*cfg.Ipv_max);
Pmax = local_pv_power(ipv_mpp, cfg);
if Ppv_req > Pmax
    return;
end
upper = max(ipv_mpp - 1e-9, 1e-9);
try
    ipv = fzero(@(i) local_pv_power(i, cfg) - Ppv_req, [0, upper]);
    ok = isfinite(ipv);
catch
    ok = false;
end
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', Qs/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function c = local_palette()
c.cap = [0.00 0.45 0.95];
c.ind = [0.95 0.45 0.10];
c.ref = [0.10 0.10 0.10];
c.aux = [0.45 0.45 0.45];
end

function out = local_lighten(color, factor)
out = color + factor*(1 - color);
end

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
path_out = fullfile(fig_dir, file_name);
local_export(fig, path_out);
copyfile(path_out, fullfile(selected_fig_dir, file_name));
end

function local_export(fig, path_out)
drawnow limitrate;
axes_list = findall(fig, 'Type', 'axes');
for idx = 1:numel(axes_list)
    axes_list(idx).Toolbar.Visible = 'off';
end
exportgraphics(fig, path_out, 'Resolution', 220);
end

function local_style_axes()
set(gca, 'FontName','Times New Roman', 'FontSize',10, 'LineWidth',0.8);
end

function local_mkdir(path_in)
if ~exist(path_in, 'dir')
    mkdir(path_in);
end
end
