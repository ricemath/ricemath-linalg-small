# @ricemath/linalg-small

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Exact linear algebra for small integer matrices, for browsers and Node.
The Rust code computes with signed 128-bit integers. It reports overflow.
It does not round results. This package has no runtime dependency.

## Build and install

Install the release with `npm install @ricemath/linalg-small@0.1.0`.

If the registry does not have this version, build it from the source. The build needs the installed Rust target `wasm32-unknown-unknown`, Node and `tsc`.
To install the local package, run `npm install ./wasm/js` from this repository.
The package includes the ES module, TypeScript types, wasm file and both licences.

## Node example

```js
import { readFile } from 'node:fs/promises';
import { init, determinant } from '@ricemath/linalg-small';

const path = import.meta.resolve('@ricemath/linalg-small/linalg_small.wasm');
await init(await readFile(new URL(path)));
console.log(determinant([3, 8, 4, 6], 2));
// -14n
```

In a browser, serve the package files and import `init` and `determinant`
from `linalg.js`. Load the bytes with
`await init(await (await fetch('./linalg_small.wasm')).arrayBuffer())`.
A compiled `WebAssembly.Module` or a `WebAssembly.Instance` also works with `init`.
Call `init` before any calculation. Calculations are synchronous.
Calling `init` again replaces the module for later calls.

## Input and output

Store matrices in row order in a flat array or typed array.
Entries must be safe integer numbers or signed 64-bit `bigint` values.
Use `bigint` above the exact range of JavaScript numbers.
Dimensions are unsigned 32-bit integer numbers.
Outputs that can exceed the exact number range are `bigint`.
No wasm pointer or work buffer is part of the JavaScript API.
Each call frees its temporary buffers on success and on error.
The wasm memory can keep pages for reuse. It cannot shrink.

## Number types

Each function here works on whole numbers (safe integers or `bigint`). The list `docs/number-forms.tsv`
has no function with a `f32` form or a ratio form for this package. No function takes a floating-point
or a ratio parameter, so there is nothing to round and nothing to convert.
The functions with no such form are all functions of this page, for example `determinant`,
`solve`, `rank`, `rref`, `inverse`, `nullspace` and `leastSquaresExact`.
The reason is the same for each: no floating-point parameter, and the exact integer domain.
A name with the ending `F32` or `Ratio` is therefore not exported.

```js
console.log(typeof determinantF32, typeof determinantRatio);
```

Output:

```text
undefined undefined
```

## Functions

All examples below run after `init`.

