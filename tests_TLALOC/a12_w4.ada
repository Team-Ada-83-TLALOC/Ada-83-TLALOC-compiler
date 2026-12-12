with TEXT_IO;
procedure W4 is
	procedure ESSAI (N : in INTEGER) is
		type VN is array (1 .. N) of INTEGER;					-- bornes non statiques
		type V3 is array (1 .. 3) of INTEGER;
		subtype PETIT is INTEGER range 0 .. 5;
		type DISC (D : PETIT := 2) is
			record
				A, B : INTEGER;
			end record;
		type VAR (D : PETIT := 2) is
			record
				case D is
					when 2 => A, B : INTEGER;
					when others => C : INTEGER;
				end case;
			end record;
		type DYN is
			record
				V : VN;
				K : INTEGER;
			end record;
		type R is
			record
				AN : V3;
				VD : VN;
				DI : DISC;
				DC : DISC (2);
				VA : VAR;
				DY : DYN;
			end record;
		type TV is array (1 .. 2) of VN;
		type TD is array (1 .. 2) of DISC;
		type TY is array (1 .. 2) of DYN;
		type AV is access VN;
		type AD is access DISC;
		type AY is access DYN;
		X : R;
		T1 : TV; T2 : TD; T3 : TY;
		L1 : AV; L2 : AD; L3 : AY;
		M : array (1 .. 2, 1 .. 2) of DISC;
		procedure INIT is
		begin
			X.AN := (1, 2, 3); X.VD := (1, 2, 3); X.DI := (2, 4, 5); X.DC := (2, 4, 5); X.VA := (2, 4, 5);
			X.DY := ((1, 2, 3), 7);
			T1 := (others => (1, 2, 3)); T2 := (others => (2, 4, 5)); T3 := (others => ((1, 2, 3), 7));
			L1 := new VN'(1, 2, 3); L2 := new DISC'(2, 4, 5); L3 := new DYN'((1, 2, 3), 7);
			M := (others => (others => (2, 4, 5)));
		end INIT;
		procedure DIRE (NOM : STRING; A, B, C : INTEGER) is
		begin
			TEXT_IO.PUT_LINE (NOM & INTEGER'IMAGE (100 * A + 10 * B + C));
		end DIRE;
	begin
		INIT; X.AN := (X.AN (3), X.AN (2), X.AN (1)); DIRE ("X.AN :", X.AN (1), X.AN (2), X.AN (3));
		INIT; X.VD := (X.VD (3), X.VD (2), X.VD (1)); DIRE ("X.VD dynamique :", X.VD (1), X.VD (2), X.VD (3));
		INIT; X.DI := (2, X.DI.B, X.DI.A); DIRE ("X.DI discriminant :", 0, X.DI.A, X.DI.B);
		INIT; X.DC := (2, X.DC.B, X.DC.A); DIRE ("X.DC contraint :", 0, X.DC.A, X.DC.B);
		INIT; X.VA := (2, X.VA.B, X.VA.A); DIRE ("X.VA variantes :", 0, X.VA.A, X.VA.B);
		INIT; X.DY := ((X.DY.V (3), X.DY.V (2), X.DY.V (1)), X.DY.V (1)); DIRE ("X.DY article dyn :", X.DY.V (1) * 10 + X.DY.V (2), X.DY.V (3), X.DY.K);
		INIT; T1 (2) := (T1 (2)(3), T1 (2)(2), T1 (2)(1)); DIRE ("T1(2) :", T1 (2)(1), T1 (2)(2), T1 (2)(3));
		INIT; T2 (2) := (2, T2 (2).B, T2 (2).A); DIRE ("T2(2) :", 0, T2 (2).A, T2 (2).B);
		INIT; T3 (2) := ((T3 (2).V (3), T3 (2).V (2), T3 (2).V (1)), T3 (2).V (1)); DIRE ("T3(2) :", T3 (2).V (1) * 10 + T3 (2).V (2), T3 (2).V (3), T3 (2).K);
		INIT; L1.all := (L1 (3), L1 (2), L1 (1)); DIRE ("L1.all :", L1 (1), L1 (2), L1 (3));
		INIT; L2.all := (2, L2.B, L2.A); DIRE ("L2.all :", 0, L2.A, L2.B);
		INIT; L3.all := ((L3.V (3), L3.V (2), L3.V (1)), L3.V (1)); DIRE ("L3.all :", L3.V (1) * 10 + L3.V (2), L3.V (3), L3.K);
		INIT; M (1, 2) := (2, M (1, 2).B, M (1, 2).A); DIRE ("M(1,2) :", 0, M (1, 2).A, M (1, 2).B);
		INIT; X.DY.V := (X.DY.V (3), X.DY.V (2), X.DY.V (1)); DIRE ("X.DY.V :", X.DY.V (1), X.DY.V (2), X.DY.V (3));
		INIT; T3 (1).V := (T3 (1).V (3), T3 (1).V (2), T3 (1).V (1)); DIRE ("T3(1).V :", T3 (1).V (1), T3 (1).V (2), T3 (1).V (3));
		INIT; X.AN := (others => X.AN (1) + X.AN (3)); DIRE ("X.AN others :", X.AN (1), X.AN (2), X.AN (3));
		INIT; X.AN := (3 => X.AN (1), 1 => X.AN (3), 2 => X.AN (2)); DIRE ("X.AN nomme :", X.AN (1), X.AN (2), X.AN (3));
	end ESSAI;
begin
	ESSAI (3);
end W4;
