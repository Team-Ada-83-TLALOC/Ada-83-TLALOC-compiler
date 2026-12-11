with TEXT_IO;
procedure W3 is
	type V3 is array (1 .. 3) of INTEGER;
	type P is
		record
			A, B : INTEGER;
		end record;
	type R is
		record
			A : V3;
			Q : P;
		end record;
	type TR is array (1 .. 2) of R;
	type TP is array (1 .. 2) of P;
	type TV is array (1 .. 2) of V3;
	type AR is access R;
	X : R := ((1, 2, 3), (4, 5));
	T : TR := (others => ((1, 2, 3), (4, 5)));
	U : TP := (others => (4, 5));
	W : TV := (others => (1, 2, 3));
	L : AR := new R'((1, 2, 3), (4, 5));
	Y : V3 := (1, 2, 3);
	Z : P := (4, 5);
	procedure INIT is
	begin
		X := ((1, 2, 3), (4, 5)); T := (others => ((1, 2, 3), (4, 5))); U := (others => (4, 5));
		W := (others => (1, 2, 3)); L := new R'((1, 2, 3), (4, 5)); Y := (1, 2, 3); Z := (4, 5);
	end INIT;
	procedure DIRE (NOM : STRING; A, B, C : INTEGER) is
	begin
		TEXT_IO.PUT_LINE (NOM & INTEGER'IMAGE (100 * A + 10 * B + C));
	end DIRE;
begin
	INIT; X.A := (X.A (3), X.A (2), X.A (1)); DIRE ("X.A :", X.A (1), X.A (2), X.A (3));
	INIT; X.Q := (X.Q.B, X.Q.A); DIRE ("X.Q pos :", 0, X.Q.A, X.Q.B);
	INIT; X.Q := (B => X.Q.A, A => X.Q.B); DIRE ("X.Q nom :", 0, X.Q.A, X.Q.B);
	INIT; T (2).A := (T (2).A (3), T (2).A (2), T (2).A (1)); DIRE ("T(2).A :", T (2).A (1), T (2).A (2), T (2).A (3));
	INIT; T (1).Q := (T (1).Q.B, T (1).Q.A); DIRE ("T(1).Q :", 0, T (1).Q.A, T (1).Q.B);
	INIT; U (2) := (U (2).B, U (2).A); DIRE ("U(2) :", 0, U (2).A, U (2).B);
	INIT; W (2) := (W (2)(3), W (2)(2), W (2)(1)); DIRE ("W(2) :", W (2)(1), W (2)(2), W (2)(3));
	INIT; L.A := (L.A (3), L.A (2), L.A (1)); DIRE ("L.A :", L.A (1), L.A (2), L.A (3));
	INIT; L.Q := (L.Q.B, L.Q.A); DIRE ("L.Q :", 0, L.Q.A, L.Q.B);
	INIT; L.all := ((L.A (3), L.A (2), L.A (1)), (L.Q.B, L.Q.A)); DIRE ("L.all :", L.A (1) * 100 + L.A (2) * 10 + L.A (3), L.Q.A, L.Q.B);
	INIT; X := ((X.A (3), X.A (2), X.A (1)), (X.Q.B, X.Q.A)); DIRE ("X :", X.A (1) * 100 + X.A (2) * 10 + X.A (3), X.Q.A, X.Q.B);
	INIT; Y := (Y (3), Y (2), Y (1)); DIRE ("Y :", Y (1), Y (2), Y (3));
	INIT; Z := (Z.B, Z.A); DIRE ("Z :", 0, Z.A, Z.B);
	INIT; Y (1 .. 2) := (Y (2), Y (1)); DIRE ("Y(1..2) :", Y (1), Y (2), Y (3));
	INIT; X.A (1 .. 2) := (X.A (2), X.A (1)); DIRE ("X.A(1..2) :", X.A (1), X.A (2), X.A (3));
end W3;
