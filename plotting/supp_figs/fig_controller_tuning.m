clear;
close all;
[aggregate_model, individual_models, ~] = get_greybox_models();

do_styling = true;
overshoot_limits = [-1, 20];

% Result config
op_points = [0.5, 0.625, 0.75, 0.875, 0.95];
N1 = 4*5; % 4 minutes with dt = 15 s
N2 = 4*15; % 5 minutes

% Controllers
single_pid = pid(2.8, 0.013, 0, 0, 15);
gs_pids = {
    pid(3.5, 0.025, 0, 0, 15);
    pid(2.8, 0.013, 0, 0, 15);
    pid(2.4, 0.01, 0, 0, 15);
    pid(1.5, 0.0045, 0, 0, 15);
    pid(1, 0.0027, 0, 0, 15);
    };

kalmanQ = diag([0.0001, 0.0001, 0.0001, 0.001, 0.001, 0.01, 0.01, 0.01]);
kalmanR = diag([0.02, 1e-7]);
lqrQ = diag([1, 1, 1]) * 100;
lqrR = 1;
lqrOP = 0.01;

controllers{1} = pid_control_object(single_pid);
controllers{2} = gs_control_object(gs_pids, [0.5, 0.625, 0.75, 0.875, 1.0]);
% controllers{3} = lqr_control_object({aggregate_model.Parameters.Value}, kalmanQ, kalmanR, lqrQ, lqrR, 0, lqrOP);


%% Simulate
y_aggregate = zeros(numel(op_points), numel(controllers), N1+N2);
y_individual = zeros(numel(individual_models), numel(op_points), numel(controllers), N1+N2);

% For each step response to a specific operating point
for point = 1:numel(op_points)
    ref = [ones(N1,1); ones(N2,1) .* op_points(point)];

    % Compute trace for each controller
    for j = 1:numel(controllers)
        
        y_aggregate(point, j, :) = simulate_closedloop(...
            aggregate_model, controllers{j}, ref);

        % And iterate over individual models
        for i = 1:numel(individual_models)
            y_individual(i, point, j,:) = simulate_closedloop( ...
                individual_models(i).model, controllers{j}, ref);
        end
    end
end

%% Load MPC / LQR results from python code
mpcdata = load("mpc_response.mat");
y_individual(:, :, 4, :) = mpcdata.mpc(2:51,:,:); 
y_aggregate(:, 4, :) = mpcdata.mpc(51,:,:); 

y_individual(:, :, 3, :) = mpcdata.lqr(2:51,:,:); 
y_aggregate(:, 3, :) = mpcdata.lqr(51,:,:); 

%% Plot
[width, height, linestyles, lw, colors] = get_style();
[fig, ax] = fixed_axes_layout(height*3.5, 13.3, 5, 5, vSpacing=0.5);
for point = 1:size(ax, 2)
    boxplot_position = ax(5, point).Position;
    boxplot_position(2) = boxplot_position(2) - 0.5;
    ax(5, point).Position = boxplot_position;
end
boxplot_names = ["PI", "GS", "LQR", "MPC"];
hatch_styles = {'fill', 'single', 'single', 'cross'};
hatch_density = 18;
max_overshoot = 0;
t = (0:N1+N2-1) * 15 / 60;

response_limits = [0.4, 1.05];

