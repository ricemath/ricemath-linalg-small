/* Console harness for the XLL. It plays the Excel host: it exports MdCallBack12, loads the
 * XLL, calls xlAutoOpen and then each UDF. Usage: harness <xll> <results.tsv> <fixtures dir>. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

#include "ricemath_linalg_small.h"
#include "xll_abi.h"

#define MAX_CALLS 64U
#define NAME_SIZE 128U

typedef struct {
    char procedure[NAME_SIZE + 8U];
    char type_text[NAME_SIZE];
    char name[NAME_SIZE];
    int count;
} recorded;

static recorded g_calls[MAX_CALLS];
static size_t g_call_count;
static int g_failures;
static int g_checks;

static void check(int condition, const char *what)
{
    g_checks++;
    if (!condition) {
        g_failures++;
        (void)printf("FAIL: %s\n", what);
    }
}

static void narrow(const XLOPER12 *oper, char *out)
{
    out[0] = '\0';
    if ((oper->xltype & 0x0fffU) == xltypeStr && oper->val.str != NULL) {
        size_t length = (size_t)oper->val.str[0];
        if (length > NAME_SIZE - 1U) {
            length = NAME_SIZE - 1U;
        }
        for (size_t i = 0; i < length; i++) {
            out[i] = (char)oper->val.str[i + 1U];
        }
        out[length] = '\0';
    }
}

static XCHAR g_module_name[16] = {11, 'h', 'a', 'r', 'n', 'e', 's', 's', '.', 'e', 'x', 'e'};

__declspec(dllexport) int __stdcall MdCallBack12(int function, int count, XLOPER12 **opers,
                                                 XLOPER12 *result);

/* The host entry point of the Excel C API (Excel12v). */
__declspec(dllexport) int __stdcall MdCallBack12(int function, int count, XLOPER12 **opers,
                                                 XLOPER12 *result)
{
    if (function == xlGetName && result != NULL) {
        memset(result, 0, sizeof *result);
        result->val.str = g_module_name;
        result->xltype = xltypeStr;
        return xlretSuccess;
    }
    if (function == xlFree) {
        return xlretSuccess;
    }
    if (function == xlCoerce && count >= 1 && result != NULL &&
        (opers[0]->xltype & 0x0fffU) == xltypeMulti) {
        *result = *opers[0];
        return xlretSuccess;
    }
    if (function == xlfRegister && count >= 10 && g_call_count < MAX_CALLS) {
        recorded *call = &g_calls[g_call_count++];
        narrow(opers[1], call->procedure);
        narrow(opers[2], call->type_text);
        narrow(opers[3], call->name);
        call->count = count;
        if (result != NULL) {
            memset(result, 0, sizeof *result);
            result->val.num = 1.0;
            result->xltype = xltypeNum;
        }
        return xlretSuccess;
    }
    return xlretFailed;
}

typedef int(__stdcall *open_fn)(void);
typedef XLOPER12 *(*shape_a_fn)(const XLOPER12 *, double, double);
typedef XLOPER12 *(*shape_b_fn)(const XLOPER12 *, double, double, double);

static void make_matrix(XLOPER12 *array, XLOPER12 *cells, const double *values, int rows, int columns)
{
    memset(array, 0, sizeof *array);
    for (int i = 0; i < rows * columns; i++) {
        memset(&cells[i], 0, sizeof cells[i]);
        cells[i].val.num = values[i];
        cells[i].xltype = xltypeNum;
    }
    array->val.array.lparray = cells;
    array->val.array.rows = rows;
    array->val.array.columns = columns;
    array->xltype = xltypeMulti;
}

static unsigned long long bits(double value)
{
    unsigned long long out = 0;
    memcpy(&out, &value, sizeof out);
    return out;
}

static int is_error(const XLOPER12 *result, int code)
{
    return result != NULL && result->xltype == xltypeErr && result->val.err == code;
}

