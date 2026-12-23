/* Replay of the results file: every R line of a registered UDF is run again through the
 * UDF and compared with the Rust core. This file is included by harness.c. */

#define REPLAY_MAX_VALUES 256U
#define REPLAY_MAX_FIELD 8192U
#define REPLAY_MAX_INT 9007199254740992.0
#define REPLAY_WORK 65536.0
#define REPLAY_FIELDS 8U

typedef XLOPER12 *(*replay_square_fn)(const XLOPER12 *, double, double);
typedef XLOPER12 *(*replay_rect_fn)(const XLOPER12 *, double, double, double);
typedef XLOPER12 *(*replay_solve_fn)(const XLOPER12 *, double, const XLOPER12 *, double);

typedef struct {
    size_t replayed;
    size_t unregistered;
    size_t skipped;
    size_t differences;
} replay_counts;

typedef struct {
    double sizes[2];
    size_t size_count;
    double slices[2][REPLAY_MAX_VALUES];
    size_t slice_len[2];
    size_t slice_count;
} replay_args;

static void replay_note(replay_counts *counts, const char *name, const char *why)
{
    counts->differences++;
    if (counts->differences <= 10U) {
        (void)printf("replay difference: %s: %s\n", name, why);
    }
}

/* Parse "i2,n4,i0,..." into sizes and slices. Returns 1 (good), 0 (bad) or -1 (above 2^53). */
static int replay_parse_args(char *text, replay_args *args)
{
    size_t remaining = 0;
    int in_slice = 0;
    memset(args, 0, sizeof *args);
    for (const char *token = strtok(text, ","); token != NULL; token = strtok(NULL, ",")) {
        const double value = strtod(token + 1, NULL);
        if (token[0] == 'n') {
            if (args->slice_count >= 2U || value > (double)REPLAY_MAX_VALUES) {
                return 0;
            }
            args->slice_len[args->slice_count] = (size_t)value;
            remaining = (size_t)value;
            in_slice = 1;
            args->slice_count++;
        } else if (token[0] == 'i' && in_slice && remaining > 0) {
            if (fabs(value) > REPLAY_MAX_INT) {
                return -1;
            }
            args->slices[args->slice_count - 1U][args->slice_len[args->slice_count - 1U] - remaining] =
                value;
            remaining--;
        } else if (token[0] == 'i' && !in_slice && args->size_count < 2U) {
            args->sizes[args->size_count++] = value;
        } else {
            return 0;
        }
    }
    return remaining == 0 ? 1 : 0;
}

/* Whether the answer holds exactly the expected numbers. */
static const char *replay_values(const XLOPER12 *answer, const double *expected, size_t count)
{
    if (count == 1U && answer->xltype == xltypeNum) {
        return bits(answer->val.num) == bits(expected[0]) ? NULL : "bits differ";
    }
    if (answer->xltype != xltypeMulti || answer->val.array.rows != 1 ||
        (size_t)answer->val.array.columns != count) {
        return "wrong shape";
    }
    for (size_t i = 0; i < count; i++) {
        const XLOPER12 *cell = &answer->val.array.lparray[i];
        if (cell->xltype != xltypeNum || bits(cell->val.num) != bits(expected[i])) {
            return "bits differ";
        }
    }
    return NULL;
}

/* Compare a UDF answer with the expected values text ("i1,i-2" or "-"). */
static const char *replay_compare(const XLOPER12 *answer, char *values, long status)
{
    double expected[REPLAY_MAX_VALUES];
    size_t count = 0;
    int big = 0;
    if (answer == NULL) {
        return "no answer";
    }
    if (status != 0) {
        const int code = (status == 1 || status == 3) ? xlerrNum : xlerrValue;
        return is_error(answer, code) ? NULL : "wrong error";
    }
    for (const char *token = strtok(values, ","); token != NULL && count < REPLAY_MAX_VALUES;
         token = strtok(NULL, ",")) {
        expected[count] = strtod(token + 1, NULL);
        big = big || fabs(expected[count]) > REPLAY_MAX_INT;
        count++;
    }
    if (big) {
        return is_error(answer, xlerrNum) ? NULL : "value above 2^53 gives no #NUM!";
    }
    return replay_values(answer, expected, count);
}

static int replay_registered(const char *name)
{
    char procedure[NAME_SIZE + 8U];
    (void)snprintf(procedure, sizeof procedure, "xll_%s", name);
    for (size_t i = 0; i < g_call_count; i++) {
        if (strcmp(g_calls[i].procedure, procedure) == 0) {
            return 1;
        }
    }
    return 0;
}

