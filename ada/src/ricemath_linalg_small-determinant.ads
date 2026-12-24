--  The exact determinant of an integer matrix.
--  SPARK_Mode is On for the spec; the body uses checked 128-bit arithmetic.

package Ricemath_Linalg_Small.Determinant
  with SPARK_Mode => On
is

   procedure Determinant
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Result : out Int128_Result);
   --  Formula: the Bareiss fraction-free elimination of the N by N matrix A
   --  (row by row). Every division is exact and every step is a minor of A.
   --  The determinant of the 0 by 0 matrix is 1.
   --  Units: none; A holds integers and the result is an integer.
   --  Errors: Length when A has not N * N items ("a") or Work has fewer
   --  ("work"); Overflow ("determinant") when a product of two minors does
   --  not fit in Int128. The content of Work after the call has no meaning.

end Ricemath_Linalg_Small.Determinant;
