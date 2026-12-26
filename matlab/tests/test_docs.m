function test_docs()
    % TEST_DOCS Keep docs/matlab.md equal to matlab/examples/example.m and its output.
    %
    % The test blocks run from the repository root, like the other test files.
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

%!function text = doc_block(kind, marker)
%! % Return the fenced block of the given kind that follows the marker (or, with an
%! % empty marker, the block of the given kind that precedes the line "<!-- expected").
%! doc = fileread(fullfile(pwd(), 'docs', 'matlab.md'));
%! if isempty(marker)
%!   pattern = ['```' kind '\n([^`]*?)```\n\n' regexptranslate('escape', ...
%!              '<!-- expected output of matlab/examples/example.m -->')];
%! else
%!   pattern = [regexptranslate('escape', marker) '\n\n```' kind '\n([^`]*?)```'];
%! end
%! tok = regexp(doc, pattern, 'tokens', 'once');
%! assert(! isempty(tok), 'docs/matlab.md has no %s block for the example', kind);
%! text = tok{1};
%!endfunction

%!test
%! % The output of the example equals the text block after the marker, line by line.
%! % The script text runs by eval, so the folder and the relative path entries stay.
%! script = fileread(fullfile(pwd(), 'matlab', 'examples', 'example.m'));
%! actual = strsplit(strtrim(evalc(script)), "\n");
%! marker = '<!-- expected output of matlab/examples/example.m -->';
%! expected = strsplit(strtrim(doc_block('text', marker)), "\n");
%! for k = 1:min(numel(actual), numel(expected))
%!   note = sprintf('docs/matlab.md output line %d differs: "%s"', k, expected{k});
%!   assert(actual{k}, expected{k}, note);
%! end
%! assert(numel(actual), numel(expected), 'docs/matlab.md has a different number of output lines');

%!test
%! % The matlab block before the marker equals the script.
%! script = fileread(fullfile(pwd(), 'matlab', 'examples', 'example.m'));
%! block = doc_block('matlab', '');
%! assert(strtrim(block), strtrim(script));

%!test
%! % The document names every function that the MEX file lists, and the version call.
%! doc = fileread(fullfile(pwd(), 'docs', 'matlab.md'));
%! names = ricemath_linalgsmall_mex('functions');
%! assert(numel(names), 24);
%! for k = 1:numel(names)
%!   assert(! isempty(strfind(doc, ['### `' names{k} '`'])), 'docs/matlab.md misses %s', names{k});
%!   call = ['ricemath.linalgsmall.' names{k} '('];
%!   assert(! isempty(strfind(doc, call)), 'no call of %s', names{k});
%! end
%! assert(! isempty(strfind(doc, 'ricemath.linalgsmall.version()')));
