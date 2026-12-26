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

#define RM_TYPE_SQUARE_POLYNOMIAL RM_TYPE_SQUARE_INTEGER
#define RM_ARGS_SQUARE_POLYNOMIAL RM_ARGS_SQUARE_INTEGER
#define RM_ARGHELP_SQUARE_POLYNOMIAL RM_ARGHELP_SQUARE_INTEGER
#define RM_TYPE_SQUARE_ADJUGATE RM_TYPE_SQUARE_INTEGER
#define RM_ARGS_SQUARE_ADJUGATE RM_ARGS_SQUARE_INTEGER
#define RM_ARGHELP_SQUARE_ADJUGATE RM_ARGHELP_SQUARE_INTEGER
#define RM_TYPE_RECT_RREF RM_TYPE_RECT_COUNT
#define RM_ARGS_RECT_RREF RM_ARGS_RECT_COUNT
#define RM_ARGHELP_RECT_RREF RM_ARGHELP_RECT_COUNT
#define RM_TYPE_SOLVE_SYSTEM "QQBQB$"
#define RM_ARGS_SOLVE_SYSTEM "a,n,b,work"
#define RM_ARGHELP_SOLVE_SYSTEM                                                          \
    "Matrix entries, whole numbers up to 2^53, n rows and n columns",                    \
        "Number of rows and columns, a whole number",                                    \
        "Right side, n whole numbers up to 2^53", "Scratch bytes, at least 16 * n * (n + 1) + 15"

/* The 18 exact-matrix functions use rm_python_<name> of the header. The result is one row:
 * the primary count, then the numerator and the denominator of each fraction written. */
#define RM_TYPE_SPACE_A "QQBB$"
#define RM_ARGS_SPACE_A "a,rows,columns"
#define RM_ARGHELP_SPACE_A                                                               \
    "Matrix entries, whole numbers up to 2^53", "Number of rows, a whole number",        \
        "Number of columns, a whole number"
#define RM_TYPE_SPACE_POWER "QQBBB$"
#define RM_ARGS_SPACE_POWER "a,rows,columns,p"
#define RM_ARGHELP_SPACE_POWER                                                           \
    RM_ARGHELP_SPACE_A, "The power, a whole number, can be negative"
#define RM_TYPE_SPACE_SIZE "QB$"
#define RM_ARGS_SPACE_SIZE "n"
#define RM_ARGHELP_SPACE_SIZE "Size of the identity matrix, a whole number"
#define RM_TYPE_SPACE_AB "QQBBQ$"
#define RM_ARGS_SPACE_AB "a,rows,columns,b"
#define RM_ARGHELP_SPACE_AB                                                              \
    RM_ARGHELP_SPACE_A, "Second matrix or right side, whole numbers up to 2^53"
#define RM_TYPE_SPACE_AX "QQBBQQ$"
#define RM_ARGS_SPACE_AX "a,rows,columns,b,x"
#define RM_ARGHELP_SPACE_AX                                                              \
    RM_ARGHELP_SPACE_AB, "Trial solution: its numerators, then its denominators, in one range"

/* One line for each UDF: RM_UDF(C function, Excel id, shape, help).
 * The C function is rm_linalgsmall_<name>; the Excel name is LINALGSMALL.<id>; the XLL
 * export is xll_<name>. The shape gives the type text and the argument names. */
RM_UDF(determinant, "DETERMINANT", SQUARE_INTEGER,
       "Exact determinant of a square integer matrix (a number, no unit)")
RM_UDF(rank, "RANK", RECT_COUNT, "Rank of an integer matrix over the rationals (a whole number, no unit)")
RM_UDF(rref, "ECHELON", RECT_RREF,
       "Reduced row echelon form: rank, then numerator and denominator of each entry in one row (no unit)")
RM_UDF(characteristic_polynomial, "POLYNOMIAL", SQUARE_POLYNOMIAL,
       "Characteristic polynomial coefficients, highest power first, in one row (no unit)")
RM_UDF(solve, "SOLVE", SOLVE_SYSTEM,
       "Solution numerators of a linear system, then the common denominator, in one row (no unit)")
RM_UDF(adjugate, "ADJUGATE", SQUARE_ADJUGATE,
       "Adjugate of a square integer matrix, row by row in one row (no unit)")
RM_UDF(inverse, "INVERSE", SPACE_A,
       "Exact inverse of a square integer matrix: count, then numerator and denominator of each entry in one row (no unit)")
RM_UDF(inverse_with_determinant, "INVERSE_DETERMINANT", SPACE_A,
       "Inverse of a square integer matrix, then its determinant, as numerator and denominator pairs in one row (no unit)")
RM_UDF(matrix_power, "POWER", SPACE_POWER,
       "Integer power of a square integer matrix, negative allowed, as pairs in one row (no unit)")
RM_UDF(trace, "TRACE", SPACE_A,
       "Trace of a square integer matrix, as numerator and denominator in one row (no unit)")
RM_UDF(transpose, "TRANSPOSE", SPACE_A,
       "Transpose of an integer matrix, row by row as pairs in one row (no unit)")
RM_UDF(multiply, "MULTIPLY", SPACE_AB,
       "Exact product of two integer matrices, row by row as pairs in one row (no unit)")
RM_UDF(identity, "IDENTITY", SPACE_SIZE,
       "Identity matrix of size n, row by row as pairs in one row (no unit)")
RM_UDF(is_symmetric, "IS_SYMMETRIC", SPACE_A,
       "Whether a square integer matrix is symmetric: the first number is 1 or 0 (no unit)")
RM_UDF(is_positive_definite_exact, "IS_POSITIVE_DEFINITE", SPACE_A,
       "Whether a symmetric integer matrix is positive definite: the first number is 1 or 0 (no unit)")
RM_UDF(nullspace, "NULLSPACE", SPACE_A,
       "Basis of the null space as pairs in one row (no unit)")
RM_UDF(nullspace_integer, "NULLSPACE_INTEGER", SPACE_A,
       "Basis of the null space with whole numbers, as pairs in one row (no unit)")
RM_UDF(column_space, "COLUMN_SPACE", SPACE_A,
       "Basis of the column space, as pairs in one row (no unit)")
RM_UDF(row_space, "ROW_SPACE", SPACE_A,
       "Basis of the row space, as pairs in one row (no unit)")
RM_UDF(rank_nullity, "RANK_NULLITY", SPACE_A,
       "Rank as the first number, then the nullity as a pair in one row (no unit)")
RM_UDF(solve_general, "SOLVE_GENERAL", SPACE_AB,
       "General solution of A x = b: a particular solution and a null space basis, as pairs in one row (no unit)")
RM_UDF(least_squares_exact, "LEAST_SQUARES", SPACE_AB,
       "Exact least squares solution of A x = b, as pairs in one row (no unit)")
RM_UDF(residual_exact, "RESIDUAL", SPACE_AX,
       "Exact residual b - A x, then its squared norm, as pairs in one row (no unit)")
RM_UDF(projection_matrix, "PROJECTION", SPACE_A,
       "Projection matrix onto the column space, as pairs in one row (no unit)")
