% EXAMPLE Typical calls of ricemath.linalgsmall and one error in the two-output form.
%   Run it after addpath of matlab/src, matlab/generated and the folder of the MEX file.
%
% Inputs: none.
% Outputs: text on the screen.
% Errors: none.
%
% Copyright (c) 2026 Kevin J. Rice
a = [2 1; 1 3];
d = ricemath.linalgsmall.determinant(a);
fprintf('determinant = %.12g\n', double(d.result.low));
s = ricemath.linalgsmall.solve(a, [3; 5]);
fprintf('solve: numerators = %.12g %.12g, denominator = %.12g\n', ...
        double(s.out.low), double(s.result.low));
k = ricemath.linalgsmall.rank([1 2; 2 4; 0 1]);
fprintf('rank = %.12g\n', k.result);
p = ricemath.linalgsmall.characteristic_polynomial([-1 0; 0 -2]);
fprintf('characteristic polynomial = %.12g %.12g %.12g\n', double(p.out.low));
j = ricemath.linalgsmall.adjugate([2 0; 0 3]);
fprintf('adjugate diagonal = %.12g %.12g\n', double(j.out.low(1, 1)), double(j.out.low(2, 2)));
[r, err] = ricemath_linalgsmall_call('solve', [0], [0]);
fprintf('error: result empty = %d, kind = %s, status = %d\n', ...
        isempty(r), err.kind_name, err.status);
fprintf('error: message = %s\n', err.message);
