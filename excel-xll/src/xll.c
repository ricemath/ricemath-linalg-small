/* Excel add-in (XLL) over the static library of capi/. 64-bit Windows only.
 * Results are written to a thread-local XLOPER12 and never carry xlbitDLLFree. */
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

#include "ricemath_linalg_small.h"
#include "xll_abi.h"

#define XLL_CATEGORY "ricemath linalgsmall"
#define XLL_STR_UNITS 256U
#define XLL_MAX_ENTRIES (1U << 24)
#define XLL_MAX_WORK (1U << 28)
#define XLL_MAX_INT 9007199254740992.0
#define XLL_MAX_DIM 4294967295.0
#define XLL_MAX_REG_ARGS 16U
#define XLL_MAX_OUT 4096U

static _Thread_local XLOPER12 g_result;
static _Thread_local XLOPER12 g_cells[XLL_MAX_OUT];

/* ---- Excel12v ---- */

static Excel12vProc excel12v_proc(void)
{
    union {
        FARPROC found;
        Excel12vProc proc;
    } entry = {NULL};
    HMODULE host = GetModuleHandleW(NULL);
    if (host != NULL) {
        entry.found = GetProcAddress(host, "MdCallBack12");
    }
    return entry.proc;
}

static int excel12v(int function, XLOPER12 *result, int count, XLOPER12 **opers)
{
    Excel12vProc proc = excel12v_proc();
    if (proc == NULL) {
        return xlretFailed;
    }
    return proc(function, count, opers, result);
}

/* ---- results ---- */

static XLOPER12 *fail(int32_t code)
{
    g_result.val.err = code;
    g_result.xltype = xltypeErr;
    return &g_result;
}

static XLOPER12 *succeed(double value)
{
    g_result.val.num = value;
    g_result.xltype = xltypeNum;
    return &g_result;
}

/* Status 1 (invalid input) and 3 (overflow) give no value: #NUM!. Others: #VALUE!. */
static XLOPER12 *fail_status(int32_t status)
{
    return fail((status == 1 || status == 3) ? xlerrNum : xlerrValue);
}

/* ---- arguments ---- */

typedef struct {
    int64_t *data;
    size_t len;
} cells;

static int dimension(double value, size_t *out)
{
    if (!(value >= 0.0 && value <= XLL_MAX_DIM) || value != floor(value)) {
        return 0;
    }
    *out = (size_t)value;
    return 1;
}

/* Read the entries of a Multi (or one number) row by row. Returns an error code or -1. */
static int32_t read_cells(const XLOPER12 *arg, cells *out)
{
    const XLOPER12 *items = arg;
    size_t count = 1;
    if ((arg->xltype & 0x0fffU) == xltypeMulti) {
        items = arg->val.array.lparray;
        if (arg->val.array.rows < 0 || arg->val.array.columns < 0) {
            return xlerrValue;
        }
        count = (size_t)arg->val.array.rows * (size_t)arg->val.array.columns;
    } else if ((arg->xltype & 0x0fffU) != xltypeNum) {
        return xlerrValue;
    }
    if (count > XLL_MAX_ENTRIES || (count > 0 && items == NULL)) {
        return xlerrNum;
    }
    out->data = malloc((count == 0 ? 1 : count) * sizeof(int64_t));
    if (out->data == NULL) {
        return xlerrValue;
    }
    out->len = count;
    for (size_t i = 0; i < count; i++) {
        const double value = items[i].val.num;
        if ((items[i].xltype & 0x0fffU) != xltypeNum) {
            return xlerrValue;
        }
        if (!(fabs(value) <= XLL_MAX_INT) || value != floor(value)) {
            return xlerrNum;
        }
        out->data[i] = (int64_t)value;
    }
    return -1;
}

/* Scratch bytes: a whole number of at most XLL_MAX_WORK. Returns an error code or -1. */
static int32_t alloc_work(double bytes, rm_linalgsmall_buffer *work)
{
    size_t size = 0;
    if (!dimension(bytes, &size) || size > XLL_MAX_WORK) {
        return xlerrNum;
    }
    work->len = size;
    work->data = (size == 0) ? NULL : malloc(size);
    return (size != 0 && work->data == NULL) ? xlerrValue : -1;
}

