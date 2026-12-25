# Methods of the module polynomial

## characteristic_polynomial

What it calculates: the coefficients `c[0] ... c[n]` of `det(x I - A)` for an `n` by `n` integer matrix `A`, highest power first. So `c[0]` is 1. Entries have no unit.

Equation: `det(x I - A) = x^n + c[1] x^(n-1) + ... + c[n]`.

Steps that the code does:

1. Set `out` to 0, then `out[0] = 1`. If `n` is 0, stop.
2. Set `M` to the identity matrix.
3. For `k` from 1 to `n`: compute `P = A * M`; let `t` be the trace of `P`; set `c[k] = -t / k` (integer division).
4. If `k < n`: set `M = P + c[k] * I`.

This is the Faddeev-LeVerrier recurrence. The division by `k` is exact for the true characteristic polynomial. The code does not prove this and does not check it.

Range and errors: `work` needs `2 * n * n` items and `out` needs `n + 1`: `Length` otherwise. `Overflow` when a product, a sum or a coefficient does not fit in `i128`.

Source: the method is recalled (PROVENANCE.md). No text was read, and no derivation is given here; the function stays in the gap list.
