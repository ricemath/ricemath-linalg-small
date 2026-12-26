! Given one invalid input for each function, when it runs, then a status is returned and outputs stay unchanged.
program errors_spaces
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer(c_int64_t), target :: entries(3) = [1_c_int64_t, 2_c_int64_t, 3_c_int64_t]
  type(rm_linalgsmall_rational), target :: fractions(8)
  integer(c_size_t), target :: counts(2)
  type(rm_linalgsmall_detail), target :: detail
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_input) :: b
  type(rm_linalgsmall_rationals) :: x, out
  integer(c_int64_t) :: param
  integer(c_int32_t) :: status
  integer :: op

  do op = 1, 18
    ! The length 3 does not match the 2 by 2 shape: every function rejects it.
    a = rm_linalgsmall_matrix(c_loc(entries), 3_c_size_t, 2_c_size_t, 2_c_size_t)
    b = rm_linalgsmall_input(c_loc(entries), 3_c_size_t)
    x = rm_linalgsmall_rationals(c_null_ptr, 0_c_size_t)
    param = 2_c_int64_t
    if (op == 7) param = -1_c_int64_t
    fractions = rm_linalgsmall_rational(rm_linalgsmall_integer(97_c_int64_t, 0_c_int64_t), &
                                        rm_linalgsmall_integer(1_c_int64_t, 0_c_int64_t))
    counts = 97_c_size_t
    out = rm_linalgsmall_rationals(c_loc(fractions), int(size(fractions), c_size_t))
    status = -1
    select case (op)
    case (1)
      status = rm_linalgsmall_inverse(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (2)
      status = rm_linalgsmall_inverse_with_determinant(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (3)
      status = rm_linalgsmall_matrix_power(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (4)
      status = rm_linalgsmall_trace(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (5)
      status = rm_linalgsmall_transpose(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (6)
      status = rm_linalgsmall_multiply(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (7)
      status = rm_linalgsmall_identity(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (8)
      status = rm_linalgsmall_is_symmetric(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (9)
      status = rm_linalgsmall_is_positive_definite_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (10)
      status = rm_linalgsmall_nullspace(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (11)
      status = rm_linalgsmall_nullspace_integer(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (12)
      status = rm_linalgsmall_column_space(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (13)
      status = rm_linalgsmall_row_space(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (14)
      status = rm_linalgsmall_rank_nullity(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (15)
      status = rm_linalgsmall_solve_general(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (16)
      status = rm_linalgsmall_least_squares_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (17)
      status = rm_linalgsmall_residual_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))
    case (18)
      status = rm_linalgsmall_projection_matrix(a, b, x, param, out, c_loc(counts), c_loc(detail))
    end select
    call require(status == RM_INVALID_INPUT .or. status == RM_LENGTH, 'status of function number')
    call require(detail%kind == status, 'detail status')
    call require(all(fractions%numerator%low == 97_c_int64_t) .and. all(counts == 97_c_size_t), 'outputs unchanged')
  end do
  ! A null out pointer with a nonzero length is rejected too.
  a = rm_linalgsmall_matrix(c_loc(entries), 1_c_size_t, 1_c_size_t, 1_c_size_t)
  out = rm_linalgsmall_rationals(c_null_ptr, 4_c_size_t)
  status = rm_linalgsmall_inverse(a, b, x, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
  call require(status == RM_NULL_POINTER, 'null out pointer')
  print '(A)', 'Fortran space error tests OK'
contains
  subroutine require(ok, message)
    logical, intent(in) :: ok
    character(*), intent(in) :: message
    if (.not. ok) then
      print '(A,1X,I0)', message, op
      error stop 1
    end if
  end subroutine
end program