static void check_registration(void)
{
    static const struct {
        const char *procedure;
        const char *type_text;
        const char *name;
    } expected[] = {
#define RM_UDF(fn, id, shape, help) {"xll_" #fn, RM_TYPE_##shape, "LINALGSMALL." id},
#include "udf_list.h"
#undef RM_UDF
    };
    const size_t rows = sizeof expected / sizeof expected[0];
    check(g_call_count == rows, "xlfRegister is called once for each row of udf_list.h");
    for (size_t i = 0; i < rows; i++) {
        size_t seen = 0;
        for (size_t j = 0; j < g_call_count; j++) {
            if (strcmp(g_calls[j].name, expected[i].name) == 0) {
                seen++;
                check(strcmp(g_calls[j].type_text, expected[i].type_text) == 0, "type text");
                check(strcmp(g_calls[j].procedure, expected[i].procedure) == 0, "procedure");
            }
        }
        check(seen == 1, "each name is registered once");
    }
}

static void check_determinant(HMODULE xll)
{
    const double values[4] = {3, 8, 4, 6};
    const int64_t entries[4] = {3, 8, 4, 6};
    const double bad[4] = {1.5, 0, 0, 1};
    XLOPER12 cells[4];
    XLOPER12 array;
    uint8_t scratch[16 * 4 + 15];
    rm_linalgsmall_buffer work = {scratch, sizeof scratch};
    rm_linalgsmall_matrix matrix = {entries, 4, 2, 2};
    rm_linalgsmall_integer value = {0, 0};
    rm_linalgsmall_detail detail;
    union {
        FARPROC found;
        shape_a_fn udf;
    } entry = {GetProcAddress(xll, "xll_determinant")};
    const shape_a_fn udf = entry.udf;
    check(entry.found != NULL, "xll_determinant is exported");
    if (entry.found == NULL) {
        return;
    }
    check(rm_linalgsmall_determinant(matrix, work, &value, &detail) == 0, "C determinant");
    make_matrix(&array, cells, values, 2, 2);
    const XLOPER12 *result = udf(&array, 2.0, (double)sizeof scratch);
    check(result->xltype == xltypeNum && bits(result->val.num) == bits((double)(int64_t)value.low),
          "determinant bits equal the C function");
    check((result->xltype & (unsigned)xlbitDLLFree) == 0, "no xlbitDLLFree");
    make_matrix(&array, cells, bad, 2, 2);
    check(is_error(udf(&array, 2.0, (double)sizeof scratch), xlerrNum), "non-integer entry: #NUM!");
    make_matrix(&array, cells, values, 2, 2);
    check(is_error(udf(&array, -1.0, (double)sizeof scratch), xlerrNum), "negative n: #NUM!");
    check(is_error(udf(&array, 3.0, (double)sizeof scratch), xlerrValue), "wrong size: #VALUE!");
}

static void check_rank(HMODULE xll)
{
    const double values[4] = {1, 2, 2, 4};
    const int64_t entries[4] = {1, 2, 2, 4};
    XLOPER12 cells[4];
    XLOPER12 array;
    uint8_t scratch[16 * 4 + 15];
    rm_linalgsmall_buffer work = {scratch, sizeof scratch};
    rm_linalgsmall_matrix matrix = {entries, 4, 2, 2};
    size_t pivots = 0;
    rm_linalgsmall_detail detail;
    union {
        FARPROC found;
        shape_b_fn udf;
    } entry = {GetProcAddress(xll, "xll_rank")};
    const shape_b_fn udf = entry.udf;
    check(entry.found != NULL, "xll_rank is exported");
    if (entry.found == NULL) {
        return;
    }
    check(rm_linalgsmall_rank(matrix, work, &pivots, &detail) == 0, "C rank");
    make_matrix(&array, cells, values, 2, 2);
    const XLOPER12 *result = udf(&array, 2.0, 2.0, (double)sizeof scratch);
    check(result->xltype == xltypeNum && bits(result->val.num) == bits((double)pivots),
          "rank bits equal the C function");
    check(is_error(udf(&array, -1.0, 2.0, (double)sizeof scratch), xlerrNum), "negative rows: #NUM!");
    check(is_error(udf(&array, 2.0, 2.0, 1e300), xlerrNum), "huge scratch: #NUM!");
}

