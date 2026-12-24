with Ada.Strings.Fixed;
with Ricemath_Linalg_Small; use Ricemath_Linalg_Small;
with Ricemath_Linalg_Small.Determinant;
with Ricemath_Linalg_Small.Echelon;
with Ricemath_Linalg_Small.Polynomial;
with Ricemath_Linalg_Small.Solve;

package body Linalg_Example is

   LF : constant Character := ASCII.LF;

   function Img (X : Int128) return String
   is (Ada.Strings.Fixed.Trim (Int128'Image (X), Ada.Strings.Both));

   function Nat (X : Natural) return String
   is (Ada.Strings.Fixed.Trim (Natural'Image (X), Ada.Strings.Both));

   --  docs:start determinant
   function Show_Determinant return String is
      A      : constant Int64_Array := [3, 8, 4, 6];
      Work   : Int128_Array (0 .. 3);
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, 2, Work, Result);
      return "determinant=" & Img (Result.Value);
   end Show_Determinant;
   --  docs:end

   --  docs:start error
   function Show_Error return String is
      A      : constant Int64_Array := [1, 2, 3];
      Work   : Int128_Array (0 .. 3);
      Result : Int128_Result;
   begin
      Determinant.Determinant (A, 2, Work, Result);
      if Result.Ok then
         return "no error";
      end if;
      return "error=" & Error_Text (Result.Failure);
   end Show_Error;
   --  docs:end

   --  docs:start solve
   function Show_Solve return String is
      A      : constant Int64_Array := [2, 1, 1, 3];
      B      : constant Int64_Array := [3, 5];
      Work   : Int128_Array (0 .. 5);
      Output : Int128_Array (0 .. 1);
      Result : Int128_Result;
   begin
      Solve.Solve (A, 2, B, Work, Output, Result);
      return
        "solve=" & Img (Output (0)) & "," & Img (Output (1))
        & " over " & Img (Result.Value);
   end Show_Solve;
   --  docs:end

   --  docs:start adjugate
   function Show_Adjugate return String is
      A      : constant Int64_Array := [3, 8, 4, 6];
      Work   : Int128_Array (0 .. 3);
      Output : Int128_Array (0 .. 3);
      Result : Unit_Result;
   begin
      Solve.Adjugate (A, 2, Work, Output, Result);
      return
        "adjugate=" & Img (Output (0)) & "," & Img (Output (1)) & ","
        & Img (Output (2)) & "," & Img (Output (3));
   end Show_Adjugate;
   --  docs:end

   --  docs:start rank
   function Show_Rank return String is
      A      : constant Int64_Array := [1, 2, 2, 4];
      Work   : Int128_Array (0 .. 3);
      Result : Count_Result;
   begin
      Echelon.Rank (A, 2, 2, Work, Result);
      return "rank=" & Nat (Result.Value);
   end Show_Rank;
   --  docs:end

   --  docs:start rref
   function Show_Rref return String is
      A      : constant Int64_Array := [1, 2, 3, 2, 4, 7];
      Output : Ratio_Array (0 .. 5);
      Result : Count_Result;
   begin
      Echelon.Rref (A, 2, 3, Output, Result);
      return
        "rref rank=" & Nat (Result.Value) & " first row="
        & Img (Output (0).Numerator) & "/" & Img (Output (0).Denominator)
        & " " & Img (Output (1).Numerator) & "/"
        & Img (Output (1).Denominator) & " "
        & Img (Output (2).Numerator) & "/" & Img (Output (2).Denominator);
   end Show_Rref;
   --  docs:end

   --  docs:start polynomial
   function Show_Polynomial return String is
      A      : constant Int64_Array := [2, 1, 1, 2];
      Work   : Int128_Array (0 .. 7);
      Output : Int128_Array (0 .. 2);
      Result : Unit_Result;
   begin
      Polynomial.Characteristic_Polynomial (A, 2, Work, Output, Result);
      return
        "polynomial=" & Img (Output (0)) & "," & Img (Output (1)) & ","
        & Img (Output (2));
   end Show_Polynomial;
   --  docs:end

   function Run return String
   is (Show_Determinant & LF & Show_Error & LF & Show_Solve & LF
       & Show_Adjugate & LF & Show_Rank & LF & Show_Rref & LF
       & Show_Polynomial & LF);

end Linalg_Example;
