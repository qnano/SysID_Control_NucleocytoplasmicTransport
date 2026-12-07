close all;
clear all;
rng(1); 
sim_data = load("plotting/data/simulation_data.mat").sim_data;
data_idx = 3;


[aggregate_model, individual_models, ~] = get_greybox_models();

% Get optimal Q
Q_opt = load("plotting/data/optimal_kalman_gain.mat").Q_opt;
Q_heur = diag([0.01, 0.01, 0.01, 0.1, 0.1]);

R = 0.02;

offsets.u = 0.1;
[A, B1, B2, C, x0, ~, ~] = get_lexy_matrices(aggregate_model.Parameters(:).Value);
[lin_sys, Tl, Tr, x_eq, z_eq, unit_idx] = lqr_linearization(A, B1+B2, C, offsets.u, 15, x0);
offsets.y = C * x_eq;
offsets.z = z_eq;
offsets.x = x_eq;

S = diag([0.999, 0.999]);
Cd = [0, 1];
B_dist = [[0;0;1], zeros(3,1)];
dist_sys = ss([lin_sys.A, B_dist; zeros(2,3), S], [lin_sys.B; zeros(2,1)], [lin_sys.C, Cd], [], 15);


opt_kalman = kalman_filter_object(dist_sys, zeros(5,1), Q_opt, R);
heur_kalman = kalman_filter_object(dist_sys, zeros(5,1), Q_heur, R);

[opt_z_pred, opt_y_pred] = sim_kalman(sim_data(data_idx).y_true.u, sim_data(data_idx).y_ref.y, offsets, opt_kalman, 0);
[heur_z_pred, heur_y_pred] = sim_kalman(sim_data(data_idx).y_true.u, sim_data(data_idx).y_ref.y, offsets, heur_kalman, 0);

%% Recover state
x = sim_data(data_idx).x_agg(2:end,:);
y = sim_data(data_idx).y_ref.y(2:end);
N = size(x,1);

delta_opt_z = opt_z_pred(1:3, :) - offsets.z;
delta_heur_z = heur_z_pred(1:3, :) - offsets.z;

opt_x_pred = zeros(4, N);
opt_x_pred(1:unit_idx-1, :) = delta_opt_z(1:unit_idx-1, :);
opt_x_pred(unit_idx+1:end, :) = delta_opt_z(unit_idx:3, :);

heur_x_pred = zeros(4, N);
heur_x_pred(1:unit_idx-1, :) = delta_heur_z(1:unit_idx-1, :);
heur_x_pred(unit_idx+1:end, :) = delta_heur_z(unit_idx:3, :);

opt_x_pred = Tr * opt_x_pred + offsets.x;
heur_x_pred = Tr * heur_x_pred + offsets.x;




%% Plotting

mainlabels = {"Nucleus (act.)", "Nucleus (dark)", "Cytosol (act.)", "Cytosol (dark)", "State dist.", "Meas. dist."};
sublabels = {"$n_a$ \textsf{(a.u.)}", "$n_d$ \textsf{(a.u.)}", "$c_a$ \textsf{(a.u.)}", "$c_d$ \textsf{(a.u.)}", "$w_z$ \textsf{(a.u.)}", "$w_d$ \textsf{(a.u.)}"};


[width, height, linestyles, lw, colors] = get_style();
[fig, ax] = fixed_axes_layout(height*2, 11, 3, 2, vSpacing=1.2);

% Extend the figure with a full-width output axis below the existing grid.
output_height = height/2;
vertical_spacing = 1.0;
figure_position = fig.Position;
figure_position(4) = figure_position(4) + output_height + vertical_spacing;
set(fig, 'Position', figure_position, ...
    'PaperPosition', [0, 0, figure_position(3), figure_position(4)], ...
    'PaperSize', [figure_position(3), figure_position(4)]);

for i = 1:numel(ax)
    position = ax(i).Position;
    position(2) = position(2) + output_height + vertical_spacing;
    ax(i).Position = position;
end

left_position = ax(1,1).Position;
right_position = ax(1,2).Position;
bottom_position = ax(3,1).Position;
output_ax = axes('Parent', fig, 'Units', 'centimeters', ...
    'Position', [left_position(1), bottom_position(2) - output_height - vertical_spacing, ...
        right_position(1) + right_position(3) - left_position(1), output_height]);

t = 0:15:((N-1)*15);

for i = 1:4
    axes(ax(floor((i+1) ./ 2),mod(i+1,2) + 1 ));
    hold on
    
    % True state
    plot(t./ 60, x(:,i), Color=colors{1} );

    % Estimate
    plot(t ./ 60, heur_x_pred(i,:), "-.",  Color=colors{4});
    plot(t ./ 60, opt_x_pred(i,:), "--",  Color=colors{2});

    % Error
    plot(t./ 60, abs(heur_x_pred(i,:) - x(:,i)'), Color=colors{5} )
    plot(t./ 60, abs(opt_x_pred(i,:) - x(:,i)'), Color=colors{3} )

    ylim([-0.1,1])
    xlim([0, 80]);
    set(gca, "XTickLabel", []);
    % ylabel(lbls{i}, 'Interpreter','latex');
    dualYLabel(ax(floor((i+1) ./ 2),mod(i+1,2) + 1 ), mainlabels{i}, sublabels{i}, tex=true)

    grid on
    hold off
end

% Disturbance states
axes(ax(3,1))
hold on

plot(t./ 60, heur_z_pred(4,:), "-.", Color=colors{4})
plot(t./ 60, opt_z_pred(4,:), "--", Color=colors{2})

ylim([-0.5,0.5])
xlim([0, 80]);
dualYLabel(ax(3,1), mainlabels{5}, sublabels{5}, tex=true)
xlabel("Time (min)")
grid on
axes(ax(3,2))
hold on

plot(t./ 60, heur_z_pred(5,:), "-.", Color=colors{4})
plot(t./ 60, opt_z_pred(5,:), "--", Color=colors{2})

dualYLabel(ax(3,2), mainlabels{6}, sublabels{6}, tex=true)
xlabel("Time (min)")
ylim([-0.5,0.5])
xlim([0, 80]);
grid on

axes(ax(2,2));
ylim([0,0.5])
axes(ax(2,1));
ylim([0, 1.4])

update_axes(ax);

%% Output comparison
axes(output_ax);
hold on
plot(t./ 60, y, Color=colors{1});
plot(t./ 60, heur_y_pred, "-.", Color=colors{4});

plot(t./ 60, opt_y_pred, "--", Color=colors{2});
plot(t./ 60, abs(heur_y_pred - y'), Color=colors{5})
plot(t./ 60, abs(opt_y_pred - y'), Color=colors{3})

xlim([0, 80]);
grid on
dualYLabel(output_ax, "Nucleus Int.", "(norm. max int.)", offset=-0.1)
xlab = xlabel("Time (min)");
xlab.Position(1) = xlab.Position(1) - 30;
xlab.Position(2) = xlab.Position(2) - 0.1;
ylim([0,1])
hold off
update_axes(output_ax)
l = legend(["Simulation", "KF (heur.)", "KF (opt.)", "Error (heur.)", "Error (opt.)"], ...
    NumColumns=5, Box="off", Units="centimeters", Position=[17, 8.8, 1, 1]);
l.IconColumnWidth = l.FontSize;
drawnow;

exportgraphics(fig, "figures/kalman_response.pdf","ContentType", "vector", 'BackgroundColor', 'none');