for point = 1:numel(op_points)
    ref = [ones(N1,1); ones(N2,1) .* op_points(point)];

    % Plot traces for each controller
    for j = 1:4
        axes(ax(j, point));
        hold on

        plot(t, squeeze(y_individual(:, point, j, :))', Color=[colors{j},0.1], LineWidth=lw);
        plot(t, squeeze(y_aggregate(point, j, :))', Color=[colors{j},1], LineWidth=lw);

        stairs(t, ref', "--k", LineWidth=lw)
        xlim([0, 20])
        ylim(response_limits)
        xticks(0:5:20)
        grid on
        hold off
    end
    
    agg_overshoot = max(0, op_points(point) - squeeze(min(y_aggregate(point, :, :), [], 3))) ./ (1-op_points(point)) * 100; 
    ind_overshoot = max(0, op_points(point) - squeeze(min(y_individual(:, point, :, :), [], 4))) ./ (1-op_points(point)) * 100; 

    axes(ax(5, point))
    boxplot(ind_overshoot, "Symbol", ".k")
    set(findobj(ax(5, point), 'Type', 'line'), 'LineWidth', lw)
    hold on
    for j = 1:4
        scatter(j, agg_overshoot(j), lw*20, "*", "filled", ...
            "MarkerEdgeColor", colors{j}, "MarkerFaceColor", colors{j}, ...
            "MarkerFaceAlpha", 1, "MarkerEdgeAlpha", 1)
    end
    ylim(overshoot_limits)
    grid on
end

% Use a common overshoot range, sized to the data, with slight lower padding
% so boxes near zero do not sit on the bottom axis edge.
if max_overshoot == 0
    max_overshoot = 1;
end
overshoot_padding = 0.05 * max_overshoot;


if do_styling 
% Apply the shared main-figure axes styling and labels.
for point = 1:numel(op_points)
    title(ax(1, point), "y = " + string(op_points(point)))
    for j = 1:4

        if point > 1
            set(ax(j, point), "YTickLabel", [])
        end
        if j < 4
            set(ax(j, point), "XTickLabel", [])
        else
            xlabel(ax(j, point), "Time (min)")
        end
        set(ax(j, point), "XTick", 0:5:20)
    end

    set(ax(5, point), "XTick", 1:4, "XTickLabel", boxplot_names)
    ylim(ax(5, point), overshoot_limits)
    if point > 1
        set(ax(5, point), "YTickLabel", [])
    end
    if point == 1
        ylabel(ax(5, 1), "Overshoot (%)")
    end

    % Color and hatch each controller's box using the main-figure styling.
    boxes = findobj(ax(5, point), 'Tag', 'Box');
    medians = findobj(ax(5, point), 'Tag', 'Median');
    for i = 1:numel(boxes)
        controller = round(mean(boxes(i).XData));
        boxes(i).LineStyle = 'none';
        box_patch = patch(ax(5, point), boxes(i).XData, boxes(i).YData, colors{controller}, ...
            'FaceAlpha', 0.25, 'EdgeColor', colors{controller});

        medians(i).Color = colors{controller};
        medians(i).LineWidth = lw;
    end

    set(findobj(ax(5, point), 'Tag', 'Upper Whisker'), 'LineStyle', '-', 'Color', 'k', 'LineWidth', lw)
    set(findobj(ax(5, point), 'Tag', 'Lower Whisker'), 'LineStyle', '-', 'Color', 'k', 'LineWidth', lw)
    set(findobj(ax(5, point), 'Tag', 'Cap'), 'Color', 'k', 'LineWidth', lw)
end


% Apply the three-part y-label to each controller row.
for j = 1:4
    dualYLabel(ax(j,1), "Nucleus Int.", "(norm. max int.)")
    controller_label = text(ax(j,1), 0, 0, boxplot_names(j));
    controller_label.Units = 'centimeters';
    controller_label.FontName = ax(j,1).FontName;
    controller_label.FontSize = 7;
    controller_label.Rotation = 90;
    controller_label.HorizontalAlignment = 'center';
    controller_label.VerticalAlignment = 'bottom';
    controller_label.Position = [-1.2, ax(j,1).Position(4)/2, 0];
end

update_axes(ax, setYTicks=false)

exportgraphics(fig, "figures/supp_stepresponses.pdf", "ContentType", "vector", "BackgroundColor", "none")

end

function y = simulate_closedloop(model, controller, ref)
    N = length(ref);

    [A, B1, B2, C, x] = get_lexy_matrices(model.Parameters(:).Value);

    B = B1 + B2;
    y = zeros(1, N);
    y(1) = C * x;
    applied_input = 0;
    dt = 15;

    for k = 1:N-1
        % Match simulate_cl.m: propagate with the previously applied input,
        % then update the combined Kalman/LQR controller from the new output.
        x = expm((A + applied_input * B) * dt) * x;
        y(k+1) = C * x;
        [controller, applied_input] = controller.step( ...
            y(k+1), applied_input, ref(k), ref(k));
    end
end