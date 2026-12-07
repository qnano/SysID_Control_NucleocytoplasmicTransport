% Get models
[aggregate_model, individual_models, ~] = get_greybox_models();

aggregate_model_parameters = [aggregate_model.Parameters(:).Value];

% Get number of individual models
Nmodels = size(individual_models, 2);
Nparams = numel(aggregate_model_parameters); % Number of parameters per model

% Preallocate matrix to store parameter values
paramMatrix = zeros(Nparams, Nmodels);

% Loop through each model and extract parameters
for i = 1:Nmodels
    paramMatrix(:,i) = [individual_models(i).model.Parameters.Value];
end

all_parameters = [aggregate_model_parameters', paramMatrix];

% Number of x-axis samples, and PI controller parity
N = 1000;
parity = -1;
op_points = linspace(1, 0.5, 5);    % Operating points
w = logspace(-4.5, log10(pi/15) - 1e-2, N);             % Frequency range

% Define PID controller objects
PIDControl = pid(2.8, 0.013, 0, 0, 15);
PIDControllers = [
    pid(3.5, 0.025, 0, 0, 15);
    pid(2.8, 0.013, 0, 0, 15);
    pid(2.4, 0.01, 0, 0, 15);
    pid(1.5, 0.0045, 0, 0, 15);
    pid(1, 0.0027, 0, 0, 15);
    ];


% Setup data matrices (
collected_mag_norm  = zeros(length(all_parameters), N, length(op_points));
collected_mag_gs    = zeros(length(all_parameters), N, length(op_points));

sens_mag_norm  = zeros(length(all_parameters), N, length(op_points));
sens_mag_gs    = zeros(length(all_parameters), N, length(op_points));

collected_ph_norm  = zeros(length(all_parameters), N, length(op_points));
collected_ph_gs    = zeros(length(all_parameters), N, length(op_points));

sens_ph_norm  = zeros(length(all_parameters), N, length(op_points));
sens_ph_gs    = zeros(length(all_parameters), N, length(op_points));

% Computing linearizations

for i = 1:size(all_parameters, 2)
    
    modelprops = get_model_function_handle(all_parameters(:,i));

    for op_point = 1:length(op_points)
        lin_sys = get_linearization(modelprops, op_points(op_point));

        % Closed-loop transfer function
        fbsys = feedback(lin_sys * PIDControl, parity);
        [mag, ph, ~] = bode(fbsys, w);
        collected_mag_norm(i, :, op_point) = mag;
        collected_ph_norm(i, :, op_point) = ph; %mod(ph, 360);
        
        fbsysgs = feedback(lin_sys * PIDControllers(op_point), parity);
        [mag_gs, ph, ~] = bode(fbsysgs, w);
        collected_mag_gs(i, :, op_point) = mag_gs;
        collected_ph_gs(i, :, op_point) = ph;% mod(ph, 360);

        % Noise sensitivity function
        fbsys = feedback(1, lin_sys * PIDControl, 1);
        [mag, ph, ~] = bode(fbsys, w);
        sens_mag_norm(i, :, op_point) = mag;
        sens_ph_norm(i,:,op_point) = ph; %mod(ph, 360);

        fbsysgs = feedback(1, lin_sys * PIDControllers(op_point), 1);
        [mag_gs, ph, ~] = bode(fbsysgs, w);
        sens_mag_gs(i, :, op_point) = mag_gs;
        sens_ph_gs(i, :, op_point) = ph; %mod(ph, 360);
    end
end

% Compute all data arrays
mean_norm = squeeze(mean(collected_mag_norm(2:end,:,:), 1));
std_norm = squeeze(std(collected_mag_norm(2:end,:,:), 1));


mean_gs = squeeze(mean(collected_mag_gs(2:end,:,:), 1));
std_gs = squeeze(std(collected_mag_gs(2:end,:,:), 1));


mean_sens_norm = squeeze(mean(sens_mag_norm(2:end,:,:), 1));
std_sens_norm  = squeeze(std(sens_mag_norm(2:end,:,:), 1));

mean_sens_gs = squeeze(mean(sens_mag_gs(2:end,:,:), 1));
std_sens_gs  = squeeze(std(sens_mag_gs(2:end,:,:), 1));

[mean_ph_norm, std_ph_norm] = circular_statistics(collected_ph_norm(2:end,:,:));

[mean_ph_gs, std_ph_gs] = circular_statistics(collected_ph_gs(2:end,:,:));

[mean_sensph_norm, std_sensph_norm] = circular_statistics(sens_ph_norm(2:end,:,:));

[mean_sensph_gs, std_sensph_gs] = circular_statistics(sens_ph_gs(2:end,:,:));


if ~exist('figures', 'dir'), mkdir('figures'); end

% Generate two SVGs/PDFs: (PI only) and (PI + GS)
for stage = 1:2
    [width, height, linestyles, lw, colors] = get_style();
    [fig, ax] = fixed_axes_layout(height, 11, 2, 5, Spacing=0.25);

    % Plot all data per operating point
    for op_point = 1:length(op_points)
        axes(ax(1, op_point));
        hold on

        % PI Transfer gain 
        loglog( w / 2 / pi, collected_mag_norm(1, :, op_point), Color=colors{1});
        patch([w fliplr(w)]' / 2/ pi, [max(mean_norm(:,op_point)-std_norm(:,op_point), 0.0001); flipud(mean_norm(:,op_point)+std_norm(:,op_point))], colors{1}, 'FaceAlpha',0.25, 'EdgeColor', colors{1}, "EdgeAlpha", 0.3);

        % PI Sensitivity gain
        loglog( w / 2 / pi, sens_mag_norm(1, :, op_point), Color=colors{3});
        patch([w fliplr(w)]' / 2/ pi, [max(mean_sens_norm(:,op_point)-std_sens_norm(:,op_point), 0.0001); flipud(mean_sens_norm(:,op_point)+std_sens_norm(:,op_point))], colors{3}, 'FaceAlpha',0.25, 'EdgeColor', colors{3}, "EdgeAlpha", 0.3);

        % GS Transfer & Sensitivity
        if stage >= 2
            loglog( w / 2 / pi, collected_mag_gs(1, :, op_point), Color=colors{2});
            patch([w fliplr(w)]' / 2/ pi, [max(mean_gs(:,op_point)-std_gs(:,op_point), 0.0001); flipud(mean_gs(:,op_point)+std_gs(:,op_point))], colors{2}, 'FaceAlpha',0.25, 'EdgeColor',colors{2}, "EdgeAlpha", 0.3);

            loglog( w / 2 / pi, sens_mag_gs(1, :, op_point), Color=colors{4});
            patch([w fliplr(w)]' / 2/ pi, [max(mean_sens_gs(:,op_point)-std_sens_gs(:,op_point), 0.0001); flipud(mean_sens_gs(:,op_point)+std_sens_gs(:,op_point))], colors{4}, 'FaceAlpha',0.25, 'EdgeColor',colors{4}, "EdgeAlpha", 0.3);
        end
        
        % Styling and limits
        xlim([0.9e-5, pi/15 / 2/ pi]);
        ylim([1e-1, 3]);

        % 5% overshoot bound
        plot(xlim, [1.05, 1.05], '--k', HandleVisibility="off")

        grid on
        set(gca,'xscale', 'log', "MinorGridLineStyle", "-", "MinorGridAlpha", 0.05);
        set(gca,'yscale','log', 'xscale', 'log', "MinorGridLineStyle", "-", "MinorGridAlpha", 0.05); 
        set(gca, "XTickLabel", []);
        title("y = " + string(op_points(op_point)))
        
        if op_point > 1
            set(gca,'YTickLabel',[]);
        end
        hold off

        %% Phase
        axes(ax(2, op_point))
        hold on
        
        % PI Transfer phase
        semilogx(w / 2 / pi, mod( collected_ph_norm(1, :, op_point) + 180, 360) - 180, Color=colors{1});
        patch([w fliplr(w)]' / 2 / pi, ...
              [mean_ph_norm(:,op_point)-std_ph_norm(:,op_point); flipud(mean_ph_norm(:,op_point)+std_ph_norm(:,op_point))], ...
              colors{1}, 'FaceAlpha',0.25, 'EdgeColor', colors{1}, "EdgeAlpha", 0.3);

        % PI Sensitivity phase
        semilogx(w / 2 / pi, mod( sens_ph_norm(1, :, op_point) + 180, 360) - 180, Color=colors{3});
        patch([w fliplr(w)]' / 2 / pi, ...
              [mean_sensph_norm(:,op_point)-std_sensph_norm(:,op_point); flipud(mean_sensph_norm(:,op_point)+std_sensph_norm(:,op_point))], ...
              colors{3}, 'FaceAlpha',0.25, 'EdgeColor', colors{3}, "EdgeAlpha", 0.3);

        % GS Transfer & Sensitivity phase
        if stage >= 2
            semilogx(w / 2 / pi, mod( collected_ph_gs(1, :, op_point) + 180, 360) - 180, Color=colors{2});
            patch([w fliplr(w)]' / 2 / pi, ...
                  [mean_ph_gs(:,op_point)-std_ph_gs(:,op_point); flipud(mean_ph_gs(:,op_point)+std_ph_gs(:,op_point))], ...
                  colors{2}, 'FaceAlpha',0.25, 'EdgeColor', colors{2}, "EdgeAlpha", 0.3);

            semilogx(w / 2 / pi, mod( sens_ph_gs(1, :, op_point) + 180, 360) - 180, Color=colors{4});
            patch([w fliplr(w)]' / 2 / pi, ...
                  [mean_sensph_gs(:,op_point)-std_sensph_gs(:,op_point); flipud(mean_sensph_gs(:,op_point)+std_sensph_gs(:,op_point))], ...
                  colors{4}, 'FaceAlpha',0.25, 'EdgeColor', colors{4}, "EdgeAlpha", 0.3);
        end

        % Styling
        set(gca,'xscale', 'log', "MinorGridLineStyle", "-", "MinorGridAlpha", 0.05); 
        xlim([0.9e-5, pi /15 / 2/ pi]);
        ylim([0, 180])
        yticks([0, 90, 180])
        grid on
        if op_point > 1
            set(gca,'YTickLabel',[]);
        end
        hold off
        
        xticks(ax(2, op_point), [1e-5, 1e-4, 1e-3, 1e-2, 1e-1, 1])
    end

    % Labeling
    dualYLabel(ax(1,1), "Nucleus", "Gain (-)")

    axes(ax(2,1))
    xlabel("f");
    xlabel("f (Hz)")
    dualYLabel(ax(2,1), "Phase", "(deg)")

    ax_legend = axes('Parent', fig, ...
        'Units', 'normalized', ...
        'Position', [-0.36 -0.58 1 1], ...
        'Visible', 'off', 'FontSize', 8);

    % Create handles for constant legend across both stages
    hold on
    m1 = plot(nan, nan, ".", color=colors{1});
    m2 = plot(nan, nan, ".", color=colors{2});
    m3 = plot(nan, nan, ".", color=colors{3});
    m4 = plot(nan, nan, ".", color=colors{4});
    tmp = patch([nan nan], [nan nan], colors{1}, 'FaceAlpha',0.25, 'EdgeColor', colors{1}, "EdgeAlpha", 0.3);
    hold off

    l = legend(ax_legend, [tmp, m1, m2, m3, m4], ["std", "PI Trans.", "GS Trans.", "PI Sens.", "GS Sens."], "NumColumns", 5, "EdgeColor", "none",  "IconColumnWidth", 5);
    update_axes(ax)
    drawnow;

    switch stage
        case 1
            suffix = "1_pi";
        case 2
            suffix = "2_gs";
    end

    exportgraphics(fig, sprintf("figures/freq_response_%s.pdf", suffix), "ContentType", "vector", "BackgroundColor", "none", "PreserveAspectRatio", "on");
    exportgraphics(fig, sprintf("figures/freq_response_%s.svg", suffix), "ContentType", "vector", "BackgroundColor", "none", "PreserveAspectRatio", "on");

    if stage == 2
        exportgraphics(fig, "figures/freq_response.pdf", "ContentType", "vector", "BackgroundColor", "none", "PreserveAspectRatio", "on");
        exportgraphics(fig, "figures/freq_response.svg", "ContentType", "vector", "BackgroundColor", "none", "PreserveAspectRatio", "on");
    end

    close(fig);
end

function lin_sys = get_linearization(modelprops, op)
    % Handle to compute linearization based on model parameters
    options = optimoptions('fsolve','Display','off');
    
    % Parametric solve for input where saturation point equals the
    % normalized saturation value. (i.e. where c0(u) = op)
    sol = @(u) modelprops.c0(u) - op;
    u_lin = fsolve(sol, 1, options);

    % Compute state associated to saturation point by taking t very large
    % in model evolution
    x_lin = modelprops.x_lin(u_lin);

    offsets.x = x_lin;
    offsets.u = u_lin;
    offsets.y = modelprops.y_min;

    % Linearized system formulation
    lin_sys = ss(modelprops.A + u_lin * modelprops.B, modelprops.B * x_lin, modelprops.C, [], "Offsets", offsets) / (modelprops.y_max - modelprops.y_min);
    lin_sys = c2d(lin_sys, 15);
end

function [modelprops] = get_model_function_handle(pars)
    % Collect model matrices and properties in a struct for easy acces
    tmp = num2cell(pars);

    [A, B1, B2, C, x0, x_eq, ymax, ymin] = get_lexy_matrices(tmp{:});
    modelprops.x0 = x0;  % Normalize so that initial value is 1
    modelprops.A = A;
    modelprops.B = B1 + B2;
    modelprops.C = C;
    
    modelprops.y_max = ymax;            % Lowest measurement point
    modelprops.y_min  = ymin;           % Highest measurement point    
    modelprops.y_min = 0;

    % Equilibrium condition as infinite-time evolution
    modelprops.x_lin = x_eq;
    modelprops.y0 = @(u) C * modelprops.x_lin(u);
    modelprops.c0 = @(u) (modelprops.y0(u) - modelprops.y_min) / (modelprops.y_max - modelprops.y_min);
end


function [mu, sigma] = circular_statistics(phase, axis)
    % Phase statistics might be shifted by 360 degrees, making calculating
    % statistics difficult if you dont assume a single reference point

    phase_rad = phase * pi / 180;

    mu = atan2(mean(sin(phase_rad), 1), mean(cos(phase_rad), 1)) * 180 / pi;
    R = sqrt(mean(cos(phase_rad), 1).^2 + mean(sin(phase_rad), 1).^2);

    sigma = sqrt(-2 * log(R)) * 180 / pi;

    mu = squeeze(mu);
    sigma = squeeze(sigma);
end