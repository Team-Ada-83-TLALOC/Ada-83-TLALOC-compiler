with TEXT_IO, Natural_Merge_Sort, Polyphase_Sort;
procedure U13 is
	-- B04 : Natural_Merge_Sort Polyphase_Sort
	type SUITE is array (POSITIVE range <>) of INTEGER;
	type FICHIER is
		record
			T : SUITE (1 .. 24) := (others => 0);
			LONG, POS : NATURAL := 0;
		end record;
	F, T1, T2 : FICHIER;
	N : INTEGER := 0;
	procedure OUVRIR_LECTURE (The_File : in out FICHIER) is
	begin
		The_File.POS := 0;
	end OUVRIR_LECTURE;
	procedure OUVRIR_ECRITURE (The_File : in out FICHIER) is
	begin
		The_File.LONG := 0;
		The_File.POS := 0;
	end OUVRIR_ECRITURE;
	procedure LIRE (The_File : in out FICHIER; The_Item : out INTEGER) is
	begin
		The_File.POS := The_File.POS + 1;
		The_Item := The_File.T (The_File.POS);
	end LIRE;
	procedure ECRIRE (The_File : in out FICHIER; The_Item : in INTEGER) is
	begin
		The_File.LONG := The_File.LONG + 1;
		The_File.T (The_File.LONG) := The_Item;
	end ECRIRE;
	procedure FERMER (The_File : in out FICHIER) is
	begin
		null;
	end FERMER;
	function SUIVANT (The_File : in FICHIER) return INTEGER is
	begin
		return The_File.T (The_File.POS + 1);
	end SUIVANT;
	function FINI (The_File : in FICHIER) return BOOLEAN is
	begin
		return The_File.POS >= The_File.LONG;
	end FINI;
	package NM is new Natural_Merge_Sort (
		Item => INTEGER,
		File => FICHIER,
		Open_For_Reading => OUVRIR_LECTURE,
		Open_For_Writing => OUVRIR_ECRITURE,
		Get => LIRE,
		Put => ECRIRE,
		Close => FERMER,
		Next_Item => SUIVANT,
		"<" => "<",
		Is_End_Of_File => FINI);
	package PP is new Polyphase_Sort (
		Number_Of_Files => 4,
		Item => INTEGER,
		File => FICHIER,
		Open_For_Reading => OUVRIR_LECTURE,
		Open_For_Writing => OUVRIR_ECRITURE,
		Get => LIRE,
		Put => ECRIRE,
		Close => FERMER,
		Next_Item => SUIVANT,
		"<" => "<",
		Is_End_Of_File => FINI);
	package OBJ is									-- un objet apres des corps : dans un paquetage
		TF : PP.Files;
	end OBJ;
	procedure CHARGER (X : in out FICHIER; S : in SUITE) is
	begin
		X.LONG := S'LENGTH;
		X.POS := 0;
		X.T (1 .. S'LENGTH) := S;
	end CHARGER;
	function VF (X : in FICHIER; DE, A : in INTEGER) return INTEGER is			-- les chiffres DE .. A
		R : INTEGER := 0;
	begin
		for K in DE .. A loop
			exit when K > X.LONG;
			R := R * 10 + X.T (K);
		end loop;
		return R;
	end VF;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6));
		DIRE (1, "CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6))");
	exception
		when NM.File_Is_Empty => DIRE (1, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (1, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (2, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (2, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (2, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (3, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (3, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (4, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (4, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (5, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (5, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		CHARGER (F, (1, 2, 3, 4, 5, 6));
		DIRE (6, "CHARGER (F, (1, 2, 3, 4, 5, 6))");
	exception
		when NM.File_Is_Empty => DIRE (6, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (6, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (7, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (7, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (7, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (8, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (8, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (9, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (9, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (10, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (10, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		CHARGER (F, (9, 8, 7, 6, 5, 4, 3, 2, 1));
		DIRE (11, "CHARGER (F, (9, 8, 7, 6, 5, 4, 3, 2, 1))");
	exception
		when NM.File_Is_Empty => DIRE (11, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (11, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (12, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (12, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (12, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (13, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (13, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (14, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (14, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (15, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (15, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		CHARGER (F, (3, 1, 3, 1, 2, 2, 3, 1));
		DIRE (16, "CHARGER (F, (3, 1, 3, 1, 2, 2, 3, 1))");
	exception
		when NM.File_Is_Empty => DIRE (16, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (16, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (17, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (17, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (17, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (18, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (18, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (19, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (19, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (20, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (20, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		CHARGER (F, (1 => 4));
		DIRE (21, "CHARGER (F, (1 => 4))");
	exception
		when NM.File_Is_Empty => DIRE (21, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (21, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (22, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (22, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (22, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (23, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (23, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (24, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (24, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (25, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (25, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		CHARGER (F, (2, 1));
		DIRE (26, "CHARGER (F, (2, 1))");
	exception
		when NM.File_Is_Empty => DIRE (26, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (26, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (27, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (27, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (27, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (28, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (28, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (29, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (29, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (30, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (30, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6));
		DIRE (31, "CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6))");
	exception
		when NM.File_Is_Empty => DIRE (31, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (31, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (32, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (32, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (32, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (33, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (33, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "VF (F, 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (F, 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (34, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (34, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "VF (F, 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (F, 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (35, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (35, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		F.LONG := 0;
		DIRE (36, "F.LONG := 0");
	exception
		when NM.File_Is_Empty => DIRE (36, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (36, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		NM.Sort (F, T1, T2);
		DIRE (37, "NM.Sort (F, T1, T2)");
	exception
		when NM.File_Is_Empty => DIRE (37, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (37, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "F.LONG" &
			INTEGER'IMAGE (INTEGER (F.LONG)));
	exception
		when NM.File_Is_Empty => DIRE (38, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (38, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6));
		DIRE (39, "CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6))");
	exception
		when NM.File_Is_Empty => DIRE (39, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (39, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (40, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (40, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (40, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (41, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (41, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (41, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (42, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (42, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (43, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (43, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (44, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (44, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (45, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (45, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		CHARGER (F, (1, 2, 3, 4, 5, 6));
		DIRE (46, "CHARGER (F, (1, 2, 3, 4, 5, 6))");
	exception
		when NM.File_Is_Empty => DIRE (46, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (46, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (47, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (47, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (47, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (48, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (48, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (48, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (49, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (49, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (50, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (50, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (51, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (51, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (52, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (52, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		CHARGER (F, (9, 8, 7, 6, 5, 4, 3, 2, 1));
		DIRE (53, "CHARGER (F, (9, 8, 7, 6, 5, 4, 3, 2, 1))");
	exception
		when NM.File_Is_Empty => DIRE (53, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (53, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (54, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (54, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (54, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (55, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (55, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (55, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (56, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (56, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (57, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (57, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		DIRE (58, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (58, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (58, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (59, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (59, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		CHARGER (F, (3, 1, 3, 1, 2, 2, 3, 1));
		DIRE (60, "CHARGER (F, (3, 1, 3, 1, 2, 2, 3, 1))");
	exception
		when NM.File_Is_Empty => DIRE (60, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (60, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (61, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (61, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (61, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (62, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (62, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (62, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (63, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (63, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (64, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (64, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (65, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (65, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		DIRE (66, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (66, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (66, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		CHARGER (F, (1 => 4));
		DIRE (67, "CHARGER (F, (1 => 4))");
	exception
		when NM.File_Is_Empty => DIRE (67, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (67, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (68, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (68, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (68, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (69, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (69, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (69, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (69, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (69, "exception AUTRE");
	end;
	begin
		DIRE (70, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (70, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (70, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (70, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (70, "exception AUTRE");
	end;
	begin
		DIRE (71, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (71, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (71, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (71, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (71, "exception AUTRE");
	end;
	begin
		DIRE (72, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (72, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (72, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (72, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (72, "exception AUTRE");
	end;
	begin
		DIRE (73, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (73, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (73, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (73, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (73, "exception AUTRE");
	end;
	begin
		CHARGER (F, (2, 1));
		DIRE (74, "CHARGER (F, (2, 1))");
	exception
		when NM.File_Is_Empty => DIRE (74, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (74, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (74, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (74, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (75, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (75, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (75, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (75, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (75, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (76, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (76, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (76, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (76, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (76, "exception AUTRE");
	end;
	begin
		DIRE (77, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (77, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (77, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (77, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (77, "exception AUTRE");
	end;
	begin
		DIRE (78, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (78, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (78, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (78, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (78, "exception AUTRE");
	end;
	begin
		DIRE (79, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (79, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (79, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (79, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (79, "exception AUTRE");
	end;
	begin
		DIRE (80, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (80, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (80, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (80, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (80, "exception AUTRE");
	end;
	begin
		CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6));
		DIRE (81, "CHARGER (F, (5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6))");
	exception
		when NM.File_Is_Empty => DIRE (81, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (81, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (81, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (81, "exception AUTRE");
	end;
	begin
		N := 0;
		DIRE (82, "N := 0");
	exception
		when NM.File_Is_Empty => DIRE (82, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (82, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (82, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (82, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (83, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (83, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (83, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (83, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (83, "exception AUTRE");
	end;
	begin
		DIRE (84, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (84, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (84, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (84, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (84, "exception AUTRE");
	end;
	begin
		DIRE (85, "OBJ.TF (N).LONG" &
			INTEGER'IMAGE (INTEGER (OBJ.TF (N).LONG)));
	exception
		when NM.File_Is_Empty => DIRE (85, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (85, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (85, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (85, "exception AUTRE");
	end;
	begin
		DIRE (86, "VF (OBJ.TF (N), 1, 9)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 1, 9))));
	exception
		when NM.File_Is_Empty => DIRE (86, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (86, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (86, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (86, "exception AUTRE");
	end;
	begin
		DIRE (87, "VF (OBJ.TF (N), 10, 18)" &
			INTEGER'IMAGE (INTEGER (VF (OBJ.TF (N), 10, 18))));
	exception
		when NM.File_Is_Empty => DIRE (87, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (87, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (87, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (87, "exception AUTRE");
	end;
	begin
		F.LONG := 0;
		DIRE (88, "F.LONG := 0");
	exception
		when NM.File_Is_Empty => DIRE (88, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (88, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (88, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (88, "exception AUTRE");
	end;
	begin
		PP.Sort (F, OBJ.TF, N);
		DIRE (89, "PP.Sort (F, OBJ.TF, N)");
	exception
		when NM.File_Is_Empty => DIRE (89, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (89, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (89, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (89, "exception AUTRE");
	end;
	begin
		DIRE (90, "N" &
			INTEGER'IMAGE (INTEGER (N)));
	exception
		when NM.File_Is_Empty => DIRE (90, "exception FILE_IS_EMPTY");
		when PP.File_Is_Empty => DIRE (90, "exception FILE_IS_EMPTY");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (90, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (90, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U13 FIN");
end U13;
