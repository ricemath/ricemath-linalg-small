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
    for (const char *token = strtok(text, ","); token != NULL && count < SP_MAX;
         token = strtok(NULL, ",")) {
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

static double sp_rhs[SP_MAX];
static double sp_trial[2U * SP_MAX];

/* Split a fixture field and keep empty items. */
static size_t sp_split(char *text, char separator, char **out, size_t capacity)
{
    size_t count = 0;
    for (char *part = text; part != NULL && count < capacity;) {
        char *next = strchr(part, separator);
        out[count++] = part;
        if (next != NULL) {
            *next = '\0';
        }
        part = (next == NULL) ? NULL : next + 1;
    }
    return count;
}

/* Check a least-squares solution, then replay its residual. */
static void sp_least_squares(HMODULE xll, const char *function, const XLOPER12 *a,
                             const XLOPER12 *b, const XLOPER12 *answer, char *text,
                             sp_counts *counts)
{
    double num[SP_MAX];
    double den[SP_MAX];
    double residual_num[SP_MAX];
    double residual_den[SP_MAX];
    static XLOPER12 cells[SP_MAX * 2U];
    XLOPER12 x;
    int big = 0;
    char *bar = strchr(text, '|');
    int big_residual = 0;
    if (bar != NULL) {
        *bar = '\0';
        for (char *more = strchr(bar + 1, '|'); more != NULL; more = strchr(more, '|')) {
            *more = ',';
        }
    }
    const size_t solution = sp_fractions(text, num, den, &big);
    const size_t count_r =
        (bar == NULL) ? 0U : sp_fractions(bar + 1, residual_num, residual_den, &big_residual);
    const char *why = sp_compare(answer, num, den, solution, big);
    if (why != NULL) {
        sp_fail(counts, function, why);
        return;
    }
    if (big != 0) {
        return;
    }
    for (size_t i = 0; i < solution; i++) {
        sp_trial[i] = num[i];
        sp_trial[solution + i] = den[i];
    }
    make_matrix(&x, cells, sp_trial, 1, (int)(2U * solution));
    union {
        FARPROC found;
        sp_ax_fn udf;
    } trio = {sp_find(xll, "residual_exact")};
    if (trio.found == NULL) {
        sp_fail(counts, function, "residual_exact is not exported");
        return;
    }
    const XLOPER12 *residual = trio.udf(a, (double)a->val.array.rows, (double)a->val.array.columns, b, &x);
    why = sp_compare(residual, residual_num, residual_den, count_r, big_residual);
    if (why != NULL) {
        sp_fail(counts, function, why);
    }
}

/* Compare boolean and rank-nullity outputs. */
static void sp_scalar_result(int operation, const XLOPER12 *answer, const char *text,
                              const char *function, sp_counts *counts)
{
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
}

/* Compare a row of fractions. */
static void sp_fraction_result(const XLOPER12 *answer, char *text, const char *function,
                                sp_counts *counts)
{
    double num[SP_MAX];
    double den[SP_MAX];
    int big = 0;
    for (char *bar = strchr(text, '|'); bar != NULL; bar = strchr(bar, '|')) {
        *bar = ',';
    }
    {
        const size_t count = (text[0] == '\0') ? 0U : sp_fractions(text, num, den, &big);
        const char *why = sp_compare(answer, num, den, count, big);
        if (why != NULL) {
            sp_fail(counts, function, why);
        }
    }
}

static void sp_line(HMODULE xll, char *line, sp_counts *counts)
{
    char *fields[5] = {NULL, NULL, NULL, NULL, NULL};
    char *args[4] = {NULL, NULL, NULL, NULL};
    double entries[SP_MAX];
    static XLOPER12 cells[3][SP_MAX * 2U];
    XLOPER12 a;
    XLOPER12 b;
    const size_t found = sp_split(line, '\t', fields, 5U);
    if (found < 4U) {
        return;
    }
    (void)sp_split(fields[1], ';', args, 4U);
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
        const size_t count = sp_numbers(args[3], ",", sp_rhs);
        make_matrix(&b, cells[1], sp_rhs, (int)count, 1);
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
    if (operation == 4 || operation == 2) {
        sp_scalar_result(operation, answer, text, function, counts);
        return;
    }
    if (operation == 5) {
        sp_least_squares(xll, function, &a, &b, answer, text, counts);
        return;
    }
    sp_fraction_result(answer, text, function, counts);
}

/* Replay every row of the file; a missing file fails. */
static void replay_spaces(HMODULE xll, const char *directory)
{
    static char line[SP_LINE];
    char path[512];
    sp_counts counts = {{0, 0, 0, 0, 0}, 0};
    (void)snprintf(path, sizeof path, "%s/spaces.tsv", directory);
    FILE *file = fopen(path, "r");
    check(file != NULL, "spaces: the fixture file can be opened");
    if (file == NULL) {
        return;
    }
    while (fgets(line, sizeof line, file) != NULL) {
        char *end = strpbrk(line, "\r\n");
        if (end != NULL) {
            *end = '\0';
        }
        if (line[0] != '#' && strncmp(line, "function", 8U) != 0 && line[0] != '\0') {
            sp_line(xll, line, &counts);
        }
    }
    (void)fclose(file);
    (void)printf("spaces: %llu inverse, %llu rank_nullity, %llu nullspace_integer, %llu positive_definite, "
                 "%llu least_squares, %llu differences\n",
                 (unsigned long long)counts.hits[0], (unsigned long long)counts.hits[1],
                 (unsigned long long)counts.hits[2], (unsigned long long)counts.hits[3],
                 (unsigned long long)counts.hits[4], (unsigned long long)counts.differences);
    check(counts.differences == 0, "spaces: every fixture row gives the same fractions or #NUM!");
    for (size_t k = 0; k < 5U; k++) {
        check(counts.hits[k] > 0, "spaces: each fixture function has rows");
    }
}

/* One invalid input for each of the 18 UDFs: the length 3 does not match the 2 by 2 shape. */
static void check_space_errors(HMODULE xll)
{
    static const char *const plain[] = {"inverse", "inverse_with_determinant", "trace", "transpose",
                                        "is_symmetric", "is_positive_definite_exact", "nullspace",
                                        "nullspace_integer", "column_space", "row_space",
                                        "rank_nullity", "projection_matrix"};
    static const char *const pair[] = {"multiply", "solve_general", "least_squares_exact"};
    const double values[3] = {1, 2, 3};
    XLOPER12 cells[3][3];
    XLOPER12 a;
    XLOPER12 b;
    XLOPER12 x;
    make_matrix(&a, cells[0], values, 1, 3);
    make_matrix(&b, cells[1], values, 3, 1);
    make_matrix(&x, cells[2], values, 1, 3);
    for (size_t i = 0; i < sizeof plain / sizeof plain[0]; i++) {
        union {
            FARPROC found;
            sp_a_fn udf;
        } entry = {sp_find(xll, plain[i])};
        check(entry.found != NULL, "spaces: the UDF is exported");
        check(entry.found != NULL && entry.udf(&a, 2.0, 2.0)->xltype == xltypeErr, "spaces: invalid input gives an error");
    }
    for (size_t i = 0; i < sizeof pair / sizeof pair[0]; i++) {
        union {
            FARPROC found;
            sp_ab_fn udf;
        } entry = {sp_find(xll, pair[i])};
        check(entry.found != NULL, "spaces: the UDF is exported");
        check(entry.found != NULL && entry.udf(&a, 2.0, 2.0, &b)->xltype == xltypeErr, "spaces: invalid input gives an error");
    }
    union {
        FARPROC found;
        sp_ax_fn udf;
    } residual = {sp_find(xll, "residual_exact")};
    check(residual.found != NULL && residual.udf(&a, 2.0, 2.0, &b, &x)->xltype == xltypeErr,
          "spaces: residual_exact invalid input gives an error");
    union {
        FARPROC found;
        XLOPER12 *(*udf)(const XLOPER12 *, double, double, double);
    } power = {sp_find(xll, "matrix_power")};
    check(power.found != NULL && power.udf(&a, 2.0, 2.0, 2.0)->xltype == xltypeErr,
          "spaces: matrix_power invalid input gives an error");
    union {
        FARPROC found;
        XLOPER12 *(*udf)(double);
    } identity = {sp_find(xll, "identity")};
    check(identity.found != NULL && identity.udf(-1.0)->xltype == xltypeErr,
          "spaces: identity invalid input gives an error");
}
