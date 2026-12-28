/* Made by tools/gen_php.py from the C header. Do not edit. */
typedef struct {
    uint64_t low;
    int64_t high;
} rm_linalgsmall_integer;
typedef struct {
    rm_linalgsmall_integer numerator;
    rm_linalgsmall_integer denominator;
} rm_linalgsmall_rational;
typedef struct {
    const int64_t * data;
    size_t len;
    size_t rows;
    size_t columns;
} rm_linalgsmall_matrix;
typedef struct {
    const int64_t * data;
    size_t len;
} rm_linalgsmall_input;
typedef struct {
    uint8_t * data;
    size_t len;
} rm_linalgsmall_buffer;
typedef struct {
    rm_linalgsmall_integer * data;
    size_t len;
} rm_linalgsmall_integers;
typedef struct {
    rm_linalgsmall_rational * data;
    size_t len;
} rm_linalgsmall_rationals;
typedef struct {
    int32_t kind;
    uint8_t argument[32];
    uint8_t reason[96];
} rm_linalgsmall_detail;
int32_t rm_linalgsmall_determinant(rm_linalgsmall_matrix a, rm_linalgsmall_buffer work, rm_linalgsmall_integer * result, rm_linalgsmall_detail * detail);
int32_t rm_linalgsmall_solve(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_buffer work, rm_linalgsmall_integers out, rm_linalgsmall_integer * result, rm_linalgsmall_detail * detail);
int32_t rm_linalgsmall_adjugate(rm_linalgsmall_matrix a, rm_linalgsmall_buffer work, rm_linalgsmall_integers out, rm_linalgsmall_detail * detail);
int32_t rm_linalgsmall_rank(rm_linalgsmall_matrix a, rm_linalgsmall_buffer work, size_t * result, rm_linalgsmall_detail * detail);
int32_t rm_linalgsmall_rref(rm_linalgsmall_matrix a, rm_linalgsmall_buffer work, rm_linalgsmall_rationals out, size_t * result, rm_linalgsmall_detail * detail);
int32_t rm_linalgsmall_characteristic_polynomial(rm_linalgsmall_matrix a, rm_linalgsmall_buffer work, rm_linalgsmall_integers out, rm_linalgsmall_detail * detail);
int32_t rm_python_inverse(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_inverse_with_determinant(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_matrix_power(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_trace(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_transpose(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_multiply(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_identity(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_is_symmetric(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_is_positive_definite_exact(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_nullspace(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_nullspace_integer(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_column_space(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_row_space(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_rank_nullity(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_solve_general(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_least_squares_exact(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_residual_exact(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
int32_t rm_python_projection_matrix(rm_linalgsmall_matrix a, rm_linalgsmall_input b, rm_linalgsmall_rationals x, int64_t param, rm_linalgsmall_rationals out, size_t * counts, rm_linalgsmall_detail * detail);
