--  Tests of the Determinant and Echelon packages: the replay of the fixture
--  rows of determinant, rank and rref, and ports of the Rust tests of
--  tests/determinant.rs and tests/echelon.rs. Test code only.
--
--  These functions use integers only, so there is no f32 variant: the
--  replay is exact and has the same result for every Real instance.

with AUnit.Test_Suites;

package Integer_Tests is

   procedure Add_Tests (S : in out AUnit.Test_Suites.Test_Suite'Class);
   --  Adds the cases of this package to S.

end Integer_Tests;
