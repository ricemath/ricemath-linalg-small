function test_shapes()
    % TEST_SHAPES Tests of the wrappers with slice and buffer arguments; run by run_tests.m.
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

% Expected bits come from one run of the Rust function through the C library.
% A negative 64-bit value is the two's complement: low = 2^64 - n, high = -1.

%!test
%! r = ricemath.linalgsmall.determinant([1 2; 3 4]);
%! assert(r.result.high, int64(-1));
%! assert(r.result.low, intmax('uint64') - 1);

%!test
%! r = ricemath.linalgsmall.rank([1 2; 2 4; 0 1]);
%! assert(r.result, 2);

%!test
%! r = ricemath.linalgsmall.rref([1 2; 3 4]);
%! assert(r.result, 2);
%! assert(r.out.numerator.low, uint64([1 0; 0 1]));
%! assert(r.out.denominator.low, uint64([1 1; 1 1]));

%!test
%! r = ricemath.linalgsmall.characteristic_polynomial([1 2; 3 4]);
%! assert(r.out.low, [uint64(1); intmax('uint64') - 4; intmax('uint64') - 1]);
%! assert(r.out.high, int64([0; -1; -1]));

%!test
%! r = ricemath.linalgsmall.solve([2 0; 0 4], [1; 1]);
%! assert(r.result.low, uint64(4));
%! assert(r.out.low, uint64([2; 1]));
%! assert(size(r.out.low), [2 1]);

%!test
%! r = ricemath.linalgsmall.adjugate([1 2; 3 4]);
%! assert(r.out.low, [uint64(4), intmax('uint64') - 1; intmax('uint64') - 2, uint64(1)]);
%! assert(r.out.high, int64([0 -1; -1 0]));

% An empty matrix is allowed where the Rust function allows an empty slice.
%!test
%! r = ricemath.linalgsmall.determinant(zeros(0, 0));
%! assert(r.result.low, uint64(1));
%! assert(r.result.high, int64(0));

%!test
%! r = ricemath.linalgsmall.rank(zeros(0, 3));
%! assert(r.result, 0);

% One bad length throws its identifier.
%!error <wrong length> ricemath.linalgsmall.solve([2 0; 0 2], [1 2 3])

%!test
%! id = '';
%! try
%!   ricemath.linalgsmall.solve([2 0; 0 2], [1 2 3]);
%! catch err
%!   id = err.identifier;
%! end
%! assert(id, 'ricemath:linalgsmall:length');
