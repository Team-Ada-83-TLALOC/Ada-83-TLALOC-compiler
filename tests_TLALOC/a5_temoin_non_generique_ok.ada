package NG is
	type PILE is limited private;
	function ESSAI (X : INTEGER) return INTEGER;
private
	type NODE;
	type PILE is access NODE;
end NG;
package body NG is
	type NODE is
		record
			V : INTEGER;
			NEXT : PILE;
		end record;
	function ESSAI (X : INTEGER) return INTEGER is
		P : PILE := new NODE;
	begin
		P.V := X;
		P.NEXT := new NODE;
		P.NEXT.V := 1;
		return P.V + P.NEXT.V;
	end ESSAI;
end NG;
with TEXT_IO, NG;
procedure NGM is
begin
	TEXT_IO.PUT_LINE ("NGM (8) :" & INTEGER'IMAGE (NG.ESSAI (7)));
end NGM;
