with AUnit.Assertions; use AUnit.Assertions;
with Fixture_Reader;
with Interfaces;
with Replay;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Determinant;
with Ricemath_Linalg_Small.Polynomial;
with Ricemath_Linalg_Small.Solve;

package body Poly_Solve_Tests is

   use type Interfaces.Unsigned_64;

   Fixtures : constant String := "tests/fixtures/values.tsv";

   function Part (Text : String; Index : Positive; Sep : Character)
      return String
   is
      First : Positive := Text'First;
      Count : Positive := 1;
   begin
      for I in Text'Range loop
         if Text (I) = Sep then
            if Count = Index then
               return Text (First .. I - 1);
            end if;
            Count := Count + 1;
            First := I + 1;
         end if;
      end loop;
      return (if Count = Index then Text (First .. Text'Last) else "");
   end Part;

   function Count_Items (Text : String) return Natural is
      N : Natural := 0;
   begin
      if Text = "" then
         return 0;
      end if;
      for C of Text loop
         if C = ',' then
            N := N + 1;
         end if;
      end loop;
      return N + 1;
   end Count_Items;

   function Ints (Text : String) return Int64_Array is
      R : Int64_Array (0 .. Count_Items (Text) - 1);
   begin
      for I in R'Range loop
         R (I) := Int64'Value (Part (Text, I + 1, ','));
      end loop;
      return R;
   end Ints;

   function Wides (Text : String) return Int128_Array is
      R : Int128_Array (0 .. Count_Items (Text) - 1);
   begin
      for I in R'Range loop
         R (I) := Int128'Value (Part (Text, I + 1, ','));
      end loop;
      return R;
   end Wides;

   function Is_Length (R : Unit_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Failure.Kind = Length
       and then R.Failure.Arg_Name (1 .. R.Failure.Arg_Name_Len) = Name);

   function Is_Length (R : Int128_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Failure.Kind = Length
       and then R.Failure.Arg_Name (1 .. R.Failure.Arg_Name_Len) = Name);

   function Is_Overflow (E : Error; Name : String) return Boolean
   is (E.Kind = Overflow
       and then E.Function_Name (1 .. E.Function_Name_Len) = Name);

   --  Fixture replay: characteristic_polynomial.
   procedure Replay_Polynomial (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "characteristic_polynomial");
   begin
      Assert (Natural (Rows.Length) > 50, "polynomial rows");
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            N      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 2, ';'));
            Want   : constant Int128_Array :=
              Wides (Fixture_Reader.Field (Row, 4));
            Work   : Int128_Array (0 .. 2 * N * N);
            Output : Int128_Array (0 .. N) := [others => 7];
            Result : Unit_Result;
         begin
            Assert (Fixture_Reader.Field (Row, 3) = "", "polynomial error");
            Polynomial.Characteristic_Polynomial (A, N, Work, Output, Result);
            Assert (Result.Ok, "polynomial ok " & Args);
            Assert (Output = Want, "polynomial " & Args);
         end;
      end loop;
   end Replay_Polynomial;

   --  Fixture replay: solve (singular rows by kind, out unchanged).
   procedure Replay_Solve (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "solve");
   begin
      Assert (Natural (Rows.Length) > 20, "solve rows");
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            N      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 2, ';'));
            B      : constant Int64_Array := Ints (Part (Args, 3, ';'));
            Kind   : constant String := Fixture_Reader.Field (Row, 3);
            Work   : Int128_Array (0 .. N * (N + 1));
            Output : Int128_Array (0 .. N - 1) := [others => 7];
            Result : Int128_Result;
         begin
            Solve.Solve (A, N, B, Work, Output, Result);
            if Kind = "singular" then
               Assert
                 (not Result.Ok and then Result.Failure.Kind = Singular,
                  "solve singular " & Args);
               Assert (Output = [0 .. N - 1 => 7], "solve out unchanged");
            else
               Assert (Kind = "", "solve error kind " & Kind);
               declare
                  Want : constant Int128_Array :=
                    Wides (Fixture_Reader.Field (Row, 4));
               begin
                  Assert
                    (Result.Ok and then Result.Value = Want (Want'Last),
                     "solve denominator " & Args);
                  Assert
                    (Output = Want (Want'First .. Want'Last - 1),
                     "solve " & Args);
               end;
            end if;
         end;
      end loop;
   end Replay_Solve;

   procedure Replay_Adjugate (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "adjugate");
   begin
      Assert (Natural (Rows.Length) > 40, "adjugate rows");
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            N      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 2, ';'));
            Work   : Int128_Array (0 .. N * N);
            Output : Int128_Array (0 .. N * N - 1) := [others => 0];
            Result : Unit_Result;
         begin
            Assert (Fixture_Reader.Field (Row, 3) = "", "adjugate error");
            Solve.Adjugate (A, N, Work, Output, Result);
            Assert (Result.Ok, "adjugate ok " & Args);
            Assert
              (Output = Wides (Fixture_Reader.Field (Row, 4)),
               "adjugate " & Args);
         end;
      end loop;
   end Replay_Adjugate;

   --  The generator of the Rust tests of this module.
   procedure Next_Value
     (State : in out Interfaces.Unsigned_64;
      Shift : Natural;
      Modulo : Interfaces.Unsigned_64;
      Offset : Int64;
      Value : out Int64) is
   begin
      State := State * 6_364_136_223_846_793_005 + 1_442_695_040_888_963_407;
      Value :=
        Int64 (Interfaces.Shift_Right (State, Shift) mod Modulo) - Offset;
   end Next_Value;

   --  Port of tests/polynomial.rs cayley_hamilton_and_determinant.
   procedure Cayley_Hamilton is
      State : Interfaces.Unsigned_64 := 12345;
   begin
      for N in 0 .. 7 loop
         for Sample in 1 .. 8 loop
            declare
               A      : Int64_Array (0 .. N * N - 1);
               Work   : Int128_Array (0 .. 2 * N * N);
               Cs     : Int128_Array (0 .. N) := [others => 0];
               Dw     : Int128_Array (0 .. N * N);
               Det    : Int128_Result;
               Result : Unit_Result;
               Acc    : Int128_Array (0 .. N * N - 1) := [others => 0];
               Next   : Int128_Array (0 .. N * N - 1);
            begin
               for I in A'Range loop
                  Next_Value (State, 60, 16, 8, A (I));
               end loop;
               Polynomial.Characteristic_Polynomial (A, N, Work, Cs, Result);
               Assert (Result.Ok and then Cs (0) = 1, "leading one");
               Determinant.Determinant (A, N, Dw, Det);
               Assert
                 (Det.Ok
                  and then Cs (N) = (if N mod 2 = 0 then Det.Value
                                     else -Det.Value),
                  "last coefficient" & Sample'Image);
               --  Horner: p(A) = (...(c0 A + c1 I) A + c2 I ...).
               for Coefficient of Cs loop
                  for I in 0 .. N - 1 loop
                     for J in 0 .. N - 1 loop
                        Next (I * N + J) := 0;
                        for K in 0 .. N - 1 loop
                           Next (I * N + J) :=
                             Next (I * N + J)
                             + Acc (I * N + K) * Int128 (A (K * N + J));
                        end loop;
                     end loop;
                  end loop;
                  Acc := Next;
                  for I in 0 .. N - 1 loop
                     Acc (I * N + I) := Acc (I * N + I) + Coefficient;
                  end loop;
               end loop;
               Assert ((for all X of Acc => X = 0), "Cayley-Hamilton");
            end;
         end loop;
      end loop;
   end Cayley_Hamilton;

   --  Port of tests/polynomial.rs input_rules.
   procedure Polynomial_Rules is
      Output : Int128_Array (0 .. 0) := [7];
      Empty  : constant Int64_Array (1 .. 0) := [];
      No_W   : Int128_Array (1 .. 0) := [];
      No_O   : Int128_Array (1 .. 0) := [];
      W8     : Int128_Array (0 .. 7) := [others => 0];
      W7     : Int128_Array (0 .. 6) := [others => 0];
      O3     : Int128_Array (0 .. 2) := [7, 7, 7];
      Result : Unit_Result;
   begin
      Polynomial.Characteristic_Polynomial (Empty, 0, No_W, Output, Result);
      Assert (Result.Ok and then Output (0) = 1, "0 by 0 is 1");
      Polynomial.Characteristic_Polynomial ([1, 2, 3], 2, W8, O3, Result);
      Assert (Is_Length (Result, "a"), "polynomial a");
      Assert
        (Error_Text (Result.Failure) = "a: length 3, expected 4", "a text");
      Polynomial.Characteristic_Polynomial ([1, 1, 1, 1], 2, W7, O3, Result);
      Assert (Is_Length (Result, "work"), "polynomial work");
      Polynomial.Characteristic_Polynomial
        ([1, 1, 1, 1], 2, W8, O3 (0 .. 1), Result);
      Assert (Is_Length (Result, "out"), "polynomial out");
      Assert (O3 = [7, 7, 7], "out unchanged");
      Polynomial.Characteristic_Polynomial (Empty, 0, No_W, No_O, Result);
      Assert (Is_Length (Result, "out"), "empty out");
      Polynomial.Characteristic_Polynomial ([3, 8, 4, 6], 2, W8, O3, Result);
      Assert (Result.Ok and then O3 = [1, -9, -14], "doc example");
   end Polynomial_Rules;

   --  Port of tests/polynomial.rs huge_values_give_an_error_and_no_panic.
   procedure Polynomial_Huge is
      Big    : constant Int64_Array :=
        [Int64'Last, Int64'First, Int64'First, Int64'Last, 1, 1, 1, 1, 1];
      Maxes  : constant Int64_Array (0 .. 99) := [others => Int64'Last];
      Empty  : constant Int64_Array (1 .. 0) := [];
      W18    : Int128_Array (0 .. 17) := [others => 0];
      W200   : Int128_Array (0 .. 199) := [others => 0];
      O4     : Int128_Array (0 .. 3) := [others => 0];
      O11    : Int128_Array (0 .. 10) := [others => 0];
      No_W   : Int128_Array (1 .. 0) := [];
      No_O   : Int128_Array (1 .. 0) := [];
      Result : Unit_Result;
      Name   : constant String := "characteristic_polynomial";
   begin
      Polynomial.Characteristic_Polynomial (Big, 3, W18, O4, Result);
      Assert (not Result.Ok and then Is_Overflow (Result.Failure, Name),
              "huge 3");
      Polynomial.Characteristic_Polynomial (Maxes, 10, W200, O11, Result);
      Assert (not Result.Ok and then Is_Overflow (Result.Failure, Name),
              "huge 10");
      Polynomial.Characteristic_Polynomial
        (Empty, Natural'Last, No_W, No_O, Result);
      Assert (not Result.Ok and then Is_Overflow (Result.Failure, Name),
              "shape overflow");
   end Polynomial_Huge;

   --  Port of tests/solve.rs input_rules.
   procedure Solve_Rules is
      W6     : Int128_Array (0 .. 5) := [others => 0];
      O2     : Int128_Array (0 .. 1) := [others => 0];
      Adj    : Int128_Array (0 .. 3) := [others => 0];
      Empty  : constant Int64_Array (1 .. 0) := [];
      No_W   : Int128_Array (1 .. 0) := [];
      No_O   : Int128_Array (1 .. 0) := [];
      Result : Int128_Result;
      Unit   : Unit_Result;
   begin
      Solve.Solve ([1, 2, 3], 2, [1, 1], W6, O2, Result);
      Assert (Is_Length (Result, "a"), "solve a");
      Solve.Solve ([1, 0, 0, 1], 2, [1], W6, O2, Result);
      Assert (Is_Length (Result, "b"), "solve b");
      Solve.Solve ([1, 0, 0, 1], 2, [1, 1], W6 (0 .. 4), O2, Result);
      Assert (Is_Length (Result, "work"), "solve work");
      Solve.Solve ([1, 0, 0, 1], 2, [1, 1], W6, O2 (0 .. 0), Result);
      Assert (Is_Length (Result, "out"), "solve out");
      Assert
        (Error_Text (Result.Failure) = "out: length 1, expected 2",
         "solve out text");
      Solve.Solve (Empty, 0, Empty, No_W, No_O, Result);
      Assert (Result.Ok and then Result.Value = 1, "solve 0 by 0");
      Solve.Solve ([3, 8, 4, 6], 2, [-14, 3], W6, O2, Result);
      Assert
        (Result.Ok and then Result.Value = 14 and then O2 = [108, -65],
         "solve doc example");
      Solve.Solve (Empty, Natural'Last, Empty, No_W, No_O, Result);
      Assert
        (not Result.Ok and then Is_Overflow (Result.Failure, "solve"),
         "solve shape overflow");
      Solve.Adjugate ([1, 2, 3], 2, W6, Adj, Unit);
      Assert (Is_Length (Unit, "a"), "adjugate a");
      Solve.Adjugate ([1, 1, 1, 1], 2, W6 (0 .. 2), Adj, Unit);
      Assert (Is_Length (Unit, "work"), "adjugate work");
      Solve.Adjugate ([1, 1, 1, 1], 2, W6, Adj (0 .. 2), Unit);
      Assert (Is_Length (Unit, "out"), "adjugate out");
      Solve.Adjugate (Empty, 0, No_W, No_O, Unit);
      Assert (Unit.Ok, "adjugate 0 by 0");
      Solve.Adjugate ([3, 8, 4, 6], 2, W6, Adj, Unit);
      Assert (Unit.Ok and then Adj = [6, -8, -4, 3], "adjugate example");
      Solve.Adjugate (Empty, Natural'Last, No_W, No_O, Unit);
      Assert
        (not Unit.Ok and then Is_Overflow (Unit.Failure, "adjugate"),
         "adjugate shape overflow");
   end Solve_Rules;

   --  Port of tests/solve.rs huge_values_give_an_error_and_no_panic.
   procedure Solve_Huge is
      Big    : constant Int64_Array :=
        [Int64'Last, Int64'First, Int64'First, Int64'Last, 1, 1, 1, 1, 1];
      Wide   : constant Int64_Array :=
        [Int64'Last, 1, 2, 3, 1, Int64'Last - 1, 5, 7,
         2, 3, Int64'Last - 2, 11, 4, 6, 8, Int64'Last - 3];
      W12    : Int128_Array (0 .. 11) := [others => 0];
      W20    : Int128_Array (0 .. 19) := [others => 0];
      W9     : Int128_Array (0 .. 8) := [others => 0];
      O3     : Int128_Array (0 .. 2) := [others => 0];
      O4     : Int128_Array (0 .. 3) := [others => 0];
      O9     : Int128_Array (0 .. 8) := [others => 0];
      Result : Int128_Result;
      Unit   : Unit_Result;
   begin
      Solve.Solve (Big, 3, [Int64'First, Int64'First, Int64'First], W12, O3, Result);
      Solve.Adjugate (Big, 3, W9, O9, Unit);
      Solve.Solve (Wide, 4, [1, 1, 1, 1], W20, O4, Result);
      Assert
        (not Result.Ok and then Is_Overflow (Result.Failure, "solve"),
         "solve overflow");
   end Solve_Huge;

   --  Port of tests/solve.rs properties_for_sizes_up_to_seven.
   procedure Properties is
      State : Interfaces.Unsigned_64 := 99;
   begin
      for N in 1 .. 7 loop
         for Sample in 1 .. 60 loop
            declare
               A      : Int64_Array (0 .. N * N - 1);
               B      : Int64_Array (0 .. N - 1);
               W      : Int128_Array (0 .. N * (N + 1));
               Adj    : Int128_Array (0 .. N * N - 1);
               Output : Int128_Array (0 .. N - 1) := [others => 0];
               Unit   : Unit_Result;
               Result : Int128_Result;
               D      : Int128 := 0;
               S      : Int128;
               G      : Int128;
            begin
               for I in A'Range loop
                  Next_Value (State, 33, 17, 8, A (I));
               end loop;
               for I in B'Range loop
                  Next_Value (State, 33, 17, 8, B (I));
               end loop;
               Solve.Adjugate (A, N, W, Adj, Unit);
               Assert (Unit.Ok, "adjugate ok" & Sample'Image);
               --  A times adjugate (A) is d times the identity.
               for I in 0 .. N - 1 loop
                  for J in 0 .. N - 1 loop
                     S := 0;
                     for K in 0 .. N - 1 loop
                        S := S + Int128 (A (I * N + K)) * Adj (K * N + J);
                     end loop;
                     if I = J then
                        if I = 0 then
                           D := S;
                        end if;
                        Assert (S = D, "same d on the diagonal");
                     else
                        Assert (S = 0, "off diagonal is zero");
                     end if;
                  end loop;
               end loop;
               Solve.Solve (A, N, B, W, Output, Result);
               if not Result.Ok then
                  Assert (Result.Failure.Kind = Singular, "singular kind");
                  Assert (D = 0, "singular has d = 0");
               else
                  Assert (Result.Value > 0, "denominator above 0");
                  for I in 0 .. N - 1 loop
                     S := 0;
                     for K in 0 .. N - 1 loop
                        S := S + Int128 (A (I * N + K)) * Output (K);
                     end loop;
                     Assert (S = Int128 (B (I)) * Result.Value, "A x = b");
                  end loop;
                  G := Result.Value;
                  for X of Output loop
                     declare
                        Y : Int128 := abs X;
                        T : Int128;
                     begin
                        while Y /= 0 loop
                           T := G mod Y;
                           G := Y;
                           Y := T;
                        end loop;
                     end;
                  end loop;
                  Assert (G = 1, "no common factor");
               end if;
            end;
         end loop;
      end loop;
   end Properties;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String
   is (AUnit.Format ("polynomial and solve"));

   overriding
   procedure Run_Test (T : in out Test_Case) is
      pragma Unreferenced (T);
      Table_Read : constant Fixture_Reader.Table :=
        Fixture_Reader.Read (Fixtures);
   begin
      Replay_Polynomial (Table_Read);
      Replay_Solve (Table_Read);
      Replay_Adjugate (Table_Read);
      Cayley_Hamilton;
      Polynomial_Rules;
      Polynomial_Huge;
      Solve_Rules;
      Solve_Huge;
      Properties;
   end Run_Test;

end Poly_Solve_Tests;