/* Every C export of the header in scope (no callback) must have a UDF row. */
static void check_export_rows(void)
{
    static const char *const exports[] = {"determinant", "solve", "adjugate", "rank", "rref",
                                          "characteristic_polynomial"};
    for (size_t i = 0; i < sizeof exports / sizeof exports[0]; i++) {
        char procedure[NAME_SIZE + 8U];
        int seen = 0;
        (void)snprintf(procedure, sizeof procedure, "xll_%s", exports[i]);
        for (size_t j = 0; j < g_call_count; j++) {
            seen = seen || strcmp(g_calls[j].procedure, procedure) == 0;
        }
        if (!seen) {
            (void)printf("missing UDF row for the C export rm_linalgsmall_%s\n", exports[i]);
        }
        check(seen != 0, "each C export has a UDF row");
    }
}

/* Compare the cells of a one-row answer with integers of the C library. */
static int row_equals(const XLOPER12 *answer, const double *want, size_t count)
{
    if (answer == NULL || answer->xltype != xltypeMulti || answer->val.array.rows != 1 ||
        (size_t)answer->val.array.columns != count) {
        return 0;
    }
    for (size_t i = 0; i < count; i++) {
        if (bits(answer->val.array.lparray[i].val.num) != bits(want[i])) {
            return 0;
        }
    }
    return 1;
}

static void check_structs(HMODULE xll)
{
    const double values[4] = {3, 8, 4, 6};
    const double right[2] = {5, 7};
    const int64_t entries[4] = {3, 8, 4, 6};
    const int64_t rhs[2] = {5, 7};
    XLOPER12 cells[4];
    XLOPER12 right_cells[2];
    XLOPER12 array;
    XLOPER12 right_array;
    uint8_t scratch[1024];
    const rm_linalgsmall_buffer work = {scratch, sizeof scratch};
    const rm_linalgsmall_matrix matrix = {entries, 4, 2, 2};
    const rm_linalgsmall_input input = {rhs, 2};
    rm_linalgsmall_integer ints[4];
    rm_linalgsmall_integer den = {0, 0};
    size_t rank = 0;
    rm_linalgsmall_detail detail;
    double want[16];
    union {
        FARPROC found;
        shape_a_fn square;
        shape_b_fn rect;
        XLOPER12 *(*solve)(const XLOPER12 *, double, const XLOPER12 *, double);
    } entry;
    make_matrix(&array, cells, values, 2, 2);
    make_matrix(&right_array, right_cells, right, 1, 2);

    entry.found = GetProcAddress(xll, "xll_characteristic_polynomial");
    check(entry.found != NULL, "xll_characteristic_polynomial is exported");
    if (entry.found != NULL) {
        const rm_linalgsmall_integers out = {ints, 3};
        check(rm_linalgsmall_characteristic_polynomial(matrix, work, out, &detail) == 0, "C polynomial");
        for (size_t i = 0; i < 3; i++) {
            want[i] = (double)(int64_t)ints[i].low;
        }
        check(row_equals(entry.square(&array, 2.0, 1024.0), want, 3), "polynomial bits equal the C function");
        check(is_error(entry.square(&array, -1.0, 1024.0), xlerrNum), "polynomial negative n: #NUM!");
    }
    entry.found = GetProcAddress(xll, "xll_adjugate");
    check(entry.found != NULL, "xll_adjugate is exported");
    if (entry.found != NULL) {
        const rm_linalgsmall_integers out = {ints, 4};
        check(rm_linalgsmall_adjugate(matrix, work, out, &detail) == 0, "C adjugate");
        for (size_t i = 0; i < 4; i++) {
            want[i] = (double)(int64_t)ints[i].low;
        }
        check(row_equals(entry.square(&array, 2.0, 1024.0), want, 4), "adjugate bits equal the C function");
        check(is_error(entry.square(&array, 3.0, 1024.0), xlerrValue), "adjugate wrong size: #VALUE!");
    }
    entry.found = GetProcAddress(xll, "xll_solve");
    check(entry.found != NULL, "xll_solve is exported");
    if (entry.found != NULL) {
        const rm_linalgsmall_integers out = {ints, 2};
        check(rm_linalgsmall_solve(matrix, input, work, out, &den, &detail) == 0, "C solve");
        want[0] = (double)(int64_t)ints[0].low;
        want[1] = (double)(int64_t)ints[1].low;
        want[2] = (double)(int64_t)den.low;
        check(row_equals(entry.solve(&array, 2.0, &right_array, 1024.0), want, 3), "solve bits equal the C function");
        check(is_error(entry.solve(&array, 2.0, &right_array, 1e300), xlerrNum), "solve huge scratch: #NUM!");
    }
    entry.found = GetProcAddress(xll, "xll_rref");
    check(entry.found != NULL, "xll_rref is exported");
    if (entry.found != NULL) {
        rm_linalgsmall_rational rats[4];
        const rm_linalgsmall_rationals out = {rats, 4};
        check(rm_linalgsmall_rref(matrix, work, out, &rank, &detail) == 0, "C rref");
        want[0] = (double)rank;
        for (size_t i = 0; i < 4; i++) {
            want[1U + 2U * i] = (double)(int64_t)rats[i].numerator.low;
            want[2U + 2U * i] = (double)(int64_t)rats[i].denominator.low;
        }
        check(row_equals(entry.rect(&array, 2.0, 2.0, 1024.0), want, 9), "rref bits equal the C function");
        check(is_error(entry.rect(&array, -1.0, 2.0, 1024.0), xlerrNum), "rref negative rows: #NUM!");
    }
}

