# C library

The C99 header is `include/ricemath_linalg_small.h`.
See [the C API page](../docs/c-api.md) for builds, buffers, errors and examples.
Run `python3 -I tools/gen_capi.py --check` from the repository root to check
both the header and its number forms against `docs/number-forms.tsv`.

## Number types

All functions in the index have no floating-point parameter.
Their matrix and vector entries already use `int64_t`.
An `int32_t` entry converts to `int64_t` with no loss.
The index marks every extra form with `-`, so none of these functions has
an `_f32`, `_ratio` or `_i64` form. This applies to all functions, including
those with the `rm_python_` prefix. Their existing names and types stay the same.
There is no `rm_ratio` input type and no ratio input denominator to validate.
The existing rational output has signed 128-bit numerator and denominator words.

For a one-entry matrix `[9007199254740993]`, `rm_linalgsmall_determinant`
gives the exact integer `9007199254740993` (low word `9007199254740993`,
high word `0`). It never converts the entry to `double`.
A C conversion from `int64_t` to `double` can lose this integer without a message.
Use the existing integer matrix interface to preserve it.
For `[3]`, `rm_linalgsmall_rref` gives rank `1` and rational output `1/1`.
A singular solve gives status `1`; it does not return a denominator of zero.
No function accepts `float`, so a value outside the range of `float` has no
form here. Values outside `int64_t` must be checked before making an input matrix.