/* Whether a library integer is a whole number that a cell holds exactly. */
static int integer_to_double(rm_linalgsmall_integer value, double *out)
{
    int64_t narrow = 0;
    if (value.high == 0 && value.low <= (uint64_t)INT64_MAX) {
        narrow = (int64_t)value.low;
    } else if (value.high == -1 && value.low > (uint64_t)INT64_MAX) {
        narrow = (int64_t)(value.low - INT64_MAX - 1U) + INT64_MIN;
    } else {
        return 0;
    }
    if (narrow > (int64_t)XLL_MAX_INT || narrow < -(int64_t)XLL_MAX_INT) {
        return 0;
    }
    *out = (double)narrow;
    return 1;
}

/* ---- one helper for each shape ---- */

typedef int32_t (*integer_fn)(rm_linalgsmall_matrix, rm_linalgsmall_buffer,
                              rm_linalgsmall_integer *, rm_linalgsmall_detail *);
typedef int32_t (*count_fn)(rm_linalgsmall_matrix, rm_linalgsmall_buffer, size_t *,
                            rm_linalgsmall_detail *);

static XLOPER12 *shape_square_integer(integer_fn function, const XLOPER12 *a, double n, double work)
{
    cells entries = {NULL, 0};
    rm_linalgsmall_buffer scratch = {NULL, 0};
    rm_linalgsmall_integer value = {0, 0};
    rm_linalgsmall_detail detail;
    size_t size = 0;
    double result = 0.0;
    int32_t code = read_cells(a, &entries);
    XLOPER12 *answer = NULL;
    if (code < 0) {
        code = dimension(n, &size) ? alloc_work(work, &scratch) : xlerrNum;
    }
    if (code >= 0) {
        answer = fail(code);
    } else {
        const rm_linalgsmall_matrix matrix = {entries.data, entries.len, size, size};
        const int32_t status = function(matrix, scratch, &value, &detail);
        if (status != 0) {
            answer = fail_status(status);
        } else {
            answer = integer_to_double(value, &result) ? succeed(result) : fail(xlerrNum);
        }
    }
    free(entries.data);
    free(scratch.data);
    return answer;
}

static XLOPER12 *shape_rect_count(count_fn function, const XLOPER12 *a, double rows,
                                  double columns, double work)
{
    cells entries = {NULL, 0};
    rm_linalgsmall_buffer scratch = {NULL, 0};
    rm_linalgsmall_detail detail;
    size_t row_count = 0;
    size_t column_count = 0;
    size_t value = 0;
    int32_t code = read_cells(a, &entries);
    XLOPER12 *answer = NULL;
    if (code < 0) {
        code = (dimension(rows, &row_count) && dimension(columns, &column_count))
                   ? alloc_work(work, &scratch)
                   : xlerrNum;
    }
    if (code >= 0) {
        answer = fail(code);
    } else {
        const rm_linalgsmall_matrix matrix = {entries.data, entries.len, row_count, column_count};
        const int32_t status = function(matrix, scratch, &value, &detail);
        answer = (status != 0) ? fail_status(status) : succeed((double)value);
    }
    free(entries.data);
    free(scratch.data);
    return answer;
}

/* ---- struct results: a one-row Multi in thread-local cells ---- */

static void put_cell(size_t index, double value)
{
    memset(&g_cells[index], 0, sizeof g_cells[index]);
    g_cells[index].val.num = value;
    g_cells[index].xltype = xltypeNum;
}

/* Put a library integer in a cell. Returns 0 when a cell cannot hold it exactly. */
static int put_integer(size_t index, rm_linalgsmall_integer value)
{
    double number = 0.0;
    if (!integer_to_double(value, &number)) {
        return 0;
    }
    put_cell(index, number);
    return 1;
}

static XLOPER12 *finish_row(size_t count)
{
    memset(&g_result, 0, sizeof g_result);
    g_result.val.array.lparray = g_cells;
    g_result.val.array.rows = 1;
    g_result.val.array.columns = (int32_t)count;
    g_result.xltype = xltypeMulti;
    return &g_result;
}

