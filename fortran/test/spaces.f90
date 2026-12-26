! Given the rows of tests/fixtures/spaces.tsv, when each binding runs, then every result agrees.
program spaces
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer, parameter :: wide = selected_int_kind(38)
  integer :: unit, ios, count, hits(5), operation, i, n, columns, length, used, k
  integer(c_int32_t) :: status, expected_status
  logical :: exit_case
  integer(c_int64_t), target :: entries(4096), rhs(4096)
  integer(c_size_t), target :: counts(2)
  type(rm_linalgsmall_rational), target :: fractions(4096), solution(4096), second(4096)
  type(rm_linalgsmall_detail), target :: detail
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_input) :: b
  type(rm_linalgsmall_rationals) :: out, trial, nothing
  character(65536) :: line, fields(5), args(4), path, expected_text
  character(128) :: items(4096), got(4096)

  path = '../tests/fixtures/spaces.tsv'
  if (command_argument_count() > 0) call get_command_argument(1, path)
  open(newunit=unit, file=trim(path), status='old', action='read')
  hits = 0
  nothing = rm_linalgsmall_rationals(c_null_ptr, 0_c_size_t)
  do
    read(unit, '(A)', iostat=ios) line
    if (ios < 0) exit
    call require(ios == 0, 'read fixture')
    if (line(1:1) == '#' .or. index(line, 'function') == 1) cycle
    call split(trim(line), achar(9), fields, count)
    call require(count >= 4, 'fixture fields')
    call split(trim(fields(2)), ';', args, count)
    select case (trim(fields(1)))
    case ('inverse'); operation = 1
    case ('rank_nullity'); operation = 2
    case ('nullspace_integer'); operation = 3
    case ('positive_definite'); operation = 4
    case ('least_squares'); operation = 5
    case default
      error stop 'unknown fixture function'
    end select
    read(args(1), *) n
    columns = n
    if (operation == 1 .or. operation == 4) then
      call split(trim(args(2)), ',', items, length)
    else
      read(args(2), *) columns
      call split(trim(args(3)), ',', items, length)
    end if
    do i = 1, length
      read(items(i), *) entries(i)
    end do
    a = rm_linalgsmall_matrix(c_loc(entries), int(length, c_size_t), int(n, c_size_t), int(columns, c_size_t))
    b = rm_linalgsmall_input(c_null_ptr, 0_c_size_t)
    if (operation == 5) then
      call split(trim(args(4)), ',', items, count)
      do i = 1, count
        read(items(i), *) rhs(i)
      end do
      b = rm_linalgsmall_input(c_loc(rhs), int(count, c_size_t))
    end if
    fractions = rm_linalgsmall_rational(rm_linalgsmall_integer(97_c_int64_t, 0_c_int64_t), &
                                        rm_linalgsmall_integer(1_c_int64_t, 0_c_int64_t))
    counts = 0_c_size_t
    out = rm_linalgsmall_rationals(c_loc(fractions), int(size(fractions), c_size_t))
    used = 0
    exit_case = .false.
    select case (operation)
    case (1)
      status = rm_linalgsmall_inverse(a, b, nothing, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
      call collect(fractions, int(counts(2)), got, used)
    case (2)
      status = rm_linalgsmall_rank_nullity(a, b, nothing, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
      got(1) = text(int(counts(1), wide)); got(2) = text(number(fractions(1)%numerator)); used = 2
    case (3)
      status = rm_linalgsmall_nullspace_integer(a, b, nothing, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
      call collect(fractions, int(counts(2)), got, used)
    case (4)
      status = rm_linalgsmall_is_positive_definite_exact(a, b, nothing, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
      got(1) = 'false'
      if (counts(1) == 1_c_size_t) got(1) = 'true'
      used = 1
    case (5)
      status = rm_linalgsmall_least_squares_exact(a, b, nothing, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
      if (status /= RM_SUCCESS) exit_case = .true.
      if (.not. exit_case) call collect(fractions, int(counts(2)), got, used)
      k = used
      if (.not. exit_case) solution(1:k) = fractions(1:k)
      trial = rm_linalgsmall_rationals(c_loc(solution), int(k, c_size_t))
      second = fractions
      out = rm_linalgsmall_rationals(c_loc(second), int(size(second), c_size_t))
      if (.not. exit_case) then
        status = rm_linalgsmall_residual_exact(a, b, trial, 0_c_int64_t, out, c_loc(counts), c_loc(detail))
        call collect(second, int(counts(2)), items, count)
        got(used+1:used+count) = items(1:count)
        used = used + count
      end if
    end select
    expected_status = RM_SUCCESS
    if (len_trim(fields(3)) > 0) expected_status = RM_INVALID_INPUT
    call require(status == expected_status, 'fixture status: '//trim(fields(1)))
    call require(detail%kind == status, 'detail status')
    hits(operation) = hits(operation) + 1
    if (status /= RM_SUCCESS) then
      call require(all(fractions%numerator%low == 97_c_int64_t), 'error preserves outputs')
      cycle
    end if
    expected_text = fields(4)
    do i = 1, len_trim(expected_text)
      if (expected_text(i:i) == '|') expected_text(i:i) = ','
    end do
    call split(trim(expected_text), ',', items, count)
    if (len_trim(expected_text) == 0) count = 0
    call require(count == used, 'result length: '//trim(fields(1)))
    do i = 1, count
      call require(trim(items(i)) == trim(got(i)), 'value: '//trim(fields(1))//' '//trim(items(i))//' '//trim(got(i)))
    end do
  end do
  close(unit)
  call require(all(hits > 0), 'all five fixture functions tested')
  print '(A,5(1X,I0))', 'Fortran space fixtures OK:', hits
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

  function text(value) result(result)
    integer(wide), intent(in) :: value
    character(64) :: result
    write(result, '(I0)') value
  end function

  subroutine collect(values, total, parts, filled)
    type(rm_linalgsmall_rational), intent(in) :: values(:)
    integer, intent(in) :: total
    character(*), intent(out) :: parts(:)
    integer, intent(out) :: filled
    integer :: j
    filled = total
    do j = 1, total
      if (number(values(j)%denominator) == 1) then
        parts(j) = trim(text(number(values(j)%numerator)))
      else
        parts(j) = trim(text(number(values(j)%numerator)))//'/'//trim(text(number(values(j)%denominator)))
      end if
    end do
  end subroutine

  subroutine split(string, separator, parts, count)
    character(*), intent(in) :: string, separator
    character(*), intent(out) :: parts(:)
    integer, intent(out) :: count
    integer :: start, at
    parts = ''
    count = 0
    if (len(string) == 0) return
    start = 1
    do
      count = count + 1
      call require(count <= size(parts), 'parser capacity')
      at = index(string(start:), separator)
      if (at == 0) then
        parts(count) = string(start:)
        exit
      end if
      parts(count) = string(start:start+at-2)
      start = start + at
      if (start > len(string)) then
        count = count + 1
        exit
      end if
    end do
  end subroutine
end program
