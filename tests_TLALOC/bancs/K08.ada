with TEXT_IO;
procedure K08 is
	-- B09 : reference sans Booch -- M calculs recursifs de FIB (N)
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M : INTEGER;
	GRAINE : INTEGER := 12345;
	function ALEA return INTEGER is							-- congruence lineaire, 31 bits
	begin
		GRAINE := (GRAINE * 1103 + 12345) mod 1_048_573;
		return GRAINE;
	end ALEA;
	function FIB (X : in INTEGER) return INTEGER is
	begin
		if X < 2 then
			return X;
		else
			return FIB (X - 1) + FIB (X - 2);
		end if;
	end FIB;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M);
	TEXT_IO.CLOSE (F);
	declare
		SOMME : INTEGER := 0;
	begin
		for R in 1 .. M loop
			SOMME := (SOMME + FIB (N)) mod 1_000_003;
		end loop;
		TEXT_IO.PUT_LINE ("K08 controle" & INTEGER'IMAGE (SOMME));
	end;
end K08;
