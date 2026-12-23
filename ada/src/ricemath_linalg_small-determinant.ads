--  The exact determinant of an integer matrix (Rust: src/determinant.rs).
--  SPARK_Mode is On: this unit has no float arithmetic.

package Ricemath_Linalg_Small.Determinant
  with SPARK_Mode => On
is

   procedure Determinant
     (A      : Int64_Array;
      N      : Dimension;
      Work   : in out Int128_Array;
      Result : out Int128_Result);
   --  Formula: the determinant of the N by N matrix A (row by row) by the
   --  fraction-free elimination of Bareiss. Every division is exact and
   --  every step is a minor of A. The 0 by 0 matrix has determinant 1.
   --  Units: none. The entries are integers and the result is exact.
   --  Work holds at least N * N items. Its content after the call has no
   --  meaning.
   --  Errors: Length (name "a") when A has not N * N items; Length (name
   --  "work") when Work has fewer; Overflow (function "determinant") when
   --  N * N or a product of two minors does not fit.

end Ricemath_Linalg_Small.Determinant;
