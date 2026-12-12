with TEXT_IO, Calendar_Utilities;
procedure U10 is
	-- B04 : Calendar_Utilities
	package K renames Calendar_Utilities;
	H : K.Time := (1987, 2, 27, 13, 21, 6, 300);
	M : K.Time := (2000, 12, 31, 0, 0, 0, 0);
	V : K.Interval := (3, 4, 5, 6, 7);
	W : K.Interval;
	function ENTIER (X : in K.Time) return INTEGER is
	begin
		return (INTEGER (X.The_Month) * 100 + INTEGER (X.The_Day)) * 10000 + INTEGER (X.The_Hour) * 100 + INTEGER (X.The_Minute);
	end ENTIER;
	function ENTIER (X : in K.Interval) return INTEGER is
	begin
		return ((X.Elapsed_Days * 100 + INTEGER (X.Elapsed_Hours)) * 100 + INTEGER (X.Elapsed_Minutes)) * 100 + INTEGER (X.Elapsed_Seconds);
	end ENTIER;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		DIRE (1, "K.Is_Leap_Year (1900) " &
			BOOLEAN'IMAGE (K.Is_Leap_Year (1900)));
	exception
		when K.Lexical_Error => DIRE (1, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "K.Days_In (1900)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (1900))));
	exception
		when K.Lexical_Error => DIRE (2, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "K.Days_In (2, 1900)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2, 1900))));
	exception
		when K.Lexical_Error => DIRE (3, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "K.Is_Leap_Year (1987) " &
			BOOLEAN'IMAGE (K.Is_Leap_Year (1987)));
	exception
		when K.Lexical_Error => DIRE (4, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "K.Days_In (1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (1987))));
	exception
		when K.Lexical_Error => DIRE (5, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "K.Days_In (2, 1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2, 1987))));
	exception
		when K.Lexical_Error => DIRE (6, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "K.Is_Leap_Year (1988) " &
			BOOLEAN'IMAGE (K.Is_Leap_Year (1988)));
	exception
		when K.Lexical_Error => DIRE (7, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "K.Days_In (1988)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (1988))));
	exception
		when K.Lexical_Error => DIRE (8, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "K.Days_In (2, 1988)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2, 1988))));
	exception
		when K.Lexical_Error => DIRE (9, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "K.Is_Leap_Year (2000) " &
			BOOLEAN'IMAGE (K.Is_Leap_Year (2000)));
	exception
		when K.Lexical_Error => DIRE (10, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "K.Days_In (2000)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2000))));
	exception
		when K.Lexical_Error => DIRE (11, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "K.Days_In (2, 2000)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2, 2000))));
	exception
		when K.Lexical_Error => DIRE (12, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "K.Is_Leap_Year (2099) " &
			BOOLEAN'IMAGE (K.Is_Leap_Year (2099)));
	exception
		when K.Lexical_Error => DIRE (13, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "K.Days_In (2099)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2099))));
	exception
		when K.Lexical_Error => DIRE (14, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "K.Days_In (2, 2099)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (2, 2099))));
	exception
		when K.Lexical_Error => DIRE (15, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "K.Days_In (1, 1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (1, 1987))));
	exception
		when K.Lexical_Error => DIRE (16, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "K.Days_In (4, 1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (4, 1987))));
	exception
		when K.Lexical_Error => DIRE (17, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "K.Days_In (9, 1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (9, 1987))));
	exception
		when K.Lexical_Error => DIRE (18, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "K.Days_In (12, 1987)" &
			INTEGER'IMAGE (INTEGER (K.Days_In (12, 1987))));
	exception
		when K.Lexical_Error => DIRE (19, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "K.Month_Name'POS (K.Month_Of (K.Month'(1)))" &
			INTEGER'IMAGE (INTEGER (K.Month_Name'POS (K.Month_Of (K.Month'(1))))));
	exception
		when K.Lexical_Error => DIRE (20, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "K.Month_Name'POS (K.Month_Of (K.Month'(7)))" &
			INTEGER'IMAGE (INTEGER (K.Month_Name'POS (K.Month_Of (K.Month'(7))))));
	exception
		when K.Lexical_Error => DIRE (21, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "K.Month_Name'POS (K.Month_Of (K.Month'(12)))" &
			INTEGER'IMAGE (INTEGER (K.Month_Name'POS (K.Month_Of (K.Month'(12))))));
	exception
		when K.Lexical_Error => DIRE (22, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "K.Month_Of (K.January)" &
			INTEGER'IMAGE (INTEGER (K.Month_Of (K.January))));
	exception
		when K.Lexical_Error => DIRE (23, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "K.Month_Of (K.August)" &
			INTEGER'IMAGE (INTEGER (K.Month_Of (K.August))));
	exception
		when K.Lexical_Error => DIRE (24, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "K.Month_Of (K.December)" &
			INTEGER'IMAGE (INTEGER (K.Month_Of (K.December))));
	exception
		when K.Lexical_Error => DIRE (25, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "K.Day_Name'POS (K.Day_Of (1987, 1))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (1987, 1)))));
	exception
		when K.Lexical_Error => DIRE (26, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "K.Day_Name'POS (K.Day_Of (1987, 58))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (1987, 58)))));
	exception
		when K.Lexical_Error => DIRE (27, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "K.Day_Name'POS (K.Day_Of (1988, 366))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (1988, 366)))));
	exception
		when K.Lexical_Error => DIRE (28, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "K.Day_Name'POS (K.Day_Of (2000, 60))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (2000, 60)))));
	exception
		when K.Lexical_Error => DIRE (29, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "K.Day_Name'POS (K.Day_Of (1901, 1))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (1901, 1)))));
	exception
		when K.Lexical_Error => DIRE (30, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "K.Day_Name'POS (K.Day_Of (1987, 366))" &
			INTEGER'IMAGE (INTEGER (K.Day_Name'POS (K.Day_Of (1987, 366)))));
	exception
		when K.Lexical_Error => DIRE (31, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "K.Day_Of (H)" &
			INTEGER'IMAGE (INTEGER (K.Day_Of (H))));
	exception
		when K.Lexical_Error => DIRE (32, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "K.Day_Of (M)" &
			INTEGER'IMAGE (INTEGER (K.Day_Of (M))));
	exception
		when K.Lexical_Error => DIRE (33, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "ENTIER (K.Time_Of (1987, 58))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (1987, 58)))));
	exception
		when K.Lexical_Error => DIRE (34, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "ENTIER (K.Time_Of (1988, 366))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (1988, 366)))));
	exception
		when K.Lexical_Error => DIRE (35, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "ENTIER (K.Time_Of (1988, 60))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (1988, 60)))));
	exception
		when K.Lexical_Error => DIRE (36, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "ENTIER (K.Time_Of (1987, 366))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (1987, 366)))));
	exception
		when K.Lexical_Error => DIRE (37, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "K.Period'POS (K.Period_Of (H))" &
			INTEGER'IMAGE (INTEGER (K.Period'POS (K.Period_Of (H)))));
	exception
		when K.Lexical_Error => DIRE (38, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "K.Period'POS (K.Period_Of (M))" &
			INTEGER'IMAGE (INTEGER (K.Period'POS (K.Period_Of (M)))));
	exception
		when K.Lexical_Error => DIRE (39, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "K.Time_Image_Of (H) [" &
			K.Time_Image_Of (H) & "]");
	exception
		when K.Lexical_Error => DIRE (40, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "K.Time_Image_Of (H, K.Military) [" &
			K.Time_Image_Of (H, K.Military) & "]");
	exception
		when K.Lexical_Error => DIRE (41, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "K.Time_Image_Of (M) [" &
			K.Time_Image_Of (M) & "]");
	exception
		when K.Lexical_Error => DIRE (42, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "K.Time_Image_Of (M, K.Military) [" &
			K.Time_Image_Of (M, K.Military) & "]");
	exception
		when K.Lexical_Error => DIRE (43, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "K.Date_Image_Of (H) [" &
			K.Date_Image_Of (H) & "]");
	exception
		when K.Lexical_Error => DIRE (44, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "K.Date_Image_Of (H, K.Month_Day_Year) [" &
			K.Date_Image_Of (H, K.Month_Day_Year) & "]");
	exception
		when K.Lexical_Error => DIRE (45, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "K.Date_Image_Of (M) [" &
			K.Date_Image_Of (M) & "]");
	exception
		when K.Lexical_Error => DIRE (46, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "K.Date_Image_Of (M, K.Month_Day_Year) [" &
			K.Date_Image_Of (M, K.Month_Day_Year) & "]");
	exception
		when K.Lexical_Error => DIRE (47, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "ENTIER (K.Time_Of (K.Time_Of (H)))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (K.Time_Of (H))))));
	exception
		when K.Lexical_Error => DIRE (48, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "INTEGER (K.Time_Of (K.Time_Of (H)).The_Year)" &
			INTEGER'IMAGE (INTEGER (INTEGER (K.Time_Of (K.Time_Of (H)).The_Year))));
	exception
		when K.Lexical_Error => DIRE (49, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "INTEGER (K.Time_Of (K.Time_Of (H)).The_Second)" &
			INTEGER'IMAGE (INTEGER (INTEGER (K.Time_Of (K.Time_Of (H)).The_Second))));
	exception
		when K.Lexical_Error => DIRE (50, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "ENTIER (K.Time_Of (K.Time_Of (M)))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Time_Of (K.Time_Of (M))))));
	exception
		when K.Lexical_Error => DIRE (51, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "ENTIER (K.Value_Of (K.Date_Image_Of (H), K.Time_Image_Of (H)))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of (K.Date_Image_Of (H), K.Time_Image_Of (H))))));
	exception
		when K.Lexical_Error => DIRE (52, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "ENTIER (K.Value_Of (K.Date_Image_Of (H, K.Month_Day_Year), K.Time_Image_Of (H, K.Military)" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of (K.Date_Image_Of (H, K.Month_Day_Year), K.Time_Image_Of (H, K.Military), K.Month_Day_Year, K.Military)))));
	exception
		when K.Lexical_Error => DIRE (53, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "ENTIER (K.Value_Of ('MARCH 5, 1990', '09:08:07:60 AM'))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("MARCH 5, 1990", "09:08:07:60 AM")))));
	exception
		when K.Lexical_Error => DIRE (54, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "ENTIER (K.Value_Of ('03/05/90', '21:08:07:60', K.Month_Day_Year, K.Military))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("03/05/90", "21:08:07:60", K.Month_Day_Year, K.Military)))));
	exception
		when K.Lexical_Error => DIRE (55, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "ENTIER (K.Value_Of ('SMARCH 5, 1990', '09:08:07:60 AM'))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("SMARCH 5, 1990", "09:08:07:60 AM")))));
	exception
		when K.Lexical_Error => DIRE (56, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "ENTIER (K.Value_Of ('MARCH 5, 1990', '25:08:07:60 AM'))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("MARCH 5, 1990", "25:08:07:60 AM")))));
	exception
		when K.Lexical_Error => DIRE (57, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "ENTIER (K.Value_Of ('', ''))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("", "")))));
	exception
		when K.Lexical_Error => DIRE (58, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "INTEGER (K.Duration_Of (V))" &
			INTEGER'IMAGE (INTEGER (INTEGER (K.Duration_Of (V)))));
	exception
		when K.Lexical_Error => DIRE (59, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "ENTIER (K.Interval_Of (273906.5))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Interval_Of (273906.5)))));
	exception
		when K.Lexical_Error => DIRE (60, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "INTEGER (K.Interval_Of (273906.5).Elapsed_Milliseconds)" &
			INTEGER'IMAGE (INTEGER (INTEGER (K.Interval_Of (273906.5).Elapsed_Milliseconds))));
	exception
		when K.Lexical_Error => DIRE (61, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "ENTIER (K.Interval_Of (0.0))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Interval_Of (0.0)))));
	exception
		when K.Lexical_Error => DIRE (62, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "ENTIER (K.Interval_Of (86399.0))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Interval_Of (86399.0)))));
	exception
		when K.Lexical_Error => DIRE (63, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "ENTIER (K.Interval_Of (K.Duration_Of (V)))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Interval_Of (K.Duration_Of (V))))));
	exception
		when K.Lexical_Error => DIRE (64, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "K.Image_Of (V) [" &
			K.Image_Of (V) & "]");
	exception
		when K.Lexical_Error => DIRE (65, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "K.Image_Of (K.Interval_Of (59.25)) [" &
			K.Image_Of (K.Interval_Of (59.25)) & "]");
	exception
		when K.Lexical_Error => DIRE (66, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "ENTIER (K.Value_Of (K.Image_Of (V)))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of (K.Image_Of (V))))));
	exception
		when K.Lexical_Error => DIRE (67, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		DIRE (68, "ENTIER (K.Value_Of ('12:01:02:03:004'))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("12:01:02:03:004")))));
	exception
		when K.Lexical_Error => DIRE (68, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		DIRE (69, "ENTIER (K.Value_Of ('x'))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("x")))));
	exception
		when K.Lexical_Error => DIRE (69, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "ENTIER (K.Value_Of (''))" &
			INTEGER'IMAGE (INTEGER (ENTIER (K.Value_Of ("")))));
	exception
		when K.Lexical_Error => DIRE (70, "exception LEXICAL_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U10 FIN");
end U10;
