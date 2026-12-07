classdef extendedkalman_filter_object
    %UNTITLED Summary of this class goes here
    %   Detailed explanation goes here

    properties
        A
        B
        B_dist
        C
        Q
        R
        xhat
        ymin
        ymax
        Pk
        dt
        n
    end

    methods
        function obj = extendedkalman_filter_object(pars, Q, R)
            %UNTITLED Construct an instance of this class
            %   Detailed explanation goes here
            [obj.A, obj.B, ~, obj.C, obj.xhat, obj.ymax, obj.ymin] = get_lexy_matrices(pars{:});

            obj.n = size(obj.A, 1) + 1;
            obj.xhat = [obj.xhat; 0.0];

            obj.B_dist = zeros(4, 1);

            obj.C = [obj.C, 1];

            obj.Pk = eye(obj.n) * 1;
            obj.Q = Q;
            obj.R = R;
            obj.dt = 15;
        end

        function obj = prediction_step(obj, input)
            
            % Estimate at timestep k given k-1
            Fk = [expm((obj.A + input * obj.B) * obj.dt), zeros(4,1); zeros(1,4), 0];
            obj.xhat = Fk * obj.xhat;

            obj.Pk = Fk * obj.Pk * Fk' + obj.Q;
        end



        function obj = measurement_update(obj, measurement)
            K = obj.Pk * obj.C' / (obj.C * obj.Pk * obj.C' + obj.R);

            % Estimate at timestep k given k
            obj.xhat = obj.xhat + K * (measurement - obj.C * obj.xhat);
            obj.Pk = (eye(5) - K * obj.C) * obj.Pk;


        end
    end
end