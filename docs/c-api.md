# C API

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Build offline from the repository root:

```sh
cargo build --offline --release -p ricemath-linalg-small-capi
cc -std=c99 -I capi/include capi/tests/smoke.c \
  target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm -o target/release/capi-smoke
target/release/capi-smoke
```

The crate makes a static library, a shared library and an rlib.
For shared linking, use `-L target/release -lricemath_linalg_small_capi`.
Set the runtime library path to `target/release` when you run that program.
The shared library has the name `libricemath_linalg_small_capi.so` (Linux) or `@rpath/libricemath_linalg_small_capi.dylib` (macOS), not the build folder. A program finds it through an rpath or a standard folder, not through the build path.
The header works in C99 and C++. Run `python3 tools/gen_capi.py` to update it.

All names start with `rm_linalgsmall_`. The table below omits this prefix.
All matrix entries are signed 64-bit integers, in row order.
There are no physical units. Dimensions and lengths use `size_t`.
Lengths count entries, except `buffer.len`, which counts bytes.
There are no generic public Rust functions in this crate.

| Function | Input | Output on success |
|---|---|---|
| `determinant` | Square matrix `a` | `result` is its exact determinant. The empty determinant is 1. |
| `solve` | Square `a`; vector `b` with `a.rows` entries | `out` has `a.rows` numerators. `result` is their positive common denominator. Their common factor is 1. |
| `adjugate` | Square `a`, which can be singular | `out` has `a.len` entries of its adjugate, in row order. |
| `rank` | Rectangular `a` | `result` is its rank over the rationals. |
| `rref` | Rectangular `a` | `out` has `a.len` reduced fractions in row order. `result` is the rank. Zero is 0/1. |
| `characteristic_polynomial` | Square `a` | `out` has `a.rows + 1` coefficients of det(x I - A), highest power first. |

An integer has a low unsigned word and a high signed word.
Its value is `high * 2^64 + low`. This covers all signed 128-bit values.
A rational has two such integers. Its denominator is positive.
Extra output entries are unchanged.

The caller owns all memory. Every nonempty region must be live for its declared extent.
Inputs must be readable. Scratch, outputs and detail must be writable.
All regions must be disjoint, including scalar outputs and detail.
Typed pointers must have their C type's alignment. Scratch can have any alignment.
Null pointers are valid for empty buffers and optional `detail` only.
A scalar result pointer is required even for an empty matrix.
The library checks null pointers, sizes and alignment. It cannot check memory lifetime.

Each function takes a byte buffer `work`. No initial byte values are required.
The following sizes include alignment space. Arithmetic must fit in `size_t`.

| Function | Sufficient scratch bytes |
|---|---|
| `determinant`, `rank` | `16 * a.len + 15` |
| `solve` | `16 * (n * (n + 1) + n) + 15`, where `n = a.rows` |
| `adjugate` | `32 * a.len + 15` |
| `rref` | `32 * a.len + 15` |
| `characteristic_polynomial` | `16 * (2 * a.len + n + 1) + 15`, where `n = a.rows` |

Scratch contents have no meaning after any call. Results are staged in scratch.
On error, all result scalars and output arrays are unchanged. Scratch and detail can change.
No library state is shared between calls. Independent buffers can be used by different threads.
The normal path does not allocate. Internal unwinds are caught at the boundary.
The core functions do not panic. Invalid memory is outside this contract.

Every function returns `int32_t`:

| Status | Meaning | Detail argument and reason |
|---|---|---|
| 0 | Success | Both text fields are empty. |
| 1 | Invalid input | `a` for a nonsquare matrix or singular solve; the reason states the rule. A misaligned pointer names its argument. |
| 2 | Length | `a`, `b`, `work` or `out`; wrong length or short scratch. |
| 3 | Overflow | The Rust function name for arithmetic overflow; the buffer name for size overflow. |
| 4 | Null pointer | The required argument name; `null pointer`. |
| 5 | Internal error | Empty argument; internal error or internal panic. |

Optional `detail` holds the same status, an argument name and a reason.
The fixed arrays contain zero-terminated UTF-8 text. They need no text allocation.
There is no text-output function in the Rust API and no thread-local error state.
A bad detail pointer returns its status without writing detail.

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

## Inverse, space and least-squares functions

The header lists 18 more exports for the functions of `inverse` and `spaces`:
`rm_python_inverse`, `inverse_with_determinant`, `matrix_power`, `trace`, `transpose`, `multiply`,
`identity`, `is_symmetric`, `is_positive_definite_exact`, `nullspace`, `nullspace_integer`,
`column_space`, `row_space`, `rank_nullity`, `solve_general`, `least_squares_exact`,
`residual_exact` and `projection_matrix`. Each symbol has the prefix `rm_python_`.
All have one shape: `(a, b, x, param, out, counts, detail)`.

- `a` is the matrix. `b` is a second input (a vector, or the second matrix of `multiply`). `x` has a
  solution for `residual_exact`. `param` is the power or the size.
- Results are rationals in `out`. An integer has denominator 1.
- `counts[0]` is the main count (rank, nullity or a flag). `counts[1]` is the number of rationals written.
- The functions have no `float` form, because the Rust crate has none.
- The status codes are the same as above. The boundary allocates its own work memory.

The test `capi/tests/spaces.rs` replays `tests/fixtures/spaces.tsv` through the exports and tests one invalid input.

This complete example calls each function.

