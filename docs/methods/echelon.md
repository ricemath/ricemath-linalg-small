# Methods of the module echelon

## rank

What it calculates: the rank over the rationals of a `rows` by `columns` integer matrix `A`: the number of pivots of the elimination. Entries have no unit.

Steps that the code does:

1. Return 0 if `rows * columns` is 0. Copy `A` into `work` as `i128`.
2. Set `pivots = 0` and `previous = 1`.
3. For each column `c`, look in the rows that remain for the first entry that is not 0. If there is none, go to the next column.
4. Swap that row to the front of the remaining rows. Let `pivot` be its entry in column `c`.
5. For each remaining row below, with `factor` its entry in column `c`, replace each entry `x` right of column `c` by `(x * pivot - factor * p) / previous`, and set the entry in column `c` to 0. Division is integer division, and it is exact by the fraction-free method.
6. Set `previous = pivot`, add 1 to `pivots`, drop the pivot row from the remaining rows. Stop when no rows remain.

Range and errors: `Length` for a wrong `a` or a short `work`. `Overflow` when the shape or an intermediate value does not fit.

Source: the fraction-free elimination of Bareiss 1968 (`bareiss1968`). No text was read; the function stays in the gap list.

## rref

What it calculates: the reduced row echelon form `R` of an integer matrix `A`, as exact fractions, and the number of pivots (the rank). Entries have no unit.

Derivation. Start from the three row operations: swap two rows; multiply a row by a number that is not 0; add a multiple of one row to another row. Each one is undone by an operation of the same kind, so the solutions of `A x = 0`, the row space and the rank do not change.

Steps that the code does:

1. Return 0 if `rows * columns` is 0. Copy `A` into `out` as fractions with denominator 1.
2. Set `pivots = 0`. For each column `c`, look in rows `pivots` to the end for the first entry that is not 0. If there is none, go to the next column.
3. Swap that row to row `pivots`. Multiply the row by the inverse of its entry in column `c`. Now the entry is 1.
4. For every other row (above and below), subtract its entry in column `c` times the pivot row. Set that entry to 0. First try the reduced `i128` fraction operations. If they overflow, evaluate the full subtraction with wider integers before reduction.
5. Add 1 to `pivots`. Stop when `pivots` equals `rows` or the columns end.

Result: each pivot column holds one 1 and zeros, the pivot columns grow from top to bottom, and the rows below the last pivot are 0. Every fraction is reduced, with a positive denominator. The result is the same for any order of valid steps (the reduced form of a matrix is unique); the code uses the order above.

Range and errors: `Length` for a wrong `a` or a short `out`. `Overflow` when a numerator or denominator does not fit in `i128`.

Intermediate range of a row update: for fractions `a`, `b` and `c`, compute
`a - b * c` with numerator `a.n * b.d * c.d - b.n * c.n * a.d`
and denominator `a.d * b.d * c.d`. Here `n` and `d` denote the numerator
and positive denominator. Each product has three factors. Each factor has
magnitude at most `2^127`. The numerator magnitude is at most `2^382`.
Three `u128` limbs hold these values without allocation. Reduce the numerator
and denominator by their greatest common divisor before conversion to `i128`.
A row entry that still does not fit returns `Overflow`. Stored fractions and
pivot normalization keep their existing `i128` limits.
