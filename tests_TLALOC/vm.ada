with TEXT_IO, VP;
procedure VM is
	T : INTEGER := 0;
	procedure CUMULER (X : in INTEGER; CONTINUER : out BOOLEAN) is
	begin
		T := T + X;
		CONTINUER := TRUE;
	end CUMULER;
	procedure PARCOURIR is new VP.S.ITERER (CUMULER);
begin
	VP.S.AJOUTER (3);
	VP.S.AJOUTER (4);
	PARCOURIR;
	TEXT_IO.PUT_LINE ("VM (7) :" & INTEGER'IMAGE (T));
end VM;