```c
#include "ricemath_linalg_small.h"
#include <assert.h>
#include <stdio.h>

int main(void)
{
    const int64_t entries[] = {2};
    const int64_t rhs[] = {3};
    uint8_t bytes[256] = {0};
    rm_linalgsmall_matrix a = {entries, 1, 1, 1};
    rm_linalgsmall_input b = {rhs, 1};
    rm_linalgsmall_buffer work = {bytes, sizeof bytes};
    rm_linalgsmall_integer scalar = {0, 0};
    rm_linalgsmall_integer values[2] = {{0, 0}, {0, 0}};
    rm_linalgsmall_integers out = {values, 2};
    rm_linalgsmall_rational fractions[1] = {{{0, 0}, {0, 0}}};
    rm_linalgsmall_rationals rational_out = {fractions, 1};
    rm_linalgsmall_detail detail = {0, {0}, {0}};
    size_t pivots = 0;

    assert(rm_linalgsmall_determinant(a, work, &scalar, &detail) == 0);
    assert(scalar.low == 2 && scalar.high == 0);
    assert(rm_linalgsmall_solve(a, b, work, out, &scalar, &detail) == 0);
    assert(values[0].low == 3 && scalar.low == 2);
    assert(rm_linalgsmall_adjugate(a, work, out, &detail) == 0);
    assert(values[0].low == 1);
    assert(rm_linalgsmall_rank(a, work, &pivots, &detail) == 0);
    assert(pivots == 1);
    assert(rm_linalgsmall_rref(a, work, rational_out, &pivots, &detail) == 0);
    assert(fractions[0].numerator.low == 1 && fractions[0].denominator.low == 1);
    assert(rm_linalgsmall_characteristic_polynomial(a, work, out, &detail) == 0);
    assert(values[0].low == 1 && values[1].low == UINT64_MAX - 1);
    assert(values[1].high == -1);
    assert(detail.kind == 0);
    (void)puts("C API OK");
    return 0;
}
```

Expected output:

```text
C API OK
```

## Prebuilt archives

You do not need a Rust toolchain to use the C library. Download an archive from the release of a `v*` tag.

1. Download the archive for your platform and `SHA256SUMS.txt`.
2. Run `sha256sum -c SHA256SUMS.txt --ignore-missing`.
3. Unpack it. It has `include/ricemath_linalg_small.h`, `lib/` with the shared and static library, and the licences.
4. Compile: `cc -std=c99 -I pkg/include prog.c pkg/lib/libricemath_linalg_small_capi.a -ldl -lpthread -lm`.
5. For shared linking, use `-L pkg/lib -lricemath_linalg_small_capi` and set the runtime library path to `pkg/lib`.
6. On Windows, link `ricemath_linalg_small_capi.dll.lib` and put the DLL on `PATH`.

Platforms:

- Linux: x86_64-unknown-linux-gnu, aarch64-unknown-linux-gnu (`.tar.gz`).
- macOS: x86_64-apple-darwin, aarch64-apple-darwin (`.tar.gz`).
- Windows: x86_64-pc-windows-msvc, aarch64-pc-windows-msvc (`.zip`).

Archives:

| Archive name ends with | Level | Use |
|---|---|---|
| the target (for example `-x86_64-unknown-linux-gnu`) | baseline | Normal. Recommended. |
| `-x86_64-unknown-linux-gnu-x86-64-v3` or `-x86_64-pc-windows-msvc-x86-64-v3` | x86-64-v3 (AVX2) | Only for a processor with AVX2. |
| `-x86_64-unknown-linux-gnu-x86-64-v4` or `-x86_64-pc-windows-msvc-x86-64-v4` | x86-64-v4 (AVX-512) | Only for a processor with AVX-512. |

The release has 10 archives: 6 baseline and 4 level archives. A level build turns off fused multiply-add, so the result bits equal the baseline. Before packing, the build replays the fixtures and compares the bits. A build machine without v4 builds that archive, does not run it, and says so in the release text.

To see the level of a processor on Linux, run `grep -o -w -e avx2 -e avx512f /proc/cpuinfo | sort -u`. `avx2` (with `bmi2`, `fma` and `movbe`) means v3. `avx512f` (with `avx512bw`, `avx512cd`, `avx512dq` and `avx512vl`) means v4. On Windows, use a tool such as CPU-Z and read the instruction list. Use `python3 tools/c_level.py x86-64-v3`: it exits 0 when the processor can run that level.

Only a `v*` or `c-v*` tag publishes. A manual start builds and tests only.

## Fixture results file

The program `wasm/examples/fixture_results.rs` runs every row of `tests/fixtures/values.tsv` with the Rust core. It prints the results to standard output. Other languages read this text and compare their result bits with it. Run it from the repository root:

```text
cargo run --offline --locked --quiet -p ricemath-linalg-small-wasm --example fixture_results
```

The output has one `R` line for each fixture row, then `END <number of R lines>`. The fields of an `R` line are separated by tabs:

1. `R`.
2. The type: `f64`, `f32`, or `text` (integers or text only). This library prints `text`.
3. The function number: the position in the sorted list of function names of the fixture file, from 0.
4. `name:case`. The fixture file has no case names, so the case is the line number of the fixture row.
5. The arguments, a list separated by commas.
6. The results, a list separated by commas. After an error the list is `-`.
7. The status: the C status number (0 is success).
8. The detail field: the name of the field `argument` that the C function sets, or `-`.

A list item is one of these: `i` and the decimal digits of an integer; `t` and the UTF-8 bytes of a text as hexadecimal digits; the bits of a floating-point number as 16 (`f64`) or 8 (`f32`) hexadecimal digits. A complex number is two numbers. A slice argument is `n` and its length, then its elements. An empty list is `-`.

The results of `rref` are the rank, then the numerator and the denominator of each entry. The results of `solve` are the numerators, then the common denominator. The program ends with a failure status when a result does not agree with the fixture value.

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

## Technical notes

The gate rejects a stale header.

The gate compiles and runs the complete example.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
