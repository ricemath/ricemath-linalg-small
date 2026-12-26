function r = matrix_power(a, p)
%MATRIX_POWER Integer power (negative allowed) of a square integer matrix, as fractions.
%   r = ricemath.linalgsmall.matrix_power(a, p)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
%   p  integer power, may be negative
% Outputs:
%   r  struct with counts (the two counts of the C function) and out (the fractions,
%      a struct with numerator and denominator, each a struct with low (uint64) and high
%      (int64): high*2^64 + low), in row order
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('matrix_power', a, p);
end
