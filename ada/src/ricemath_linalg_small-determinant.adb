with Ricemath_Linalg_Small.Checked;

package body Ricemath_Linalg_Small.Determinant
  with SPARK_Mode => On
is

   Overflow_Error : constant Error := Make_Overflow ("determinant");

   function Failed (E : Error) return Int128_Result
   is (Ok => False, Failure => E);

   function Clamp (Size : Dimension) return Natural
   is (Natural (Dimension'Min (Size, Dimension (Natural'Last))));
   --  The expected length of an error: Natural holds at most this value.

   procedure Determinant
     (A      : Int64_Array;
      N      : Dimension;
      Work   : in out Int128_Array;
      Result : out Int128_Result)
   is
      Size     : Dimension;
      Order    : Natural;
      Negative : Boolean := False;
      Previous : Int128 := 1;
      Ok       : Boolean;
      Left     : Int128;
      Found    : Natural;

      function Pos (Row, Col : Natural) return Natural
      is (Work'First + Row * Order + Col);

      procedure Swap_Rows (R1, R2 : Natural);
      procedure Eliminate (R, K : Natural; Done : out Boolean);

      procedure Swap_Rows (R1, R2 : Natural) is
         T : Int128;
      begin
         for C in 0 .. Order - 1 loop
            T := Work (Pos (R1, C));
            Work (Pos (R1, C)) := Work (Pos (R2, C));
            Work (Pos (R2, C)) := T;
         end loop;
      end Swap_Rows;

      procedure Eliminate (R, K : Natural; Done : out Boolean) is
         L : Int128;
         Q : Int128;
         S : Int128;
      begin
         --  One Bareiss step on row R: r(j) = (r(j) pivot - r(k) p(j))
         --  / previous, for j > k.
         Done := True;
         for J in K + 1 .. Order - 1 loop
            Checked.Mul (Work (Pos (R, J)), Work (Pos (K, K)), L, Done);
            if Done then
               Checked.Mul (Work (Pos (R, K)), Work (Pos (K, J)), Q, Done);
            end if;
            if Done then
               Checked.Sub (L, Q, S, Done);
            end if;
            if Done then
               Checked.Div (S, Previous, Work (Pos (R, J)), Done);
            end if;
            exit when not Done;
         end loop;
      end Eliminate;
   begin
      if N /= 0 and then N > Dimension'Last / N then
         Result := Failed (Overflow_Error);
         return;
      end if;
      Size := N * N;
      if Dimension (A'Length) /= Size then
         Result := Failed (Make_Length ("a", Clamp (Size), A'Length));
         return;
      elsif Dimension (Work'Length) < Size then
         Result := Failed (Make_Length ("work", Clamp (Size), Work'Length));
         return;
      end if;
      if N = 0 then
         Result := (Ok => True, Value => 1);
         return;
      end if;
      Order := Natural (N);
      for I in 0 .. Order * Order - 1 loop
         Work (Work'First + I) := Int128 (A (A'First + I));
      end loop;
      --  Each pass k takes the pivot row from the rows k .. N - 1; the
      --  first k columns are done.
      for K in 0 .. Order - 1 loop
         Found := Order;
         for R in K .. Order - 1 loop
            if Work (Pos (R, K)) /= 0 then
               Found := R;
               exit;
            end if;
         end loop;
         if Found = Order then
            Result := (Ok => True, Value => 0);
            return;
         end if;
         if Found > K then
            Swap_Rows (K, Found);
            Negative := not Negative;
         end if;
         for R in K + 1 .. Order - 1 loop
            Eliminate (R, K, Ok);
            if not Ok then
               Result := Failed (Overflow_Error);
               return;
            end if;
         end loop;
         Previous := Work (Pos (K, K));
      end loop;
      if Negative then
         Checked.Neg (Previous, Left, Ok);
         if not Ok then
            Result := Failed (Overflow_Error);
            return;
         end if;
         Result := (Ok => True, Value => Left);
         return;
      end if;
      Result := (Ok => True, Value => Previous);
      return;
   end Determinant;

end Ricemath_Linalg_Small.Determinant;
