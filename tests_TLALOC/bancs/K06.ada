with TEXT_IO, Queue_Nonpriority_Nonbalking_Sequential_Bounded_Managed_Noniterator;
procedure K06 is
	-- B09 : file bornee -- M tours : N entrees puis N sorties
	package FILE is new Queue_Nonpriority_Nonbalking_Sequential_Bounded_Managed_Noniterator (INTEGER);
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
		Q : FILE.Queue (N);
		SOMME : INTEGER := 0;
	begin
		for R in 1 .. M loop
			for K in 1 .. N loop
				FILE.Add (K, Q);
			end loop;
			for K in 1 .. N loop
				SOMME := (SOMME + FILE.Front_Of (Q)) mod 1_000_003;
				FILE.Pop (Q);
			end loop;
		end loop;
		TEXT_IO.PUT_LINE ("K06 vide : " & BOOLEAN'IMAGE (FILE.Is_Empty (Q)) & " ; controle" & INTEGER'IMAGE (SOMME));
	end;
end K06;
