with Ada.Strings.Fixed;
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Fixture_Reader;
with Interfaces;
with Replay;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Determinant;
with Ricemath_Linalg_Small.Echelon;

package body Integer_Tests is

   use Fixture_Reader;

   type Which_Case is
     (Determinant_Replay,
      Determinant_Rules,
      Rank_Replay,
      Rref_Replay,
      Echelon_Rules,
      Echelon_Extremes,
      Echelon_Properties);

   type Integer_Case (Which : Which_Case) is
     new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Integer_Case) return AUnit.Message_String
   is (AUnit.Format (Which_Case'Image (T.Which)));

   overriding
   procedure Run_Test (T : in out Integer_Case);

   function Det_Of
     (A : Int64_Array; N : Dimension; Work : in out Int128_Array)
      return Int128_Result
   is
      R : Int128_Result;
   begin
      Determinant.Determinant (A, N, Work, R);
      return R;
   end Det_Of;

   function Rank_Of
     (A : Int64_Array; R, C : Dimension; Work : in out Int128_Array)
      return Count_Result
   is
      Result : Count_Result;
   begin
      Echelon.Rank (A, R, C, Work, Result);
      return Result;
   end Rank_Of;

   function Rref_Of
     (A : Int64_Array; R, C : Dimension; Output : in out Ratio_Array)
      return Count_Result
   is
      Result : Count_Result;
   begin
      Echelon.Rref (A, R, C, Output, Result);
      return Result;
   end Rref_Of;

   --  Text helpers ---------------------------------------------------

   function Items (Text : String; Sep : Character) return String_Vectors.Vector
   is
      Result : String_Vectors.Vector;
      First  : Positive := Text'First;
   begin
      if Text'Length = 0 then
         return Result;
      end if;
      for I in Text'Range loop
         if Text (I) = Sep then
            Result.Append (Text (First .. I - 1));
            First := I + 1;
         end if;
      end loop;
      Result.Append (Text (First .. Text'Last));
      return Result;
   end Items;

   function To_Int128 (S : String) return Int128 is
      Negative : constant Boolean := S'Length > 0 and then S (S'First) = '-';
      Start    : constant Positive := (if Negative then S'First + 1 else S'First);
      Value    : Int128 := 0;
   begin
      for I in Start .. S'Last loop
         Value := Value * 10 + Int128 (Character'Pos (S (I)) - 48);
      end loop;
      return (if Negative then -Value else Value);
   end To_Int128;

   function To_Ratio (S : String) return Ratio is
      Slash : constant Natural := Ada.Strings.Fixed.Index (S, "/");
   begin
      if Slash = 0 then
         return (Numerator => To_Int128 (S), Denominator => 1);
      end if;
      return
        (Numerator   => To_Int128 (S (S'First .. Slash - 1)),
         Denominator => To_Int128 (S (Slash + 1 .. S'Last)));
   end To_Ratio;

   function To_Matrix (Text : String) return Int64_Array is
      V : constant String_Vectors.Vector := Items (Text, ',');
      R : Int64_Array (0 .. Natural (V.Length) - 1);
   begin
      for I in R'Range loop
         R (I) := Int64 (To_Int128 (V (I + 1)));
      end loop;
      return R;
   end To_Matrix;

   function Is_Error (E : Error; Kind : Error_Kind; Text : String) return Boolean
   is (E.Kind = Kind and then Error_Text (E) = Text);

   function Overflow_Row (E : Error; Name, Wanted : String) return Boolean
   is (Wanted = "overflow"
       and then E.Kind = Overflow
       and then E.Function_Name (1 .. E.Function_Name_Len) = Name);

   --  Replays ----------------------------------------------------------

   procedure Replay_Determinant is
      T : constant Table := Read ("tests/fixtures/values.tsv");
      Rows : constant String_Vectors.Vector := Replay.Rows_Of (T, "determinant");
   begin
      Assert (Natural (Rows.Length) = 82, "determinant row count");
      for Row of Rows loop
         declare
            Args : constant String_Vectors.Vector := Items (Field (Row, 2), ';');
            N    : constant Dimension := Dimension (To_Int128 (Args (1)));
            A    : constant Int64_Array :=
              To_Matrix (if Natural (Args.Length) > 1 then Args (2) else "");
            Work : Int128_Array (0 .. Natural (N * N) - 1);
            Got  : constant Int128_Result :=
              Det_Of (A, N, Work);
         begin
            if Field (Row, 3) /= "" then
               Assert
                 (not Got.Ok
                  and then Overflow_Row (Got.Failure, "determinant", Field (Row, 3)),
                  "error row " & Field (Row, 2));
            else
               Assert (Got.Ok, "unexpected error " & Field (Row, 2));
               Assert (Got.Value = To_Int128 (Field (Row, 4)), "value " & Field (Row, 2));
            end if;
         end;
      end loop;
   end Replay_Determinant;

   procedure Replay_Rank_Rref (Use_Rref : Boolean) is
      T    : constant Table := Read ("tests/fixtures/values.tsv");
      Name : constant String := (if Use_Rref then "rref" else "rank");
      Rows : constant String_Vectors.Vector := Replay.Rows_Of (T, Name);
   begin
      Assert (Natural (Rows.Length) = 101, Name & " row count");
      for Row of Rows loop
         declare
            Args : constant String_Vectors.Vector := Items (Field (Row, 2), ';');
            R    : constant Dimension := Dimension (To_Int128 (Args (1)));
            C    : constant Dimension := Dimension (To_Int128 (Args (2)));
            A    : constant Int64_Array := To_Matrix (Args (3));
            Work : Int128_Array (A'Range);
            Out_M : Ratio_Array (A'Range) := [others => (0, 1)];
            Want : constant Count_Result := Rank_Of (A, R, C, Work);
            Got  : constant Count_Result :=
              (if Use_Rref then Rref_Of (A, R, C, Out_M) else Want);
            Text : constant String := Field (Row, 4);
         begin
            Assert (Field (Row, 3) = "", "no error rows for " & Name);
            Assert (Want.Ok and then Got.Ok, "unexpected error " & Field (Row, 2));
            if Use_Rref then
               declare
                  V : constant String_Vectors.Vector := Items (Text, ',');
               begin
                  Assert (Got.Count = Want.Count, "rank of " & Field (Row, 2));
                  Assert (Natural (V.Length) = A'Length, "length " & Field (Row, 2));
                  for I in A'Range loop
                     Assert (Out_M (I) = To_Ratio (V (I + 1)),
                             "item " & Field (Row, 2));
                  end loop;
               end;
            else
               Assert (Got.Count = Natural (To_Int128 (Text)), "rank " & Field (Row, 2));
            end if;
         end;
      end loop;
   end Replay_Rank_Rref;

   --  Ports of the Rust tests -----------------------------------------

   procedure Determinant_Input_Rules is
      Empty : constant Int64_Array (1 .. 0) := [];
      Work0 : Int128_Array (1 .. 0) := [];
      Work4 : Int128_Array (0 .. 3);
      Work3 : Int128_Array (0 .. 2);
      One   : Int128_Result := Det_Of (Empty, 0, Work0);
      Short : Int128_Result :=
        Det_Of ([1, 2, 3], 2, Work4);
      Small : Int128_Result :=
        Det_Of ([1, 2, 3, 4], 2, Work3);
      Known : Int128_Result :=
        Det_Of ([3, 8, 4, 6], 2, Work4);
      Huge  : Int128_Result :=
        Det_Of (Empty, Dimension'Last, Work0);
   begin
      Assert (One.Ok and then One.Value = 1, "0 by 0 is 1");
      Assert (not Short.Ok and then Is_Error (Short.Failure, Length, "a: length 3, expected 4"),
              "a length");
      Assert (not Small.Ok and then Is_Error (Small.Failure, Length, "work: length 3, expected 4"),
              "work length");
      Assert (Known.Ok and then Known.Value = -14, "doc example");
      Assert (not Huge.Ok
              and then Is_Error (Huge.Failure, Overflow, "determinant: the value does not fit"),
              "size overflow");
   end Determinant_Input_Rules;

   function Both_Overflow (A : Int64_Array; N : Dimension) return Boolean is
      Work  : Int128_Array (0 .. 15);
      Out_M : Ratio_Array (0 .. 15) := [others => (0, 1)];
      R1    : constant Count_Result := Rank_Of (A, N, N, Work);
      R2    : constant Count_Result := Rref_Of (A, N, N, Out_M);
   begin
      return not R1.Ok and then not R2.Ok
        and then Is_Error (R1.Failure, Overflow, "rank: the value does not fit")
        and then Is_Error (R2.Failure, Overflow, "rref: the value does not fit");
   end Both_Overflow;

   procedure Echelon_Input_Rules is
      Ones   : constant Int64_Array := [1, 1, 1, 1, 1, 1, 1];
      Work   : Int128_Array (0 .. 5);
      Out_M  : Ratio_Array (0 .. 6) := [others => (7, 1)];
      Empty  : constant Int64_Array (1 .. 0) := [];
      Work0  : Int128_Array (1 .. 0) := [];
      Out0   : Ratio_Array (1 .. 0) := [];
      R      : Count_Result;
      Shapes : constant array (1 .. 5) of Dimension := [0, 0, 4, Dimension'Last, 0];
      Cols   : constant array (1 .. 5) of Dimension := [0, 3, 0, 0, Dimension'Last];
   begin
      R := Rank_Of (Ones (0 .. 4), 2, 3, Work);
      Assert (not R.Ok and then Is_Error (R.Failure, Length, "a: length 5, expected 6"), "rank a");
      R := Rank_Of (Ones (0 .. 5), 2, 3, Work (0 .. 4));
      Assert (not R.Ok and then Is_Error (R.Failure, Length, "work: length 5, expected 6"), "rank work");
      R := Rref_Of (Ones, 2, 3, Out_M);
      Assert (not R.Ok and then Is_Error (R.Failure, Length, "a: length 7, expected 6"), "rref a");
      R := Rref_Of (Ones (0 .. 5), 2, 3, Out_M (0 .. 4));
      Assert (not R.Ok and then Is_Error (R.Failure, Length, "out: length 5, expected 6"), "rref out");
      Assert ((for all X of Out_M => X = (7, 1)), "output untouched after errors");
      for I in Shapes'Range loop
         R := Rank_Of (Empty, Shapes (I), Cols (I), Work0);
         Assert (R.Ok and then R.Count = 0, "empty rank");
         R := Rref_Of (Empty, Shapes (I), Cols (I), Out0);
         Assert (R.Ok and then R.Count = 0, "empty rref");
      end loop;
      R := Rank_Of (Empty, Dimension'Last, 2, Work0);
      Assert (not R.Ok and then Is_Error (R.Failure, Overflow, "rank: the value does not fit"), "rank size");
      R := Rref_Of (Empty, Dimension'Last, 2, Out0);
      Assert (not R.Ok and then Is_Error (R.Failure, Overflow, "rref: the value does not fit"), "rref size");
      R := Rref_Of ([2, 2, 2, 2, 2, 2], 2, 3, Out_M);
      Assert (R.Ok and then R.Count = 1, "rank one");
      Assert (Out_M (6) = (7, 1), "item after the matrix is untouched");
   end Echelon_Input_Rules;

   procedure Echelon_Extreme_Values is
      Big   : constant Int64 := Int64'Last;
      Out_M : Ratio_Array (0 .. 15) := [others => (0, 1)];
      Work  : Int128_Array (0 .. 15);
      Four  : constant Int64_Array :=
        [Big, 1, 2, 3, 1, Big - 1, 5, 7, 2, 3, Big - 2, 11, 4, 6, 8, Big - 3];
      R     : Count_Result;
   begin
      for N in 1 .. 4 loop
         declare
            A : Int64_Array (0 .. N * N - 1);
         begin
            for I in A'Range loop
               A (I) := (if I mod 3 = 0 then Int64'First else Big);
            end loop;
            R := Rank_Of (A, Dimension (N), Dimension (N), Work);
            Assert (R.Ok or else R.Failure.Kind = Overflow, "rank error kind");
            R := Rref_Of (A, Dimension (N), Dimension (N), Out_M);
            Assert (R.Ok or else R.Failure.Kind = Overflow, "rref error kind");
         end;
      end loop;
      Assert (Both_Overflow (Four, 4), "extreme 4 by 4 overflows");
      R := Rref_Of ([Int64'First, Big], 1, 2, Out_M);
      Assert (R.Ok and then R.Count = 1, "rank of one row");
      Assert (Out_M (1) = (Numerator => -Int128 (Big), Denominator => 2**63),
              "extreme fraction");
   end Echelon_Extreme_Values;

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

   procedure Check_Form (Out_M : Ratio_Array; Columns, Want : Natural) is
      Rows     : constant Natural := Out_M'Length / Columns;
      Previous : Integer := -1;
      Zero_Row : Boolean := False;
      Found    : Natural := 0;
      Lead     : Integer;

      function At_Pos (R, C : Natural) return Ratio is (Out_M (Out_M'First + R * Columns + C));
   begin
      for R in 0 .. Rows - 1 loop
         Lead := -1;
         for C in 0 .. Columns - 1 loop
            Assert (At_Pos (R, C).Denominator > 0, "positive denominator");
            Assert (Gcd (abs At_Pos (R, C).Numerator, At_Pos (R, C).Denominator) = 1,
                    "lowest terms");
            if Lead < 0 and then At_Pos (R, C).Numerator /= 0 then
               Lead := C;
            end if;
         end loop;
         if Lead >= 0 then
            Assert (not Zero_Row, "zero rows come last");
            Assert (Previous < Lead, "pivot columns increase");
            Assert (At_Pos (R, Lead) = (1, 1), "pivot is 1");
            for Other in 0 .. Rows - 1 loop
               Assert (Other = R or else At_Pos (Other, Lead) = (0, 1), "pivot column is clear");
            end loop;
            Previous := Lead;
            Found := Found + 1;
         else
            Zero_Row := True;
         end if;
      end loop;
      Assert (Found = Want, "number of pivots");
   end Check_Form;

   procedure Properties is
      use type Interfaces.Unsigned_64;
      State : Interfaces.Unsigned_64 := 17;
   begin
      for Rows in 1 .. 8 loop
         for Columns in 1 .. 9 loop
            for Sample in 0 .. 11 loop
               declare
                  Size  : constant Natural := Rows * Columns;
                  A     : Int64_Array (0 .. Size - 1);
                  Out_M : Ratio_Array (0 .. Size - 1) := [others => (0, 1)];
                  Twice : Ratio_Array (0 .. Size - 1) := [others => (0, 1)];
                  Ints  : Int64_Array (0 .. Size - 1);
                  Work  : Int128_Array (0 .. Size - 1);
                  Rk    : Count_Result;
                  Rr    : Count_Result;
                  Swap  : Int64;
               begin
                  for I in A'Range loop
                     State := State * 6_364_136_223_846_793_005 + 1;
                     A (I) := Int64 ((State / 2**32) mod 7) - 3;
                  end loop;
                  if Sample mod 3 = 0 then
                     A (0 .. Columns - 1) := [others => 0];
                  end if;
                  if Sample mod 3 = 1 and then Rows > 1 then
                     for C in 0 .. Columns - 1 loop
                        A ((Rows - 1) * Columns + C) := A (C);
                     end loop;
                  end if;
                  Rr := Rref_Of (A, Dimension (Rows), Dimension (Columns), Out_M);
                  Rk := Rank_Of (A, Dimension (Rows), Dimension (Columns), Work);
                  Assert (Rr.Ok and then Rk.Ok and then Rr.Count = Rk.Count, "rank agrees");
                  Check_Form (Out_M, Columns, Rr.Count);
                  --  Scale each row to integers: this keeps its row space.
                  for R in 0 .. Rows - 1 loop
                     declare
                        D : Int128 := 1;
                     begin
                        for C in 0 .. Columns - 1 loop
                           D := D / Gcd (D, Out_M (R * Columns + C).Denominator)
                                * Out_M (R * Columns + C).Denominator;
                        end loop;
                        for C in 0 .. Columns - 1 loop
                           Ints (R * Columns + C) :=
                             Int64 (Out_M (R * Columns + C).Numerator
                                    * (D / Out_M (R * Columns + C).Denominator));
                        end loop;
                     end;
                  end loop;
                  Rk := Rref_Of (Ints, Dimension (Rows), Dimension (Columns), Twice);
                  Assert (Rk.Ok and then Rk.Count = Rr.Count and then Twice = Out_M,
                          "rref is idempotent");
                  for I in 0 .. Size / 2 - 1 loop
                     Swap := A (I);
                     A (I) := A (Size - 1 - I);
                     A (Size - 1 - I) := Swap;
                  end loop;
                  Rk := Rank_Of (A, Dimension (Rows), Dimension (Columns), Work);
                  Assert (Rk.Ok and then Rk.Count = Rr.Count, "rank of the reversed matrix");
               end;
            end loop;
         end loop;
      end loop;
   end Properties;

   overriding
   procedure Run_Test (T : in out Integer_Case) is
   begin
      case T.Which is
         when Determinant_Replay =>
            Replay_Determinant;

         when Determinant_Rules =>
            Determinant_Input_Rules;

         when Rank_Replay =>
            Replay_Rank_Rref (False);

         when Rref_Replay =>
            Replay_Rank_Rref (True);

         when Echelon_Rules =>
            Echelon_Input_Rules;

         when Echelon_Extremes =>
            Echelon_Extreme_Values;

         when Echelon_Properties =>
            Properties;
      end case;
   end Run_Test;

   type Case_Access is access all Integer_Case;

   procedure Add_Tests (S : in out AUnit.Test_Suites.Test_Suite'Class) is
   begin
      for W in Which_Case loop
         declare
            Item : constant Case_Access := new Integer_Case (W);
         begin
            S.Add_Test (AUnit.Simple_Test_Cases.Test_Case_Access (Item));
         end;
      end loop;
   end Add_Tests;

end Integer_Tests;
