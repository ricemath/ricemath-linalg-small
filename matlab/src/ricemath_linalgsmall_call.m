function r = ricemath_linalgsmall_call(name, varargin)
    % RICEMATH_LINALGSMALL_CALL Call one function of the C library through the MEX gateway.
    %   r = ricemath_linalgsmall_call(name, a, b)
    %
    % Inputs: name is the Rust function name; the other inputs are real arrays,
    % converted to double (no physical units).
    % Outputs: a struct with the C field names, or the version text.
    % Errors: ricemath:linalgsmall:<kind>, raised by the gateway.
    %
    % Copyright (c) 2026 Kevin J. Rice
    args = cell(1, numel(varargin));
    for k = 1:numel(varargin)
        args{k} = double(varargin{k});
    end
    r = ricemath_linalgsmall_mex(name, args{:});
end
