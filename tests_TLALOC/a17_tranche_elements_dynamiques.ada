with TEXT_IO;
procedure R2 is
	type FIXE is
		record
			V : INTEGER := 0;
			L : STRING (1 .. 5) := "abcde";
		end record;
	type FIXES is array (POSITIVE range <>) of FIXE;
	GF : FIXES (1 .. 6);
	function VOIR_F (X : in FIXES) return INTEGER is
		S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
	begin
		for I in X'RANGE loop S := S + X (I).V; end loop;
		return S;
	end VOIR_F;
	procedure ESSAI (N : in POSITIVE) is
		type LITS is array (POSITIVE range 1 .. N) of CHARACTER;
		type SIMPLE is
			record
				V : INTEGER := 0;
				L : LITS;
			end record;
		type SIMPLES is array (POSITIVE range <>) of SIMPLE;
		type LIGNES is array (POSITIVE range <>) of LITS;
		FS, GS : SIMPLES (1 .. 6);
		FL : LIGNES (1 .. 6);
		function VOIR_S (X : in SIMPLES) return INTEGER is
			S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
		begin
			for I in X'RANGE loop S := S + X (I).V; end loop;
			return S;
		end VOIR_S;
		function VOIR_L (X : in LIGNES) return INTEGER is
			S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
		begin
			for I in X'RANGE loop S := S + CHARACTER'POS (X (I)(N)) - 96; end loop;
			return S;
		end VOIR_L;
		function REC_S (X : in SIMPLES) return INTEGER is
		begin
			if X'LENGTH = 1 then
				return X (X'FIRST).V;
			end if;
			return REC_S (X (X'FIRST + 1 .. X'LAST));
		end REC_S;
	begin
		for I in 1 .. 6 loop
			FS (I).V := I;
			FL (I) := (others => CHARACTER'VAL (96 + I));
		end loop;
		TEXT_IO.PUT_LINE ("1 articles dynamiques, tranche en parametre (3512) :" & INTEGER'IMAGE (VOIR_S (FS (3 .. 5))));
		TEXT_IO.PUT_LINE ("2 tableaux dynamiques, tranche en parametre (3512) :" & INTEGER'IMAGE (VOIR_L (FL (3 .. 5))));
		TEXT_IO.PUT_LINE ("3 tranche d'un parametre, recursif (6)            :" & INTEGER'IMAGE (REC_S (FS)));
		GS (1 .. 3) := FS (4 .. 6);
		TEXT_IO.PUT_LINE ("4 affectation de tranches (456)                   :" & INTEGER'IMAGE (GS (1).V * 100 + GS (2).V * 10 + GS (3).V));
		FS (2 .. 3) := FS (5 .. 6);
		TEXT_IO.PUT_LINE ("5 tranches du meme tableau (156456)               :" & INTEGER'IMAGE (((((FS (1).V * 10 + FS (2).V) * 10 + FS (3).V) * 10 + FS (4).V) * 10 + FS (5).V) * 10 + FS (6).V));
		TEXT_IO.PUT_LINE ("6 egalite de tranches (TRUE)                      : " & BOOLEAN'IMAGE (FS (2 .. 3) = FS (5 .. 6)));
	exception
		when CONSTRAINT_ERROR => TEXT_IO.PUT_LINE ("CONSTRAINT_ERROR");
	end ESSAI;
begin
	for I in 1 .. 6 loop GF (I).V := I; end loop;
	TEXT_IO.PUT_LINE ("0 articles statiques, tranche en parametre (3512)  :" & INTEGER'IMAGE (VOIR_F (GF (3 .. 5))));
	ESSAI (4);
end R2;
