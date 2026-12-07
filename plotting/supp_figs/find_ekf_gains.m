% Minimize Kalman estimate from true measurement data against simulated
% states

rng(1); 
sim_data = load("plotting/data/simulation_data.mat").sim_data;

% Reformat data
udata = arrayfun(@(x) x.y_true.u', sim_data, 'UniformOutput', false);
ydata = arrayfun(@(x) x.y_true.y', sim_data, 'UniformOutput', false);
zdata = cat(3, sim_data.x_agg);
zdata = permute(zdata, [3, 2, 1]);


udata = vertcat(udata{:});
ydata = vertcat(ydata{:});

[aggregate_model, ~, ~] = get_greybox_models();

% Determined noise level previously
R = 0.02;
nx = 5;

offsets.u = 0;
offsets.x = zeros(4,1);
offsets.y = 0;
offsets.z = zeros(4,1);

% Configure optimization problem
init_opt = eye(nx) * 0.1 + rand(nx, nx) * 0.001;
init_opt = init_opt * init_opt';
init_opt = init_opt(:) ;

A_symm = get_symmetry_constraint(5);
opt_fun = @(qr_flattened) get_cost(qr_flattened, {aggregate_model.Parameters(:).Value}, udata, ydata, zdata, offsets, R);


%% Execute optimization
optsm = optimoptions("patternsearch",Algorithm="classic");
x = patternsearch(opt_fun, init_opt, [], [],A_symm,zeros(nx * nx, 1), -ones(nx * nx,1), ones(nx * nx,1),@pos_def_con, optsm); 

% Recover Q:
Q_opt = reshape(x, [nx, nx]);

%% Store Q
save("plotting/data/optimal_ekf_gain.mat", "Q_opt")

function [c, c_eq] = pos_def_con(x) 
    c =-eigs(reshape(x, [5, 5]));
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




function total_cost = get_cost(noise_params, pars, input_data, meas_data, state_data, offs, R)

    % Reshape into kalman format
    Q = reshape(noise_params, [5, 5]);

    % Construct kalman filter object
    kalmanfilter = extendedkalman_filter_object(pars, Q, R);

    num_traces = size(state_data, 1);
    N = size(meas_data, 2);
    x_est = zeros(num_traces,4,N-1);
    y_est = zeros(num_traces,N-1);

    % For each trace, pass the kalman filter over the data
    for i = 1:num_traces
        [x_tmp , y_est(i,:)] = sim_kalman(input_data(i,:), meas_data(i,:), offs, kalmanfilter, 1);

        x_est(i,:,:) = x_tmp(1:4, :);
    end

    total_cost = sum(vecnorm((x_est - state_data(:,:,2:end)), 2, 2), "all") + 1e2 .* sum(sqrt((y_est - meas_data(:,2:end)).^2), "all");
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