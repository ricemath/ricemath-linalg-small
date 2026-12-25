with AUnit.Assertions; use AUnit.Assertions;
with Fixture_Reader;
with Replay;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Spaces; use Ricemath_Linalg_Small.Spaces;

package body Spaces_Tests is

   Fixtures : constant String := "tests/fixtures/spaces.tsv";

   Zero : constant Ratio := (Numerator => 0, Denominator => 1);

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

   function Img (X : Int128) return String is
      S : constant String := Int128'Image (X);
   begin
      return (if S (S'First) = ' ' then S (S'First + 1 .. S'Last) else S);
   end Img;

   function Img (R : Ratio) return String
   is (if R.Denominator = 1
       then Img (R.Numerator)
       else Img (R.Numerator) & "/" & Img (R.Denominator));

   function Joined (V : Ratio_Array; Count : Natural) return String is
      Text : String (1 .. 4096);
      Last : Natural := 0;

      procedure Put (S : String) is
      begin
         Text (Last + 1 .. Last + S'Length) := S;
         Last := Last + S'Length;
      end Put;
   begin
      for I in 0 .. Count - 1 loop
         if I > 0 then
            Put (",");
         end if;
         Put (Img (V (V'First + I)));
      end loop;
      return Text (1 .. Last);
   end Joined;

   function Joined (V : Int128_Array; Count : Natural) return String is
      R : Ratio_Array (0 .. Count - 1);
   begin
      for I in R'Range loop
         R (I) := (Numerator => V (V'First + I), Denominator => 1);
      end loop;
      return Joined (R, Count);
   end Joined;

   function Flat (Text : String) return String is
      R : String := Text;
   begin
      for C of R loop
         if C = '|' then
            C := ',';
         end if;
      end loop;
      return R;
   end Flat;

   function Is_Kind (E : Error; K : Error_Kind) return Boolean
   is (E.Kind = K);

   procedure Replay_Inverse (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "inverse");
   begin
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            N      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 2, ';'));
            Work   : Ratio_Array (0 .. 2 * N * N - 1);
            Output : Ratio_Array (0 .. N * N - 1) := [others => Zero];
            Result : Unit_Result;
         begin
            Inverse (A, N, Work, Output, Result);
            if Fixture_Reader.Field (Row, 3) = "Singular" then
               Assert
                 (not Result.Ok and then Is_Kind (Result.Failure, Singular),
                  "inverse singular " & Args);
            else
               Assert (Result.Ok, "inverse ok " & Args);
               Assert
                 (Joined (Output, N * N) = Fixture_Reader.Field (Row, 4),
                  "inverse " & Args);
            end if;
         end;
      end loop;
   end Replay_Inverse;

   procedure Replay_Nullspace (T : Fixture_Reader.Table) is
      Rn : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "rank_nullity");
      Ns : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "nullspace_integer");
      K  : Natural := 0;
   begin
      Assert (Natural (Rn.Length) = Natural (Ns.Length), "same number of rows");
      for Row of Rn loop
         declare
            Args    : constant String := Fixture_Reader.Field (Row, 2);
            Rows    : constant Natural :=
              Natural'Value (Part (Args, 1, ';'));
            Cols    : constant Natural :=
              Natural'Value (Part (Args, 2, ';'));
            A       : constant Int64_Array := Ints (Part (Args, 3, ';'));
            Iwork   : Int128_Array (0 .. Rows * Cols);
            Rwork   : Ratio_Array (0 .. Rows * Cols);
            Out_I   : Int128_Array (0 .. Cols * Cols) := [others => 0];
            Out_R   : Ratio_Array (0 .. Cols * Cols) := [others => Zero];
            Out_C   : Int64_Array (0 .. Rows * Cols) := [others => 0];
            Got     : Rank_Nullity_Result;
            Count   : Count_Result;
            Want_Ns : constant String :=
              Flat (Fixture_Reader.Field (Ns (Ns.First_Index + K), 4));
         begin
            K := K + 1;
            Rank_Nullity (A, Rows, Cols, Iwork, Got);
            Assert (Got.Ok, "rank_nullity ok");
            declare
               Text : constant String := Fixture_Reader.Field (Row, 4);
               Rank : constant String :=
                 Natural'Image (Got.Rank) (2 .. Natural'Image (Got.Rank)'Last);
               Nul  : constant String :=
                 Natural'Image (Got.Nullity)
                   (2 .. Natural'Image (Got.Nullity)'Last);
            begin
               Assert (Text = Rank & "," & Nul, "rank_nullity " & Args);
            end;
            Nullspace_Integer (A, Rows, Cols, Rwork, Out_I, Count);
            Assert
              (Count.Ok and then Count.Value = Got.Nullity,
               "nullspace_integer count " & Args);
            Assert
              (Joined (Out_I, Count.Value * Cols) = Want_Ns,
               "nullspace_integer " & Args);
            Nullspace (A, Rows, Cols, Rwork, Out_R, Count);
            Assert
              (Count.Ok and then Count.Value = Got.Nullity,
               "nullspace count " & Args);
            for V in 0 .. Count.Value - 1 loop
               for R in 0 .. Rows - 1 loop
                  declare
                     Acc : Ratio := Zero;
                  begin
                     for C in 0 .. Cols - 1 loop
                        Acc :=
                          (Numerator   =>
                             Acc.Numerator * Out_R (V * Cols + C).Denominator
                             + Int128 (A (R * Cols + C))
                               * Out_R (V * Cols + C).Numerator
                               * Acc.Denominator,
                           Denominator =>
                             Acc.Denominator * Out_R (V * Cols + C).Denominator);
                     end loop;
                     Assert (Acc.Numerator = 0, "A v = 0 " & Args);
                  end;
               end loop;
            end loop;
            Column_Space (A, Rows, Cols, Rwork, Out_C, Count);
            Assert (Count.Ok and then Count.Value = Got.Rank, "column space");
            Row_Space (A, Rows, Cols, Rwork, Out_R, Count);
            Assert (Count.Ok and then Count.Value = Got.Rank, "row space");
         end;
      end loop;
   end Replay_Nullspace;

   procedure Replay_Least_Squares (T : Fixture_Reader.Table) is
      Rows_Of : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "least_squares");
   begin
      for Row of Rows_Of loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            Rows   : constant Natural :=
              Natural'Value (Part (Args, 1, ';'));
            Cols   : constant Natural :=
              Natural'Value (Part (Args, 2, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 3, ';'));
            B      : constant Int64_Array := Ints (Part (Args, 4, ';'));
            Gram   : Int64_Array (0 .. Cols * Cols + Cols - 1);
            Work   : Int128_Array (0 .. Cols * (Cols + 2) - 1);
            X      : Ratio_Array (0 .. Cols - 1) := [others => Zero];
            Res    : Ratio_Array (0 .. Rows - 1) := [others => Zero];
            Result : Unit_Result;
            Norm   : Ratio_Result;
            Want   : constant String := Fixture_Reader.Field (Row, 4);
         begin
            Least_Squares_Exact (A, Rows, Cols, B, Gram, Work, X, Result);
            if Fixture_Reader.Field (Row, 3) = "RankDeficient" then
               Assert
                 (not Result.Ok
                  and then Is_Kind (Result.Failure, Rank_Deficient),
                  "rank deficient " & Args);
            else
               Assert (Result.Ok, "least squares ok " & Args);
               Assert (Joined (X, Cols) = Part (Want, 1, '|'), "x " & Args);
               Residual_Exact (A, Rows, Cols, B, X, Res, Norm);
               Assert (Norm.Ok, "residual ok");
               Assert
                 (Joined (Res, Rows) = Part (Want, 2, '|'),
                  "residual " & Args);
               Assert (Img (Norm.Value) = Part (Want, 3, '|'), "norm " & Args);
            end if;
         end;
      end loop;
   end Replay_Least_Squares;

   procedure Replay_Definite (T : Fixture_Reader.Table) is
      Rows : constant Fixture_Reader.String_Vectors.Vector :=
        Replay.Rows_Of (T, "positive_definite");
   begin
      for Row of Rows loop
         declare
            Args   : constant String := Fixture_Reader.Field (Row, 2);
            N      : constant Natural := Natural'Value (Part (Args, 1, ';'));
            A      : constant Int64_Array := Ints (Part (Args, 2, ';'));
            Work   : Ratio_Array (0 .. N * N - 1);
            Result : Boolean_Result;
         begin
            Is_Positive_Definite_Exact (A, N, Work, Result);
            Assert
              (Result.Ok
               and then Result.Value = (Fixture_Reader.Field (Row, 4) = "true"),
               "definite " & Args);
         end;
      end loop;
   end Replay_Definite;

   procedure Hand_Values is
      A      : constant Int64_Array := [1, 2, 3, 4];
      Work   : Ratio_Array (0 .. 19);
      Output : Ratio_Array (0 .. 3) := [others => Zero];
      Det_W  : Int128_Array (0 .. 3);
      Det    : Int128_Result;
      Unit   : Unit_Result;
      Total  : Int128_Result;
      Flag   : Boolean_Result;
      Ints_O : Int64_Array (0 .. 5);
      Wide   : Int128_Array (0 .. 3);
      P      : Ratio_Array (0 .. 2) := [others => Zero];
      Basis  : Ratio_Array (0 .. 5) := [others => Zero];
      Sol    : General_Solution_Result;
      Proj   : Ratio_Array (0 .. 3) := [others => Zero];
      Gram   : Int64_Array (0 .. 0);
   begin
      Inverse_With_Determinant (A, 2, Work, Det_W, Output, Det);
      Assert (Det.Ok and then Det.Value = -2, "determinant");
      Assert (Joined (Output, 4) = "-2,1,3/2,-1/2", "inverse values");
      Matrix_Power ([1, 1, 1, 0], 2, 10, Work, Output, Unit);
      Assert (Unit.Ok and then Output (0) = (89, 1), "fibonacci power");
      Matrix_Power (A, 2, -1, Work, Output, Unit);
      Assert (Unit.Ok and then Img (Output (2)) = "3/2", "negative power");
      Trace (A, 2, Total);
      Assert (Total.Ok and then Total.Value = 5, "trace");
      Transpose ([1, 2, 3, 4, 5, 6], 2, 3, Ints_O, Unit);
      Assert (Unit.Ok and then Ints_O (1) = 4, "transpose");
      Multiply (A, [5, 6, 7, 8], 2, 2, 2, Wide, Unit);
      Assert (Unit.Ok and then Wide (3) = 50, "multiply");
      Identity (2, Ints_O, Unit);
      Assert (Unit.Ok and then Ints_O (0) = 1 and then Ints_O (1) = 0, "identity");
      Is_Symmetric ([1, 2, 2, 1], 2, Flag);
      Assert (Flag.Ok and then Flag.Value, "symmetric");
      Solve_General
        ([1, 2, 3, 2, 4, 6], 2, 3, [6, 12], Work, P, Basis, Sol);
      Assert
        (Sol.Ok and then Sol.Consistent and then Sol.Nullity = 2
         and then P (0) = (6, 1),
         "solve general");
      Solve_General
        ([1, 2, 3, 2, 4, 6], 2, 3, [6, 13], Work, P, Basis, Sol);
      Assert (Sol.Ok and then not Sol.Consistent, "inconsistent");
      Projection_Matrix ([1, 1], 2, 1, Gram, Work, Proj, Unit);
      Assert (Unit.Ok and then Proj (0) = (1, 2), "projection");
   end Hand_Values;

   procedure Invalid_Inputs is
      Work   : Ratio_Array (0 .. 7);
      Output : Ratio_Array (0 .. 3);
      Unit   : Unit_Result;
      Count  : Count_Result;
      Gram   : Int64_Array (0 .. 5);
      Wide   : Int128_Array (0 .. 7);
      Counts : Count_Result;
   begin
      Inverse ([1 .. 0 => 0], 0, Work, Output, Unit);
      Assert
        (not Unit.Ok and then Is_Kind (Unit.Failure, Invalid_Input), "empty");
      Inverse ([1, 2, 3], 2, Work, Output, Unit);
      Assert (not Unit.Ok and then Is_Kind (Unit.Failure, Length), "length");
      Inverse ([1, 2, 2, 4], 2, Work, Output, Unit);
      Assert
        (not Unit.Ok and then Is_Kind (Unit.Failure, Singular), "singular");
      Nullspace ([1 .. 0 => 0], 0, 2, Work, Output, Count);
      Assert
        (not Count.Ok and then Is_Kind (Count.Failure, Invalid_Input),
         "nullspace empty");
      Least_Squares_Exact
        ([1, 1, 2, 2], 2, 2, [1, 2], Gram, Wide, Output, Unit);
      Assert
        (not Unit.Ok and then Is_Kind (Unit.Failure, Rank_Deficient),
         "rank deficient");
      Assert
        (Error_Text ((Kind => Rank_Deficient))
         = "a: the matrix does not have full column rank",
         "rank deficient text");
      Counts := (Ok => True, Value => 0);
      Assert (Counts.Ok, "count");
   end Invalid_Inputs;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String
   is (AUnit.Format ("spaces"));

   overriding
   procedure Run_Test (T : in out Test_Case) is
      pragma Unreferenced (T);
      Table : constant Fixture_Reader.Table := Fixture_Reader.Read (Fixtures);
   begin
      Replay_Inverse (Table);
      Replay_Nullspace (Table);
      Replay_Least_Squares (Table);
      Replay_Definite (Table);
      Hand_Values;
      Invalid_Inputs;
   end Run_Test;

end Spaces_Tests;
