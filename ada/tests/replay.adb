with Ada.Strings.Fixed;

package body Replay is

   use Fixture_Reader;

   function Rows_Of
     (T : Table; Function_Name : String) return String_Vectors.Vector
   is
      Result : String_Vectors.Vector;
   begin
      for Row of T.Rows loop
         if Field (Row, 1) = Function_Name then
            Result.Append (Row);
         end if;
      end loop;
      if Result.Is_Empty then
         raise Fixture_Error with "no fixture rows for " & Function_Name;
      end if;
      for Row of Result loop
         if Field (Row, 2)'Length = 0
           or else (Field (Row, 3)'Length > 0 and then Field (Row, 4)'Length > 0)
           or else Ada.Strings.Fixed.Index (Field (Row, 5), ";") > 0
         then
            raise Fixture_Error with "bad fixture row for " & Function_Name;
         end if;
      end loop;
      return Result;
   end Rows_Of;

   function Relative_Error (Got, Want : Long_Float) return Long_Float is
      Scale : constant Long_Float := Long_Float'Max (abs Want, 1.0);
   begin
      return abs (Got - Want) / Scale;
   end Relative_Error;

   function Within (Got, Want, Tolerance : Long_Float) return Boolean is
   begin
      if Got /= Got and then Want /= Want then
         return True;
      elsif Got = Want then
         return True;
      end if;
      return Relative_Error (Got, Want) <= Tolerance;
   end Within;

end Replay;
