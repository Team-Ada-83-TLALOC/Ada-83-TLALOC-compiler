with TEXT_IO, Translate_Filter, Expand_Filter, Compress_Filter, Output_Filter, Input_Filter;
procedure U12 is
	-- B04 : Translate_Filter Expand_Filter Compress_Filter Output_Filter Input_Filter
	SORTIE : STRING (1 .. 60) := (others => ' ');
	LONG : NATURAL := 0;
	SOURCE : constant STRING := "ab/c//#d/#$";
	POS : POSITIVE := 1;
	X : CHARACTER := ' ';
	procedure POSER (The_Item : in CHARACTER) is
	begin
		LONG := LONG + 1;
		SORTIE (LONG) := The_Item;
	end POSER;
	procedure POSER_TOUT (The_Items : in STRING) is
	begin
		for K in The_Items'RANGE loop
			POSER (The_Items (K));
		end loop;
	end POSER_TOUT;
	procedure LIGNE is begin POSER ('/'); end LIGNE;
	procedure PAGE is begin POSER ('#'); end PAGE;
	procedure FIN is begin POSER ('$'); end FIN;
	function MAJUSCULE (The_Item : in CHARACTER) return CHARACTER is
	begin
		if The_Item in 'a' .. 'z' then
			return CHARACTER'VAL (CHARACTER'POS (The_Item) - 32);
		end if;
		return The_Item;
	end MAJUSCULE;
	function PREMIER (The_Items : in STRING) return CHARACTER is
	begin
		return The_Items (The_Items'FIRST);
	end PREMIER;
	function TRIPLE (The_Item : in CHARACTER) return STRING is
	begin
		if The_Item = ' ' then
			return "";
		end if;
		return (1 .. 3 => The_Item);
	end TRIPLE;
	procedure LIRE (The_Item : out CHARACTER) is
	begin
		The_Item := SOURCE (POS);
		POS := POS + 1;
	end LIRE;
	procedure SAUTER is begin POS := POS + 1; end SAUTER;
	function FIN_LIGNE return BOOLEAN is begin return SOURCE (POS) = '/'; end FIN_LIGNE;
	function FIN_PAGE return BOOLEAN is begin return SOURCE (POS) = '#'; end FIN_PAGE;
	function FIN_FICHIER return BOOLEAN is begin return SOURCE (POS) = '$'; end FIN_FICHIER;
	package FT is new Translate_Filter (
		Item => CHARACTER,
		Put => POSER,
		Filter => MAJUSCULE);
	package FE is new Expand_Filter (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Put => POSER_TOUT,
		Filter => TRIPLE);
	package FC is new Compress_Filter (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Put => POSER,
		Filter => PREMIER);
	package FO is new Output_Filter (
		Item => CHARACTER,
		Line_Terminator => '!',
		Page_Terminator => '@',
		File_Terminator => '&',
		Put => POSER,
		New_Line => LIGNE,
		New_Page => PAGE,
		End_File => FIN);
	package FI is new Input_Filter (
		Item => CHARACTER,
		Line_Terminator => '!',
		Page_Terminator => '@',
		File_Terminator => '&',
		Get => LIRE,
		Skip_Line => SAUTER,
		Skip_Page => SAUTER,
		Is_End_Of_Line => FIN_LIGNE,
		Is_End_Of_Page => FIN_PAGE,
		Is_End_Of_File => FIN_FICHIER);
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		FT.Translate ('a');
		DIRE (1, "FT.Translate ('a')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		FT.Translate ('Z');
		DIRE (2, "FT.Translate ('Z')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		FT.Translate ('7');
		DIRE (3, "FT.Translate ('7')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "SORTIE (1 .. LONG) [" &
			SORTIE (1 .. LONG) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		LONG := 0;
		DIRE (5, "LONG := 0");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		FE.Expand ('x');
		DIRE (6, "FE.Expand ('x')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		FE.Expand (' ');
		DIRE (7, "FE.Expand (' ')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		FE.Expand ('y');
		DIRE (8, "FE.Expand ('y')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "SORTIE (1 .. LONG) [" &
			SORTIE (1 .. LONG) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		LONG := 0;
		DIRE (10, "LONG := 0");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		FC.Compress ("hello");
		DIRE (11, "FC.Compress ('hello')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		FC.Compress ("w");
		DIRE (12, "FC.Compress ('w')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		FC.Compress (SOURCE (3 .. 5));
		DIRE (13, "FC.Compress (SOURCE (3 .. 5))");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "SORTIE (1 .. LONG) [" &
			SORTIE (1 .. LONG) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		FC.Compress ("");
		DIRE (15, "FC.Compress ('')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "SORTIE (1 .. LONG) [" &
			SORTIE (1 .. LONG) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		LONG := 0;
		DIRE (17, "LONG := 0");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		FO.Output ('a');
		DIRE (18, "FO.Output ('a')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		FO.Output ('b');
		DIRE (19, "FO.Output ('b')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		FO.Output ('!');
		DIRE (20, "FO.Output ('!')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		FO.Output ('c');
		DIRE (21, "FO.Output ('c')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		FO.Output ('!');
		DIRE (22, "FO.Output ('!')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		FO.Output ('!');
		DIRE (23, "FO.Output ('!')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		FO.Output ('@');
		DIRE (24, "FO.Output ('@')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		FO.Output ('d');
		DIRE (25, "FO.Output ('d')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		FO.Output ('!');
		DIRE (26, "FO.Output ('!')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		FO.Output ('@');
		DIRE (27, "FO.Output ('@')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		FO.Output ('&');
		DIRE (28, "FO.Output ('&')");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "SORTIE (1 .. LONG) [" &
			SORTIE (1 .. LONG) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (30, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (32, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (34, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (36, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (38, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (40, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (42, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (44, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (46, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (48, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (50, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (52, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (54, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		POS := 1;
		DIRE (56, "POS := 1");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		FI.Clear;
		DIRE (57, "FI.Clear");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (58, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (60, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		FI.Input (X);
		DIRE (62, "FI.Input (X)");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U12 FIN");
end U12;
