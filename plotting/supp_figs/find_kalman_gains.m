% Minimize Kalman estimate from true measurement data against simulated
% states

rng(1); 
sim_data = load("plotting/data/simulation_data.mat").sim_data;

% Reformat data
udata = arrayfun(@(x) x.y_true.u', sim_data, 'UniformOutput', false);
ydata = arrayfun(@(x) x.y_true.y', sim_data, 'UniformOutput', false);
zdata = {sim_data.x_agg};

udata = vertcat(udata{:});
ydata = vertcat(ydata{:});

[aggregate_model, ~, ~] = get_greybox_models();

% Determined noise level previously
R = 0.02;

% Get linearization
offsets.u = 0.1;
[A, B1, B2, C, x0, ~, ~] = get_lexy_matrices(aggregate_model.Parameters(:).Value);
[lin_sys, Tl, Tr, x_eq, z_eq, unit_idx] = lqr_linearization(A, B1+B2, C, offsets.u, 15, x0);
Tl(unit_idx,:) = [];

% Define extended model for disturbance states
S = diag([0.99, 0.99]);
Cd = [0, 1];
B_dist = [[0;0;1], zeros(3,1)];

dist_sys = ss([lin_sys.A, B_dist; zeros(2,3), S], [lin_sys.B; zeros(2,1)], [lin_sys.C, Cd], [], 15);


offsets.y = C * x_eq;
offsets.z = z_eq;

% Transform state data to other coordinate frame
zdata = arrayfun(@(x) Tl * x{:}', zdata, 'UniformOutput', false);
zdata = cat(3, zdata{:});
zdata = permute(zdata, [3, 1, 2]);

% Configure optimization problem
init_opt = eye(5) * 0.1 + rand(5,5) * 0.001;
init_opt = init_opt * init_opt';
init_opt = init_opt(:) ;

A_symm = get_symmetry_constraint(5);
opt_fun = @(qr_flattened) get_cost(qr_flattened, dist_sys, udata, ydata, zdata, offsets, R);


%% Execute optimization
optsm = optimoptions("patternsearch",Algorithm="classic");
x = patternsearch(opt_fun, init_opt, [], [],A_symm,zeros(5*5,1), -ones(5*5,1), ones(5*5),@pos_def_con, optsm); 

% Recover Q:
Q_opt = reshape(x(1:25), [5,5]);

%% Store Q
save("plotting/data/optimal_kalman_gain.mat", "Q_opt")

function [c, c_eq] = pos_def_con(x) 
    c =-eigs(reshape(x, [5,5]));
    c_eq = 0;
end

% Preprocess:
% x Compute linearization / state transformation
% x Simulate all refined model traces
% x Convert state trace using state transformation / linearization

% Define function that takes KF gains -> errors
% KF gains -> Model setup
% Model -> Simulate against input for all output traces
% Calculate error state output traces vs state estimate KF 




function total_cost = get_cost(noise_params, lin_sys, input_data, meas_data, state_data, offs, R)

    % Reshape into kalman format
    Q = reshape(noise_params, [5,5]);

    % Construct kalman filter object
    kalmanfilter = kalman_filter_object(lin_sys, zeros(5,1), Q, R);

    num_traces = size(state_data, 1);
    N = size(meas_data, 2);
    z_est = zeros(num_traces,3,N-1);
    y_est = zeros(num_traces,N-1);

    % For each trace, pass the kalman filter over the data
    for i = 1:num_traces
        [z_tmp , y_est(i,:)] = sim_kalman(input_data(i,:), meas_data(i,:), offs, kalmanfilter, 1);

        z_est(i,:,:) = z_tmp(1:3, :);
    end

    total_cost = sum(vecnorm((z_est - state_data(:,:,2:end)), 2, 2), "all") + 1e2 .* sum(sqrt((y_est - meas_data(:,2:end)).^2), "all");
end


function A = get_symmetry_constraint(n)
    %   A = GET_SYMMETRY_CONSTRAINT(n) returns an (n^2 x n^2) matrix.
    %   The constraint A * vec(M) = 0 ensures M is symmetric, to be used in
    %   nonlinear equality solver

    % Generate linear indices for column-major matrix M
    indices = reshape(1:n*n, n, n);
    
    % Transpose indices to represent the map M -> M'
    indices_T = indices';
    
    % p maps the linear index of an element in M to its location in M'
    p = indices_T(:);
    
    % K is an identity matrix with rows permuted by p.
    I_sq = eye(n^2); 
    K = I_sq(p, :);
    
    % 5. Formulate A
    A = I_sq - K;
end