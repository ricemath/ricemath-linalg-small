function test_replay()
    % TEST_REPLAY Replay of the fixture results of the Rust core; run by run_tests.m.
    %
    % The file named by RICEMATH_LINALG_SMALL_RESULTS has one R line per fixture row
    % and the line END <count> (see the section "Fixture results file" of docs/c-api.md).
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

%!function path = results_path()
%!  path = getenv('RICEMATH_LINALG_SMALL_RESULTS');
%!  if isempty(path)
%!    error('test_replay:unset', 'RICEMATH_LINALG_SMALL_RESULTS is not set');
%!  end
%!endfunction

%!function text = to_decimal(low, high)
%!  % The integer high * 2^64 + low as decimal text (no MATLAB-side math on results).
%!  low = uint64(low);
%!  high = int64(high);
%!  negative = high < 0;
%!  if negative
%!    if low == 0
%!      mag_low = uint64(0);
%!      mag_high = uint64(-high);
%!    else
%!      mag_low = intmax('uint64') - low + 1;
%!      mag_high = uint64(-(high + 1));
%!    end
%!  else
%!    mag_low = low;
%!    mag_high = uint64(high);
%!  end
%!  two_64 = [1 8 4 4 6 7 4 4 0 7 3 7 0 9 5 5 1 6 1 6];
%!  digits = conv(digits_of(mag_high), two_64);
%!  low_digits = digits_of(mag_low);
%!  total = zeros(1, max(numel(digits), numel(low_digits)) + 1);
%!  total(end - numel(digits) + 1:end) += digits;
%!  total(end - numel(low_digits) + 1:end) += low_digits;
%!  for k = numel(total):-1:2
%!    total(k - 1) += floor(total(k) / 10);
%!    total(k) = mod(total(k), 10);
%!  end
%!  first = find(total != 0, 1);
%!  if isempty(first)
%!    text = '0';
%!    return;
%!  end
%!  text = char(total(first:end) + '0');
%!  if negative
%!    text = ['-' text];
%!  end
%!endfunction

%!function d = digits_of(value)
%!  d = double(sprintf('%u', value)) - double('0');
%!endfunction

%!function items = int_items(x)
%!  % Items of an integer struct (low, high), in row-major order.
%!  low = x.low.';
%!  high = x.high.';
%!  items = cell(1, numel(low));
%!  for k = 1:numel(low)
%!    items{k} = ['i' to_decimal(low(k), high(k))];
%!  end
%!endfunction

%!function tok = split_commas(text)
%!  if strcmp(text, '-')
%!    tok = {};
%!  else
%!    tok = strsplit(text, ',');
%!  end
%!endfunction

%!function [a, b] = parse_args(name, text)
%!  % Row-major integer slices become matrices; the items are i<n> or n<length>.
%!  tok = split_commas(text);
%!  b = [];
%!  pos = 1;
%!  switch name
%!    case 'solve'
%!      dim = str2double(tok{1}(2:end));
%!      [a, pos] = take_slice(tok, 2, dim, dim);
%!      [b, pos] = take_slice(tok, pos, [], 1);
%!    case {'rank', 'rref'}
%!      rows = str2double(tok{1}(2:end));
%!      cols = str2double(tok{2}(2:end));
%!      a = take_slice(tok, 3, rows, cols);
%!    otherwise
%!      dim = str2double(tok{1}(2:end));
%!      a = take_slice(tok, 2, dim, dim);
%!  end
%!endfunction

%!function [m, pos] = take_slice(tok, pos, rows, cols)
%!  count = str2double(tok{pos}(2:end));
%!  values = zeros(1, count);
%!  for k = 1:count
%!    values(k) = str2double(tok{pos + k}(2:end));
%!  end
%!  pos += count + 1;
%!  if isempty(rows)
%!    m = values(:);
%!  else
%!    m = reshape(values, cols, rows).';
%!  end
%!endfunction

