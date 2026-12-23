! Given the generated fixtures, when each binding runs, then every result agrees.
program fixtures
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer, parameter :: wide = selected_int_kind(38)
  integer :: unit, ios, count, hits(6), operation, i, n, columns, length, j, slash
  integer(c_int32_t) :: status, expected_status
  integer(c_size_t), target :: pivots
  integer(c_int64_t), target :: entries(4096), rhs(4096)
  integer(c_int8_t), target :: bytes(1048576)
  type(rm_linalgsmall_integer), target :: scalar, values(4096)
  type(rm_linalgsmall_rational), target :: fractions(4096)
  type(rm_linalgsmall_detail), target :: detail
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_input) :: b
  type(rm_linalgsmall_buffer) :: work
  type(rm_linalgsmall_integers) :: out
  type(rm_linalgsmall_rationals) :: ratios
  character(65536) :: line, fields(5), args(3), path
  character(128) :: items(4096)
  integer(wide) :: expected, denominator

  path = '../tests/fixtures/values.tsv'
  if (command_argument_count() > 0) call get_command_argument(1, path)
  open(newunit=unit, file=trim(path), status='old', action='read')
  hits = 0
  work = rm_linalgsmall_buffer(c_loc(bytes), int(size(bytes), c_size_t))
  do
    read(unit, '(A)', iostat=ios) line
    if (ios < 0) exit
    call require(ios == 0, 'read fixture')
    if (line(1:1) == '#' .or. index(line, 'function') == 1) cycle
    call split(trim(line), achar(9), fields, count)
    call require(count == 5, 'five fixture fields')
    call split(trim(fields(2)), ';', args, count)
    read(args(1), *) n
    columns = n
    select case (trim(fields(1)))
    case ('determinant'); operation = 1
    case ('solve'); operation = 2
    case ('adjugate'); operation = 3
    case ('rank'); operation = 4
    case ('rref'); operation = 5
    case ('characteristic_polynomial'); operation = 6
    case default
      error stop 'unknown fixture function'
    end select
    if (operation == 4 .or. operation == 5) then
      read(args(2), *) columns
      call split(trim(args(3)), ',', items, length)
    else
      call split(trim(args(2)), ',', items, length)
    end if
    do i = 1, length
      read(items(i), *) entries(i)
    end do
    a = rm_linalgsmall_matrix(c_loc(entries), int(length, c_size_t), int(n, c_size_t), int(columns, c_size_t))
    if (operation == 2) then
      call split(trim(args(3)), ',', items, count)
      do i = 1, count
        read(items(i), *) rhs(i)
      end do
      b = rm_linalgsmall_input(c_loc(rhs), int(count, c_size_t))
    end if
    scalar = rm_linalgsmall_integer(97_c_int64_t, 0_c_int64_t)
    values = scalar
    fractions = rm_linalgsmall_rational(scalar, scalar)
    pivots = 97_c_size_t
    count = length
    if (operation == 2) count = n
    if (operation == 6) count = n + 1
    out = rm_linalgsmall_integers(c_loc(values), int(count, c_size_t))
    ratios = rm_linalgsmall_rationals(c_loc(fractions), int(length, c_size_t))
    select case (operation)
    case (1)
      status = rm_linalgsmall_determinant(a, work, c_loc(scalar), c_loc(detail))
    case (2)
      status = rm_linalgsmall_solve(a, b, work, out, c_loc(scalar), c_loc(detail))
    case (3)
      status = rm_linalgsmall_adjugate(a, work, out, c_loc(detail))
    case (4)
      status = rm_linalgsmall_rank(a, work, c_loc(pivots), c_loc(detail))
    case (5)
      status = rm_linalgsmall_rref(a, work, ratios, c_loc(pivots), c_loc(detail))
    case (6)
      status = rm_linalgsmall_characteristic_polynomial(a, work, out, c_loc(detail))
    end select
    expected_status = RM_SUCCESS
    if (trim(fields(3)) == 'singular') expected_status = RM_INVALID_INPUT
    if (trim(fields(3)) == 'overflow') expected_status = RM_OVERFLOW
    call require(status == expected_status, 'fixture status: '//trim(fields(1)))
    call require(detail%kind == status, 'detail status')
    hits(operation) = hits(operation) + 1
    if (status /= RM_SUCCESS) then
      call require(number(scalar) == 97, 'error preserves scalar')
      call require(all(values%low == 97) .and. all(values%high == 0), 'error preserves outputs')
      cycle
    end if
    call split(trim(fields(4)), ',', items, count)
    select case (operation)
    case (1, 4)
      read(items(1), *) expected
      if (operation == 1) call require(number(scalar) == expected, 'determinant value')
      if (operation == 4) call require(int(pivots, wide) == expected, 'rank value')
    case (2, 3, 6)
      do i = 1, count
        read(items(i), *) expected
        if (operation == 2 .and. i == count) then
          call require(number(scalar) == expected, 'solution denominator')
        else
          call require(number(values(i)) == expected, 'integer output')
        end if
      end do
    case (5)
      call require(count == length, 'rref length')
      j = 0
      do i = 1, count
        slash = index(items(i), '/')
        denominator = 1
        if (slash == 0) then
          read(items(i), *) expected
        else
          read(items(i)(:slash-1), *) expected
          read(items(i)(slash+1:), *) denominator
        end if
        call require(number(fractions(i)%numerator) == expected, 'rref numerator')
        call require(number(fractions(i)%denominator) == denominator, 'rref denominator')
        if (mod(i-1, max(columns, 1)) == 0) then
          if (any_nonzero(fractions(i:i+columns-1))) j = j + 1
        end if
      end do
      call require(pivots == int(j, c_size_t), 'rref rank')
    end select
  end do
  close(unit)
  call require(all(hits > 0), 'all six functions tested')
  print '(A,6(1X,I0))', 'Fortran fixtures OK:', hits
contains
  subroutine require(ok, message)
    logical, intent(in) :: ok
    character(*), intent(in) :: message
    if (.not. ok) then
      print '(A)', message
      error stop 1
    end if
  end subroutine

  function number(value) result(result)
    type(rm_linalgsmall_integer), intent(in) :: value
    integer(wide) :: result, low
    low = int(ibclr(value%low, 63), wide)
    if (btest(value%low, 63)) low = low + 2_wide**63
    result = int(value%high, wide) * 2_wide**64 + low
  end function

  logical function any_nonzero(row)
    type(rm_linalgsmall_rational), intent(in) :: row(:)
    integer :: k
    any_nonzero = .false.
    do k = 1, size(row)
      if (number(row(k)%numerator) /= 0) any_nonzero = .true.
    end do
  end function

  subroutine split(text, separator, parts, used)
    character(*), intent(in) :: text, separator
    character(*), intent(out) :: parts(:)
    integer, intent(out) :: used
    integer :: start, at
    parts = ''
    used = 0
    if (len(text) == 0) return
    start = 1
    do
      used = used + 1
      call require(used <= size(parts), 'parser capacity')
      at = index(text(start:), separator)
      if (at == 0) then
        parts(used) = text(start:)
        exit
      end if
      parts(used) = text(start:start+at-2)
      start = start + at
      if (start > len(text)) then
        used = used + 1
        exit
      end if
    end do
  end subroutine
end program
