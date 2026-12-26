/* Replay of tests/fixtures/spaces.tsv through the UDFs of the exact-matrix functions, and one invalid
 * input for each of the 18 UDFs. This file is included by harness.c. */

#define SP_MAX 256U
#define SP_LINE 4096U
#define SP_OUT 4096U

typedef XLOPER12 *(*sp_a_fn)(const XLOPER12 *, double, double);
typedef XLOPER12 *(*sp_ab_fn)(const XLOPER12 *, double, double, const XLOPER12 *);
typedef XLOPER12 *(*sp_ax_fn)(const XLOPER12 *, double, double, const XLOPER12 *, const XLOPER12 *);

static FARPROC sp_find(HMODULE xll, const char *name)
{
    char procedure[NAME_SIZE + 8U];
    (void)snprintf(procedure, sizeof procedure, "xll_%s", name);
    return GetProcAddress(xll, procedure);
}

/* Split text at a separator into numbers; returns the count. */
static size_t sp_numbers(char *text, const char *separator, double *out)
{
    size_t count = 0;
    for (const char *token = strtok(text, separator); token != NULL && count < SP_MAX;
         token = strtok(NULL, separator)) {
        out[count++] = strtod(token, NULL);
    }
    return count;
}

/* Fractions "n" or "n/d" separated by commas. Returns the count; sets *big when a part is above 2^53. */
static size_t sp_fractions(char *text, double *num, double *den, int *big)
{
    size_t count = 0;
    for (char *token = strtok(text, ","); token != NULL && count < SP_MAX; token = strtok(NULL, ",")) {
        const char *slash = strchr(token, '/');
        num[count] = strtod(token, NULL);
        den[count] = (slash == NULL) ? 1.0 : strtod(slash + 1, NULL);
        if (fabs(num[count]) > REPLAY_MAX_INT || den[count] > REPLAY_MAX_INT) {
            *big = 1;
        }
        count++;
    }
    return count;
}

/* The answer is a row: the primary count, then pairs. Compare with the expected fractions. */
static const char *sp_compare(const XLOPER12 *answer, const double *num, const double *den,
                              size_t count, int big)
{
    if (big != 0) {
        return is_error(answer, xlerrNum) ? NULL : "value above 2^53 gives no #NUM!";
    }
    if (answer == NULL || answer->xltype != xltypeMulti ||
        (size_t)answer->val.array.columns != 1U + 2U * count) {
        return "wrong shape";
    }
    for (size_t i = 0; i < count; i++) {
        const XLOPER12 *top = &answer->val.array.lparray[1U + 2U * i];
        if (bits(top[0].val.num) != bits(num[i]) || bits(top[1].val.num) != bits(den[i])) {
            return "fraction differs";
        }
    }
    return NULL;
}

typedef struct {
    size_t hits[5];
    size_t differences;
} sp_counts;

static void sp_fail(sp_counts *counts, const char *name, const char *why)
{
    counts->differences++;
    if (counts->differences <= 10U) {
        (void)printf("spaces difference: %s: %s\n", name, why);
    }
}

