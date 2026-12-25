# Methods of the module solve

## solve

What it calculates: the solution `x` of `A x = b` for an `n` by `n` integer matrix `A` and an integer vector `b`, as `n` numerators over one common denominator. The result is the denominator, above 0. Entries have no unit.

Equation: `x[i] = out[i] / d`, with `d` the returned value and the fraction in lowest terms for the whole vector (the gcd of `d` and all numerators is 1).

Steps that the code does:

1. Return 1 if `n` is 0. Copy `[A | b]` into `work` as `i128`, with `n + 1` columns.
2. For `k` from 0 to `n - 1`: find the first row at or below `k` with an entry not 0 in column `k`. If none exists, return `Singular`. Swap it to row `k`.
3. For every other row (above and below), replace each entry `x` by `(x * pivot - factor * p) / previous`, where `factor` is the row entry in column `k`, `p` the pivot-row entry in the same column, and `previous` the pivot of the step before (1 at the start). Then set `previous = pivot`.
4. At the end each diagonal entry is the determinant of `A` up to the sign (`previous`), and the last column holds the numerators.
5. Let `g` be the gcd of `|previous|` and all numerators. Divide the numerators by `g`. Multiply by -1 if `previous` is below 0. The result is `|previous| / g`.

Range and errors: `Length` for a wrong `a`, `b`, `work` (`n * (n + 1)` items) or `out`. `Singular` when the determinant is 0. `Overflow` when an intermediate value does not fit in `i128`.

Source: the fraction-free elimination is named after Bareiss 1968 (`bareiss1968`). No text was read; the function stays in the gap list.

## adjugate

What it calculates: the adjugate of an `n` by `n` integer matrix `A`: the transpose of the matrix of cofactors. Output is `i128`, row by row. Entries have no unit.

Definition: `adj(A)[i][j] = (-1)^(i+j) * det(M[j][i])`, where `M[j][i]` is `A` without row `j` and column `i`. So `A * adj(A) = det(A) * I`.

Steps that the code does:

1. Return at once if `n` is 0.
2. For each output place `(i, j)`: copy `A` without row `j` and column `i` into `work` (size `(n-1)` by `(n-1)`).
3. Find its determinant by the same elimination as in `determinant`, in place. For `n = 1` the minor has no entry and the determinant is 1.
4. Negate the value when `i + j` is odd.

Range and errors: `Length` for a wrong `a`, a short `work` (`n * n` items) or a short `out`. `Overflow` when an intermediate value does not fit in `i128`. A matrix with no inverse is allowed.
