with TEXT_IO, Stack_Sequential_Unbounded_Unmanaged_Noniterator;
procedure S02 is
	-- B05 : Stack_Sequential_Unbounded_Unmanaged_Noniterator -- allouer jusqu'a STORAGE_ERROR, sous une limite de memoire virtuelle
	package I is new Stack_Sequential_Unbounded_Unmanaged_Noniterator (Item => INTEGER);
	A : I.Stack;
	COMPTE : INTEGER := 0;
	VU : BOOLEAN := FALSE;
begin
	begin
		loop
			I.Push (COMPTE, A);
			COMPTE := COMPTE + 1;
			exit when COMPTE = 200_000_000;
		end loop;
	exception
		when I.Overflow => VU := TRUE;			-- un composant Booch traduit STORAGE_ERROR en Overflow
		when others => TEXT_IO.PUT_LINE ("S02 AUTRE EXCEPTION");
	end;
	if VU and COMPTE > 1000 then
		TEXT_IO.PUT_LINE ("S02 I.Overflow levee et rattrapee");
	elsif VU then
		TEXT_IO.PUT_LINE ("S02 I.Overflow trop tot :" & INTEGER'IMAGE (COMPTE));
	else
		TEXT_IO.PUT_LINE ("S02 PAS DE I.Overflow :" & INTEGER'IMAGE (COMPTE));
	end if;
	TEXT_IO.PUT_LINE ("S02 sommet coherent : " & BOOLEAN'IMAGE (I.Top_Of (A) = COMPTE - 1 and I.Depth_Of (A) = COMPTE));
	TEXT_IO.PUT_LINE ("S02 FIN");
end S02;
