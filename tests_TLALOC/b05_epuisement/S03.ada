with TEXT_IO, Stack_Sequential_Unbounded_Managed_Noniterator;
procedure S03 is
	-- B05 : Stack_Sequential_Unbounded_Managed_Noniterator -- allouer jusqu'a STORAGE_ERROR, sous une limite de memoire virtuelle
	package I is new Stack_Sequential_Unbounded_Managed_Noniterator (Item => INTEGER);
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
		when others => TEXT_IO.PUT_LINE ("S03 AUTRE EXCEPTION");
	end;
	if VU and COMPTE > 1000 then
		TEXT_IO.PUT_LINE ("S03 I.Overflow levee et rattrapee");
	elsif VU then
		TEXT_IO.PUT_LINE ("S03 I.Overflow trop tot :" & INTEGER'IMAGE (COMPTE));
	else
		TEXT_IO.PUT_LINE ("S03 PAS DE I.Overflow :" & INTEGER'IMAGE (COMPTE));
	end if;
	TEXT_IO.PUT_LINE ("S03 sommet coherent : " & BOOLEAN'IMAGE (I.Top_Of (A) = COMPTE - 1 and I.Depth_Of (A) = COMPTE));
	I.Clear (A);
	for K in 1 .. 1000 loop I.Push (K, A); end loop;						-- la liste libre ressert
	TEXT_IO.PUT_LINE ("S03 apres Clear, mille empilements :" & INTEGER'IMAGE (I.Depth_Of (A)));
	TEXT_IO.PUT_LINE ("S03 FIN");
end S03;
