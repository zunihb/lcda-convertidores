function chapter_pwm_npp_principle(section)
% CHAPTER_PWM_NPP_PRINCIPLE
% Figuras y metricas del capitulo PWM, portadoras y secuencia cero.
%
% Uso:
%   chapter_pwm_npp_principle
%   chapter_pwm_npp_principle("principle")
%   chapter_pwm_npp_principle("compare")
%   chapter_pwm_npp_principle("boost")
%   chapter_pwm_npp_principle("metrics")

if nargin < 1
    section = "all";
end
section = string(section);

root_dir = fileparts(mfilename('fullpath'));
npp_dir = fullfile(root_dir, '..', '..', '..');
converter_dir = fullfile(npp_dir, 'matlab', 'converter');
selected_dir = fullfile(npp_dir, 'results_selected');
selected_fig_dir = fullfile(selected_dir, 'figures');
selected_csv_dir = fullfile(selected_dir, 'csv');
out_dir = fullfile(root_dir, 'outputs', 'chapter_pwm');
fig_dir = fullfile(out_dir, 'figures');
local_mkdir(out_dir);
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_mkdir(selected_csv_dir);

cfg = local_default_config();
ops = [
    local_operating_point_from_qs(5e3, cfg)
    local_operating_point_from_qs(-5e3, cfg)
];
modes = ["third_harmonic", "minmax"];

if any(section == ["all", "principle"])
    figs = local_generate_principle_figures(ops(1), cfg);
    local_save_selected(figs(1), fig_dir, selected_fig_dir, ...
        'pwm_chain_npp_boost.png');
    local_save_selected(figs(2), fig_dir, selected_fig_dir, ...
        'pwm_carriers_phase_a.png');
    local_save_selected(figs(3), fig_dir, selected_fig_dir, ...
        'pwm_npp_states_voltages.png');
end

if any(section == ["all", "compare", "metrics"])
    avg_summary = local_average_metrics(ops, modes, cfg);
    writetable(avg_summary, fullfile(out_dir, 'pwm_average_metrics.csv'));
    writetable(avg_summary, fullfile(selected_csv_dir, ...
        'pwm_average_metrics.csv'));
    fig = local_plot_zero_sequence_comparison(ops, modes, cfg);
    local_save_selected(fig, fig_dir, selected_fig_dir, ...
        'pwm_zero_sequence_third_vs_minmax.png');
end

if any(section == ["all", "compare", "boost", "metrics"])
    addpath(converter_dir);
    cases = local_run_switched_cases(ops, modes, cfg);
end

if any(section == ["all", "boost"])
    fig = local_plot_boost_branch(cases, ops, modes, cfg);
    local_save_selected(fig, fig_dir, selected_fig_dir, ...
        'pwm_boost_branch.png');
end

if any(section == ["all", "compare", "metrics"])
    metrics = local_switched_metrics(cases, ops, modes, cfg);
    writetable(metrics, fullfile(out_dir, 'pwm_switched_metrics.csv'));
    writetable(metrics, fullfile(selected_csv_dir, ...
        'pwm_switched_metrics.csv'));

    fig = local_plot_switched_impact(cases, ops, modes, cfg);
    local_save_selected(fig, fig_dir, selected_fig_dir, ...
        'pwm_switched_impact_cap_ind.png');

    fig = local_plot_harmonic_spectra(cases, ops, modes, cfg);
    local_save_selected(fig, fig_dir, selected_fig_dir, ...
        'pwm_harmonic_spectrum_cap_ind.png');
end

fprintf('Capitulo PWM generado en:\n  %s\n', out_dir);
end

function cfg = local_default_config()
cfg.Rs = 0.5;
cfg.Ls = 15e-3;
cfg.Rdc = 2000;
cfg.fs = 50;
cfg.ws = 2*pi*cfg.fs;
cfg.Vs_rms_phase = 220;
cfg.Vsd = cfg.Vs_rms_phase*sqrt(3);
cfg.Vsq = 0;
cfg.Vdc_ref = 650;
cfg.Ps_ref = 0;
cfg.Vpv_max = 360;
cfg.Ipv_max = 8;
cfg.k_pv = 50;
cfg.fn_r = 72;
cfg.fn_b = 80;
cfg.fsw_r = cfg.fn_r*cfg.fs;
cfg.fsw_b = cfg.fn_b*cfg.fs;
cfg.m_fis_max = 2/sqrt(3);
cfg.T_sim = 0.8;
cfg.tail_s = 0.10;
cfg.zoom_s = 0.02;
cfg.principle_window_s = 2e-3;
cfg.spec_tail_s = 0.20;
cfg.spec_fs = 100e3;
cfg.spec_hmax = 100;
end

