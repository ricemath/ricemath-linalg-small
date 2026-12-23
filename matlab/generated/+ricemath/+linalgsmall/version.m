function v = version()
%VERSION Version of the Rust crate behind the library.
%   v = ricemath.linalgsmall.version()
%
% Inputs: none.
% Outputs:
%   v  character vector, the version of the crate.
% Errors: none.
%
% Copyright (c) 2026 Kevin J. Rice
v = ricemath_linalgsmall_call('version');
end
