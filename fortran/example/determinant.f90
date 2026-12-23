program example
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer(c_int64_t), target :: entries(1) = [2_c_int64_t]
  integer(c_int8_t), target :: bytes(31)
  type(rm_linalgsmall_integer), target :: value
  type(rm_linalgsmall_detail), target :: detail
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_buffer) :: work
  integer(c_int32_t) :: status

  a = rm_linalgsmall_matrix(c_loc(entries), 1_c_size_t, 1_c_size_t, 1_c_size_t)
  work = rm_linalgsmall_buffer(c_loc(bytes), int(size(bytes), c_size_t))
  status = rm_linalgsmall_determinant(a, work, c_loc(value), c_loc(detail))
  if (status == RM_SUCCESS) then
    ! This example's result fits in the signed low word.
    print '(I0)', value%low
  else
    print '(A,I0)', 'Status: ', status
    print '(*(A))', detail%argument
    print '(*(A))', detail%reason
  end if
end program
