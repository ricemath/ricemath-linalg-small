--  SPARK_Mode is Off: Constraint_Error on 128-bit overflow is the check.

with Ricemath_Linalg_Small.Determinant;
with Ricemath_Linalg_Small.Echelon;
with Ricemath_Linalg_Small.Solve;

package body Ricemath_Linalg_Small.Spaces
  with SPARK_Mode => Off
is

   use Ricemath_Linalg_Small.Echelon;

   Zero : constant Ratio := (Numerator => 0, Denominator => 1);
   One  : constant Ratio := (Numerator => 1, Denominator => 1);

   Overflowed       : constant Error := Make_Overflow ("spaces");
   Inverse_Overflow : constant Error := Make_Overflow ("inverse");

   Empty_A : constant Error := Make_Invalid_Input ("a", "must not be empty");
   Empty_N : constant Error := Make_Invalid_Input ("n", "must not be empty");

   function Shape_Overflows (X, Y : Natural) return Boolean;

   function Int (X : Int64) return Ratio;

   function Sum (A, B : Ratio) return Ratio;

   function Gcd (A, B : Int128) return Int128;

   function Pivot_Col (M : Ratio_Array; Start, Count : Natural) return Integer;

   procedure Reduce
     (M      : in out Ratio_Array;
      Rows   : Natural;
      Stride : Natural;
      Rank   : out Natural);

   function Pivot_Row_Of
     (M : Ratio_Array; Stride, Ncols, Rank, Col : Natural) return Integer;

   function Null_Entry
     (M : Ratio_Array; Stride, Ncols, Rank, F, K : Natural) return Ratio;

   procedure Null_Basis
     (M      : Ratio_Array;
      Stride : Natural;
      Ncols  : Natural;
      Rank   : Natural;
      Output : in out Ratio_Array;
      Result : out Count_Result);

   procedure Check_Matrix
     (A_Len, Work_Len, Rows, Columns : Natural;
      Failure                        : out Error;
      Bad                            : out Boolean);

   procedure Square_Check
     (A_Len, Work_Len, Out_Len, N, Work_Factor : Natural;
      Failure                                  : out Error;
      Bad                                      : out Boolean);

   procedure Multiply_Ratio
     (X, Y : Ratio_Array; N : Natural; Output : in out Ratio_Array);

   procedure Prepare
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Rank    : out Natural;
      Failure : out Error;
      Bad     : out Boolean);

   procedure Fill_Gram
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      With_B  : Boolean;
      Gram    : in out Int64_Array);

   function Shape_Overflows (X, Y : Natural) return Boolean
   is (X /= 0 and then Y > Natural'Last / X);

   function Int (X : Int64) return Ratio
   is (Numerator => Int128 (X), Denominator => 1);

   function Sum (A, B : Ratio) return Ratio
   is (Difference
         (A, (Numerator => -B.Numerator, Denominator => B.Denominator)));

   function Gcd (A, B : Int128) return Int128 is
      X : Int128 := abs A;
      Y : Int128 := abs B;
      T : Int128;
   begin
      while Y /= 0 loop
         T := X mod Y;
         X := Y;
         Y := T;
      end loop;
      return X;
   end Gcd;

   function Pivot_Col (M : Ratio_Array; Start, Count : Natural) return Integer
   is
   begin
      for J in 0 .. Count - 1 loop
         if M (M'First + Start + J).Numerator /= 0 then
            return J;
         end if;
      end loop;
      return -1;
   end Pivot_Col;
   --  The column of the first non-zero item of a row, or -1.

   procedure Reduce
     (M      : in out Ratio_Array;
      Rows   : Natural;
      Stride : Natural;
      Rank   : out Natural)
   is
      Base   : constant Natural := M'First;
      Pivots : Natural := 0;
      Found  : Integer;
      Pivot  : Ratio;
      Factor : Ratio;
      Tmp    : Ratio;
   begin
      for C in 0 .. Stride - 1 loop
         exit when Pivots = Rows;
         Found := -1;
         for R in Pivots .. Rows - 1 loop
            if M (Base + R * Stride + C).Numerator /= 0 then
               Found := R;
               exit;
            end if;
         end loop;
         if Found >= 0 then
            for J in 0 .. Stride - 1 loop
               Tmp := M (Base + Pivots * Stride + J);
               M (Base + Pivots * Stride + J) := M (Base + Found * Stride + J);
               M (Base + Found * Stride + J) := Tmp;
            end loop;
            Pivot := M (Base + Pivots * Stride + C);
            for J in C .. Stride - 1 loop
               M (Base + Pivots * Stride + J) :=
                 Product (M (Base + Pivots * Stride + J), Pivot, True);
            end loop;
            for R in 0 .. Rows - 1 loop
               Factor := M (Base + R * Stride + C);
               if R /= Pivots and then Factor.Numerator /= 0 then
                  for J in C + 1 .. Stride - 1 loop
                     M (Base + R * Stride + J) :=
                       Difference
                         (M (Base + R * Stride + J),
                          Product
                            (Factor, M (Base + Pivots * Stride + J), False));
                  end loop;
                  M (Base + R * Stride + C) := Zero;
               end if;
            end loop;
            Pivots := Pivots + 1;
         end if;
      end loop;
      Rank := Pivots;
   end Reduce;
   --  Gauss-Jordan elimination of the Rows by Stride matrix M in place.

   function Pivot_Row_Of
     (M : Ratio_Array; Stride, Ncols, Rank, Col : Natural) return Integer is
   begin
      for I in 0 .. Rank - 1 loop
         if Pivot_Col (M, I * Stride, Ncols) = Col then
            return I;
         end if;
      end loop;
      return -1;
   end Pivot_Row_Of;

   function Null_Entry
     (M : Ratio_Array; Stride, Ncols, Rank, F, K : Natural) return Ratio
   is
      I : Integer;
   begin
      if K = F then
         return One;
      end if;
      I := Pivot_Row_Of (M, Stride, Ncols, Rank, K);
      if I < 0 then
         return Zero;
      end if;
      declare
         X : constant Ratio := M (M'First + I * Stride + F);
      begin
         return (Numerator => -X.Numerator, Denominator => X.Denominator);
      end;
   end Null_Entry;

   procedure Null_Basis
     (M      : Ratio_Array;
      Stride : Natural;
      Ncols  : Natural;
      Rank   : Natural;
      Output : in out Ratio_Array;
      Result : out Count_Result)
   is
      Nullity : constant Natural := Ncols - Rank;
      V       : Natural := 0;
   begin
      if Shape_Overflows (Nullity, Ncols) then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      if Output'Length < Nullity * Ncols then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Nullity * Ncols, Output'Length));
         return;
      end if;
      for F in 0 .. Ncols - 1 loop
         if Pivot_Row_Of (M, Stride, Ncols, Rank, F) < 0 then
            for K in 0 .. Ncols - 1 loop
               Output (Output'First + V * Ncols + K) :=
                 Null_Entry (M, Stride, Ncols, Rank, F, K);
            end loop;
            V := V + 1;
         end if;
      end loop;
      Result := (Ok => True, Value => Nullity);
   end Null_Basis;

   procedure Check_Matrix
     (A_Len, Work_Len, Rows, Columns : Natural;
      Failure                        : out Error;
      Bad                            : out Boolean) is
   begin
      Bad := True;
      Failure := Empty_A;
      if Rows = 0 or else Columns = 0 then
         return;
      end if;
      if Shape_Overflows (Rows, Columns) then
         Failure := Overflowed;
         return;
      end if;
      if A_Len /= Rows * Columns then
         Failure := Make_Length ("a", Rows * Columns, A_Len);
         return;
      end if;
      if Work_Len < Rows * Columns then
         Failure := Make_Length ("work", Rows * Columns, Work_Len);
         return;
      end if;
      Bad := False;
   end Check_Matrix;

   procedure Square_Check
     (A_Len, Work_Len, Out_Len, N, Work_Factor : Natural;
      Failure                                  : out Error;
      Bad                                      : out Boolean)
   is
      Size : Natural;
   begin
      Bad := True;
      Failure := Empty_N;
      if N = 0 then
         return;
      end if;
      if Shape_Overflows (N, N) or else Shape_Overflows (N * N, Work_Factor)
      then
         Failure := Inverse_Overflow;
         return;
      end if;
      Size := N * N;
      if A_Len /= Size then
         Failure := Make_Length ("a", Size, A_Len);
      elsif Work_Len < Size * Work_Factor then
         Failure := Make_Length ("work", Size * Work_Factor, Work_Len);
      elsif Out_Len < Size then
         Failure := Make_Length ("out", Size, Out_Len);
      else
         Bad := False;
      end if;
   end Square_Check;

   procedure Inverse
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Ratio_Array;
      Output : in out Ratio_Array;
      Result : out Unit_Result)
   is
      Failure : Error;
      Bad     : Boolean;
      W       : constant Natural := 2 * N;
      Rank    : Natural;
   begin
      Square_Check (A'Length, Work'Length, Output'Length, N, 2, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      for I in 0 .. N - 1 loop
         for J in 0 .. W - 1 loop
            Work (Work'First + I * W + J) :=
              (if J < N
               then Int (A (A'First + I * N + J))
               elsif J - N = I
               then One
               else Zero);
         end loop;
      end loop;
      Reduce (Work, N, W, Rank);
      for I in 0 .. N - 1 loop
         if Work (Work'First + I * W + I) /= One then
            Result := (Ok => False, Failure => (Kind => Singular));
            return;
         end if;
      end loop;
      for I in 0 .. N - 1 loop
         for J in 0 .. N - 1 loop
            Output (Output'First + I * N + J) :=
              Work (Work'First + I * W + N + J);
         end loop;
      end loop;
      Result := (Ok => True);
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Make_Overflow ("inverse"));
   end Inverse;

   procedure Inverse_With_Determinant
     (A        : Int64_Array;
      N        : Natural;
      Work     : in out Ratio_Array;
      Det_Work : in out Int128_Array;
      Output   : in out Ratio_Array;
      Result   : out Int128_Result)
   is
      Inv : Unit_Result;
   begin
      Inverse (A, N, Work, Output, Inv);
      if not Inv.Ok then
         Result := (Ok => False, Failure => Inv.Failure);
         return;
      end if;
      Determinant.Determinant (A, N, Det_Work, Result);
   end Inverse_With_Determinant;

   procedure Multiply_Ratio
     (X, Y : Ratio_Array; N : Natural; Output : in out Ratio_Array)
   is
      Acc : Ratio;
   begin
      for I in 0 .. N - 1 loop
         for J in 0 .. N - 1 loop
            Acc := Zero;
            for T in 0 .. N - 1 loop
               Acc :=
                 Sum
                   (Acc,
                    Product
                      (X (X'First + I * N + T),
                       Y (Y'First + T * N + J),
                       False));
            end loop;
            Output (Output'First + I * N + J) := Acc;
         end loop;
      end loop;
   end Multiply_Ratio;

   procedure Matrix_Power
     (A      : Int64_Array;
      N      : Natural;
      Power  : Int64;
      Work   : in out Ratio_Array;
      Output : in out Ratio_Array;
      Result : out Unit_Result)
   is
      Failure : Error;
      Bad     : Boolean;
      Size    : Natural;
      B       : Natural;
      R       : Natural;
      T       : Natural;
      S       : Natural;
      E       : Int128 := abs (Int128 (Power));
      Inv     : Unit_Result;
   begin
      Square_Check (A'Length, Work'Length, Output'Length, N, 5, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      Size := N * N;
      B := Work'First;
      R := B + Size;
      T := R + Size;
      S := T + Size;
      if Power < 0 then
         Inverse (A, N, Work (S .. Work'Last), Work (B .. B + Size - 1), Inv);
         if not Inv.Ok then
            Result := (Ok => False, Failure => Inv.Failure);
            return;
         end if;
      else
         for I in 0 .. Size - 1 loop
            Work (B + I) := Int (A (A'First + I));
         end loop;
      end if;
      for I in 0 .. Size - 1 loop
         Work (R + I) := (if I / N = I mod N then One else Zero);
      end loop;
      while E > 0 loop
         if E mod 2 = 1 then
            Multiply_Ratio
              (Work (R .. R + Size - 1),
               Work (B .. B + Size - 1),
               N,
               Work (T .. T + Size - 1));
            Work (R .. R + Size - 1) := Work (T .. T + Size - 1);
         end if;
         E := E / 2;
         if E > 0 then
            Multiply_Ratio
              (Work (B .. B + Size - 1),
               Work (B .. B + Size - 1),
               N,
               Work (T .. T + Size - 1));
            Work (B .. B + Size - 1) := Work (T .. T + Size - 1);
         end if;
      end loop;
      Output (Output'First .. Output'First + Size - 1) :=
        Work (R .. R + Size - 1);
      Result := (Ok => True);
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Inverse_Overflow);
   end Matrix_Power;

   procedure Trace (A : Int64_Array; N : Natural; Result : out Int128_Result)
   is
      T : Int128 := 0;
   begin
      if Shape_Overflows (N, N) then
         Result := (Ok => False, Failure => Inverse_Overflow);
      elsif A'Length /= N * N then
         Result :=
           (Ok => False, Failure => Make_Length ("a", N * N, A'Length));
      else
         for I in 0 .. N - 1 loop
            T := T + Int128 (A (A'First + I * N + I));
         end loop;
         Result := (Ok => True, Value => T);
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Inverse_Overflow);
   end Trace;

   procedure Transpose
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Output  : in out Int64_Array;
      Result  : out Unit_Result) is
   begin
      if Shape_Overflows (Rows, Columns) then
         Result := (Ok => False, Failure => Inverse_Overflow);
      elsif A'Length /= Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("a", Rows * Columns, A'Length));
      elsif Output'Length < Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Rows * Columns, Output'Length));
      else
         for I in 0 .. A'Length - 1 loop
            Output (Output'First + (I mod Columns) * Rows + I / Columns) :=
              A (A'First + I);
         end loop;
         Result := (Ok => True);
      end if;
   end Transpose;

   procedure Multiply
     (A      : Int64_Array;
      B      : Int64_Array;
      R      : Natural;
      K      : Natural;
      C      : Natural;
      Output : in out Int128_Array;
      Result : out Unit_Result)
   is
      Acc : Int128;
   begin
      if Shape_Overflows (R, K)
        or else Shape_Overflows (K, C)
        or else Shape_Overflows (R, C)
      then
         Result := (Ok => False, Failure => Inverse_Overflow);
      elsif A'Length /= R * K then
         Result :=
           (Ok => False, Failure => Make_Length ("a", R * K, A'Length));
      elsif B'Length /= K * C then
         Result :=
           (Ok => False, Failure => Make_Length ("b", K * C, B'Length));
      elsif Output'Length < R * C then
         Result :=
           (Ok => False, Failure => Make_Length ("out", R * C, Output'Length));
      else
         for I in 0 .. R - 1 loop
            for J in 0 .. C - 1 loop
               Acc := 0;
               for T in 0 .. K - 1 loop
                  Acc :=
                    Acc
                    + Int128 (A (A'First + I * K + T))
                      * Int128 (B (B'First + T * C + J));
               end loop;
               Output (Output'First + I * C + J) := Acc;
            end loop;
         end loop;
         Result := (Ok => True);
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Inverse_Overflow);
   end Multiply;

   procedure Identity
     (N : Natural; Output : in out Int64_Array; Result : out Unit_Result) is
   begin
      if Shape_Overflows (N, N) then
         Result := (Ok => False, Failure => Inverse_Overflow);
      elsif Output'Length < N * N then
         Result :=
           (Ok => False, Failure => Make_Length ("out", N * N, Output'Length));
      else
         for I in 0 .. N * N - 1 loop
            Output (Output'First + I) := (if I / N = I mod N then 1 else 0);
         end loop;
         Result := (Ok => True);
      end if;
   end Identity;

   procedure Is_Symmetric
     (A : Int64_Array; N : Natural; Result : out Boolean_Result) is
   begin
      if Shape_Overflows (N, N) then
         Result := (Ok => False, Failure => Inverse_Overflow);
      elsif A'Length /= N * N then
         Result :=
           (Ok => False, Failure => Make_Length ("a", N * N, A'Length));
      else
         for I in 0 .. N - 1 loop
            for J in 0 .. I - 1 loop
               if A (A'First + I * N + J) /= A (A'First + J * N + I) then
                  Result := (Ok => True, Value => False);
                  return;
               end if;
            end loop;
         end loop;
         Result := (Ok => True, Value => True);
      end if;
   end Is_Symmetric;

   procedure Is_Positive_Definite_Exact
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Ratio_Array;
      Result : out Boolean_Result)
   is
      Sym     : Boolean_Result;
      Failure : Error;
      Bad     : Boolean;
      Base    : constant Natural := Work'First;
      Factor  : Ratio;
   begin
      Square_Check (A'Length, Work'Length, N * N, N, 1, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      Is_Symmetric (A, N, Sym);
      if not Sym.Value then
         Result := (Ok => True, Value => False);
         return;
      end if;
      for I in 0 .. N * N - 1 loop
         Work (Base + I) := Int (A (A'First + I));
      end loop;
      for K in 0 .. N - 1 loop
         if Work (Base + K * N + K).Numerator <= 0 then
            Result := (Ok => True, Value => False);
            return;
         end if;
         for I in K + 1 .. N - 1 loop
            Factor :=
              Product (Work (Base + I * N + K), Work (Base + K * N + K), True);
            for J in K .. N - 1 loop
               Work (Base + I * N + J) :=
                 Difference
                   (Work (Base + I * N + J),
                    Product (Factor, Work (Base + K * N + J), False));
            end loop;
         end loop;
      end loop;
      Result := (Ok => True, Value => True);
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Inverse_Overflow);
   end Is_Positive_Definite_Exact;

   --  The reduced form of A in Work, with the rank.
   procedure Prepare
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Rank    : out Natural;
      Failure : out Error;
      Bad     : out Boolean)
   is
      Count : Count_Result;
   begin
      Rank := 0;
      Check_Matrix (A'Length, Work'Length, Rows, Columns, Failure, Bad);
      if Bad then
         return;
      end if;
      Rref (A, Rows, Columns, Work, Count);
      if Count.Ok then
         Rank := Count.Value;
      else
         Failure := Count.Failure;
         Bad := True;
      end if;
   end Prepare;

   procedure Nullspace
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Count_Result)
   is
      Rank    : Natural;
      Failure : Error;
      Bad     : Boolean;
   begin
      Prepare (A, Rows, Columns, Work, Rank, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      Null_Basis (Work, Columns, Columns, Rank, Output, Result);
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Nullspace;

   procedure Nullspace_Integer
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Int128_Array;
      Result  : out Count_Result)
   is
      Rank    : Natural;
      Failure : Error;
      Bad     : Boolean;
      Nullity : Natural;
      V       : Natural := 0;
      Lcm     : Int128;
      G       : Int128;
      E       : Ratio;
      X       : Int128;
   begin
      Prepare (A, Rows, Columns, Work, Rank, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      Nullity := Columns - Rank;
      if Shape_Overflows (Nullity, Columns) then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      if Output'Length < Nullity * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Nullity * Columns, Output'Length));
         return;
      end if;
      for F in 0 .. Columns - 1 loop
         if Pivot_Row_Of (Work, Columns, Columns, Rank, F) < 0 then
            Lcm := 1;
            for K in 0 .. Columns - 1 loop
               E := Null_Entry (Work, Columns, Columns, Rank, F, K);
               Lcm := (Lcm / Gcd (Lcm, E.Denominator)) * E.Denominator;
            end loop;
            G := 0;
            for K in 0 .. Columns - 1 loop
               E := Null_Entry (Work, Columns, Columns, Rank, F, K);
               X := E.Numerator * (Lcm / E.Denominator);
               G := Gcd (G, X);
               Output (Output'First + V * Columns + K) := X;
            end loop;
            for K in 0 .. Columns - 1 loop
               Output (Output'First + V * Columns + K) :=
                 Output (Output'First + V * Columns + K) / G;
            end loop;
            V := V + 1;
         end if;
      end loop;
      Result := (Ok => True, Value => Nullity);
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Nullspace_Integer;

   procedure Column_Space
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Int64_Array;
      Result  : out Count_Result)
   is
      Rank    : Natural;
      Failure : Error;
      Bad     : Boolean;
      C       : Integer;
   begin
      Prepare (A, Rows, Columns, Work, Rank, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      if Shape_Overflows (Rank, Rows) then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      if Output'Length < Rank * Rows then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Rank * Rows, Output'Length));
         return;
      end if;
      for I in 0 .. Rank - 1 loop
         C := Pivot_Col (Work, I * Columns, Columns);
         for R in 0 .. Rows - 1 loop
            Output (Output'First + I * Rows + R) :=
              A (A'First + R * Columns + C);
         end loop;
      end loop;
      Result := (Ok => True, Value => Rank);
   end Column_Space;

   procedure Row_Space
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Count_Result)
   is
      Rank    : Natural;
      Failure : Error;
      Bad     : Boolean;
   begin
      Prepare (A, Rows, Columns, Work, Rank, Failure, Bad);
      if Bad then
         Result := (Ok => False, Failure => Failure);
         return;
      end if;
      if Output'Length < Rank * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Rank * Columns, Output'Length));
         return;
      end if;
      for I in 0 .. Rank * Columns - 1 loop
         Output (Output'First + I) := Work (Work'First + I);
      end loop;
      Result := (Ok => True, Value => Rank);
   end Row_Space;

   procedure Rank_Nullity
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Work    : in out Int128_Array;
      Result  : out Rank_Nullity_Result)
   is
      Count : Count_Result;
   begin
      Echelon.Rank (A, Rows, Columns, Work, Count);
      if Count.Ok then
         Result :=
           (Ok => True, Rank => Count.Value, Nullity => Columns - Count.Value);
      else
         Result := (Ok => False, Failure => Count.Failure);
      end if;
   end Rank_Nullity;

   procedure Solve_General
     (A          : Int64_Array;
      Rows       : Natural;
      Columns    : Natural;
      B          : Int64_Array;
      Work       : in out Ratio_Array;
      Particular : in out Ratio_Array;
      Output     : in out Ratio_Array;
      Result     : out General_Solution_Result)
   is
      W     : constant Natural := Columns + 1;
      Rank  : Natural;
      Count : Count_Result;
      Row   : Integer;
   begin
      if Rows = 0 or else Columns = 0 then
         Result := (Ok => False, Failure => Empty_A);
         return;
      end if;
      if Shape_Overflows (Rows, W) or else Shape_Overflows (Rows, Columns) then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      if A'Length /= Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("a", Rows * Columns, A'Length));
      elsif B'Length /= Rows then
         Result := (Ok => False, Failure => Make_Length ("b", Rows, B'Length));
      elsif Work'Length < Rows * W then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("work", Rows * W, Work'Length));
      elsif Particular'Length < Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("particular", Columns, Particular'Length));
      else
         for I in 0 .. Rows - 1 loop
            for J in 0 .. W - 1 loop
               Work (Work'First + I * W + J) :=
                 (if J < Columns
                  then Int (A (A'First + I * Columns + J))
                  else Int (B (B'First + I)));
            end loop;
         end loop;
         Reduce (Work, Rows, W, Rank);
         for I in 0 .. Rank - 1 loop
            if Pivot_Col (Work, I * W, W) = Columns then
               Result := (Ok => True, Consistent => False, Nullity => 0);
               return;
            end if;
         end loop;
         for J in 0 .. Columns - 1 loop
            Row := Pivot_Row_Of (Work, W, Columns, Rank, J);
            Particular (Particular'First + J) :=
              (if Row >= 0
               then Work (Work'First + Row * W + Columns)
               else Zero);
         end loop;
         Null_Basis (Work, W, Columns, Rank, Output, Count);
         if Count.Ok then
            Result := (Ok => True, Consistent => True, Nullity => Count.Value);
         else
            Result := (Ok => False, Failure => Count.Failure);
         end if;
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Solve_General;

   procedure Fill_Gram
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      With_B  : Boolean;
      Gram    : in out Int64_Array)
   is
      C2  : constant Natural := Columns * Columns;
      Acc : Int128;
      Y   : Int128;
   begin
      for I in 0 .. Columns - 1 loop
         for J in 0 .. (if With_B then Columns else Columns - 1) loop
            Acc := 0;
            for R in 0 .. Rows - 1 loop
               Y :=
                 (if J < Columns
                  then Int128 (A (A'First + R * Columns + J))
                  else Int128 (B (B'First + R)));
               Acc := Acc + Int128 (A (A'First + R * Columns + I)) * Y;
            end loop;
            Gram
              (Gram'First
               + (if J < Columns then I * Columns + J else C2 + I)) :=
              Int64 (Acc);
         end loop;
      end loop;
   end Fill_Gram;

   procedure Least_Squares_Exact
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      Gram    : in out Int64_Array;
      Work    : in out Int128_Array;
      Output  : in out Ratio_Array;
      Result  : out Unit_Result)
   is
      C2  : Natural;
      Sw  : Natural;
      Det : Int128_Result;
   begin
      if Rows = 0 or else Columns = 0 then
         Result := (Ok => False, Failure => Empty_A);
         return;
      end if;
      if Shape_Overflows (Rows, Columns)
        or else Shape_Overflows (Columns, Columns + 2)
      then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      C2 := Columns * Columns;
      Sw := Columns * (Columns + 1);
      if A'Length /= Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("a", Rows * Columns, A'Length));
      elsif B'Length /= Rows then
         Result := (Ok => False, Failure => Make_Length ("b", Rows, B'Length));
      elsif Gram'Length < C2 + Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("gram", C2 + Columns, Gram'Length));
      elsif Work'Length < Columns * (Columns + 2) then
         Result :=
           (Ok      => False,
            Failure =>
              Make_Length ("work", Columns * (Columns + 2), Work'Length));
      elsif Output'Length < Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Columns, Output'Length));
      elsif Rows < Columns then
         Result := (Ok => False, Failure => (Kind => Rank_Deficient));
      else
         Fill_Gram (A, Rows, Columns, B, True, Gram);
         Solve.Solve
           (Gram (Gram'First .. Gram'First + C2 - 1),
            Columns,
            Gram (Gram'First + C2 .. Gram'First + C2 + Columns - 1),
            Work (Work'First .. Work'First + Sw - 1),
            Work (Work'First + Sw .. Work'First + Sw + Columns - 1),
            Det);
         if not Det.Ok then
            Result :=
              (Ok      => False,
               Failure =>
                 (if Det.Failure.Kind = Singular
                  then (Kind => Rank_Deficient)
                  else Det.Failure));
            return;
         end if;
         for I in 0 .. Columns - 1 loop
            Output (Output'First + I) :=
              Product
                ((Numerator => Work (Work'First + Sw + I), Denominator => 1),
                 (Numerator => Det.Value, Denominator => 1),
                 True);
         end loop;
         Result := (Ok => True);
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Least_Squares_Exact;

   procedure Residual_Exact
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      B       : Int64_Array;
      X       : Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Ratio_Result)
   is
      Norm : Ratio := Zero;
      Res  : Ratio;
   begin
      if Shape_Overflows (Rows, Columns) then
         Result := (Ok => False, Failure => Overflowed);
      elsif A'Length /= Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("a", Rows * Columns, A'Length));
      elsif B'Length /= Rows then
         Result := (Ok => False, Failure => Make_Length ("b", Rows, B'Length));
      elsif X'Length /= Columns then
         Result :=
           (Ok => False, Failure => Make_Length ("x", Columns, X'Length));
      elsif Output'Length < Rows then
         Result :=
           (Ok => False, Failure => Make_Length ("out", Rows, Output'Length));
      else
         for I in 0 .. Rows - 1 loop
            Res := Int (B (B'First + I));
            for J in 0 .. Columns - 1 loop
               Res :=
                 Difference
                   (Res,
                    Product
                      (Int (A (A'First + I * Columns + J)),
                       X (X'First + J),
                       False));
            end loop;
            Norm := Sum (Norm, Product (Res, Res, False));
            Output (Output'First + I) := Res;
         end loop;
         Result := (Ok => True, Value => Norm);
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Residual_Exact;

   procedure Projection_Matrix
     (A       : Int64_Array;
      Rows    : Natural;
      Columns : Natural;
      Gram    : in out Int64_Array;
      Work    : in out Ratio_Array;
      Output  : in out Ratio_Array;
      Result  : out Unit_Result)
   is
      C2     : Natural;
      Need   : Natural;
      Inv    : Unit_Result;
      Acc    : Ratio;
      Gi     : Natural;
      Tm     : Natural;
      B_None : constant Int64_Array (1 .. 0) := [];
   begin
      if Rows = 0 or else Columns = 0 then
         Result := (Ok => False, Failure => Empty_A);
         return;
      end if;
      if Shape_Overflows (Rows, Columns)
        or else Shape_Overflows (Columns, Columns)
        or else Shape_Overflows (Rows, Rows)
        or else Columns * Columns > Natural'Last / 4 - Rows * Columns
      then
         Result := (Ok => False, Failure => Overflowed);
         return;
      end if;
      C2 := Columns * Columns;
      Need := 3 * C2 + Rows * Columns;
      if A'Length /= Rows * Columns then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("a", Rows * Columns, A'Length));
      elsif Gram'Length < C2 then
         Result :=
           (Ok => False, Failure => Make_Length ("gram", C2, Gram'Length));
      elsif Work'Length < Need then
         Result :=
           (Ok => False, Failure => Make_Length ("work", Need, Work'Length));
      elsif Output'Length < Rows * Rows then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", Rows * Rows, Output'Length));
      elsif Rows < Columns then
         Result := (Ok => False, Failure => (Kind => Rank_Deficient));
      else
         Fill_Gram (A, Rows, Columns, B_None, False, Gram);
         Gi := Work'First + 2 * C2;
         Tm := Gi + C2;
         Inverse
           (Gram (Gram'First .. Gram'First + C2 - 1),
            Columns,
            Work (Work'First .. Work'First + 2 * C2 - 1),
            Work (Gi .. Gi + C2 - 1),
            Inv);
         if not Inv.Ok then
            Result :=
              (Ok      => False,
               Failure =>
                 (if Inv.Failure.Kind = Singular
                  then (Kind => Rank_Deficient)
                  else Inv.Failure));
            return;
         end if;
         for I in 0 .. Rows - 1 loop
            for K in 0 .. Columns - 1 loop
               Acc := Zero;
               for S in 0 .. Columns - 1 loop
                  Acc :=
                    Sum
                      (Acc,
                       Product
                         (Int (A (A'First + I * Columns + S)),
                          Work (Gi + S * Columns + K),
                          False));
               end loop;
               Work (Tm + I * Columns + K) := Acc;
            end loop;
         end loop;
         for I in 0 .. Rows - 1 loop
            for J in 0 .. Rows - 1 loop
               Acc := Zero;
               for K in 0 .. Columns - 1 loop
                  Acc :=
                    Sum
                      (Acc,
                       Product
                         (Work (Tm + I * Columns + K),
                          Int (A (A'First + J * Columns + K)),
                          False));
               end loop;
               Output (Output'First + I * Rows + J) := Acc;
            end loop;
         end loop;
         Result := (Ok => True);
      end if;
   exception
      when Constraint_Error =>
         Result := (Ok => False, Failure => Overflowed);
   end Projection_Matrix;

end Ricemath_Linalg_Small.Spaces;