function op = local_operating_point_from_qs(Qs, cfg)
A_pq = [cfg.Vsd, cfg.Vsq;
        cfg.Vsq, -cfg.Vsd];
i_dq = A_pq \ [cfg.Ps_ref; Qs];
isd = i_dq(1);
isq = i_dq(2);

md = 2*(cfg.Vsd + cfg.Rs*isd - cfg.ws*cfg.Ls*isq)/cfg.Vdc_ref;
mq = 2*(cfg.Vsq + cfg.Rs*isq + cfg.ws*cfg.Ls*isd)/cfg.Vdc_ref;
idc_inv = 0.5*(md*isd + mq*isq);
p_pv_req = cfg.Vdc_ref*(idc_inv + cfg.Vdc_ref/cfg.Rdc);
[ipv, vpv] = local_panel_point_from_power(p_pv_req, cfg);
mb = 1 - vpv/cfg.Vdc_ref;

op.Qs = Qs;
op.Ps = cfg.Ps_ref;
op.Isd = isd;
op.Isq = isq;
op.Md = md;
op.Mq = mq;
op.Mb = mb;
op.Ipv = ipv;
op.Vpv = vpv;
op.Ppv = p_pv_req;
op.mnorm = sqrt(2/3)*hypot(md, mq);
op.label = local_q_label(Qs);
op.short_label = local_q_short_label(Qs);
op.x0_guess = [isq, ipv, md, mq, mb];
end

function figs = local_generate_principle_figures(op, cfg)
c = local_palette();
t = linspace(0, cfg.principle_window_s, 2400).';
theta = cfg.ws*t;
[mr, m_third, m_minmax, mz_third, mz_minmax] = ...
    local_modulators(theta, op.Md, op.Mq);
