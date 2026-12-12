with TEXT_IO, Integer_Utilities;
procedure U02 is
	-- B04 : Integer_Utilities
	type COURT is range -10 .. 10;
	package IU is new Integer_Utilities (Number => INTEGER);
	package CU is new Integer_Utilities (Number => COURT);
	VIDE : IU.Numbers (1 .. 0);
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		DIRE (1, "IU.Min (3, -4)" &
			INTEGER'IMAGE (INTEGER (IU.Min (3, -4))));
	exception
		when IU.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "IU.Max (3, -4)" &
			INTEGER'IMAGE (INTEGER (IU.Max (3, -4))));
	exception
		when IU.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "IU.Min (IU.Numbers'(5, 2, 9, -1, 7))" &
			INTEGER'IMAGE (INTEGER (IU.Min (IU.Numbers'(5, 2, 9, -1, 7)))));
	exception
		when IU.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "IU.Max (IU.Numbers'(5, 2, 9, -1, 7))" &
			INTEGER'IMAGE (INTEGER (IU.Max (IU.Numbers'(5, 2, 9, -1, 7)))));
	exception
		when IU.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "IU.Min (IU.Numbers'(1 => 4))" &
			INTEGER'IMAGE (INTEGER (IU.Min (IU.Numbers'(1 => 4)))));
	exception
		when IU.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "IU.Max (VIDE)" &
			INTEGER'IMAGE (INTEGER (IU.Max (VIDE))));
	exception
		when IU.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "IU.Min (VIDE)" &
			INTEGER'IMAGE (INTEGER (IU.Min (VIDE))));
	exception
		when IU.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "IU.Is_Positive (5) " &
			BOOLEAN'IMAGE (IU.Is_Positive (5)));
	exception
		when IU.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "IU.Is_Natural (5) " &
			BOOLEAN'IMAGE (IU.Is_Natural (5)));
	exception
		when IU.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "IU.Is_Negative (5) " &
			BOOLEAN'IMAGE (IU.Is_Negative (5)));
	exception
		when IU.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "IU.Is_Zero (5) " &
			BOOLEAN'IMAGE (IU.Is_Zero (5)));
	exception
		when IU.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "IU.Is_Odd (5) " &
			BOOLEAN'IMAGE (IU.Is_Odd (5)));
	exception
		when IU.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "IU.Is_Even (5) " &
			BOOLEAN'IMAGE (IU.Is_Even (5)));
	exception
		when IU.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "IU.Is_Positive (0) " &
			BOOLEAN'IMAGE (IU.Is_Positive (0)));
	exception
		when IU.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "IU.Is_Natural (0) " &
			BOOLEAN'IMAGE (IU.Is_Natural (0)));
	exception
		when IU.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "IU.Is_Negative (0) " &
			BOOLEAN'IMAGE (IU.Is_Negative (0)));
	exception
		when IU.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "IU.Is_Zero (0) " &
			BOOLEAN'IMAGE (IU.Is_Zero (0)));
	exception
		when IU.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "IU.Is_Odd (0) " &
			BOOLEAN'IMAGE (IU.Is_Odd (0)));
	exception
		when IU.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "IU.Is_Even (0) " &
			BOOLEAN'IMAGE (IU.Is_Even (0)));
	exception
		when IU.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "IU.Is_Positive (-5) " &
			BOOLEAN'IMAGE (IU.Is_Positive (-5)));
	exception
		when IU.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "IU.Is_Natural (-5) " &
			BOOLEAN'IMAGE (IU.Is_Natural (-5)));
	exception
		when IU.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "IU.Is_Negative (-5) " &
			BOOLEAN'IMAGE (IU.Is_Negative (-5)));
	exception
		when IU.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "IU.Is_Zero (-5) " &
			BOOLEAN'IMAGE (IU.Is_Zero (-5)));
	exception
		when IU.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "IU.Is_Odd (-5) " &
			BOOLEAN'IMAGE (IU.Is_Odd (-5)));
	exception
		when IU.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "IU.Is_Even (-5) " &
			BOOLEAN'IMAGE (IU.Is_Even (-5)));
	exception
		when IU.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "IU.Is_Positive (6) " &
			BOOLEAN'IMAGE (IU.Is_Positive (6)));
	exception
		when IU.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "IU.Is_Natural (6) " &
			BOOLEAN'IMAGE (IU.Is_Natural (6)));
	exception
		when IU.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "IU.Is_Negative (6) " &
			BOOLEAN'IMAGE (IU.Is_Negative (6)));
	exception
		when IU.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "IU.Is_Zero (6) " &
			BOOLEAN'IMAGE (IU.Is_Zero (6)));
	exception
		when IU.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "IU.Is_Odd (6) " &
			BOOLEAN'IMAGE (IU.Is_Odd (6)));
	exception
		when IU.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "IU.Is_Even (6) " &
			BOOLEAN'IMAGE (IU.Is_Even (6)));
	exception
		when IU.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "IU.Image_Of (0, 10) [" &
			IU.Image_Of (0, 10) & "]");
	exception
		when IU.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "IU.Image_Of (255, 10) [" &
			IU.Image_Of (255, 10) & "]");
	exception
		when IU.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "IU.Image_Of (-255, 10) [" &
			IU.Image_Of (-255, 10) & "]");
	exception
		when IU.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "IU.Image_Of (255, 16) [" &
			IU.Image_Of (255, 16) & "]");
	exception
		when IU.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "IU.Image_Of (255, 2) [" &
			IU.Image_Of (255, 2) & "]");
	exception
		when IU.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "IU.Image_Of (-8, 8) [" &
			IU.Image_Of (-8, 8) & "]");
	exception
		when IU.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "IU.Image_Of (1000000, 16) [" &
			IU.Image_Of (1000000, 16) & "]");
	exception
		when IU.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "IU.Image_Of (35, 7) [" &
			IU.Image_Of (35, 7) & "]");
	exception
		when IU.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "IU.Image_Of (2147483647, 10) [" &
			IU.Image_Of (2147483647, 10) & "]");
	exception
		when IU.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "IU.Image_Of (-2147483647, 16) [" &
			IU.Image_Of (-2147483647, 16) & "]");
	exception
		when IU.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "IU.Image_Of (77) [" &
			IU.Image_Of (77) & "]");
	exception
		when IU.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "IU.Value_Of ('255', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("255", 10))));
	exception
		when IU.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "IU.Value_Of ('-255', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("-255", 10))));
	exception
		when IU.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "IU.Value_Of ('+12', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("+12", 10))));
	exception
		when IU.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "IU.Value_Of ('FF', 16)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("FF", 16))));
	exception
		when IU.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "IU.Value_Of ('ff', 16)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("ff", 16))));
	exception
		when IU.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "IU.Value_Of ('11111111', 2)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("11111111", 2))));
	exception
		when IU.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "IU.Value_Of ('777', 8)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("777", 8))));
	exception
		when IU.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "IU.Value_Of ('12A', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("12A", 10))));
	exception
		when IU.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "IU.Value_Of ('G', 16)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("G", 16))));
	exception
		when IU.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "IU.Value_Of ('', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("", 10))));
	exception
		when IU.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "IU.Value_Of (' 12', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of (" 12", 10))));
	exception
		when IU.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "IU.Value_Of ('2', 2)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("2", 2))));
	exception
		when IU.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "IU.Value_Of ('-', 10)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("-", 10))));
	exception
		when IU.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "IU.Value_Of ('7FFFFFFF', 16)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("7FFFFFFF", 16))));
	exception
		when IU.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "IU.Value_Of ('42')" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of ("42"))));
	exception
		when IU.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "IU.Value_Of (IU.Image_Of (-1234, 5), 5)" &
			INTEGER'IMAGE (INTEGER (IU.Value_Of (IU.Image_Of (-1234, 5), 5))));
	exception
		when IU.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "CU.Min (3, 9)" &
			INTEGER'IMAGE (INTEGER (CU.Min (3, 9))));
	exception
		when IU.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "CU.Image_Of (9, 2) [" &
			CU.Image_Of (9, 2) & "]");
	exception
		when IU.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "CU.Value_Of ('12')" &
			INTEGER'IMAGE (INTEGER (CU.Value_Of ("12"))));
	exception
		when IU.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "CU.Image_Of (-10, 3) [" &
			CU.Image_Of (-10, 3) & "]");
	exception
		when IU.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CU.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U02 FIN");
end U02;