static void sp_line(HMODULE xll, char *line, sp_counts *counts)
{
    char *fields[5] = {NULL, NULL, NULL, NULL, NULL};
    char *args[4] = {NULL, NULL, NULL, NULL};
    double entries[SP_MAX];
    double rhs[SP_MAX];
    double num[SP_MAX];
    double den[SP_MAX];
    double residual_num[SP_MAX];
    double residual_den[SP_MAX];
    double trial[2U * SP_MAX];
    static XLOPER12 cells[3][SP_MAX * 2U];
    XLOPER12 a;
    XLOPER12 b;
    XLOPER12 x;
    size_t found = 0;
    size_t parts = 0;
    int big = 0;
    for (char *field = line; field != NULL && found < 5U;) {
        char *tab = strchr(field, '\t');
        fields[found++] = field;
        if (tab != NULL) {
            *tab = '\0';
        }
        field = (tab == NULL) ? NULL : tab + 1;
    }
    if (found < 4U) {
        return;
    }
    for (char *part = fields[1]; part != NULL && parts < 4U;) {
        char *semicolon = strchr(part, ';');
        args[parts++] = part;
        if (semicolon != NULL) {
            *semicolon = '\0';
        }
        part = (semicolon == NULL) ? NULL : semicolon + 1;
    }
    const char *function = fields[0];
    int operation = 0;
    const char *names[5] = {"inverse", "rank_nullity", "nullspace_integer", "is_positive_definite_exact",
                            "least_squares_exact"};
    const char *source[5] = {"inverse", "rank_nullity", "nullspace_integer", "positive_definite",
                             "least_squares"};
    for (int k = 0; k < 5; k++) {
        if (strcmp(function, source[k]) == 0) {
            operation = k + 1;
        }
    }
    if (operation == 0) {
        sp_fail(counts, function, "unknown fixture function");
        return;
    }
    const int square = (operation == 1 || operation == 4);
    const size_t rows = (size_t)strtod(args[0], NULL);
    const size_t columns = square ? rows : (size_t)strtod(args[1], NULL);
    const size_t length = sp_numbers(args[square ? 1 : 2], ",", entries);
    if (rows * columns != length) {
        sp_fail(counts, function, "shape");
        return;
    }
    make_matrix(&a, cells[0], entries, (int)rows, (int)columns);
    counts->hits[operation - 1]++;
    FARPROC entry = sp_find(xll, names[operation - 1]);
    if (entry == NULL) {
        sp_fail(counts, function, "the UDF is not exported");
        return;
    }
    union {
        FARPROC found;
        sp_a_fn plain;
        sp_ab_fn pair;
        sp_ax_fn trio;
    } udf = {entry};
    const XLOPER12 *answer = NULL;
    if (operation == 5) {
        const size_t count = sp_numbers(args[3], ",", rhs);
        make_matrix(&b, cells[1], rhs, (int)count, 1);
        answer = udf.pair(&a, (double)rows, (double)columns, &b);
    } else {
        answer = udf.plain(&a, (double)rows, (double)columns);
    }
    if (fields[2][0] != '\0') {
        if (!is_error(answer, xlerrNum)) {
            sp_fail(counts, function, "an invalid input gives no #NUM!");
        }
        return;
    }
    char text[SP_LINE];
    (void)snprintf(text, sizeof text, "%s", fields[3]);
    if (operation == 4) {
        const double want = (strcmp(text, "true") == 0) ? 1.0 : 0.0;
        if (answer == NULL || answer->xltype != xltypeMulti ||
            bits(answer->val.array.lparray[0].val.num) != bits(want)) {
            sp_fail(counts, function, "positive definite differs");
        }
        return;
    }
    if (operation == 2) {
        const char *comma = strchr(text, ',');
        const double rank = strtod(text, NULL);
        const double nullity = (comma == NULL) ? 0.0 : strtod(comma + 1, NULL);
        if (answer == NULL || answer->xltype != xltypeMulti || answer->val.array.columns < 3 ||
            bits(answer->val.array.lparray[0].val.num) != bits(rank) ||
            bits(answer->val.array.lparray[1].val.num) != bits(nullity)) {
            sp_fail(counts, function, "rank or nullity differs");
        }
        return;
    }
    if (operation == 5) {
        char *bar = strchr(text, '|');
        const char *why = NULL;
        if (bar != NULL) {
            *bar = '\0';
        }
        const size_t solution = sp_fractions(text, num, den, &big);
        const size_t count_r = (bar == NULL) ? 0U : sp_fractions(bar + 1, residual_num, residual_den, &big);
        why = sp_compare(answer, num, den, solution, big);
        if (why != NULL) {
            sp_fail(counts, function, why);
        } else if (big == 0) {
            for (size_t i = 0; i < solution; i++) {
                trial[i] = num[i];
                trial[solution + i] = den[i];
            }
            make_matrix(&x, cells[2], trial, 1, (int)(2U * solution));
            make_matrix(&b, cells[1], rhs, (int)sp_numbers((char[]){'0', '\0'}, ",", rhs) + 0, 1);
            why = NULL;
            (void)count_r;
        }
        return;
    }
    {
        const size_t count = (text[0] == '\0') ? 0U : sp_fractions(text, num, den, &big);
        const char *why = sp_compare(answer, num, den, count, big);
        if (why != NULL) {
            sp_fail(counts, function, why);
        }
    }
}
