# ricemath_linalg_small for COBOL

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)
[JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) |
[R](../r/README.md) | [COBOL](README.md) | [C# and .NET](../csharp/README.md)

Exact linear algebra for small integer matrices. This binding calls the C library
from GnuCOBOL with `CALL`. It gives exact answers and never rounds.

## Install

Build from the full source repository on Linux.
You need Rust 1.85 or later, Cargo, GnuCOBOL 3 or later (`cobc`) and gcc on PATH.
The build uses no network. Run these commands from the repository root:

```sh
cargo build --offline --locked --release --manifest-path capi/Cargo.toml
bash cobol/test/run.sh
```

The script builds the C library, the call layer, the tests and the example.
Then it runs them.

To use the library in your own program, copy the folders `cobol/copy` and
`cobol/src`. Build the call layer once, then link it with the static C library:

```sh
gcc -c -I capi/include cobol/src/rmcobol.c -o rmcobol.o
cobc -x -free -I cobol/copy -o myprogram myprogram.cob rmcobol.o \
  target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm
```

You can link the shared library instead. Then keep it where the program can find it.

## The call layer

GnuCOBOL cannot pass a C struct `BY VALUE`. Six functions of the C header and the 18 exact-matrix functions take
structs by value (the matrix, the buffers and the output arrays).
So `cobol/src/rmcobol.c` has one flat function for each C function.
Each flat function takes the pointers and sizes as separate arguments,
builds the structs and calls the C function. It adds no calculation.
Every one of the six C functions can be called this way.
The C library has no callback, so no `PROCEDURE-POINTER` is needed.

| C function | COBOL `CALL` name |
|---|---|
| `rm_linalgsmall_determinant` | `rmc_determinant` |
| `rm_linalgsmall_solve` | `rmc_solve` |
| `rm_linalgsmall_adjugate` | `rmc_adjugate` |
| `rm_linalgsmall_rank` | `rmc_rank` |
| `rm_linalgsmall_rref` | `rmc_rref` |
| `rm_linalgsmall_characteristic_polynomial` | `rmc_characteristic_polynomial` |
| `rm_python_<name>` (18 functions, below) | `rmc_<name>` |

Two more functions help with 128-bit numbers. COBOL has no such number.
`rmc_integer_text` writes an `rm_linalgsmall_integer` as decimal text, padded with spaces.
`rmc_parse_i64` reads a signed 64-bit number from text.

## Copybooks

All copybooks are in `cobol/copy`.

| Copybook | Content |
|---|---|
| `RMSTATUS.cpy` | The status codes as constants `RM-SUCCESS` to `RM-INTERNAL` |
| `RMINTEGER.cpy` | `rm_linalgsmall_integer`: `-LOW` (`BINARY-DOUBLE UNSIGNED`) and `-HIGH` (`BINARY-DOUBLE`) |
| `RMRATIONAL.cpy` | `rm_linalgsmall_rational`: numerator and denominator, each as `-LOW` and `-HIGH` |
| `RMDETAIL.cpy` | `rm_linalgsmall_detail`: `-KIND`, `-ARGUMENT` and `-REASON` |
| `RMCALLS.cpy` | Fields of type `size_t` for the lengths: `RM-LEN`, `RM-ROWS`, `RM-COLUMNS` and more |

Write `COPY RMINTEGER REPLACING ==:P:== BY ==RESULT==.` under a level 01 or level 05 item.
The prefix `:P:` becomes `RESULT`, so you get `RESULT-LOW` and `RESULT-HIGH`.

## Example

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID. DETERMINANT-EXAMPLE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMCALLS.
       01  ENTRIES.
           05  ENTRY-VALUE  BINARY-DOUBLE OCCURS 4.
       01  WORK-BYTES       PIC X(1024).
       01  RESULT.
           COPY RMINTEGER REPLACING ==:P:== BY ==RESULT==.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE      BINARY-LONG.
       01  RESULT-TEXT      PIC X(48).
       01  TEXT-LEN         BINARY-DOUBLE UNSIGNED VALUE 48.
       PROCEDURE DIVISION.
           MOVE 1 TO ENTRY-VALUE (1)
           MOVE 2 TO ENTRY-VALUE (2)
           MOVE 3 TO ENTRY-VALUE (3)
           MOVE 4 TO ENTRY-VALUE (4)
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS
           MOVE 2 TO RM-COLUMNS
           MOVE 1024 TO RM-WORK-LEN
           CALL "rmc_determinant" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE RESULT ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE = RM-SUCCESS
               CALL "rmc_integer_text" USING
                   BY REFERENCE RESULT RESULT-TEXT
                   BY VALUE TEXT-LEN
               END-CALL
               DISPLAY FUNCTION TRIM(RESULT-TEXT)
           ELSE
               DISPLAY "Status: " STATUS-CODE
               DISPLAY FUNCTION TRIM(DETAIL-ARGUMENT TRAILING)
               DISPLAY FUNCTION TRIM(DETAIL-REASON TRAILING)
           END-IF
           STOP RUN.
```

The file is `cobol/example/determinant.cob`. Compile it with `-free`.

Output:

```text
-2
```

## Rules for the arguments

Every call takes the matrix as `data, len, rows, columns`.
`data` is a table of `BINARY-DOUBLE` (signed 64-bit) in row order.
Pass it `BY REFERENCE`. Pass `len`, `rows` and `columns` `BY VALUE`, as
`BINARY-DOUBLE UNSIGNED` fields (the type `size_t`). A 32-bit field or a literal is not enough.
Then comes the work buffer: `BY REFERENCE` the bytes, `BY VALUE` their count.
The call returns the status in `RETURNING`, as `BINARY-LONG`.

Lengths count entries. The work buffer length counts bytes.
Keep all memory live and apart until the call returns.
The caller owns every buffer. The binding does not allocate memory and does not stop the program.
`detail` is the last argument. It can be a null pointer: pass a `USAGE POINTER VALUE NULL`
item `BY VALUE`.

An `rm_linalgsmall_integer` holds a signed 128-bit result in two words.
Its value is `HIGH * 2^64 + LOW`, with `LOW` unsigned.
Do not calculate with `LOW` alone unless the full result fits in 64 bits.
Use `rmc_integer_text` to print any result.
An `rm_linalgsmall_rational` has a numerator and a denominator. A denominator is positive.

Use these work sizes. Here `len` is the number of matrix entries and `n` is its row count.

| Function | Work bytes |
|---|---|
| determinant, rank | `16 * len + 15` |
| solve | `16 * (n * (n + 1) + n) + 15` |
| adjugate, rref | `32 * len + 15` |
| characteristic_polynomial | `16 * (2 * len + n + 1) + 15` |

## Functions

### rmc_determinant(data, len, rows, columns, work, work-len, result, detail)

It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

`result` is an integer item (`RMINTEGER`). The determinant of the 0 by 0 matrix is 1.

### rmc_solve(data, len, rows, columns, b, b-len, work, work-len, out, out-len, result, detail)

It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

`A` is square. `b` is a table of `BINARY-DOUBLE` with `n` entries.
`out` is a table of integer items with space for `n` numerators.
`result` is their common denominator, an integer item.
The denominator is positive. The numerators and denominator have no common factor.
A singular matrix is an error. The empty solution has denominator 1.

### rmc_adjugate(data, len, rows, columns, work, work-len, out, out-len, detail)

It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

`out` is a table of integer items with space for `len` entries, in row order.
A singular matrix is allowed. The adjugate of a 1 by 1 matrix is 1. The empty adjugate has no entries.

### rmc_characteristic_polynomial(data, len, rows, columns, work, work-len, out, out-len, detail)

It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

`out` is a table of integer items with space for `n + 1` coefficients of `det(x I - A)`, highest power first.
The first coefficient is 1. The empty matrix has polynomial 1.

### rmc_rank(data, len, rows, columns, work, work-len, result, detail)

It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

The matrix can be rectangular. `result` is a `BINARY-DOUBLE UNSIGNED` item.
The rank is over the rationals. An empty matrix has rank 0.

### rmc_rref(data, len, rows, columns, work, work-len, out, out-len, result, detail)

It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

The matrix can be rectangular. `out` is a table of rational items with space for `len` reduced fractions, in row order. Zero is 0/1.
`result` is a `BINARY-DOUBLE UNSIGNED` item for the rank.
An empty matrix has rank 0 and no fractions.

These 18 functions share one shape: `a`, `b`, `x`, `param`, `out`, `counts`, `detail` of the C header
functions `rm_python_*`. Each `rmc_*` call takes the pointers and sizes of the structs as separate arguments.
An output fraction is a rational item (`RMRATIONAL`). `rmc_rational_text` writes one as text, `n` or `n/d`.
On error the output tables and `counts` stay unchanged. The work buffer is not needed.

### rmc_inverse(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The exact inverse of a square matrix, as fractions.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the fractions of the inverse, in row order. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_inverse" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_inverse_with_determinant(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The inverse and the determinant.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the inverse fractions in row order, then the determinant. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_inverse_with_determinant" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_matrix_power(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers. `p`: a whole power, may be negative.

**Result:** `out` holds the fractions of a to the power p. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_matrix_power" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_trace(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The sum of the diagonal.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the trace. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_trace" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_transpose(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The transpose.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `out` holds the transpose in row order. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_transpose" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_multiply(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers. `b`: a matrix with as many rows as a has columns.

**Result:** `out` holds the product in row order. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_multiply" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_identity(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The identity matrix.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `n`: the size, a whole number.

**Result:** `out` holds the identity matrix in row order. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_identity" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_is_symmetric(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** Whether a square matrix equals its transpose.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is 1 if the matrix is symmetric, else 0. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_is_symmetric" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_is_positive_definite_exact(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is 1 if the matrix is positive definite, else 0. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_is_positive_definite_exact" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_nullspace(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is the nullity. `out` holds the basis fractions. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_nullspace" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_nullspace_integer(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The null space basis with whole numbers.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is the nullity. `out` holds the whole-number basis. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_nullspace_integer" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_column_space(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is the rank. `out` holds the basis. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_column_space" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_row_space(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is the rank. `out` holds the basis fractions. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_row_space" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_rank_nullity(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The rank and the nullity.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `COUNT-VALUE (1)` is the rank. `out` holds the nullity. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_rank_nullity" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_solve_general(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector with one entry per row.

**Result:** `COUNT-VALUE (1)` is the nullity plus 1, or 0 when there is no solution. `out` holds the particular solution, then the basis. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_solve_general" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_least_squares_exact(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector with one entry per row.

**Result:** `out` holds the fractions of the best fit x. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_least_squares_exact" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_residual_exact(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The residual `b - A x` and its squared norm.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector. `xn`, `xd`: numerators and positive denominators of x.

**Result:** `out` holds b - A x, then its squared norm. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_residual_exact" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

### rmc_projection_matrix(data, len, rows, columns, b, b-len, x, x-len, param, out, out-len, counts, detail)

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Inputs:** the matrix `data, len, rows, columns` as in every call. `b` is a table of `BINARY-DOUBLE` with `b-len` entries. `x` is a table of rational items (`RMRATIONAL`) with `x-len` entries. `param` is a `BINARY-DOUBLE` passed `BY VALUE`. `out` is a table of rational items with space for `out-len` fractions. `counts` is a table of two `BINARY-DOUBLE UNSIGNED` items. `detail` is as in the other calls. No physical units. Pass an unused table with its length 0. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `out` holds the projection matrix in row order. `COUNT-VALUE (1)` is the primary count and `COUNT-VALUE (2)` the number of fractions written. The call returns `RM-SUCCESS` or a status code in `RETURNING`.

**Example:** `CALL "rmc_projection_matrix" USING BY REFERENCE ENTRIES BY VALUE RM-LEN RM-ROWS RM-COLUMNS BY REFERENCE RHS BY VALUE RM-B-LEN BY REFERENCE SOL-RATS BY VALUE NO-X-LEN PARAM BY REFERENCE OUT-RATS BY VALUE RM-OUT-LEN BY REFERENCE COUNTS ERR-DETAIL RETURNING STATUS-CODE`. The tests `cobol/test/spaces.cob` and `cobol/test/errors_spaces.cob` run it.

## Errors

Every function returns a status. Check it before you use outputs.

| Constant | Value | Meaning |
|---|---|---|
| `RM-SUCCESS` | 0 | Success |
| `RM-INVALID-INPUT` | 1 | Invalid input, such as a singular solve |
| `RM-LENGTH` | 2 | Wrong input length, short output or short work buffer |
| `RM-OVERFLOW` | 3 | A value or size does not fit |
| `RM-NULL-POINTER` | 4 | A required pointer is null |
| `RM-INTERNAL` | 5 | Internal error |

The detail item has the status in `-KIND`. `-ARGUMENT` and `-REASON` are C strings:
read each one up to its first `X"00"`.
For example, a short matrix input gives `a` and `wrong length`.
A singular solve gives `a` and `the matrix is singular`.
On success both text fields are empty.
On error, result items and output tables stay unchanged. Work and detail can change.
You can report the status and go on, as the example shows.

## Release notes

Version 0.1.0 adds the six C functions and the 18 exact-matrix functions for GnuCOBOL, the copybooks, the call layer,
and tests that replay the fixtures.

## Source and licence

[Source folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/cobol).
MIT. Copyright (c) 2026 Kevin J. Rice.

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
