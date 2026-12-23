--  Exact rank and reduced row echelon form of integer matrices
--  (Rust: src/echelon.rs).
--  SPARK_Mode is On: this unit has no float arithmetic.

package Ricemath_Linalg_Small.Echelon
  with SPARK_Mode => On
is

   procedure Rank
     (A       : Int64_Array;
      Rows    : Dimension;
      Columns : Dimension;
      Work    : in out Int128_Array;
      Result  : out Count_Result);
   --  Formula: the rank of the Rows by Columns matrix A (row by row) by
   --  fraction-free elimination: each entry becomes
   --  (x pivot - factor p) / previous, and every division is exact.
   --  Units: none. The entries are integers and the result is exact.
   --  Work holds at least Rows * Columns items. Its content after the call
   --  has no meaning. An empty matrix has rank 0.
   --  Errors: Length (name "a") when A has not Rows * Columns items; Length
   --  (name "work") when Work has fewer; Overflow (function "rank") when
   --  Rows * Columns or an intermediate product does not fit.

   procedure Rref
     (A       : Int64_Array;
      Rows    : Dimension;
      Columns : Dimension;
      Output  : in out Ratio_Array;
      Result  : out Count_Result);
   --  Formula: the reduced row echelon form of the Rows by Columns matrix
   --  A, with exact fractions in lowest terms (positive denominator), and
   --  the rank as the result. Each pivot becomes 1 and the other entries of
   --  its column become 0. Rows of zeros come last.
   --  Units: none. The entries are exact rational numbers.
   --  Output holds at least Rows * Columns items. It is written only after
   --  the length checks pass. An empty matrix has rank 0.
   --  Errors: Length (name "a") when A has not Rows * Columns items; Length
   --  (name "out") when Output has fewer; Overflow (function "rref") when
   --  Rows * Columns or an exact fraction does not fit in 128 bits.

end Ricemath_Linalg_Small.Echelon;
