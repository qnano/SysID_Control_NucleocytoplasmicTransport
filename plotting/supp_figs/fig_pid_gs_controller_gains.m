% Load models

[aggregate_model, individual_models, ~] = get_greybox_models();
N_models = size(individual_models, 2);
op_points = linspace(0.5, 1, 5);

gains = zeros(N_models, 2, length(op_points));

% Compute optimal parameters for common model
common_gains = -compute_results(aggregate_model, op_points);

% Iterate over all models
for i = 1:N_models 
    gains(i,:,:) = -compute_results(individual_models(i).model, op_points);
end

%% Plot parameters

used_gains = [3.5, 0.025; 2.8, 0.013; 2.4, 0.01; 1.5, 0.0045; 1, 0.0027];
[width, height, linestyles, lw, colors] = get_style();

[fig, ax] = fixed_axes_layout(height, 11, 1, 2, Spacing=1);

median(squeeze(gains(:,1,:)))
median(squeeze(gains(:,2,:)))


boxplot(ax(1), squeeze(gains(:,1,:)), op_points, Colors=colors{1}, Symbol="xk")
boxplot(ax(2), squeeze(gains(:,2,:)), op_points, Colors=colors{1}, Symbol="xk")
hold(ax(1), 'on'); 
hold(ax(2), 'on'); 
 scatter(ax(1), 1:length(op_points), used_gains(:,1), lw*30, 'filled', "*", "MarkerEdgeColor", colors{1}, "MarkerFaceColor", colors{1}, "MarkerFaceAlpha", 1, "MarkerEdgeAlpha", 1);
m1 = scatter(ax(2), 1:length(op_points), used_gains(:,2), lw*30, 'filled', "*", "MarkerEdgeColor", colors{1}, "MarkerFaceColor", colors{1}, "MarkerFaceAlpha", 1, "MarkerEdgeAlpha", 1);
 scatter(ax(1), 1:length(op_points), common_gains(1,:), lw*30, 'filled', "o", "MarkerEdgeColor", colors{1}, "MarkerFaceColor", colors{1}, "MarkerFaceAlpha", 0.5, "MarkerEdgeAlpha", 1);
m2 = scatter(ax(2), 1:length(op_points), common_gains(2,:), lw*30, 'filled', "o", "MarkerEdgeColor", colors{1}, "MarkerFaceColor", colors{1}, "MarkerFaceAlpha", 0.5, "MarkerEdgeAlpha", 1);
m3 = scatter(ax(2), [], [], "xk");

set(ax(1),'yscale', 'log', "MinorGridLineStyle", "-", "MinorGridAlpha", 0.05, "YMinorTick", "on"); 
set(ax(2),'yscale', 'log', "MinorGridLineStyle", "-", "MinorGridAlpha", 0.05, "YMinorTick", "on"); 
grid(ax(1));
grid(ax(2));
ylim(ax(1), [1e-1, 1e3]);
ylim(ax(2), [1e-3, 1e2]);

xlabel(ax(1), "Operating point");
xlabel(ax(2), "Operating point");
ylabel(ax(1), "$K_p$", "Interpreter","latex");
ylabel(ax(2), "$K_i$", "Interpreter","latex")

style_boxes(ax(1), colors);
style_boxes(ax(2), colors);
axes(ax(2));
legend([m2, m1, m3], [ "Aggregate", "Used", "Outliers"], NumColumns=3)
update_axes(ax, setYTicks=false)

exportgraphics(fig, "figures/pid_gains_boxplot.pdf","ContentType", "vector", 'BackgroundColor', 'none');


function out = compute_results(model, op_points)
    options = optimoptions('fsolve','Display','off');
    tune_options = pidtuneOptions(DesignFocus="reference-tracking");

    out = zeros(2,length(op_points));

    [A, B1, B2, C, x0, ~, ~] = get_lexy_matrices(model.Parameters(:).Value);
    B = B1 + B2;
    
    x_eq = @(u) expm((A + u * B) * 1e6) * x0;
    y_eq = @(u) C * x_eq(u); % Equilibrium point estimate
    u_eq = @(y_eq_in) fsolve(@(u) y_eq(u) - y_eq_in, 1, options);

    for i = 1:length(op_points)
        lin_sys = ss(A + u_eq(op_points(i)) * B, B * x_eq(u_eq(op_points(i))), C, []);

        gains = pidtune(lin_sys, "PID", tune_options);
        out(:,i) = [gains.Kp, gains.Ki];
    end
end

function style_boxes(ax, colors)
    % Get handles to the boxes
    boxes = findobj(ax, 'Tag', 'Box');
    axes(ax)
    % Apply colors (reverse order due to how boxplot stacks them)
    for i = 1:numel(boxes)
        patch(get(boxes(i), 'XData'), get(boxes(i), 'YData'), colors{2}, ...
            'FaceAlpha', 0.25, 'EdgeColor', colors{2});
    end
    
    % Customize median lines
    medians = findobj(ax, 'Tag', 'Median');
    for i = 1:numel(medians)
        % medians(i).LineWidth = lw;
        medians(i).Color = colors{2};  % black
    end
    
    
    % Customize whiskers (vertical lines)
    set(findobj(ax, 'Tag', 'Upper Whisker'), 'LineStyle', '-', "Color", "k");
    set(findobj(ax, 'Tag', 'Lower Whisker'), 'LineStyle', '-', "Color", "k");
end
