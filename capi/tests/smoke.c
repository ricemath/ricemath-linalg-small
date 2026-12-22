#include "ricemath_linalg_small.h"
#include <assert.h>
#include <stdio.h>

int main(void)
{
    const int64_t entries[] = {2};
    const int64_t rhs[] = {3};
    uint8_t bytes[256] = {0};
    rm_linalgsmall_matrix a = {entries, 1, 1, 1};
    rm_linalgsmall_input b = {rhs, 1};
    rm_linalgsmall_buffer work = {bytes, sizeof bytes};
    rm_linalgsmall_integer scalar = {0, 0};
    rm_linalgsmall_integer values[2] = {{0, 0}, {0, 0}};
    rm_linalgsmall_integers out = {values, 2};
    rm_linalgsmall_rational fractions[1] = {{{0, 0}, {0, 0}}};
    rm_linalgsmall_rationals rational_out = {fractions, 1};
    rm_linalgsmall_detail detail = {0, {0}, {0}};
    size_t pivots = 0;

    assert(rm_linalgsmall_determinant(a, work, &scalar, &detail) == 0);
    assert(scalar.low == 2 && scalar.high == 0);
    assert(rm_linalgsmall_solve(a, b, work, out, &scalar, &detail) == 0);
    assert(values[0].low == 3 && scalar.low == 2);
    assert(rm_linalgsmall_adjugate(a, work, out, &detail) == 0);
    assert(values[0].low == 1);
    assert(rm_linalgsmall_rank(a, work, &pivots, &detail) == 0);
    assert(pivots == 1);
    assert(rm_linalgsmall_rref(a, work, rational_out, &pivots, &detail) == 0);
    assert(fractions[0].numerator.low == 1 && fractions[0].denominator.low == 1);
    assert(rm_linalgsmall_characteristic_polynomial(a, work, out, &detail) == 0);
    assert(values[0].low == 1 && values[1].low == UINT64_MAX - 1);
    assert(values[1].high == -1);
    assert(detail.kind == 0);
    (void)puts("C API OK");
    return 0;
}
