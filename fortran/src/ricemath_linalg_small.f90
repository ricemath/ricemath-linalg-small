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

  end interface
end module
