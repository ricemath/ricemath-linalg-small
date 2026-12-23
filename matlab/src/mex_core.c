/* MEX gateway over the C library. The table comes from tools/matlab/gen_mex.py. */
#include "ricemath_linalgsmall_mex_table.h"

#include <mex.h>
#include <math.h>
#include <stdint.h>
#include <string.h>

#define RM_ID "ricemath:linalgsmall:"

static const char *const rm_kind_names[] = {"internal", "invalid_input", "length", "overflow",
                                            "null_pointer", "internal"};

static void rm_fail(const char *kind, const char *text)
{
    char id[96];
    (void)snprintf(id, sizeof id, RM_ID "%s", kind);
    mexErrMsgIdAndTxt(id, "%s", text);
}

static size_t rm_find(const char *name)
{
    size_t id = 0;
    for (id = 0; id < RM_MEX_COUNT; id++) {
        if (strcmp(rm_mex_table[id].name, name) == 0) {
            return id;
        }
    }
    rm_fail("invalid_input", "unknown function name");
    return RM_MEX_COUNT;
}

static int64_t *rm_to_int64(const mxArray *array, size_t rows, size_t columns)
{
    const double *src = mxGetPr(array);
    int64_t *dst = (int64_t *)mxCalloc(rows * columns + 1U, sizeof(int64_t));
    for (size_t row = 0; row < rows; row++) {
        for (size_t col = 0; col < columns; col++) {
            const double value = src[col * rows + row];
            if (!(fabs(value) < 9.2e18) || value != floor(value)) {
                rm_fail("invalid_input", "entries must be whole numbers that fit in int64");
            }
            dst[row * columns + col] = (int64_t)value;
        }
    }
    return dst;
}

static mxArray *rm_int_field(mxClassID cls, size_t rows, size_t columns)
{
    return mxCreateNumericMatrix((mwSize)rows, (mwSize)columns, cls, mxREAL);
}

/* Store entry `index` (row order) into the column-major arrays of an integer struct. */
static void rm_store(mxArray *low, mxArray *high, size_t index, size_t rows, size_t columns,
                     rm_linalgsmall_integer value, int row_order)
{
    size_t pos = index;
    if (row_order != 0) {
        pos = (index % columns) * rows + (index / columns);
    }
    ((uint64_t *)mxGetData(low))[pos] = value.low;
    ((int64_t *)mxGetData(high))[pos] = value.high;
}

static mxArray *rm_integers(const rm_linalgsmall_integer *data, size_t rows, size_t columns,
                            int row_order)
{
    const char *fields[] = {"low", "high"};
    mxArray *low = rm_int_field(mxUINT64_CLASS, rows, columns);
    mxArray *high = rm_int_field(mxINT64_CLASS, rows, columns);
    mxArray *out = mxCreateStructMatrix(1, 1, 2, fields);
    for (size_t k = 0; k < rows * columns; k++) {
        rm_store(low, high, k, rows, columns, data[k], row_order);
    }
    mxSetField(out, 0, "low", low);
    mxSetField(out, 0, "high", high);
    return out;
}

static mxArray *rm_rationals(const rm_linalgsmall_rational *data, size_t rows, size_t columns)
{
    const char *fields[] = {"numerator", "denominator"};
    const size_t count = rows * columns;
    rm_linalgsmall_integer *num = (rm_linalgsmall_integer *)mxCalloc(count + 1U, sizeof *num);
    rm_linalgsmall_integer *den = (rm_linalgsmall_integer *)mxCalloc(count + 1U, sizeof *den);
    mxArray *out = mxCreateStructMatrix(1, 1, 2, fields);
    for (size_t k = 0; k < count; k++) {
        num[k] = data[k].numerator;
        den[k] = data[k].denominator;
    }
    mxSetField(out, 0, "numerator", rm_integers(num, rows, columns, 1));
    mxSetField(out, 0, "denominator", rm_integers(den, rows, columns, 1));
    return out;
}

static void rm_check_status(int32_t status, const rm_mex_args *g)
{
    char text[160];
    if (status != 0) {
        const size_t slot = (status > 0 && status < 6) ? (size_t)status : 0U;
        (void)snprintf(text, sizeof text, "%s: %s", (const char *)g->detail.argument,
                       (const char *)g->detail.reason);
        rm_fail(rm_kind_names[slot], text);
    }
}

