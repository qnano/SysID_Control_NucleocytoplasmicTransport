classdef onnx_subnet
    %ONNX_SUBNET Summary of this class goes here
    %   Detailed explanation goes here
    
    properties
        f_params
        encoder_params
        decoder_params
        order
    end
    
    methods
        function obj = onnx_subnet(prop_file, encoder_file, decoder_file)
            %ONNX_SUBNET Construct an instance of this class
            %   Detailed explanation goes here
            


            obj.f_params = importONNXFunction(prop_file, 'models/subnet/fmatlab.m');
            obj.encoder_params = importONNXFunction(encoder_file, 'models/subnet/encoder_matlab.m');
            obj.decoder_params = importONNXFunction(decoder_file, 'models/subnet/decoder_matlab.m');

            obj.order = 4;

        end
        
        function out = simulate(obj, x0, u_array)
            % Simulate from initial condition x0 over timeseries u

            out = [x0];
            for i = 1:length(u_array)
                out = [out; fmatlab(out(end,:), u_array(i,:), obj.f_params)];
            end

        end

        function out = predict(obj, past_output, past_input, u_array)
            % From a data series, estimate the initial condition, propagate
            % into the future using timeseries u, and reconstruct the
            % output using the decoder
            
            state_estimate = encoder_matlab(past_input, past_output, obj.encoder_params);
            state_prediction = obj.simulate(state_estimate, u_array);
            out = [];
            for i = 1:length(u_array)
                out = [out; decoder_matlab(state_prediction(i,:),  obj.decoder_params)];
            end
            

        end
    end
end

