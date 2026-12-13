with TEXT_IO, Semaphore;
procedure K07 is
	-- B09 : Semaphore -- N taches, M prises et rendus chacune (commutations de taches)
	S : Semaphore.Kind;
	COMPTE : INTEGER := 0;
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
		task type T;
		TS : array (1 .. N) of T;
		task body T is
		begin
			for K in 1 .. M loop
				Semaphore.Seize (S);
				COMPTE := COMPTE + 1;
				Semaphore.Release (S);
			end loop;
		end T;
	begin
		null;
	end;
	TEXT_IO.PUT_LINE ("K07 compte juste : " & BOOLEAN'IMAGE (COMPTE = N * M));
end K07;
