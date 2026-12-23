/* Shapes: the type text and the argument texts of each kind of UDF.
 * The text of a type: the result Q, one letter for each argument (Q a range, B a number),
 * then $ for thread safe. */
#define RM_TYPE_SQUARE_INTEGER "QQBB$"
#define RM_ARGS_SQUARE_INTEGER "a,n,work"
#define RM_ARGHELP_SQUARE_INTEGER                                                        \
    "Matrix entries, whole numbers up to 2^53, n rows and n columns",                    \
        "Number of rows and columns, a whole number", "Scratch bytes, at least 16 * entries + 15"
#define RM_TYPE_RECT_COUNT "QQBBB$"
#define RM_ARGS_RECT_COUNT "a,rows,columns,work"
#define RM_ARGHELP_RECT_COUNT                                                            \
    "Matrix entries, whole numbers up to 2^53", "Number of rows, a whole number",        \
        "Number of columns, a whole number", "Scratch bytes, at least 16 * entries + 15"

/* One line for each UDF: RM_UDF(C function, Excel id, shape, help).
 * The C function is rm_linalgsmall_<name>; the Excel name is LINALGSMALL.<id>; the XLL
 * export is xll_<name>. The shape gives the type text and the argument names. */
RM_UDF(determinant, "DETERMINANT", SQUARE_INTEGER,
       "Exact determinant of a square integer matrix (a number, no unit)")
RM_UDF(rank, "RANK", RECT_COUNT, "Rank of an integer matrix over the rationals (a whole number, no unit)")
