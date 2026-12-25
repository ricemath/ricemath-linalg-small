# Methods of the module spaces

All functions work on a `rows` by `columns` integer matrix `A`, row by row. Each one reduces `A` with `rref` first (see docs/methods/echelon.md#rref): `R` is the reduced form, `r` its rank, and `p(i)` the pivot column of row `i`. A matrix with a side of 0 gives `InvalidInput`, except in `rank_nullity` and `residual_exact`. Entries have no unit.

## nullspace

What it calculates: a basis of the vectors `x` with `A x = 0`, as fractions, one vector after another in `out`. The result is the nullity `columns - r`.

Derivation. Row operations keep the solutions, so `A x = 0` and `R x = 0` have the same solutions. Row `i` of `R` reads `x[p(i)] + sum over free columns f of R[i][f] * x[f] = 0`. A free column is a column that is no pivot column. Put `x[f] = 1` and the other free variables 0: then `x[p(i)] = -R[i][f]`, and the other pivot variables are 0. Call this vector `v_f`. Every solution is `sum of x[f] * v_f`, and the `v_f` are independent, because `v_f` has 1 at `f` and the others have 0 there. So they are a basis, and there are `columns - r` of them. The order is by growing `f`.

Errors: `InvalidInput`, `Length` (short `work` or `out`), `Overflow`.

## nullspace_integer

What it calculates: the same basis, with whole numbers (`i128`): each vector `v_f` is multiplied by the least common multiple `L` of its denominators, then divided by the gcd `g` of its entries.

Derivation. `L` is above 0, so `L * v_f` is a whole vector in the same line as `v_f`, and the division by `g` keeps the direction. Entry `f` is `L / g`, above 0, so the sign is fixed. The result is the shortest whole vector of that line with a positive entry at `f`.

Errors: as `nullspace`; `Overflow` also when `L` or an entry does not fit.

## column_space

What it calculates: a basis of the column space, taken from the columns of `A` itself (`i64`), `rows` items for each vector, count `r`.

Derivation. `R = E A` for an invertible `E`, so `A` and `R` have the same linear dependencies among their columns. The pivot columns of `R` are unit vectors, independent, and every other column of `R` is a combination of them. So the columns of `A` at the pivot places are a basis. The code copies column `p(i)` of `A` for `i` from 0 to `r - 1`.

Errors: `InvalidInput`, `Length`, `Overflow`.

## row_space

What it calculates: a basis of the row space: the first `r` rows of `R`, as fractions.

Derivation. Row operations keep the row space. The nonzero rows of `R` are the first `r` rows. They are independent: each has a 1 in its pivot column, and all the other rows have 0 there. The code copies `r * columns` items.

Errors: `InvalidInput`, `Length`, `Overflow`.

## rank_nullity

Definition: the pair `(r, columns - r)`, where `r` is the result of `rank`. The second value is the dimension of the null space, as shown in `nullspace`. Errors are those of `rank`; this function accepts a side of 0.

## solve_general

What it calculates: all solutions of `A x = b`: `Inconsistent`, or a particular solution and a null-space basis, with `nullity` as the count.

Derivation. Reduce `[A | b]` with the steps of `rref`. A row with its pivot in the last column reads `0 = 1`, so no solution exists; the code returns `Inconsistent` then. Otherwise set each free variable to 0. The row of the pivot of column `j` then gives `x[j] =` the last entry of that row. This is the particular solution; places with no pivot are 0. Any other solution differs from it by a solution of `A x = 0`, so add the basis of `nullspace`. The code writes the basis from the first `columns` columns of the reduced matrix.

Errors: `InvalidInput`, `Length` (`a`, `b`, `work` of `rows * (columns + 1)`, `particular`, `out`), `Overflow`.

## least_squares_exact

What it calculates: the `x` that minimises `|A x - b|^2`, as exact fractions, for a matrix of full column rank.

Derivation. The square error is `f(x) = (A x - b)^T (A x - b)`. Its gradient is `2 A^T (A x - b)`. It is 0 when `A^T A x = A^T b` (the normal equations). When `A` has full column rank, `A^T A` is invertible: `A^T A x = 0` gives `x^T A^T A x = |A x|^2 = 0`, so `A x = 0` and `x = 0`. Then `f` is convex and the solution is the one minimum.

Steps that the code does:

1. `rows < columns` gives `RankDeficient`. An empty matrix gives `InvalidInput`.
2. Build `G = A^T A` and `h = A^T b` in `i128`. Each entry must fit in `i64` (else `Overflow`). They are stored in `gram`.
3. Call `solve` on `G` and `h`. `Singular` becomes `RankDeficient`.
4. Divide each numerator by the common denominator and reduce the fraction.

Errors: `InvalidInput`, `Length`, `RankDeficient`, `Overflow`.

## residual_exact

Definition: the residual `r = b - A x` with exact fractions, written to `out`, and the result is the exact square of its Euclidean norm, `sum of r[i]^2`. Steps: for each row, start with `b[i]`, subtract `a[i][j] * x[j]` for each `j`, then add `r[i]^2` to the total. Errors: `Length` for a wrong `a`, `b`, `x` or a short `out`; `Overflow`.

## projection_matrix

What it calculates: the `rows` by `rows` matrix `P` that maps a vector to the closest point of the column space of `A`, as fractions.

Derivation. By `least_squares_exact`, the closest point to `b` is `A x` with `x = (A^T A)^-1 A^T b`. So `P = A (A^T A)^-1 A^T`.

Steps that the code does:

1. `rows < columns` gives `RankDeficient`.
2. Build `G = A^T A` in `gram` (each entry must fit in `i64`).
3. Invert `G` with `inverse`. `Singular` becomes `RankDeficient`.
4. Compute `T = A * G^-1` (`rows` by `columns`), then `P = T * A^T`, with exact fractions.

Errors: `InvalidInput`, `Length`, `RankDeficient`, `Overflow`.
