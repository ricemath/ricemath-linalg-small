/* Document check of the XLL harness (included by harness.c). It prints the example lines through
 * the exported UDFs and compares them with the text block of docs/excel-xll.md. */

#define DOC_PATH "docs/excel-xll.md"
#define DOC_MARKER "<!-- expected output of the XLL harness example -->"
#define DOC_LINE 256U
#define DOC_LINES 16U
#define DOC_ID_COUNT 24U

/* Text of one numeric cell, 12 significant digits. */
static void doc_cell(const XLOPER12 *cell, char *out, size_t size)
{
    (void)snprintf(out, size, "%.12g", cell->val.num);
}

/* Text of a UDF answer: a number, a row of numbers, or an error. */
static void doc_text(const XLOPER12 *answer, char *out, size_t size)
{
    out[0] = '\0';
    if (answer == NULL) {
        (void)snprintf(out, size, "(none)");
    } else if (answer->xltype == xltypeNum) {
        doc_cell(answer, out, size);
    } else if (answer->xltype == xltypeErr) {
        (void)snprintf(out, size, "%s", answer->val.err == xlerrNum ? "#NUM!" : "#VALUE!");
    } else if (answer->xltype == xltypeMulti) {
        size_t used = 0;
        const size_t count = (size_t)answer->val.array.rows * (size_t)answer->val.array.columns;
        for (size_t i = 0; i < count && used + 32U < size; i++) {
            char cell[32];
            doc_cell(&answer->val.array.lparray[i], cell, sizeof cell);
            used += (size_t)snprintf(out + used, size - used, "%s%s", i == 0 ? "" : " ", cell);
        }
    }
}

/* Read the lines after the marker, up to the closing fence; returns the number of lines. */
static size_t doc_expected(char lines[DOC_LINES][DOC_LINE], char *whole, size_t whole_size)
{
    FILE *file = fopen(DOC_PATH, "r");
    char line[DOC_LINE];
    size_t count = 0;
    size_t used = 0;
    int after = 0;
    int inside = 0;
    whole[0] = '\0';
    if (file == NULL) {
        return 0;
    }
    while (fgets(line, sizeof line, file) != NULL) {
        const size_t length = strlen(line);
        if (used + length + 1U < whole_size) {
            memcpy(whole + used, line, length + 1U);
            used += length;
        }
        size_t end = length < sizeof line ? length : sizeof line - 1U;
        while (end > 0U && (line[end - 1U] == '\n' || line[end - 1U] == '\r')) {
            end--;
        }
        line[end] = '\0';
        if (strcmp(line, DOC_MARKER) == 0) {
            after = 1;
        } else if (after != 0 && inside == 0 && strcmp(line, "```text") == 0) {
            inside = 1;
        } else if (inside != 0 && strcmp(line, "```") == 0) {
            break;
        } else if (inside != 0 && count < DOC_LINES) {
            (void)snprintf(lines[count++], DOC_LINE, "%s", line);
        }
    }
    (void)fclose(file);
    return count;
}

static void check_docs(HMODULE xll)
{
    static char whole[65536];
    static char expected[DOC_LINES][DOC_LINE];
    static const char *const ids[DOC_ID_COUNT] = {"DETERMINANT", "RANK",  "ECHELON",
                                                  "POLYNOMIAL",  "SOLVE", "ADJUGATE",
                                                  "INVERSE",
                                                  "INVERSE_DETERMINANT",
                                                  "POWER",
                                                  "TRACE",
                                                  "TRANSPOSE",
                                                  "MULTIPLY",
                                                  "IDENTITY",
                                                  "IS_SYMMETRIC",
                                                  "IS_POSITIVE_DEFINITE",
                                                  "NULLSPACE",
                                                  "NULLSPACE_INTEGER",
                                                  "COLUMN_SPACE",
                                                  "ROW_SPACE",
                                                  "RANK_NULLITY",
                                                  "SOLVE_GENERAL",
                                                  "LEAST_SQUARES",
                                                  "RESIDUAL",
                                                  "PROJECTION"};
    static const double square[4] = {3, 8, 4, 6};
    static const double singular[4] = {1, 2, 2, 4};
    static const double broken[4] = {1.5, 0, 0, 1};
    XLOPER12 cells[4];
    XLOPER12 array;
    char got[4][DOC_LINE];
    char answer[128];
    union {
        FARPROC found;
        shape_a_fn square_udf;
        shape_b_fn rect_udf;
    } entry;

    const size_t count = doc_expected(expected, whole, sizeof whole);
    check(count == 4U, "docs/excel-xll.md has the example block after the marker (4 lines)");
    for (size_t i = 0; i < DOC_ID_COUNT; i++) {
        char name[64];
        (void)snprintf(name, sizeof name, "LINALGSMALL.%s", ids[i]);
        if (strstr(whole, name) == NULL) {
            (void)printf("docs: the document does not name %s\n", name);
        }
        check(strstr(whole, name) != NULL, "the document names every registered Excel id");
    }
    entry.found = GetProcAddress(xll, "xll_determinant");
    check(entry.found != NULL, "docs: xll_determinant is exported");
    if (entry.found == NULL) {
        return;
    }
    make_matrix(&array, cells, square, 2, 2);
    doc_text(entry.square_udf(&array, 2.0, 1024.0), answer, sizeof answer);
    (void)snprintf(got[0], DOC_LINE, "LINALGSMALL.DETERMINANT({3,8;4,6}, 2) = %s", answer);
    make_matrix(&array, cells, broken, 2, 2);
    doc_text(entry.square_udf(&array, 2.0, 1024.0), answer, sizeof answer);
    (void)snprintf(got[3], DOC_LINE, "LINALGSMALL.DETERMINANT({1.5,0;0,1}, 2) = %s", answer);
    entry.found = GetProcAddress(xll, "xll_rank");
    check(entry.found != NULL, "docs: xll_rank is exported");
    if (entry.found == NULL) {
        return;
    }
    make_matrix(&array, cells, singular, 2, 2);
    doc_text(entry.rect_udf(&array, 2.0, 2.0, 1024.0), answer, sizeof answer);
    (void)snprintf(got[1], DOC_LINE, "LINALGSMALL.RANK({1,2;2,4}, 2, 2) = %s", answer);
    entry.found = GetProcAddress(xll, "xll_characteristic_polynomial");
    check(entry.found != NULL, "docs: xll_characteristic_polynomial is exported");
    if (entry.found == NULL) {
        return;
    }
    make_matrix(&array, cells, square, 2, 2);
    doc_text(entry.square_udf(&array, 2.0, 1024.0), answer, sizeof answer);
    (void)snprintf(got[2], DOC_LINE, "LINALGSMALL.POLYNOMIAL({3,8;4,6}, 2) = %s", answer);
    for (size_t i = 0; i < 4U && i < count; i++) {
        if (strcmp(got[i], expected[i]) != 0) {
            (void)printf("docs: line %llu differs\n  document: %s\n  XLL:      %s\n", (unsigned long long)(i + 1U), expected[i], got[i]);
        }
        check(strcmp(got[i], expected[i]) == 0, "example line of the document equals the XLL output");
    }
}
