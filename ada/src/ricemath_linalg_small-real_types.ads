--  The float type of the numeric units. Instances: Float and Long_Float.
--  SPARK_Mode is Off: units with float arithmetic are outside the proof.
generic
   type Real is digits <>;
package Ricemath_Linalg_Small.Real_Types
  with SPARK_Mode => Off
is

   Zero : constant Real := 0.0;
   One  : constant Real := 1.0;

   function To_Real (X : Long_Float) return Real
   is (Real (X));
   --  A constant that Rust builds from an f64 is Real (C64).

end Ricemath_Linalg_Small.Real_Types;
