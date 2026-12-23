--  The replay helper: the rows of one function and the comparison rule of
--  the Rust and Go replays. Test code only.

with Fixture_Reader;

package Replay is

   function Rows_Of
     (T : Fixture_Reader.Table; Function_Name : String)
      return Fixture_Reader.String_Vectors.Vector;
   --  The rows of one function. Raises Fixture_Error when there is none, or
   --  when a row has no argument, or both an error and a value, or a scale
   --  with ';'.

   function Relative_Error (Got, Want : Long_Float) return Long_Float;
   --  |Got - Want| / max (|Want|, 1).

   function Within (Got, Want, Tolerance : Long_Float) return Boolean;
   --  True when Relative_Error <= Tolerance. Equal infinities and two NaN
   --  values are within any tolerance.

end Replay;
