--  Checked 128-bit integer arithmetic: the Rust checked_* methods.
--  SPARK_Mode is On: this unit has no float arithmetic.

package Ricemath_Linalg_Small.Checked
  with SPARK_Mode => On, Pure
is

   procedure Mul (A, B : Int128; R : out Int128; Ok : out Boolean);
   --  R = A * B. Ok is False (and R is 0) when the product does not fit.

   procedure Sub (A, B : Int128; R : out Int128; Ok : out Boolean);
   --  R = A - B. Ok is False (and R is 0) when the difference does not fit.

   procedure Div (A, B : Int128; R : out Int128; Ok : out Boolean);
   --  R = A / B, rounded toward 0. Ok is False (and R is 0) when B is 0 or
   --  the quotient does not fit.

   procedure Neg (A : Int128; R : out Int128; Ok : out Boolean);
   --  R = -A. Ok is False (and R is 0) when A is the least value.

end Ricemath_Linalg_Small.Checked;
