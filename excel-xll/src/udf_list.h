/* One line for each UDF: RM_UDF(C function, Excel id, shape, help).
 * The C function is rm_linalgsmall_<name>; the Excel name is LINALGSMALL.<id>; the XLL
 * export is xll_<name>. The shape gives the type text and the argument names. */
RM_UDF(determinant, "DETERMINANT", SQUARE_INTEGER,
       "Exact determinant of a square integer matrix (a number, no unit)")
RM_UDF(rank, "RANK", RECT_COUNT, "Rank of an integer matrix over the rationals (a whole number, no unit)")
