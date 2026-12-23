--  Float helpers over the generic elementary functions.
--  SPARK_Mode is Off: units with float arithmetic are outside the proof.

generic
   type Real is digits <>;
package Ricemath_Linalg_Small.Float_Ops with SPARK_Mode => Off is

   function Pos_Inf return Real;
   --  Positive infinity.

   function Nan return Real;
   --  A value that is not a number.

   function Is_Nan (X : Real) return Boolean;
   --  True when X is not a number.

   function Is_Infinite (X : Real) return Boolean;
   --  True for positive and negative infinity.

   function Is_Finite (X : Real) return Boolean;
   --  True when X is neither a nan nor an infinity.

   function Sqrt (X : Real) return Real;
   --  Square root; a negative X gives nan, as in Rust.

   function Exp (X : Real) return Real;

   function Ln (X : Real) return Real;
   --  Natural logarithm; zero gives -inf and a negative X gives nan.

   function Powi (X : Real; N : Integer) return Real;
   --  X to the integer power N, by repeated multiplication.

end Ricemath_Linalg_Small.Float_Ops;
