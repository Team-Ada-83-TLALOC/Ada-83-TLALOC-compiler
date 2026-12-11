with TEXT_IO, K_GEN;
procedure K is
	package G is new K_GEN (INTEGER);
begin
	G.AJOUTER (3);
	G.AJOUTER (4);
	TEXT_IO.PUT_LINE ("K (7) :" & INTEGER'IMAGE (G.SOMME));
end K;
