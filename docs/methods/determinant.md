# Methods of the module determinant

## determinant

What it calculates: the determinant of an `n` by `n` integer matrix `A`, stored row by row. The result is an `i128`. Entries have no unit.

Equation: `det(A)` is the sum over all permutations `s` of `sign(s) * A[1][s(1)] * ... * A[n][s(n)]`. The code does not use this sum. It uses elimination.

Steps that the code does:

1. Copy `A` into `work` as `i128`. If `n` is 0, return 1.
2. Set `previous = 1` and `negative = false`.
3. For `k` from 0 to `n - 1`: find the first row, at or below row `k`, whose entry in column `k` is not 0. If none exists, return 0.
4. If that row is not the first remaining row, swap the two rows and flip `negative`.
5. Let `pivot` be the entry in column `k` of the pivot row. For each row below it, with `factor` the entry of that row in column `k`, replace each entry `x` to the right of column `k` by `(x * pivot - factor * p) / previous`, where `p` is the entry of the pivot row in the same column. The division is exact in the method of Bareiss (each result is a minor of `A`). The code does not check this: it uses integer division.
6. Set `previous = pivot`. After the last step, `previous` is the determinant up to the sign. Negate it if `negative`.

Range and errors: `Length` when `a` has not `n * n` items or `work` is shorter. `Overflow` when a product, a difference or a negation does not fit in `i128`, or `n * n` does not fit in `usize`.

Source: the elimination is named after Bareiss 1968 (`bareiss1968`). No text of the paper was read; the function stays in the gap list.
