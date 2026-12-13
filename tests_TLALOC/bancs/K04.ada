with TEXT_IO, Binary_Search;
procedure K04 is
	-- B09 : Binary_Search -- M recherches dans une table triee de N entiers (les pairs)
	type TABLE is array (POSITIVE range <>) of INTEGER;
	function EGAL (L : in INTEGER; R : in INTEGER) return BOOLEAN;
	function MOINS (L : in INTEGER; R : in INTEGER) return BOOLEAN;
	package CHERCHE is new Binary_Search (INTEGER, INTEGER, POSITIVE, TABLE, EGAL, MOINS);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M : INTEGER;
	GRAINE : INTEGER := 12345;
	function ALEA return INTEGER is							-- congruence lineaire, 31 bits
	begin
		GRAINE := (GRAINE * 1103 + 12345) mod 1_048_573;
		return GRAINE;
	end ALEA;
	function EGAL (L : in INTEGER; R : in INTEGER) return BOOLEAN is
	begin
		return L = R;
	end EGAL;
	function MOINS (L : in INTEGER; R : in INTEGER) return BOOLEAN is
	begin
		return L < R;
	end MOINS;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M);
	TEXT_IO.CLOSE (F);
	declare
		T : TABLE (1 .. N);
		TROUVES, ABSENTS, SOMME, V : INTEGER := 0;
	begin
		for K in T'RANGE loop
			T (K) := 2 * K;
		end loop;
		for R in 1 .. M loop
			V := ALEA mod (2 * N + 2);
			begin
				SOMME := (SOMME + CHERCHE.Location_Of (V, T)) mod 1_000_003;
				TROUVES := TROUVES + 1;
			exception
				when CHERCHE.Item_Not_Found =>
					ABSENTS := ABSENTS + 1;
			end;
		end loop;
		TEXT_IO.PUT_LINE ("K04 trouves" & INTEGER'IMAGE (TROUVES) & " ; absents" & INTEGER'IMAGE (ABSENTS) & " ; controle" & INTEGER'IMAGE (SOMME));
	end;
end K04;
