function [z_est, y_est] = sim_kalman(input_data, meas_data, offs, kalmanfilter, mode)
    % mode = 0 Filtering mode
    % mode = 1 Prediction mode
    
    
    N = length(input_data);

    z_est = zeros(kalmanfilter.n,N-1);
    y_est = zeros(1,N-1);
    

    for i = 1:N-1
        switch mode
            case 1
                % Measurement update
                kalmanfilter = kalmanfilter.measurement_update(meas_data(i) - offs.y);
                
                % Prediction update
                kalmanfilter = kalmanfilter.prediction_step(input_data(i) - offs.u);
            case 0
                % Prediction update
                kalmanfilter = kalmanfilter.prediction_step(input_data(i) - offs.u);

                % Measurement update
                kalmanfilter = kalmanfilter.measurement_update(meas_data(i+1) - offs.y);
        end
    
        % Extract predicted state estimate
        z_est(:,i) = kalmanfilter.xhat + [offs.z; zeros(length(kalmanfilter.xhat) - length(offs.z),1)];
        y_est(:,i) = kalmanfilter.C * kalmanfilter.xhat + offs.y;
    end
end