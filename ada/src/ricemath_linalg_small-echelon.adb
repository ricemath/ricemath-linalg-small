--  SPARK_Mode is Off: Constraint_Error on 128-bit overflow is the check.

package body Ricemath_Linalg_Small.Echelon
  with SPARK_Mode => Off
is

   type U128 is mod 2**128;

   Zero : constant Ratio := (Numerator => 0, Denominator => 1);

   function Gcd (A, B : U128) return U128;
   --  The greatest common divisor of two magnitudes.

   function Magnitude (X : Int128) return U128;
   --  The absolute value, including the magnitude of Int128'First.

   function Signed (Mag : U128; Negative : Boolean) return Int128;
   --  A magnitude and sign as Int128.

   function Divide (Value : Int128; Divisor : U128) return Int128;
   --  Divide by a magnitude known to divide Value.

   function Make_Ratio (N, D : Int128) return Ratio;
   --  A reduced fraction with the sign in the numerator.

   function Product (A, B : Ratio; Invert : Boolean) return Ratio;
   --  Multiply fractions, or divide them, with cross cancellation.

   function Difference (A, B : Ratio) return Ratio;
   --  Subtract reduced fractions using the least common denominator.

   function Shape_Overflows (Rows, Columns : Natural) return Boolean;
   --  True when Rows * Columns does not fit in Natural.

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

   function Magnitude (X : Int128) return U128
   is (if X = Int128'First then U128 (2)**127 else U128 (abs X));

   function Signed (Mag : U128; Negative : Boolean) return Int128 is
   begin
      if Negative and then Mag = U128 (2)**127 then
         return Int128'First;
      end if;
      return (if Negative then -Int128 (Mag) else Int128 (Mag));
   end Signed;
   --  Int128 (Mag) and the negation raise Constraint_Error on overflow.

   function Divide (Value : Int128; Divisor : U128) return Int128
   is (Signed (Magnitude (Value) / Divisor, Value < 0));

   function Make_Ratio (N, D : Int128) return Ratio is
      Common : U128;
   begin
      if D = 0 then
         raise Constraint_Error;
      end if;
      if N = 0 then
         return Zero;
      end if;
      Common := Gcd (Magnitude (N), Magnitude (D));
      return
        (Numerator   => Signed (Magnitude (N) / Common, (N < 0) /= (D < 0)),
         Denominator => Int128 (Magnitude (D) / Common));
   end Make_Ratio;

   function Product (A, B : Ratio; Invert : Boolean) return Ratio is
      N     : constant Int128 :=
        (if Invert then B.Denominator else B.Numerator);
      D     : constant Int128 :=
        (if Invert then B.Numerator else B.Denominator);
      Left  : U128;
      Right : U128;
   begin
      if D = 0 then
         raise Constraint_Error;
      end if;
      Left := Gcd (Magnitude (A.Numerator), Magnitude (D));
      Right := Gcd (Magnitude (N), Magnitude (A.Denominator));
      return
        Make_Ratio
          (Divide (A.Numerator, Left) * Divide (N, Right),
           Divide (A.Denominator, Right) * Divide (D, Left));
   end Product;

   function Difference (A, B : Ratio) return Ratio is
      Common      : constant Int128 :=
        Int128 (Gcd (Magnitude (A.Denominator), Magnitude (B.Denominator)));
      Numerator   : constant Int128 :=
        A.Numerator
        * (B.Denominator / Common)
        - B.Numerator * (A.Denominator / Common);
      Cancel      : constant U128 :=
        Gcd (Magnitude (Numerator), Magnitude (Common));
      Denominator : constant Int128 :=
        (A.Denominator / Common) * Divide (B.Denominator, Cancel);
   begin
      return Make_Ratio (Divide (Numerator, Cancel), Denominator);
   end Difference;

   function Shape_Overflows (Rows, Columns : Natural) return Boolean
   is (Rows /= 0 and then Columns > Natural'Last / Rows);

   procedure Rank
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Int128_Array;
      Result  : out Count_Result)
   is
      Overflowed : constant Count_Result :=
        (Ok => False, Failure => Make_Overflow ("rank"));
      Base       : constant Natural := Work'First;
      Size       : Natural;
      Top        : Natural := 0;
      Previous   : Int128 := 1;
      Found      : Integer;
      Pivot      : Int128;
      Factor     : Int128;
      Tmp        : Int128;
   begin
      if Shape_Overflows (Rows, Columns) then
         Result := Overflowed;
         return;
      end if;
      Size := Rows * Columns;
      if A'Length /= Size then
         Result := (Ok => False, Failure => Make_Length ("a", Size, A'Length));
         return;
      end if;
      if Work'Length < Size then
         Result :=
           (Ok => False, Failure => Make_Length ("work", Size, Work'Length));
         return;
      end if;
      if Size = 0 then
         Result := (Ok => True, Value => 0);
         return;
      end if;
      for I in 0 .. Size - 1 loop
         Work (Base + I) := Int128 (A (A'First + I));
      end loop;
      for C in 0 .. Columns - 1 loop
         Found := -1;
         for R in Top .. Rows - 1 loop
            if Work (Base + R * Columns + C) /= 0 then
               Found := R;
               exit;
            end if;
         end loop;
         if Found >= 0 then
            if Found > Top then
               for J in 0 .. Columns - 1 loop
                  Tmp := Work (Base + Top * Columns + J);
                  Work (Base + Top * Columns + J) :=
                    Work (Base + Found * Columns + J);
                  Work (Base + Found * Columns + J) := Tmp;
               end loop;
            end if;
            Pivot := Work (Base + Top * Columns + C);
            for R in Top + 1 .. Rows - 1 loop
               Factor := Work (Base + R * Columns + C);
               for J in C + 1 .. Columns - 1 loop
                  Work (Base + R * Columns + J) :=
                    (Work (Base + R * Columns + J)
                     * Pivot
                     - Factor * Work (Base + Top * Columns + J))
                    / Previous;
               end loop;
               Work (Base + R * Columns + C) := 0;
            end loop;
            Previous := Pivot;
            Top := Top + 1;
            exit when Top = Rows;
         end if;
      end loop;
      Result := (Ok => True, Value => Top);
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Rank;

   procedure Rref
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Output  : in out Ratio_Array;
      Result  : out Count_Result)
   is
      Overflowed : constant Count_Result :=
        (Ok => False, Failure => Make_Overflow ("rref"));
      Base       : constant Natural := Output'First;
      Size       : Natural;
      Pivots     : Natural := 0;
      Found      : Integer;
      Pivot      : Ratio;
      Factor     : Ratio;
      Tmp        : Ratio;
   begin
      if Shape_Overflows (Rows, Columns) then
         Result := Overflowed;
         return;
      end if;
      Size := Rows * Columns;
      if A'Length /= Size then
         Result := (Ok => False, Failure => Make_Length ("a", Size, A'Length));
         return;
      end if;
      if Output'Length < Size then
         Result :=
           (Ok => False, Failure => Make_Length ("out", Size, Output'Length));
         return;
      end if;
      if Size = 0 then
         Result := (Ok => True, Value => 0);
         return;
      end if;
      for I in 0 .. Size - 1 loop
         Output (Base + I) :=
           (Numerator => Int128 (A (A'First + I)), Denominator => 1);
      end loop;
      for C in 0 .. Columns - 1 loop
         Found := -1;
         for R in Pivots .. Rows - 1 loop
            if Output (Base + R * Columns + C).Numerator /= 0 then
               Found := R;
               exit;
            end if;
         end loop;
         if Found >= 0 then
            if Found > Pivots then
               for J in 0 .. Columns - 1 loop
                  Tmp := Output (Base + Pivots * Columns + J);
                  Output (Base + Pivots * Columns + J) :=
                    Output (Base + Found * Columns + J);
                  Output (Base + Found * Columns + J) := Tmp;
               end loop;
            end if;
            Pivot := Output (Base + Pivots * Columns + C);
            for J in C .. Columns - 1 loop
               Output (Base + Pivots * Columns + J) :=
                 Product (Output (Base + Pivots * Columns + J), Pivot, True);
            end loop;
            for R in 0 .. Rows - 1 loop
               Factor := Output (Base + R * Columns + C);
               if R /= Pivots and then Factor.Numerator /= 0 then
                  for J in C + 1 .. Columns - 1 loop
                     Output (Base + R * Columns + J) :=
                       Difference
                         (Output (Base + R * Columns + J),
                          Product
                            (Factor,
                             Output (Base + Pivots * Columns + J),
                             False));
                  end loop;
                  Output (Base + R * Columns + C) := Zero;
               end if;
            end loop;
            Pivots := Pivots + 1;
            exit when Pivots = Rows;
         end if;
      end loop;
      Result := (Ok => True, Value => Pivots);
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Rref;

end Ricemath_Linalg_Small.Echelon;
