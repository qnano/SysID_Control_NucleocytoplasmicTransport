function [A, B1, B2, C, x0, x_eq, ymax, ymin] = get_lexy_matrices(kim, kon, koff, kp_n, kex, varargin)
    kp_c = 0;
    ndim = 4;

    A = [-koff - kex,  kon, kim,          0;...
          koff,       -kon, 0,          kim;...
          kex,           0, - koff - kim, kon;...
          0,             0, koff,       -kon - kim];

    B1 = zeros(ndim,ndim); B1(1,2) = kp_n; B1(2,2) = -kp_n;
    B2 = zeros(ndim,ndim); B2(3,4) = kp_c; B2(4,4) = -kp_c;

    C = [ 1, 1, 0, 0];

    % Extract 0 eigenvector to find initial state
    % [v, e] = eig(A);
    % [~, idx] = min(abs(diag(e)));
    % x0 = v(:,idx);
    x0 = null(A);
    x0 = x0 ./ (C * x0);  % Normalize so that initial value is 1

    ymax = C * expm( A  * 1e9 ) * x0;            % Lowest measurement point
    ymin = C * expm((A + 6* B1) * 1e9) * x0;   % Highest measurement point   
    

    function x_lin = equilibrium_point(u)
        nullspace = null(A + u * (B1 + B2));

        % normalize so measurement is 1 / make positive
        x_lin = nullspace ./ (C * nullspace);

        % Scale to conserve total protein count
        x_lin = x_lin .* norm(x0,1) ./ norm(x_lin, 1);
    end

    x_eq = @equilibrium_point;

end

