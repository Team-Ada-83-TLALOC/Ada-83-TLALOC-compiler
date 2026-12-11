with TEXT_IO;
procedure A4_AGREGAT is
	function F (P : in STRING) return INTEGER is
		type TAB is array (P'RANGE) of NATURAL;
		T : TAB;
	begin
		T := (others => 5);
		TEXT_IO.PUT_LINE ("  BORNES" & INTEGER'IMAGE (T'FIRST) & INTEGER'IMAGE (T'LAST) & INTEGER'IMAGE (T'LENGTH));
		return T (2);
	end F;
begin
	TEXT_IO.PUT_LINE ("A4_AGREGAT :" & INTEGER'IMAGE (F ("ABC")));
end A4_AGREGAT;
