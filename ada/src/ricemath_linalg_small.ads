--  Exact linear algebra for small integer matrices: shared types.
--  SPARK_Mode is On: this unit has no float arithmetic.

package Ricemath_Linalg_Small
  with SPARK_Mode => On, Pure
is

   Version : constant String := "0.1.0";
   --  The version of the Rust crate.

   type Int128 is range -2**127 .. 2**127 - 1;

   type Int64 is range -2**63 .. 2**63 - 1;

   type Int64_Array is array (Natural range <>) of Int64;
   type Int128_Array is array (Natural range <>) of Int128;

   type Ratio is record
      Numerator   : Int128 := 0;
      Denominator : Int128 := 1;
   end record;
   --  A rational entry of a reduced row echelon form.

   type Error_Kind is
     (Invalid_Input,
      Length,
      Overflow,
      Singular,
      Writer_Failed,
      Rank_Deficient);
   --  One kind for each variant of the Rust Error enum.

   Max_Name : constant := 64;

   subtype Name_Text is String (1 .. Max_Name);

   type Error (Kind : Error_Kind := Singular) is record
      case Kind is
         when Invalid_Input =>
            Input_Name     : Name_Text := [others => ' '];
            Input_Name_Len : Natural range 0 .. Max_Name := 0;
            Reason         : Name_Text := [others => ' '];
            Reason_Len     : Natural range 0 .. Max_Name := 0;

         when Length =>
            Arg_Name     : Name_Text := [others => ' '];
            Arg_Name_Len : Natural range 0 .. Max_Name := 0;
            Expected     : Natural := 0;
            Found        : Natural := 0;

         when Overflow =>
            Function_Name     : Name_Text := [others => ' '];
            Function_Name_Len : Natural range 0 .. Max_Name := 0;

         when Singular | Writer_Failed | Rank_Deficient =>
            null;
      end case;
   end record;

   type Ratio_Array is array (Natural range <>) of Ratio;

   type Int128_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Int128 := 0;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  An Int128 or the error of the Rust Result.

   type Count_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Natural := 0;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  A count or the error of the Rust Result.

   type Unit_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            null;

         when False =>
            Failure : Error;
      end case;
   end record;
   --  Success with no value, or the error of the Rust Result.

   function Make_Invalid_Input (Name, Reason : String) return Error
   with Pre => Name'Length <= Max_Name and then Reason'Length <= Max_Name;

   function Make_Length (Name : String; Expected, Found : Natural) return Error
   with Pre => Name'Length <= Max_Name;

   function Make_Overflow (Function_Name : String) return Error
   with Pre => Function_Name'Length <= Max_Name;

   function Error_Text (E : Error) return String;
   --  The Rust Display text of the error.

end Ricemath_Linalg_Small;
