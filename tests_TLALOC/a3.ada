with TEXT_IO, A3_GEN;
procedure A3 is
	package G is new A3_GEN (CHARACTER);
begin
	TEXT_IO.PUT_LINE ("A3 (4) :" & INTEGER'IMAGE (G.PLUS_PETIT (9, 4)));
end A3;
