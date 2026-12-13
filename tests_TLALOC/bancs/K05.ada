with TEXT_IO, Map_Simple_Noncached_Sequential_Unbounded_Managed_Noniterator;
procedure K05 is
	-- B09 : Map_Simple_Noncached_Sequential_Unbounded_Managed_Noniterator -- M tours : lier N cles,
	-- lire chacune, delier chacune
	function HACHER (X : in INTEGER) return POSITIVE;
	package TABLE is new Map_Simple_Noncached_Sequential_Unbounded_Managed_Noniterator (INTEGER, INTEGER, 1024, HACHER);
	A : TABLE.Map;
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M : INTEGER;
	GRAINE : INTEGER := 12345;
	function ALEA return INTEGER is							-- congruence lineaire, 31 bits
	begin
		GRAINE := (GRAINE * 1103 + 12345) mod 1_048_573;
		return GRAINE;
	end ALEA;
	function HACHER (X : in INTEGER) return POSITIVE is
	begin
		return X mod 1024 + 1;
	end HACHER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M);
	TEXT_IO.CLOSE (F);
	declare
		SOMME : INTEGER := 0;
	begin
		for R in 1 .. M loop
			for K in 1 .. N loop
				TABLE.Bind (K * 7, K, A);
			end loop;
			for K in 1 .. N loop
				SOMME := (SOMME + TABLE.Range_Of (K * 7, A)) mod 1_000_003;
			end loop;
			for K in 1 .. N loop
				TABLE.Unbind (K * 7, A);
			end loop;
		end loop;
		TEXT_IO.PUT_LINE ("K05 vide : " & BOOLEAN'IMAGE (TABLE.Is_Empty (A)) & " ; controle" & INTEGER'IMAGE (SOMME));
	end;
end K05;
