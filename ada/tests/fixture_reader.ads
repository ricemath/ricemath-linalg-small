--  The reader of the tab-separated fixture tables of tests/fixtures/.
--  Test code only. A bad file or row raises Fixture_Error with the line.

with Ada.Containers.Indefinite_Vectors;

package Fixture_Reader is

   Fixture_Error : exception;

   package String_Vectors is new
     Ada.Containers.Indefinite_Vectors (Positive, String);

   type Table is record
      Columns : String_Vectors.Vector;
      Rows    : String_Vectors.Vector;
      --  Each row is its fields joined by ASCII.HT.
   end record;

   function Parse (Name, Text : String) return Table;
   --  Skips lines that start with '#'. The first other line is the header.
   --  A row with a wrong field count raises Fixture_Error naming its line.

   function Read (Path : String) return Table;

   function Field (Row : String; Index : Positive) return String;
   --  The Index-th tab-separated field of Row (1 is the first).

   function Column (T : Table; Name : String) return Natural;
   --  The 1-based index of Name, or 0 when absent.

   function Count_Fields (Row : String) return Positive;

   function Parse_Float (Text : String) return Long_Float;
   --  Accepts nan, inf, +inf and -inf as the Go reader does.

end Fixture_Reader;