typedef int32_t (*integers_fn)(rm_linalgsmall_matrix, rm_linalgsmall_buffer,
                               rm_linalgsmall_integers, rm_linalgsmall_detail *);
typedef int32_t (*solve_fn)(rm_linalgsmall_matrix, rm_linalgsmall_input, rm_linalgsmall_buffer,
                            rm_linalgsmall_integers, rm_linalgsmall_integer *,
                            rm_linalgsmall_detail *);
typedef int32_t (*rref_fn)(rm_linalgsmall_matrix, rm_linalgsmall_buffer,
                           rm_linalgsmall_rationals, size_t *, rm_linalgsmall_detail *);

typedef struct {
    cells entries;
    cells right;
    rm_linalgsmall_buffer scratch;
    void *out;
    size_t out_len;
    size_t rows;
    size_t columns;
} job;

static void job_free(job *work_job)
{
    free(work_job->entries.data);
    free(work_job->right.data);
    free(work_job->scratch.data);
    free(work_job->out);
}

/* Read the arguments that all struct UDFs share and the output room.
 * Returns an error code or -1. */
static int32_t job_prepare(job *work_job, const XLOPER12 *a, double rows, double columns,
                           double work, size_t out_len, size_t element)
{
    int32_t code = read_cells(a, &work_job->entries);
    if (code >= 0) {
        return code;
    }
    if (!dimension(rows, &work_job->rows) || !dimension(columns, &work_job->columns)) {
        return xlerrNum;
    }
    code = alloc_work(work, &work_job->scratch);
    if (code >= 0) {
        return code;
    }
    if (out_len >= XLL_MAX_OUT / 2U) {
        return xlerrNum;
    }
    work_job->out_len = out_len;
    work_job->out = malloc((out_len + 1U) * element);
    return (work_job->out == NULL) ? xlerrValue : -1;
}

static rm_linalgsmall_matrix job_matrix(const job *work_job)
{
    const rm_linalgsmall_matrix matrix = {work_job->entries.data, work_job->entries.len,
                                          work_job->rows, work_job->columns};
    return matrix;
}

/* Put count library integers in the cells; the result is a row, or #NUM!. */
static XLOPER12 *emit_integers(const rm_linalgsmall_integer *items, size_t count)
{
    size_t done = 0;
    while (done < count && put_integer(done, items[done])) {
        done++;
    }
    return (done == count) ? finish_row(count) : fail(xlerrNum);
}

/* Output entries of a square matrix: n + 1 for the polynomial, n * n for the adjugate. */
static XLOPER12 *shape_square_integers(integers_fn function, const XLOPER12 *a, double n,
                                       double work, int is_adjugate)
{
    job state = {{NULL, 0}, {NULL, 0}, {NULL, 0}, NULL, 0, 0, 0};
    size_t size = 0;
    XLOPER12 *answer = NULL;
    const int32_t code =
        dimension(n, &size)
            ? job_prepare(&state, a, n, n, work, is_adjugate ? size * size : size + 1U,
                          sizeof(rm_linalgsmall_integer))
            : xlerrNum;
    if (code >= 0) {
        answer = fail(code);
    } else {
        rm_linalgsmall_detail detail;
        const rm_linalgsmall_integers out = {state.out, state.out_len};
        const int32_t status = function(job_matrix(&state), state.scratch, out, &detail);
        answer = (status != 0) ? fail_status(status) : emit_integers(out.data, out.len);
    }
    job_free(&state);
    return answer;
}