#include "replay.c" // NOLINT(bugprone-suspicious-include): the replay is a part of this unit

#include "spaces.c" // NOLINT(bugprone-suspicious-include): the exact-matrix replay is a part of this unit

#include "docs.c" // NOLINT(bugprone-suspicious-include): the document check is a part of this unit

static void check_results_file(const char *path)
{
    char line[4096];
    int ended = 0;
    FILE *file = fopen(path, "r");
    check(file != NULL, "the results file can be opened");
    if (file == NULL) {
        return;
    }
    while (fgets(line, sizeof line, file) != NULL) {
        if (strncmp(line, "END", 3) == 0) {
            ended = 1;
        }
    }
    (void)fclose(file);
    check(ended != 0, "the results file ends with an END line");
}

int main(int argc, char **argv)
{
    if (argc != 4) {
        (void)fprintf(stderr, "usage: harness <xll> <results.tsv> <fixtures dir>\n");
        return 2;
    }
    HMODULE xll = LoadLibraryA(argv[1]);
    check(xll != NULL, "LoadLibrary of the XLL");
    if (xll != NULL) {
        union {
            FARPROC found;
            open_fn open;
        } entry = {GetProcAddress(xll, "xlAutoOpen")};
        check(entry.found != NULL, "xlAutoOpen is exported");
        if (entry.found != NULL) {
            check(entry.open() == 1, "xlAutoOpen returns 1");
            check_registration();
            check_determinant(xll);
            check_rank(xll);
            check_export_rows();
            check_structs(xll);
            check_docs(xll);
            replay_results(xll, argv[2]);
            replay_spaces(xll, argv[3]);
            check_space_errors(xll);
        }
    }
    check_results_file(argv[2]);
    (void)printf("harness: %d checks, %d failures\n", g_checks, g_failures);
    return g_failures == 0 ? 0 : 1;
}
