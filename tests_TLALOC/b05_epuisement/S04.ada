with TEXT_IO, List_Single_Unbounded_Unmanaged;
procedure S04 is
	-- B05 : List_Single_Unbounded_Unmanaged -- allouer jusqu'a STORAGE_ERROR, sous une limite de memoire virtuelle
	package I is new List_Single_Unbounded_Unmanaged (Item => INTEGER);
	A : I.List;
	COMPTE : INTEGER := 0;
	VU : BOOLEAN := FALSE;
begin
	begin
		loop
			I.Construct (COMPTE, A);
			COMPTE := COMPTE + 1;
			exit when COMPTE = 200_000_000;
		end loop;
	exception
		when I.Overflow => VU := TRUE;			-- un composant Booch traduit STORAGE_ERROR en Overflow
		when others => TEXT_IO.PUT_LINE ("S04 AUTRE EXCEPTION");
	end;
	if VU and COMPTE > 1000 then
		TEXT_IO.PUT_LINE ("S04 I.Overflow levee et rattrapee");
	elsif VU then
		TEXT_IO.PUT_LINE ("S04 I.Overflow trop tot :" & INTEGER'IMAGE (COMPTE));
	else
		TEXT_IO.PUT_LINE ("S04 PAS DE I.Overflow :" & INTEGER'IMAGE (COMPTE));
	end if;
	TEXT_IO.PUT_LINE ("S04 tete coherente : " & BOOLEAN'IMAGE (I.Head_Of (A) = COMPTE - 1));
	TEXT_IO.PUT_LINE ("S04 FIN");
end S04;
