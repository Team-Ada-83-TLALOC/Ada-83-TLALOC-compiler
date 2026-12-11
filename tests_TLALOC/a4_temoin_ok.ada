with TEXT_IO;
procedure A4_TEMOIN_OK is
	function F (P : in STRING) return INTEGER is
		type TAB is array (P'RANGE) of NATURAL;
		T : TAB;
	begin
		for I in T'RANGE loop T (I) := 5; end loop;
		TEXT_IO.PUT_LINE ("  BORNES" & INTEGER'IMAGE (T'FIRST) & INTEGER'IMAGE (T'LAST) & INTEGER'IMAGE (T'LENGTH));
		return T (2);
	end F;
begin
	TEXT_IO.PUT_LINE ("A4_TEMOIN_OK :" & INTEGER'IMAGE (F ("ABC")));
end A4_TEMOIN_OK;
