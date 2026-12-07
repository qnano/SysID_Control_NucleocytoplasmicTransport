%% Multipanel supplementary figure: Aggregate model regularisation comparison
close all
clear

%% Load and construct models
[aggregate_model, ~, ~] = get_greybox_models();
no_init_params = load("models/greybox/2026-11-19_params_agg_unregularised_noinit.mat").unregularised;
no_param_params = load("models/greybox/2026-11-19_params_agg_unregularised_params.mat").unregularised;
unreg_all_params = load("models/greybox/2026-11-19_params_agg_unregularised_all.mat").unregularised;

no_init = idnlgrey(@lexy_model_nokc, [1 1 4], no_init_params, [0 1 0 0]');
no_param = idnlgrey(@lexy_model_nokc, [1 1 4], no_param_params, [0 1 0 0]');
unreg_all = idnlgrey(@lexy_model_nokc, [1 1 4], unreg_all_params, [0 1 0 0]');

models = {aggregate_model, no_init, no_param, unreg_all};
labels = ["Regularised", "No init. reg.", "No param. reg.", "Unregularised"];
% legend_labels = ["Regularised", "No initial state regularisation", "No parameter regularisation", "Unregularised"];
n_models = numel(models);

for m = 1:n_models
    for j = 1:4
        models{m}.InitialStates(j).Fixed = false;
    end
end

%% Panel a data: Validation RMSE for models
val_data = get_newdata("identification").val_len;
Nexp = size(val_data, 4);
validation_data = load("plotting/data/validation_data.mat").validation_data;

rmse_val = zeros(length(validation_data), n_models);
for i = 1:Nexp
    experiment_data = getexp(val_data, i);
    disp("Validation experiment " + string(i) + "/" + string(Nexp))

    [y_no_init, ~, ~] = compare(experiment_data, models{2});
    [y_no_param, ~, ~] = compare(experiment_data, models{3});
    [y_unreg_all, ~, ~] = compare(experiment_data, models{4});

    rmse_val(i, 1) = rmse_vect(validation_data(i).y_true.y, validation_data(i).y_agg.y);
    rmse_val(i, 2) = rmse_vect(validation_data(i).y_true.y, y_no_init.y);
    rmse_val(i, 3) = rmse_vect(validation_data(i).y_true.y, y_no_param.y);
    rmse_val(i, 4) = rmse_vect(validation_data(i).y_true.y, y_unreg_all.y);
end

%% Panel b & c data: Closed-loop step response steady-state errors & example run
step_data = get_newdata("LQR_step").data;
op_points = [0.5, 0.6, 0.7, 0.85];
n_step = numel(step_data);
n_ops = numel(op_points);
ss_abs_err = nan(n_models, n_step, n_ops);

y_ol_example = cell(1, n_models);
for i = 1:n_step
    cl_iddata = iddata(step_data(i).yn', step_data(i).u', 15);
    for m = 1:n_models
        y_fit = compare(models{m}, cl_iddata);
        if i == 2
            y_ol_example{m} = y_fit;
        end
        for j = 1:n_ops
            step_idx = find(step_data(i).ref == op_points(j));
            ss_idx = step_idx(max(1, end - 19):end);
            ss_data = mean(step_data(i).yn(ss_idx));
            ss_pred = mean(y_fit.y(ss_idx));
            ss_abs_err(m, i, j) = abs(ss_pred - ss_data);
        end
    end
end
testdata = step_data(2);

%% Create multipanel figure
[~, ~, ~, lw, colors] = get_style();
hatch_styles = {'fill', 'single', 'single', 'cross'};

fw = 13.3;
fh = 9;
fig = figure('Units', 'centimeters', 'Position', [0, 0, fw, fh], 'Color', 'w', ...
             'PaperUnits', 'centimeters', 'PaperPosition', [0, 0, fw, fh], ...
             'PaperSize', [fw, fh], 'PaperPositionMode', 'manual', ...
             'MenuBar', 'none', 'ToolBar', 'none', 'NumberTitle', 'off', ...
             'Resize', 'off', 'Renderer', 'painters');

% Margin and gap constants (cm)
ml = 1.4; mr = 0.5;
mb = 1.6; mt = 0.5;
gh = 1.6;
gv = 1.5;

tl = 1.0;
tr = 1.1;

h_top = 2.75;
h_bot = fh - mt - mb - gv - h_top;

w_col1 = h_top;
w_col2 = fw - ml - mr - gh - w_col1;
w_bot = w_col1 + gh + w_col2;

y_top = mb + h_bot + gv;

ax1 = axes(fig, 'Units', 'centimeters', 'Position', [ml, y_top, w_col1, h_top]);
ax2 = axes(fig, 'Units', 'centimeters', 'Position', [ml + w_col1 + gh, y_top, w_col2, h_top]);
ax3 = axes(fig, 'Units', 'centimeters', 'Position', [ml, mb, w_bot, h_bot]);

%% Panel a: RMSE boxplot across regularisation strategies (square)
axes(ax1);
boxplot(ax1, rmse_val, cellstr(labels), "Symbol", "xk");
grid(ax1, 'on');
ylim(ax1, [0, 0.1]);

set(findobj(ax1, 'type', 'line'), 'LineWidth', lw);

boxes = findobj(ax1, 'Tag', 'Box');
medians = findobj(ax1, 'Tag', 'Median');
for i = 1:numel(boxes)
    idx = numel(boxes) - i + 1;
    set(boxes(i), 'LineStyle', 'none');
    a = patch(get(boxes(i), 'XData'), get(boxes(i), 'YData'), colors{idx + 1}, ...
        'FaceAlpha', 0.25, 'EdgeColor', colors{idx + 1});
    medians(i).Color = colors{idx + 1};
end

set(findobj(ax1, 'Tag', 'Upper Whisker'), 'LineStyle', '-', 'Color', 'k');
set(findobj(ax1, 'Tag', 'Lower Whisker'), 'LineStyle', '-', 'Color', 'k');
xtickangle(ax1, 20);
update_axes(ax1, setYTicks=false);

%% Panel b: Steady-state absolute error across operating points (rectangular)
axes(ax2);
[m_idx, ~, op_idx] = ndgrid(1:n_models, 1:n_step, 1:n_ops);
all_values = ss_abs_err(:);
group_labels = categorical(labels(m_idx(:)), labels);
op_labels = categorical(op_points(op_idx(:)), op_points);

b = boxchart(ax2, op_labels, all_values, 'GroupByColor', group_labels, ...
    'ColorGroupWidth', 0.8, 'LineWidth', lw / 2, 'MarkerStyle', '.', 'MarkerSize', lw * 3);
for k = 1:n_models
    b(k).BoxFaceColor = colors{k + 1};
    hatchfill2_BoxChartOpt(b(k), hatch_styles{k}, 'HatchAngle', k * 90 + 45, 'HatchDensity', 60);
    b(k).MarkerColor = colors{k + 1};
    b(k).BoxWidth = 0.8;
end

ax2.XAxis = matlab.graphics.axis.decorator.NumericRuler;
xticks(ax2, 1:n_ops);
xticklabels(ax2, op_points);
xlim(ax2, [0.5, n_ops + 0.5]);
ylim(ax2, [0, 0.12])
xlabel(ax2, "Operating Point");
grid(ax2, 'on');
update_axes(ax2, numYTicks=5);

%% Panel c: Open-loop simulation of closed-loop LQR step run (full width)
axes(ax3);
hold(ax3, 'on');

t_meas = (testdata.t - testdata.t(1)) / 60;
plot(ax3, t_meas, testdata.yn', '.', 'Color', colors{1}, 'MarkerSize', 5, 'DisplayName', 'Measured');

ol_linestyles = ["-", "--", "-.", ":"];
for m = 1:n_models
    t_sim = y_ol_example{m}.SamplingInstants / 60;
    plot(ax3, t_sim, y_ol_example{m}.y, ol_linestyles(m), 'Color', colors{m + 1}, ...
         'LineWidth', lw, 'DisplayName', labels(m));
end

hold(ax3, 'off');
xlim(ax3, [0, 80]);
ylim(ax3, [0.4, 1.0]);
xlabel(ax3, "Time (min)");
grid(ax3, 'on');
update_axes(ax3, numYTicks=4);

%% Enforce exact panel alignment, centered y-labels, panel labels & bottom legend
set([ax1, ax2, ax3], 'ActivePositionProperty', 'position', 'Units', 'centimeters');
set(ax1, 'Position', [ml, y_top, w_col1, h_top]);
set(ax2, 'Position', [ml + w_col1 + gh, y_top, w_col2, h_top]);
set(ax3, 'Position', [ml, mb, w_bot, h_bot]);
drawnow;

dualYLabel(ax1, "RMSE (-)", "", offset=0);
dualYLabel(ax2, "Steady-state", "|error| (-)", offset=-0.1);
dualYLabel(ax3, "Nucleus Int.", "(norm. to max int.)", offset=-0.05);

text(ax1, -tl, h_top + mt / 2, "a", Units="centimeters", FontSize=8, FontWeight="bold");
text(ax2, -tr, h_top + mt / 2, "b", Units="centimeters", FontSize=8, FontWeight="bold");
text(ax3, -tl, h_bot + mt / 2, "c", Units="centimeters", FontSize=8, FontWeight="bold");

l = legend(ax3, 'Orientation', 'horizontal', 'Box', 'off', ...
           'Units', 'centimeters', 'Position', [0, 0.05, 1, 0.5], 'FontSize', 7);
l.IconColumnWidth = l.FontSize * 2;
l.Position(1) = ml + (w_bot - l.Position(3)) / 2;

drawnow;
if ~exist('figures', 'dir'), mkdir('figures'); end
exportgraphics(fig, "figures/supp_agg_noregularisation.pdf", "ContentType", "vector", ...
               "BackgroundColor", "none", "PreserveAspectRatio", "on");

function rmse_val = rmse_vect(y_true, y_pred)
    y_true = y_true(:);
    y_pred = y_pred(:);
    rmse_val = sqrt(mean((y_true - y_pred).^2));
end
