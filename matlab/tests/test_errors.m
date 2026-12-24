function test_errors()
    % TEST_ERRORS Tests of the two error forms; run by run_tests.m.
    %
    % The fixtures hold two kinds: invalid_input (status 1, a singular matrix
    % for solve, field a) and overflow (status 3, field determinant).
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

% Kind invalid_input, one-output form: the call throws.
%!test
%! id = '';
%! msg = '';
%! try
%!   ricemath.linalgsmall.solve([0], [0]);
%! catch caught
%!   id = caught.identifier;
%!   msg = caught.message;
%! end
%! assert(id, 'ricemath:linalgsmall:invalid_input');
%! assert(msg, 'a: the matrix is singular');

% Kind invalid_input, two-output form: no throw, the detail is in err.
%!test
%! [r, err] = ricemath_linalgsmall_call('solve', [0], [0]);
%! assert(r, []);
%! assert(err.status, 1);
%! assert(err.kind_name, 'invalid_input');
%! assert(err.message, 'a: the matrix is singular');
%! assert(err.argument, 'a');
%! assert(err.reason, 'the matrix is singular');

% Kind overflow, one-output form.
%!test
%! id = '';
%! msg = '';
%! try
%!   ricemath_linalgsmall_call('determinant', diag(2^62 * ones(1, 6)));
%! catch caught
%!   id = caught.identifier;
%!   msg = caught.message;
%! end
%! assert(id, 'ricemath:linalgsmall:overflow');
%! assert(msg, 'determinant: the value does not fit');

% Kind overflow, two-output form.
%!test
%! [r, err] = ricemath_linalgsmall_call('determinant', diag(2^62 * ones(1, 6)));
%! assert(r, []);
%! assert(err.status, 3);
%! assert(err.kind_name, 'overflow');
%! assert(err.argument, 'determinant');
%! assert(err.reason, 'the value does not fit');

% Success in the two-output form: err is [].
%!test
%! [r, err] = ricemath_linalgsmall_call('determinant', [2]);
%! assert(err, []);
%! assert(r.result.low, uint64(2));

% A non-square matrix: invalid input in the two-output form does not throw.
%!test
%! [r, err] = ricemath_linalgsmall_call('determinant', [1 2 3]);
%! assert(r, []);
%! assert(err.status, 1);
%! assert(! isempty(strfind(err.message, 'square')));
%! assert(isfield(err, 'argument'));

% The error struct has the same fields for every C status.
%!test
%! [~, err] = ricemath_linalgsmall_call('solve', [0], [0]);
%! assert(fieldnames(err)', {'status', 'kind_name', 'message', 'argument', 'reason'});
