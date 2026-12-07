classdef kalman_filter_object
    %UNTITLED Summary of this class goes here
    %   Detailed explanation goes here

    properties
        A
        B
        C
        Q
        R
        xhat
        n
        Pk
        dt
    end

    methods
        function obj = kalman_filter_object(sys, x0, Q, R)
            %UNTITLED Construct an instance of this class
            %   Detailed explanation goes here

            obj.n = size(sys.A, 1);
            obj.xhat = x0;
            obj.A = sys.A;
            obj.B = sys.B;
            obj.C = sys.C;

            obj.Pk = eye(obj.n) * 1e-3;
            obj.Q = Q;
            obj.R = R;
            obj.dt = sys.Ts;
        end

        function obj = prediction_step(obj, input)
            
            % Estimate at timestep k given k-1
            obj.xhat = obj.A * obj.xhat + obj.B * input;

            obj.Pk = obj.A  * obj.Pk * obj.A' + obj.Q;
        end



        function obj = measurement_update(obj, measurement)
            K = obj.Pk * obj.C' / (obj.C * obj.Pk * obj.C' + obj.R);

            % Estimate at timestep k given k
            obj.xhat = obj.xhat + K * (measurement - obj.C * obj.xhat);
            obj.Pk = (eye(obj.n) - K * obj.C) * obj.Pk;
        end
    end
end