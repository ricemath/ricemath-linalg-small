with Ada.Numerics.Generic_Elementary_Functions;

package body Ricemath_Linalg_Small.Float_Ops
  with SPARK_Mode => Off
is

   package Fn is new Ada.Numerics.Generic_Elementary_Functions (Real);

   function Pos_Inf return Real is
      Big : Real := Real'Last;
   begin
      Big := Big * 2.0;
      return Big;
   end Pos_Inf;

   function Nan return Real is
      Inf : constant Real := Pos_Inf;
   begin
      return Inf - Inf;
   end Nan;

   function Is_Nan (X : Real) return Boolean
   is (X /= X);

   function Is_Infinite (X : Real) return Boolean
   is (X = X and then (X > Real'Last or else X < -Real'Last));

   function Is_Finite (X : Real) return Boolean
   is (not Is_Nan (X) and then not Is_Infinite (X));

   function Sqrt (X : Real) return Real is
   begin
      if Is_Nan (X) or else X < 0.0 then
         return Nan;
      elsif X > Real'Last then
         return X;
      end if;
      return Fn.Sqrt (X);
   end Sqrt;

   function Exp (X : Real) return Real is
   begin
      if Is_Nan (X) then
         return X;
      elsif X > Real'Last then
         return X;
      elsif X < -Real'Last then
         return 0.0;
      end if;
      return Fn.Exp (X);
   exception
      when Constraint_Error =>
         return (if X > 0.0 then Pos_Inf else 0.0);
   end Exp;

   function Ln (X : Real) return Real is
   begin
      if Is_Nan (X) or else X < 0.0 then
         return Nan;
      elsif X = 0.0 then
         return -Pos_Inf;
      elsif X > Real'Last then
         return X;
      end if;
      return Fn.Log (X);
   end Ln;

   function Powi (X : Real; N : Integer) return Real is
      Result : Real := 1.0;
      Count  : Natural := abs N;
   begin
      for I in 1 .. Count loop
         Result := Result * X;
      end loop;
      Count := 0;
      return (if N < 0 then 1.0 / Result else Result);
   end Powi;

end Ricemath_Linalg_Small.Float_Ops;