static const XLOPER12 *replay_call(HMODULE xll, const char *name, const replay_args *args,
                                   XLOPER12 *arrays, XLOPER12 *cells)
{
    char procedure[NAME_SIZE + 8U];
    union {
        FARPROC found;
        replay_square_fn square;
        replay_rect_fn rect;
        replay_solve_fn solve;
    } entry;
    (void)snprintf(procedure, sizeof procedure, "xll_%s", name);
    entry.found = GetProcAddress(xll, procedure);
    if (entry.found == NULL || args->slice_count == 0) {
        return NULL;
    }
    const size_t rows = (size_t)args->sizes[0];
    const size_t columns = (args->size_count == 2U) ? (size_t)args->sizes[1] : rows;
    if (rows * columns != args->slice_len[0] || rows * columns > REPLAY_MAX_VALUES) {
        return NULL;
    }
    make_matrix(&arrays[0], cells, args->slices[0], (int)rows, (int)columns);
    if (strcmp(name, "rank") == 0 || strcmp(name, "rref") == 0) {
        return entry.rect(&arrays[0], args->sizes[0], args->sizes[1], REPLAY_WORK);
    }
    if (strcmp(name, "solve") == 0 && args->slice_count == 2U) {
        make_matrix(&arrays[1], &cells[REPLAY_MAX_VALUES], args->slices[1], 1,
                    (int)args->slice_len[1]);
        return entry.solve(&arrays[0], args->sizes[0], &arrays[1], REPLAY_WORK);
    }
    return entry.square(&arrays[0], args->sizes[0], REPLAY_WORK);
}

static void replay_line(HMODULE xll, char *line, replay_counts *counts)
{
    char *fields[REPLAY_FIELDS] = {NULL};
    size_t found = 0;
    for (char *field = line; field != NULL && found < REPLAY_FIELDS;) {
        char *tab = strchr(field, '\t');
        fields[found++] = field;
        if (tab != NULL) {
            *tab = '\0';
        }
        field = (tab == NULL) ? NULL : tab + 1;
    }
    if (found < REPLAY_FIELDS) {
        replay_note(counts, "line", "fewer than eight fields");
        return;
    }
    char name[NAME_SIZE];
    (void)snprintf(name, sizeof name, "%s", fields[3]);
    char *colon = strchr(name, ':');
    if (colon != NULL) {
        *colon = '\0';
    }
    if (!replay_registered(name)) {
        counts->unregistered++;
        return;
    }
    replay_args args;
    const int parsed = replay_parse_args(fields[4], &args);
    if (parsed < 0) {
        counts->skipped++;
        return;
    }
    static XLOPER12 arrays[2];
    static XLOPER12 cells[2U * REPLAY_MAX_VALUES];
    const XLOPER12 *answer = (parsed == 1) ? replay_call(xll, name, &args, arrays, cells) : NULL;
    const char *why = (parsed == 1) ? replay_compare(answer, fields[5], strtol(fields[6], NULL, 10))
                                    : "arguments cannot be read";
    counts->replayed++;
    if (why != NULL) {
        replay_note(counts, fields[3], why);
    }
}

/* Replay every R line. A missing results file fails. */
static void replay_results(HMODULE xll, const char *path)
{
    static char line[REPLAY_MAX_FIELD];
    replay_counts counts = {0, 0, 0, 0};
    FILE *file = fopen(path, "r");
    check(file != NULL, "replay: the results file can be opened");
    if (file == NULL) {
        return;
    }
    while (fgets(line, sizeof line, file) != NULL) {
        char *end = strpbrk(line, "\r\n");
        if (end != NULL) {
            *end = '\0';
        }
        if (line[0] == 'R' && line[1] == '\t') {
            replay_line(xll, line, &counts);
        }
    }
    (void)fclose(file);
    (void)printf("replay: %llu replayed, %llu of unregistered functions, %llu above 2^53 skipped, "
                 "%llu differences\n",
                 (unsigned long long)counts.replayed, (unsigned long long)counts.unregistered,
                 (unsigned long long)counts.skipped, (unsigned long long)counts.differences);
    check(counts.differences == 0, "replay: every R line gives the same bits or the mapped error");
    check(counts.replayed > 0, "replay: at least one line was replayed");
}
