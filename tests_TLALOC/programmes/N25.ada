with TEXT_IO, Graph_Directed_Bounded_Managed;
procedure N25 is
	-- B05 : Graph_Directed_Bounded_Managed
	package I is new Graph_Directed_Bounded_Managed (INTEGER, CHARACTER, 40, 80);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	CYCLES : INTEGER := 0;
	SOMME : INTEGER := 0;
	ERREURS : INTEGER := 0;
	LEVEES : INTEGER := 0;
	LIMITES : INTEGER := 0;
	G, H : I.Graph (40, 80);
	V : array (1 .. 12) of I.Vertex;
	L : array (1 .. 24) of I.Arc;
	COMPTE : INTEGER := 0;
	G1 : I.Graph (1, 1);
	V1, V2 : I.Vertex;
	L1, L2 : I.Arc;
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
	procedure SOMMER (The_Vertex : in I.Vertex; Continue : out BOOLEAN) is
	begin
		COMPTE := COMPTE + I.Item_Of (The_Vertex);
		Continue := TRUE;
	end SOMMER;
	procedure COMPTER (The_Arc : in I.Arc; Continue : out BOOLEAN) is
	begin
		COMPTE := COMPTE + CHARACTER'POS (I.Attribute_Of (The_Arc));
		Continue := TRUE;
	end COMPTER;
	procedure LES_SOMMETS is new I.Iterate_Vertices (SOMMER);
	procedure LES_ARCS is new I.Iterate_Arcs (COMPTER);
	procedure ARCS_DU_SOMMET is new I.Reiterate (COMPTER);
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "cycles.txt");
	ES.GET (F, CYCLES);
	TEXT_IO.CLOSE (F);
	for TOUR in 1 .. CYCLES loop
		begin
			for K in 1 .. 12 loop I.Add (V (K), K, G); end loop;
			for K in 1 .. 12 loop
				I.Create (L (K), 'a', V (K), V (K mod 12 + 1), G);
				I.Create (L (K + 12), 'b', V (K), V ((K + 4) mod 12 + 1), G);
			end loop;
			NOTER (I.Number_Of_Vertices_In (G)); NOTER (I.Number_Of_Arcs_In (G));
			COMPTE := 0; LES_SOMMETS (G); NOTER (COMPTE);
			COMPTE := 0; LES_ARCS (G); NOTER (COMPTE);
			COMPTE := 0; ARCS_DU_SOMMET (V (3)); NOTER (COMPTE);
			I.Copy (G, H);
			NOTER (I.Number_Of_Vertices_In (H)); NOTER (I.Number_Of_Arcs_In (H));
			for K in 1 .. 6 loop I.Destroy (L (2 * K), G); end loop;
			NOTER (I.Number_Of_Arcs_In (G)); NOTER (I.Number_Of_Arcs_In (H));
			VERIFIER (I.Is_Null (L (2)) and not I.Is_Null (L (1)));
			I.Set_Item (V (5), 500); I.Set_Attribute (L (1), 'z');
			COMPTE := 0; LES_SOMMETS (G); LES_ARCS (G); NOTER (COMPTE);
			COMPTE := 0; LES_SOMMETS (H); LES_ARCS (H); NOTER (COMPTE);		-- la copie n'a pas bouge
			I.Clear (H);
			VERIFIER (I.Is_Empty (H));
			NOTER (I.Number_Of_Vertices_In (G));
		exception
			when others => LEVEES := LEVEES + 1;
		end;
		begin										-- sommet encore reference : etat apres l'echec
			I.Remove (V (1), G);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		NOTER (I.Number_Of_Vertices_In (G));
		I.Clear (G);
		VERIFIER (I.Is_Empty (G));
		begin
			I.Add (V1, 1, G1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Add (V2, 2, G1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Create (L1, 'a', V1, V1, G1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Create (L2, 'b', V1, V1, G1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Clear (G1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("N25 FIN");
end N25;
