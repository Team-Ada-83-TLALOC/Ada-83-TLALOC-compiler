with TEXT_IO, Pattern_Match_Simple, Pattern_Match_Knuth_Morris_Pratt, Pattern_Match_Boyer_Moore, Pattern_Match_Regular_Expression;
procedure U11 is
	-- B04 : Pattern_Match_Simple Pattern_Match_Knuth_Morris_Pratt Pattern_Match_Boyer_Moore Pattern_Match_Regular_Expression
	package PS is new Pattern_Match_Simple (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PK is new Pattern_Match_Knuth_Morris_Pratt (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PB is new Pattern_Match_Boyer_Moore (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PR is new Pattern_Match_Regular_Expression (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Any_Item => '?',
		Escape_Item => '%',
		Not_Item => '~',
		Closure_Item => '*',
		Start_Class => '[',
		Stop_Class => ']',
		Is_Equal => "=");
	TEXTE : constant STRING := "the quick brown fox jumps over the lazy dog";
	COURT : constant STRING (5 .. 12) := "abcabcab";
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		DIRE (1, "PS.Location_Of ('quick', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("quick", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (1, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (1, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (1, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (1, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (1, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "PK.Location_Of ('quick', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("quick", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (2, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (2, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (2, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (2, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (2, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "PB.Location_Of ('quick', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("quick", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (3, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (3, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (3, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (3, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (3, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "PS.Location_Of ('the', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("the", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (4, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (4, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (4, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (4, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (4, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "PK.Location_Of ('the', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("the", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (5, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (5, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (5, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (5, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (5, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "PB.Location_Of ('the', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("the", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (6, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (6, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (6, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (6, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (6, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "PS.Location_Of ('dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (7, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (7, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (7, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (7, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (7, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "PK.Location_Of ('dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (8, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (8, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (8, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (8, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (8, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "PB.Location_Of ('dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (9, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (9, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (9, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (9, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (9, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "PS.Location_Of ('lazy dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("lazy dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (10, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (10, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (10, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (10, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (10, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "PK.Location_Of ('lazy dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("lazy dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (11, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (11, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (11, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (11, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (11, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "PB.Location_Of ('lazy dog', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("lazy dog", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (12, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (12, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (12, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (12, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (12, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "PS.Location_Of ('cat', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("cat", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (13, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (13, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (13, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (13, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (13, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "PK.Location_Of ('cat', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("cat", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (14, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (14, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (14, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (14, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (14, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "PB.Location_Of ('cat', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("cat", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (15, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (15, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (15, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (15, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (15, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "PS.Location_Of ('x', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("x", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (16, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (16, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (16, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (16, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (16, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "PK.Location_Of ('x', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("x", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (17, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (17, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (17, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (17, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (17, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "PB.Location_Of ('x', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("x", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (18, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (18, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (18, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (18, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (18, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "PS.Location_Of ('o', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("o", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (19, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (19, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (19, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (19, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (19, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "PK.Location_Of ('o', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("o", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (20, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (20, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (20, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (20, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (20, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "PB.Location_Of ('o', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("o", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (21, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (21, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (21, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (21, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (21, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "PS.Location_Of ('the lazy', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("the lazy", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (22, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (22, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (22, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (22, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (22, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "PK.Location_Of ('the lazy', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("the lazy", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (23, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (23, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (23, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (23, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (23, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "PB.Location_Of ('the lazy', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("the lazy", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (24, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (24, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (24, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (24, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (24, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "PS.Location_Of (TEXTE, TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of (TEXTE, TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (25, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (25, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (25, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (25, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (25, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "PK.Location_Of (TEXTE, TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of (TEXTE, TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (26, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (26, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (26, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (26, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (26, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "PB.Location_Of (TEXTE, TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of (TEXTE, TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (27, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (27, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (27, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (27, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (27, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "PS.Location_Of ('dogs', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("dogs", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (28, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (28, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (28, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (28, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (28, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "PK.Location_Of ('dogs', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("dogs", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (29, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (29, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (29, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (29, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (29, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "PB.Location_Of ('dogs', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("dogs", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (30, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (30, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (30, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (30, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (30, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "PS.Location_Of ('cab', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("cab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (31, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (31, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (31, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (31, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (31, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "PK.Location_Of ('cab', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("cab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (32, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (32, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (32, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (32, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (32, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "PB.Location_Of ('cab', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("cab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (33, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (33, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (33, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (33, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (33, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "PS.Location_Of ('abcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("abcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (34, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (34, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (34, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (34, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (34, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "PK.Location_Of ('abcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("abcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (35, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (35, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (35, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (35, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (35, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "PB.Location_Of ('abcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("abcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (36, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (36, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (36, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (36, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (36, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "PS.Location_Of ('bca', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("bca", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (37, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (37, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (37, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (37, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (37, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "PK.Location_Of ('bca', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("bca", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (38, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (38, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (38, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (38, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (38, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "PB.Location_Of ('bca', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("bca", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (39, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (39, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (39, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (39, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (39, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "PS.Location_Of ('ba', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("ba", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (40, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (40, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (40, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (40, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (40, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "PK.Location_Of ('ba', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("ba", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (41, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (41, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (41, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (41, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (41, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "PB.Location_Of ('ba', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("ba", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (42, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (42, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (42, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (42, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (42, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "PS.Location_Of ('abcabcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("abcabcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (43, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (43, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (43, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (43, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (43, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "PK.Location_Of ('abcabcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("abcabcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (44, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (44, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (44, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (44, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (44, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "PB.Location_Of ('abcabcab', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("abcabcab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (45, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (45, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (45, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (45, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (45, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "PS.Location_Of ('abcabcabc', COURT)" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("abcabcabc", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (46, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (46, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (46, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (46, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (46, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "PK.Location_Of ('abcabcabc', COURT)" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("abcabcabc", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (47, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (47, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (47, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (47, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (47, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "PB.Location_Of ('abcabcabc', COURT)" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("abcabcabc", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (48, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (48, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (48, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (48, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (48, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "PS.Location_Of ('b', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("b", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (49, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (49, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (49, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (49, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (49, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "PK.Location_Of ('b', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("b", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (50, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (50, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (50, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (50, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (50, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "PB.Location_Of ('b', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("b", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (51, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (51, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (51, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (51, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (51, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "PS.Location_Of ('a', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("a", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (52, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (52, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (52, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (52, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (52, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "PK.Location_Of ('a', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("a", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (53, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (53, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (53, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (53, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (53, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "PB.Location_Of ('a', COURT (6 .. 6))" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("a", COURT (6 .. 6)))));
	exception
		when PS.Pattern_Not_Found => DIRE (54, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (54, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (54, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (54, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (54, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		DIRE (55, "PS.Location_Of ('ab', 'ab')" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("ab", "ab"))));
	exception
		when PS.Pattern_Not_Found => DIRE (55, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (55, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (55, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (55, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (55, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "PK.Location_Of ('ab', 'ab')" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("ab", "ab"))));
	exception
		when PS.Pattern_Not_Found => DIRE (56, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (56, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (56, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (56, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (56, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "PB.Location_Of ('ab', 'ab')" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("ab", "ab"))));
	exception
		when PS.Pattern_Not_Found => DIRE (57, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (57, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (57, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (57, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (57, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "PS.Location_Of ('ab', 'a')" &
			INTEGER'IMAGE (INTEGER (PS.Location_Of ("ab", "a"))));
	exception
		when PS.Pattern_Not_Found => DIRE (58, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (58, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (58, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (58, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (58, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "PK.Location_Of ('ab', 'a')" &
			INTEGER'IMAGE (INTEGER (PK.Location_Of ("ab", "a"))));
	exception
		when PS.Pattern_Not_Found => DIRE (59, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (59, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (59, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (59, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (59, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "PB.Location_Of ('ab', 'a')" &
			INTEGER'IMAGE (INTEGER (PB.Location_Of ("ab", "a"))));
	exception
		when PS.Pattern_Not_Found => DIRE (60, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (60, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (60, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (60, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (60, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "PR.Location_Of ('quick', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("quick", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (61, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (61, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (61, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (61, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (61, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		DIRE (62, "PR.Location_Of ('q??ck', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("q??ck", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (62, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (62, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (62, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (62, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (62, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "PR.Location_Of ('b?own', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("b?own", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (63, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (63, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (63, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (63, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (63, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "PR.Location_Of ('jum*ps', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("jum*ps", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (64, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (64, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (64, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (64, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (64, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "PR.Location_Of ('o*v', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("o*v", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (65, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (65, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (65, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (65, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (65, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "PR.Location_Of ('[xyz]y', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("[xyz]y", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (66, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (66, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (66, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (66, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (66, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "PR.Location_Of ('[qf]o', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("[qf]o", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (67, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (67, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (67, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (67, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (67, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		DIRE (68, "PR.Location_Of ('[~t]he', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("[~t]he", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (68, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (68, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (68, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (68, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (68, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		DIRE (69, "PR.Location_Of ('~the', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("~the", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (69, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (69, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (69, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (69, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (69, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "PR.Location_Of ('la[xyz]*zy', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("la[xyz]*zy", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (70, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (70, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (70, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (70, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (70, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	begin
		DIRE (71, "PR.Location_Of ('z%?', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("z%?", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (71, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (71, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (71, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (71, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (71, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (71, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (71, "exception AUTRE");
	end;
	begin
		DIRE (72, "PR.Location_Of ('a%*b', 'xa*by')" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("a%*b", "xa*by"))));
	exception
		when PS.Pattern_Not_Found => DIRE (72, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (72, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (72, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (72, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (72, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (72, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (72, "exception AUTRE");
	end;
	begin
		DIRE (73, "PR.Location_Of ('a*b', 'xaaaby')" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("a*b", "xaaaby"))));
	exception
		when PS.Pattern_Not_Found => DIRE (73, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (73, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (73, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (73, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (73, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (73, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (73, "exception AUTRE");
	end;
	begin
		DIRE (74, "PR.Location_Of ('a*b', 'xby')" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("a*b", "xby"))));
	exception
		when PS.Pattern_Not_Found => DIRE (74, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (74, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (74, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (74, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (74, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (74, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (74, "exception AUTRE");
	end;
	begin
		DIRE (75, "PR.Location_Of ('[ab]*c', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("[ab]*c", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (75, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (75, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (75, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (75, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (75, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (75, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (75, "exception AUTRE");
	end;
	begin
		DIRE (76, "PR.Location_Of ('c?b', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("c?b", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (76, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (76, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (76, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (76, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (76, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (76, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (76, "exception AUTRE");
	end;
	begin
		DIRE (77, "PR.Location_Of ('cat', TEXTE)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("cat", TEXTE))));
	exception
		when PS.Pattern_Not_Found => DIRE (77, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (77, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (77, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (77, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (77, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (77, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (77, "exception AUTRE");
	end;
	begin
		DIRE (78, "PR.Location_Of ('[ab', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("[ab", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (78, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (78, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (78, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (78, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (78, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (78, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (78, "exception AUTRE");
	end;
	begin
		DIRE (79, "PR.Location_Of ('*a', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("*a", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (79, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (79, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (79, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (79, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (79, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (79, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (79, "exception AUTRE");
	end;
	begin
		DIRE (80, "PR.Location_Of ('a]', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("a]", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (80, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (80, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (80, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (80, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (80, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (80, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (80, "exception AUTRE");
	end;
	begin
		DIRE (81, "PR.Location_Of ('%', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("%", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (81, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (81, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (81, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (81, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (81, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (81, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (81, "exception AUTRE");
	end;
	begin
		DIRE (82, "PR.Location_Of ('a~', COURT)" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("a~", COURT))));
	exception
		when PS.Pattern_Not_Found => DIRE (82, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (82, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (82, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (82, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (82, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (82, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (82, "exception AUTRE");
	end;
	begin
		DIRE (83, "PR.Location_Of ('??', 'a')" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("??", "a"))));
	exception
		when PS.Pattern_Not_Found => DIRE (83, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (83, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (83, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (83, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (83, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (83, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (83, "exception AUTRE");
	end;
	begin
		DIRE (84, "PR.Location_Of ('?', COURT (7 .. 7))" &
			INTEGER'IMAGE (INTEGER (PR.Location_Of ("?", COURT (7 .. 7)))));
	exception
		when PS.Pattern_Not_Found => DIRE (84, "exception PATTERN_NOT_FOUND");
		when PK.Pattern_Not_Found => DIRE (84, "exception PATTERN_NOT_FOUND");
		when PB.Pattern_Not_Found => DIRE (84, "exception PATTERN_NOT_FOUND");
		when PR.Pattern_Not_Found => DIRE (84, "exception PATTERN_NOT_FOUND");
		when PR.Illegal_Pattern => DIRE (84, "exception ILLEGAL_PATTERN");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (84, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (84, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U11 FIN");
end U11;
