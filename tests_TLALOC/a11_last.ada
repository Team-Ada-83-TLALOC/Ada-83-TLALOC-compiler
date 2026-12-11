generic
	N : in POSITIVE;
package NP is
	type MAP is private;
	generic
		with procedure VOIR (V : in INTEGER);
	procedure ITERER (M : in MAP);
private
	type NODE;
	type STRUCTURE is access NODE;
	type MAP is array (POSITIVE range 1 .. N) of STRUCTURE;
end NP;
with TEXT_IO;
package body NP is
	type NODE is
		record
			V : INTEGER;
			NEXT : STRUCTURE;
		end record;
	procedure ITERER (M : in MAP) is
		B : POSITIVE := M'LAST;
		P : STRUCTURE;
	begin
		TEXT_IO.PUT_LINE ("LAST" & INTEGER'IMAGE (B));
		for I in M'RANGE loop
			TEXT_IO.PUT_LINE ("I" & INTEGER'IMAGE (I));
			if M (I) /= null then
				B := I;
				P := M (I);
				exit;
			end if;
		end loop;
		TEXT_IO.PUT_LINE ("APRES BOUCLE");
		while P /= null loop
			VOIR (P.V);
			P := P.NEXT;
		end loop;
	end ITERER;
end NP;
with TEXT_IO, NP;
procedure N1 is
	S : INTEGER := 0;
	package I is new NP (N => 3);
begin
	declare
		O : I.MAP;
		procedure V (X : in INTEGER) is
		begin
			S := S + X;
		end V;
		procedure IT is new I.ITERER (V);
	begin
		IT (O);
	exception
		when CONSTRAINT_ERROR => TEXT_IO.PUT_LINE ("CONSTRAINT_ERROR");
		when PROGRAM_ERROR => TEXT_IO.PUT_LINE ("PROGRAM_ERROR");
		when others => TEXT_IO.PUT_LINE ("AUTRE");
	end;
	TEXT_IO.PUT_LINE ("S =" & INTEGER'IMAGE (S));
end N1;
