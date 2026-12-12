with TEXT_IO;
procedure W6 is
	type VEC is array (INTEGER range <>) of INTEGER;
	subtype PETIT is INTEGER range 0 .. 5;
	type BOITE (D : PETIT := 3) is
		record
			V : VEC (1 .. D);
		end record;
	type TB is array (1 .. 2) of BOITE;
	type AB is access BOITE;
	type RB is record K : INTEGER; B : BOITE; end record;
	T : TB;
	P : AB;
	R : RB;
	procedure INIT is
	begin
		T := (others => (3, (1, 2, 3))); P := new BOITE'(3, (1, 2, 3)); R := (9, (3, (1, 2, 3)));
	end INIT;
	procedure DIRE (NOM : STRING; B : BOITE) is
	begin
		TEXT_IO.PUT (NOM & INTEGER'IMAGE (B.D) & " :");
		for I in B.V'RANGE loop TEXT_IO.PUT (INTEGER'IMAGE (B.V (I))); end loop;
		TEXT_IO.NEW_LINE;
	end DIRE;
begin
	INIT; T (2) := (2, (T (2).V (3), T (2).V (1))); DIRE ("T(2) plus court", T (2));
	INIT; T (1) := (5, (T (1).V (3), T (1).V (2), T (1).V (1), 8, 9)); DIRE ("T(1) plus long", T (1)); DIRE ("T(2) intact", T (2));
	INIT; R.B := (5, (R.B.V (3), R.B.V (2), R.B.V (1), 8, 9)); DIRE ("R.B plus long", R.B); TEXT_IO.PUT_LINE (INTEGER'IMAGE (R.K));
	INIT; R.B := (3, (R.B.V (3), R.B.V (2), R.B.V (1))); DIRE ("R.B", R.B);
	INIT; R := (R.B.V (3), (3, (R.B.V (3), R.B.V (2), R.B.V (1)))); DIRE ("R", R.B); TEXT_IO.PUT_LINE (INTEGER'IMAGE (R.K));
	INIT;
	begin
		P.all := (2, (P.V (3), P.V (1))); DIRE ("P.all contraint par l'allocateur", P.all);
	exception
		when CONSTRAINT_ERROR => DIRE ("P.all CONSTRAINT_ERROR", P.all);
	end;
end W6;
