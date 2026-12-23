/* Exact conversion and private buffers for the repository C interface. */
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <R_ext/Visibility.h>
#include <limits.h>
#include <stdint.h>
#include "ricemath_linalg_small.h"

SEXP rm_compute(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs);
void attribute_visible R_init_rmathlinalgsmall(DllInfo *dll);

/* Parse a signed decimal without an intermediate floating point value. */
static int64_t parse_integer(SEXP string, const char *name)
{
    if (string == NA_STRING) Rf_error("%s: missing integer", name);
    const char *text = CHAR(string);
    int negative = *text == '-';
    if (negative) ++text;
    if (*text == '\0') Rf_error("%s: use decimal integers", name);
    uint64_t limit = negative ? UINT64_C(9223372036854775808) : (uint64_t)INT64_MAX;
    uint64_t value = 0;
    for (; *text != '\0'; ++text) {
        if (*text < '0' || *text > '9') Rf_error("%s: use decimal integers", name);
        uint64_t digit = (uint64_t)(*text - '0');
        if (value > (limit - digit) / 10) Rf_error("%s: entry does not fit i64", name);
        value = value * 10 + digit;
    }
    if (!negative || value == 0) return (int64_t)value;
    return -(int64_t)(value - 1) - 1;
}

static int64_t *input(SEXP entries, const char *name)
{
    if (TYPEOF(entries) != STRSXP) Rf_error("%s: use decimal strings", name);
    size_t count = (size_t)XLENGTH(entries);
    int64_t *data = (int64_t *)R_alloc(count == 0 ? 1 : count, sizeof(int64_t));
    for (size_t i = 0; i < count; ++i) data[i] = parse_integer(STRING_ELT(entries, (R_xlen_t)i), name);
    return data;
}

/* Divide four unsigned base-2^32 limbs to format all signed 128-bit values. */
static SEXP decimal(rm_linalgsmall_integer value)
{
    uint64_t high = (uint64_t)value.high;
    uint64_t low = value.low;
    int negative = value.high < 0;
    if (negative) {
        low = ~low + 1;
        high = ~high + (low == 0 ? 1U : 0U);
    }
    uint32_t words[4] = {(uint32_t)(high >> 32), (uint32_t)high,
                         (uint32_t)(low >> 32), (uint32_t)low};
    char buffer[41];
    size_t position = sizeof(buffer) - 1;
    buffer[position] = '\0';
    do {
        uint64_t remainder = 0;
        for (size_t i = 0; i < 4; ++i) {
            uint64_t part = (remainder << 32) | words[i];
            words[i] = (uint32_t)(part / 10);
            remainder = part % 10;
        }
        buffer[--position] = (char)('0' + remainder);
    } while ((words[0] | words[1] | words[2] | words[3]) != 0);
    if (negative) buffer[--position] = '-';
    return Rf_mkChar(buffer + position);
}

static SEXP integers(const rm_linalgsmall_integer *data, size_t count)
{
    SEXP result = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)count));
    for (size_t i = 0; i < count; ++i) SET_STRING_ELT(result, (R_xlen_t)i, decimal(data[i]));
    UNPROTECT(1);
    return result;
}

static size_t dimension(SEXP value)
{
    if (TYPEOF(value) != INTSXP || XLENGTH(value) != 1 || INTEGER(value)[0] < 0) {
        Rf_error("dimension: use one nonnegative integer");
    }
    return (size_t)INTEGER(value)[0];
}

static size_t checked_add(size_t a, size_t b)
{
    if (a > SIZE_MAX - b) Rf_error("work: size does not fit");
    return a + b;
}

static size_t checked_mul(size_t a, size_t b)
{
    if (b != 0 && a > SIZE_MAX / b) Rf_error("work: size does not fit");
    return a * b;
}

