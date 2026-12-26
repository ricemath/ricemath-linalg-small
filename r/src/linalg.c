/* Exact conversion and private buffers for the repository C interface. */
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <R_ext/Visibility.h>
#include <limits.h>
#include <stdint.h>
#include "ricemath_linalg_small.h"

SEXP rm_compute(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs);
SEXP rm_space(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs, SEXP xn, SEXP xd, SEXP param, SEXP capacity);
void attribute_visible R_init_rmathlinalgsmall(DllInfo *dll);

/* Parse a signed decimal without an intermediate floating point value. */
static int64_t parse_integer(SEXP string, const char *name)
{
    if (string == NA_STRING) { Rf_error("%s: missing integer", name);
}
    const char *text = CHAR(string);
    int negative = *text == '-';
    if (negative) { ++text;
}
    if (*text == '\0') { Rf_error("%s: use decimal integers", name);
}
    uint64_t limit = negative ? UINT64_C(9223372036854775808) : (uint64_t)INT64_MAX;
    uint64_t value = 0;
    for (; *text != '\0'; ++text) {
        if (*text < '0' || *text > '9') { Rf_error("%s: use decimal integers", name);
}
        uint64_t digit = (uint64_t)(*text - '0');
        if (value > (limit - digit) / 10) { Rf_error("%s: entry does not fit i64", name);
}
        value = value * 10 + digit;
    }
    if (!negative || value == 0) { return (int64_t)value;
}
    return -(int64_t)(value - 1) - 1;
}

static int64_t *input(SEXP entries, const char *name)
{
    if (TYPEOF(entries) != STRSXP) { Rf_error("%s: use decimal strings", name);
}
    size_t count = (size_t)XLENGTH(entries);
    int64_t *data = (int64_t *)R_alloc(count == 0 ? 1 : count, sizeof(int64_t));
    for (size_t i = 0; i < count; ++i) { data[i] = parse_integer(STRING_ELT(entries, (R_xlen_t)i), name);
}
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
    if (negative) { buffer[--position] = '-';
}
    return Rf_mkChar(buffer + position);
}

static SEXP integers(const rm_linalgsmall_integer *data, size_t count)
{
    SEXP result = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)count));
    for (size_t i = 0; i < count; ++i) { SET_STRING_ELT(result, (R_xlen_t)i, decimal(data[i]));
}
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
    if (a > SIZE_MAX - b) { Rf_error("work: size does not fit");
}
    return a + b;
}

static size_t checked_mul(size_t a, size_t b)
{
    if (b != 0 && a > SIZE_MAX / b) { Rf_error("work: size does not fit");
}
    return a * b;
}

/* All buffers and results belong to one R call. */
typedef struct {
    int operation;
    rm_linalgsmall_matrix a;
    rm_linalgsmall_input b;
    rm_linalgsmall_buffer work;
    rm_linalgsmall_integers out;
    rm_linalgsmall_rationals ratios;
    rm_linalgsmall_integer scalar;
    size_t pivots;
} call_buffers;

static void arguments(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs, call_buffers *call)
{
    if (TYPEOF(op) != INTSXP || XLENGTH(op) != 1 || INTEGER(op)[0] < 0 || INTEGER(op)[0] > 5) {
        Rf_error("operation: unknown function");
    }
    call->operation = INTEGER(op)[0];
    size_t nr = dimension(rows);
    size_t nc = dimension(columns);
    size_t count = checked_mul(nr, nc);
    if (TYPEOF(entries) != STRSXP || (size_t)XLENGTH(entries) != count) {
        Rf_error("a: wrong length");
    }
    if (call->operation != 4 && call->operation != 5 && nr != nc) {
        Rf_error("a: must be square");
    }
    if (TYPEOF(rhs) != STRSXP || (call->operation == 1 && (size_t)XLENGTH(rhs) != nr)) {
        Rf_error("b: wrong length");
    }
    call->a = (rm_linalgsmall_matrix){input(entries, "a"), count, nr, nc};
    call->b = (rm_linalgsmall_input){input(rhs, "b"), (size_t)XLENGTH(rhs)};
}

static void storage(call_buffers *call)
{
    size_t count = call->a.len;
    size_t nr = call->a.rows;
    size_t units = count;
    size_t length = count;
    switch (call->operation) {
    case 0: case 4:
        length = 1;
        break;
    case 1:
        units = checked_add(checked_mul(nr, checked_add(nr, 1)), nr);
        length = nr;
        break;
    case 2: case 5:
        units = checked_mul(count, 2);
        break;
    case 3:
        units = checked_add(checked_mul(count, 2), checked_add(nr, 1));
        length = checked_add(nr, 1);
        break;
    default:
        Rf_error("operation: unknown function");
    }
    size_t bytes = checked_add(checked_mul(units, 16), 15);
    call->work = (rm_linalgsmall_buffer){(uint8_t *)R_alloc(bytes, 1), bytes};
    if (length > (size_t)R_XLEN_T_MAX) {
        Rf_error("out: size does not fit");
    }
    size_t item_size = call->operation == 5 ? sizeof(rm_linalgsmall_rational) : sizeof(rm_linalgsmall_integer);
    size_t allocated = length == 0 ? 1 : length;
    void *output = R_alloc(allocated, (int)item_size);
    call->out = (rm_linalgsmall_integers){(rm_linalgsmall_integer *)output, length};
    call->ratios = (rm_linalgsmall_rationals){(rm_linalgsmall_rational *)output, length};
}

