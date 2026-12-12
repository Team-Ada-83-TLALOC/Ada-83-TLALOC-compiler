with TEXT_IO, Graph_Directed_Bounded_Managed;
procedure GC is
	package I is new Graph_Directed_Bounded_Managed (INTEGER, CHARACTER, 40, 80);
	G  : I.Graph (40, 80);
	G1 : I.Graph (1, 1);
	V  : array (1 .. 40) of I.Vertex;
	V1, V2 : I.Vertex;
	N  : INTEGER := 0;
begin
	I.Add (V1, 1, G1);							-- G1 est plein
	for TOUR in 1 .. 10 loop
		begin
			I.Add (V2, 2, G1);					-- doit lever Overflow, sans autre effet
		exception
			when I.Overflow => null;
		end;
	end loop;
	begin
		for K in 1 .. 40 loop
			I.Add (V (K), K, G);
			N := N + 1;
		end loop;
	exception
		when I.Overflow => null;
	end;
	TEXT_IO.PUT_LINE ("apres dix Add refuses sur un graphe plein, un graphe de 40 sommets en recoit" & INTEGER'IMAGE (N));
end GC;