static XLOPER12 *shape_solve(solve_fn function, const XLOPER12 *a, double n, const XLOPER12 *b,
                             double work)
{
    job state = {{NULL, 0}, {NULL, 0}, {NULL, 0}, NULL, 0, 0, 0};
    size_t size = 0;
    XLOPER12 *answer = NULL;
    int32_t code = dimension(n, &size) ? job_prepare(&state, a, n, n, work, size, sizeof(rm_linalgsmall_integer))
                                       : xlerrNum;
    if (code < 0) {
        code = read_cells(b, &state.right);
    }
    if (code >= 0) {
        answer = fail(code);
    } else {
        rm_linalgsmall_detail detail;
        rm_linalgsmall_integer denominator = {0, 0};
        rm_linalgsmall_integer *items = state.out;
        const rm_linalgsmall_integers out = {items, state.out_len};
        const rm_linalgsmall_input input = {state.right.data, state.right.len};
        const int32_t status =
            function(job_matrix(&state), input, state.scratch, out, &denominator, &detail);
        if (status == 0) {
            items[state.out_len] = denominator;
        }
        answer = (status != 0) ? fail_status(status) : emit_integers(items, state.out_len + 1U);
    }
    job_free(&state);
    return answer;
}

static XLOPER12 *emit_rref(size_t rank, const rm_linalgsmall_rationals *out)
{
    int good = 1;
    put_cell(0, (double)rank);
    for (size_t i = 0; i < out->len && good; i++) {
        good = put_integer(1U + 2U * i, out->data[i].numerator) &&
               put_integer(2U + 2U * i, out->data[i].denominator);
    }
    return good ? finish_row(1U + 2U * out->len) : fail(xlerrNum);
}

/* The result is the rank, then the numerator and the denominator of each entry. */
static XLOPER12 *shape_rref(rref_fn function, const XLOPER12 *a, double rows, double columns,
                            double work)
{
    job state = {{NULL, 0}, {NULL, 0}, {NULL, 0}, NULL, 0, 0, 0};
    size_t row_count = 0;
    size_t column_count = 0;
    XLOPER12 *answer = NULL;
    const int32_t code = (dimension(rows, &row_count) && dimension(columns, &column_count))
                             ? job_prepare(&state, a, rows, columns, work, row_count * column_count,
                                           sizeof(rm_linalgsmall_rational))
                             : xlerrNum;
    if (code >= 0) {
        answer = fail(code);
    } else {
        rm_linalgsmall_detail detail;
        size_t rank = 0;
        const rm_linalgsmall_rationals out = {state.out, state.out_len};
        const int32_t status = function(job_matrix(&state), state.scratch, out, &rank, &detail);
        answer = (status != 0) ? fail_status(status) : emit_rref(rank, &out);
    }
    job_free(&state);
    return answer;
}

/* ---- the 18 exact-matrix functions: rm_python_<name> ---- */

typedef int32_t (*space_fn)(rm_linalgsmall_matrix, rm_linalgsmall_input, rm_linalgsmall_rationals,
                            int64_t, rm_linalgsmall_rationals, size_t *, rm_linalgsmall_detail *);

static rm_linalgsmall_integer wide(int64_t value)
{
    rm_linalgsmall_integer out;
    out.low = (uint64_t)value;
    out.high = value < 0 ? -1 : 0;
    return out;
}

/* Number of columns of a range: 1 for a number. */
static int64_t range_columns(const XLOPER12 *arg)
{
    return ((arg->xltype & 0x0fffU) == xltypeMulti) ? (int64_t)arg->val.array.columns : 1;
}

/* Put the count, then the numerator and the denominator of each fraction, in one row. */
static XLOPER12 *emit_fractions(size_t primary, const rm_linalgsmall_rational *items, size_t count)
{
    int good = 1;
    put_cell(0, (double)primary);
    for (size_t i = 0; i < count && good; i++) {
        good = put_integer(1U + 2U * i, items[i].numerator) &&
               put_integer(2U + 2U * i, items[i].denominator);
    }
    return good ? finish_row(1U + 2U * count) : fail(xlerrNum);
}

/* The room for the output: as in the MATLAB binding, from the sizes of the inputs. */
static size_t space_room(size_t entries, size_t rows, size_t columns, int64_t param, int64_t b_columns)
{
    size_t room = entries + rows * rows + columns * columns + rows + columns + 2U;
    if (b_columns > 0) {
        room += rows * (size_t)b_columns;
    }
    if (param > 0 && param < 1000) {
        room += (size_t)param * (size_t)param;
    }
    return room;
}

