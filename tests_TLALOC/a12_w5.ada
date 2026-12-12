with TEXT_IO;
procedure W5 is
	type VEC is array (INTEGER range <>) of INTEGER;
	type AV is access VEC;
	subtype PETIT is INTEGER range 0 .. 5;
	type BOITE (D : PETIT := 3) is
		record
			V : VEC (1 .. D);
		end record;
	type TB is array (1 .. 2) of BOITE;
	type AB is access BOITE;
	L : AV;
	B : BOITE;
	T : TB;
	P : AB;
	procedure INIT is
	begin
		L := new VEC'(1 => 1, 2 => 2, 3 => 3); B := (3, (1, 2, 3)); T := (others => (3, (1, 2, 3))); P := new BOITE'(3, (1, 2, 3));
	end INIT;
	procedure DIRE (NOM : STRING; A, B, C : INTEGER) is
	begin
		TEXT_IO.PUT_LINE (NOM & INTEGER'IMAGE (100 * A + 10 * B + C));
	end DIRE;
begin
	INIT; L.all := (L (3), L (2), L (1)); DIRE ("L.all non contraint :", L (1), L (2), L (3));
	INIT; B.V := (B.V (3), B.V (2), B.V (1)); DIRE ("B.V :", B.V (1), B.V (2), B.V (3));
	INIT; B := (3, (B.V (3), B.V (2), B.V (1))); DIRE ("B :", B.V (1), B.V (2), B.V (3));
	INIT; T (2).V := (T (2).V (3), T (2).V (2), T (2).V (1)); DIRE ("T(2).V :", T (2).V (1), T (2).V (2), T (2).V (3));
	INIT; T (2) := (3, (T (2).V (3), T (2).V (2), T (2).V (1))); DIRE ("T(2) :", T (2).V (1), T (2).V (2), T (2).V (3));
	INIT; P.V := (P.V (3), P.V (2), P.V (1)); DIRE ("P.V :", P.V (1), P.V (2), P.V (3));
	INIT; P.all := (3, (P.V (3), P.V (2), P.V (1))); DIRE ("P.all :", P.V (1), P.V (2), P.V (3));
end W5;
