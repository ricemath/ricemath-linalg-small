with Ricemath_Linalg_Small.Checked;

package body Ricemath_Linalg_Small.Echelon
  with SPARK_Mode => On
is

   type U128 is mod 2**128;

   Rank_Error : constant Error := Make_Overflow ("rank");
   Rref_Error : constant Error := Make_Overflow ("rref");
   Zero       : constant Ratio := (Numerator => 0, Denominator => 1);

   function Failed (E : Error) return Count_Result
   is (Ok => False, Failure => E);

   function Clamp (Size : Dimension) return Natural
   is (Natural (Dimension'Min (Size, Dimension (Natural'Last))));
   --  The expected length of an error: Natural holds at most this value.

   function Fits (Rows, Columns : Dimension) return Boolean
   is (Rows = 0 or else Columns <= Dimension'Last / Rows);
   --  True when Rows * Columns does not overflow.

   ----------------------------------------------------------------
   --  Exact integer and fraction helpers. Every failure is the one
   --  Overflow error of Rref, so the helpers only return a flag.
   ----------------------------------------------------------------

   function Magnitude (X : Int128) return U128
   is (if X < 0 then U128 (-(X + 1)) + 1 else U128 (X));

   function Gcd (A, B : U128) return U128;

   procedure Signed
     (Mag : U128; Negative : Boolean; R : out Int128; Ok : out Boolean);

   procedure Divide
     (Value : Int128; Divisor : U128; R : out Int128; Ok : out Boolean);

   procedure Make_Ratio (N, D : Int128; R : out Ratio; Ok : out Boolean);

   procedure Product
     (A, B : Ratio; Invert : Boolean; R : out Ratio; Ok : out Boolean);

   procedure Difference (A, B : Ratio; R : out Ratio; Ok : out Boolean);

   procedure Reduce_Row
     (Output : in out Ratio_Array;
      Row    : Natural;
      Pivot  : Natural;
      C      : Natural;
      Width  : Natural;
      Ok     : out Boolean);

   function Gcd (A, B : U128) return U128 is
      X : U128 := A;
      Y : U128 := B;
      T : U128;
   begin
      while Y /= 0 loop
         T := X mod Y;
         X := Y;
         Y := T;
      end loop;
      return X;
   end Gcd;

   procedure Signed
     (Mag : U128; Negative : Boolean; R : out Int128; Ok : out Boolean) is
   begin
      R := 0;
      Ok := True;
      if Negative and then Mag = 2**127 then
         R := Int128'First;
      elsif Mag > U128 (Int128'Last) then
         Ok := False;
      elsif Negative then
         R := -Int128 (Mag);
      else
         R := Int128 (Mag);
      end if;
   end Signed;

   procedure Divide
     (Value : Int128; Divisor : U128; R : out Int128; Ok : out Boolean) is
   begin
      if Divisor = 0 then
         R := 0;
         Ok := False;
      else
         Signed (Magnitude (Value) / Divisor, Value < 0, R, Ok);
      end if;
   end Divide;

   procedure Make_Ratio (N, D : Int128; R : out Ratio; Ok : out Boolean) is
      Common : U128;
      Den    : U128;
   begin
      R := Zero;
      Ok := D /= 0;
      if Ok and then N /= 0 then
         Common := Gcd (Magnitude (N), Magnitude (D));
         Den := Magnitude (D) / Common;
         Signed (Magnitude (N) / Common, (N < 0) /= (D < 0), R.Numerator, Ok);
         if Ok and then Den > U128 (Int128'Last) then
            Ok := False;
         end if;
         if Ok then
            R.Denominator := Int128 (Den);
         else
            R := Zero;
         end if;
      end if;
   end Make_Ratio;

   procedure Product
     (A, B : Ratio; Invert : Boolean; R : out Ratio; Ok : out Boolean)
   is
      N     : constant Int128 :=
        (if Invert then B.Denominator else B.Numerator);
      D     : constant Int128 :=
        (if Invert then B.Numerator else B.Denominator);
      Left  : U128;
      Right : U128;
      An    : Int128;
      Nn    : Int128;
      Ad    : Int128;
      Dd    : Int128;
      Num   : Int128;
      Den   : Int128;
   begin
      R := Zero;
      if D = 0 then
         Ok := False;
         return;
      end if;
      Left := Gcd (Magnitude (A.Numerator), Magnitude (D));
      Right := Gcd (Magnitude (N), Magnitude (A.Denominator));
      Divide (A.Numerator, Left, An, Ok);
      if Ok then
         Divide (N, Right, Nn, Ok);
      end if;
      if Ok then
         Divide (A.Denominator, Right, Ad, Ok);
      end if;
      if Ok then
         Divide (D, Left, Dd, Ok);
      end if;
      if Ok then
         Checked.Mul (An, Nn, Num, Ok);
      end if;
      if Ok then
         Checked.Mul (Ad, Dd, Den, Ok);
      end if;
      if Ok then
         Make_Ratio (Num, Den, R, Ok);
      end if;
   end Product;

   procedure Difference (A, B : Ratio; R : out Ratio; Ok : out Boolean) is
      Common : constant U128 :=
        Gcd (Magnitude (A.Denominator), Magnitude (B.Denominator));
      C      : Int128;
      Left   : Int128;
      Right  : Int128;
      Num    : Int128;
      Cancel : U128;
      Den    : Int128;
      Part   : Int128;
      Cut    : Int128;
   begin
      R := Zero;
      Ok := Common /= 0 and then Common <= U128 (Int128'Last);
      if not Ok then
         return;
      end if;
      C := Int128 (Common);
      Checked.Mul (A.Numerator, B.Denominator / C, Left, Ok);
      if Ok then
         Checked.Mul (B.Numerator, A.Denominator / C, Right, Ok);
      end if;
      if Ok then
         Checked.Sub (Left, Right, Num, Ok);
      end if;
      if Ok then
         --  Cancel any factor shared with the denominator gcd.
         Cancel := Gcd (Magnitude (Num), Common);
         Divide (B.Denominator, Cancel, Part, Ok);
      end if;
      if Ok then
         Checked.Mul (A.Denominator / C, Part, Den, Ok);
      end if;
      if Ok then
         Divide (Num, Cancel, Cut, Ok);
      end if;
      if Ok then
         Make_Ratio (Cut, Den, R, Ok);
      end if;
   end Difference;

   procedure Reduce_Row
     (Output : in out Ratio_Array;
      Row    : Natural;
      Pivot  : Natural;
      C      : Natural;
      Width  : Natural;
      Ok     : out Boolean)
   is
      Factor : constant Ratio := Output (Output'First + Row * Width + C);
      Prod   : Ratio;
      Diff   : Ratio;
   begin
      --  Row = Row - factor * pivot row, for the columns after C.
      Ok := True;
      if Factor.Numerator = 0 then
         return;
      end if;
      for J in C + 1 .. Width - 1 loop
         Product
           (Factor,
            Output (Output'First + Pivot * Width + J),
            False,
            Prod,
            Ok);
         if Ok then
            Difference
              (Output (Output'First + Row * Width + J), Prod, Diff, Ok);
         end if;
         exit when not Ok;
         Output (Output'First + Row * Width + J) := Diff;
      end loop;
      if Ok then
         Output (Output'First + Row * Width + C) := Zero;
      end if;
   end Reduce_Row;

   ----------------------------------------------------------------
   --  Rank
   ----------------------------------------------------------------

   procedure Rank
     (A       : Int64_Array;
      Rows    : Dimension;
      Columns : Dimension;
      Work    : in out Int128_Array;
      Result  : out Count_Result)
   is
      Size   : Dimension;
      R      : Natural;
      C      : Natural;
      Pivots : Natural := 0;
      Prev   : Int128 := 1;
      Pivot  : Int128;
      Ok     : Boolean;
      Found  : Natural;
      Left   : Int128;
      Right  : Int128;
      Diff   : Int128;

      function Pos (Row, Col : Natural) return Natural
      is (Work'First + Row * C + Col);

      procedure Swap_Rows (R1, R2 : Natural);
      procedure Eliminate (Row, Col : Natural; Done : out Boolean);

      procedure Swap_Rows (R1, R2 : Natural) is
         T : Int128;
      begin
         for J in 0 .. C - 1 loop
            T := Work (Pos (R1, J));
            Work (Pos (R1, J)) := Work (Pos (R2, J));
            Work (Pos (R2, J)) := T;
         end loop;
      end Swap_Rows;

      procedure Eliminate (Row, Col : Natural; Done : out Boolean) is
         Factor : constant Int128 := Work (Pos (Row, Col));
      begin
         Done := True;
         for J in Col + 1 .. C - 1 loop
            Checked.Mul (Work (Pos (Row, J)), Pivot, Left, Done);
            if Done then
               Checked.Mul (Factor, Work (Pos (Pivots, J)), Right, Done);
            end if;
            if Done then
               Checked.Sub (Left, Right, Diff, Done);
            end if;
            if Done then
               Checked.Div (Diff, Prev, Work (Pos (Row, J)), Done);
            end if;
            exit when not Done;
         end loop;
         if Done then
            Work (Pos (Row, Col)) := 0;
         end if;
      end Eliminate;
   begin
      if not Fits (Rows, Columns) then
         Result := Failed (Rank_Error);
         return;
      end if;
      Size := Rows * Columns;
      if Dimension (A'Length) /= Size then
         Result := Failed (Make_Length ("a", Clamp (Size), A'Length));
         return;
      elsif Dimension (Work'Length) < Size then
         Result := Failed (Make_Length ("work", Clamp (Size), Work'Length));
         return;
      elsif Size = 0 then
         Result := (Ok => True, Count => 0);
         return;
      end if;
      R := Natural (Rows);
      C := Natural (Columns);
      for I in 0 .. R * C - 1 loop
         Work (Work'First + I) := Int128 (A (A'First + I));
      end loop;
      for Col in 0 .. C - 1 loop
         Found := R;
         for Row in Pivots .. R - 1 loop
            if Work (Pos (Row, Col)) /= 0 then
               Found := Row;
               exit;
            end if;
         end loop;
         if Found < R then
            if Found > Pivots then
               Swap_Rows (Pivots, Found);
            end if;
            Pivot := Work (Pos (Pivots, Col));
            for Row in Pivots + 1 .. R - 1 loop
               Eliminate (Row, Col, Ok);
               if not Ok then
                  Result := Failed (Rank_Error);
                  return;
               end if;
            end loop;
            Prev := Pivot;
            Pivots := Pivots + 1;
            exit when Pivots = R;
         end if;
      end loop;
      Result := (Ok => True, Count => Pivots);
      return;
   end Rank;

   ----------------------------------------------------------------
   --  Rref
   ----------------------------------------------------------------

   procedure Rref
     (A       : Int64_Array;
      Rows    : Dimension;
      Columns : Dimension;
      Output  : in out Ratio_Array;
      Result  : out Count_Result)
   is
      Size   : Dimension;
      R      : Natural;
      C      : Natural;
      Pivots : Natural := 0;
      Ok     : Boolean;
      Found  : Natural;
      Pivot  : Ratio;
      Scaled : Ratio;

      function Pos (Row, Col : Natural) return Natural
      is (Output'First + Row * C + Col);

      procedure Swap_Rows (R1, R2 : Natural);
      procedure Reduce_All (Col : Natural; Done : out Boolean);

      procedure Swap_Rows (R1, R2 : Natural) is
         T : Ratio;
      begin
         for J in 0 .. C - 1 loop
            T := Output (Pos (R1, J));
            Output (Pos (R1, J)) := Output (Pos (R2, J));
            Output (Pos (R2, J)) := T;
         end loop;
      end Swap_Rows;

      procedure Reduce_All (Col : Natural; Done : out Boolean) is
      begin
         Done := True;
         --  The rows before the pivot row come first, then those after it.
         for Row in 0 .. R - 1 loop
            if Row /= Pivots then
               Reduce_Row (Output, Row, Pivots, Col, C, Done);
               exit when not Done;
            end if;
         end loop;
      end Reduce_All;
   begin
      if not Fits (Rows, Columns) then
         Result := Failed (Rref_Error);
         return;
      end if;
      Size := Rows * Columns;
      if Dimension (A'Length) /= Size then
         Result := Failed (Make_Length ("a", Clamp (Size), A'Length));
         return;
      elsif Dimension (Output'Length) < Size then
         Result := Failed (Make_Length ("out", Clamp (Size), Output'Length));
         return;
      elsif Size = 0 then
         Result := (Ok => True, Count => 0);
         return;
      end if;
      R := Natural (Rows);
      C := Natural (Columns);
      for I in 0 .. R * C - 1 loop
         Output (Output'First + I) :=
           (Numerator => Int128 (A (A'First + I)), Denominator => 1);
      end loop;
      for Col in 0 .. C - 1 loop
         Found := R;
         for Row in Pivots .. R - 1 loop
            if Output (Pos (Row, Col)).Numerator /= 0 then
               Found := Row;
               exit;
            end if;
         end loop;
         if Found < R then
            if Found > Pivots then
               Swap_Rows (Pivots, Found);
            end if;
            Pivot := Output (Pos (Pivots, Col));
            --  Scale the pivot row so that its pivot is 1.
            for J in Col .. C - 1 loop
               Product (Output (Pos (Pivots, J)), Pivot, True, Scaled, Ok);
               if not Ok then
                  Result := Failed (Rref_Error);
                  return;
               end if;
               Output (Pos (Pivots, J)) := Scaled;
            end loop;
            Reduce_All (Col, Ok);
            if not Ok then
               Result := Failed (Rref_Error);
               return;
            end if;
            Pivots := Pivots + 1;
            exit when Pivots = R;
         end if;
      end loop;
      Result := (Ok => True, Count => Pivots);
      return;
   end Rref;

end Ricemath_Linalg_Small.Echelon;
