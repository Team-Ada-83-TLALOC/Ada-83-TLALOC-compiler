with TEXT_IO, Quick_Sort;
procedure K01 is
	-- B09 : Quick_Sort -- M tris de N entiers pseudo-aleatoires
	type TABLE is array (POSITIVE range <>) of INTEGER;
	package TRI is new Quick_Sort (INTEGER, POSITIVE, TABLE, "<");
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M : INTEGER;
	GRAINE : INTEGER := 12345;
	function ALEA return INTEGER is							-- congruence lineaire, 31 bits
	begin
		GRAINE := (GRAINE * 1103 + 12345) mod 1_048_573;
		return GRAINE;
	end ALEA;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M);
	TEXT_IO.CLOSE (F);
	declare
		T : TABLE (1 .. N);
		SOMME : INTEGER := 0;
		TRIE : BOOLEAN := TRUE;
	begin
		for R in 1 .. M loop
			for K in T'RANGE loop
				T (K) := ALEA;
			end loop;
			TRI.Sort (T);
			for K in 2 .. N loop
				if T (K) < T (K - 1) then
					TRIE := FALSE;
				end if;
			end loop;
			SOMME := (SOMME + T (1) + T (N / 2) + T (N)) mod 1_000_003;
		end loop;
		TEXT_IO.PUT_LINE ("K01 trie : " & BOOLEAN'IMAGE (TRIE) & " ; controle" & INTEGER'IMAGE (SOMME));
	end;
end K01;
