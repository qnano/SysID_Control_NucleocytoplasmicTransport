%% Load

data = load("plotting/data/nlarx_order_selection_data.mat");
rmse_results = data.rmse_results;
naic_results = data.naic_results;


%% Plotting 
[width, height, linestyles, lw, colors] = get_style();
[fig, ax] = fixed_axes_layout(height, 11, 1,1, 'Margin', 5);

yyaxis left
boxplot(ax(1), rmse_results', 1:size(rmse_results,1), Symbol=".k")
ylabel("RMSE")

set(findobj(ax(1),'type','line'),'linew',lw)
% Get handles to the boxes
boxes = findobj(ax(1), 'Tag', 'Box');

for i = 1:numel(boxes)
    set(boxes(i), 'LineStyle', 'none');  % Remove the blue edge
end

% Apply colors (reverse order due to how boxplot stacks them)
for i = 1:numel(boxes)
    patch(get(boxes(i), 'XData'), get(boxes(i), 'YData'), colors{2}, ...
        'FaceAlpha', 0.25, 'EdgeColor', colors{2});
end


% Customize median lines
medians = findobj(ax(1), 'Tag', 'Median');
for i = 1:numel(medians)
    % medians(i).LineWidth = lw;
    medians(i).Color = colors{2};  % black
end


% Customize whiskers (vertical lines)
set(findobj(ax(1), 'Tag', 'Upper Whisker'), 'LineStyle', '-', "Color", "k");
set(findobj(ax(1), 'Tag', 'Lower Whisker'), 'LineStyle', '-', "Color", "k");

ax(1).YColor = colors{2};
ylim([0,0.25])
update_axes(ax)
%
yyaxis right
ylabel("AIC")
hold on;
for i = 1:size(naic_results,1)    % scatter(i * ones(size(models(i).model.Report.Fit.FitPercent)), models(i).model.Report.Fit.FitPercent)
    % n_AIC = 
    scatter(i, mean(naic_results(i,:)), lw*50, colors{3}, Marker="*" )
    % scatter(i, median(models(i).model.Report.Fit.AICc), lw*50, colors{3}, Marker="*" )
end
xlim([0,size(naic_results,1)+1])
xlabel("Regressive Horizon (-)")
grid on
ax(1).YColor = colors{3};

update_axes(ax)

exportgraphics(fig, "figures/model_order_plot.pdf", "ContentType", "vector", 'BackgroundColor', 'none')