static void execute(call_buffers *call)
{
    rm_linalgsmall_detail detail = {0, {0}, {0}};
    int32_t status = 0;
    switch (call->operation) {
    case 0:
        status = rm_linalgsmall_determinant(call->a, call->work, &call->scalar, &detail);
        break;
    case 1:
        status = rm_linalgsmall_solve(call->a, call->b, call->work, call->out, &call->scalar, &detail);
        break;
    case 2:
        status = rm_linalgsmall_adjugate(call->a, call->work, call->out, &detail);
        break;
    case 3:
        status = rm_linalgsmall_characteristic_polynomial(call->a, call->work, call->out, &detail);
        break;
    case 4:
        status = rm_linalgsmall_rank(call->a, call->work, &call->pivots, &detail);
        break;
    case 5:
        status = rm_linalgsmall_rref(call->a, call->work, call->ratios, &call->pivots, &detail);
        break;
    default:
        Rf_error("operation: unknown function");
    }
    if (status != 0) {
        Rf_error("%s: %s (status %d)", (char *)detail.argument, (char *)detail.reason, (int)status);
    }
}

static SEXP solution(const call_buffers *call)
{
    SEXP result = PROTECT(Rf_allocVector(VECSXP, 2));
    SEXP names = PROTECT(Rf_allocVector(STRSXP, 2));
    SET_STRING_ELT(names, 0, Rf_mkChar("numerators"));
    SET_STRING_ELT(names, 1, Rf_mkChar("denominator"));
    SET_VECTOR_ELT(result, 0, integers(call->out.data, call->out.len));
    SET_VECTOR_ELT(result, 1, integers(&call->scalar, 1));
    Rf_setAttrib(result, R_NamesSymbol, names);
    UNPROTECT(2);
    return result;
}

static SEXP reduced(const call_buffers *call)
{
    SEXP result = PROTECT(Rf_allocVector(VECSXP, 3));
    SEXP names = PROTECT(Rf_allocVector(STRSXP, 3));
    SET_STRING_ELT(names, 0, Rf_mkChar("rank"));
    SET_STRING_ELT(names, 1, Rf_mkChar("numerators"));
    SET_STRING_ELT(names, 2, Rf_mkChar("denominators"));
    SET_VECTOR_ELT(result, 0, Rf_ScalarInteger((int)call->pivots));
    SEXP numerators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)call->ratios.len));
    SEXP denominators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)call->ratios.len));
    for (size_t i = 0; i < call->ratios.len; ++i) {
        SET_STRING_ELT(numerators, (R_xlen_t)i, decimal(call->ratios.data[i].numerator));
        SET_STRING_ELT(denominators, (R_xlen_t)i, decimal(call->ratios.data[i].denominator));
    }
    SET_VECTOR_ELT(result, 1, numerators);
    SET_VECTOR_ELT(result, 2, denominators);
    Rf_setAttrib(result, R_NamesSymbol, names);
    UNPROTECT(4);
    return result;
}

/* R releases all R_alloc buffers on return or error. */
SEXP rm_compute(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs)
{
    call_buffers call = {0};
    arguments(op, entries, rows, columns, rhs, &call);
    storage(&call);
    execute(&call);
    switch (call.operation) {
    case 0: return integers(&call.scalar, 1);
    case 1: return solution(&call);
    case 2: case 3: return integers(call.out.data, call.out.len);
    case 4: return Rf_ScalarInteger((int)call.pivots);
    case 5: return reduced(&call);
    default: Rf_error("operation: unknown function");
    }
    return R_NilValue;
}

/* The 18 exact matrix functions share one C shape. The index follows this table. */
typedef int32_t (*space_function)(rm_linalgsmall_matrix, rm_linalgsmall_input, rm_linalgsmall_rationals,
                                  int64_t, rm_linalgsmall_rationals, size_t *, rm_linalgsmall_detail *);
static const space_function space_functions[] = {
    rm_python_inverse, rm_python_inverse_with_determinant, rm_python_matrix_power, rm_python_trace,
    rm_python_transpose, rm_python_multiply, rm_python_identity, rm_python_is_symmetric,
    rm_python_is_positive_definite_exact, rm_python_nullspace, rm_python_nullspace_integer,
    rm_python_column_space, rm_python_row_space, rm_python_rank_nullity, rm_python_solve_general,
    rm_python_least_squares_exact, rm_python_residual_exact, rm_python_projection_matrix};