%!function [items, status, field] = run_row(name, args_text)
%!  % Call the public wrapper; return the result items, the C status and the detail field.
%!  [a, b] = parse_args(name, args_text);
%!  fn = str2func(['ricemath.linalgsmall.' name]);
%!  items = {};
%!  status = 0;
%!  field = '-';
%!  kinds = {'internal', 'invalid_input', 'length', 'overflow', 'null_pointer'};
%!  try
%!    if strcmp(name, 'solve')
%!      r = fn(a, b);
%!    else
%!      r = fn(a);
%!    end
%!  catch caught
%!    kind = regexprep(caught.identifier, '^ricemath:linalgsmall:', '');
%!    status = find(strcmp(kinds, kind)) - 1;
%!    message = regexprep(caught.message, '^ricemath_linalgsmall_mex: ', '');
%!    tok = regexp(message, '^([^:]*): ', 'tokens', 'once');
%!    if ! isempty(tok) && ! isempty(tok{1})
%!      field = tok{1};
%!    end
%!    return;
%!  end
%!  switch name
%!    case 'determinant'
%!      items = int_items(r.result);
%!    case {'adjugate', 'characteristic_polynomial'}
%!      items = int_items(r.out);
%!    case 'rank'
%!      items = {sprintf('i%d', r.result)};
%!    case 'rref'
%!      num = int_items(r.out.numerator);
%!      den = int_items(r.out.denominator);
%!      items = [{sprintf('i%d', r.result)}, reshape([num; den], 1, [])];
%!    case 'solve'
%!      items = [int_items(r.out), int_items(r.result)];
%!  end
%!endfunction

%!function out = replay(path)
%!  % Replay every R line; out holds counts and the first ten differences.
%!  fid = fopen(path, 'r');
%!  if fid < 0
%!    error('test_replay:open', 'cannot open the file named by RICEMATH_LINALG_SMALL_RESULTS');
%!  end
%!  text = fread(fid, Inf, 'char=>char').';
%!  fclose(fid);
%!  lines = strsplit(strtrim(text), "\n");
%!  out = struct('lines', 0, 'end_count', -1, 'diffs', {{}}, 'differences', 0, 'names', {{}});
%!  for k = 1:numel(lines)
%!    if strncmp(lines{k}, 'END ', 4)
%!      out.end_count = str2double(lines{k}(5:end));
%!      continue;
%!    end
%!    f = strsplit(lines{k}, "\t", 'CollapseDelimiters', false);
%!    if ! strcmp(f{1}, 'R')
%!      continue;
%!    end
%!    out.lines += 1;
%!    parts = strsplit(f{4}, ':');
%!    name = parts{1};
%!    out.names{end + 1} = name;
%!    [items, status, field] = run_row(name, f{5});
%!    want_status = str2double(f{7});
%!    want_field = f{8};
%!    ok = (status == want_status) && strcmp(field, want_field);
%!    if ok && want_status == 0
%!      ok = isequal(items, split_commas(f{6}));
%!    end
%!    if ! ok
%!      out.differences += 1;
%!      if numel(out.diffs) < 10
%!        out.diffs{end + 1} = sprintf('line %d, function %s (%s): status %d/%d, field %s/%s', ...
%!                                     k, name, f{4}, status, want_status, field, want_field);
%!      end
%!    end
%!  end
%!endfunction

% The variable must be set: the failure message names it.
%!test
%! old = getenv('RICEMATH_LINALG_SMALL_RESULTS');
%! setenv('RICEMATH_LINALG_SMALL_RESULTS', '');
%! msg = '';
%! try
%!   results_path();
%! catch caught
%!   msg = caught.message;
%! end
%! setenv('RICEMATH_LINALG_SMALL_RESULTS', old);
%! assert(! isempty(strfind(msg, 'RICEMATH_LINALG_SMALL_RESULTS')));

% Every R line gives the same status, bits and detail field through the wrappers.
%!test
%! out = replay(results_path());
%! printf('replayed %d lines, END %d, differences %d\n', out.lines, out.end_count, out.differences);
%! for k = 1:numel(out.diffs)
%!   printf('difference: %s\n', out.diffs{k});
%! end
%! assert(out.lines > 0);
%! assert(out.lines, out.end_count);
%! assert(out.differences, 0);

% Every bound function has at least one R line.
%!test
%! out = replay(results_path());
%! names = ricemath_linalgsmall_call('functions');
%! % The exact-matrix functions replay tests/fixtures/spaces.tsv in test_spaces.m instead.
%! spaces = {'column_space', 'identity', 'inverse', 'inverse_with_determinant', ...
%!           'is_positive_definite_exact', 'is_symmetric', 'least_squares_exact', ...
%!           'matrix_power', 'multiply', 'nullspace', 'nullspace_integer', ...
%!           'projection_matrix', 'rank_nullity', 'residual_exact', 'row_space', ...
%!           'solve_general', 'trace', 'transpose'};
%! for k = 1:numel(names)
%!   if any(strcmp(spaces, names{k}))
%!     continue;
%!   end
%!   assert(any(strcmp(out.names, names{k})), ['no R line for ' names{k}]);
%! end

% A '-' detail field means none: it is never read as a hex number.
%!test
%! [items, status, field] = run_row('determinant', 'i1,n1,i2');
%! assert(status, 0);
%! assert(field, '-');
%! assert(items, {'i2'});
