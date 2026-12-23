function [r, err] = ricemath_linalgsmall_call(name, varargin)
    % RICEMATH_LINALGSMALL_CALL Call one function of the C library through the MEX gateway.
    %   r = ricemath_linalgsmall_call(name, a, b)
    %   [r, err] = ricemath_linalgsmall_call(name, a, b)
    %
    % Inputs: name is the Rust function name; the other inputs are real arrays,
    % converted to double (no physical units).
    % Outputs: r is a struct with the C field names, or the version text.
    %   The second output err is [] on success. After a C status, r is [] and
    %   err is a struct with status, kind_name, message, argument and reason
    %   (and expected and found for the kind length).
    % Errors: with one output, ricemath:linalgsmall:<kind>, raised by the
    %   gateway. With two outputs, a C status never throws.
    %
    % Copyright (c) 2026 Kevin J. Rice
    args = cell(1, numel(varargin));
    for k = 1:numel(varargin)
        args{k} = double(varargin{k});
    end
    err = [];
    try
        r = ricemath_linalgsmall_mex(name, args{:});
    catch caught
        prefix = 'ricemath:linalgsmall:';
        if ! strncmp(caught.identifier, prefix, numel(prefix))
            rethrow(caught);
        end
        % Octave puts the name of the MEX file before the message text.
        message = regexprep(caught.message, '^ricemath_linalgsmall_mex: ', '');
        if nargout < 2
            error(caught.identifier, '%s', message);
        end
        r = [];
        err = error_struct(caught.identifier(numel(prefix) + 1:end), message);
    end
end

function err = error_struct(kind_name, message)
    % ERROR_STRUCT Build the error struct from the kind name and the message text.
    kinds = {'internal', 'invalid_input', 'length', 'overflow', 'null_pointer'};
    status = find(strcmp(kinds, kind_name)) - 1;
    if isempty(status)
        status = 0;
    end
    err = struct('status', status, 'kind_name', kind_name, 'message', message, ...
                 'argument', '', 'reason', '');
    tok = regexp(message, '^([^:]*): (.*)$', 'tokens', 'once');
    if ! isempty(tok)
        err.argument = tok{1};
        err.reason = tok{2};
    end
    tok = regexp(err.reason, '^length (\d+), expected (\d+)$', 'tokens', 'once');
    if ! isempty(tok)
        err.found = str2double(tok{1});
        err.expected = str2double(tok{2});
    end
end
