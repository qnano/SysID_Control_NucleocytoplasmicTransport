function [dn,y] = lexy_model_nokc(t, x, u, kim, kon, koff, kp_n, kex, varargin)
%LEXY_MODEL Differential equation for normalized light-modulated 
% nucleocytoplasmic transport 
%   lexy_model(t, x, u, *p) returns the state derivative at state x, with 
%   an input u, given the indicated parameters, and the associated 
%   measurement y. t is not used

    ndim = 4;

    A = [-koff - kex,  kon, kim,          0;...
          koff,       -kon, 0,          kim;...
          kex,           0, - koff - kim, kon;...
          0,             0, koff,       -kon - kim];

    B1 = zeros(ndim,ndim); B1(1,2) = kp_n; B1(2,2) = -kp_n;
    % B2 = zeros(ndim,ndim); B2(3,4) = kp_c; B2(4,4) = -kp_c;

    C = [ 1, 1, 0, 0];

    % State derivative
    dn = A * x + u * B1 * x;
    
    % Measurement output
    y = C*x;
end