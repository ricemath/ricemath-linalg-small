function test_spaces()
    % TEST_SPACES Replay of tests/fixtures/spaces.tsv and one invalid input per function.
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

%!function text = dec(low, high)
%!  % The integer high * 2^64 + low as text, for values that fit in int64.
%!  if high == 0
%!    text = sprintf('%u', low);
%!  elseif high == -1
%!    text = ['-' sprintf('%u', -typecast(uint64(low), 'int64'))];
%!  else
%!    text = 'wide';
%!  end
%!endfunction

%!function items = fractions(r)
%!  % The fractions of r.out as text ("p" or "p/q"), in order.
%!  n = r.out.numerator;
%!  d = r.out.denominator;
%!  items = cell(1, numel(n.low));
%!  for k = 1:numel(n.low)
%!    items{k} = dec(n.low(k), n.high(k));
%!    if d.low(k) ~= 1 || d.high(k) ~= 0
%!      items{k} = [items{k} '/' dec(d.low(k), d.high(k))];
%!    end
%!  end
%!endfunction

%!function rows = fixture_rows(name)
%!  % Read in place; the gate runs from the repository root.
%!  path = fullfile(pwd, 'tests', 'fixtures', 'spaces.tsv');
%!  lines = strsplit(fileread(path), "\n");
%!  rows = {};
%!  for k = 3:numel(lines)
%!    f = strsplit(lines{k}, "\t", 'CollapseDelimiters', false);
%!    if numel(f) >= 4 && strcmp(f{1}, name)
%!      rows{end + 1} = f; %#ok<AGROW>
%!    end
%!  end
%!endfunction

%!function bad = fails(call)
%!  % True when the call throws the kind invalid_input.
%!  bad = false;
%!  try
%!    call();
%!  catch caught
%!    bad = strcmp(caught.identifier, 'ricemath:linalgsmall:invalid_input');
%!  end
%!endfunction

%!function m = to_matrix(text, rows, columns)
%!  m = reshape(str2double(strsplit(text, ',')), columns, rows).';
%!endfunction

%!function want = expected(text)
%!  text = strrep(text, '|', ',');
%!  want = cell(1, 0);
%!  if ~isempty(text)
%!    want = strsplit(text, ',');
%!  end
%!endfunction

%!test
%! rows = fixture_rows('inverse');
%! assert(numel(rows), 25);
%! for k = 1:numel(rows)
%!   f = rows{k};
%!   a = strsplit(f{2}, ';');
%!   n = str2double(a{1});
%!   if ~isempty(f{3})
%!     assert(fails(@() ricemath.linalgsmall.inverse(to_matrix(a{2}, n, n))));
%!   else
%!     r = ricemath.linalgsmall.inverse(to_matrix(a{2}, n, n));
%!     assert(fractions(r), expected(f{4}));
%!   end
%! end

%!test
%! rows = fixture_rows('rank_nullity');
%! assert(numel(rows), 41);
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   r = ricemath.linalgsmall.rank_nullity(to_matrix(a{3}, str2double(a{1}), str2double(a{2})));
%!   assert([sprintf('%d', r.counts(1)) ',' fractions(r){1}], rows{k}{4});
%! end

%!test
%! rows = fixture_rows('nullspace_integer');
%! assert(numel(rows), 41);
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   m = to_matrix(a{3}, str2double(a{1}), str2double(a{2}));
%!   r = ricemath.linalgsmall.nullspace_integer(m);
%!   assert(fractions(r), expected(rows{k}{4}));
%! end

%!test
%! rows = fixture_rows('positive_definite');
%! assert(numel(rows), 24);
%! for k = 1:numel(rows)
%!   a = strsplit(rows{k}{2}, ';');
%!   n = str2double(a{1});
%!   r = ricemath.linalgsmall.is_positive_definite_exact(to_matrix(a{2}, n, n));
%!   assert(r.counts(1) == 1, strcmp(rows{k}{4}, 'true'));
%! end

%!test
%! rows = fixture_rows('least_squares');
%! assert(numel(rows), 11);
%! for k = 1:numel(rows)
%!   f = rows{k};
%!   a = strsplit(f{2}, ';');
%!   m = to_matrix(a{3}, str2double(a{1}), str2double(a{2}));
%!   b = str2double(strsplit(a{4}, ',')).';
%!   if ~isempty(f{3})
%!     assert(fails(@() ricemath.linalgsmall.least_squares_exact(m, b)));
%!   else
%!     x = ricemath.linalgsmall.least_squares_exact(m, b);
%!     xs = fractions(x);
%!     xn = typecast(x.out.numerator.low(:), 'int64');
%!     xd = typecast(x.out.denominator.low(:), 'int64');
%!     res = ricemath.linalgsmall.residual_exact(m, b, double(xn(:)), double(xd(:)));
%!     assert([xs fractions(res)], expected(f{4}));
%!   end
%! end

%!error ricemath.linalgsmall.inverse([1 2 3]);

%!error ricemath.linalgsmall.inverse_with_determinant([1 2 3]);

%!error ricemath.linalgsmall.matrix_power([1 2 3], 2);

%!error ricemath.linalgsmall.trace([1 2 3]);

%!error ricemath.linalgsmall.transpose([1.5]);

%!error ricemath.linalgsmall.multiply([1 2], [1 2 3]);

%!error ricemath.linalgsmall.identity(-1);

%!error ricemath.linalgsmall.is_symmetric([1 2 3]);

%!error ricemath.linalgsmall.is_positive_definite_exact([1 2 3]);

%!error ricemath.linalgsmall.nullspace([1.5]);

%!error ricemath.linalgsmall.nullspace_integer({1});

%!error ricemath.linalgsmall.column_space([1.5]);

%!error ricemath.linalgsmall.row_space([1.5]);

%!error ricemath.linalgsmall.rank_nullity([1.5]);

%!error ricemath.linalgsmall.solve_general([1 2; 3 4], [1 2 3]);

%!error ricemath.linalgsmall.least_squares_exact([1 2; 3 4], [1 2 3]);

%!error ricemath.linalgsmall.residual_exact([1 2; 3 4], [1 2], [1], [1 1]);

%!error ricemath.linalgsmall.projection_matrix({2});
