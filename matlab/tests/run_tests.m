function failures = run_tests()
    % RUN_TESTS Run the test blocks of every matlab/tests/test_*.m file.
    %   failures = run_tests()
    %
    % Inputs: none.
    % Outputs: failures is the number of failed test blocks (0 means success).
    % Errors: none.
    %
    % Copyright (c) 2026 Kevin J. Rice
    here = fileparts(mfilename('fullpath'));
    files = dir(fullfile(here, 'test_*.m'));
    failures = 0;
    for k = 1:numel(files)
        [n, nmax] = test(fullfile(here, files(k).name), 'quiet');
        printf('%s: %d of %d passed\n', files(k).name, n, nmax);
        failures = failures + (nmax - n);
    end
end
