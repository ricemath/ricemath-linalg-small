with Ada.Characters.Handling;
with Ada.Strings.Fixed;
with Ada.Text_IO;

package body Fixture_Reader is

   Tab : constant Character := ASCII.HT;

   function Count_Fields (Row : String) return Positive is
      N : Positive := 1;
   begin
      for C of Row loop
         if C = Tab then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count_Fields;

   function Field (Row : String; Index : Positive) return String is
      First : Positive := Row'First;
      Count : Positive := 1;
   begin
      for I in Row'Range loop
         if Row (I) = Tab then
            if Count = Index then
               return Row (First .. I - 1);
            end if;
            Count := Count + 1;
            First := I + 1;
         end if;
      end loop;
      if Count = Index then
         return Row (First .. Row'Last);
      end if;
      raise Fixture_Error with "no field" & Index'Image;
   end Field;

   function Strip_CR (Line : String) return String
   is (if Line'Length > 0 and then Line (Line'Last) = ASCII.CR
       then Line (Line'First .. Line'Last - 1)
       else Line);

   procedure Add_Line
     (T : in out Table; Name, Line : String; Number : Positive)
   is
      Text : constant String := Strip_CR (Line);
   begin
      if Text'Length > 0 and then Text (Text'First) = '#' then
         return;
      end if;
      if T.Columns.Is_Empty then
         for I in 1 .. Count_Fields (Text) loop
            T.Columns.Append (Field (Text, I));
         end loop;
      elsif Count_Fields (Text) /= Natural (T.Columns.Length) then
         raise Fixture_Error
           with
             "fixture "
             & Name
             & ": line"
             & Number'Image
             & " has"
             & Count_Fields (Text)'Image
             & " fields, expected"
             & T.Columns.Length'Image;
      else
         T.Rows.Append (Text);
      end if;
   end Add_Line;

   function Parse (Name, Text : String) return Table is
      Result : Table;
      First  : Positive := Text'First;
      Number : Positive := 1;
   begin
      for I in Text'Range loop
         if Text (I) = ASCII.LF then
            Add_Line (Result, Name, Text (First .. I - 1), Number);
            First := I + 1;
            Number := Number + 1;
         end if;
      end loop;
      if First <= Text'Last then
         Add_Line (Result, Name, Text (First .. Text'Last), Number);
      end if;
      if Result.Columns.Is_Empty then
         raise Fixture_Error with "fixture " & Name & ": missing header";
      end if;
      return Result;
   end Parse;

   function Read (Path : String) return Table is
      File   : Ada.Text_IO.File_Type;
      Buffer : String (1 .. 4096);
      Last   : Natural;
      Text   : String (1 .. 2_000_000);
      Used   : Natural := 0;
   begin
      begin
         Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      exception
         when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error =>
            raise Fixture_Error with "read fixture: " & Path;
      end;
      while not Ada.Text_IO.End_Of_File (File) loop
         Ada.Text_IO.Get_Line (File, Buffer, Last);
         if Last = Buffer'Last then
            raise Fixture_Error with "fixture " & Path & ": line too long";
         end if;
         if Used + Last + 1 > Text'Last then
            raise Fixture_Error with "fixture " & Path & ": file too large";
         end if;
         Text (Used + 1 .. Used + Last) := Buffer (1 .. Last);
         Text (Used + Last + 1) := ASCII.LF;
         Used := Used + Last + 1;
      end loop;
      Ada.Text_IO.Close (File);
      return Parse (Path, Text (1 .. Used));
   end Read;

   function Column (T : Table; Name : String) return Natural is
   begin
      for I in 1 .. Natural (T.Columns.Length) loop
         if T.Columns (I) = Name then
            return I;
         end if;
      end loop;
      return 0;
   end Column;

   function Parse_Float (Text : String) return Long_Float is
      Lower : constant String := Ada.Characters.Handling.To_Lower (Text);
      Big   : Long_Float := Long_Float'Last;
      Inf   : Long_Float;
   begin
      Inf := Big * Big;
      if Lower = "inf" or else Lower = "+inf" then
         return Inf;
      elsif Lower = "-inf" then
         return -Inf;
      elsif Lower = "nan" then
         return Inf - Inf;
      end if;
      return Long_Float'Value (Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both));
   exception
      when Constraint_Error =>
         raise Fixture_Error with "fixture float """ & Text & """";
   end Parse_Float;

end Fixture_Reader;
