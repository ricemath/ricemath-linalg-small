with AUnit.Assertions; use AUnit.Assertions;
with Fixture_Reader;
with Interfaces;
with Replay;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Determinant;
with Ricemath_Linalg_Small.Echelon;

package body Det_Ech_Tests is

   use type Fixture_Reader.String_Vectors.Cursor;

   Fixtures : constant String := "tests/fixtures/values.tsv";

   Zero : constant Ratio := (Numerator => 0, Denominator => 1);
   One  : constant Ratio := (Numerator => 1, Denominator => 1);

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

   function To_Ratio (Text : String) return Ratio is
      D : constant String := Part (Text, 2, '/');
   begin
      return
        (Numerator   => Int128'Value (Part (Text, 1, '/')),
         Denominator => (if D = "" then 1 else Int128'Value (D)));
   end To_Ratio;

   function Run_Det (A : Int64_Array; N : Natural; Size : Natural)
      return Int128_Result
   is
      Work   : Int128_Array (0 .. Size - 1) := [others => 0];
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, N, Work, Result);
      return Result;
   end Run_Det;

   function Run_Rank (A : Int64_Array; R, C, Size : Natural)
      return Count_Result
   is
      Work   : Int128_Array (0 .. Size - 1) := [others => 0];
      Result : Count_Result;
   begin
      Echelon.Rank (A, R, C, Work, Result);
      return Result;
   end Run_Rank;

   function Is_Length (R : Int128_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Failure.Kind = Length
       and then R.Failure.Arg_Name (1 .. R.Failure.Arg_Name_Len) = Name);

   function Is_Length (R : Count_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Failure.Kind = Length
       and then R.Failure.Arg_Name (1 .. R.Failure.Arg_Name_Len) = Name);

   function Is_Overflow (R : Count_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Failure.Kind = Overflow
       and then R.Failure.Function_Name (1 .. R.Failure.Function_Name_Len)
                = Name);

   --  Fixture replay: determinant (error rows by kind).
   procedure Replay_Determinant (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "determinant");
   begin
      Assert (Natural (Rows.Length) > 70, "determinant rows");
      for Row of Rows loop
         declare
            Args : constant String := Fixture_Reader.Field (Row, 2);
            N    : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A    : constant Int64_Array := Ints (Part (Args, 2, ';'));
            Kind : constant String := Fixture_Reader.Field (Row, 3);
            Got  : constant Int128_Result := Run_Det (A, N, N * N);
         begin
            if Kind = "overflow" then
               Assert
                 (not Got.Ok and then Got.Failure.Kind = Overflow,
                  "determinant overflow row");
            else
               Assert (Kind = "", "determinant error kind " & Kind);
               Assert
                 (Got.Ok
                  and then Got.Value
                           = Int128'Value (Fixture_Reader.Field (Row, 4)),
                  "determinant " & Args);
            end if;
         end;
      end loop;
   end Replay_Determinant;

   procedure Replay_Rank (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "rank");
   begin
      Assert (Natural (Rows.Length) > 90, "rank rows");
      for Row of Rows loop
         declare
            Args : constant String := Fixture_Reader.Field (Row, 2);
            R    : constant Natural := Natural'Value (Part (Args, 1, ';'));
            C    : constant Natural := Natural'Value (Part (Args, 2, ';'));
            A    : constant Int64_Array := Ints (Part (Args, 3, ';'));
            Got  : constant Count_Result := Run_Rank (A, R, C, A'Length);
         begin
            Assert (Fixture_Reader.Field (Row, 3) = "", "rank error row");
            Assert
              (Got.Ok
               and then Got.Value
                        = Natural'Value (Fixture_Reader.Field (Row, 4)),
               "rank " & Args);
         end;
      end loop;
   end Replay_Rank;

   procedure Replay_Rref (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "rref");
   begin
      Assert (Natural (Rows.Length) > 90, "rref rows");
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            R      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            C      : constant Natural := Natural'Value (Part (Args, 2, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 3, ';'));
            Value  : constant String := Fixture_Reader.Field (Row, 4);
            Output : Ratio_Array (0 .. A'Length - 1) := [others => Zero];
            Got    : Count_Result;
            Want   : constant Count_Result := Run_Rank (A, R, C, A'Length);
         begin
            Assert (Fixture_Reader.Field (Row, 3) = "", "rref error row");
            Echelon.Rref (A, R, C, Output, Got);
            Assert (Got.Ok and then Want.Ok and then Got.Value = Want.Value,
                    "rref rank " & Args);
            Assert (Count_Items (Value) = A'Length, "rref length " & Args);
            for I in Output'Range loop
               Assert
                 (Output (I) = To_Ratio (Part (Value, I + 1, ',')),
                  "rref item " & Args);
            end loop;
         end;
      end loop;
   end Replay_Rref;

   --  Port of tests/determinant.rs input_rules.
   procedure Determinant_Rules is
      Empty_A    : constant Int64_Array (1 .. 0) := [];
      Empty_Work : Int128_Array (1 .. 0) := [];
      Work4      : Int128_Array (0 .. 3) := [others => 0];
      Work3      : Int128_Array (0 .. 2) := [others => 0];
      Result     : Int128_Result;
   begin
      Determinant.Determinant (Empty_A, 0, Empty_Work, Result);
      Assert (Result.Ok and then Result.Value = 1, "0 by 0 is 1");
      Determinant.Determinant ([1, 2, 3], 2, Work4, Result);
      Assert (Is_Length (Result, "a"), "determinant a length");
      Assert
        (Error_Text (Result.Failure) = "a: length 3, expected 4",
         "determinant a text");
      Determinant.Determinant ([1, 2, 3, 4], 2, Work3, Result);
      Assert (Is_Length (Result, "work"), "determinant work length");
      Determinant.Determinant ([3, 8, 4, 6], 2, Work4, Result);
      Assert (Result.Ok and then Result.Value = -14, "doc example");
      Determinant.Determinant (Empty_A, Natural'Last, Empty_Work, Result);
      Assert
        (not Result.Ok and then Result.Failure.Kind = Overflow,
         "determinant shape overflow");
   end Determinant_Rules;

   --  Port of tests/echelon.rs input_rules_and_empty_shapes.
   procedure Echelon_Rules is
      Work   : Int128_Array (0 .. 5) := [others => 0];
      Output : Ratio_Array (0 .. 6) := [others => (7, 1)];
      Empty  : constant Int64_Array (1 .. 0) := [];
      No_Work : Int128_Array (1 .. 0) := [];
      No_Out  : Ratio_Array (1 .. 0) := [];
      Count  : Count_Result;
      Shapes : constant array (1 .. 5, 1 .. 2) of Natural :=
        [[0, 0], [0, 3], [4, 0], [Natural'Last, 0], [0, Natural'Last]];
   begin
      Echelon.Rank ([1, 1, 1, 1, 1], 2, 3, Work, Count);
      Assert (Is_Length (Count, "a"), "rank a");
      Assert
        (Count.Failure.Expected = 6 and then Count.Failure.Found = 5,
         "rank a sizes");
      Echelon.Rank ([1, 1, 1, 1, 1, 1], 2, 3, Work (0 .. 4), Count);
      Assert (Is_Length (Count, "work"), "rank work");
      Echelon.Rref ([1, 1, 1, 1, 1, 1, 1], 2, 3, Output, Count);
      Assert (Is_Length (Count, "a"), "rref a");
      Echelon.Rref ([1, 1, 1, 1, 1, 1], 2, 3, Output (0 .. 4), Count);
      Assert (Is_Length (Count, "out"), "rref out");
      Assert (Error_Text (Count.Failure) = "out: length 5, expected 6",
              "rref out text");
      Assert (Output = Ratio_Array'[0 .. 6 => (7, 1)], "out unchanged");
      for S in Shapes'Range (1) loop
         Echelon.Rank (Empty, Shapes (S, 1), Shapes (S, 2), No_Work, Count);
         Assert (Count.Ok and then Count.Value = 0, "empty rank");
         Echelon.Rref (Empty, Shapes (S, 1), Shapes (S, 2), No_Out, Count);
         Assert (Count.Ok and then Count.Value = 0, "empty rref");
      end loop;
      Echelon.Rank (Empty, Natural'Last, 2, No_Work, Count);
      Assert (Is_Overflow (Count, "rank"), "rank shape overflow");
      Echelon.Rref (Empty, Natural'Last, 2, No_Out, Count);
      Assert (Is_Overflow (Count, "rref"), "rref shape overflow");
      Echelon.Rref ([2, 2, 2, 2, 2, 2], 2, 3, Output, Count);
      Assert (Count.Ok and then Count.Value = 1, "rref of twos");
      Assert (Output (6) = (7, 1), "extra item unchanged");
   end Echelon_Rules;

   --  Port of tests/echelon.rs extreme_values_return_errors_without_panics.
   procedure Extreme_Values is
      Output : Ratio_Array (0 .. 15) := [others => Zero];
      Work   : Int128_Array (0 .. 15) := [others => 0];
      Count  : Count_Result;
      Big    : constant Int64_Array (0 .. 15) :=
        [Int64'Last, 1, 2, 3, 1, Int64'Last - 1, 5, 7,
         2, 3, Int64'Last - 2, 11, 4, 6, 8, Int64'Last - 3];
   begin
      for N in 1 .. 4 loop
         declare
            A : Int64_Array (0 .. N * N - 1);
         begin
            for I in A'Range loop
               A (I) := (if I mod 3 = 0 then Int64'First else Int64'Last);
            end loop;
            Echelon.Rank (A, N, N, Work, Count);
            Echelon.Rref (A, N, N, Output, Count);
         end;
      end loop;
      Echelon.Rank (Big, 4, 4, Work, Count);
      Assert (Is_Overflow (Count, "rank"), "rank overflow");
      Assert
        (Error_Text (Count.Failure) = "rank: the value does not fit",
         "rank overflow text");
      Echelon.Rref (Big, 4, 4, Output, Count);
      Assert (Is_Overflow (Count, "rref"), "rref overflow");
      Echelon.Rref ([Int64'First, Int64'Last], 1, 2, Output, Count);
      Assert (Count.Ok and then Count.Value = 1, "min max rank");
      Assert
        (Output (1)
         = (Numerator   => -Int128 (Int64'Last),
            Denominator => -Int128 (Int64'First)),
         "min max item");
   end Extreme_Values;

   function Gcd (A, B : Int128) return Int128 is
      X : Int128 := A;
      Y : Int128 := B;
      T : Int128;
   begin
      while Y /= 0 loop
         T := X mod Y;
         X := Y;
         Y := T;
      end loop;
      return X;
   end Gcd;

   --  Port of check_form: pivot order, pivot columns, zero rows, canonical
   --  fractions.
   procedure Check_Form
     (Output : Ratio_Array; Rows, Columns, Expected_Rank : Natural)
   is
      Previous  : Integer := -1;
      Zero_Seen : Boolean := False;
      Found     : Natural := 0;
      Pivot     : Integer;
   begin
      for R in 0 .. Rows - 1 loop
         Pivot := -1;
         for C in 0 .. Columns - 1 loop
            declare
               X : constant Ratio := Output (R * Columns + C);
            begin
               Assert (X.Denominator > 0, "positive denominator");
               Assert (Gcd (abs X.Numerator, X.Denominator) = 1, "reduced");
               if Pivot < 0 and then X.Numerator /= 0 then
                  Pivot := C;
               end if;
            end;
         end loop;
         if Pivot >= 0 then
            Assert (not Zero_Seen, "zero rows last");
            Assert (Previous < Pivot, "pivot order");
            Assert (Output (R * Columns + Pivot) = One, "pivot is one");
            for Other in 0 .. Rows - 1 loop
               if Other /= R then
                  Assert
                    (Output (Other * Columns + Pivot) = Zero, "pivot column");
               end if;
            end loop;
            Previous := Pivot;
            Found := Found + 1;
         else
            Zero_Seen := True;
         end if;
      end loop;
      Assert (Found = Expected_Rank, "rank equals pivots");
   end Check_Form;

   --  Port of rectangular_properties_and_idempotence.
   procedure Properties is
      use type Interfaces.Unsigned_64;
      State : Interfaces.Unsigned_64 := 17;
   begin
      for Rows in 1 .. 8 loop
         for Columns in 1 .. 9 loop
            for Sample in 0 .. 11 loop
               declare
                  Size    : constant Natural := Rows * Columns;
                  A       : Int64_Array (0 .. Size - 1);
                  Output  : Ratio_Array (0 .. Size - 1) := [others => Zero];
                  Twice   : Ratio_Array (0 .. Size - 1) := [others => Zero];
                  Ints_A  : Int64_Array (0 .. Size - 1);
                  Rev     : Int64_Array (0 .. Size - 1);
                  Got     : Count_Result;
                  Again   : Count_Result;
                  Row_Lcm : Int128;
               begin
                  for I in A'Range loop
                     State := State * 6_364_136_223_846_793_005 + 1;
                     A (I) :=
                       Int64 (Interfaces.Shift_Right (State, 32) mod 7) - 3;
                  end loop;
                  if Sample mod 3 = 0 then
                     A (0 .. Columns - 1) := [others => 0];
                  end if;
                  if Sample mod 3 = 1 and then Rows > 1 then
                     for C in 0 .. Columns - 1 loop
                        A ((Rows - 1) * Columns + C) := A (C);
                     end loop;
                  end if;
                  Echelon.Rref (A, Rows, Columns, Output, Got);
                  Assert (Got.Ok, "rref ok");
                  Again := Run_Rank (A, Rows, Columns, Size);
                  Assert (Again.Ok and then Again.Value = Got.Value,
                          "rank equals rref count");
                  Check_Form (Output, Rows, Columns, Got.Value);
                  --  Scale each rational row to integers.
                  for R in 0 .. Rows - 1 loop
                     Row_Lcm := 1;
                     for C in 0 .. Columns - 1 loop
                        declare
                           D : constant Int128 :=
                             Output (R * Columns + C).Denominator;
                        begin
                           Row_Lcm := Row_Lcm / Gcd (Row_Lcm, D) * D;
                        end;
                     end loop;
                     for C in 0 .. Columns - 1 loop
                        declare
                           X : constant Ratio := Output (R * Columns + C);
                        begin
                           Ints_A (R * Columns + C) :=
                             Int64 (X.Numerator * (Row_Lcm / X.Denominator));
                        end;
                     end loop;
                  end loop;
                  Echelon.Rref (Ints_A, Rows, Columns, Twice, Again);
                  Assert (Again.Ok and then Again.Value = Got.Value,
                          "idempotent rank");
                  Assert (Twice = Output, "idempotent form");
                  for I in A'Range loop
                     Rev (I) := A (A'Last - I);
                  end loop;
                  Again := Run_Rank (Rev, Rows, Columns, Size);
                  Assert (Again.Ok and then Again.Value = Got.Value,
                          "rank of reversed");
               end;
            end loop;
         end loop;
      end loop;
   end Properties;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String
   is (AUnit.Format ("determinant and echelon"));

   overriding
   procedure Run_Test (T : in out Test_Case) is
      pragma Unreferenced (T);
      Table_Read : constant Fixture_Reader.Table := Fixture_Reader.Read (Fixtures);
   begin
      Replay_Determinant (Table_Read);
      Replay_Rank (Table_Read);
      Replay_Rref (Table_Read);
      Determinant_Rules;
      Echelon_Rules;
      Extreme_Values;
      Properties;
   end Run_Test;

end Det_Ech_Tests;
