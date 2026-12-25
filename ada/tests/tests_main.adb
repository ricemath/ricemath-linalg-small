with Ada.Exceptions;
with Ada.Strings.Fixed;
with AUnit.Assertions; use AUnit.Assertions;
with Fixture_Reader; use Fixture_Reader;
with Replay;
with Det_Ech_Tests;
with Poly_Solve_Tests;
with Spaces_Tests;
with Docs_Tests;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Simple_Test_Cases;
with AUnit.Test_Suites;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Real_Types;
with Ricemath_Linalg_Small.Float_Ops;

procedure Tests_Main is

   package Float_Types is new Ricemath_Linalg_Small.Real_Types (Float);
   package Long_Types is new Ricemath_Linalg_Small.Real_Types (Long_Float);

   package Float_Ops is new Ricemath_Linalg_Small.Float_Ops (Long_Float);
   package Short_Ops is new Ricemath_Linalg_Small.Float_Ops (Float);

   type Case_Type is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Case_Type) return AUnit.Message_String
   is (AUnit.Format ("ricemath_linalg_small"));

   overriding
   procedure Run_Test (T : in out Case_Type);

   overriding
   procedure Run_Test (T : in out Case_Type) is
      pragma Unreferenced (T);
      Cargo_Version : String := "0.1.0";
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
      Assert
        (Error_Text ((Kind => Rank_Deficient))
         = "a: the matrix does not have full column rank",
         "rank deficient");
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
      --  Float helpers.
      Assert (Replay.Within (Float_Ops.Sqrt (4.0), 2.0, 1.0e-12), "sqrt");
      Assert (Float_Ops.Is_Nan (Float_Ops.Sqrt (-1.0)), "sqrt negative");
      Assert (Replay.Within (Float_Ops.Exp (1.0), 2.718281828459045, 1.0e-12),
         "exp");
      Assert (Replay.Within (Float_Ops.Ln (10.0), 2.302585092994046, 1.0e-12),
         "ln");
      Assert (Float_Ops.Is_Infinite (Float_Ops.Ln (0.0)), "ln zero");
      Assert (Float_Ops.Powi (2.0, 10) = 1024.0, "powi");
      Assert (Float_Ops.Powi (2.0, -2) = 0.25, "powi negative");
      Assert (Float_Ops.Is_Finite (1.0) and not Float_Ops.Is_Finite (Float_Ops.Ln (0.0)),
         "finite");
      Assert (Short_Ops.Powi (3.0, 2) = 9.0 and Short_Ops.Is_Nan (Short_Ops.Sqrt (-1.0)),
         "float instance");
   end Run_Test;

   type Fixture_Case is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Fixture_Case) return AUnit.Message_String
   is (AUnit.Format ("fixture reader and replay"));

   overriding
   procedure Run_Test (T : in out Fixture_Case);

   function Raises_With (Text, Part : String) return Boolean is
      Unused : Table;
   begin
      Unused := Parse ("t.tsv", Text);
      return False;
   exception
      when E : Fixture_Error =>
         return
           Ada.Strings.Fixed.Index (Ada.Exceptions.Exception_Message (E), Part)
           > 0;
   end Raises_With;

   procedure Check_Count (T : Table; Function_Name : String; Want : Natural) is
   begin
      Assert
        (Natural (Replay.Rows_Of (T, Function_Name).Length) = Want,
         "row count of " & Function_Name);
   end Check_Count;

   overriding
   procedure Run_Test (T : in out Fixture_Case) is
      pragma Unreferenced (T);
      Tab        : constant Character := ASCII.HT;
      Table_Read : constant Table := Read ("tests/fixtures/values.tsv");
      Zero       : constant Long_Float := 0.0;
   begin
      --  Row counts equal those of the Go reader.
      Assert (Natural (Table_Read.Rows.Length) = 501, "rows");
      Assert (Natural (Table_Read.Columns.Length) = 5, "columns");
      Assert (Column (Table_Read, "value") = 4, "column value");
      Assert (Column (Table_Read, "none") = 0, "column absent");
      Check_Count (Table_Read, "adjugate", 68);
      Check_Count (Table_Read, "characteristic_polynomial", 68);
      Check_Count (Table_Read, "determinant", 82);
      Check_Count (Table_Read, "rank", 101);
      Check_Count (Table_Read, "rref", 101);
      Check_Count (Table_Read, "solve", 81);
      --  Comment lines, CRLF and empty fields.
      declare
         P : constant Table :=
           Parse
             ("t",
              "# c" & ASCII.LF & "a" & Tab & "b" & ASCII.CR & ASCII.LF
              & "1" & Tab & ASCII.LF);
      begin
         Assert (Natural (P.Rows.Length) = 1, "one row");
         Assert (Field (P.Rows (1), 2) = "", "empty field");
      end;
      --  A bad row names its line.
      Assert
        (Raises_With
           ("a" & Tab & "b" & ASCII.LF & "1" & ASCII.LF, "line 2 has 1"),
         "bad row line");
      Assert (Raises_With ("# only" & ASCII.LF, "missing header"), "header");
      Assert (Raises_With ("", "missing header"), "empty");
      --  Floats: nan, infinities.
      Assert (Parse_Float ("1.25") = 1.25, "float");
      Assert (Parse_Float ("inf") > Long_Float'Last, "inf");
      Assert (Parse_Float ("-inf") < -Long_Float'Last, "-inf");
      Assert (Parse_Float ("nan") /= Parse_Float ("nan"), "nan");
      --  Tolerance rule of the replay.
      Assert (Replay.Within (100.0, 100.0 + 1.0e-8, 1.0e-9), "relative");
      Assert (not Replay.Within (100.0, 101.0, 1.0e-9), "outside");
      Assert (Replay.Within (Zero, 1.0e-12, 1.0e-9), "scale floor");
      Assert
        (Replay.Within (Parse_Float ("nan"), Parse_Float ("nan"), 0.0),
         "nan equal");
      Assert
        (Replay.Within (Parse_Float ("inf"), Parse_Float ("inf"), 0.0),
         "inf equal");
   end Run_Test;

   The_Case  : aliased Case_Type;
   Fixture   : aliased Fixture_Case;
   Det_Ech   : aliased Det_Ech_Tests.Test_Case;
   Poly_Solve : aliased Poly_Solve_Tests.Test_Case;
   Spaces     : aliased Spaces_Tests.Test_Case;
   Docs      : aliased Docs_Tests.Test_Case;
   The_Suite : aliased AUnit.Test_Suites.Test_Suite;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
   begin
      --  Unchecked_Access: the case lives as long as the main program.
      The_Suite.Add_Test (The_Case'Unchecked_Access);
      The_Suite.Add_Test (Fixture'Unchecked_Access);
      The_Suite.Add_Test (Det_Ech'Unchecked_Access);
      The_Suite.Add_Test (Poly_Solve'Unchecked_Access);
      The_Suite.Add_Test (Spaces'Unchecked_Access);
      The_Suite.Add_Test (Docs'Unchecked_Access);
      return The_Suite'Unchecked_Access;
   end Suite;

   procedure Run is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Run (Reporter);
end Tests_Main;
