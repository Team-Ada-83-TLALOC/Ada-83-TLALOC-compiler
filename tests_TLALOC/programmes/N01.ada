with TEXT_IO, List_Single_Bounded_Managed;
procedure N01 is
	-- B05 : List_Single_Bounded_Managed
	package I is new List_Single_Bounded_Managed (Item => INTEGER, The_Size => 100);
	package I1 is new List_Single_Bounded_Managed (Item => INTEGER, The_Size => 1);
	P1 : I1.List;
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	CYCLES : INTEGER := 0;
	SOMME : INTEGER := 0;
	ERREURS : INTEGER := 0;
	LEVEES : INTEGER := 0;
	LIMITES : INTEGER := 0;
	A, B, C, P : I.List;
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
			for K in 1 .. 40 loop I.Construct (K, A); end loop;
			NOTER (I.Length_Of (A)); NOTER (I.Head_Of (A));
			C := I.Tail_Of (I.Tail_Of (A));						-- partage : C designe la queue de A
			I.Set_Head (C, 77);
			NOTER (I.Head_Of (I.Tail_Of (I.Tail_Of (A)))); NOTER (I.Length_Of (C));
			I.Copy (A, B);
			VERIFIER (I.Is_Equal (A, B));
			I.Set_Head (B, 5);
			VERIFIER (not I.Is_Equal (A, B)); NOTER (I.Head_Of (A));
			P := A;
			while not I.Is_Null (P) loop NOTER (I.Head_Of (P)); P := I.Tail_Of (P); end loop;
			C := I.Null_List;							-- plus d'alias avant de rendre
			I.Clear (A); I.Clear (B);
			VERIFIER (I.Is_Null (A) and I.Is_Null (B));
		exception
			when others => LEVEES := LEVEES + 1;
		end;
		begin
			I1.Construct (1, P1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I1.Construct (2, P1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I1.Clear (P1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			NOTER (I1.Head_Of (P1));
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("N01 FIN");
end N01;
