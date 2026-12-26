function r = solve_general(a, b)
%SOLVE_GENERAL General solution of A x = b: a particular solution and a null space basis.
%   r = ricemath.linalgsmall.solve_general(a, b)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
%   b  integer vector, one entry per row of a
% Outputs:
%   r  struct with counts (the two counts of the C function) and out (the fractions,
%      a struct with numerator and denominator, each a struct with low (uint64) and high
%      (int64): high*2^64 + low), in row order
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('solve_general', a, b);
end
