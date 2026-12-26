! C-compatible types and calls. See fortran/README.md for buffer rules and examples.
module ricemath_linalg_small
  use, intrinsic :: iso_c_binding
  implicit none
  private
  integer(c_int32_t), parameter, public :: RM_SUCCESS = 0, RM_INVALID_INPUT = 1, RM_LENGTH = 2
  integer(c_int32_t), parameter, public :: RM_OVERFLOW = 3, RM_NULL_POINTER = 4, RM_INTERNAL = 5

  ! The low word holds the unsigned C word as bits. Do not use signed arithmetic on it.
  type, bind(c), public :: rm_linalgsmall_integer
    integer(c_int64_t) :: low, high
  end type
  type, bind(c), public :: rm_linalgsmall_rational
    type(rm_linalgsmall_integer) :: numerator, denominator
  end type
  type, bind(c), public :: rm_linalgsmall_matrix
    type(c_ptr) :: data
    integer(c_size_t) :: len, rows, columns
  end type
  type, bind(c), public :: rm_linalgsmall_input
    type(c_ptr) :: data
    integer(c_size_t) :: len
  end type
  type, bind(c), public :: rm_linalgsmall_buffer
    type(c_ptr) :: data
    integer(c_size_t) :: len
  end type
  type, bind(c), public :: rm_linalgsmall_integers
    type(c_ptr) :: data
    integer(c_size_t) :: len
  end type
  type, bind(c), public :: rm_linalgsmall_rationals
    type(c_ptr) :: data
    integer(c_size_t) :: len
  end type
  type, bind(c), public :: rm_linalgsmall_detail
    integer(c_int32_t) :: kind
    character(kind=c_char) :: argument(32), reason(96)
  end type

  public :: rm_linalgsmall_determinant
  public :: rm_linalgsmall_solve
  public :: rm_linalgsmall_adjugate
  public :: rm_linalgsmall_rank
  public :: rm_linalgsmall_rref
  public :: rm_linalgsmall_characteristic_polynomial
  public :: rm_linalgsmall_inverse
  public :: rm_linalgsmall_inverse_with_determinant
  public :: rm_linalgsmall_matrix_power
  public :: rm_linalgsmall_trace
  public :: rm_linalgsmall_transpose
  public :: rm_linalgsmall_multiply
  public :: rm_linalgsmall_identity
  public :: rm_linalgsmall_is_symmetric
  public :: rm_linalgsmall_is_positive_definite_exact
  public :: rm_linalgsmall_nullspace
  public :: rm_linalgsmall_nullspace_integer
  public :: rm_linalgsmall_column_space
  public :: rm_linalgsmall_row_space
  public :: rm_linalgsmall_rank_nullity
  public :: rm_linalgsmall_solve_general
  public :: rm_linalgsmall_least_squares_exact
  public :: rm_linalgsmall_residual_exact
  public :: rm_linalgsmall_projection_matrix

  interface
    ! Return the exact determinant of square a, including 1 for an empty matrix.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_determinant(a, work, result, detail)
    function rm_linalgsmall_determinant(a, work, result, detail) &
        bind(c, name="rm_linalgsmall_determinant") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_buffer), value :: work
      type(c_ptr), value :: result
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Solve A x = b. Write numerators to out and the positive denominator to result.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_solve(a, b, work, out, result, detail)
    function rm_linalgsmall_solve(a, b, work, out, result, detail) &
        bind(c, name="rm_linalgsmall_solve") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_buffer), value :: work
      type(rm_linalgsmall_integers), value :: out
      type(c_ptr), value :: result
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the adjugate of square a to out, in row order.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_adjugate(a, work, out, detail)
    function rm_linalgsmall_adjugate(a, work, out, detail) &
        bind(c, name="rm_linalgsmall_adjugate") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_buffer), value :: work
      type(rm_linalgsmall_integers), value :: out
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the rational rank of rectangular a to a c_size_t result.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_rank(a, work, result, detail)
    function rm_linalgsmall_rank(a, work, result, detail) &
        bind(c, name="rm_linalgsmall_rank") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_buffer), value :: work
      type(c_ptr), value :: result
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write reduced fractions in row order and the rank to a c_size_t result.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_rref(a, work, out, result, detail)
    function rm_linalgsmall_rref(a, work, out, result, detail) &
        bind(c, name="rm_linalgsmall_rref") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_buffer), value :: work
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: result
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write coefficients of det(x I - A), highest power first, to out.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. Tested in test/fixtures.f90:
    ! status = rm_linalgsmall_characteristic_polynomial(a, work, out, detail)
    function rm_linalgsmall_characteristic_polynomial(a, work, out, detail) &
        bind(c, name="rm_linalgsmall_characteristic_polynomial") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_buffer), value :: work
      type(rm_linalgsmall_integers), value :: out
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the exact inverse of square a to out as fractions, in row order.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_inverse(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_inverse") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the inverse of square a, then the determinant, to out.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_inverse_with_determinant(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_inverse_with_determinant") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write a to the power param (may be negative) to out as fractions.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_matrix_power(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_matrix_power") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the trace of square a to out(1).
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_trace(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_trace") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the transpose of a to out, in row order.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_transpose(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_transpose") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write a times b to out. param is the column count of b; b holds its entries in row order.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_multiply(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_multiply") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the identity matrix of size param to out.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_identity(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_identity") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Set counts(1) to 1 if square a is symmetric, else 0.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_is_symmetric(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_is_symmetric") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Set counts(1) to 1 if square a is positive definite, else 0.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_is_positive_definite_exact(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_is_positive_definite_exact") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write a basis of the null space of a to out as fractions. counts(1) is the nullity.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_nullspace(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_nullspace") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write an integer basis of the null space of a to out. counts(1) is the nullity.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_nullspace_integer(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_nullspace_integer") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write a column space basis of a to out. counts(1) is the rank.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_column_space(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_column_space") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write a row space basis of a to out as fractions. counts(1) is the rank.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_row_space(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_row_space") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Set counts(1) to the rank and out(1) to the nullity of a.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_rank_nullity(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_rank_nullity") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Solve A x = b. Write a particular solution, then the null space basis, to out. counts(1) is the nullity plus 1, or 0 if there is no solution.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_solve_general(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_solve_general") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the exact least squares solution of A x = b to out.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_least_squares_exact(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_least_squares_exact") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write b - A x to out, then its squared norm. x holds the fractions of the trial solution.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_residual_exact(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_residual_exact") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

    ! Write the projection matrix onto the column space of a to out.
    ! Return RM_SUCCESS or a status code. On error, outputs stay unchanged.
    ! Detail may be c_null_ptr. counts(1) is the primary count and counts(2) the number of fractions written.
    ! Tested in test/spaces.f90 and test/errors_spaces.f90.
    function rm_linalgsmall_projection_matrix(a, b, x, param, out, counts, detail) &
        bind(c, name="rm_python_projection_matrix") result(status)
      import
      type(rm_linalgsmall_matrix), value :: a
      type(rm_linalgsmall_input), value :: b
      type(rm_linalgsmall_rationals), value :: x
      integer(c_int64_t), value :: param
      type(rm_linalgsmall_rationals), value :: out
      type(c_ptr), value :: counts
      type(c_ptr), value :: detail
      integer(c_int32_t) :: status
    end function

  end interface
end module
