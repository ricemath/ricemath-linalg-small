with Ada.Strings.Fixed;
with Ada.Text_IO;
with AUnit.Assertions; use AUnit.Assertions;
with Linalg_Example;

package body Docs_Tests is

   LF : constant Character := ASCII.LF;

   Doc_Path   : constant String := "docs/ada.md";
   Alire_Path : constant String := "ada/alire.toml";
   Example    : constant String := "ada/examples/linalg_example.adb";
   Marker     : constant String :=
     "<!-- expected output of ada/examples/linalg_example.adb -->";

   type Text_Access is access constant String;

   function Contains (Text, Part : String) return Boolean
   is (Ada.Strings.Fixed.Index (Text, Part) > 0);

   function Read_File (Path : String) return String is
      File   : Ada.Text_IO.File_Type;
      Result : String (1 .. 200_000);
      Last   : Natural := 0;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
         begin
            Result (Last + 1 .. Last + Line'Length + 1) := Line & LF;
            Last := Last + Line'Length + 1;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Result (1 .. Last);
   end Read_File;

   --  The text of the first fenced block after Marker.
   function Expected_Block (Doc : String) return String is
      At_Marker : constant Natural := Ada.Strings.Fixed.Index (Doc, Marker);
      Fence     : constant String := "```text" & LF;
      Start     : Natural;
      Stop      : Natural;
   begin
      if At_Marker = 0 then
         return "";
      end if;
      Start :=
        Ada.Strings.Fixed.Index (Doc (At_Marker .. Doc'Last), Fence);
      if Start = 0 then
         return "";
      end if;
      Start := Start + Fence'Length;
      Stop := Ada.Strings.Fixed.Index (Doc (Start .. Doc'Last), "```");
      if Stop = 0 then
         return "";
      end if;
      return Doc (Start .. Stop - 1);
   end Expected_Block;

   function Line_Of (Text : String; Number : Positive) return String is
      First : Positive := Text'First;
      Count : Positive := 1;
   begin
      for I in Text'Range loop
         if Text (I) = LF then
            if Count = Number then
               return Text (First .. I - 1);
            end if;
            Count := Count + 1;
            First := I + 1;
         end if;
      end loop;
      return "";
   end Line_Of;

   function Line_Count (Text : String) return Natural is
      N : Natural := 0;
   begin
      for C of Text loop
         if C = LF then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Line_Count;

   function Output_Mismatch (Doc, Want : String) return Natural is
      Got   : constant String := Expected_Block (Doc);
      Lines : constant Natural := Natural'Max (Line_Count (Got), Line_Count (Want));
   begin
      for N in 1 .. Lines loop
         if Line_Of (Got, N) /= Line_Of (Want, N) then
            return N;
         end if;
      end loop;
      return 0;
   end Output_Mismatch;

   --  Every code part between "docs:start" and "docs:end" of the example
   --  is in the document, line for line.
   procedure Check_Code (Doc, Source : String) is
      Start_Tag : constant String := "--  docs:start";
      End_Tag   : constant String := "--  docs:end";
      From      : Positive := Source'First;
      Parts     : Natural := 0;
   begin
      loop
         declare
            S : constant Natural :=
              Ada.Strings.Fixed.Index (Source (From .. Source'Last), Start_Tag);
         begin
            exit when S = 0;
            declare
               Body_Start : constant Positive :=
                 Ada.Strings.Fixed.Index
                   (Source (S .. Source'Last), String'(1 => LF)) + 1;
               E          : constant Natural :=
                 Ada.Strings.Fixed.Index
                   (Source (Body_Start .. Source'Last), End_Tag);
               Stop       : Positive := E - 1;
            begin
               while Source (Stop) /= LF loop
                  Stop := Stop - 1;
               end loop;
               declare
                  Code : constant String := Source (Body_Start .. Stop);
               begin
                  Assert
                    (Contains (Doc, Code),
                     "docs/ada.md lacks the example code that starts at line"
                     & Natural'Image (Line_Count (Source (Source'First .. S)) + 1));
                  Parts := Parts + 1;
                  From := E + End_Tag'Length;
               end;
            end;
         end;
      end loop;
      Assert (Parts = 7, "the example has 7 code parts");
   end Check_Code;

   procedure Check_Functions (Doc : String) is
      Names : constant array (1 .. 6) of Text_Access :=
        [new String'("Determinant"),
         new String'("Solve"),
         new String'("Adjugate"),
         new String'("Rank"),
         new String'("Rref"),
         new String'("Characteristic_Polynomial")];
      Parts : constant array (1 .. 8) of Text_Access :=
        [new String'("**In plain words:**"),
         new String'("**Call:**"),
         new String'("**Inputs:**"),
         new String'("**Result:**"),
         new String'("**Errors:**"),
         new String'("**Example:**"),
         new String'("**Method:**"),
         new String'("| Name | Type | Unit | Meaning | Limits |")];
   begin
      for Name of Names loop
         declare
            Heading : constant String := "### " & Name.all & LF;
            At_Head : constant Natural :=
              Ada.Strings.Fixed.Index (Doc, Heading);
            Next    : Natural;
         begin
            Assert (At_Head > 0, "docs/ada.md has no section " & Name.all);
            Next :=
              Ada.Strings.Fixed.Index
                (Doc (At_Head + Heading'Length .. Doc'Last), "### ");
            if Next = 0 then
               Next :=
                 Ada.Strings.Fixed.Index
                   (Doc (At_Head + Heading'Length .. Doc'Last), "## ");
            end if;
            for Part of Parts loop
               Assert
                 (Contains (Doc (At_Head .. Next), Part.all),
                  "section " & Name.all & " lacks " & Part.all);
            end loop;
         end;
      end loop;
   end Check_Functions;

   --  Each public procedure of the specs has a section.
   procedure Check_Specs (Doc : String) is
      Specs : constant array (1 .. 4) of Text_Access :=
        [new String'("ada/src/ricemath_linalg_small-determinant.ads"),
         new String'("ada/src/ricemath_linalg_small-echelon.ads"),
         new String'("ada/src/ricemath_linalg_small-polynomial.ads"),
         new String'("ada/src/ricemath_linalg_small-solve.ads")];
      Key   : constant String := LF & "   procedure ";
   begin
      for Path of Specs loop
         declare
            Text  : constant String := Read_File (Path.all);
            From  : Positive := Text'First;
            Found : Natural := 0;
         begin
            loop
               declare
                  S : constant Natural :=
                    Ada.Strings.Fixed.Index (Text (From .. Text'Last), Key);
               begin
                  exit when S = 0;
                  declare
                     First : constant Positive := S + Key'Length;
                     Stop  : Positive := First;
                  begin
                     while Text (Stop) not in ' ' | LF | ';' loop
                        Stop := Stop + 1;
                     end loop;
                     Assert
                       (Contains
                          (Doc, "### " & Text (First .. Stop - 1) & LF),
                        "docs/ada.md has no section for "
                        & Text (First .. Stop - 1));
                     Found := Found + 1;
                     From := Stop;
                  end;
               end;
            end loop;
            Assert (Found > 0, Path.all & " has no public procedure");
         end;
      end loop;
   end Check_Specs;

   procedure Check_Alire is
      Text : constant String := Read_File (Alire_Path);
      Keys : constant array (1 .. 9) of Text_Access :=
        [new String'(LF & "description = "),
         new String'(LF & "long-description = "),
         new String'(LF & "website = "),
         new String'(LF & "authors = [""Kevin J. Rice""]"),
         new String'
           (LF & "maintainers = [""Kevin J. Rice <info@ricemath.com>""]"),
         new String'(LF & "maintainers-logins = [""justanyone""]"),
         new String'(LF & "licenses = "),
         new String'(LF & "tags = "),
         new String'("https://ricemath.com/linalg-small")];
      Mark : constant String := "description = """;
      From : constant Natural := Ada.Strings.Fixed.Index (Text, LF & Mark);
   begin
      for Key of Keys loop
         Assert (Contains (Text, Key.all), "alire.toml lacks" & Key.all);
      end loop;
      Assert (From > 0, "description");
      declare
         First : constant Positive := From + 1 + Mark'Length;
         Last  : constant Natural :=
           Ada.Strings.Fixed.Index (Text (First .. Text'Last), """");
      begin
         Assert (Last > First, "description is empty");
         Assert (Last - First <= 72, "description is longer than 72");
      end;
   end Check_Alire;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String
   is (AUnit.Format ("docs/ada.md and ada/alire.toml"));

   overriding
   procedure Run_Test (T : in out Test_Case) is
      pragma Unreferenced (T);
      Doc  : constant String := Read_File (Doc_Path);
      Want : constant String := Linalg_Example.Run;
      Bad  : constant Natural := Output_Mismatch (Doc, Want);
   begin
      Check_Functions (Doc);
      Check_Specs (Doc);
      Check_Code (Doc, Read_File (Example));
      Assert
        (Bad = 0,
         "docs/ada.md: output line" & Natural'Image (Bad) & " differs: "
         & Line_Of (Expected_Block (Doc), Natural'Max (Bad, 1)));
      --  A changed line is found and named.
      Assert
        (Output_Mismatch
           (Marker & LF & "```text" & LF & "determinant=-15" & LF & "```"
            & LF,
            "determinant=-14" & LF)
         = 1,
         "a changed line is named");
      Check_Alire;
   end Run_Test;

end Docs_Tests;
