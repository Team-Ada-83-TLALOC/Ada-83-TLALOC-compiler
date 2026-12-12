with TEXT_IO, Tree_Arbitrary_Double_Unbounded_Controlled;
procedure N22 is
	-- B05 : Tree_Arbitrary_Double_Unbounded_Controlled
	package I is new Tree_Arbitrary_Double_Unbounded_Controlled (Item => INTEGER, Expected_Number_Of_Children => 3);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	CYCLES : INTEGER := 0;
	SOMME : INTEGER := 0;
	ERREURS : INTEGER := 0;
	LEVEES : INTEGER := 0;
	LIMITES : INTEGER := 0;
	A, B, C, P : I.Tree;
	procedure NOTER (X : in INTEGER) is
	begin
		SOMME := (SOMME * 31 + X) mod 1_000_003;
	end NOTER;
	procedure VERIFIER (VRAI : in BOOLEAN) is
	begin
		if not VRAI then
			ERREURS := ERREURS + 1;
		end if;
	end VERIFIER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "cycles.txt");
	ES.GET (F, CYCLES);
	TEXT_IO.CLOSE (F);
	for TOUR in 1 .. CYCLES loop
		begin
			for K in 1 .. 20 loop I.Construct (K, A, 3, 1); end loop;
			NOTER (I.Item_Of (A));
			B := A;									-- partage : B descend dans A
			for K in 1 .. 5 loop B := I.Child_Of (B, 1); end loop;
			NOTER (I.Item_Of (B));
			I.Set_Item (B, 77);
			I.Construct (99, C, 1, 1);
			I.Swap_Child (2, A, C);							-- la feuille devient un fils de A
			NOTER (I.Item_Of (I.Child_Of (A, 2))); VERIFIER (I.Is_Null (C));
			B := I.Null_Tree;
			I.Copy (A, C);
			VERIFIER (I.Is_Equal (A, C));
			I.Set_Item (C, 5);
			VERIFIER (not I.Is_Equal (A, C)); NOTER (I.Item_Of (A));
			P := A;
			while not I.Is_Null (P) loop NOTER (I.Item_Of (P)); P := I.Child_Of (P, 1); end loop;
			I.Clear (A); I.Clear (C);
			VERIFIER (I.Is_Null (A) and I.Is_Null (C));
		exception
			when others => LEVEES := LEVEES + 1;
		end;
		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("N22 FIN");
end N22;
