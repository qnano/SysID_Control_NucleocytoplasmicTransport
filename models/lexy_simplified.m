function [dn,y] = lexy_simplified(t, x, u, kim, kex, kp, varargin)
kc = 0;
A = [-kex, kim; kex, -kim];
B = [-kp, kc; kp, -kc];

dn = A * x + u * B * x;
y = [1 0] * x;


end