| Function | Rule and example | Result |
|---|---|---|
| `determinant(a, n)` | Exact determinant; `determinant([3,8,4,6], 2)` | `-14n` |
| `solve(a, n, b)` | Solve A x = b; `solve([2], 1, [1])` | `{ numerators: [1n], denominator: 2n }` |
| `adjugate(a, n)` | Row-major adjugate; `adjugate([3,8,4,6], 2)` | `[6n,-8n,-4n,3n]` |
| `characteristicPolynomial(a, n)` | Coefficients of det(x I - A), highest first; `characteristicPolynomial([3,8,4,6], 2)` | `[1n,-9n,-14n]` |
| `rank(a, rows, columns)` | Rank over the rationals; `rank([0,2,4,0,3,6], 2, 3)` | `1` |
| `rref(a, rows, columns)` | Reduced row echelon form; `rref([2], 1, 1)` | `{ rank: 1, entries: [{ numerator: 1n, denominator: 1n }] }` |
| `inverse(a, n)` | See [inverse](#inverse). The exact inverse of a square matrix, as fractions. | see section |
| `inverseWithDeterminant(a, n)` | See [inverse_with_determinant](#inverse_with_determinant). The inverse and the determinant. | see section |
| `matrixPower(a, n, power)` | See [matrix_power](#matrix_power). A square matrix to an integer power; a negative power uses the inverse. | see section |
| `trace(a, n)` | See [trace](#trace). The sum of the diagonal. | see section |
| `transpose(a, rows, columns)` | See [transpose](#transpose). The transpose. | see section |
| `multiply(a, b, rows, k)` | See [multiply](#multiply). The product of an `r` by `k` and a `k` by `c` matrix, in `i128`. | see section |
| `identity(n)` | See [identity](#identity). The identity matrix. | see section |
| `isSymmetric(a, n)` | See [is_symmetric](#is_symmetric). Whether a square matrix equals its transpose. | see section |
| `isPositiveDefiniteExact(a, n)` | See [is_positive_definite_exact](#is_positive_definite_exact). Whether a matrix is symmetric positive definite, with no tolerance. | see section |
| `nullspace(a, rows, columns)` | See [nullspace](#nullspace). A basis of the null space, as fractions. Gives the nullity. | see section |
| `nullspaceInteger(a, rows, columns)` | See [nullspace_integer](#nullspace_integer). The null space basis with whole numbers. | see section |
| `columnSpace(a, rows, columns)` | See [column_space](#column_space). A basis of the column space: the pivot columns of `a`. Gives the rank. | see section |
| `rowSpace(a, rows, columns)` | See [row_space](#row_space). A basis of the row space: the non-zero rows of the reduced form. Gives the rank. | see section |
| `rankNullity(a, rows, columns)` | See [rank_nullity](#rank_nullity). The rank and the nullity. | see section |
| `solveGeneral(a, rows, columns, b)` | See [solve_general](#solve_general). The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`. | see section |
| `leastSquaresExact(a, rows, columns, b)` | See [least_squares_exact](#least_squares_exact). The exact least-squares solution from the normal equations `A'A x = A'b`. | see section |
| `residualExact(a, rows, columns, b, x)` | See [residual_exact](#residual_exact). The residual `b - A x` and its squared norm. | see section |
| `projectionMatrix(a, rows, columns)` | See [projection_matrix](#projection_matrix). The projection matrix `A (A'A)^-1 A'`. | see section |

`solve` returns one positive denominator. It and all numerators have no common factor.
`rref` returns reduced fractions with positive denominators, in row order.
The empty square matrix has determinant 1 and polynomial `[1n]`.
Its adjugate and solution numerators are empty. Its solution denominator is 1.
A matrix with a zero dimension has rank 0 and no echelon entries.

### determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A `bigint`. The empty determinant is 1.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### characteristic_polynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristicPolynomial(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** An array of `n + 1` `bigint` coefficients of `det(x I - A)`, highest power first.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a, n, b)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit. `b`: `n` entries that fit in signed 64 bits.

**Result:** An object `{ numerators, denominator }`. The denominator is positive and the numerators have no common factor with it.

**It fails when:** A singular matrix, a wrong length or an overflow. The call throws `LinalgError`.

### adjugate

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** An array of `n * n` `bigint` values, in row order. A singular matrix is allowed.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a, rows, columns)`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** A number. An empty matrix has rank 0.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### rref

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a, rows, columns)`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** An object `{ rank, entries }`. `entries` are fraction objects with positive denominators, in row order.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### Exact inverse, spaces and least squares

Each function below has a section, in the order of the [Rust page](../../docs/pages/functions.md). Matrices are flat arrays in row order. A fraction is an object `{ numerator, denominator }` of `bigint` values with a positive denominator. The names are in camel case.

### inverse

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size, above 0. No unit.

**Result:** An array of `n * n` objects `{ numerator, denominator }` of `bigint`, in row order.

**It fails when:** A singular matrix, `n = 0`, a wrong length or an overflow. The call throws `LinalgError`.

### inverse_with_determinant

**In plain words:** The inverse and the determinant.

**Call:** `inverseWithDeterminant(a, n)`

**Inputs:** `a` and `n`: as for `inverse`. `det_work`: accepted and ignored.

**Result:** An object `{ inverse, determinant }`. `determinant` is a `bigint`.

**It fails when:** The errors of `inverse`. The call throws `LinalgError`.

### matrix_power

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrixPower(a, n, power)`

**Inputs:** `a` and `n`: as for `inverse`. `power`: a signed 64-bit integer, no unit. A negative power uses the inverse.

**Result:** An array of `n * n` fraction objects.

**It fails when:** A singular matrix with a negative power, `n = 0`, a wrong length or an overflow. The call throws `LinalgError`.

**Example:**

```js
import { inverse, inverseWithDeterminant, matrixPower } from '@ricemath/linalg-small';

console.log(inverse([2, 1, 5, 3], 2).map((r) => `${r.numerator}/${r.denominator}`).join(' '));
console.log(inverseWithDeterminant([2, 1, 5, 3], 2).determinant);
console.log(matrixPower([1, 1, 1, 0], 2, 10).map((r) => r.numerator).join(' '));
```

Output:

```text
3/1 -1/1 -5/1 2/1
1n
89 55 55 34
```

### trace

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A `bigint`: the sum of the diagonal.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### transpose

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns)`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** An array of `bigint` with `columns` rows and `rows` columns, in row order.

**It fails when:** A wrong length. The call throws `LinalgError`.

### multiply

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, b, rows, k)`

**Inputs:** Python: `a` and `b` are lists of rows; `a` is `r` by `k` and `b` is `k` by `c`. JavaScript: `a` and `b` are flat lists in row order; `rows` is `r` and `k` is the inner size; `c` comes from the length of `b`. No unit.

**Result:** A flat array of `r * c` `bigint` values, in row order.

**It fails when:** Ragged rows, inner sizes that differ, a wrong length or an overflow. The call throws `LinalgError`.

### identity

**In plain words:** The identity matrix.

**Call:** `identity(n)`

**Inputs:** `n`: the size, above 0. No unit.

**Result:** An array of `n * n` `bigint` values: 1 on the diagonal, 0 elsewhere.

**It fails when:** `n = 0` is an error. The call throws `LinalgError`.

### is_symmetric

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `isSymmetric(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A `boolean`.

**It fails when:** A wrong length. The call throws `LinalgError`.

### is_positive_definite_exact

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `isPositiveDefiniteExact(a, n)`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit. There is no tolerance.

**Result:** A `boolean`: true when the matrix is symmetric and positive definite.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

**Example:**

```js
import { identity, isPositiveDefiniteExact, isSymmetric, multiply, trace, transpose } from '@ricemath/linalg-small';

console.log(trace([1, 2, 3, 4], 2));
console.log(transpose([1, 2, 3, 4, 5, 6], 2, 3));
console.log(multiply([1, 2, 3, 4], [5, 6], 2, 2));
console.log(identity(2));
console.log(isSymmetric([1, 2, 2, 1], 2));
console.log(isPositiveDefiniteExact([2, -1, -1, 2], 2));
```

Output:

```text
5n
[ 1n, 4n, 2n, 5n, 3n, 6n ]
[ 17n, 39n ]
[ 1n, 0n, 0n, 1n ]
true
true
```

### nullspace

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns)`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** An array with one vector of fraction objects for each free column.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### nullspace_integer

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspaceInteger(a, rows, columns)`

**Inputs:** As for `nullspace`.

**Result:** An array of vectors of `bigint`, in lowest terms.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### column_space

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `columnSpace(a, rows, columns)`

**Inputs:** As for `nullspace`.

**Result:** An array of the pivot columns of `a`, each an array of `rows` `bigint` values.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### row_space

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `rowSpace(a, rows, columns)`

**Inputs:** As for `nullspace`.

**Result:** An array of the non-zero rows of the reduced form, each an array of fraction objects.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### rank_nullity

**In plain words:** The rank and the nullity.

**Call:** `rankNullity(a, rows, columns)`

**Inputs:** As for `nullspace`.

**Result:** An object `{ rank, nullity }` of numbers.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

**Example:**

```js
import { columnSpace, nullspaceInteger, rankNullity } from '@ricemath/linalg-small';

console.log(nullspaceInteger([2, 4, 1, 2], 2, 2));
console.log(columnSpace([1, 2, 3, 2, 4, 6], 2, 3));
console.log(rankNullity([1, 2, 3, 2, 4, 6], 2, 3));
```

Output:

```text
[ [ -2n, 1n ] ]
[ [ 1n, 2n ] ]
{ rank: 1, nullity: 2 }
```

### solve_general

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solveGeneral(a, rows, columns, b)`

**Inputs:** As for `nullspace`, and `b`: `rows` entries that fit in signed 64 bits. Python: `particular` is an optional list that the call replaces with the particular solution.

**Result:** An object `{ particular, nullspaceBasis, nullity }`. The result is `null` when the system has no solution.

**It fails when:** A wrong length or an overflow. An inconsistent system is not an error. The call throws `LinalgError`.

### least_squares_exact

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `leastSquaresExact(a, rows, columns, b)`

**Inputs:** As for `solve_general`. `gram`: accepted and ignored.

**Result:** An array of `columns` fraction objects.

**It fails when:** The columns of `a` depend on each other (kind `RankDeficient` in JavaScript), a wrong length or an overflow. The call throws `LinalgError`.

### residual_exact

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residualExact(a, rows, columns, b, x)`

**Inputs:** As for `solve_general`, and `x`: `columns` exact fractions. JavaScript: each is `{ numerator, denominator }`.

**Result:** An object `{ residual, squaredNorm }`. `squaredNorm` is a fraction object.

**It fails when:** A wrong length or an overflow. The call throws `LinalgError`.

### projection_matrix

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projectionMatrix(a, rows, columns)`

**Inputs:** As for `nullspace`. `gram`: accepted and ignored.

**Result:** An array of `rows * rows` fraction objects.

**It fails when:** The columns of `a` depend on each other (kind `RankDeficient` in JavaScript), a wrong length or an overflow. The call throws `LinalgError`.

**Example:**

```js
import { leastSquaresExact, solveGeneral } from '@ricemath/linalg-small';

console.log(solveGeneral([1, 2, 3, 2, 4, 6], 2, 3, [6, 13]));
console.log(leastSquaresExact([1, 0, 1, 1, 1, 2], 3, 2, [1, 2, 4]).map((r) => `${r.numerator}/${r.denominator}`).join(' '));
```

Output:

```text
null
5/6 3/2
```

## Errors

Each function throws `LinalgError` for an invalid argument or arithmetic overflow.
`solve` also throws it for a singular matrix.
The fields are `kind`, `argument` and `reason`. The message joins argument and reason.
Kinds include `InvalidInput`, `Length`, `Overflow` and `Singular`.
For overflow, the argument is `a` and the reason names the calculation.

```js
import { determinant, LinalgError } from '@ricemath/linalg-small';
try {
  determinant([], 1);
} catch (error) {
  if (error instanceof LinalgError) {
    console.log(error.kind, error.argument, error.reason);
    // Length a length 0, expected 1
  } else {
    throw error;
  }
}
```

## Licence

MIT OR Apache-2.0. See `LICENSE-MIT` and `LICENSE-APACHE`.

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

## Technical notes

From the repository root, run `tools/gate.sh`.
The gate builds the wasm file and checks the package.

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
