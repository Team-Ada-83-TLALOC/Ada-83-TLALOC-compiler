generic
	type T is private;
package H_GEN is
	type PILE is limited private;
	function ESSAI (X : T) return INTEGER;
private
	type NODE;
	type PILE is access NODE;
end H_GEN;
package body H_GEN is

	type NODE is
		record
			V : T;
			NEXT : PILE;
		end record;
	COMPTE : INTEGER := 0;
	procedure FREE (THE_NODE : in out NODE) is
	begin
		COMPTE := COMPTE + 1;
	end FREE;
	function NEXT_OF (THE_NODE : in NODE) return PILE is
	begin
		return THE_NODE.NEXT;
	end NEXT_OF;
	function ESSAI (X : T) return INTEGER is
		P : PILE := new NODE;
	begin
		P.V := X;
		P.NEXT := new NODE;
		FREE (P.all); FREE (P.NEXT.all);
		return COMPTE;
	end ESSAI;
end H_GEN;
with TEXT_IO, H_GEN;
procedure H is
	package G is new H_GEN (CHARACTER);
begin
	TEXT_IO.PUT_LINE ("H (2) :" & INTEGER'IMAGE (G.ESSAI ('A')));
end H;
