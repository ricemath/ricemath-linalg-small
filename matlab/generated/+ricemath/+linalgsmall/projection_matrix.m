function r = projection_matrix(a)
%PROJECTION_MATRIX Projection matrix onto the column space.
%   r = ricemath.linalgsmall.projection_matrix(a)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
% Outputs:
%   r  struct with counts (the two counts of the C function) and out (the fractions,
%      a struct with numerator and denominator, each a struct with low (uint64) and high
%      (int64): high*2^64 + low), in row order
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('projection_matrix', a);
end
