--  The exact characteristic polynomial of an integer matrix.
--  SPARK_Mode is On for the spec; the body uses checked 128-bit arithmetic.

package Ricemath_Linalg_Small.Polynomial
  with SPARK_Mode => On
is

   procedure Characteristic_Polynomial
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Unit_Result);
   --  Formula: the coefficients of det (x I - A) for the N by N matrix A
   --  (row by row), highest power first, by the method of Faddeev and
   --  LeVerrier. Every division by k is exact. The first coefficient is 1;
   --  for the 0 by 0 matrix the polynomial is 1.
   --  Units: none; A holds integers and the coefficients are integers.
   --  Errors: Length ("a" when A has not N * N items, "work" when Work has
   --  fewer than 2 * N * N, "out" when Output has fewer than N + 1);
   --  Overflow ("characteristic_polynomial") when a product, a sum or a
   --  coefficient does not fit in Int128. Work has no meaning after the call.
   --  Output is unchanged on a Length error and has no meaning after
   --  Overflow.

end Ricemath_Linalg_Small.Polynomial;
