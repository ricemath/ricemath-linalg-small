function tarball = build_pkg(out_dir, mex_file)
    % BUILD_PKG Build the Octave package ricemath-linalgsmall-<version>.tar.gz.
    %   tarball = build_pkg(out_dir, mex_file)
    %
    % Inputs: out_dir is a folder (made when missing) for the staging folder and the
    %   tarball; mex_file is the path of the built MEX file.
    % Outputs: tarball is the path of the .tar.gz file.
    % Errors: an error when the MEX file or a source file is missing.
    %   The function writes only below out_dir and never into the source tree.
    %
    % Copyright (c) 2026 Kevin J. Rice
    if ~exist(mex_file, 'file')
        error('ricemath:build_pkg:missing', 'The MEX file %s does not exist.', mex_file);
    end
    here = fileparts(mfilename('fullpath'));
    root = fileparts(fileparts(here));
    text = fileread(fullfile(here, 'DESCRIPTION'));
    tok = regexp(text, 'Version:\s*(\S+)', 'tokens', 'once');
    name = 'ricemath-linalgsmall';
    version = tok{1};
    if ~exist(out_dir, 'dir')
        mkdir(out_dir);
    end
    stage = fullfile(out_dir, 'staging');
    top = fullfile(stage, name);
    inst = fullfile(top, 'inst');
    mkdir(inst);
    copy_files(fullfile(here, 'DESCRIPTION'), top);
    copy_files(fullfile(root, 'LICENSE-MIT'), top);
    copy_files(fullfile(root, 'LICENSE-APACHE'), top);
    % The Octave package tool requires a file named COPYING.
    copy_files(fullfile(root, 'LICENSE-MIT'), fullfile(top, 'COPYING'));
    copy_files(fullfile(root, 'matlab', 'src', '*.m'), inst);
    copy_files(fullfile(root, 'matlab', 'generated', '+ricemath'), inst);
    copy_files(mex_file, inst);
    write_index(fullfile(top, 'INDEX'), name, mex_file);
    tar_name = fullfile(out_dir, [name '-' version '.tar']);
    tar(tar_name, name, stage);
    gzip(tar_name, out_dir);
    delete(tar_name);
    tarball = [tar_name '.gz'];
end

function copy_files(source, target)
    % COPY_FILES Copy a file, a pattern or a folder into the folder target.
    [ok, message] = copyfile(source, target);
    if ~ok
        error('ricemath:build_pkg:copy', 'Copy of %s failed: %s', source, message);
    end
end

function write_index(index_file, name, mex_file)
    % WRITE_INDEX Write the INDEX file from the function list of the MEX file.
    old_path = addpath(fileparts(mex_file));
    restore = onCleanup(@() path(old_path));
    names = ricemath_linalgsmall_mex('functions');
    fid = fopen(index_file, 'w');
    fprintf(fid, 'ricemath-linalgsmall >> %s\n', name);
    fprintf(fid, 'Linear algebra\n');
    for k = 1:numel(names)
        fprintf(fid, '  ricemath.linalgsmall.%s\n', names{k});
    end
    fprintf(fid, '  ricemath.linalgsmall.version\n');
    fclose(fid);
end
