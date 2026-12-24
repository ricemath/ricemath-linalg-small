--  Tests of Polynomial and Solve: the fixture replay and ports of the Rust
--  tests. These units use no float, so the Float and Long_Float instances of
--  the library give the same rows. Test code only.

with AUnit;
with AUnit.Simple_Test_Cases;

package Poly_Solve_Tests is

   type Test_Case is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String;

   overriding
   procedure Run_Test (T : in out Test_Case);

end Poly_Solve_Tests;
