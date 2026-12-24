--  SPARK_Mode is Off: Constraint_Error on 128-bit overflow is the check.

package body Ricemath_Linalg_Small.Determinant
  with SPARK_Mode => Off
is

   procedure Determinant
     (A      : Int64_Array;
      N      : Natural;
      Work   : in out Int128_Array;
      Result : out Int128_Result)
   is
      Overflowed : constant Int128_Result :=
        (Ok => False, Failure => Make_Overflow ("determinant"));
      Base       : constant Natural := Work'First;
      Size       : Natural;
      Negative   : Boolean := False;
      Previous   : Int128 := 1;
      Found      : Integer;
      Pivot      : Int128;
      Factor     : Int128;
      Tmp        : Int128;
   begin
      if N /= 0 and then N > Natural'Last / N then
         Result := Overflowed;
         return;
      end if;
      Size := N * N;
      if A'Length /= Size then
         Result := (Ok => False, Failure => Make_Length ("a", Size, A'Length));
         return;
      end if;
      if Work'Length < Size then
         Result :=
           (Ok => False, Failure => Make_Length ("work", Size, Work'Length));
         return;
      end if;
      for I in 0 .. Size - 1 loop
         Work (Base + I) := Int128 (A (A'First + I));
      end loop;
      if N = 0 then
         Result := (Ok => True, Value => 1);
         return;
      end if;
      for K in 0 .. N - 1 loop
         Found := -1;
         for R in K .. N - 1 loop
            if Work (Base + R * N + K) /= 0 then
               Found := R;
               exit;
            end if;
         end loop;
         if Found < 0 then
            Result := (Ok => True, Value => 0);
            return;
         end if;
         if Found > K then
            for J in 0 .. N - 1 loop
               Tmp := Work (Base + K * N + J);
               Work (Base + K * N + J) := Work (Base + Found * N + J);
               Work (Base + Found * N + J) := Tmp;
            end loop;
            Negative := not Negative;
         end if;
         Pivot := Work (Base + K * N + K);
         for R in K + 1 .. N - 1 loop
            Factor := Work (Base + R * N + K);
            for J in K + 1 .. N - 1 loop
               --  (r[j] pivot - r[k] p[j]) / previous
               Work (Base + R * N + J) :=
                 (Work (Base + R * N + J)
                  * Pivot
                  - Factor * Work (Base + K * N + J))
                 / Previous;
            end loop;
         end loop;
         Previous := Pivot;
      end loop;
      Result :=
        (Ok => True, Value => (if Negative then -Previous else Previous));
   exception
      when Constraint_Error =>
         Result := Overflowed;
   end Determinant;

end Ricemath_Linalg_Small.Determinant;
