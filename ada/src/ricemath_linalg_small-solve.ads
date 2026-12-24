--  The exact solution of a linear system and the adjugate matrix.
--  SPARK_Mode is On for the spec; the body uses checked 128-bit arithmetic.

package Ricemath_Linalg_Small.Solve
  with SPARK_Mode => On
is

   procedure Solve
     (A      : Int64_Array;
      N      : Natural;
      B      : Int64_Array;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Int128_Result);
   --  Formula: the solution of A x = b for the N by N matrix A (row by row),
   --  by fraction-free Gauss-Jordan elimination of A with b added as a last
   --  column. The numerators go to the first N items of Output. The result
   --  is the common denominator: above 0, with no common factor with the
   --  numerators, so x(i) = Output(i) / denominator. For N = 0 it is 1.
   --  Units: none; A and B hold integers.
   --  Errors: Length ("a", "b", "work" with N * (N + 1) items, "out" with
   --  N items, in this order); Singular when the determinant of A is 0;
   --  Overflow ("solve") when an exact intermediate value does not fit in
   --  Int128. Work has no meaning after the call. Output is unchanged on an
   --  error, except after an Overflow in the last step.

   procedure Adjugate
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Unit_Result);
   --  Formula: the transpose of the matrix of cofactors of the N by N matrix
   --  A, row by row, so that A * adjugate (A) is det (A) times the identity.
   --  It exists for a singular matrix too. For N = 1 it is 1; for N = 0 it
   --  has no items.
   --  Units: none; A holds integers and the result is integers.
   --  Errors: Length ("a" with N * N items, "work" and "out" with at least
   --  N * N); Overflow ("adjugate") when an exact intermediate value does
   --  not fit in Int128. Work has no meaning after the call. Output has no
   --  meaning after an error.

end Ricemath_Linalg_Small.Solve;