/* All allocations belong to this R call. Errors unwind them through R. */
SEXP rm_compute(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs)
{
    if (TYPEOF(op) != INTSXP || XLENGTH(op) != 1 || INTEGER(op)[0] < 0 || INTEGER(op)[0] > 5) {
        Rf_error("operation: unknown function");
    }
    int operation = INTEGER(op)[0];
    size_t nr = dimension(rows), nc = dimension(columns);
    size_t count = checked_mul(nr, nc);
    if (TYPEOF(entries) != STRSXP || (size_t)XLENGTH(entries) != count) Rf_error("a: wrong length");
    if (operation != 4 && operation != 5 && nr != nc) Rf_error("a: must be square");
    if (TYPEOF(rhs) != STRSXP || (operation == 1 && (size_t)XLENGTH(rhs) != nr)) Rf_error("b: wrong length");
    rm_linalgsmall_matrix a = {input(entries, "a"), count, nr, nc};
    rm_linalgsmall_input b = {input(rhs, "b"), (size_t)XLENGTH(rhs)};
    size_t units = count;
    if (operation == 1) units = checked_add(checked_mul(nr, checked_add(nr, 1)), nr);
    if (operation == 2 || operation == 5) units = checked_mul(count, 2);
    if (operation == 3) units = checked_add(checked_mul(count, 2), checked_add(nr, 1));
    size_t bytes = checked_add(checked_mul(units, 16), 15);
    rm_linalgsmall_buffer work = {(uint8_t *)R_alloc(bytes, 1), bytes};
    size_t length = operation == 3 ? checked_add(nr, 1) : operation == 1 ? nr : count;
    if (length > (size_t)R_XLEN_T_MAX) Rf_error("out: size does not fit");
    size_t item_size = operation == 5 ? sizeof(rm_linalgsmall_rational) : sizeof(rm_linalgsmall_integer);
    /* Scalar-only operations need no output array. */
    size_t allocated = operation == 0 || operation == 4 ? 1 : length == 0 ? 1 : length;
    void *output = R_alloc(allocated, (int)item_size);
    rm_linalgsmall_integers out = {(rm_linalgsmall_integer *)output, length};
    rm_linalgsmall_rationals ratios = {(rm_linalgsmall_rational *)output, length};
    rm_linalgsmall_integer scalar = {0, 0};
    rm_linalgsmall_detail detail = {0, {0}, {0}};
    size_t pivots = 0;
    int32_t status = 0;
    switch (operation) {
    case 0: status = rm_linalgsmall_determinant(a, work, &scalar, &detail); break;
    case 1: status = rm_linalgsmall_solve(a, b, work, out, &scalar, &detail); break;
    case 2: status = rm_linalgsmall_adjugate(a, work, out, &detail); break;
    case 3: status = rm_linalgsmall_characteristic_polynomial(a, work, out, &detail); break;
    case 4: status = rm_linalgsmall_rank(a, work, &pivots, &detail); break;
    case 5: status = rm_linalgsmall_rref(a, work, ratios, &pivots, &detail); break;
    }
    if (status != 0) Rf_error("%s: %s (status %d)", (char *)detail.argument, (char *)detail.reason, (int)status);
    if (operation == 0) return integers(&scalar, 1);
    if (operation == 4) return Rf_ScalarInteger((int)pivots);
    if (operation == 2 || operation == 3) return integers(out.data, length);
    SEXP result = PROTECT(Rf_allocVector(VECSXP, operation == 1 ? 2 : 3));
    SEXP names = PROTECT(Rf_allocVector(STRSXP, operation == 1 ? 2 : 3));
    if (operation == 1) {
        SET_STRING_ELT(names, 0, Rf_mkChar("numerators"));
        SET_STRING_ELT(names, 1, Rf_mkChar("denominator"));
        SET_VECTOR_ELT(result, 0, integers(out.data, length));
        SET_VECTOR_ELT(result, 1, integers(&scalar, 1));
    } else {
        SET_STRING_ELT(names, 0, Rf_mkChar("rank"));
        SET_STRING_ELT(names, 1, Rf_mkChar("numerators"));
        SET_STRING_ELT(names, 2, Rf_mkChar("denominators"));
        SET_VECTOR_ELT(result, 0, Rf_ScalarInteger((int)pivots));
        SEXP numerators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)length));
        SEXP denominators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)length));
        for (size_t i = 0; i < length; ++i) {
            SET_STRING_ELT(numerators, (R_xlen_t)i, decimal(ratios.data[i].numerator));
            SET_STRING_ELT(denominators, (R_xlen_t)i, decimal(ratios.data[i].denominator));
        }
        SET_VECTOR_ELT(result, 1, numerators);
        SET_VECTOR_ELT(result, 2, denominators);
        UNPROTECT(2);
    }
    Rf_setAttrib(result, R_NamesSymbol, names);
    UNPROTECT(2);
    return result;
}

static const R_CallMethodDef calls[] = {
    {"rm_compute", (DL_FUNC) (void (*)(void)) &rm_compute, 5},
    {NULL, NULL, 0}
};

void attribute_visible R_init_rmathlinalgsmall(DllInfo *dll)
{
    R_registerRoutines(dll, NULL, calls, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
