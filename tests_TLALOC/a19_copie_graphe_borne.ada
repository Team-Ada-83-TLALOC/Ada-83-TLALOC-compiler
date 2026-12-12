with TEXT_IO, Graph_Directed_Bounded_Managed;
procedure G2 is
	package I is new Graph_Directed_Bounded_Managed (INTEGER, CHARACTER, 40, 80);
	G, H : I.Graph (40, 80);
	V : array (1 .. 12) of I.Vertex;
	L : array (1 .. 24) of I.Arc;
	SOMME : INTEGER := 0;
	procedure SOMMER (The_Vertex : in I.Vertex; Continue : out BOOLEAN) is
	begin
		SOMME := SOMME + I.Item_Of (The_Vertex) * (10 ** (I.Number_Of_Arcs_From (The_Vertex)));
		Continue := TRUE;
	end SOMMER;
	procedure LES_SOMMETS is new I.Iterate_Vertices (SOMMER);
	procedure ESSAI (NS : INTEGER; SAUT2 : INTEGER) is
	begin
		for K in 1 .. NS loop I.Add (V (K), K, G); end loop;
		for K in 1 .. NS loop
			I.Create (L (K), 'a', V (K), V (K mod NS + 1), G);
			I.Create (L (K + 12), 'b', V (K), V ((K + SAUT2) mod NS + 1), G);
		end loop;
		I.Copy (G, H);
		SOMME := 0; LES_SOMMETS (H);
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (NS) & " sommets, K -> K+1 et K -> K+" & INTEGER'IMAGE (SAUT2 + 1) & " : copie" & INTEGER'IMAGE (I.Number_Of_Vertices_In (H))
			& " sommets," & INTEGER'IMAGE (I.Number_Of_Arcs_In (H)) & " arcs, controle" & INTEGER'IMAGE (SOMME));
		I.Clear (G); I.Clear (H);
	exception
		when others => TEXT_IO.PUT_LINE (INTEGER'IMAGE (NS) & INTEGER'IMAGE (SAUT2) & " : exception"); I.Clear (G); I.Clear (H);
	end ESSAI;
begin
	for NS in 3 .. 12 loop
		for S in 1 .. 4 loop
			if S + 1 < NS then ESSAI (NS, S); end if;
		end loop;
	end loop;
end G2;
