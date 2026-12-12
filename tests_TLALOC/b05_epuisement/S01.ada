with TEXT_IO;
procedure S01 is
	-- B05 : allocateur seul -- allouer jusqu'a STORAGE_ERROR, sous une limite de memoire virtuelle
	type BLOC is array (1 .. 250) of INTEGER;
	type LIEN is access BLOC;
	Q : LIEN;
	COMPTE : INTEGER := 0;
	VU : BOOLEAN := FALSE;
begin
	begin
		loop
			Q := new BLOC;
			COMPTE := COMPTE + 1;
			exit when COMPTE = 200_000_000;
		end loop;
	exception
		when STORAGE_ERROR => VU := TRUE;			-- un composant Booch traduit STORAGE_ERROR en Overflow
		when others => TEXT_IO.PUT_LINE ("S01 AUTRE EXCEPTION");
	end;
	if VU and COMPTE > 1000 then
		TEXT_IO.PUT_LINE ("S01 STORAGE_ERROR levee et rattrapee");
	elsif VU then
		TEXT_IO.PUT_LINE ("S01 STORAGE_ERROR trop tot :" & INTEGER'IMAGE (COMPTE));
	else
		TEXT_IO.PUT_LINE ("S01 PAS DE STORAGE_ERROR :" & INTEGER'IMAGE (COMPTE));
	end if;
	Q := null;
	TEXT_IO.PUT_LINE ("S01 FIN");
end S01;
