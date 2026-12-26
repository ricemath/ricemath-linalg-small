function test_part1()
    % TEST_PART1 Tests of the generated functions; run by run_tests.m.
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

% Expected values come from one run of the Rust core (the example of docs/c-api.md).
%!test
%! r = ricemath.linalgsmall.determinant([2]);
%! assert(r.result.low, uint64(2));
%! assert(r.result.high, int64(0));
%! r = ricemath.linalgsmall.determinant([1 2; 3 4]);
%! assert(r.result.high, int64(-1));
%! assert(r.result.low, (intmax('uint64') - 1));

%!test
%! r = ricemath.linalgsmall.solve([2], [3]);
%! assert(r.out.low, uint64(3));
%! assert(r.result.low, uint64(2));

%!test
%! r = ricemath.linalgsmall.characteristic_polynomial([2]);
%! assert(r.out.low, [uint64(1); intmax('uint64') - 1]);
%! assert(r.out.high, int64([0; -1]));

%!test
%! r = ricemath.linalgsmall.rank([1 2; 2 4; 0 1]);
%! assert(r.result, 2);
%! r = ricemath.linalgsmall.rref([2 4]);
%! assert(r.result, 1);
%! assert(r.out.numerator.low, uint64([1 2]));
%! assert(r.out.denominator.low, uint64([1 1]));

%!test
%! a = [1 2 3; 0 1 4; 5 6 0];
%! r = ricemath.linalgsmall.adjugate(a);
%! assert(size(r.out.low), size(a));
%! assert(r.out.high(1, 1), int64(-1));
%! assert(r.out.low(1, 1), (intmax('uint64') - 23));

%!test
%! id = '';
%! try
%!   ricemath.linalgsmall.determinant([1 2 3]);
%! catch err
%!   id = err.identifier;
%!   msg = err.message;
%! end
%! assert(id, 'ricemath:linalgsmall:invalid_input');
%! assert(! isempty(strfind(msg, 'square')));

%!error <whole numbers> ricemath.linalgsmall.determinant([1.5])

%!test
%! assert(ricemath.linalgsmall.version(), '0.1.0');
%! text = fileread('Cargo.toml');
%! tok = regexp(text, 'version = "([^"]+)"', 'tokens', 'once');
%! assert(ricemath.linalgsmall.version(), tok{1});

%!test
%! [status, out] = system('python3 -I tools/matlab/gen_mex.py --list');
%! assert(status, 0);
%! names = strsplit(strtrim(out), "\n");
%! assert(numel(names), 24);
%! for k = 1:numel(names)
%!   assert(exist(fullfile('matlab', 'generated', '+ricemath', '+linalgsmall', ...
%!                         [names{k} '.m']), 'file'), 2);
%!   assert(is_function_handle(str2func(['ricemath.linalgsmall.' names{k}])));
%! end