static size_t rm_eval(const size_t c[3], size_t len, size_t rows)
{
    return c[0] * len + c[1] * rows + c[2];
}

static mxArray *rm_result(const rm_mex_entry *e, rm_mex_args *g, size_t rows, size_t columns)
{
    const char *fields[] = {"result", "out"};
    mxArray *out = mxCreateStructMatrix(1, 1, 2, fields);
    const size_t count = rm_eval(e->out, rows * columns, rows);
    if (e->res_kind == RM_RES_INTEGER) {
        mxSetField(out, 0, "result", rm_integers(&g->res_int, 1, 1, 0));
    } else if (e->res_kind == RM_RES_SIZE) {
        mxSetField(out, 0, "result", mxCreateDoubleScalar((double)g->res_size));
    }
    if (e->out_kind == RM_OUT_INTEGERS) {
        const int matrix = (count == rows * columns) ? 1 : 0;
        mxSetField(out, 0, "out",
                   rm_integers(g->out_int.data, matrix != 0 ? rows : count,
                               matrix != 0 ? columns : 1U, matrix));
    } else if (e->out_kind == RM_OUT_RATIONALS) {
        mxSetField(out, 0, "out", rm_rationals(g->out_rat.data, rows, columns));
    }
    return out;
}

static void rm_prepare(const rm_mex_entry *e, rm_mex_args *g, const mxArray *prhs[], size_t rows,
                       size_t columns)
{
    const size_t len = rows * columns;
    const size_t count = rm_eval(e->out, len, rows);
    memset(g, 0, sizeof *g);
    g->a.data = rm_to_int64(prhs[1], rows, columns);
    g->a.len = len;
    g->a.rows = rows;
    g->a.columns = columns;
    if (e->has_b != 0) {
        g->b.data = rm_to_int64(prhs[2], (size_t)mxGetNumberOfElements(prhs[2]), 1U);
        g->b.len = (size_t)mxGetNumberOfElements(prhs[2]);
    }
    g->work.len = rm_eval(e->work, len, rows);
    if (e->work[1] != 0U && e->work[0] == 0U) {
        g->work.len = e->work[1] * rows * rows + e->work[1] / 2U * rows + e->work[2];
    }
    g->work.data = (uint8_t *)mxCalloc(g->work.len + 1U, 1U);
    g->out_int.len = count;
    g->out_int.data = (rm_linalgsmall_integer *)mxCalloc(count + 1U, sizeof(rm_linalgsmall_integer));
    g->out_rat.len = count;
    g->out_rat.data = (rm_linalgsmall_rational *)mxCalloc(count + 1U, sizeof(rm_linalgsmall_rational));
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    char name[64];
    if (nrhs < 1 || mxIsChar(prhs[0]) == 0) {
        rm_fail("invalid_input", "the first argument is a function name");
    }
    (void)mxGetString(prhs[0], name, sizeof name);
    if (nlhs > 1) {
        rm_fail("invalid_input", "one output only");
    }
    if (strcmp(name, "version") == 0) {
        plhs[0] = mxCreateString(RM_MEX_VERSION);
        return;
    }
    if (strcmp(name, "functions") == 0) {
        plhs[0] = mxCreateCellMatrix(1, RM_MEX_COUNT);
        for (size_t id = 0; id < RM_MEX_COUNT; id++) {
            mxSetCell(plhs[0], (mwIndex)id, mxCreateString(rm_mex_table[id].name));
        }
        return;
    }
    const size_t id = rm_find(name);
    const rm_mex_entry *e = &rm_mex_table[id];
    if (nrhs != 2 + e->has_b || mxIsDouble(prhs[1]) == 0 || mxIsComplex(prhs[1]) != 0 ||
        mxGetNumberOfDimensions(prhs[1]) != 2) {
        rm_fail("invalid_input", "wrong arguments: real matrices are required");
    }
    if (e->has_b != 0 && (mxIsDouble(prhs[2]) == 0 || mxIsComplex(prhs[2]) != 0)) {
        rm_fail("invalid_input", "b must be a real array");
    }
    const size_t rows = (size_t)mxGetM(prhs[1]);
    const size_t columns = (size_t)mxGetN(prhs[1]);
    rm_mex_args g;
    rm_prepare(e, &g, prhs, rows, columns);
    rm_check_status(rm_mex_invoke(id, &g), &g);
    plhs[0] = rm_result(e, &g, rows, columns);
}