/* Read optional ranges in order. Keep the first input error. */
static int32_t read_space_cells(const XLOPER12 *a, const XLOPER12 *b, const XLOPER12 *x,
                                cells *entries, cells *right, cells *trial)
{
    int32_t code = (a == NULL) ? -1 : read_cells(a, entries);
    if (code < 0 && b != NULL) {
        code = read_cells(b, right);
    }
    if (code < 0 && x != NULL) {
        code = read_cells(x, trial);
    }
    return code;
}

static int32_t space_dimensions(double rows, double columns, double scalar,
                                 size_t *row_count, size_t *column_count)
{
    if (!(dimension(rows, row_count) && dimension(columns, column_count))) {
        return xlerrNum;
    }
    return (fabs(scalar) < XLL_MAX_INT && scalar == floor(scalar)) ? -1 : xlerrNum;
}

static int64_t space_parameter(const XLOPER12 *b, int64_t param, int is_multiply)
{
    if (is_multiply) {
        return range_columns(b);
    }
    return (b != NULL) ? 0 : param;
}

/* a, b and x can be NULL. The scalar is the power or the size. */
static XLOPER12 *shape_space(space_fn function, const XLOPER12 *a, double rows, double columns,
                             const XLOPER12 *b, const XLOPER12 *x, double scalar, int is_multiply)
{
    cells entries = {NULL, 0};
    cells right = {NULL, 0};
    cells trial = {NULL, 0};
    size_t row_count = 0;
    size_t column_count = 0;
    int64_t param = 0;
    rm_linalgsmall_rational *given = NULL;
    rm_linalgsmall_rational *items = NULL;
    size_t room = 0;
    size_t counts[2] = {0, 0};
    int32_t code = -1;
    XLOPER12 *answer = NULL;
    code = read_space_cells(a, NULL, NULL, &entries, &right, &trial);
    if (code < 0) {
        code = space_dimensions(rows, columns, scalar, &row_count, &column_count);
    }
    if (code < 0) {
        code = read_space_cells(NULL, b, x, &entries, &right, &trial);
    }
    if (code < 0 && trial.len % 2U != 0U) {
        code = xlerrValue;
    }
    if (code < 0) {
        param = (int64_t)scalar;
        room = space_room(entries.len, row_count, column_count, param,
                          is_multiply ? range_columns(b) : 0);
        if (room >= XLL_MAX_OUT / 2U) {
            code = xlerrNum;
        }
    }
    if (code < 0) {
        items = calloc(room + 1U, sizeof(rm_linalgsmall_rational));
        given = calloc(trial.len / 2U + 1U, sizeof(rm_linalgsmall_rational));
        code = (items == NULL || given == NULL) ? xlerrValue : -1;
    }
    if (code >= 0) {
        answer = fail(code);
    } else {
        rm_linalgsmall_detail detail;
        const rm_linalgsmall_matrix matrix = {entries.data, entries.len, row_count, column_count};
        const rm_linalgsmall_input input = {right.data, right.len};
        const size_t parts = trial.len / 2U;
        for (size_t i = 0; i < parts; i++) {
            given[i].numerator = wide(trial.data[i]);
            given[i].denominator = wide(trial.data[parts + i]);
        }
        const rm_linalgsmall_rationals known = {given, parts};
        const rm_linalgsmall_rationals out = {items, room};
        param = space_parameter(b, param, is_multiply);
        const int32_t status = function(matrix, input, known, param, out, counts, &detail);
        answer = (status != 0) ? fail_status(status) : emit_fractions(counts[0], items, counts[1]);
    }
    free(entries.data);
    free(right.data);
    free(trial.data);
    free(items);
    free(given);
    return answer;
}

/* ---- exports and registration rows, from udf_list.h ---- */

typedef XLOPER12 *xll_result;

