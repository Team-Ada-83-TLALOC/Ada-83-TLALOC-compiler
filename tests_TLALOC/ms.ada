with TEXT_IO, GSPEC;
procedure MS is
	package A is new GSPEC (INTEGER);
begin
	TEXT_IO.PUT_LINE ("SPEC3 (8) :" & INTEGER'IMAGE (A.SPEC3.PLUS_UN (7)));
end MS;
