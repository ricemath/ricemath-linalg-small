# Methods of the module inverse

Dimensions and buffer lengths count items in `usize`. Entries have no unit.
Input entries span `i64::MIN..=i64::MAX`. Integer results and fraction numerators
span `i128::MIN..=i128::MAX`. Reduced denominators span `1..=i128::MAX`.
An exact intermediate operation can overflow even when the final result fits.
All shape products and buffer-size expressions must fit in `usize`.
A wrong input length or a short buffer gives `Length` after the shape checks.
These limits apply to each section below. The full public API audit is in
[the verification report](../sverif/report.md#per-function-range-and-error-audit).
No new external source was used for this audit. Existing citation gaps remain.

## inverse

What it calculates: the exact inverse of an `n` by `n` integer matrix, as fractions. Entries have no unit.

Derivation. Row operations are products of invertible matrices. Suppose a product `E` of such matrices gives `E A = I`. Then `E [A | I] = [E A | E] = [I | E]` and `E = A^-1`. Reduce `[A | I]` with the steps of `rref` (Gauss-Jordan): if `A` has rank `n`, the left block becomes `I` and the right block is `A^-1`. If the rank is below `n`, the left block is not `I`: if every diagonal entry were 1, then the first column has its pivot in row 0, with zeros below it, the second column has its pivot in row 1, and so on, which makes the left block `I`.

Steps that the code does:

1. `n = 0` gives `InvalidInput`. Check the lengths: `a` is `n * n`, `work` at least `2 * n * n`, `out` at least `n * n`.
2. Write `[A | I]` into `work` as fractions, `n` rows and `2 n` columns.
3. Reduce in place (the same reduction as `rref`).
4. If a diagonal entry of the left block is not 1, return `Singular`.
5. Copy the right block to `out`.

Range and errors: `n` is positive. `Length`, `InvalidInput` (n is 0), `Singular`, `Overflow` (a shape or buffer size does not fit in `usize`, or an exact fraction operation does not fit in `i128`).

## inverse_with_determinant

What it calculates: the inverse as `inverse`, and the determinant as `determinant`.
The code calls `inverse` first, then `determinant` on the same `a`.
The result is the determinant. The input range and units are those of `inverse`.
Errors are those of both functions, in call order. A short `det_work` gives `Length`.
The determinant can give `Overflow` after the inverse is in `out`.

## matrix_power

What it calculates: `A^p` for an integer `p` (negative, 0 or positive), as fractions.

Derivation. For `p < 0` use `A^p = (A^-1)^|p|`. Write `|p|` in binary, `|p| = sum of 2^i over the set bits`. Then `A^|p|` is the product of the powers `A^(2^i)` for the set bits, and `A^(2^(i+1)) = A^(2^i) * A^(2^i)`.

Steps that the code does:

1. Check `n` is not 0 and that `a` has `n * n` items, `work` has `5 * n * n` and `out` has `n * n`.
2. `base` is `A` (or `A^-1` when `p < 0`, with `Singular` when `A` has no inverse). `result` is the identity.
3. While the exponent `e = |p|` is above 0: when the lowest bit is 1, `result = result * base`. Shift `e` right by 1. If `e` is still above 0, `base = base * base`.
4. Copy `result` to `out`. So `p = 0` gives the identity.

Range and errors: `n` is positive. The exponent spans `i64::MIN..=i64::MAX`, including its negative end. `Length`, `InvalidInput`, `Singular` for a negative power, `Overflow` for a size or exact fraction operation.

## trace

Definition: the sum of the diagonal entries `A[i][i]` of a square matrix, as `i128`. Steps: add the entries with a checked addition. The trace of the 0 by 0 matrix is 0. Errors: `Length` when `a` has not `n * n` items; `Overflow` when `n * n` does not fit in `usize`, or a checked sum does not fit in `i128`. The checked sum branch is defensive: a valid stored square shape of `i64` entries cannot exceed the `i128` trace range.

## transpose

Zero dimensions are valid. The output entries remain `i64`.

Definition: `out[c][r] = A[r][c]`. The input has `rows` rows and `columns` columns, the output has `columns` rows and `rows` columns, both row by row. Errors: `Length` for a wrong `a` or a short `out`; `Overflow` when `rows * columns` does not fit in `usize`.

## multiply

Zero dimensions are valid. An empty inner dimension gives zero output entries.

Definition: the product of an `r` by `k` matrix and a `k` by `c` matrix, `out[i][j] = sum over t of a[i][t] * b[t][j]`, as `i128`. The code adds the products in order with a checked addition. The product of two `i64` values always fits in `i128`. Errors: `Length` for a wrong `a`, `b` or a short `out`; `Overflow` when a sum or a size does not fit.

## identity

Zero is a valid dimension. Output entries are 0 or 1, stored in `i64`.

Definition: the `n` by `n` matrix with 1 where row and column are equal and 0 elsewhere. The first `n * n` items of `out` are written. Errors: `Length` when `out` is short; `Overflow` when `n * n` does not fit.

## is_symmetric

Zero is a valid dimension. The empty matrix is symmetric. The result is a Boolean.

Definition: `A` is symmetric when `A[i][j] = A[j][i]` for all `i` and `j`. The code compares each pair `j < i`. Errors: `Length` when `a` has not `n * n` items; `Overflow` for the size.

## is_positive_definite_exact

What it calculates: if a symmetric integer matrix is positive definite, with exact fractions.

Steps that the code does:

1. `n = 0` gives `InvalidInput`. A matrix that is not symmetric gives `false`.
2. Copy `A` into `work` as fractions.
3. For `k` from 0 to `n - 1`: if the pivot `m[k][k]` is not above 0, return `false`. For each row below, subtract (entry in column `k` divided by the pivot) times the pivot row, in columns `k` to `n - 1`. There are no row swaps.
4. Return `true` after the last pivot.

The test says that a symmetric matrix is positive definite when all pivots of this elimination are above 0. This is a known criterion. No source was read and no derivation is written here, so the function stays in the gap list.

Errors: `Length`, `InvalidInput` for `n = 0`, `Overflow` for the square size or an exact fraction operation. The result is a Boolean.
