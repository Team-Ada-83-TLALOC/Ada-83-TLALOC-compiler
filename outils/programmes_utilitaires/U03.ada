with TEXT_IO, String_Utilities;
procedure U03 is
	-- B04 : String_Utilities
	package SU renames String_Utilities;
	S : STRING (1 .. 14) := (others => ' ');
	CTL : constant STRING := ASCII.BEL & ASCII.LF;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		S := "hello World 42";
		DIRE (1, "S := 'hello World 42'");
	exception
		when SU.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		SU.Make_Uppercase (S);
		DIRE (2, "SU.Make_Uppercase (S)");
	exception
		when SU.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		SU.Make_Lowercase (S);
		DIRE (4, "SU.Make_Lowercase (S)");
	exception
		when SU.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		SU.Capitalize (S);
		DIRE (6, "SU.Capitalize (S)");
	exception
		when SU.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		SU.Uncapitalize (S);
		DIRE (8, "SU.Uncapitalize (S)");
	exception
		when SU.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		SU.Replace ('l', 'L', S);
		DIRE (10, "SU.Replace ('l', 'L', S)");
	exception
		when SU.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		SU.Replace ('o', '0', S, FALSE);
		DIRE (12, "SU.Replace ('o', '0', S, FALSE)");
	exception
		when SU.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		SU.Replace ('H', 'j', S, FALSE);
		DIRE (14, "SU.Replace ('H', 'j', S, FALSE)");
	exception
		when SU.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		SU.Replace ('H', 'k', S);
		DIRE (16, "SU.Replace ('H', 'k', S)");
	exception
		when SU.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "S [" &
			S & "]");
	exception
		when SU.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "SU.Uppercase ('Mixed Case 9') [" &
			SU.Uppercase ("Mixed Case 9") & "]");
	exception
		when SU.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "SU.Lowercase ('Mixed Case 9') [" &
			SU.Lowercase ("Mixed Case 9") & "]");
	exception
		when SU.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "SU.Capitalized ('Mixed Case 9') [" &
			SU.Capitalized ("Mixed Case 9") & "]");
	exception
		when SU.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "SU.Uncapitalized ('Mixed Case 9') [" &
			SU.Uncapitalized ("Mixed Case 9") & "]");
	exception
		when SU.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "SU.Uppercase ('') [" &
			SU.Uppercase ("") & "]");
	exception
		when SU.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "SU.Lowercase ('') [" &
			SU.Lowercase ("") & "]");
	exception
		when SU.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "SU.Capitalized ('') [" &
			SU.Capitalized ("") & "]");
	exception
		when SU.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "SU.Uncapitalized ('') [" &
			SU.Uncapitalized ("") & "]");
	exception
		when SU.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "SU.Uppercase ('x') [" &
			SU.Uppercase ("x") & "]");
	exception
		when SU.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "SU.Lowercase ('x') [" &
			SU.Lowercase ("x") & "]");
	exception
		when SU.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "SU.Capitalized ('x') [" &
			SU.Capitalized ("x") & "]");
	exception
		when SU.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "SU.Uncapitalized ('x') [" &
			SU.Uncapitalized ("x") & "]");
	exception
		when SU.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "SU.Uppercase ('ALL UP') [" &
			SU.Uppercase ("ALL UP") & "]");
	exception
		when SU.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "SU.Lowercase ('ALL UP') [" &
			SU.Lowercase ("ALL UP") & "]");
	exception
		when SU.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "SU.Capitalized ('ALL UP') [" &
			SU.Capitalized ("ALL UP") & "]");
	exception
		when SU.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "SU.Uncapitalized ('ALL UP') [" &
			SU.Uncapitalized ("ALL UP") & "]");
	exception
		when SU.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "SU.Replaced ('a', 'b', 'banana') [" &
			SU.Replaced ('a', 'b', "banana") & "]");
	exception
		when SU.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "SU.Replaced ('A', '*', 'banana', FALSE) [" &
			SU.Replaced ('A', '*', "banana", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "SU.Replaced ('A', '*', 'banana') [" &
			SU.Replaced ('A', '*', "banana") & "]");
	exception
		when SU.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "SU.Is_Null ('') " &
			BOOLEAN'IMAGE (SU.Is_Null ("")));
	exception
		when SU.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "SU.Is_Control ('') " &
			BOOLEAN'IMAGE (SU.Is_Control ("")));
	exception
		when SU.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "SU.Is_Graphic ('') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("")));
	exception
		when SU.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "SU.Is_Uppercase ('') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("")));
	exception
		when SU.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "SU.Is_Lowercase ('') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("")));
	exception
		when SU.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "SU.Is_Digit ('') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("")));
	exception
		when SU.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "SU.Is_Alphabetic ('') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("")));
	exception
		when SU.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "SU.Is_Alphanumeric ('') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("")));
	exception
		when SU.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "SU.Is_Special ('') " &
			BOOLEAN'IMAGE (SU.Is_Special ("")));
	exception
		when SU.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "SU.Is_Null ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Null ("abc")));
	exception
		when SU.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "SU.Is_Control ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Control ("abc")));
	exception
		when SU.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "SU.Is_Graphic ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("abc")));
	exception
		when SU.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "SU.Is_Uppercase ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("abc")));
	exception
		when SU.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "SU.Is_Lowercase ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("abc")));
	exception
		when SU.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "SU.Is_Digit ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("abc")));
	exception
		when SU.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "SU.Is_Alphabetic ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("abc")));
	exception
		when SU.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "SU.Is_Alphanumeric ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("abc")));
	exception
		when SU.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "SU.Is_Special ('abc') " &
			BOOLEAN'IMAGE (SU.Is_Special ("abc")));
	exception
		when SU.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "SU.Is_Null ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Null ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "SU.Is_Control ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Control ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "SU.Is_Graphic ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "SU.Is_Uppercase ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "SU.Is_Lowercase ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "SU.Is_Digit ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "SU.Is_Alphabetic ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "SU.Is_Alphanumeric ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "SU.Is_Special ('ABC') " &
			BOOLEAN'IMAGE (SU.Is_Special ("ABC")));
	exception
		when SU.Lexical_Error => DIRE (63, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "SU.Is_Null ('123') " &
			BOOLEAN'IMAGE (SU.Is_Null ("123")));
	exception
		when SU.Lexical_Error => DIRE (64, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "SU.Is_Control ('123') " &
			BOOLEAN'IMAGE (SU.Is_Control ("123")));
	exception
		when SU.Lexical_Error => DIRE (65, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "SU.Is_Graphic ('123') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("123")));
	exception
		when SU.Lexical_Error => DIRE (66, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "SU.Is_Uppercase ('123') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("123")));
	exception
		when SU.Lexical_Error => DIRE (67, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		DIRE (68, "SU.Is_Lowercase ('123') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("123")));
	exception
		when SU.Lexical_Error => DIRE (68, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		DIRE (69, "SU.Is_Digit ('123') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("123")));
	exception
		when SU.Lexical_Error => DIRE (69, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "SU.Is_Alphabetic ('123') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("123")));
	exception
		when SU.Lexical_Error => DIRE (70, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	begin
		DIRE (71, "SU.Is_Alphanumeric ('123') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("123")));
	exception
		when SU.Lexical_Error => DIRE (71, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (71, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (71, "exception AUTRE");
	end;
	begin
		DIRE (72, "SU.Is_Special ('123') " &
			BOOLEAN'IMAGE (SU.Is_Special ("123")));
	exception
		when SU.Lexical_Error => DIRE (72, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (72, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (72, "exception AUTRE");
	end;
	begin
		DIRE (73, "SU.Is_Null ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Null ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (73, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (73, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (73, "exception AUTRE");
	end;
	begin
		DIRE (74, "SU.Is_Control ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Control ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (74, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (74, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (74, "exception AUTRE");
	end;
	begin
		DIRE (75, "SU.Is_Graphic ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (75, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (75, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (75, "exception AUTRE");
	end;
	begin
		DIRE (76, "SU.Is_Uppercase ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (76, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (76, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (76, "exception AUTRE");
	end;
	begin
		DIRE (77, "SU.Is_Lowercase ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (77, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (77, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (77, "exception AUTRE");
	end;
	begin
		DIRE (78, "SU.Is_Digit ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (78, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (78, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (78, "exception AUTRE");
	end;
	begin
		DIRE (79, "SU.Is_Alphabetic ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (79, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (79, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (79, "exception AUTRE");
	end;
	begin
		DIRE (80, "SU.Is_Alphanumeric ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (80, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (80, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (80, "exception AUTRE");
	end;
	begin
		DIRE (81, "SU.Is_Special ('a1B2') " &
			BOOLEAN'IMAGE (SU.Is_Special ("a1B2")));
	exception
		when SU.Lexical_Error => DIRE (81, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (81, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (81, "exception AUTRE");
	end;
	begin
		DIRE (82, "SU.Is_Null ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Null ("a b")));
	exception
		when SU.Lexical_Error => DIRE (82, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (82, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (82, "exception AUTRE");
	end;
	begin
		DIRE (83, "SU.Is_Control ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Control ("a b")));
	exception
		when SU.Lexical_Error => DIRE (83, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (83, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (83, "exception AUTRE");
	end;
	begin
		DIRE (84, "SU.Is_Graphic ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("a b")));
	exception
		when SU.Lexical_Error => DIRE (84, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (84, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (84, "exception AUTRE");
	end;
	begin
		DIRE (85, "SU.Is_Uppercase ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("a b")));
	exception
		when SU.Lexical_Error => DIRE (85, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (85, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (85, "exception AUTRE");
	end;
	begin
		DIRE (86, "SU.Is_Lowercase ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("a b")));
	exception
		when SU.Lexical_Error => DIRE (86, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (86, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (86, "exception AUTRE");
	end;
	begin
		DIRE (87, "SU.Is_Digit ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("a b")));
	exception
		when SU.Lexical_Error => DIRE (87, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (87, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (87, "exception AUTRE");
	end;
	begin
		DIRE (88, "SU.Is_Alphabetic ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("a b")));
	exception
		when SU.Lexical_Error => DIRE (88, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (88, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (88, "exception AUTRE");
	end;
	begin
		DIRE (89, "SU.Is_Alphanumeric ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("a b")));
	exception
		when SU.Lexical_Error => DIRE (89, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (89, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (89, "exception AUTRE");
	end;
	begin
		DIRE (90, "SU.Is_Special ('a b') " &
			BOOLEAN'IMAGE (SU.Is_Special ("a b")));
	exception
		when SU.Lexical_Error => DIRE (90, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (90, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (90, "exception AUTRE");
	end;
	begin
		DIRE (91, "SU.Is_Null ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Null ("!?")));
	exception
		when SU.Lexical_Error => DIRE (91, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (91, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (91, "exception AUTRE");
	end;
	begin
		DIRE (92, "SU.Is_Control ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Control ("!?")));
	exception
		when SU.Lexical_Error => DIRE (92, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (92, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (92, "exception AUTRE");
	end;
	begin
		DIRE (93, "SU.Is_Graphic ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Graphic ("!?")));
	exception
		when SU.Lexical_Error => DIRE (93, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (93, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (93, "exception AUTRE");
	end;
	begin
		DIRE (94, "SU.Is_Uppercase ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Uppercase ("!?")));
	exception
		when SU.Lexical_Error => DIRE (94, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (94, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (94, "exception AUTRE");
	end;
	begin
		DIRE (95, "SU.Is_Lowercase ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Lowercase ("!?")));
	exception
		when SU.Lexical_Error => DIRE (95, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (95, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (95, "exception AUTRE");
	end;
	begin
		DIRE (96, "SU.Is_Digit ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Digit ("!?")));
	exception
		when SU.Lexical_Error => DIRE (96, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (96, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (96, "exception AUTRE");
	end;
	begin
		DIRE (97, "SU.Is_Alphabetic ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic ("!?")));
	exception
		when SU.Lexical_Error => DIRE (97, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (97, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (97, "exception AUTRE");
	end;
	begin
		DIRE (98, "SU.Is_Alphanumeric ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric ("!?")));
	exception
		when SU.Lexical_Error => DIRE (98, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (98, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (98, "exception AUTRE");
	end;
	begin
		DIRE (99, "SU.Is_Special ('!?') " &
			BOOLEAN'IMAGE (SU.Is_Special ("!?")));
	exception
		when SU.Lexical_Error => DIRE (99, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (99, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (99, "exception AUTRE");
	end;
	begin
		DIRE (100, "SU.Is_Null (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Null (CTL)));
	exception
		when SU.Lexical_Error => DIRE (100, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (100, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (100, "exception AUTRE");
	end;
	begin
		DIRE (101, "SU.Is_Control (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Control (CTL)));
	exception
		when SU.Lexical_Error => DIRE (101, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (101, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (101, "exception AUTRE");
	end;
	begin
		DIRE (102, "SU.Is_Graphic (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Graphic (CTL)));
	exception
		when SU.Lexical_Error => DIRE (102, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (102, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (102, "exception AUTRE");
	end;
	begin
		DIRE (103, "SU.Is_Uppercase (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Uppercase (CTL)));
	exception
		when SU.Lexical_Error => DIRE (103, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (103, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (103, "exception AUTRE");
	end;
	begin
		DIRE (104, "SU.Is_Lowercase (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Lowercase (CTL)));
	exception
		when SU.Lexical_Error => DIRE (104, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (104, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (104, "exception AUTRE");
	end;
	begin
		DIRE (105, "SU.Is_Digit (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Digit (CTL)));
	exception
		when SU.Lexical_Error => DIRE (105, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (105, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (105, "exception AUTRE");
	end;
	begin
		DIRE (106, "SU.Is_Alphabetic (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Alphabetic (CTL)));
	exception
		when SU.Lexical_Error => DIRE (106, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (106, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (106, "exception AUTRE");
	end;
	begin
		DIRE (107, "SU.Is_Alphanumeric (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Alphanumeric (CTL)));
	exception
		when SU.Lexical_Error => DIRE (107, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (107, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (107, "exception AUTRE");
	end;
	begin
		DIRE (108, "SU.Is_Special (CTL) " &
			BOOLEAN'IMAGE (SU.Is_Special (CTL)));
	exception
		when SU.Lexical_Error => DIRE (108, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (108, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (108, "exception AUTRE");
	end;
	begin
		DIRE (109, "SU.Centered ('abc', 9, '.') [" &
			SU.Centered ("abc", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (109, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (109, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (109, "exception AUTRE");
	end;
	begin
		DIRE (110, "SU.Left_Justified ('abc', 9, '.') [" &
			SU.Left_Justified ("abc", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (110, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (110, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (110, "exception AUTRE");
	end;
	begin
		DIRE (111, "SU.Right_Justified ('abc', 9, '.') [" &
			SU.Right_Justified ("abc", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (111, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (111, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (111, "exception AUTRE");
	end;
	begin
		DIRE (112, "SU.Centered ('abcd', 9, '.') [" &
			SU.Centered ("abcd", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (112, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (112, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (112, "exception AUTRE");
	end;
	begin
		DIRE (113, "SU.Left_Justified ('abcd', 9, '.') [" &
			SU.Left_Justified ("abcd", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (113, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (113, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (113, "exception AUTRE");
	end;
	begin
		DIRE (114, "SU.Right_Justified ('abcd', 9, '.') [" &
			SU.Right_Justified ("abcd", 9, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (114, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (114, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (114, "exception AUTRE");
	end;
	begin
		DIRE (115, "SU.Centered ('abc', 3, '.') [" &
			SU.Centered ("abc", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (115, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (115, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (115, "exception AUTRE");
	end;
	begin
		DIRE (116, "SU.Left_Justified ('abc', 3, '.') [" &
			SU.Left_Justified ("abc", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (116, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (116, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (116, "exception AUTRE");
	end;
	begin
		DIRE (117, "SU.Right_Justified ('abc', 3, '.') [" &
			SU.Right_Justified ("abc", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (117, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (117, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (117, "exception AUTRE");
	end;
	begin
		DIRE (118, "SU.Centered ('abc', 4, '.') [" &
			SU.Centered ("abc", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (118, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (118, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (118, "exception AUTRE");
	end;
	begin
		DIRE (119, "SU.Left_Justified ('abc', 4, '.') [" &
			SU.Left_Justified ("abc", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (119, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (119, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (119, "exception AUTRE");
	end;
	begin
		DIRE (120, "SU.Right_Justified ('abc', 4, '.') [" &
			SU.Right_Justified ("abc", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (120, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (120, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (120, "exception AUTRE");
	end;
	begin
		DIRE (121, "SU.Centered ('abcdef', 3, '.') [" &
			SU.Centered ("abcdef", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (121, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (121, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (121, "exception AUTRE");
	end;
	begin
		DIRE (122, "SU.Left_Justified ('abcdef', 3, '.') [" &
			SU.Left_Justified ("abcdef", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (122, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (122, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (122, "exception AUTRE");
	end;
	begin
		DIRE (123, "SU.Right_Justified ('abcdef', 3, '.') [" &
			SU.Right_Justified ("abcdef", 3, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (123, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (123, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (123, "exception AUTRE");
	end;
	begin
		DIRE (124, "SU.Centered ('', 4, '.') [" &
			SU.Centered ("", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (124, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (124, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (124, "exception AUTRE");
	end;
	begin
		DIRE (125, "SU.Left_Justified ('', 4, '.') [" &
			SU.Left_Justified ("", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (125, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (125, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (125, "exception AUTRE");
	end;
	begin
		DIRE (126, "SU.Right_Justified ('', 4, '.') [" &
			SU.Right_Justified ("", 4, '.') & "]");
	exception
		when SU.Lexical_Error => DIRE (126, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (126, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (126, "exception AUTRE");
	end;
	begin
		DIRE (127, "SU.Stripped (' ', '  a b  ') [" &
			SU.Stripped (' ', "  a b  ") & "]");
	exception
		when SU.Lexical_Error => DIRE (127, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (127, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (127, "exception AUTRE");
	end;
	begin
		DIRE (128, "SU.Stripped ('x', '  a b  ', FALSE) [" &
			SU.Stripped ('x', "  a b  ", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (128, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (128, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (128, "exception AUTRE");
	end;
	begin
		DIRE (129, "SU.Stripped_Leading (' ', '  a b  ') [" &
			SU.Stripped_Leading (' ', "  a b  ") & "]");
	exception
		when SU.Lexical_Error => DIRE (129, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (129, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (129, "exception AUTRE");
	end;
	begin
		DIRE (130, "SU.Stripped_Trailing (' ', '  a b  ') [" &
			SU.Stripped_Trailing (' ', "  a b  ") & "]");
	exception
		when SU.Lexical_Error => DIRE (130, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (130, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (130, "exception AUTRE");
	end;
	begin
		DIRE (131, "SU.Stripped_Leading ('X', '  a b  ', FALSE) [" &
			SU.Stripped_Leading ('X', "  a b  ", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (131, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (131, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (131, "exception AUTRE");
	end;
	begin
		DIRE (132, "SU.Stripped_Trailing ('X', '  a b  ', FALSE) [" &
			SU.Stripped_Trailing ('X', "  a b  ", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (132, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (132, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (132, "exception AUTRE");
	end;
	begin
		DIRE (133, "SU.Stripped (' ', 'aXbxA') [" &
			SU.Stripped (' ', "aXbxA") & "]");
	exception
		when SU.Lexical_Error => DIRE (133, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (133, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (133, "exception AUTRE");
	end;
	begin
		DIRE (134, "SU.Stripped ('x', 'aXbxA', FALSE) [" &
			SU.Stripped ('x', "aXbxA", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (134, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (134, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (134, "exception AUTRE");
	end;
	begin
		DIRE (135, "SU.Stripped_Leading (' ', 'aXbxA') [" &
			SU.Stripped_Leading (' ', "aXbxA") & "]");
	exception
		when SU.Lexical_Error => DIRE (135, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (135, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (135, "exception AUTRE");
	end;
	begin
		DIRE (136, "SU.Stripped_Trailing (' ', 'aXbxA') [" &
			SU.Stripped_Trailing (' ', "aXbxA") & "]");
	exception
		when SU.Lexical_Error => DIRE (136, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (136, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (136, "exception AUTRE");
	end;
	begin
		DIRE (137, "SU.Stripped_Leading ('X', 'aXbxA', FALSE) [" &
			SU.Stripped_Leading ('X', "aXbxA", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (137, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (137, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (137, "exception AUTRE");
	end;
	begin
		DIRE (138, "SU.Stripped_Trailing ('X', 'aXbxA', FALSE) [" &
			SU.Stripped_Trailing ('X', "aXbxA", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (138, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (138, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (138, "exception AUTRE");
	end;
	begin
		DIRE (139, "SU.Stripped (' ', 'xxxx') [" &
			SU.Stripped (' ', "xxxx") & "]");
	exception
		when SU.Lexical_Error => DIRE (139, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (139, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (139, "exception AUTRE");
	end;
	begin
		DIRE (140, "SU.Stripped ('x', 'xxxx', FALSE) [" &
			SU.Stripped ('x', "xxxx", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (140, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (140, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (140, "exception AUTRE");
	end;
	begin
		DIRE (141, "SU.Stripped_Leading (' ', 'xxxx') [" &
			SU.Stripped_Leading (' ', "xxxx") & "]");
	exception
		when SU.Lexical_Error => DIRE (141, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (141, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (141, "exception AUTRE");
	end;
	begin
		DIRE (142, "SU.Stripped_Trailing (' ', 'xxxx') [" &
			SU.Stripped_Trailing (' ', "xxxx") & "]");
	exception
		when SU.Lexical_Error => DIRE (142, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (142, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (142, "exception AUTRE");
	end;
	begin
		DIRE (143, "SU.Stripped_Leading ('X', 'xxxx', FALSE) [" &
			SU.Stripped_Leading ('X', "xxxx", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (143, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (143, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (143, "exception AUTRE");
	end;
	begin
		DIRE (144, "SU.Stripped_Trailing ('X', 'xxxx', FALSE) [" &
			SU.Stripped_Trailing ('X', "xxxx", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (144, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (144, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (144, "exception AUTRE");
	end;
	begin
		DIRE (145, "SU.Stripped (' ', '') [" &
			SU.Stripped (' ', "") & "]");
	exception
		when SU.Lexical_Error => DIRE (145, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (145, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (145, "exception AUTRE");
	end;
	begin
		DIRE (146, "SU.Stripped ('x', '', FALSE) [" &
			SU.Stripped ('x', "", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (146, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (146, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (146, "exception AUTRE");
	end;
	begin
		DIRE (147, "SU.Stripped_Leading (' ', '') [" &
			SU.Stripped_Leading (' ', "") & "]");
	exception
		when SU.Lexical_Error => DIRE (147, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (147, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (147, "exception AUTRE");
	end;
	begin
		DIRE (148, "SU.Stripped_Trailing (' ', '') [" &
			SU.Stripped_Trailing (' ', "") & "]");
	exception
		when SU.Lexical_Error => DIRE (148, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (148, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (148, "exception AUTRE");
	end;
	begin
		DIRE (149, "SU.Stripped_Leading ('X', '', FALSE) [" &
			SU.Stripped_Leading ('X', "", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (149, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (149, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (149, "exception AUTRE");
	end;
	begin
		DIRE (150, "SU.Stripped_Trailing ('X', '', FALSE) [" &
			SU.Stripped_Trailing ('X', "", FALSE) & "]");
	exception
		when SU.Lexical_Error => DIRE (150, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (150, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (150, "exception AUTRE");
	end;
	begin
		DIRE (151, "SU.Number_Of ('a', 'bAnana')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ('a', "bAnana"))));
	exception
		when SU.Lexical_Error => DIRE (151, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (151, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (151, "exception AUTRE");
	end;
	begin
		DIRE (152, "SU.Number_Of ('a', 'bAnana', FALSE)" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ('a', "bAnana", FALSE))));
	exception
		when SU.Lexical_Error => DIRE (152, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (152, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (152, "exception AUTRE");
	end;
	begin
		DIRE (153, "SU.Number_Of ('z', '')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ('z', ""))));
	exception
		when SU.Lexical_Error => DIRE (153, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (153, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (153, "exception AUTRE");
	end;
	begin
		DIRE (154, "SU.Number_Of ('an', 'banana')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("an", "banana"))));
	exception
		when SU.Lexical_Error => DIRE (154, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (154, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (154, "exception AUTRE");
	end;
	begin
		DIRE (155, "SU.Number_Of ('AN', 'banana', FALSE)" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("AN", "banana", FALSE))));
	exception
		when SU.Lexical_Error => DIRE (155, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (155, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (155, "exception AUTRE");
	end;
	begin
		DIRE (156, "SU.Number_Of ('aa', 'aaaa')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("aa", "aaaa"))));
	exception
		when SU.Lexical_Error => DIRE (156, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (156, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (156, "exception AUTRE");
	end;
	begin
		DIRE (157, "SU.Number_Of ('', 'abc')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("", "abc"))));
	exception
		when SU.Lexical_Error => DIRE (157, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (157, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (157, "exception AUTRE");
	end;
	begin
		DIRE (158, "SU.Number_Of ('abcd', 'abc')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("abcd", "abc"))));
	exception
		when SU.Lexical_Error => DIRE (158, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (158, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (158, "exception AUTRE");
	end;
	begin
		DIRE (159, "SU.Number_Of ('abc', 'abc')" &
			INTEGER'IMAGE (INTEGER (SU.Number_Of ("abc", "abc"))));
	exception
		when SU.Lexical_Error => DIRE (159, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (159, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (159, "exception AUTRE");
	end;
	begin
		DIRE (160, "SU.Location_Of ('n', 'banana')" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('n', "banana"))));
	exception
		when SU.Lexical_Error => DIRE (160, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (160, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (160, "exception AUTRE");
	end;
	begin
		DIRE (161, "SU.Location_Of ('n', 'banana', TRUE, FALSE)" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('n', "banana", TRUE, FALSE))));
	exception
		when SU.Lexical_Error => DIRE (161, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (161, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (161, "exception AUTRE");
	end;
	begin
		DIRE (162, "SU.Location_Of ('N', 'banana', FALSE, FALSE)" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('N', "banana", FALSE, FALSE))));
	exception
		when SU.Lexical_Error => DIRE (162, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (162, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (162, "exception AUTRE");
	end;
	begin
		DIRE (163, "SU.Location_Of ('N', 'banana')" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('N', "banana"))));
	exception
		when SU.Lexical_Error => DIRE (163, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (163, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (163, "exception AUTRE");
	end;
	begin
		DIRE (164, "SU.Location_Of ('z', 'banana')" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('z', "banana"))));
	exception
		when SU.Lexical_Error => DIRE (164, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (164, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (164, "exception AUTRE");
	end;
	begin
		DIRE (165, "SU.Location_Of ('a', '')" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('a', ""))));
	exception
		when SU.Lexical_Error => DIRE (165, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (165, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (165, "exception AUTRE");
	end;
	begin
		DIRE (166, "SU.Location_Of ('c', S (3 .. 9))" &
			INTEGER'IMAGE (INTEGER (SU.Location_Of ('c', S (3 .. 9)))));
	exception
		when SU.Lexical_Error => DIRE (166, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (166, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (166, "exception AUTRE");
	end;
	begin
		DIRE (167, "SU.Is_Equal ('abc', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "abc")));
	exception
		when SU.Lexical_Error => DIRE (167, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (167, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (167, "exception AUTRE");
	end;
	begin
		DIRE (168, "SU.Is_Equal ('abc', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (168, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (168, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (168, "exception AUTRE");
	end;
	begin
		DIRE (169, "SU.Is_Less_Than ('abc', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "abc")));
	exception
		when SU.Lexical_Error => DIRE (169, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (169, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (169, "exception AUTRE");
	end;
	begin
		DIRE (170, "SU.Is_Less_Than ('abc', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (170, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (170, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (170, "exception AUTRE");
	end;
	begin
		DIRE (171, "SU.Is_Greater_Than ('abc', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "abc")));
	exception
		when SU.Lexical_Error => DIRE (171, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (171, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (171, "exception AUTRE");
	end;
	begin
		DIRE (172, "SU.Is_Greater_Than ('abc', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (172, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (172, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (172, "exception AUTRE");
	end;
	begin
		DIRE (173, "SU.Is_Equal ('abc', 'ABC') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "ABC")));
	exception
		when SU.Lexical_Error => DIRE (173, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (173, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (173, "exception AUTRE");
	end;
	begin
		DIRE (174, "SU.Is_Equal ('abc', 'ABC', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "ABC", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (174, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (174, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (174, "exception AUTRE");
	end;
	begin
		DIRE (175, "SU.Is_Less_Than ('abc', 'ABC') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "ABC")));
	exception
		when SU.Lexical_Error => DIRE (175, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (175, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (175, "exception AUTRE");
	end;
	begin
		DIRE (176, "SU.Is_Less_Than ('abc', 'ABC', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "ABC", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (176, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (176, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (176, "exception AUTRE");
	end;
	begin
		DIRE (177, "SU.Is_Greater_Than ('abc', 'ABC') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "ABC")));
	exception
		when SU.Lexical_Error => DIRE (177, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (177, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (177, "exception AUTRE");
	end;
	begin
		DIRE (178, "SU.Is_Greater_Than ('abc', 'ABC', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "ABC", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (178, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (178, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (178, "exception AUTRE");
	end;
	begin
		DIRE (179, "SU.Is_Equal ('abc', 'abd') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "abd")));
	exception
		when SU.Lexical_Error => DIRE (179, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (179, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (179, "exception AUTRE");
	end;
	begin
		DIRE (180, "SU.Is_Equal ('abc', 'abd', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("abc", "abd", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (180, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (180, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (180, "exception AUTRE");
	end;
	begin
		DIRE (181, "SU.Is_Less_Than ('abc', 'abd') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "abd")));
	exception
		when SU.Lexical_Error => DIRE (181, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (181, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (181, "exception AUTRE");
	end;
	begin
		DIRE (182, "SU.Is_Less_Than ('abc', 'abd', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("abc", "abd", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (182, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (182, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (182, "exception AUTRE");
	end;
	begin
		DIRE (183, "SU.Is_Greater_Than ('abc', 'abd') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "abd")));
	exception
		when SU.Lexical_Error => DIRE (183, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (183, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (183, "exception AUTRE");
	end;
	begin
		DIRE (184, "SU.Is_Greater_Than ('abc', 'abd', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("abc", "abd", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (184, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (184, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (184, "exception AUTRE");
	end;
	begin
		DIRE (185, "SU.Is_Equal ('ab', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("ab", "abc")));
	exception
		when SU.Lexical_Error => DIRE (185, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (185, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (185, "exception AUTRE");
	end;
	begin
		DIRE (186, "SU.Is_Equal ('ab', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("ab", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (186, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (186, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (186, "exception AUTRE");
	end;
	begin
		DIRE (187, "SU.Is_Less_Than ('ab', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("ab", "abc")));
	exception
		when SU.Lexical_Error => DIRE (187, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (187, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (187, "exception AUTRE");
	end;
	begin
		DIRE (188, "SU.Is_Less_Than ('ab', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("ab", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (188, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (188, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (188, "exception AUTRE");
	end;
	begin
		DIRE (189, "SU.Is_Greater_Than ('ab', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("ab", "abc")));
	exception
		when SU.Lexical_Error => DIRE (189, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (189, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (189, "exception AUTRE");
	end;
	begin
		DIRE (190, "SU.Is_Greater_Than ('ab', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("ab", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (190, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (190, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (190, "exception AUTRE");
	end;
	begin
		DIRE (191, "SU.Is_Equal ('b', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("b", "abc")));
	exception
		when SU.Lexical_Error => DIRE (191, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (191, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (191, "exception AUTRE");
	end;
	begin
		DIRE (192, "SU.Is_Equal ('b', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("b", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (192, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (192, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (192, "exception AUTRE");
	end;
	begin
		DIRE (193, "SU.Is_Less_Than ('b', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("b", "abc")));
	exception
		when SU.Lexical_Error => DIRE (193, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (193, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (193, "exception AUTRE");
	end;
	begin
		DIRE (194, "SU.Is_Less_Than ('b', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("b", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (194, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (194, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (194, "exception AUTRE");
	end;
	begin
		DIRE (195, "SU.Is_Greater_Than ('b', 'abc') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("b", "abc")));
	exception
		when SU.Lexical_Error => DIRE (195, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (195, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (195, "exception AUTRE");
	end;
	begin
		DIRE (196, "SU.Is_Greater_Than ('b', 'abc', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("b", "abc", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (196, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (196, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (196, "exception AUTRE");
	end;
	begin
		DIRE (197, "SU.Is_Equal ('', '') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("", "")));
	exception
		when SU.Lexical_Error => DIRE (197, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (197, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (197, "exception AUTRE");
	end;
	begin
		DIRE (198, "SU.Is_Equal ('', '', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("", "", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (198, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (198, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (198, "exception AUTRE");
	end;
	begin
		DIRE (199, "SU.Is_Less_Than ('', '') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("", "")));
	exception
		when SU.Lexical_Error => DIRE (199, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (199, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (199, "exception AUTRE");
	end;
	begin
		DIRE (200, "SU.Is_Less_Than ('', '', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("", "", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (200, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (200, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (200, "exception AUTRE");
	end;
	begin
		DIRE (201, "SU.Is_Greater_Than ('', '') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("", "")));
	exception
		when SU.Lexical_Error => DIRE (201, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (201, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (201, "exception AUTRE");
	end;
	begin
		DIRE (202, "SU.Is_Greater_Than ('', '', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("", "", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (202, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (202, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (202, "exception AUTRE");
	end;
	begin
		DIRE (203, "SU.Is_Equal ('', 'a') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("", "a")));
	exception
		when SU.Lexical_Error => DIRE (203, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (203, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (203, "exception AUTRE");
	end;
	begin
		DIRE (204, "SU.Is_Equal ('', 'a', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("", "a", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (204, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (204, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (204, "exception AUTRE");
	end;
	begin
		DIRE (205, "SU.Is_Less_Than ('', 'a') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("", "a")));
	exception
		when SU.Lexical_Error => DIRE (205, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (205, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (205, "exception AUTRE");
	end;
	begin
		DIRE (206, "SU.Is_Less_Than ('', 'a', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("", "a", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (206, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (206, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (206, "exception AUTRE");
	end;
	begin
		DIRE (207, "SU.Is_Greater_Than ('', 'a') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("", "a")));
	exception
		when SU.Lexical_Error => DIRE (207, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (207, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (207, "exception AUTRE");
	end;
	begin
		DIRE (208, "SU.Is_Greater_Than ('', 'a', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("", "a", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (208, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (208, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (208, "exception AUTRE");
	end;
	begin
		DIRE (209, "SU.Is_Equal ('Zeta', 'alpha') " &
			BOOLEAN'IMAGE (SU.Is_Equal ("Zeta", "alpha")));
	exception
		when SU.Lexical_Error => DIRE (209, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (209, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (209, "exception AUTRE");
	end;
	begin
		DIRE (210, "SU.Is_Equal ('Zeta', 'alpha', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Equal ("Zeta", "alpha", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (210, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (210, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (210, "exception AUTRE");
	end;
	begin
		DIRE (211, "SU.Is_Less_Than ('Zeta', 'alpha') " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("Zeta", "alpha")));
	exception
		when SU.Lexical_Error => DIRE (211, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (211, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (211, "exception AUTRE");
	end;
	begin
		DIRE (212, "SU.Is_Less_Than ('Zeta', 'alpha', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Less_Than ("Zeta", "alpha", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (212, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (212, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (212, "exception AUTRE");
	end;
	begin
		DIRE (213, "SU.Is_Greater_Than ('Zeta', 'alpha') " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("Zeta", "alpha")));
	exception
		when SU.Lexical_Error => DIRE (213, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (213, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (213, "exception AUTRE");
	end;
	begin
		DIRE (214, "SU.Is_Greater_Than ('Zeta', 'alpha', FALSE) " &
			BOOLEAN'IMAGE (SU.Is_Greater_Than ("Zeta", "alpha", FALSE)));
	exception
		when SU.Lexical_Error => DIRE (214, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (214, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (214, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U03 FIN");
end U03;
