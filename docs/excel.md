# Excel add-in

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The add-in gives six Excel functions for small integer matrices. All results are exact.
The namespace is `LINALGSMALL`. The functions use the double-precision numbers of Excel.
A whole number that is larger than 2^53 comes back as digit text.

## Install

To install the add-in, follow the steps in "Build and sideload".

## Quick start

Type this formula in a cell:

```text
=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)
```

The cell shows `1`. A bad argument shows an Excel error, such as `#NUM!`.

## Functions

| Excel name                 | Rust function                |
| -------------------------- | ---------------------------- |
| `LINALGSMALL.ADJUGATE`     | `adjugate`                   |
| `LINALGSMALL.DETERMINANT`  | `determinant`                |
| `LINALGSMALL.ECHELON`      | `rref`                       |
| `LINALGSMALL.POLYNOMIAL`   | `characteristic_polynomial`  |
| `LINALGSMALL.RANK`         | `rank`                       |
| `LINALGSMALL.SOLVE`        | `solve`                      |
| `LINALGSMALL.INVERSE`      | `inverse`                    |
| `LINALGSMALL.INVERSEDET`   | `inverse_with_determinant`   |
| `LINALGSMALL.MATRIXPOWER`  | `matrix_power`               |
| `LINALGSMALL.TRACE`        | `trace`                      |
| `LINALGSMALL.TRANSPOSE`    | `transpose`                  |
| `LINALGSMALL.MULTIPLY`     | `multiply`                   |
| `LINALGSMALL.IDENTITY`     | `identity`                   |
| `LINALGSMALL.ISSYMMETRIC`  | `is_symmetric`               |
| `LINALGSMALL.ISPOSDEF`     | `is_positive_definite_exact` |
| `LINALGSMALL.NULLSPACE`    | `nullspace`                  |
| `LINALGSMALL.NULLSPACEINT` | `nullspace_integer`          |
| `LINALGSMALL.COLUMNSPACE`  | `column_space`               |
| `LINALGSMALL.ROWSPACE`     | `row_space`                  |
| `LINALGSMALL.RANKNULLITY`  | `rank_nullity`               |
| `LINALGSMALL.SOLVEGENERAL` | `solve_general`              |
| `LINALGSMALL.LEASTSQUARES` | `least_squares_exact`        |
| `LINALGSMALL.RESIDUAL`     | `residual_exact`             |
| `LINALGSMALL.PROJECTION`   | `projection_matrix`          |

Each matrix argument is a range of whole numbers that fit in 64 bits.
Each size argument is a whole number from 0 to 4294967295.

### `ADJUGATE`

**In plain words:** The adjugate matrix of a square matrix.
**Call:** `=LINALGSMALL.ADJUGATE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A matrix of n rows and n columns.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)` gives `3 -1 | -5 2`.
**Method:** Exact integer arithmetic (Rust function `adjugate`).

### `DETERMINANT`

**In plain words:** The determinant of a square matrix.
**Call:** `=LINALGSMALL.DETERMINANT(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** One whole number.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)` gives `1`.
**Method:** Exact integer arithmetic (Rust function `determinant`).

### `ECHELON`

**In plain words:** The reduced row echelon form of a matrix.
**Call:** `=LINALGSMALL.ECHELON(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** A matrix of rows by columns. A fraction that is not whole is text, such as `7/6`.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)` gives `1 2 3 | 0 0 0`.
**Method:** Exact rational arithmetic (Rust function `rref`).

### `POLYNOMIAL`

**In plain words:** The coefficients of the characteristic polynomial, highest power first.
**Call:** `=LINALGSMALL.POLYNOMIAL(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A column of n + 1 coefficients.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)` gives `1 | -5 | 1`.
**Method:** Exact integer arithmetic (Rust function `characteristic_polynomial`).

### `RANK`

**In plain words:** The rank of a matrix.
**Call:** `=LINALGSMALL.RANK(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** One whole number.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)` gives `1`.
**Method:** Exact rational arithmetic (Rust function `rank`).

### `SOLVE`

