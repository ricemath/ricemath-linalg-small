--  Exact inverse, matrix power, null space, column and row space, general
--  solution and exact least squares. All results are exact fractions or
--  integers. The caller gives all work memory: there is no heap use.
--  Matrices are stored row by row; basis vectors follow one after another.
--  SPARK_Mode is On for the spec; the body uses checked 128-bit arithmetic.

package Ricemath_Linalg_Small.Spaces
  with SPARK_Mode => On
is

   type Boolean_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Boolean := False;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  A Boolean or the error of the Rust Result.

   type Ratio_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Ratio;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  A fraction or the error of the Rust Result.

   type Rank_Nullity_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Rank    : Natural := 0;
            Nullity : Natural := 0;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  The rank and the nullity, or the error.

   type General_Solution_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Consistent : Boolean := False;
            Nullity    : Natural := 0;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  When Consistent is False the system has no solution (the Rust value
   --  Inconsistent) and Nullity is 0.

   procedure Inverse
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Ratio_Array;
      Output : in out Ratio_Array;
      Result : out Unit_Result);
   --  Formula: the inverse of the N by N matrix A, from the reduced row
   --  echelon form of [A | I]. Work holds at least 2 * N * N items, Output at
   --  least N * N. Units: none.
   --  Errors: Invalid_Input ("n") for N = 0; Length ("a", "work", "out");
   --  Singular when a pivot is missing; Overflow ("inverse").

   procedure Inverse_With_Determinant
     (A        : Int64_Array;
      N        : Natural;
      Work     : in out Ratio_Array;
      Det_Work : in out Int128_Array;
      Output   : in out Ratio_Array;
      Result   : out Int128_Result);
   --  The inverse as in Inverse, and the determinant of A as the result.
   --  Det_Work holds at least N * N items. Errors: as Inverse and Determinant.

   procedure Matrix_Power
     (A      : Int64_Array;
      N      : Natural;
      Power  : Int64;
      Work   : in out Ratio_Array;
      Output : in out Ratio_Array;
      Result : out Unit_Result);
   --  Formula: A to the integer Power by repeated squaring; a negative Power
   --  uses the inverse. Work holds at least 5 * N * N items, Output at least
   --  N * N. Units: none. Errors: as Inverse.

   procedure Trace
     (A : Int64_Array; N : Natural; Result : out Int128_Result);
   --  The sum of the diagonal of the N by N matrix A.
   --  Errors: Length ("a"); Overflow ("inverse").

   procedure Transpose
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Output  : in out Int64_Array;
      Result  : out Unit_Result);
   --  The transpose of A into Output (Columns by Rows).
   --  Errors: Length ("a", "out"); Overflow ("inverse").

   procedure Multiply
     (A      : Int64_Array;
      B      : Int64_Array;
      R      : Natural;
      K      : Natural;
      C      : Natural;
      Output : in out Int128_Array;
      Result : out Unit_Result);
   --  The product of the R by K matrix A and the K by C matrix B into Output
   --  (R by C). Errors: Length ("a", "b", "out"); Overflow ("inverse").

   procedure Identity
     (N : Natural; Output : in out Int64_Array; Result : out Unit_Result);
   --  The N by N identity matrix into Output.
   --  Errors: Length ("out"); Overflow ("inverse").

   procedure Is_Symmetric
     (A : Int64_Array; N : Natural; Result : out Boolean_Result);
   --  True when the N by N matrix A equals its transpose.
   --  Errors: Length ("a"); Overflow ("inverse").

   procedure Is_Positive_Definite_Exact
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Ratio_Array;
      Result : out Boolean_Result);
   --  True when A is symmetric positive definite: elimination without row
   --  exchange with all pivots above 0. Work holds at least N * N items.
   --  Errors: Invalid_Input ("n") for N = 0; Length; Overflow ("inverse").

   procedure Nullspace
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Count_Result);
   --  A basis of the null space of A: one vector for each free column f, with
   --  1 at f, minus the reduced entry at each pivot column, and 0 elsewhere.
   --  Columns items each. The result is the number of vectors. Work holds at
   --  least Rows * Columns items, Output at least nullity * Columns.
   --  Errors: Invalid_Input ("a") for an empty matrix; Length; Overflow.

   procedure Nullspace_Integer
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Int128_Array;
      Result  : out Count_Result);
   --  The null space basis with whole numbers: each vector times the least
   --  common multiple of its denominators, divided by the greatest common
   --  divisor of its entries. Errors: as Nullspace.

   procedure Column_Space
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Int64_Array;
      Result  : out Count_Result);
   --  The pivot columns of A, Rows items each. The result is the rank.
   --  Output holds at least rank * Rows items. Errors: as Nullspace.

   procedure Row_Space
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Count_Result);
   --  The non-zero rows of the reduced row echelon form, Columns items each.
   --  The result is the rank. Errors: as Nullspace.

   procedure Rank_Nullity
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Int128_Array;
      Result  : out Rank_Nullity_Result);
   --  The rank and the nullity (Columns minus rank). Errors: as Rank.

   procedure Solve_General
     (A          : Int64_Array;
      Rows       : Natural;
      Columns    : Natural;
      B          : Int64_Array;
      Work       : in out Ratio_Array;
      Particular : in out Ratio_Array;
      Output     : in out Ratio_Array;
      Result     : out General_Solution_Result);
   --  The general solution of A x = b: a particular solution (free unknowns
   --  0) in Particular and the null space basis in Output. Work holds at
   --  least Rows * (Columns + 1) items. Errors: as Nullspace, and Length
   --  ("b", "particular").

   procedure Least_Squares_Exact
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      Gram    : in out Int64_Array;
      Work    : in out Int128_Array;
      Output  : in out Ratio_Array;
      Result  : out Unit_Result);
   --  The exact solution of the normal equations A'A x = A'b. Gram holds at
   --  least Columns * Columns + Columns items, Work at least
   --  Columns * (Columns + 2), Output at least Columns. Errors: as Nullspace,
   --  Length ("b", "gram"); Rank_Deficient when A has no full column rank;
   --  Overflow when the normal matrix does not fit in Int64.

   procedure Residual_Exact
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      X       : Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Ratio_Result);
   --  The residual b - A x in Output (Rows items); the result is its squared
   --  norm. Errors: Length ("a", "b", "x", "out"); Overflow ("spaces").

   procedure Projection_Matrix
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Gram    : in out Int64_Array;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Unit_Result);
   --  The matrix A (A'A)^-1 A' (Rows by Rows). Gram holds at least
   --  Columns * Columns items, Work at least 3 * Columns * Columns +
   --  Rows * Columns, Output at least Rows * Rows. Errors: as Nullspace;
   --  Rank_Deficient when A has no full column rank.

end Ricemath_Linalg_Small.Spaces;
