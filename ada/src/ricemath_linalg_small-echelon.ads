--  Exact rank and reduced row echelon form of integer matrices.
--  SPARK_Mode is On for the spec; the body uses checked 128-bit arithmetic.

package Ricemath_Linalg_Small.Echelon
  with SPARK_Mode => On
is

   procedure Rank
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Int128_Array;
      Result  : out Count_Result);
   --  Formula: the rank over the rationals of the Rows by Columns matrix A
   --  (row by row), by integer fraction-free elimination. A matrix with a
   --  dimension of zero has rank zero. Items of Work after the first
   --  Rows * Columns are unchanged; the others have no meaning.
   --  Units: none; A holds integers and the result is a count of rows.
   --  Errors: Length ("a" when A has not Rows * Columns items, "work" when
   --  Work is too short); Overflow ("rank") when the shape does not fit in
   --  Natural or an intermediate value does not fit in Int128.

   procedure Rref
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Output  : in out Ratio_Array;
      Result  : out Count_Result);
   --  Formula: the reduced row echelon form over the rationals of A, written
   --  row by row to Output. The result is the rank. Each entry is reduced and
   --  has a positive denominator; zero is 0/1. Initial values in Output are
   --  ignored and extra items are unchanged. On a Length error Output is
   --  unchanged; on Overflow its entries have no meaning.
   --  Units: none; entries are exact rationals.
   --  Errors: Length ("a" when A has not Rows * Columns items, "out" when
   --  Output is too short); Overflow ("rref") when the shape does not fit in
   --  Natural or an exact intermediate value does not fit in Int128.

   function Product (A, B : Ratio; Invert : Boolean) return Ratio
   with SPARK_Mode => Off;
   --  Multiply reduced fractions, or divide A by B when Invert is True, with
   --  cross cancellation. Raises Constraint_Error when a value does not fit
   --  in Int128 or when the divisor is zero.

   function Difference (A, B : Ratio) return Ratio
   with SPARK_Mode => Off;
   --  Subtract reduced fractions using the least common denominator.
   --  Raises Constraint_Error when a value does not fit in Int128.

end Ricemath_Linalg_Small.Echelon;
