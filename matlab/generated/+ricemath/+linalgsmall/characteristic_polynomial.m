function r = characteristic_polynomial(a)
%CHARACTERISTIC_POLYNOMIAL Coefficients of det(x I - A), highest power first.
%   r = ricemath.linalgsmall.characteristic_polynomial(a)
%
% Inputs (no physical units):
%   a  integer matrix (real array, values must be whole numbers)
% Outputs:
%   r  struct with the C field names: result and out where the C function has them;
%      an integer is a struct with low (uint64) and high (int64): high*2^64 + low
% Errors:
%   ricemath:linalgsmall:<kind> with kind one of:
%   invalid_input, length, overflow, null_pointer, internal.
%
% Copyright (c) 2026 Kevin J. Rice
r = ricemath_linalgsmall_call('characteristic_polynomial', a);
end