carrier = sawtooth(2*pi*cfg.fsw_r*t - pi/2, 0.5);
cp = 0.5 + 0.5*carrier;
cn = -0.5 + 0.5*carrier;
cb = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*t, 0.5);
[srp, srn, s] = local_npp_switches(m_third, cp, cn);
sb_boost = op.Mb > cb;
vdc1 = cfg.Vdc_ref/2;
vdc2 = cfg.Vdc_ref/2;
vp = srp*vdc1 - srn*vdc2;
Tln = (1/3)*[2 -1 -1; -1 2 -1; -1 -1 2];
vr = (Tln*vp.').';

fig1 = figure('Name','Cadena PWM NPP boost', 'Color','w', ...
    'Position',[90 90 1200 520]);
axis off;
local_draw_pwm_chain();
title('Cadena de modulacion: referencias promedio a estados conmutados', ...
    'FontWeight','bold');

fig2 = figure('Name','Portadoras y fase a', 'Color','w', ...
    'Position',[80 60 1200 760]);
tiledlayout(4, 1, 'TileSpacing','compact', 'Padding','compact');
nexttile; hold on; grid on; box on;
plot(t*1e3, m_third(:,1), 'Color', c.modulation, 'LineWidth', 1.1);
plot(t*1e3, cp, 'Color', c.ref, 'LineWidth', 0.9);
plot(t*1e3, cn, 'Color', c.ref, 'LineWidth', 0.9);
yline(1, ':', 'Color', c.aux);
yline(-1, ':', 'Color', c.aux);
ylabel('$m_a,c_p,c_n$', 'Interpreter','latex');
title('Comparacion de fase a');
legend({'$m_a$','$c_p$','$c_n$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);
local_style_axes();

nexttile; hold on; grid on; box on;
stairs(t*1e3, srp(:,1), 'Color', c.modulation, 'LineWidth', 0.9);
stairs(t*1e3, srn(:,1), 'Color', c.power, 'LineWidth', 0.9);
ylim([-0.1 1.1]);
ylabel('$s_{rp,a},s_{rn,a}$', 'Interpreter','latex');
title('Comparadores superior e inferior');
legend({'$s_{rp,a}$','$s_{rn,a}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);
local_style_axes();

nexttile; hold on; grid on; box on;
stairs(t*1e3, s(:,1), 'Color', c.ref, 'LineWidth', 0.9);
ylim([-1.2 1.2]);
ylabel('$s_a$', 'Interpreter','latex');
title('Estado de fase en tres niveles');
local_style_axes();

nexttile; hold on; grid on; box on;
stairs(t*1e3, vp(:,1), 'Color', c.voltage, 'LineWidth', 0.85);
plot(t*1e3, vr(:,1), 'Color', c.voltage_dark, 'LineWidth', 0.9);
ylabel('[V]');
xlabel('Tiempo [ms]');
title('Tension de polo y tension aplicada');
legend({'$v_{p,a}$','$v_{r,a}$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',2);
local_style_axes();

fig3 = figure('Name','Estados NPP y tensiones', 'Color','w', ...
    'Position',[80 60 1200 820]);
tiledlayout(4, 1, 'TileSpacing','compact', 'Padding','compact');
nexttile; hold on; grid on; box on;
plot(t*1e3, m_third, 'LineWidth', 0.9);
yline(1, ':', 'Color', c.aux);
yline(-1, ':', 'Color', c.aux);
ylabel('$m^{abc}$', 'Interpreter','latex');
title('Moduladoras con tercer armonico');
legend({'$m_a$','$m_b$','$m_c$'}, 'Interpreter','latex', ...
    'Location','northeast', 'NumColumns',3);
local_style_axes();

nexttile; hold on; grid on; box on;
stairs(t*1e3, s, 'LineWidth', 0.75);
ylim([-1.2 1.2]);
ylabel('$s^{abc}$', 'Interpreter','latex');
title('Estados NPP por fase');
local_style_axes();

nexttile; hold on; grid on; box on;
stairs(t*1e3, vp, 'LineWidth', 0.75);
ylabel('$v_p^{abc}$ [V]', 'Interpreter','latex');
title('Tensiones de polo');
local_style_axes();

nexttile; hold on; grid on; box on;
plot(t*1e3, vr, 'LineWidth', 0.85);
ylabel('$v_r^{abc}$ [V]', 'Interpreter','latex');
xlabel('Tiempo [ms]');
title('Tensiones aplicadas despues de eliminar modo comun');
local_style_axes();

figs = [fig1, fig2, fig3];
end

function local_draw_pwm_chain()
blocks = {
    '$m_r^{dq}$', '$T_{dq\to abc}$', '$m_r^{abc}$', '$+m_z{\bf 1}$', ...
    '$m^{abc}$', 'comparadores NPP', '$s_{rp},s_{rn}$', '$v_r^{abc}$'
};
x = linspace(0.06, 0.88, numel(blocks));
y = 0.64*ones(size(x));
for k = 1:numel(blocks)
    annotation('textbox', [x(k) y(k) 0.10 0.12], 'String', blocks{k}, ...
        'Interpreter','latex', 'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', 'LineWidth',1.0, ...
        'FontSize',12, 'FontWeight','bold');
    if k < numel(blocks)
        annotation('arrow', [x(k)+0.10 x(k+1)], [y(k)+0.06 y(k+1)+0.06], ...
            'LineWidth',1.0);
    end
end
boost = {'$m_b$', 'comparador boost', '$s_b$', '$i_D,\ v_{Sb}$'};
xb = [0.18 0.34 0.52 0.68];
yb = 0.30*ones(size(xb));
for k = 1:numel(boost)
    annotation('textbox', [xb(k) yb(k) 0.12 0.12], 'String', boost{k}, ...
        'Interpreter','latex', 'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', 'LineWidth',1.0, ...
        'FontSize',12, 'FontWeight','bold');
    if k < numel(boost)
        annotation('arrow', [xb(k)+0.12 xb(k+1)], [yb(k)+0.06 yb(k+1)+0.06], ...
            'LineWidth',1.0);
    end
end
annotation('textbox', [0.12 0.10 0.78 0.10], 'String', ...
    ['La compuerta fisica se evalua antes de comparar con portadoras: ', ...
    '$\|m^{abc}\|_\infty\le 1$ y $0\le m_b\le 1$.'], ...
    'Interpreter','latex', 'HorizontalAlignment','center', ...
    'VerticalAlignment','middle', 'LineStyle','none', 'FontSize',12);
end

function summary = local_average_metrics(ops, modes, cfg)
rows = cell(numel(ops)*numel(modes), 1);
idx = 0;
t = linspace(0, 1/cfg.fs, 6000).';
theta = cfg.ws*t;
for i_op = 1:numel(ops)
    for i_mode = 1:numel(modes)
        idx = idx + 1;
        mode = modes(i_mode);
        [~, mabc] = local_modulator_by_mode(theta, ops(i_op).Md, ...
            ops(i_op).Mq, mode);
        max_abs_m = max(abs(mabc), [], 'all');
        rows{idx} = {ops(i_op).Qs, string(ops(i_op).short_label), mode, ...
            ops(i_op).mnorm, max_abs_m, 1 - max_abs_m, ops(i_op).Mb, ...
            ops(i_op).Ipv, true};
    end
end
summary = cell2table(vertcat(rows{:}), 'VariableNames', {'q_s', ...
    'case_name','mode','M_fis','max_abs_m_abc','m_margin','m_b', ...
    'i_pv','within_average_pwm'});
end

function fig = local_plot_zero_sequence_comparison(ops, modes, cfg)
c = local_palette();
t = linspace(0, 1/cfg.fs, 5000).';
theta = cfg.ws*t;
fig = figure('Name','Secuencia cero PWM', 'Color','w', ...
    'Position',[80 60 1250 850]);
tiledlayout(3, 2, 'TileSpacing','compact', 'Padding','compact');
for i_op = 1:numel(ops)
    [mr, m_third, m_minmax, mz_third, mz_minmax] = ...
        local_modulators(theta, ops(i_op).Md, ops(i_op).Mq);
    nexttile(i_op); hold on; grid on; box on;
    plot(t*1e3, mr(:,1), 'Color', c.aux, 'LineWidth', 0.85);
    plot(t*1e3, m_third(:,1), 'Color', c.modulation, 'LineWidth', 1.0);
    plot(t*1e3, m_minmax(:,1), 'Color', c.power, 'LineWidth', 1.0);
    yline(1, ':', 'Color', c.ref);
    yline(-1, ':', 'Color', c.ref);
    ylabel('$m_a$', 'Interpreter','latex');
    title("Fase a - " + ops(i_op).label);
    legend({'sin sec. cero','3er armonico','min--max'}, ...
        'Location','southoutside', 'NumColumns',3);
    local_style_axes();

    nexttile(i_op + 2); hold on; grid on; box on;
    plot(t*1e3, mz_third, 'Color', c.modulation, 'LineWidth', 1.0);
    plot(t*1e3, mz_minmax, 'Color', c.power, 'LineWidth', 1.0);
    ylabel('$m_z$', 'Interpreter','latex');
    title('Secuencia cero inyectada');
    local_style_axes();

    nexttile(i_op + 4); hold on; grid on; box on;
    vals = zeros(1, numel(modes));
    for i_mode = 1:numel(modes)
        [~, mabc] = local_modulator_by_mode(theta, ops(i_op).Md, ...
            ops(i_op).Mq, modes(i_mode));
        vals(i_mode) = 1 - max(abs(mabc), [], 'all');
    end
    bar(vals, 'FaceColor','flat');
    xticks(1:2);
    xticklabels({'3er armonico','min--max'});
    ylabel('$1-\|m^{abc}\|_\infty$', 'Interpreter','latex');
    title('Margen instantaneo de comparacion');
    local_style_axes();
end
end

function cases = local_run_switched_cases(ops, modes, cfg)
cases = cell(numel(ops), numel(modes));
for i_op = 1:numel(ops)
    for i_mode = 1:numel(modes)
        opts = struct('qs_ref', ops(i_op).Qs, ...
            'zero_sequence_mode', modes(i_mode), ...
            'T_sim', cfg.T_sim, ...
            'tail_s', cfg.tail_s, ...
            'zoom_s', cfg.zoom_s, ...
            'skip_plots', true, ...
            'x0_guess', ops(i_op).x0_guess);
        report = run_lcda_npp_pv_base_benchmark(opts);
        data = load(fullfile(report.out_dir, 'base_converter_benchmark.mat'), ...
            'cfg', 'op', 'tr', 'summary');
        cases{i_op, i_mode} = data;
    end
end
end

function fig = local_plot_boost_branch(cases, ops, modes, cfg)
c = local_palette();
fig = figure('Name','PWM rama boost', 'Color','w', ...
    'Position',[80 60 1250 820]);
tiledlayout(3, 2, 'TileSpacing','compact', 'Padding','compact');
for i_op = 1:numel(ops)
    data = cases{i_op, 1};
    tr = data.tr;
    cfg_case = data.cfg;
    op = data.op;
    idx = tr.t >= tr.t(end) - cfg.zoom_s;
    t = tr.t(idx) - tr.t(find(idx, 1, 'first'));
    cb = 0.5 + 0.5*sawtooth(2*pi*cfg_case.fsw_b*tr.t(idx), 0.5);
    sb = op.mb > cb;
    nexttile(i_op); hold on; grid on; box on;
    plot(t, op.mb*ones(size(t)), 'Color', c.modulation, 'LineWidth', 1.1);
    plot(t, cb, 'Color', c.ref, 'LineWidth', 0.8);
    stairs(t, sb, 'Color', c.power, 'LineWidth', 0.75);
    ylim([-0.1 1.1]);
    ylabel('$m_b,c_b,s_b$', 'Interpreter','latex');
    title("PWM boost - " + ops(i_op).label);
    legend({'$m_b$','$c_b$','$s_b$'}, 'Interpreter','latex', ...
        'Location','northeast', 'NumColumns',3);
    local_style_axes();

    nexttile(i_op + 2); hold on; grid on; box on;
    plot(t, tr.iD(idx), 'Color', c.current, 'LineWidth', 0.85);
    plot(t, tr.ipv(idx), 'Color', c.current_dark, 'LineWidth', 1.0);
    ylabel('[A]');
    title('Corriente de diodo y corriente FV');
    legend({'$i_D$','$i_{PV}$'}, 'Interpreter','latex', ...
        'Location','northeast', 'NumColumns',2);
    local_style_axes();

    nexttile(i_op + 4); hold on; grid on; box on;
    plot(t, tr.vsb(idx), 'Color', c.voltage, 'LineWidth', 0.85);
    plot(t, tr.vdc(idx), 'Color', c.voltage_dark, 'LineWidth', 0.95);
    ylabel('[V]');
    xlabel('Tiempo relativo [s]');
    title('Tension aplicada en rama boost');
    legend({'$v_{Sb}$','$v_{dc}$'}, 'Interpreter','latex', ...
        'Location','northeast', 'NumColumns',2);
    local_style_axes();
end
end

function metrics = local_switched_metrics(cases, ops, modes, cfg)
rows = cell(numel(ops)*numel(modes), 1);
idx = 0;
for i_op = 1:numel(ops)
    for i_mode = 1:numel(modes)
        idx = idx + 1;
        data = cases{i_op, i_mode};
        tr = data.tr;
        cfg_case = data.cfg;
        op = data.op;
        tail = tr.t >= tr.t(end) - cfg_case.tail_s;
        last = tr.t >= tr.t(end) - cfg_case.zoom_s;
        mabc_tail = [tr.ma(tail), tr.mb_mod(tail), tr.mc(tail)];
        max_abs_m = max(abs(mabc_tail), [], 'all');
        Nsw_r = local_count_npp_events(tr, last);
        Nsw_b = local_count_boost_events(tr, op, cfg_case, last);
        thd_i = local_current_thd(tr.t(tail), tr.ia(tail), cfg_case.fs, cfg.spec_fs);
        delta_vdc = mean(tr.vnp(tail), 'omitnan');
        q_tail = mean(abs(tr.qs(tail)), 'omitnan');
        vdc_slope = local_slope(tr.t(tail), tr.vdc(tail));
        ia_pp_last = max(tr.ia(last)) - min(tr.ia(last));
        prev = tr.t >= tr.t(end) - 2*cfg_case.zoom_s & ...
            tr.t < tr.t(end) - cfg_case.zoom_s;
        ia_pp_prev = max(tr.ia(prev)) - min(tr.ia(prev));
        drift = abs(ia_pp_last - ia_pp_prev)/max(ia_pp_last, eps);
        stationary_core = abs(vdc_slope) < 2.0 && drift < 0.03 && ...
            abs(q_tail - abs(ops(i_op).Qs))/max(abs(ops(i_op).Qs), 1) < 0.05;
        rows{idx} = {ops(i_op).Qs, string(ops(i_op).short_label), ...
            modes(i_mode), sqrt(2/3)*hypot(op.md, op.mq), max_abs_m, ...
            1 - max_abs_m, Nsw_r, Nsw_b, thd_i, delta_vdc, q_tail, ...
            vdc_slope, drift, stationary_core};
    end
end
metrics = cell2table(vertcat(rows{:}), 'VariableNames', {'q_s', ...
    'case_name','mode','M_fis','max_abs_m_abc','m_margin','N_sw_r', ...
    'N_sw_b','THD_i','Delta_v_dc','q_s_tail','vdc_slope', ...
    'ia_pp_drift_frac','stationary_core'});
end

function fig = local_plot_switched_impact(cases, ops, modes, cfg)
c = local_palette();
fig = figure('Name','Impacto conmutado PWM', 'Color','w', ...
    'Position',[70 50 1250 920]);
tiledlayout(4, 2, 'TileSpacing','compact', 'Padding','compact');
for i_op = 1:numel(ops)
    nexttile(i_op); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        data = cases{i_op, i_mode};
        tr = data.tr;
        idx = tr.t >= tr.t(end) - cfg.zoom_s;
        t = tr.t(idx) - tr.t(find(idx, 1, 'first'));
        plot(t, tr.ia(idx), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.8);
    end
    ylabel('$i_s^a$ [A]', 'Interpreter','latex');
    title("Corriente - " + ops(i_op).label);
    legend({'3er armonico','min--max'}, 'Location','northeast', ...
        'NumColumns',2);
    local_style_axes();

    nexttile(i_op + 2); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        data = cases{i_op, i_mode};
        tr = data.tr;
        idx = tr.t >= tr.t(end) - cfg.zoom_s;
        t = tr.t(idx) - tr.t(find(idx, 1, 'first'));
        plot(t, abs(tr.qs(idx))/1e3, 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.85);
    end
    yline(abs(ops(i_op).Qs)/1e3, '--', 'Color', c.ref);
    ylabel('$|q_s|$ [kVAr]', 'Interpreter','latex');
    title('Potencia reactiva instantanea');
    local_style_axes();

    nexttile(i_op + 4); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        data = cases{i_op, i_mode};
        tr = data.tr;
        idx = tr.t >= tr.t(end) - cfg.zoom_s;
        t = tr.t(idx) - tr.t(find(idx, 1, 'first'));
        plot(t, tr.vdc(idx), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.85);
    end
    ylabel('$v_{dc}$ [V]', 'Interpreter','latex');
    title('Enlace DC');
    local_style_axes();

    nexttile(i_op + 6); hold on; grid on; box on;
    for i_mode = 1:numel(modes)
        data = cases{i_op, i_mode};
        tr = data.tr;
        idx = tr.t >= tr.t(end) - cfg.zoom_s;
        t = tr.t(idx) - tr.t(find(idx, 1, 'first'));
        stairs(t, tr.s_a(idx), 'Color', local_mode_color(i_mode, c), ...
            'LineWidth', 0.75);
    end
    ylim([-1.2 1.2]);
    ylabel('$s_a$', 'Interpreter','latex');
    xlabel('Tiempo relativo [s]');
    title('Estado NPP fase a');
    local_style_axes();
end
end

function fig = local_plot_harmonic_spectra(cases, ops, modes, cfg)
c = local_palette();
fig = figure('Name','Espectros armonicos PWM', 'Color','w', ...
    'Position',[80 60 1180 900]);
tiledlayout(3, 2, 'TileSpacing','compact', 'Padding','compact');
i_op = 1;
h_plot = 1:cfg.spec_hmax;
h_plot_dc = 0:cfg.spec_hmax;

nexttile([1 2]); hold on; grid on; box on;
mag_bar = local_harmonic_bar_data(cases, i_op, modes, cfg, 'ia', h_plot);
local_bar_spectrum(h_plot, mag_bar, c);
ylabel('$|I_h|/|I_1|$ [\%]', 'Interpreter','latex');
title('(a) Corriente AC fase a: $i_s^a$', 'Interpreter','latex');
legend({'3er armonico','min--max'}, 'Location','northeast');
local_annotate_hidden_hf_current(gca, h_plot, mag_bar, cfg);
local_style_axes();

nexttile; hold on; grid on; box on;
mag_bar_dc = local_dc_harmonic_bar_data(cases, i_op, modes, cfg, 'idcp', h_plot_dc);
local_bar_spectrum(h_plot_dc, mag_bar_dc, c);
ylabel('$|I_{dcp,h}|/|I_{dcp,0}|$ [\%]', 'Interpreter','latex');
title('(b1) $i_{dcp}$ con componente DC', 'Interpreter','latex');
local_style_axes();

nexttile; hold on; grid on; box on;
mag_bar = local_harmonic_bar_data(cases, i_op, modes, cfg, 'idcp', h_plot, "shown_max");
local_bar_spectrum(h_plot, mag_bar, c);
ylabel('$|I_{dcp,h}|/\max_{1\leq k\leq 100}|I_{dcp,k}|$ [\%]', 'Interpreter','latex');
title('(b2) Rizado de $i_{dcp}$, DC removida', 'Interpreter','latex');
local_style_axes();

nexttile([1 2]); hold on; grid on; box on;
mag_bar = local_harmonic_bar_data(cases, i_op, modes, cfg, 'iD', h_plot, "shown_max");
local_bar_spectrum(h_plot, mag_bar, c);
ylabel('$|I_{D,h}|/\max_{1\leq k\leq 100}|I_{D,k}|$ [\%]', 'Interpreter','latex');
xlabel('Orden armonico $h=f/f_s$', 'Interpreter','latex');
title('(c) Corriente de diodo de la rama boost: $i_D$', 'Interpreter','latex');
local_style_axes();

for ax = findall(fig, 'Type', 'axes').'
    xlim(ax, [-0.6 cfg.spec_hmax]);
    xticks(ax, 0:10:cfg.spec_hmax);
    local_add_harmonic_markers(ax, cfg);
    ax.TickLabelInterpreter = 'latex';
end
sgtitle("Espectro armonico de baja y alta frecuencia - " + ops(i_op).label, ...
    'FontWeight','bold');
end

function mag_bar = local_dc_harmonic_bar_data(cases, i_op, modes, cfg, field_name, h_plot)
mag_bar = zeros(numel(h_plot), numel(modes));
for i_mode = 1:numel(modes)
    data = cases{i_op, i_mode};
    [~, mag] = local_harmonic_spectrum_with_dc(data.tr.t, data.tr.(field_name), ...
        data.cfg.fs, cfg.spec_fs, cfg.spec_tail_s);
    mag_bar(:, i_mode) = mag(h_plot + 1);
end
end

function mag_bar = local_harmonic_bar_data(cases, i_op, modes, cfg, field_name, h_plot, norm_mode)
if nargin < 7
    norm_mode = "fundamental";
end
mag_bar = zeros(numel(h_plot), numel(modes));
for i_mode = 1:numel(modes)
    data = cases{i_op, i_mode};
    [h, mag] = local_harmonic_spectrum(data.tr.t, data.tr.(field_name), ...
        data.cfg.fs, cfg.spec_fs, cfg.spec_tail_s, "fundamental");
    mag_shown = mag(h_plot);
    if norm_mode == "shown_max"
        mag_shown = 100*mag_shown/max(max(mag_shown), eps);
    end
    mag_bar(:, i_mode) = mag_shown;
end
end

function local_bar_spectrum(h_plot, mag_bar, c)
b = bar(h_plot, mag_bar, 'grouped', 'BarWidth', 0.82);
b(1).FaceColor = c.modulation;
b(1).EdgeColor = 'none';
b(2).FaceColor = c.power;
b(2).EdgeColor = 'none';
set(gca, 'YScale','log');
ymax = max(120, 1.12*max(mag_bar(:)));
ylim([1 ymax]);
yticks(10.^(0:ceil(log10(ymax))));
grid on; box on;
end

function [h_order, mag_pct] = local_harmonic_spectrum_with_dc(t, x, fs_grid, fs_spec, tail_s)
t = t(:);
x = x(:);
idx_tail = t >= t(end) - tail_s;
t0 = t(find(idx_tail, 1, 'first'));
t1 = t(end);
tu = (t0:1/fs_spec:t1).';
xu = interp1(t, x, tu, 'linear', 'extrap');
n = numel(xu);
win = hann(n);
xw = xu.*win;
X = fft(xw);
amp = abs(X(1:floor(n/2)+1))/(sum(win)/2);
amp(1) = abs(X(1))/sum(win);
f = (0:numel(amp)-1).'*(fs_spec/n);
h_fft = f/fs_grid;
h_order = (0:floor(100)).';
amp_plot = local_extract_integer_harmonics(h_fft, amp, h_order);
ref = max(amp_plot(1), eps);
mag_pct = 100*amp_plot/ref;
end

function local_annotate_hidden_hf_current(ax, h_plot, mag_bar, cfg)
hf_band = h_plot >= cfg.fn_r - 3 & h_plot <= cfg.fn_b + 3;
hf_peak = max(mag_bar(hf_band, :), [], 'all');
if hf_peak < 1
    text(ax, mean([cfg.fn_r, cfg.fn_b]), 1.45, 'bandas HF < 1%', ...
        'HorizontalAlignment','center', 'VerticalAlignment','bottom', ...
        'FontSize',8.5, 'Color',[0.25 0.25 0.25], ...
        'BackgroundColor','w', 'Margin',1.5);
end
end

function local_add_harmonic_markers(ax, cfg)
marker_h = [3, 5, cfg.fn_r, cfg.fn_b];
for k = 1:numel(marker_h)
    xl = xline(ax, marker_h(k), ':', 'Color',[0.22 0.22 0.22], ...
        'LineWidth',0.65);
    xl.HandleVisibility = 'off';
end
end

function [h_order, mag_pct] = local_harmonic_spectrum(t, x, fs_grid, fs_spec, tail_s, norm_mode)
t = t(:);
x = x(:);
idx_tail = t >= t(end) - tail_s;
t0 = t(find(idx_tail, 1, 'first'));
t1 = t(end);
tu = (t0:1/fs_spec:t1).';
xu = interp1(t, x, tu, 'linear', 'extrap');
xu = xu - mean(xu, 'omitnan');
n = numel(xu);
win = hann(n);
xw = xu.*win;
X = fft(xw);
amp = abs(X(1:floor(n/2)+1))/(sum(win)/2);
f = (0:numel(amp)-1).'*(fs_spec/n);
h_order = f/fs_grid;
h_plot = (1:floor(100)).';
amp_plot = local_extract_integer_harmonics(h_order, amp, h_plot);
if norm_mode == "fundamental"
    ref = max(amp_plot(1), eps);
else
    ref = max(amp_plot, [], 'omitnan');
    ref = max(ref, eps);
end
mag_pct = 100*amp_plot/ref;
h_order = h_plot;
end

function amp_h = local_extract_integer_harmonics(h_order, amp, h_targets)
amp_h = zeros(size(h_targets));
for k = 1:numel(h_targets)
    band = abs(h_order - h_targets(k)) <= 0.05;
    if any(band)
        amp_h(k) = max(amp(band), [], 'omitnan');
    else
        [~, idx] = min(abs(h_order - h_targets(k)));
        amp_h(k) = amp(idx);
    end
end
end

function thd = local_current_thd(t, ia, fs_grid, fs_spec)
[h, mag_pct] = local_harmonic_spectrum(t, ia, fs_grid, fs_spec, ...
    min(t(end)-t(1), 0.20), "fundamental");
fund_idx = h >= 0.8 & h <= 1.2;
harm_idx = h >= 2 & h <= 80;
if ~any(fund_idx) || ~any(harm_idx)
    thd = NaN;
    return;
end
thd = sqrt(sum((mag_pct(harm_idx)/100).^2, 'omitnan'));
end

function Nsw = local_count_npp_events(tr, idx)
sa = tr.s_a(idx);
sb = tr.s_b(idx);
sc = tr.s_c(idx);
Nsw = sum(abs(diff(sa)) > 0) + sum(abs(diff(sb)) > 0) + ...
    sum(abs(diff(sc)) > 0);
end

function Nsw = local_count_boost_events(tr, op, cfg, idx)
tt = tr.t(idx);
cb = 0.5 + 0.5*sawtooth(2*pi*cfg.fsw_b*tt, 0.5);
sb = op.mb > cb;
Nsw = sum(abs(diff(double(sb))) > 0);
end

function [mr, m] = local_modulator_by_mode(theta, md, mq, mode)
[mr, m_third, m_minmax] = local_modulators(theta, md, mq);
if mode == "third_harmonic"
    m = m_third;
elseif mode == "minmax"
    m = m_minmax;
elseif mode == "none"
    m = mr;
else
    error('Modo de secuencia cero no reconocido.');
end
end

function [mr, m_third, m_minmax, mz_third, mz_minmax] = local_modulators(theta, md, mq)
M_dq = hypot(md, mq);
M_phys = M_dq*sqrt(2/3);
phi = atan2(mq, md);
mr = M_phys*[
    sin(theta + phi), ...
    sin(theta - 2*pi/3 + phi), ...
    sin(theta + 2*pi/3 + phi)
];
mz_third = (1/6)*M_phys*sin(3*(theta + phi));
m_third = mr + mz_third;
mz_minmax = -0.5*(max(mr, [], 2) + min(mr, [], 2));
m_minmax = mr + mz_minmax;
end

function [srp, srn, s] = local_npp_switches(mabc, cp, cn)
srp = double(mabc >= cp);
srn = double(mabc <= cn);
s = srp - srn;
end

function [ipv, vpv] = local_panel_point_from_power(p_req, cfg)
ipv_mpp = fminbnd(@(i) -local_pv_power(i, cfg), 0, 0.999999*cfg.Ipv_max);
p_max = local_pv_power(ipv_mpp, cfg);
if p_req > p_max
    error('Potencia requerida %.3f W excede Ppv,max %.3f W.', p_req, p_max);
end
ipv = fzero(@(i) local_pv_power(i, cfg) - p_req, ...
    [0, max(ipv_mpp - 1e-9, 1e-9)]);
vpv = local_pv_voltage(ipv, cfg);
end

function v = local_pv_voltage(i, cfg)
i = min(max(i, 0), 0.999999*cfg.Ipv_max);
v = cfg.Vpv_max + cfg.k_pv*log(1 - i/cfg.Ipv_max);
end

function p = local_pv_power(i, cfg)
p = i .* local_pv_voltage(i, cfg);
end

function s = local_slope(t, y)
t = t(:);
y = y(:);
valid = isfinite(t) & isfinite(y);
if nnz(valid) < 2
    s = NaN;
    return;
end
p = polyfit(t(valid) - t(find(valid, 1, 'first')), y(valid), 1);
s = p(1);
end

function color = local_mode_color(i_mode, c)
if i_mode == 1
    color = c.modulation;
else
    color = c.power;
end
end

function label = local_q_label(Qs)
if Qs >= 0
    label = sprintf('q_s = %.0f kVAr capacitivo', abs(Qs)/1e3);
else
    label = sprintf('q_s = %.0f kVAr inductivo', abs(Qs)/1e3);
end
end

function label = local_q_short_label(Qs)
if Qs >= 0
    label = sprintf('cap_%.0fkvar', abs(Qs)/1e3);
else
    label = sprintf('ind_%.0fkvar', abs(Qs)/1e3);
end
end

function local_save_selected(fig, fig_dir, selected_fig_dir, file_name)
local_mkdir(fig_dir);
local_mkdir(selected_fig_dir);
local_export(fig, fullfile(fig_dir, file_name));
copyfile(fullfile(fig_dir, file_name), fullfile(selected_fig_dir, file_name));
close(fig);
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

function c = local_palette()
c.modulation = [0.00 0.45 0.95];
c.power = [0.95 0.45 0.10];
c.current = [0.93 0.12 0.12];
c.current_dark = [0.65 0.00 0.00];
c.voltage = [0.35 0.75 0.25];
c.voltage_dark = [0.20 0.55 0.15];
c.ref = [0.10 0.10 0.10];
c.aux = [0.45 0.45 0.45];
end
