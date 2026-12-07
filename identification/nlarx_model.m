%%% Script for fitting the GP model against measurement data.

clear
all_data = get_newdata("identification");
train_data = all_data.train_data;

% Format string for storing iddata object
today = string(datetime("today", "Format", "uuuu-MM-dd"));
models(1,1) = struct("model", []); 
max_horizon = 15;
use_idx = 4;

% Optimization configuration
vars = [train_data.OutputName, train_data.InputName];
opt = nlarxOptions("Focus", "prediction");
opt.Regularization.Lambda = 0.01;


for horizon = 1:max_horizon
    disp("Fitting horizon " + string(horizon))
    
    % Configure regressor
    poly_reg = linearRegressor(vars, {1:horizon, 1:horizon});

    % Fit model
    models(horizon).model = nlarx(train_data, poly_reg, "idGaussianProcess", opt);    
end
%%

model_use = models(use_idx);
%
save("models/nlarx/" + today + "_gp_multiorder", "models", '-v7.3');
save("models/nlarx/" + today + "_gp_single", "model_use")
