function r = identity(n)
%IDENTITY Identity matrix of size n.
%   r = ricemath.linalgsmall.identity(n)
%
% Inputs (no physical units):
%   n  size of the identity matrix
% Outputs:
%   r  struct with counts (the two counts of the C function) and out (the fractions,
%      a struct with numerator and denominator, each a struct with low (uint64) and high
%      (int64): high*2^64 + low), in row order
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('identity', n);
end
