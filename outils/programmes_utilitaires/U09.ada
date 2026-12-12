with TEXT_IO, Fixed_Point_Utilities;
procedure U09 is
	-- B04 : Fixed_Point_Utilities
	type REEL is delta 0.001 range -100000.0 .. 100000.0;
	package R is new Fixed_Point_Utilities (Number => REEL);
	VIDE : R.Numbers (1 .. 0);
	function MILLE (X : in REEL) return INTEGER is					-- la valeur, en milliemes
	begin
		return INTEGER (X * 1000);
	end MILLE;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		DIRE (1, "R.Integer_Part (3.75)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (3.75))));
	exception
		when R.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "MILLE (R.Real_Part (3.75))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (3.75)))));
	exception
		when R.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "R.Floor (3.75)" &
			INTEGER'IMAGE (INTEGER (R.Floor (3.75))));
	exception
		when R.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "R.Ceiling (3.75)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (3.75))));
	exception
		when R.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "R.Is_Positive (3.75) " &
			BOOLEAN'IMAGE (R.Is_Positive (3.75)));
	exception
		when R.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "R.Is_Natural (3.75) " &
			BOOLEAN'IMAGE (R.Is_Natural (3.75)));
	exception
		when R.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "R.Is_Negative (3.75) " &
			BOOLEAN'IMAGE (R.Is_Negative (3.75)));
	exception
		when R.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "R.Is_Zero (3.75) " &
			BOOLEAN'IMAGE (R.Is_Zero (3.75)));
	exception
		when R.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "R.Integer_Part (-3.75)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (-3.75))));
	exception
		when R.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "MILLE (R.Real_Part (-3.75))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (-3.75)))));
	exception
		when R.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "R.Floor (-3.75)" &
			INTEGER'IMAGE (INTEGER (R.Floor (-3.75))));
	exception
		when R.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "R.Ceiling (-3.75)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (-3.75))));
	exception
		when R.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "R.Is_Positive (-3.75) " &
			BOOLEAN'IMAGE (R.Is_Positive (-3.75)));
	exception
		when R.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "R.Is_Natural (-3.75) " &
			BOOLEAN'IMAGE (R.Is_Natural (-3.75)));
	exception
		when R.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "R.Is_Negative (-3.75) " &
			BOOLEAN'IMAGE (R.Is_Negative (-3.75)));
	exception
		when R.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "R.Is_Zero (-3.75) " &
			BOOLEAN'IMAGE (R.Is_Zero (-3.75)));
	exception
		when R.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "R.Integer_Part (0.0)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (0.0))));
	exception
		when R.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "MILLE (R.Real_Part (0.0))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (0.0)))));
	exception
		when R.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "R.Floor (0.0)" &
			INTEGER'IMAGE (INTEGER (R.Floor (0.0))));
	exception
		when R.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "R.Ceiling (0.0)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (0.0))));
	exception
		when R.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "R.Is_Positive (0.0) " &
			BOOLEAN'IMAGE (R.Is_Positive (0.0)));
	exception
		when R.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "R.Is_Natural (0.0) " &
			BOOLEAN'IMAGE (R.Is_Natural (0.0)));
	exception
		when R.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "R.Is_Negative (0.0) " &
			BOOLEAN'IMAGE (R.Is_Negative (0.0)));
	exception
		when R.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "R.Is_Zero (0.0) " &
			BOOLEAN'IMAGE (R.Is_Zero (0.0)));
	exception
		when R.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "R.Integer_Part (2.0)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (2.0))));
	exception
		when R.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "MILLE (R.Real_Part (2.0))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (2.0)))));
	exception
		when R.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "R.Floor (2.0)" &
			INTEGER'IMAGE (INTEGER (R.Floor (2.0))));
	exception
		when R.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "R.Ceiling (2.0)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (2.0))));
	exception
		when R.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "R.Is_Positive (2.0) " &
			BOOLEAN'IMAGE (R.Is_Positive (2.0)));
	exception
		when R.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "R.Is_Natural (2.0) " &
			BOOLEAN'IMAGE (R.Is_Natural (2.0)));
	exception
		when R.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "R.Is_Negative (2.0) " &
			BOOLEAN'IMAGE (R.Is_Negative (2.0)));
	exception
		when R.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "R.Is_Zero (2.0) " &
			BOOLEAN'IMAGE (R.Is_Zero (2.0)));
	exception
		when R.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "R.Integer_Part (-2.0)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (-2.0))));
	exception
		when R.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "MILLE (R.Real_Part (-2.0))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (-2.0)))));
	exception
		when R.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "R.Floor (-2.0)" &
			INTEGER'IMAGE (INTEGER (R.Floor (-2.0))));
	exception
		when R.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "R.Ceiling (-2.0)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (-2.0))));
	exception
		when R.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "R.Is_Positive (-2.0) " &
			BOOLEAN'IMAGE (R.Is_Positive (-2.0)));
	exception
		when R.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "R.Is_Natural (-2.0) " &
			BOOLEAN'IMAGE (R.Is_Natural (-2.0)));
	exception
		when R.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "R.Is_Negative (-2.0) " &
			BOOLEAN'IMAGE (R.Is_Negative (-2.0)));
	exception
		when R.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "R.Is_Zero (-2.0) " &
			BOOLEAN'IMAGE (R.Is_Zero (-2.0)));
	exception
		when R.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "R.Integer_Part (0.25)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (0.25))));
	exception
		when R.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "MILLE (R.Real_Part (0.25))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (0.25)))));
	exception
		when R.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "R.Floor (0.25)" &
			INTEGER'IMAGE (INTEGER (R.Floor (0.25))));
	exception
		when R.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "R.Ceiling (0.25)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (0.25))));
	exception
		when R.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "R.Is_Positive (0.25) " &
			BOOLEAN'IMAGE (R.Is_Positive (0.25)));
	exception
		when R.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "R.Is_Natural (0.25) " &
			BOOLEAN'IMAGE (R.Is_Natural (0.25)));
	exception
		when R.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "R.Is_Negative (0.25) " &
			BOOLEAN'IMAGE (R.Is_Negative (0.25)));
	exception
		when R.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "R.Is_Zero (0.25) " &
			BOOLEAN'IMAGE (R.Is_Zero (0.25)));
	exception
		when R.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "R.Integer_Part (-0.25)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (-0.25))));
	exception
		when R.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "MILLE (R.Real_Part (-0.25))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (-0.25)))));
	exception
		when R.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "R.Floor (-0.25)" &
			INTEGER'IMAGE (INTEGER (R.Floor (-0.25))));
	exception
		when R.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "R.Ceiling (-0.25)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (-0.25))));
	exception
		when R.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "R.Is_Positive (-0.25) " &
			BOOLEAN'IMAGE (R.Is_Positive (-0.25)));
	exception
		when R.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "R.Is_Natural (-0.25) " &
			BOOLEAN'IMAGE (R.Is_Natural (-0.25)));
	exception
		when R.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "R.Is_Negative (-0.25) " &
			BOOLEAN'IMAGE (R.Is_Negative (-0.25)));
	exception
		when R.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "R.Is_Zero (-0.25) " &
			BOOLEAN'IMAGE (R.Is_Zero (-0.25)));
	exception
		when R.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "R.Integer_Part (99.5)" &
			INTEGER'IMAGE (INTEGER (R.Integer_Part (99.5))));
	exception
		when R.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "MILLE (R.Real_Part (99.5))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Real_Part (99.5)))));
	exception
		when R.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "R.Floor (99.5)" &
			INTEGER'IMAGE (INTEGER (R.Floor (99.5))));
	exception
		when R.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "R.Ceiling (99.5)" &
			INTEGER'IMAGE (INTEGER (R.Ceiling (99.5))));
	exception
		when R.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "R.Is_Positive (99.5) " &
			BOOLEAN'IMAGE (R.Is_Positive (99.5)));
	exception
		when R.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "R.Is_Natural (99.5) " &
			BOOLEAN'IMAGE (R.Is_Natural (99.5)));
	exception
		when R.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "R.Is_Negative (99.5) " &
			BOOLEAN'IMAGE (R.Is_Negative (99.5)));
	exception
		when R.Lexical_Error => DIRE (63, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "R.Is_Zero (99.5) " &
			BOOLEAN'IMAGE (R.Is_Zero (99.5)));
	exception
		when R.Lexical_Error => DIRE (64, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "MILLE (R.Min (1.5, -2.5))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Min (1.5, -2.5)))));
	exception
		when R.Lexical_Error => DIRE (65, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "MILLE (R.Max (1.5, -2.5))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Max (1.5, -2.5)))));
	exception
		when R.Lexical_Error => DIRE (66, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "MILLE (R.Min (R.Numbers'(4.5, 2.25, 9.0, -1.5)))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Min (R.Numbers'(4.5, 2.25, 9.0, -1.5))))));
	exception
		when R.Lexical_Error => DIRE (67, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		DIRE (68, "MILLE (R.Max (R.Numbers'(4.5, 2.25, 9.0, -1.5)))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Max (R.Numbers'(4.5, 2.25, 9.0, -1.5))))));
	exception
		when R.Lexical_Error => DIRE (68, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		DIRE (69, "MILLE (R.Max (VIDE))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Max (VIDE)))));
	exception
		when R.Lexical_Error => DIRE (69, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "R.Is_Equal (1.5, 1.5) " &
			BOOLEAN'IMAGE (R.Is_Equal (1.5, 1.5)));
	exception
		when R.Lexical_Error => DIRE (70, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	begin
		DIRE (71, "R.Is_Equal (1.5, 1.75) " &
			BOOLEAN'IMAGE (R.Is_Equal (1.5, 1.75)));
	exception
		when R.Lexical_Error => DIRE (71, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (71, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (71, "exception AUTRE");
	end;
	begin
		DIRE (72, "R.Is_Equal (0.0, -0.0) " &
			BOOLEAN'IMAGE (R.Is_Equal (0.0, -0.0)));
	exception
		when R.Lexical_Error => DIRE (72, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (72, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (72, "exception AUTRE");
	end;
	begin
		DIRE (73, "R.Image_Of (0.0, 10) [" &
			R.Image_Of (0.0, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (73, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (73, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (73, "exception AUTRE");
	end;
	begin
		DIRE (74, "R.Image_Of (1.5, 10) [" &
			R.Image_Of (1.5, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (74, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (74, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (74, "exception AUTRE");
	end;
	begin
		DIRE (75, "R.Image_Of (-1.5, 10) [" &
			R.Image_Of (-1.5, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (75, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (75, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (75, "exception AUTRE");
	end;
	begin
		DIRE (76, "R.Image_Of (3.75, 10) [" &
			R.Image_Of (3.75, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (76, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (76, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (76, "exception AUTRE");
	end;
	begin
		DIRE (77, "R.Image_Of (255.5, 16) [" &
			R.Image_Of (255.5, 16) & "]");
	exception
		when R.Lexical_Error => DIRE (77, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (77, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (77, "exception AUTRE");
	end;
	begin
		DIRE (78, "R.Image_Of (0.625, 2) [" &
			R.Image_Of (0.625, 2) & "]");
	exception
		when R.Lexical_Error => DIRE (78, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (78, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (78, "exception AUTRE");
	end;
	begin
		DIRE (79, "R.Image_Of (-8.125, 8) [" &
			R.Image_Of (-8.125, 8) & "]");
	exception
		when R.Lexical_Error => DIRE (79, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (79, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (79, "exception AUTRE");
	end;
	begin
		DIRE (80, "R.Image_Of (12.0, 10) [" &
			R.Image_Of (12.0, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (80, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (80, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (80, "exception AUTRE");
	end;
	begin
		DIRE (81, "R.Image_Of (100.25, 10) [" &
			R.Image_Of (100.25, 10) & "]");
	exception
		when R.Lexical_Error => DIRE (81, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (81, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (81, "exception AUTRE");
	end;
	begin
		DIRE (82, "R.Image_Of (2.5) [" &
			R.Image_Of (2.5) & "]");
	exception
		when R.Lexical_Error => DIRE (82, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (82, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (82, "exception AUTRE");
	end;
	begin
		DIRE (83, "MILLE (R.Value_Of ('1.5', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("1.5", 10)))));
	exception
		when R.Lexical_Error => DIRE (83, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (83, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (83, "exception AUTRE");
	end;
	begin
		DIRE (84, "MILLE (R.Value_Of ('-1.5', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("-1.5", 10)))));
	exception
		when R.Lexical_Error => DIRE (84, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (84, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (84, "exception AUTRE");
	end;
	begin
		DIRE (85, "MILLE (R.Value_Of ('+3.75', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("+3.75", 10)))));
	exception
		when R.Lexical_Error => DIRE (85, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (85, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (85, "exception AUTRE");
	end;
	begin
		DIRE (86, "MILLE (R.Value_Of ('FF.8', 16))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("FF.8", 16)))));
	exception
		when R.Lexical_Error => DIRE (86, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (86, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (86, "exception AUTRE");
	end;
	begin
		DIRE (87, "MILLE (R.Value_Of ('0.101', 2))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("0.101", 2)))));
	exception
		when R.Lexical_Error => DIRE (87, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (87, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (87, "exception AUTRE");
	end;
	begin
		DIRE (88, "MILLE (R.Value_Of ('12', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("12", 10)))));
	exception
		when R.Lexical_Error => DIRE (88, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (88, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (88, "exception AUTRE");
	end;
	begin
		DIRE (89, "MILLE (R.Value_Of ('12.', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("12.", 10)))));
	exception
		when R.Lexical_Error => DIRE (89, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (89, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (89, "exception AUTRE");
	end;
	begin
		DIRE (90, "MILLE (R.Value_Of ('.5', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of (".5", 10)))));
	exception
		when R.Lexical_Error => DIRE (90, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (90, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (90, "exception AUTRE");
	end;
	begin
		DIRE (91, "MILLE (R.Value_Of ('1.5.2', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("1.5.2", 10)))));
	exception
		when R.Lexical_Error => DIRE (91, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (91, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (91, "exception AUTRE");
	end;
	begin
		DIRE (92, "MILLE (R.Value_Of ('1.G', 16))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("1.G", 16)))));
	exception
		when R.Lexical_Error => DIRE (92, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (92, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (92, "exception AUTRE");
	end;
	begin
		DIRE (93, "MILLE (R.Value_Of ('', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("", 10)))));
	exception
		when R.Lexical_Error => DIRE (93, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (93, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (93, "exception AUTRE");
	end;
	begin
		DIRE (94, "MILLE (R.Value_Of ('abc', 10))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("abc", 10)))));
	exception
		when R.Lexical_Error => DIRE (94, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (94, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (94, "exception AUTRE");
	end;
	begin
		DIRE (95, "MILLE (R.Value_Of ('10.4', 8))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("10.4", 8)))));
	exception
		when R.Lexical_Error => DIRE (95, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (95, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (95, "exception AUTRE");
	end;
	begin
		DIRE (96, "MILLE (R.Value_Of ('7.125'))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of ("7.125")))));
	exception
		when R.Lexical_Error => DIRE (96, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (96, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (96, "exception AUTRE");
	end;
	begin
		DIRE (97, "MILLE (R.Value_Of (R.Image_Of (-6.5, 2), 2))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of (R.Image_Of (-6.5, 2), 2)))));
	exception
		when R.Lexical_Error => DIRE (97, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (97, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (97, "exception AUTRE");
	end;
	begin
		DIRE (98, "MILLE (R.Value_Of (R.Image_Of (41.75)))" &
			INTEGER'IMAGE (INTEGER (MILLE (R.Value_Of (R.Image_Of (41.75))))));
	exception
		when R.Lexical_Error => DIRE (98, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (98, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (98, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U09 FIN");
end U09;
