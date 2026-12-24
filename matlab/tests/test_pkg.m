function test_pkg()
    % TEST_PKG Build the Octave package, install it in a temporary prefix and call it.
    %
    % The test block also checks that the build writes nothing into the source tree.
    % It runs from the repository root, like the other test files.
    %
    % Copyright (c) 2026 Kevin J. Rice
    error('run_tests() runs the %%! blocks of this file');
end

%!function restore_state(work, old_path, old_prefix, old_arch, old_list)
%! path(old_path);
%! pkg('prefix', old_prefix, old_arch);
%! pkg('local_list', old_list);
%! if exist(work, 'dir')
%!   confirm_recursive_rmdir(false, 'local');
%!   rmdir(work, 's');
%! end
%!endfunction

%!test
%! root = pwd();
%! mex_file = which('ricemath_linalgsmall_mex');
%! assert(! isempty(mex_file));
%! % The install step changes the folder: make every path entry absolute first.
%! entries = strsplit(path(), pathsep());
%! for k = 1:numel(entries)
%!   absolute = make_absolute_filename(entries{k});
%!   if ! strcmp(absolute, entries{k}) && ! strcmp(entries{k}, '.')
%!     rmpath(entries{k});
%!     addpath(absolute);
%!   end
%! end
%! mex_file = which('ricemath_linalgsmall_mex');
%! pkg_dir = fullfile(root, 'matlab', 'pkg');
%! addpath(pkg_dir);
%! [~, before] = system(sprintf('find "%s" -type f | sort', fullfile(root, 'matlab')));
%! work = tempname();
%! mkdir(work);
%! old_path = path();
%! [old_prefix, old_arch] = pkg('prefix');
%! old_list = pkg('local_list');
%! cleanup = onCleanup(@() restore_state(work, old_path, old_prefix, old_arch, old_list));
%! tarball = build_pkg(fullfile(work, 'build'), mex_file);
%! text = fileread(fullfile(pkg_dir, 'DESCRIPTION'));
%! tok = regexp(text, 'Version:\s*(\S+)', 'tokens', 'once');
%! assert(tok{1}, ricemath.linalgsmall.version());
%! suffix = ['-' tok{1} '.tar.gz'];
%! assert(exist(tarball, 'file'), 2);
%! assert(tarball(end - numel(suffix) + 1:end), suffix);
%! drop = {fileparts(mex_file), fullfile(root, 'matlab', 'src'), ...
%!         fullfile(root, 'matlab', 'generated')};
%! entries = strsplit(path(), pathsep());
%! for k = 1:numel(entries)
%!   if any(strcmp(make_absolute_filename(entries{k}), drop))
%!     rmpath(entries{k});
%!   end
%! end
%! assert(exist('ricemath_linalgsmall_mex'), 0);
%! prefix = fullfile(work, 'prefix');
%! mkdir(prefix);
%! pkg('prefix', prefix, prefix);
%! pkg('local_list', fullfile(work, 'octave_packages'));
%! pkg('install', '-local', tarball);
%! pkg('load', 'ricemath-linalgsmall');
%! assert(exist('ricemath_linalgsmall_mex'), 3);
%! r = ricemath.linalgsmall.determinant([2 1; 1 3]);
%! assert(r.result.low, uint64(5));
%! pkg('unload', 'ricemath-linalgsmall');
%! pkg('uninstall', 'ricemath-linalgsmall');
%! [~, after] = system(sprintf('find "%s" -type f | sort', fullfile(root, 'matlab')));
%! assert(after, before);