#define SPACE_COUNT 18

static rm_linalgsmall_integer widen(int64_t value)
{
    return (rm_linalgsmall_integer){(uint64_t)value, value < 0 ? -1 : 0};
}

/* Return list(count, numerators, denominators). Fractions are decimal strings. */
SEXP rm_space(SEXP op, SEXP entries, SEXP rows, SEXP columns, SEXP rhs, SEXP xn, SEXP xd, SEXP param, SEXP capacity)
{
    if (TYPEOF(op) != INTSXP || XLENGTH(op) != 1 || INTEGER(op)[0] < 0 || INTEGER(op)[0] >= SPACE_COUNT) {
        Rf_error("operation: unknown function");
    }
    size_t nr = dimension(rows);
    size_t nc = dimension(columns);
    size_t count = checked_mul(nr, nc);
    if (TYPEOF(entries) != STRSXP || (size_t)XLENGTH(entries) != count) { Rf_error("a: wrong length");
}
    if (TYPEOF(rhs) != STRSXP) { Rf_error("b: use decimal strings");
}
    if (TYPEOF(xn) != STRSXP || TYPEOF(xd) != STRSXP || XLENGTH(xn) != XLENGTH(xd)) { Rf_error("x: wrong length");
}
    if (TYPEOF(param) != STRSXP || XLENGTH(param) != 1) { Rf_error("param: use one decimal integer");
}
    size_t room = dimension(capacity);
    if (room > ((size_t)1 << 24)) { Rf_error("out: size does not fit");
}
    rm_linalgsmall_matrix a = {input(entries, "a"), count, nr, nc};
    rm_linalgsmall_input b = {input(rhs, "b"), (size_t)XLENGTH(rhs)};
    size_t given = (size_t)XLENGTH(xn);
    rm_linalgsmall_rational *xs = (rm_linalgsmall_rational *)R_alloc(given == 0 ? 1 : given, sizeof(rm_linalgsmall_rational));
    for (size_t i = 0; i < given; ++i) {
        xs[i] = (rm_linalgsmall_rational){widen(parse_integer(STRING_ELT(xn, (R_xlen_t)i), "x")),
                                          widen(parse_integer(STRING_ELT(xd, (R_xlen_t)i), "x"))};
    }
    rm_linalgsmall_rationals x = {xs, given};
    rm_linalgsmall_rational *items = (rm_linalgsmall_rational *)R_alloc(room == 0 ? 1 : room, sizeof(rm_linalgsmall_rational));
    rm_linalgsmall_rationals out = {items, room};
    size_t counts[2] = {0, 0};
    rm_linalgsmall_detail detail = {0, {0}, {0}};
    int32_t status = space_functions[INTEGER(op)[0]](a, b, x, parse_integer(STRING_ELT(param, 0), "param"), out, counts, &detail);
    if (status != 0) {
        Rf_error("%s: %s (status %d)", (char *)detail.argument, (char *)detail.reason, (int)status);
    }
    if (counts[1] > room) { Rf_error("out: wrong length");
}
    SEXP result = PROTECT(Rf_allocVector(VECSXP, 3));
    SEXP names = PROTECT(Rf_allocVector(STRSXP, 3));
    SET_STRING_ELT(names, 0, Rf_mkChar("count"));
    SET_STRING_ELT(names, 1, Rf_mkChar("numerators"));
    SET_STRING_ELT(names, 2, Rf_mkChar("denominators"));
    SET_VECTOR_ELT(result, 0, Rf_ScalarInteger((int)counts[0]));
    SEXP numerators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)counts[1]));
    SEXP denominators = PROTECT(Rf_allocVector(STRSXP, (R_xlen_t)counts[1]));
    for (size_t i = 0; i < counts[1]; ++i) {
        SET_STRING_ELT(numerators, (R_xlen_t)i, decimal(items[i].numerator));
        SET_STRING_ELT(denominators, (R_xlen_t)i, decimal(items[i].denominator));
    }
    SET_VECTOR_ELT(result, 1, numerators);
    SET_VECTOR_ELT(result, 2, denominators);
    Rf_setAttrib(result, R_NamesSymbol, names);
    UNPROTECT(4);
    return result;
}

static const R_CallMethodDef calls[] = {
    {"rm_compute", (DL_FUNC) (void (*)(void)) &rm_compute, 5},
    {"rm_space", (DL_FUNC) (void (*)(void)) &rm_space, 9},
    {NULL, NULL, 0}
};

void attribute_visible R_init_rmathlinalgsmall(DllInfo *dll)
{
    R_registerRoutines(dll, NULL, calls, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
