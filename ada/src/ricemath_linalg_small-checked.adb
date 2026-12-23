package body Ricemath_Linalg_Small.Checked
  with SPARK_Mode => On
is

   --  The tests against Int128'Last / B and Int128'First / B are exact:
   --  integer division rounds toward 0, so it never overflows here.

   function Mul_Fits (A, B : Int128) return Boolean;

   function Mul_Fits (A, B : Int128) return Boolean is
   begin
      if A = 0 or else B = 0 then
         return True;
      elsif B > 0 then
         if A > 0 then
            return A <= Int128'Last / B;
         else
            return A >= Int128'First / B;
         end if;
      elsif A > 0 then
         return B >= Int128'First / A;
      else
         return A >= Int128'Last / B;
      end if;
   end Mul_Fits;

   procedure Mul (A, B : Int128; R : out Int128; Ok : out Boolean) is
   begin
      Ok := Mul_Fits (A, B);
      if Ok then
         R := A * B;
      else
         R := 0;
      end if;
   end Mul;

   procedure Sub (A, B : Int128; R : out Int128; Ok : out Boolean) is
   begin
      Ok := (if B >= 0 then A >= Int128'First + B else A <= Int128'Last + B);
      if Ok then
         R := A - B;
      else
         R := 0;
      end if;
   end Sub;

   procedure Div (A, B : Int128; R : out Int128; Ok : out Boolean) is
   begin
      Ok := B /= 0 and then not (A = Int128'First and then B = -1);
      if Ok then
         R := A / B;
      else
         R := 0;
      end if;
   end Div;

   procedure Neg (A : Int128; R : out Int128; Ok : out Boolean) is
   begin
      Ok := A /= Int128'First;
      if Ok then
         R := -A;
      else
         R := 0;
      end if;
   end Neg;

end Ricemath_Linalg_Small.Checked;
