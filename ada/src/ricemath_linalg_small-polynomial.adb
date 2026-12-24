--  SPARK_Mode is Off: Constraint_Error on 128-bit overflow is the check.

package body Ricemath_Linalg_Small.Polynomial
  with SPARK_Mode => Off
is

   procedure Multiply
     (A : Int64_Array; Work : in out Int128_Array; N : Natural)
   with Pre => N > 0;
   --  P = A M for N by N matrices; M is the first N * N items of Work and
   --  P the next N * N items. Constraint_Error on overflow.

   procedure Multiply
     (A : Int64_Array; Work : in out Int128_Array; N : Natural)
   is
      Base : constant Natural := Work'First;
      Size : constant Natural := N * N;
      Sum  : Int128;
   begin
      for I in 0 .. N - 1 loop
         for J in 0 .. N - 1 loop
            Sum := 0;
            for K in 0 .. N - 1 loop
               Sum :=
                 Sum
                 + Int128 (A (A'First + I * N + K))
                   * Work (Base + K * N + J);
            end loop;
            Work (Base + Size + I * N + J) := Sum;
         end loop;
      end loop;
   end Multiply;

   function Trace_Of (Work : Int128_Array; N : Natural) return Int128;
   --  The trace of P, the second matrix in Work.

   function Trace_Of (Work : Int128_Array; N : Natural) return Int128 is
      Base  : constant Natural := Work'First + N * N;
      Trace : Int128 := 0;
   begin
      for I in 0 .. N - 1 loop
         Trace := Trace + Work (Base + I * N + I);
      end loop;
      return Trace;
   end Trace_Of;

   procedure Characteristic_Polynomial
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Output : in out Int128_Array;
      Result : out Unit_Result)
   is
      Overflowed : constant Unit_Result :=
        (Ok => False, Failure => Make_Overflow ("characteristic_polynomial"));
      Base       : constant Natural := Work'First;
      Out_Base   : constant Natural := Output'First;
      Size       : Natural;
      C          : Int128;
   begin
      if N /= 0 and then N > Natural'Last / N then
         Result := Overflowed;
         return;
      end if;
      Size := N * N;
      if Size > Natural'Last / 2 then
         Result := Overflowed;
         return;
      end if;
      if A'Length /= Size then
         Result := (Ok => False, Failure => Make_Length ("a", Size, A'Length));
         return;
      end if;
      if Work'Length < 2 * Size then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("work", 2 * Size, Work'Length));
         return;
      end if;
      if Output'Length < N + 1 then
         Result :=
           (Ok      => False,
            Failure => Make_Length ("out", N + 1, Output'Length));
         return;
      end if;
      for I in 0 .. N loop
         Output (Out_Base + I) := 0;
      end loop;
      Output (Out_Base) := 1;
      if N = 0 then
         Result := (Ok => True);
         return;
      end if;
      --  M = identity.
      for I in 0 .. Size - 1 loop
         Work (Base + I) := (if I / N = I mod N then 1 else 0);
      end loop;
      for K in 1 .. N loop
         Multiply (A, Work, N);
         C := (-Trace_Of (Work, N)) / Int128 (K);
         Output (Out_Base + K) := C;
         if K < N then
            for I in 0 .. Size - 1 loop
               Work (Base + I) := Work (Base + Size + I);
            end loop;
            for I in 0 .. N - 1 loop
               Work (Base + I * N + I) := Work (Base + I * N + I) + C;
            end loop;
         end if;
      end loop;
      Result := (Ok => True);
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Characteristic_Polynomial;

end Ricemath_Linalg_Small.Polynomial;
