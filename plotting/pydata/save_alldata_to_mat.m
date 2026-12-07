experiments = {"identification", "PI_step", "GS_step", "LQR_step", "MPC_step", "PI_chirp", "GS_chirp", "LQR_chirp", "MPC_chirp", "DMPC", "PI_lept", "LQR_lept", "MPC_lept"};

for n = 1:numel(experiments)
    data = get_newdata(experiments{n}, true);
    
    compatsave("plotting/pydata/experiment_data_" + experiments{n} + ".mat", "data");
end
