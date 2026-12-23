function r = solve(a, b)
%SOLVE Solve A x = b exactly: numerators and a common denominator.
%   r = ricemath.linalgsmall.solve(a, b)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
%   b  integer vector with one entry per row of a
% Outputs:
%   r  struct with the C field names: result and out where the C function has them;
%      an integer is a struct with low (uint64) and high (int64): high*2^64 + low
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('solve', a, b);
end