#define RM_DECL_SQUARE_INTEGER(fn) xll_result xll_##fn(const XLOPER12 *a, double n, double work)
#define RM_BODY_SQUARE_INTEGER(fn) return shape_square_integer(rm_linalgsmall_##fn, a, n, work)
#define RM_DECL_RECT_COUNT(fn) xll_result xll_##fn(const XLOPER12 *a, double rows, double columns, double work)
#define RM_BODY_RECT_COUNT(fn) \
    return shape_rect_count(rm_linalgsmall_##fn, a, rows, columns, work)

#define RM_DECL_SQUARE_POLYNOMIAL RM_DECL_SQUARE_INTEGER
#define RM_BODY_SQUARE_POLYNOMIAL(fn) \
    return shape_square_integers(rm_linalgsmall_##fn, a, n, work, 0)
#define RM_DECL_SQUARE_ADJUGATE RM_DECL_SQUARE_INTEGER
#define RM_BODY_SQUARE_ADJUGATE(fn) \
    return shape_square_integers(rm_linalgsmall_##fn, a, n, work, 1)
#define RM_DECL_RECT_RREF RM_DECL_RECT_COUNT
#define RM_BODY_RECT_RREF(fn) return shape_rref(rm_linalgsmall_##fn, a, rows, columns, work)
#define RM_DECL_SOLVE_SYSTEM(fn) \
    xll_result xll_##fn(const XLOPER12 *a, double n, const XLOPER12 *b, double work)
#define RM_BODY_SOLVE_SYSTEM(fn) return shape_solve(rm_linalgsmall_##fn, a, n, b, work)

#define RM_DECL_SPACE_A(fn) xll_result xll_##fn(const XLOPER12 *a, double rows, double columns)
#define RM_BODY_SPACE_A(fn) \
    return shape_space(rm_python_##fn, a, rows, columns, NULL, NULL, 0.0, 0)
#define RM_DECL_SPACE_POWER(fn) \
    xll_result xll_##fn(const XLOPER12 *a, double rows, double columns, double p)
#define RM_BODY_SPACE_POWER(fn) return shape_space(rm_python_##fn, a, rows, columns, NULL, NULL, p, 0)
#define RM_DECL_SPACE_SIZE(fn) xll_result xll_##fn(double n)
#define RM_BODY_SPACE_SIZE(fn) return shape_space(rm_python_##fn, NULL, 0.0, 0.0, NULL, NULL, n, 0)
#define RM_DECL_SPACE_AB(fn) \
    xll_result xll_##fn(const XLOPER12 *a, double rows, double columns, const XLOPER12 *b)
#define RM_BODY_SPACE_AB(fn) \
    return shape_space(rm_python_##fn, a, rows, columns, b, NULL, 0.0, strcmp(#fn, "multiply") == 0)
#define RM_DECL_SPACE_AX(fn) \
    xll_result xll_##fn(const XLOPER12 *a, double rows, double columns, const XLOPER12 *b, const XLOPER12 *x)
#define RM_BODY_SPACE_AX(fn) return shape_space(rm_python_##fn, a, rows, columns, b, x, 0.0, 0)

#define RM_UDF(fn, id, shape, help) __declspec(dllexport) RM_DECL_##shape(fn);
#include "udf_list.h"
#undef RM_UDF

#define RM_UDF(fn, id, shape, help) \
    RM_DECL_##shape(fn)             \
    {                               \
        RM_BODY_##shape(fn);        \
    }
#include "udf_list.h"
#undef RM_UDF

typedef struct {
    const char *procedure;
    const char *type_text;
    const char *name;
    const char *arguments;
    const char *help;
    const char *const *argument_help;
    size_t argument_help_count;
} udf_row;

#define RM_UDF(fn, id, shape, help)                                                       \
    static const char *const arghelp_##fn[] = {RM_ARGHELP_##shape};
#include "udf_list.h"
#undef RM_UDF

#define RM_UDF(fn, id, shape, help)                                                       \
    {"xll_" #fn,                                                                          \
     RM_TYPE_##shape,                                                                     \
     "LINALGSMALL." id,                                                                   \
     RM_ARGS_##shape,                                                                     \
     help,                                                                                \
     arghelp_##fn,                                                                        \
     sizeof arghelp_##fn / sizeof arghelp_##fn[0]},
static const udf_row g_rows[] = {
#include "udf_list.h"
};
#undef RM_UDF

/* Write text as a length-prefixed string of 16-bit units (ASCII only, cut to the room). */
static void make_text(XLOPER12 *oper, XCHAR *room, const char *text)
{
    const size_t length = strnlen(text, XLL_STR_UNITS - 2U);
    for (size_t i = 0; i < length; i++) {
        room[i + 1U] = (XCHAR)(unsigned char)text[i];
    }
    room[0] = (XCHAR)length;
    memset(oper, 0, sizeof *oper);
    oper->val.str = room;
    oper->xltype = xltypeStr;
}

static void make_number(XLOPER12 *oper, double value)
{
    memset(oper, 0, sizeof *oper);
    oper->val.num = value;
    oper->xltype = xltypeNum;
}

static void make_missing(XLOPER12 *oper)
{
    memset(oper, 0, sizeof *oper);
    oper->xltype = xltypeMissing;
}

/* Give a value that the host allocated back to the host. */
static void release(XLOPER12 *oper)
{
    XLOPER12 *arguments[1] = {oper};
    XLOPER12 ignored;
    memset(&ignored, 0, sizeof ignored);
    (void)excel12v(xlFree, &ignored, 1, arguments);
}

static int register_row(const XLOPER12 *module, const udf_row *row)
{
    static _Thread_local XCHAR rooms[XLL_MAX_REG_ARGS][XLL_STR_UNITS];
    XLOPER12 opers[XLL_MAX_REG_ARGS];
    XLOPER12 *pointers[XLL_MAX_REG_ARGS];
    XLOPER12 answer;
    const size_t fixed = 10;
    size_t count = fixed + row->argument_help_count;
    if (count > XLL_MAX_REG_ARGS) {
        return 0;
    }
    opers[0] = *module;
    make_text(&opers[1], rooms[1], row->procedure);
    make_text(&opers[2], rooms[2], row->type_text);
    make_text(&opers[3], rooms[3], row->name);
    make_text(&opers[4], rooms[4], row->arguments);
    make_number(&opers[5], 1.0);
    make_text(&opers[6], rooms[6], XLL_CATEGORY);
    make_missing(&opers[7]);
    make_missing(&opers[8]);
    make_text(&opers[9], rooms[9], row->help);
    for (size_t i = 0; i < row->argument_help_count; i++) {
        make_text(&opers[fixed + i], rooms[fixed + i], row->argument_help[i]);
    }
    for (size_t i = 0; i < count; i++) {
        pointers[i] = &opers[i];
    }
    memset(&answer, 0, sizeof answer);
    const int code = excel12v(xlfRegister, &answer, (int)count, pointers);
    release(&answer);
    return code == xlretSuccess;
}

__declspec(dllexport) int __stdcall xlAutoOpen(void);
__declspec(dllexport) int __stdcall xlAutoClose(void);
__declspec(dllexport) XLOPER12 *__stdcall xlAddInManagerInfo12(const XLOPER12 *action);

__declspec(dllexport) int __stdcall xlAutoOpen(void)
{
    XLOPER12 module;
    memset(&module, 0, sizeof module);
    if (excel12v_proc() == NULL || excel12v(xlGetName, &module, 0, NULL) != xlretSuccess) {
        return 0;
    }
    int ok = 1;
    for (size_t i = 0; i < sizeof g_rows / sizeof g_rows[0]; i++) {
        ok = register_row(&module, &g_rows[i]) && ok;
    }
    release(&module);
    return ok;
}

__declspec(dllexport) int __stdcall xlAutoClose(void)
{
    return 1;
}

__declspec(dllexport) XLOPER12 *__stdcall xlAddInManagerInfo12(const XLOPER12 *action)
{
    static _Thread_local XCHAR name[XLL_STR_UNITS];
    static _Thread_local XLOPER12 info;
    if (action != NULL && action->xltype == xltypeNum && action->val.num == 1.0) {
        make_text(&info, name, "ricemath linalgsmall");
        return &info;
    }
    return fail(xlerrValue);
}
