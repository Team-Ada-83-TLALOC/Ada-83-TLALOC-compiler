generic
	N : in POSITIVE;
package MP is
	type MAP is private;
	procedure POSER (M : in out MAP; I, V : in INTEGER);
	generic
		with procedure VOIR (V : in INTEGER);
	procedure ITERER (M : in MAP);
private
	type MAP is array (POSITIVE range 1 .. N) of INTEGER;
end MP;
package body MP is
	procedure POSER (M : in out MAP; I, V : in INTEGER) is
	begin
		M (I) := V;
	end POSER;
	procedure ITERER (M : in MAP) is
		D : POSITIVE := M'LAST;
	begin
		for I in M'RANGE loop
			VOIR (M (I) + D);
		end loop;
	end ITERER;
end MP;
with TEXT_IO, MP;
procedure M1 is
	S : INTEGER := 0;
	package I is new MP (N => 3);
begin
	declare
		O : I.MAP;
		procedure V (X : in INTEGER) is
		begin
			S := S + X;
		end V;
		procedure IT is new I.ITERER (V);
	begin
		I.POSER (O, 1, 10); I.POSER (O, 2, 20); I.POSER (O, 3, 30);
		IT (O);
	end;
	TEXT_IO.PUT_LINE ("S =" & INTEGER'IMAGE (S));
end M1;
