with TEXT_IO, K_UTIL;
procedure KD is
	package CH is new K_UTIL (INTEGER);
	S : INTEGER := 0;
	procedure CUMULER (X : in INTEGER; CONTINUE : out BOOLEAN) is
	begin
		S := S + X;
		CONTINUE := TRUE;
	end CUMULER;
	procedure PARCOURIR is new CH.ITERATE (CUMULER);
begin
	CH.AJOUTER (3);
	CH.AJOUTER (4);
	PARCOURIR;
	TEXT_IO.PUT_LINE ("KD (7) :" & INTEGER'IMAGE (S));
end KD;
