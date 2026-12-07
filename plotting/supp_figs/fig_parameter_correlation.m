close all
clear

[~, individual_models, ~] = get_greybox_models();

[width, height, linestyles, lw, colors] = get_style();
[fig, ax] = fixed_axes_layout(height*1.5, 13.3, 2, 5, vSpacing=1.2, hSpacing=1.2);

paramNames = ["$k_{\rm im}$", "$k'$", "$k_{\rm off}$", "$k_n$", "$k_{\rm ex}$"];

data = get_newdata('identification');

voxel_size = (0.1625).^2; % mm^2

for i = 1:numel(data.train_idx)
    area(i) = data.data(data.train_idx(i)).area;
    int(i) = data.data(data.train_idx(i)).y(1);
end


% Get number of individual models
Nmodels = size(individual_models, 2);
Nparams = numel([individual_models(1).model.Parameters.Value]); % Number of parameters per model
% Preallocate matrix to store parameter values
paramMatrix = zeros(Nparams, Nmodels);
Nparams = Nparams;

% Loop through each model and extract parameters
for i = 1:Nmodels
    paramMatrix(:,i) = [individual_models(i).model.Parameters.Value];
end
% paramMatrix(5, :) = [];

[r_values_area, p_values_area] = corr(paramMatrix', area', 'Type', 'Pearson');
[r_values_intensity, p_values_intensity] = corr(paramMatrix', log10(int)', 'Type', 'Pearson');

for i = 1:Nparams

    axes(ax(1, i))
    mdl_area = fit(area' * voxel_size, paramMatrix(i,:)', "poly1");
    mdl_intensity = fitlm(int, paramMatrix(i,:));
    % mdl_logintensity = fitlm(log10(int), paramMatrix(i,:));
    mdl_logintensity = fit(log10(int)', paramMatrix(i,:)', "poly1");


    % h_a = plot(mdl_area);
    x_eval = linspace(min(area), max(area), 100)' * voxel_size;
    [y_ci, y_pred] = predint(mdl_area, x_eval);
    scatter(area(:) * voxel_size, paramMatrix(i,:)', 'Marker', '.', 'MarkerFaceColor', colors{1}, 'MarkerEdgeColor', 'none');
    hold on;
    h_fit = plot(x_eval, y_pred, 'Color', [0.85 0.33 0.1], 'LineWidth', 1.5);
    h_ci  = plot(x_eval, y_ci, '--', 'Color', [0.85 0.33 0.1], 'LineWidth', 1);
    hold off;



    % Nuclear area
    set(h_fit, 'Color', colors{1}, 'LineWidth', lw / 2);
    set(h_ci, 'Color', colors{2}, 'LineStyle', '--', 'LineWidth', lw / 2);
    xlabel("Area (μm)^2", Interpreter="tex")
    ylabel(paramNames(i), Interpreter="latex")
    set(ax(1, i), 'TickLabelInterpreter', 'tex');
    title(paramNames(i), Interpreter="latex");
    legend("off")
    grid on;


    % Intensity
    x_eval_log = linspace(min(log10(int)), ceil(max(log10(int))), 200)';
    % [y_pred, ~] = predict(mdl_logintensity, x_eval_log);
    [y_ci, y_pred] = predint(mdl_logintensity, x_eval_log');
    x_eval_raw = 10.^x_eval_log;


    axes(ax(2,i))
    h_scat = scatter(int(:), paramMatrix(i,:)', 'Marker', '.', 'MarkerFaceColor', colors{1}, 'MarkerEdgeColor', 'none');
    hold on;
    h_fit = plot(x_eval_raw, y_pred, 'Color', [0.85 0.33 0.1], 'LineWidth', 1.5);
    h_ci  = plot(x_eval_raw, y_ci, '--', 'Color', [0.85 0.33 0.1], 'LineWidth', 1);
    hold off;

    % set(h_i(1), 'Marker', '.', 'MarkerSize', 5.5, 'MarkerFaceColor', colors{1}, 'MarkerEdgeColor', 'none');
    set(h_fit, 'Color', colors{1}, 'LineWidth', lw / 2);
    set(h_ci, 'Color', colors{2}, 'LineStyle', '--', 'LineWidth', lw / 2);
    xlabel("Intensity (-)")
    ylabel(paramNames(i), Interpreter="latex")
    set(gca, 'TickLabelInterpreter', 'tex');

    title("")
    legend("off")
    set(gca, 'XScale', 'log');
    grid on

    if i == 1
        h_scat_legend = h_scat;
        h_fit_legend  = h_fit;
        h_ci_legend   = h_ci(1); % predint produces 2 lines; take the first handle
    end
end

lgd = legend(ax(2, end), [h_scat_legend, h_fit_legend, h_ci_legend], ...
    {'Data', 'Linear Fit', '95% Prediction Interval'}, ...
    'Orientation', 'horizontal', ...
    'Box', 'off', ...
    'Interpreter', 'tex', "IconColumnWidth", 20);

% Center the legend across the bottom of the figure
% Position format: [left, bottom, width, height] in normalized figure coordinates
lgd.Units = 'normalized';
lgd.Position(1) = 0.5 - (lgd.Position(3) / 2); % Center horizontally
lgd.Position(2) = 0.36;

update_axes(ax, setYTicks=false)
exportgraphics(fig, "figures/supp_correlations.pdf", "ContentType", "vector", "BackgroundColor", "none");


% Display correlation coeffients as latex table with p-values

% Format p-value: '< 0.001' or 3 decimals
fmt_p = @(p) subsref({sprintf('$%.3f$', p), '$< 0.001$'}, substruct('{}', {1 + (p < 1e-3)}));

fprintf('\\begin{tabular}{l|cc|cc}\n');
fprintf('& \\multicolumn{2}{c|}{Area (\\si{\\micro \\meter \\squared})} & \\multicolumn{2}{c}{Intensity (-)} \\\\\n');
fprintf('\\cline{2-5}\n');
fprintf('\\textbf{Parameter} & \\textit{r} & \\textit{p} & \\textit{r} & \\textit{p} \\\\\n\\hline\n');

for i = 1:numel(paramNames)
    fprintf('%s & %.2f & %s & %.2f & %s \\\\\n', ...
        paramNames(i), ...
        r_values_area(i), fmt_p(p_values_area(i)), ...
        r_values_intensity(i), fmt_p(p_values_intensity(i)));
end

fprintf('\\end{tabular}\n');