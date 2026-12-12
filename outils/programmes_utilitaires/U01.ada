with TEXT_IO, Character_Utilities;
procedure U01 is
	-- B04 : Character_Utilities
	package CU renames Character_Utilities;
	X : CHARACTER := ' ';
	N16 : INTEGER := 16;
	N27 : INTEGER := 27;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		DIRE (1, "CU.Uppercase ('a') [" &
			CHARACTER'(CU.Uppercase ('a')) & "]");
	exception
		when CU.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "CU.Lowercase ('a') [" &
			CHARACTER'(CU.Lowercase ('a')) & "]");
	exception
		when CU.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "CU.Is_Control ('a') " &
			BOOLEAN'IMAGE (CU.Is_Control ('a')));
	exception
		when CU.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "CU.Is_Graphic ('a') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('a')));
	exception
		when CU.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "CU.Is_Uppercase ('a') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('a')));
	exception
		when CU.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "CU.Is_Lowercase ('a') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('a')));
	exception
		when CU.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "CU.Is_Digit ('a') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('a')));
	exception
		when CU.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "CU.Is_Alphabetic ('a') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('a')));
	exception
		when CU.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "CU.Is_Alphanumeric ('a') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('a')));
	exception
		when CU.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "CU.Is_Special ('a') " &
			BOOLEAN'IMAGE (CU.Is_Special ('a')));
	exception
		when CU.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "CU.Uppercase ('Z') [" &
			CHARACTER'(CU.Uppercase ('Z')) & "]");
	exception
		when CU.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "CU.Lowercase ('Z') [" &
			CHARACTER'(CU.Lowercase ('Z')) & "]");
	exception
		when CU.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "CU.Is_Control ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Control ('Z')));
	exception
		when CU.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "CU.Is_Graphic ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('Z')));
	exception
		when CU.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "CU.Is_Uppercase ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('Z')));
	exception
		when CU.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "CU.Is_Lowercase ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('Z')));
	exception
		when CU.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "CU.Is_Digit ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('Z')));
	exception
		when CU.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "CU.Is_Alphabetic ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('Z')));
	exception
		when CU.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "CU.Is_Alphanumeric ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('Z')));
	exception
		when CU.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "CU.Is_Special ('Z') " &
			BOOLEAN'IMAGE (CU.Is_Special ('Z')));
	exception
		when CU.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "CU.Uppercase ('5') [" &
			CHARACTER'(CU.Uppercase ('5')) & "]");
	exception
		when CU.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "CU.Lowercase ('5') [" &
			CHARACTER'(CU.Lowercase ('5')) & "]");
	exception
		when CU.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "CU.Is_Control ('5') " &
			BOOLEAN'IMAGE (CU.Is_Control ('5')));
	exception
		when CU.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "CU.Is_Graphic ('5') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('5')));
	exception
		when CU.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "CU.Is_Uppercase ('5') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('5')));
	exception
		when CU.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "CU.Is_Lowercase ('5') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('5')));
	exception
		when CU.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "CU.Is_Digit ('5') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('5')));
	exception
		when CU.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "CU.Is_Alphabetic ('5') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('5')));
	exception
		when CU.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "CU.Is_Alphanumeric ('5') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('5')));
	exception
		when CU.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "CU.Is_Special ('5') " &
			BOOLEAN'IMAGE (CU.Is_Special ('5')));
	exception
		when CU.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "CU.Uppercase (' ') [" &
			CHARACTER'(CU.Uppercase (' ')) & "]");
	exception
		when CU.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "CU.Lowercase (' ') [" &
			CHARACTER'(CU.Lowercase (' ')) & "]");
	exception
		when CU.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "CU.Is_Control (' ') " &
			BOOLEAN'IMAGE (CU.Is_Control (' ')));
	exception
		when CU.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "CU.Is_Graphic (' ') " &
			BOOLEAN'IMAGE (CU.Is_Graphic (' ')));
	exception
		when CU.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "CU.Is_Uppercase (' ') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase (' ')));
	exception
		when CU.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "CU.Is_Lowercase (' ') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase (' ')));
	exception
		when CU.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "CU.Is_Digit (' ') " &
			BOOLEAN'IMAGE (CU.Is_Digit (' ')));
	exception
		when CU.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "CU.Is_Alphabetic (' ') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic (' ')));
	exception
		when CU.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "CU.Is_Alphanumeric (' ') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric (' ')));
	exception
		when CU.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "CU.Is_Special (' ') " &
			BOOLEAN'IMAGE (CU.Is_Special (' ')));
	exception
		when CU.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "CU.Uppercase ('~') [" &
			CHARACTER'(CU.Uppercase ('~')) & "]");
	exception
		when CU.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "CU.Lowercase ('~') [" &
			CHARACTER'(CU.Lowercase ('~')) & "]");
	exception
		when CU.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "CU.Is_Control ('~') " &
			BOOLEAN'IMAGE (CU.Is_Control ('~')));
	exception
		when CU.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "CU.Is_Graphic ('~') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('~')));
	exception
		when CU.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "CU.Is_Uppercase ('~') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('~')));
	exception
		when CU.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "CU.Is_Lowercase ('~') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('~')));
	exception
		when CU.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "CU.Is_Digit ('~') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('~')));
	exception
		when CU.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "CU.Is_Alphabetic ('~') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('~')));
	exception
		when CU.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "CU.Is_Alphanumeric ('~') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('~')));
	exception
		when CU.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "CU.Is_Special ('~') " &
			BOOLEAN'IMAGE (CU.Is_Special ('~')));
	exception
		when CU.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "CHARACTER'POS (CU.Uppercase (ASCII.NUL))" &
			INTEGER'IMAGE (INTEGER (CHARACTER'POS (CU.Uppercase (ASCII.NUL)))));
	exception
		when CU.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "CHARACTER'POS (CU.Lowercase (ASCII.NUL))" &
			INTEGER'IMAGE (INTEGER (CHARACTER'POS (CU.Lowercase (ASCII.NUL)))));
	exception
		when CU.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "CU.Is_Control (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Control (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "CU.Is_Graphic (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Graphic (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "CU.Is_Uppercase (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Uppercase (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "CU.Is_Lowercase (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Lowercase (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "CU.Is_Digit (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Digit (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "CU.Is_Alphabetic (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "CU.Is_Alphanumeric (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "CU.Is_Special (ASCII.NUL) " &
			BOOLEAN'IMAGE (CU.Is_Special (ASCII.NUL)));
	exception
		when CU.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "CHARACTER'POS (CU.Uppercase (ASCII.DEL))" &
			INTEGER'IMAGE (INTEGER (CHARACTER'POS (CU.Uppercase (ASCII.DEL)))));
	exception
		when CU.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "CHARACTER'POS (CU.Lowercase (ASCII.DEL))" &
			INTEGER'IMAGE (INTEGER (CHARACTER'POS (CU.Lowercase (ASCII.DEL)))));
	exception
		when CU.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "CU.Is_Control (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Control (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (63, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "CU.Is_Graphic (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Graphic (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (64, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "CU.Is_Uppercase (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Uppercase (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (65, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "CU.Is_Lowercase (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Lowercase (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (66, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "CU.Is_Digit (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Digit (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (67, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		DIRE (68, "CU.Is_Alphabetic (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (68, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		DIRE (69, "CU.Is_Alphanumeric (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (69, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "CU.Is_Special (ASCII.DEL) " &
			BOOLEAN'IMAGE (CU.Is_Special (ASCII.DEL)));
	exception
		when CU.Lexical_Error => DIRE (70, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	begin
		DIRE (71, "CU.Uppercase ('{') [" &
			CHARACTER'(CU.Uppercase ('{')) & "]");
	exception
		when CU.Lexical_Error => DIRE (71, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (71, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (71, "exception AUTRE");
	end;
	begin
		DIRE (72, "CU.Lowercase ('{') [" &
			CHARACTER'(CU.Lowercase ('{')) & "]");
	exception
		when CU.Lexical_Error => DIRE (72, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (72, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (72, "exception AUTRE");
	end;
	begin
		DIRE (73, "CU.Is_Control ('{') " &
			BOOLEAN'IMAGE (CU.Is_Control ('{')));
	exception
		when CU.Lexical_Error => DIRE (73, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (73, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (73, "exception AUTRE");
	end;
	begin
		DIRE (74, "CU.Is_Graphic ('{') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('{')));
	exception
		when CU.Lexical_Error => DIRE (74, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (74, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (74, "exception AUTRE");
	end;
	begin
		DIRE (75, "CU.Is_Uppercase ('{') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('{')));
	exception
		when CU.Lexical_Error => DIRE (75, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (75, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (75, "exception AUTRE");
	end;
	begin
		DIRE (76, "CU.Is_Lowercase ('{') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('{')));
	exception
		when CU.Lexical_Error => DIRE (76, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (76, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (76, "exception AUTRE");
	end;
	begin
		DIRE (77, "CU.Is_Digit ('{') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('{')));
	exception
		when CU.Lexical_Error => DIRE (77, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (77, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (77, "exception AUTRE");
	end;
	begin
		DIRE (78, "CU.Is_Alphabetic ('{') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('{')));
	exception
		when CU.Lexical_Error => DIRE (78, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (78, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (78, "exception AUTRE");
	end;
	begin
		DIRE (79, "CU.Is_Alphanumeric ('{') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('{')));
	exception
		when CU.Lexical_Error => DIRE (79, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (79, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (79, "exception AUTRE");
	end;
	begin
		DIRE (80, "CU.Is_Special ('{') " &
			BOOLEAN'IMAGE (CU.Is_Special ('{')));
	exception
		when CU.Lexical_Error => DIRE (80, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (80, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (80, "exception AUTRE");
	end;
	begin
		DIRE (81, "CU.Uppercase ('f') [" &
			CHARACTER'(CU.Uppercase ('f')) & "]");
	exception
		when CU.Lexical_Error => DIRE (81, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (81, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (81, "exception AUTRE");
	end;
	begin
		DIRE (82, "CU.Lowercase ('f') [" &
			CHARACTER'(CU.Lowercase ('f')) & "]");
	exception
		when CU.Lexical_Error => DIRE (82, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (82, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (82, "exception AUTRE");
	end;
	begin
		DIRE (83, "CU.Is_Control ('f') " &
			BOOLEAN'IMAGE (CU.Is_Control ('f')));
	exception
		when CU.Lexical_Error => DIRE (83, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (83, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (83, "exception AUTRE");
	end;
	begin
		DIRE (84, "CU.Is_Graphic ('f') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('f')));
	exception
		when CU.Lexical_Error => DIRE (84, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (84, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (84, "exception AUTRE");
	end;
	begin
		DIRE (85, "CU.Is_Uppercase ('f') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('f')));
	exception
		when CU.Lexical_Error => DIRE (85, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (85, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (85, "exception AUTRE");
	end;
	begin
		DIRE (86, "CU.Is_Lowercase ('f') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('f')));
	exception
		when CU.Lexical_Error => DIRE (86, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (86, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (86, "exception AUTRE");
	end;
	begin
		DIRE (87, "CU.Is_Digit ('f') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('f')));
	exception
		when CU.Lexical_Error => DIRE (87, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (87, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (87, "exception AUTRE");
	end;
	begin
		DIRE (88, "CU.Is_Alphabetic ('f') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('f')));
	exception
		when CU.Lexical_Error => DIRE (88, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (88, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (88, "exception AUTRE");
	end;
	begin
		DIRE (89, "CU.Is_Alphanumeric ('f') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('f')));
	exception
		when CU.Lexical_Error => DIRE (89, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (89, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (89, "exception AUTRE");
	end;
	begin
		DIRE (90, "CU.Is_Special ('f') " &
			BOOLEAN'IMAGE (CU.Is_Special ('f')));
	exception
		when CU.Lexical_Error => DIRE (90, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (90, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (90, "exception AUTRE");
	end;
	begin
		DIRE (91, "CU.Uppercase ('G') [" &
			CHARACTER'(CU.Uppercase ('G')) & "]");
	exception
		when CU.Lexical_Error => DIRE (91, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (91, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (91, "exception AUTRE");
	end;
	begin
		DIRE (92, "CU.Lowercase ('G') [" &
			CHARACTER'(CU.Lowercase ('G')) & "]");
	exception
		when CU.Lexical_Error => DIRE (92, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (92, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (92, "exception AUTRE");
	end;
	begin
		DIRE (93, "CU.Is_Control ('G') " &
			BOOLEAN'IMAGE (CU.Is_Control ('G')));
	exception
		when CU.Lexical_Error => DIRE (93, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (93, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (93, "exception AUTRE");
	end;
	begin
		DIRE (94, "CU.Is_Graphic ('G') " &
			BOOLEAN'IMAGE (CU.Is_Graphic ('G')));
	exception
		when CU.Lexical_Error => DIRE (94, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (94, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (94, "exception AUTRE");
	end;
	begin
		DIRE (95, "CU.Is_Uppercase ('G') " &
			BOOLEAN'IMAGE (CU.Is_Uppercase ('G')));
	exception
		when CU.Lexical_Error => DIRE (95, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (95, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (95, "exception AUTRE");
	end;
	begin
		DIRE (96, "CU.Is_Lowercase ('G') " &
			BOOLEAN'IMAGE (CU.Is_Lowercase ('G')));
	exception
		when CU.Lexical_Error => DIRE (96, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (96, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (96, "exception AUTRE");
	end;
	begin
		DIRE (97, "CU.Is_Digit ('G') " &
			BOOLEAN'IMAGE (CU.Is_Digit ('G')));
	exception
		when CU.Lexical_Error => DIRE (97, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (97, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (97, "exception AUTRE");
	end;
	begin
		DIRE (98, "CU.Is_Alphabetic ('G') " &
			BOOLEAN'IMAGE (CU.Is_Alphabetic ('G')));
	exception
		when CU.Lexical_Error => DIRE (98, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (98, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (98, "exception AUTRE");
	end;
	begin
		DIRE (99, "CU.Is_Alphanumeric ('G') " &
			BOOLEAN'IMAGE (CU.Is_Alphanumeric ('G')));
	exception
		when CU.Lexical_Error => DIRE (99, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (99, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (99, "exception AUTRE");
	end;
	begin
		DIRE (100, "CU.Is_Special ('G') " &
			BOOLEAN'IMAGE (CU.Is_Special ('G')));
	exception
		when CU.Lexical_Error => DIRE (100, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (100, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (100, "exception AUTRE");
	end;
	begin
		DIRE (101, "CU.Value_Of ('0')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('0'))));
	exception
		when CU.Lexical_Error => DIRE (101, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (101, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (101, "exception AUTRE");
	end;
	begin
		DIRE (102, "CU.Value_Of ('9')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('9'))));
	exception
		when CU.Lexical_Error => DIRE (102, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (102, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (102, "exception AUTRE");
	end;
	begin
		DIRE (103, "CU.Value_Of ('a')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('a'))));
	exception
		when CU.Lexical_Error => DIRE (103, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (103, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (103, "exception AUTRE");
	end;
	begin
		DIRE (104, "CU.Value_Of ('F')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('F'))));
	exception
		when CU.Lexical_Error => DIRE (104, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (104, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (104, "exception AUTRE");
	end;
	begin
		DIRE (105, "CU.Value_Of ('g')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('g'))));
	exception
		when CU.Lexical_Error => DIRE (105, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (105, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (105, "exception AUTRE");
	end;
	begin
		DIRE (106, "CU.Value_Of ('f')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ('f'))));
	exception
		when CU.Lexical_Error => DIRE (106, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (106, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (106, "exception AUTRE");
	end;
	begin
		DIRE (107, "CU.Value_Of (' ')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of (' '))));
	exception
		when CU.Lexical_Error => DIRE (107, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (107, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (107, "exception AUTRE");
	end;
	begin
		DIRE (108, "CU.Image_Of (0) [" &
			CHARACTER'(CU.Image_Of (0)) & "]");
	exception
		when CU.Lexical_Error => DIRE (108, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (108, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (108, "exception AUTRE");
	end;
	begin
		DIRE (109, "CU.Image_Of (9) [" &
			CHARACTER'(CU.Image_Of (9)) & "]");
	exception
		when CU.Lexical_Error => DIRE (109, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (109, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (109, "exception AUTRE");
	end;
	begin
		DIRE (110, "CU.Image_Of (10) [" &
			CHARACTER'(CU.Image_Of (10)) & "]");
	exception
		when CU.Lexical_Error => DIRE (110, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (110, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (110, "exception AUTRE");
	end;
	begin
		DIRE (111, "CU.Image_Of (15) [" &
			CHARACTER'(CU.Image_Of (15)) & "]");
	exception
		when CU.Lexical_Error => DIRE (111, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (111, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (111, "exception AUTRE");
	end;
	begin
		DIRE (112, "CU.Image_Of (N16) [" &
			CHARACTER'(CU.Image_Of (N16)) & "]");
	exception
		when CU.Lexical_Error => DIRE (112, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (112, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (112, "exception AUTRE");
	end;
	begin
		DIRE (113, "CU.Index_Of ('a')" &
			INTEGER'IMAGE (INTEGER (CU.Index_Of ('a'))));
	exception
		when CU.Lexical_Error => DIRE (113, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (113, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (113, "exception AUTRE");
	end;
	begin
		DIRE (114, "CU.Index_Of ('Z')" &
			INTEGER'IMAGE (INTEGER (CU.Index_Of ('Z'))));
	exception
		when CU.Lexical_Error => DIRE (114, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (114, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (114, "exception AUTRE");
	end;
	begin
		DIRE (115, "CU.Index_Of ('5')" &
			INTEGER'IMAGE (INTEGER (CU.Index_Of ('5'))));
	exception
		when CU.Lexical_Error => DIRE (115, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (115, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (115, "exception AUTRE");
	end;
	begin
		DIRE (116, "CU.Uppercase_Of (1) [" &
			CHARACTER'(CU.Uppercase_Of (1)) & "]");
	exception
		when CU.Lexical_Error => DIRE (116, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (116, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (116, "exception AUTRE");
	end;
	begin
		DIRE (117, "CU.Uppercase_Of (26) [" &
			CHARACTER'(CU.Uppercase_Of (26)) & "]");
	exception
		when CU.Lexical_Error => DIRE (117, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (117, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (117, "exception AUTRE");
	end;
	begin
		DIRE (118, "CU.Lowercase_Of (13) [" &
			CHARACTER'(CU.Lowercase_Of (13)) & "]");
	exception
		when CU.Lexical_Error => DIRE (118, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (118, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (118, "exception AUTRE");
	end;
	begin
		DIRE (119, "CU.Lowercase_Of (N27) [" &
			CHARACTER'(CU.Lowercase_Of (N27)) & "]");
	exception
		when CU.Lexical_Error => DIRE (119, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (119, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (119, "exception AUTRE");
	end;
	begin
		X := 'q';
		DIRE (120, "X := 'q'");
	exception
		when CU.Lexical_Error => DIRE (120, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (120, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (120, "exception AUTRE");
	end;
	begin
		CU.Make_Uppercase (X);
		DIRE (121, "CU.Make_Uppercase (X)");
	exception
		when CU.Lexical_Error => DIRE (121, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (121, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (121, "exception AUTRE");
	end;
	begin
		DIRE (122, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CU.Lexical_Error => DIRE (122, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (122, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (122, "exception AUTRE");
	end;
	begin
		CU.Make_Lowercase (X);
		DIRE (123, "CU.Make_Lowercase (X)");
	exception
		when CU.Lexical_Error => DIRE (123, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (123, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (123, "exception AUTRE");
	end;
	begin
		DIRE (124, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CU.Lexical_Error => DIRE (124, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (124, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (124, "exception AUTRE");
	end;
	begin
		X := '3';
		DIRE (125, "X := '3'");
	exception
		when CU.Lexical_Error => DIRE (125, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (125, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (125, "exception AUTRE");
	end;
	begin
		CU.Make_Uppercase (X);
		DIRE (126, "CU.Make_Uppercase (X)");
	exception
		when CU.Lexical_Error => DIRE (126, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (126, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (126, "exception AUTRE");
	end;
	begin
		DIRE (127, "X [" &
			CHARACTER'(X) & "]");
	exception
		when CU.Lexical_Error => DIRE (127, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (127, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (127, "exception AUTRE");
	end;
	begin
		DIRE (128, "CU.Is_Equal ('a', 'A') " &
			BOOLEAN'IMAGE (CU.Is_Equal ('a', 'A')));
	exception
		when CU.Lexical_Error => DIRE (128, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (128, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (128, "exception AUTRE");
	end;
	begin
		DIRE (129, "CU.Is_Equal ('a', 'A', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Equal ('a', 'A', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (129, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (129, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (129, "exception AUTRE");
	end;
	begin
		DIRE (130, "CU.Is_Less_Than ('a', 'A') " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('a', 'A')));
	exception
		when CU.Lexical_Error => DIRE (130, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (130, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (130, "exception AUTRE");
	end;
	begin
		DIRE (131, "CU.Is_Less_Than ('a', 'A', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('a', 'A', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (131, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (131, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (131, "exception AUTRE");
	end;
	begin
		DIRE (132, "CU.Is_Greater_Than ('a', 'A') " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('a', 'A')));
	exception
		when CU.Lexical_Error => DIRE (132, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (132, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (132, "exception AUTRE");
	end;
	begin
		DIRE (133, "CU.Is_Greater_Than ('a', 'A', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('a', 'A', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (133, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (133, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (133, "exception AUTRE");
	end;
	begin
		DIRE (134, "CU.Is_Equal ('a', 'b') " &
			BOOLEAN'IMAGE (CU.Is_Equal ('a', 'b')));
	exception
		when CU.Lexical_Error => DIRE (134, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (134, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (134, "exception AUTRE");
	end;
	begin
		DIRE (135, "CU.Is_Equal ('a', 'b', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Equal ('a', 'b', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (135, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (135, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (135, "exception AUTRE");
	end;
	begin
		DIRE (136, "CU.Is_Less_Than ('a', 'b') " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('a', 'b')));
	exception
		when CU.Lexical_Error => DIRE (136, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (136, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (136, "exception AUTRE");
	end;
	begin
		DIRE (137, "CU.Is_Less_Than ('a', 'b', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('a', 'b', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (137, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (137, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (137, "exception AUTRE");
	end;
	begin
		DIRE (138, "CU.Is_Greater_Than ('a', 'b') " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('a', 'b')));
	exception
		when CU.Lexical_Error => DIRE (138, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (138, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (138, "exception AUTRE");
	end;
	begin
		DIRE (139, "CU.Is_Greater_Than ('a', 'b', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('a', 'b', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (139, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (139, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (139, "exception AUTRE");
	end;
	begin
		DIRE (140, "CU.Is_Equal ('B', 'a') " &
			BOOLEAN'IMAGE (CU.Is_Equal ('B', 'a')));
	exception
		when CU.Lexical_Error => DIRE (140, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (140, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (140, "exception AUTRE");
	end;
	begin
		DIRE (141, "CU.Is_Equal ('B', 'a', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Equal ('B', 'a', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (141, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (141, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (141, "exception AUTRE");
	end;
	begin
		DIRE (142, "CU.Is_Less_Than ('B', 'a') " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('B', 'a')));
	exception
		when CU.Lexical_Error => DIRE (142, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (142, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (142, "exception AUTRE");
	end;
	begin
		DIRE (143, "CU.Is_Less_Than ('B', 'a', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('B', 'a', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (143, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (143, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (143, "exception AUTRE");
	end;
	begin
		DIRE (144, "CU.Is_Greater_Than ('B', 'a') " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('B', 'a')));
	exception
		when CU.Lexical_Error => DIRE (144, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (144, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (144, "exception AUTRE");
	end;
	begin
		DIRE (145, "CU.Is_Greater_Than ('B', 'a', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('B', 'a', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (145, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (145, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (145, "exception AUTRE");
	end;
	begin
		DIRE (146, "CU.Is_Equal ('z', 'Z') " &
			BOOLEAN'IMAGE (CU.Is_Equal ('z', 'Z')));
	exception
		when CU.Lexical_Error => DIRE (146, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (146, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (146, "exception AUTRE");
	end;
	begin
		DIRE (147, "CU.Is_Equal ('z', 'Z', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Equal ('z', 'Z', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (147, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (147, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (147, "exception AUTRE");
	end;
	begin
		DIRE (148, "CU.Is_Less_Than ('z', 'Z') " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('z', 'Z')));
	exception
		when CU.Lexical_Error => DIRE (148, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (148, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (148, "exception AUTRE");
	end;
	begin
		DIRE (149, "CU.Is_Less_Than ('z', 'Z', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('z', 'Z', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (149, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (149, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (149, "exception AUTRE");
	end;
	begin
		DIRE (150, "CU.Is_Greater_Than ('z', 'Z') " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('z', 'Z')));
	exception
		when CU.Lexical_Error => DIRE (150, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (150, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (150, "exception AUTRE");
	end;
	begin
		DIRE (151, "CU.Is_Greater_Than ('z', 'Z', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('z', 'Z', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (151, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (151, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (151, "exception AUTRE");
	end;
	begin
		DIRE (152, "CU.Is_Equal ('1', '2') " &
			BOOLEAN'IMAGE (CU.Is_Equal ('1', '2')));
	exception
		when CU.Lexical_Error => DIRE (152, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (152, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (152, "exception AUTRE");
	end;
	begin
		DIRE (153, "CU.Is_Equal ('1', '2', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Equal ('1', '2', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (153, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (153, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (153, "exception AUTRE");
	end;
	begin
		DIRE (154, "CU.Is_Less_Than ('1', '2') " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('1', '2')));
	exception
		when CU.Lexical_Error => DIRE (154, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (154, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (154, "exception AUTRE");
	end;
	begin
		DIRE (155, "CU.Is_Less_Than ('1', '2', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Less_Than ('1', '2', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (155, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (155, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (155, "exception AUTRE");
	end;
	begin
		DIRE (156, "CU.Is_Greater_Than ('1', '2') " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('1', '2')));
	exception
		when CU.Lexical_Error => DIRE (156, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (156, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (156, "exception AUTRE");
	end;
	begin
		DIRE (157, "CU.Is_Greater_Than ('1', '2', FALSE) " &
			BOOLEAN'IMAGE (CU.Is_Greater_Than ('1', '2', FALSE)));
	exception
		when CU.Lexical_Error => DIRE (157, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (157, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (157, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U01 FIN");
end U01;
