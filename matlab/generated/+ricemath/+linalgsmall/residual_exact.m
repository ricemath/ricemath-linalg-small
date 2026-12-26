function r = residual_exact(a, b, xn, xd)
%RESIDUAL_EXACT Exact residual b - A x and its squared norm.
%   r = ricemath.linalgsmall.residual_exact(a, b, xn, xd)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
%   b  integer vector, one entry per row of a
%   xn  numerators of the trial solution x (integer vector)
%   xd  denominators of x (positive integer vector)
% Outputs:
%   r  struct with counts (the two counts of the C function) and out (the fractions,
%      a struct with numerator and denominator, each a struct with low (uint64) and high
%      (int64): high*2^64 + low), in row order
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('residual_exact', a, b, xn, xd);
end