**In plain words:** The exact solution of A x = b.
**Call:** `=LINALGSMALL.SOLVE(a, n, b)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: size. `b`: right side, n entries.
**Result:** A column of n numerators, then one positive denominator.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries or a matrix with no single solution.
**Example:** `=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})` gives `1 | -1 | 1`.
**Method:** Exact rational arithmetic (Rust function `solve`).

### `INVERSE`

**In plain words:** The exact inverse of a square matrix.
**Call:** `=LINALGSMALL.INVERSE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.INVERSE({1,2;3,4}, 2)` gives `-2 1 | 3/2 -1/2`.
**Method:** Exact arithmetic (Rust function `inverse`).

### `INVERSEDET`

**In plain words:** The exact inverse and the determinant.
**Call:** `=LINALGSMALL.INVERSEDET(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** The inverse in n rows, then one row with the determinant in its first cell. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.INVERSEDET({2,1;5,3}, 2)` gives `3 -1 | -5 2 | 1`, where the last row holds the determinant in its first cell.
**Method:** Exact arithmetic (Rust function `inverse_with_determinant`).

### `MATRIXPOWER`

**In plain words:** The square matrix to a whole power.
**Call:** `=LINALGSMALL.MATRIXPOWER(a, n, power)`
**Inputs:** `a`: matrix. `n`: number of rows and columns. `power`: a whole number; a negative power uses the inverse.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.MATRIXPOWER({1,1;1,0}, 2, 10)` gives `89 55 | 55 34`.
**Method:** Exact arithmetic (Rust function `matrix_power`).

### `TRACE`

**In plain words:** The sum of the diagonal.
**Call:** `=LINALGSMALL.TRACE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** One whole number. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.TRACE({1,2;3,4}, 2)` gives `5`.
**Method:** Exact arithmetic (Rust function `trace`).

### `TRANSPOSE`

**In plain words:** The transpose of a matrix.
**Call:** `=LINALGSMALL.TRANSPOSE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size.
**Result:** A matrix of columns rows and rows columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.TRANSPOSE({1,2,3;4,5,6}, 2, 3)` gives `1 4 | 2 5 | 3 6`.
**Method:** Exact arithmetic (Rust function `transpose`).

### `MULTIPLY`

**In plain words:** The product of two matrices.
**Call:** `=LINALGSMALL.MULTIPLY(a, b, rows, k)`
**Inputs:** `a`: matrix of rows by k. `b`: matrix of k by columns.
**Result:** A matrix of rows rows. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.MULTIPLY({1,2;3,4}, {5,6;7,8}, 2, 2)` gives `19 22 | 43 50`.
**Method:** Exact arithmetic (Rust function `multiply`).

### `IDENTITY`

**In plain words:** The identity matrix.
**Call:** `=LINALGSMALL.IDENTITY(n)`
**Inputs:** `n`: number of rows and columns, at least 1.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.IDENTITY(2)` gives `1 0 | 0 1`.
**Method:** Exact arithmetic (Rust function `identity`).

### `ISSYMMETRIC`

**In plain words:** The test of symmetry.
**Call:** `=LINALGSMALL.ISSYMMETRIC(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** TRUE or FALSE. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.ISSYMMETRIC({1,2;2,1}, 2)` gives `TRUE`.
**Method:** Exact arithmetic (Rust function `is_symmetric`).

### `ISPOSDEF`

**In plain words:** The exact test for a symmetric positive definite matrix.
**Call:** `=LINALGSMALL.ISPOSDEF(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** TRUE or FALSE. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.ISPOSDEF({2,-1;-1,2}, 2)` gives `TRUE`.
**Method:** Exact arithmetic (Rust function `is_positive_definite_exact`).

### `NULLSPACE`

**In plain words:** The basis of the null space, with fractions.
**Call:** `=LINALGSMALL.NULLSPACE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1.
**Result:** One row for each basis vector of the null space. When the null space has only zero, one row of zeros. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.NULLSPACE({1,2,3;2,4,6}, 2, 3)` gives `-2 1 0 | -3 0 1`.
**Method:** Exact arithmetic (Rust function `nullspace`).

### `NULLSPACEINT`

**In plain words:** The basis of the null space, with whole numbers.
**Call:** `=LINALGSMALL.NULLSPACEINT(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1.
**Result:** One row for each basis vector, with whole numbers. When the null space has only zero, one row of zeros. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.NULLSPACEINT({1,2,3;2,4,6}, 2, 3)` gives `-2 1 0 | -3 0 1`.
**Method:** Exact arithmetic (Rust function `nullspace_integer`).

### `COLUMNSPACE`

**In plain words:** The basis of the column space.
**Call:** `=LINALGSMALL.COLUMNSPACE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1.
**Result:** One row for each pivot column of `a`. When the rank is 0, one row of zeros. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.COLUMNSPACE({1,2,3;2,4,6}, 2, 3)` gives `1 2`.
**Method:** Exact arithmetic (Rust function `column_space`).

### `ROWSPACE`

**In plain words:** The basis of the row space.
**Call:** `=LINALGSMALL.ROWSPACE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1.
**Result:** The non-zero rows of the echelon form. When the rank is 0, one row of zeros. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.ROWSPACE({1,2,3;2,4,6}, 2, 3)` gives `1 2 3`.
**Method:** Exact arithmetic (Rust function `row_space`).

### `RANKNULLITY`

**In plain words:** The rank and nullity.
**Call:** `=LINALGSMALL.RANKNULLITY(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size.
**Result:** One row: the rank, then the nullity. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.RANKNULLITY({1,2,3;2,4,6}, 2, 3)` gives `1 2`.
**Method:** Exact arithmetic (Rust function `rank_nullity`).

### `SOLVEGENERAL`

**In plain words:** The general solution of a linear system.
**Call:** `=LINALGSMALL.SOLVEGENERAL(a, rows, columns, b)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1. `b`: right side, rows entries.
**Result:** The first row is a particular solution. Each next row is a null space vector. `#N/A` when there is no solution. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.SOLVEGENERAL({1,2,3;2,4,6}, 2, 3, {6;12})` gives `6 0 0 | -2 1 0 | -3 0 1`.
**Method:** Exact arithmetic (Rust function `solve_general`).

### `LEASTSQUARES`

**In plain words:** The exact least-squares solution.
**Call:** `=LINALGSMALL.LEASTSQUARES(a, rows, columns, b)`
**Inputs:** `a`: matrix with full column rank. `rows`, `columns`: its size. `b`: right side, rows entries.
**Result:** A column of columns entries. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.LEASTSQUARES({1,0;1,1;1,2}, 3, 2, {1;2;4})` gives `5/6 | 3/2`.
**Method:** Exact arithmetic (Rust function `least_squares_exact`).

### `RESIDUAL`

**In plain words:** The exact residual and its squared norm.
**Call:** `=LINALGSMALL.RESIDUAL(a, rows, columns, b, x)`
**Inputs:** `a`, `rows`, `columns`, `b`: as for `LEASTSQUARES`. `x`: the solution, columns entries; a fraction is text like `5/6`.
**Result:** A column of rows residual entries, then the squared norm. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.RESIDUAL({1,0;1,1;1,2}, 3, 2, {1;2;4}, {"5/6";"3/2"})` gives `-1/3 | 2/3 | -1/3 | 1/6`.
**Method:** Exact arithmetic (Rust function `residual_exact`).

### `PROJECTION`

**In plain words:** The projection matrix onto the column space.
**Call:** `=LINALGSMALL.PROJECTION(a, rows, columns)`
**Inputs:** `a`: matrix with full column rank. `rows`, `columns`: its size.
**Result:** A matrix of rows rows and rows columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.PROJECTION({1;1}, 2, 1)` gives `1/2 1/2 | 1/2 1/2`.
**Method:** Exact arithmetic (Rust function `projection_matrix`).

## Errors

| Excel error | Cause                                                     |
| ----------- | --------------------------------------------------------- |
| `#NUM!`     | An argument is not valid. The hover message names it.     |
| `#VALUE!`   | The data is wrong, for example a wrong number of entries. |
| `#N/A`      | Reserved for a missing result.                            |

## Number types

Excel gives numbers as doubles. The add-in accepts whole numbers only.
A result above 2^53 is digit text, so that no digit is lost.

## Accuracy

The results are exact. No rounding happens in the library.

## Release notes

Version 0.1.0: first version.

## Help

See [the JavaScript guide](../wasm/js/README.md) for the wasm wrapper under the add-in.

## Technical notes

How it works: one shared runtime page loads the wasm module and associates each function.
The build writes `functions.json` from the JSDoc of `excel/src/functions.ts`.
The Rust functions run inside the wasm module.

### Build and sideload

Do these steps by hand on your computer.

1. Run `node excel/tools/addin.mjs build target/excel/dist`.
2. Serve `target/excel/dist` over HTTPS on `localhost:3000`. The URLs in the manifest are placeholders.
3. In Excel, use Insert > Add-ins > Upload My Add-in and choose the manifest.
4. The online `office-addin-manifest validate` is a check that you can run.

### Lint and tests

The gate runs these Excel steps: `functions.json` check, `tsc --strict`, eslint, prettier,
the manifest check, the tests under Node and the add-in build.
Install the host tools once:
`npm install --prefix ~/.local/share/ricemath-js-tools typescript eslint typescript-eslint prettier @types/node`.
A lint exception has this form only: `// eslint-disable-next-line <rule> -- <reason>`.

### Example

The table is the output of `excel/examples/example.ts`. The test `excel/tests/docs.test.ts` keeps it equal.

<!-- expected output of excel/examples/example.ts -->

```text
=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)         1
=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)         1
=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)            3 -1 | -5 2
=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)          1 | -5 | 1
=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})        1 | -1 | 1
=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)      1 2 3 | 0 0 0
=LINALGSMALL.INVERSE({1,2;3,4}, 2)             -2 1 | 3/2 -1/2
=LINALGSMALL.NULLSPACEINT({1,2,3;2,4,6}, 2, 3) -2 1 0 | -3 0 1
=LINALGSMALL.SOLVEGENERAL({1,2,3;2,4,6}, 2, 3, {6;12}) 6 0 0 | -2 1 0 | -3 0 1
=LINALGSMALL.LEASTSQUARES({1,0;1,1;1,2}, 3, 2, {1;2;4}) 5/6 | 3/2
=LINALGSMALL.INVERSE({1,2;2,4}, 2)             #VALUE! a: the matrix is singular
=LINALGSMALL.DETERMINANT({2,1;5,3}, 3)         #VALUE! a: length 4, expected 9
=LINALGSMALL.DETERMINANT({2,1;5,3}, -1)        #NUM! n
```

```ts
import { readFileSync } from "node:fs";
import { setEngine, setErrorFactory } from "../src/engine.ts";
import type { Engine } from "../src/engine.ts";
import {
  adjugate,
  determinant,
  echelon,
  inverse,
  leastsquares,
  nullspaceint,
  polynomial,
  rank,
  solve,
  solvegeneral,
} from "../src/functions.ts";

interface Wrapper extends Engine {
  init(source: BufferSource): Promise<void>;
}

type Cell = number | string;

/** Show a cell the way Excel does: 12 significant digits for a number. */
function show(cell: Cell): string {
  return typeof cell === "number" ? String(Number(cell.toPrecision(12))) : cell;
}

function format(formula: string, text: string): string {
  return `${formula.padEnd(46)} ${text}`;
}

function attempt(formula: string, fn: () => Cell | Cell[][]): string {
  try {
    const result = fn();
    const text = Array.isArray(result)
      ? result.map((r) => r.map(show).join(" ")).join(" | ")
      : show(result);
    return format(formula, text);
  } catch (error) {
    return format(formula, error instanceof Error ? error.message : String(error));
  }
}

const path = process.argv[2];
if (path === undefined) {
  throw new Error("usage: example.ts <path of the wasm file>");
}
const loaded: unknown = await import("../../wasm/js/linalg.js");
const wrapper = loaded as Wrapper;
await wrapper.init(readFileSync(path));
setEngine(wrapper);
setErrorFactory((code: string, message: string): Error => new Error(`${code} ${message}`));

const m = [
  [2, 1],
  [5, 3],
];
const wide = [
  [1, 2, 3],
  [2, 4, 6],
];
const lines = [
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)", () => determinant(m, 2)),
  attempt("=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)", () => rank(wide, 2, 3)),
  attempt("=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)", () => adjugate(m, 2)),
  attempt("=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)", () => polynomial(m, 2)),
  attempt("=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})", () => solve(m, 2, [[1], [2]])),
  attempt("=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)", () => echelon(wide, 2, 3)),
  attempt("=LINALGSMALL.INVERSE({1,2;3,4}, 2)", () =>
    inverse(
      [
        [1, 2],
        [3, 4],
      ],
      2,
    ),
  ),
  attempt("=LINALGSMALL.NULLSPACEINT({1,2,3;2,4,6}, 2, 3)", () => nullspaceint(wide, 2, 3)),
  attempt("=LINALGSMALL.SOLVEGENERAL({1,2,3;2,4,6}, 2, 3, {6;12})", () =>
    solvegeneral(wide, 2, 3, [[6], [12]]),
  ),
  attempt("=LINALGSMALL.LEASTSQUARES({1,0;1,1;1,2}, 3, 2, {1;2;4})", () =>
    leastsquares(
      [
        [1, 0],
        [1, 1],
        [1, 2],
      ],
      3,
      2,
      [[1], [2], [4]],
    ),
  ),
  attempt("=LINALGSMALL.INVERSE({1,2;2,4}, 2)", () =>
    inverse(
      [
        [1, 2],
        [2, 4],
      ],
      2,
    ),
  ),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, 3)", () => determinant(m, 3)),
  attempt("=LINALGSMALL.DETERMINANT({2,1;5,3}, -1)", () => determinant(m, -1)),
];
console.log(lines.join("\n"));
```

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
