/* Flat call layer between COBOL and the C library of capi/.
 *
 * GnuCOBOL cannot pass a C struct BY VALUE. Six functions of the header take
 * structs by value (matrix, input, buffer, integers, rationals). Each function
 * here takes the pointers and sizes of those structs as separate arguments,
 * builds the structs, and calls the C function of the header. It adds no
 * arithmetic and does not allocate. Write from the header only. */
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "ricemath_linalg_small.h"

int32_t rmc_determinant(const int64_t *data, size_t len, size_t rows, size_t columns, uint8_t *work,
                        size_t work_len, rm_linalgsmall_integer *result, rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_buffer w = {work, work_len};
    return rm_linalgsmall_determinant(a, w, result, detail);
}

int32_t rmc_solve(const int64_t *data, size_t len, size_t rows, size_t columns, const int64_t *b_data,
                  size_t b_len, uint8_t *work, size_t work_len, rm_linalgsmall_integer *out,
                  size_t out_len, rm_linalgsmall_integer *result, rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_input b = {b_data, b_len};
    rm_linalgsmall_buffer w = {work, work_len};
    rm_linalgsmall_integers o = {out, out_len};
    return rm_linalgsmall_solve(a, b, w, o, result, detail);
}

int32_t rmc_adjugate(const int64_t *data, size_t len, size_t rows, size_t columns, uint8_t *work,
                     size_t work_len, rm_linalgsmall_integer *out, size_t out_len,
                     rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_buffer w = {work, work_len};
    rm_linalgsmall_integers o = {out, out_len};
    return rm_linalgsmall_adjugate(a, w, o, detail);
}

int32_t rmc_rank(const int64_t *data, size_t len, size_t rows, size_t columns, uint8_t *work,
                 size_t work_len, size_t *result, rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_buffer w = {work, work_len};
    return rm_linalgsmall_rank(a, w, result, detail);
}

int32_t rmc_rref(const int64_t *data, size_t len, size_t rows, size_t columns, uint8_t *work,
                 size_t work_len, rm_linalgsmall_rational *out, size_t out_len, size_t *result,
                 rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_buffer w = {work, work_len};
    rm_linalgsmall_rationals o = {out, out_len};
    return rm_linalgsmall_rref(a, w, o, result, detail);
}

int32_t rmc_characteristic_polynomial(const int64_t *data, size_t len, size_t rows, size_t columns,
                                      uint8_t *work, size_t work_len, rm_linalgsmall_integer *out,
                                      size_t out_len, rm_linalgsmall_detail *detail)
{
    rm_linalgsmall_matrix a = {data, len, rows, columns};
    rm_linalgsmall_buffer w = {work, work_len};
    rm_linalgsmall_integers o = {out, out_len};
    return rm_linalgsmall_characteristic_polynomial(a, w, o, detail);
}

/* The 18 exact-matrix functions share one shape in the header: a, b, x, param, out, counts, detail.
 * Each flat function below takes the pointers and sizes of the three structs as separate arguments.
 * counts points to two size_t values. detail may be a null pointer. No arithmetic is done here. */
#define RMC_SPACES(NAME)                                                                            \
    int32_t rmc_##NAME(const int64_t *data, size_t len, size_t rows, size_t columns,                \
                       const int64_t *b_data, size_t b_len, rm_linalgsmall_rational *x_data,        \
                       size_t x_len, int64_t param, rm_linalgsmall_rational *out, size_t out_len,   \
                       size_t *counts, rm_linalgsmall_detail *detail)                               \
    {                                                                                               \
        rm_linalgsmall_matrix a = {data, len, rows, columns};                                       \
        rm_linalgsmall_input b = {b_data, b_len};                                                   \
        rm_linalgsmall_rationals x = {x_data, x_len};                                               \
        rm_linalgsmall_rationals o = {out, out_len};                                                \
        return rm_python_##NAME(a, b, x, param, o, counts, detail);                                 \
    }

RMC_SPACES(column_space)
RMC_SPACES(identity)
RMC_SPACES(inverse)
RMC_SPACES(inverse_with_determinant)
RMC_SPACES(is_positive_definite_exact)
RMC_SPACES(is_symmetric)
RMC_SPACES(least_squares_exact)
RMC_SPACES(matrix_power)
RMC_SPACES(multiply)
RMC_SPACES(nullspace)
RMC_SPACES(nullspace_integer)
RMC_SPACES(projection_matrix)
RMC_SPACES(rank_nullity)
RMC_SPACES(residual_exact)
RMC_SPACES(row_space)
RMC_SPACES(solve_general)
RMC_SPACES(trace)
RMC_SPACES(transpose)

#undef RMC_SPACES

/* Help for programs that cannot do 128-bit arithmetic. */

/* Write the decimal text of a 128-bit integer into text[0..capacity), padded with spaces.
 * Return 0, or 1 when the text does not fit. */
int32_t rmc_integer_text(const rm_linalgsmall_integer *value, char *text, size_t capacity)
{
    char digits[48];
    size_t used = 0;
    unsigned __int128 magnitude = ((unsigned __int128)(uint64_t)value->high << 64) | value->low;
    int negative = value->high < 0;
    if (negative) {
        magnitude = ~magnitude + 1;
    }
    do {
        digits[used++] = (char)('0' + (int)(magnitude % 10));
        magnitude /= 10;
    } while (magnitude != 0);
    if (used + (negative ? 1U : 0U) > capacity) {
        return 1;
    }
    memset(text, ' ', capacity);
    size_t at = 0;
    if (negative) {
        text[at++] = '-';
    }
    while (used > 0) {
        text[at++] = digits[--used];
    }
    return 0;
}

/* Read a signed 64-bit integer from text[0..length). Return 0, or 1 when the text is not a number. */
int32_t rmc_parse_i64(const char *text, size_t length, int64_t *out)
{
    char copy[32];
    char *end = NULL;
    if (length == 0 || length >= sizeof copy) {
        return 1;
    }
    memcpy(copy, text, length);
    copy[length] = '\0';
    long long parsed = strtoll(copy, &end, 10);
    if (end == copy || *end != '\0') {
        return 1;
    }
    *out = (int64_t)parsed;
    return 0;
}

/* Write a fraction as decimal text, "n" or "n/d", into text[0..capacity), padded with spaces.
 * Return 0, or 1 when the text does not fit. */
int32_t rmc_rational_text(const rm_linalgsmall_rational *value, char *text, size_t capacity)
{
    char top[48];
    char bottom[48];
    if (rmc_integer_text(&value->numerator, top, sizeof top - 1) != 0 ||
        rmc_integer_text(&value->denominator, bottom, sizeof bottom - 1) != 0) {
        return 1;
    }
    top[sizeof top - 1] = '\0';
    bottom[sizeof bottom - 1] = '\0';
    for (size_t k = strlen(top); k > 0 && top[k - 1] == ' '; k--) {
        top[k - 1] = '\0';
    }
    for (size_t k = strlen(bottom); k > 0 && bottom[k - 1] == ' '; k--) {
        bottom[k - 1] = '\0';
    }
    const int whole = strcmp(bottom, "1") == 0;
    if (strlen(top) + (whole ? 0U : strlen(bottom) + 1U) > capacity) {
        return 1;
    }
    memset(text, ' ', capacity);
    memcpy(text, top, strlen(top));
    if (!whole) {
        text[strlen(top)] = '/';
        memcpy(text + strlen(top) + 1U, bottom, strlen(bottom));
    }
    return 0;
}
