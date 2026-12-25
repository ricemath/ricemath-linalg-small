--  SPARK_Mode is On; the text functions are Off (string building).

package body Ricemath_Linalg_Small
  with SPARK_Mode => On
is

   function Pad (S : String) return Name_Text
   with Pre => S'Length <= Max_Name;

   function Img (N : Natural) return String
   with SPARK_Mode => Off;

   function Pad (S : String) return Name_Text is
      R : Name_Text := [others => ' '];
   begin
      R (1 .. S'Length) := S;
      return R;
   end Pad;

   function Make_Invalid_Input (Name, Reason : String) return Error is
   begin
      return
        (Kind           => Invalid_Input,
         Input_Name     => Pad (Name),
         Input_Name_Len => Name'Length,
         Reason         => Pad (Reason),
         Reason_Len     => Reason'Length);
   end Make_Invalid_Input;

   function Make_Length (Name : String; Expected, Found : Natural) return Error
   is
   begin
      return
        (Kind         => Length,
         Arg_Name     => Pad (Name),
         Arg_Name_Len => Name'Length,
         Expected     => Expected,
         Found        => Found);
   end Make_Length;

   function Make_Overflow (Function_Name : String) return Error is
   begin
      return
        (Kind              => Overflow,
         Function_Name     => Pad (Function_Name),
         Function_Name_Len => Function_Name'Length);
   end Make_Overflow;

   function Img (N : Natural) return String with SPARK_Mode => Off is
      S : constant String := Natural'Image (N);
   begin
      return S (S'First + 1 .. S'Last);
   end Img;

   function Error_Text (E : Error) return String with SPARK_Mode => Off is
   begin
      case E.Kind is
         when Invalid_Input  =>
            return
              E.Input_Name (1 .. E.Input_Name_Len)
              & ": "
              & E.Reason (1 .. E.Reason_Len);

         when Length         =>
            return
              E.Arg_Name (1 .. E.Arg_Name_Len)
              & ": length "
              & Img (E.Found)
              & ", expected "
              & Img (E.Expected);

         when Overflow       =>
            return
              E.Function_Name (1 .. E.Function_Name_Len)
              & ": the value does not fit";

         when Singular       =>
            return "a: the matrix is singular";

         when Writer_Failed  =>
            return "the writer reported an error";

         when Rank_Deficient =>
            return "a: the matrix does not have full column rank";
      end case;
   end Error_Text;

end Ricemath_Linalg_Small;
