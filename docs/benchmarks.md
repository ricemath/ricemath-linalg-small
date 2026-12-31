# Batch calls and SIMD

## Choice

No functions are selected for `f64` batch calls.
This library computes exact results for integer matrices.
Each call acts on a matrix, a vector, or a complete linear system.
There is no plain `f64` function for one row of a table.
The number-form index records this limit for each function in
[docs/number-forms.tsv](number-forms.tsv).
The public API is in [src/lib.rs](../src/lib.rs) and its public modules.

Thus, no batch module or C or Python batch calls are added.
The batch tests for lengths, floating-point bits, NaN and infinity do not apply.
Integer overflow remains an error of the exact operation.

## SIMD decisions

For this task, a SIMD candidate has a fixed sequence of floating-point add,
subtract, multiply, divide and square root operations, or a sum over an array.
There are no such `f64` candidates in this API.
The decisions below apply to that scope.
They do not rule out future work on exact integer SIMD.
Even an integer sum must preserve the overflow rules of the plain function.

| Function | SIMD candidate in this task | Reason |
| --- | --- | --- |
| `determinant` | No | Whole integer matrix; pivot search and checked elimination. |
| `solve` | No | Whole integer linear system; exact elimination and common denominator. |
| `adjugate` | No | Whole integer matrix; exact determinants of minors. |
| `rank` | No | Whole integer matrix; pivot search and checked elimination. |
| `rref` | No | Whole integer matrix; pivot search and reduced fractions. |
| `characteristic_polynomial` | No | Whole integer matrix; exact coefficient recurrence. |
| `inverse` | No | Whole integer matrix; exact row reduction with fractions. |
| `inverse_with_determinant` | No | Whole integer matrix; exact inverse and determinant. |
| `matrix_power` | No | Whole integer matrix; checked products controlled by the exponent. |
| `trace` | No | Sum of integer diagonal entries; exact checked integer output. |
| `transpose` | No | Copies integer matrix entries; no floating-point arithmetic. |
| `multiply` | No | Whole integer matrices; exact checked sums of products. |
| `identity` | No | Writes integer zeros and ones; no floating-point arithmetic. |
| `is_symmetric` | No | Compares integer matrix entries; no floating-point arithmetic. |
| `is_positive_definite_exact` | No | Whole integer matrix; exact fraction elimination and pivot tests. |
| `nullspace` | No | Whole integer matrix; exact row reduction and fraction output. |
| `nullspace_integer` | No | Whole integer matrix; exact null space and integer scaling. |
| `column_space` | No | Whole integer matrix; exact pivot selection. |
| `row_space` | No | Whole integer matrix; exact row reduction. |
| `rank_nullity` | No | Whole integer matrix; exact rank and dimension counts. |
| `solve_general` | No | Whole integer linear system; exact solution and null space. |
| `least_squares_exact` | No | Whole integer linear system; exact products and solution. |
| `residual_exact` | No | Whole matrix and vectors; exact fraction sums of products. |
| `projection_matrix` | No | Whole integer matrix; exact products and inverse. |

## Measurements

This task measured no execution speed.
No speedup is claimed, and no SIMD kernel is added.
