with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Simple_Test_Cases;
with AUnit.Test_Suites;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Real_Types;

procedure Tests_Main is

   package Float_Types is new Ricemath_Linalg_Small.Real_Types (Float);
   package Long_Types is new Ricemath_Linalg_Small.Real_Types (Long_Float);

   type Case_Type is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Case_Type) return AUnit.Message_String
   is (AUnit.Format ("ricemath_linalg_small"));

   overriding
   procedure Run_Test (T : in out Case_Type);

   overriding
   procedure Run_Test (T : in out Case_Type) is
      pragma Unreferenced (T);
      Cargo_Version : String := "0.0.0";
      Zero_Long     : Long_Float := 0.0;
      One_Long      : Long_Float := 1.0;
      Tenth         : Long_Float := 0.1;
   begin
      --  Version equals Cargo.toml.
      Assert (Version = Cargo_Version, "version");
      --  Error texts equal the Rust Display texts.
      Assert
        (Error_Text (Make_Invalid_Input ("n", "must be positive"))
         = "n: must be positive",
         "invalid input");
      Assert
        (Error_Text (Make_Length ("a", 9, 4)) = "a: length 4, expected 9",
         "length");
      Assert
        (Error_Text (Make_Length ("work", 0, 0)) = "work: length 0, expected 0",
         "length zero");
      Assert
        (Error_Text (Make_Overflow ("determinant"))
         = "determinant: the value does not fit",
         "overflow");
      Assert
        (Error_Text ((Kind => Singular)) = "a: the matrix is singular",
         "singular");
      Assert
        (Error_Text ((Kind => Writer_Failed)) = "the writer reported an error",
         "write");
      --  Ratio defaults are 0/1.
      Assert
        (Ratio'(others => <>) = (Numerator => 0, Denominator => 1), "ratio");
      --  Constants are the same for both float types.
      Assert
        (Float_Types.Zero = Float (Zero_Long)
         and Float_Types.One = Float (One_Long),
         "float");
      Assert
        (Long_Types.Zero = Zero_Long and Long_Types.One = One_Long,
         "long float");
      Assert
        (Long_Types.To_Real (Tenth) = Tenth
         and Float_Types.To_Real (Tenth) = Float (Tenth),
         "to_real");
   end Run_Test;

   The_Case  : aliased Case_Type;
   The_Suite : aliased AUnit.Test_Suites.Test_Suite;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
   begin
      --  Unchecked_Access: the case lives as long as the main program.
      The_Suite.Add_Test (The_Case'Unchecked_Access);
      return The_Suite'Unchecked_Access;
   end Suite;

   procedure Run is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Run (Reporter);
end Tests_Main;
