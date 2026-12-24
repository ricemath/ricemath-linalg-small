--  SPARK_Mode is Off: Constraint_Error on 128-bit overflow is the check.

with Interfaces;

package body Ricemath_Linalg_Small.Solve
  with SPARK_Mode => Off
is

   use type Interfaces.Unsigned_128;

   subtype U128 is Interfaces.Unsigned_128;

   function Length_Error
     (Name : String; Expected, Found : Natural) return Int128_Result
   is (Ok => False, Failure => Make_Length (Name, Expected, Found));

   function Unsigned_Abs (X : Int128) return U128
   is (if X < 0 then U128 (-(X + 1)) + 1 else U128 (X));
   --  The magnitude of X; it fits for Int128'First too.

   function Gcd (A, B : U128) return U128;
   --  The greatest common divisor.

   procedure Eliminate
     (Work     : in out Int128_Array;
      Row      : Natural;
      Pivot_At : Natural;
      Width    : Natural;
      K        : Natural;
      Previous : Int128);
   --  One fraction-free step on one row.

   procedure Bring_Pivot
     (Work  : in out Int128_Array;
      N     : Natural;
      Width : Natural;
      K     : Natural;
      Found : out Boolean);
   --  Moves a row with a non-zero item in column K to row K.

   procedure Normalize
     (Work     : in out Int128_Array;
      N        : Natural;
      Previous : Int128;
      Divisor  : out Int128;
      Sign     : out Int128);
   --  Divides the last column by its common factor with the determinant.

   procedure Determinant_In_Place
     (Work : in out Int128_Array; N : Natural; Value : out Int128);
   --  The Bareiss determinant of the matrix at the start of Work.

   procedure Fill_Minor
     (A                  : Int64_Array;
      N                  : Natural;
      Work               : in out Int128_Array;
      Skip_Row, Skip_Col : Natural);
   --  The minor of A without one row and one column.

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

   procedure Eliminate
     (Work     : in out Int128_Array;
      Row      : Natural;
      Pivot_At : Natural;
      Width    : Natural;
      K        : Natural;
      Previous : Int128)
   is
      --  One fraction-free step on one row:
      --  r[j] = (r[j] pivot - r[k] p[j]) / previous.
      Base   : constant Natural := Work'First;
      Pivot  : constant Int128 := Work (Base + Pivot_At * Width + K);
      Factor : constant Int128 := Work (Base + Row * Width + K);
   begin
      for J in 0 .. Width - 1 loop
         Work (Base + Row * Width + J) :=
           (Work (Base + Row * Width + J)
            * Pivot
            - Factor * Work (Base + Pivot_At * Width + J))
           / Previous;
      end loop;
   end Eliminate;

   procedure Bring_Pivot
     (Work  : in out Int128_Array;
      N     : Natural;
      Width : Natural;
      K     : Natural;
      Found : out Boolean)
   is
      --  Moves a row with a non-zero item in column K to row K (from row K
      --  down).
      Base : constant Natural := Work'First;
      Row  : Integer := -1;
      Tmp  : Int128;
   begin
      for R in K .. N - 1 loop
         if Work (Base + R * Width + K) /= 0 then
            Row := R;
            exit;
         end if;
      end loop;
      Found := Row >= 0;
      if Row > K then
         for J in 0 .. Width - 1 loop
            Tmp := Work (Base + K * Width + J);
            Work (Base + K * Width + J) := Work (Base + Row * Width + J);
            Work (Base + Row * Width + J) := Tmp;
         end loop;
      end if;
   end Bring_Pivot;

   procedure Normalize
     (Work     : in out Int128_Array;
      N        : Natural;
      Previous : Int128;
      Divisor  : out Int128;
      Sign     : out Int128)
   is
      --  The last column is divided by the common factor of it and the
      --  determinant. Constraint_Error when the factor does not fit.
      Base   : constant Natural := Work'First;
      Width  : constant Natural := N + 1;
      Common : U128 := Unsigned_Abs (Previous);
   begin
      for R in 0 .. N - 1 loop
         Common := Gcd (Common, Unsigned_Abs (Work (Base + R * Width + N)));
      end loop;
      Divisor := Int128 (Common);
      Sign := (if Previous < 0 then -1 else 1);
      for R in 0 .. N - 1 loop
         Work (Base + R * Width + N) :=
           (Work (Base + R * Width + N) / Divisor) * Sign;
      end loop;
   end Normalize;

   procedure Solve
     (A      : Int64_Array;
      N      : Natural;
      B      : Int64_Array;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Int128_Result)
   is
      Overflowed : constant Int128_Result :=
        (Ok => False, Failure => Make_Overflow ("solve"));
      Base       : constant Natural := Work'First;
      Out_Base   : constant Natural := Output'First;
      Size       : Natural;
      Width      : Natural;
      Total      : Natural;
      Previous   : Int128 := 1;
      Pivot      : Int128;
      Found      : Boolean;
      Divisor    : Int128;
      Sign       : Int128;
   begin
      if N = Natural'Last or else (N /= 0 and then N > Natural'Last / N) then
         Result := Overflowed;
         return;
      end if;
      Size := N * N;
      Width := N + 1;
      if N > Natural'Last / Width then
         Result := Overflowed;
         return;
      end if;
      Total := N * Width;
      if A'Length /= Size then
         Result := Length_Error ("a", Size, A'Length);
      elsif B'Length /= N then
         Result := Length_Error ("b", N, B'Length);
      elsif Work'Length < Total then
         Result := Length_Error ("work", Total, Work'Length);
      elsif Output'Length < N then
         Result := Length_Error ("out", N, Output'Length);
      elsif N = 0 then
         Result := (Ok => True, Value => 1);
      else
         for R in 0 .. N - 1 loop
            for C in 0 .. N - 1 loop
               Work (Base + R * Width + C) := Int128 (A (A'First + R * N + C));
            end loop;
            Work (Base + R * Width + N) := Int128 (B (B'First + R));
         end loop;
         for K in 0 .. N - 1 loop
            Bring_Pivot (Work, N, Width, K, Found);
            if not Found then
               Result := (Ok => False, Failure => (Kind => Singular));
               return;
            end if;
            Pivot := Work (Base + K * Width + K);
            for R in 0 .. N - 1 loop
               if R /= K then
                  Eliminate (Work, R, K, Width, K, Previous);
               end if;
            end loop;
            Previous := Pivot;
         end loop;
         --  Now every diagonal item is the determinant and the last column
         --  holds the numerators.
         Normalize (Work, N, Previous, Divisor, Sign);
         for R in 0 .. N - 1 loop
            Output (Out_Base + R) := Work (Base + R * Width + N);
         end loop;
         Result := (Ok => True, Value => (Previous / Divisor) * Sign);
      end if;
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Solve;

   procedure Determinant_In_Place
     (Work : in out Int128_Array; N : Natural; Value : out Int128)
   is
      --  The determinant of the N by N matrix at the start of Work by
      --  Bareiss elimination; the matrix is destroyed.
      Base     : constant Natural := Work'First;
      Negative : Boolean := False;
      Previous : Int128 := 1;
      Row      : Integer;
      Pivot    : Int128;
      Factor   : Int128;
      Tmp      : Int128;
   begin
      Value := 1;
      if N = 0 then
         return;
      end if;
      for K in 0 .. N - 1 loop
         Row := -1;
         for R in K .. N - 1 loop
            if Work (Base + R * N + K) /= 0 then
               Row := R;
               exit;
            end if;
         end loop;
         if Row < 0 then
            Value := 0;
            return;
         end if;
         if Row > K then
            for J in 0 .. N - 1 loop
               Tmp := Work (Base + K * N + J);
               Work (Base + K * N + J) := Work (Base + Row * N + J);
               Work (Base + Row * N + J) := Tmp;
            end loop;
            Negative := not Negative;
         end if;
         Pivot := Work (Base + K * N + K);
         for R in K + 1 .. N - 1 loop
            Factor := Work (Base + R * N + K);
            for J in K + 1 .. N - 1 loop
               Work (Base + R * N + J) :=
                 (Work (Base + R * N + J)
                  * Pivot
                  - Factor * Work (Base + K * N + J))
                 / Previous;
            end loop;
         end loop;
         Previous := Pivot;
      end loop;
      Value := (if Negative then -Previous else Previous);
   end Determinant_In_Place;

   procedure Fill_Minor
     (A                  : Int64_Array;
      N                  : Natural;
      Work               : in out Int128_Array;
      Skip_Row, Skip_Col : Natural)
   is
      --  The minor of A without row Skip_Row and column Skip_Col, in order.
      Base : constant Natural := Work'First;
      Slot : Natural := 0;
   begin
      for R in 0 .. N - 1 loop
         if R /= Skip_Row then
            for C in 0 .. N - 1 loop
               if C /= Skip_Col then
                  Work (Base + Slot) := Int128 (A (A'First + R * N + C));
                  Slot := Slot + 1;
               end if;
            end loop;
         end if;
      end loop;
   end Fill_Minor;

   procedure Adjugate
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Unit_Result)
   is
      Overflowed : constant Unit_Result :=
        (Ok => False, Failure => Make_Overflow ("adjugate"));
      Out_Base   : constant Natural := Output'First;
      Size       : Natural;
      D          : Int128;
   begin
      if N /= 0 and then N > Natural'Last / N then
         Result := Overflowed;
         return;
      end if;
      Size := N * N;
      if A'Length /= Size then
         Result := (Ok => False, Failure => Make_Length ("a", Size, A'Length));
      elsif Work'Length < Size then
         Result :=
           (Ok => False, Failure => Make_Length ("work", Size, Work'Length));
      elsif Output'Length < Size then
         Result :=
           (Ok => False, Failure => Make_Length ("out", Size, Output'Length));
      else
         for Index in 0 .. Size - 1 loop
            --  The cofactor of the item in row J and column I.
            Fill_Minor (A, N, Work, Index mod N, Index / N);
            Determinant_In_Place (Work, N - 1, D);
            Output (Out_Base + Index) :=
              (if (Index / N + Index mod N) mod 2 = 1 then -D else D);
         end loop;
         Result := (Ok => True);
      end if;
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Adjugate;

end Ricemath_Linalg_Small.Solve;
