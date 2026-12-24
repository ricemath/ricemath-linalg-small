--  Tests of docs/ada.md and ada/alire.toml: every public function has a
--  section, the example code and its output equal the document, and the
--  Alire fields are there. Test code only.

with AUnit;
with AUnit.Simple_Test_Cases;

package Docs_Tests is

   type Test_Case is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String;

   overriding
   procedure Run_Test (T : in out Test_Case);

   function Output_Mismatch (Doc, Want : String) return Natural;
   --  The number of the first line of the expected output block of Doc that
   --  differs from Want, or 0 when they are equal.

end Docs_Tests;
