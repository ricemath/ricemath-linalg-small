! Given rejected inputs, when each call runs, then status is returned and execution continues.
program errors
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer(c_int64_t), target :: entries(1) = [2_c_int64_t], rhs(1) = [3_c_int64_t]
  integer(c_int8_t), target :: bytes(256)
  type(rm_linalgsmall_integer), target :: scalar, values(2)
  type(rm_linalgsmall_rational), target :: fractions(1)
  type(rm_linalgsmall_detail), target :: detail
  integer(c_size_t), target :: pivots
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_input) :: b
  type(rm_linalgsmall_buffer) :: work
  type(rm_linalgsmall_integers) :: out
  type(rm_linalgsmall_rationals) :: ratios
  integer(c_int32_t) :: status, expected_status
  integer :: op, failure
  type(c_ptr) :: result, detail_ptr

  do op = 1, 6
    do failure = 1, 8
      a = rm_linalgsmall_matrix(c_loc(entries), 1_c_size_t, 1_c_size_t, 1_c_size_t)
      b = rm_linalgsmall_input(c_loc(rhs), 1_c_size_t)
      work = rm_linalgsmall_buffer(c_loc(bytes), int(size(bytes), c_size_t))
      out = rm_linalgsmall_integers(c_loc(values), 2_c_size_t)
      ratios = rm_linalgsmall_rationals(c_loc(fractions), 1_c_size_t)
      scalar = rm_linalgsmall_integer(97_c_int64_t, 0_c_int64_t)
      values = scalar
      fractions = rm_linalgsmall_rational(scalar, scalar)
      pivots = 97_c_size_t
      result = c_loc(scalar)
      if (op == 4 .or. op == 5) result = c_loc(pivots)
      detail_ptr = c_loc(detail)
      select case (failure)
      case (1)
        a%len = 0
      case (2)
        a%data = c_null_ptr
      case (3)
        work%len = 0
      case (4)
        work%data = c_null_ptr
      case (5)
        a%columns = 2
      case (6)
        if (op == 2) then
          b%len = 0
        else if (op == 3 .or. op == 6) then
          out%len = 0
        else if (op == 5) then
          ratios%len = 0
        else
          result = c_null_ptr
        end if
      case (7)
        ! Given optional detail, when success occurs, then no detail pointer is needed.
        detail_ptr = c_null_ptr
      case (8)
        ! Given empty buffers, when dimensions are zero, then the empty result succeeds.
        a = rm_linalgsmall_matrix(c_null_ptr, 0_c_size_t, 0_c_size_t, 0_c_size_t)
        b = rm_linalgsmall_input(c_null_ptr, 0_c_size_t)
        if (op /= 6) out = rm_linalgsmall_integers(c_null_ptr, 0_c_size_t)
        ratios = rm_linalgsmall_rationals(c_null_ptr, 0_c_size_t)
      end select
      select case (op)
      case (1)
        status = rm_linalgsmall_determinant(a, work, result, detail_ptr)
      case (2)
        status = rm_linalgsmall_solve(a, b, work, out, result, detail_ptr)
      case (3)
        status = rm_linalgsmall_adjugate(a, work, out, detail_ptr)
      case (4)
        status = rm_linalgsmall_rank(a, work, result, detail_ptr)
      case (5)
        status = rm_linalgsmall_rref(a, work, ratios, result, detail_ptr)
      case (6)
        status = rm_linalgsmall_characteristic_polynomial(a, work, out, detail_ptr)
      end select
      if (failure < 7) then
        expected_status = RM_LENGTH
        if (failure == 2 .or. failure == 4) expected_status = RM_NULL_POINTER
        if (failure == 5 .and. op /= 4 .and. op /= 5) expected_status = RM_INVALID_INPUT
        if (failure == 6 .and. (op == 1 .or. op == 4)) expected_status = RM_NULL_POINTER
        call require(status == expected_status, 'invalid input status')
        call require(detail%kind == status, 'detail agrees')
        call require(any(detail%argument == c_null_char), 'argument terminates')
        call require(any(detail%reason == c_null_char), 'reason terminates')
        call require(detail%argument(1) /= c_null_char, 'argument is present')
        call require(detail%reason(1) /= c_null_char, 'reason is present')
        call require(scalar%low == 97 .and. scalar%high == 0, 'scalar preserved')
        call require(pivots == 97, 'rank preserved')
        call require(all(values%low == 97) .and. all(values%high == 0), 'integers preserved')
        call require(fractions(1)%numerator%low == 97, 'fraction preserved')
      else
        call require(status == RM_SUCCESS, 'valid input status')
        if (failure == 8) then
          if (op == 1 .or. op == 2) call require(scalar%low == 1 .and. scalar%high == 0, 'empty scalar')
          if (op == 4 .or. op == 5) call require(pivots == 0, 'empty rank')
          if (op == 6) call require(values(1)%low == 1 .and. values(1)%high == 0, 'empty polynomial')
        end if
      end if
    end do
  end do
  print '(A)', 'Fortran errors and empty shapes OK'
contains
  subroutine require(ok, message)
    logical, intent(in) :: ok
    character(*), intent(in) :: message
    if (.not. ok) then
      print '(A,2(1X,I0))', message, op, failure
      error stop 1
    end if
  end subroutine
end program
