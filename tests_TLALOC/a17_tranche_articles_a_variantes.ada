with TEXT_IO;
procedure R1 is
	procedure ESSAI (N : in POSITIVE) is
		type LITS is array (POSITIVE range 1 .. N) of CHARACTER;
		type KIND is (LIT, CLASSE, STOP);
		type PAT (K : KIND := STOP) is
			record
				CLOS : BOOLEAN := FALSE;
				case K is
					when LIT => C : CHARACTER;
					when CLASSE => NB : NATURAL := 0; ITS : LITS;
					when STOP => null;
				end case;
			end record;
		type PATS is array (POSITIVE range <>) of PAT;
		type SIMPLE is
			record
				V : INTEGER := 0;
				L : LITS;
			end record;
		type SIMPLES is array (POSITIVE range <>) of SIMPLE;
		type ENTIERS is array (POSITIVE range <>) of INTEGER;
		FP : PATS (1 .. N + 1);
		FS : SIMPLES (1 .. N + 1);
		FE : ENTIERS (1 .. N + 1);
		function VOIR_E (X : in ENTIERS) return INTEGER is
			S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
		begin
			for I in X'RANGE loop S := S + X (I); end loop;
			return S;
		end VOIR_E;
		function VOIR_S (X : in SIMPLES) return INTEGER is
			S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
		begin
			for I in X'RANGE loop S := S + X (I).V; end loop;
			return S;
		end VOIR_S;
		function VOIR_P (X : in PATS) return INTEGER is
			S : INTEGER := X'FIRST * 1000 + X'LAST * 100;
		begin
			for I in X'RANGE loop
				case X (I).K is
					when LIT => S := S + CHARACTER'POS (X (I).C) - 96;
					when CLASSE => S := S + 10 * X (I).NB;
					when STOP => S := S + 50;
				end case;
			end loop;
			return S;
		end VOIR_P;
		function REC_P (X : in PATS; DEPUIS : in POSITIVE) return INTEGER is
		begin
			if X (X'FIRST).K = STOP then
				return DEPUIS;
			end if;
			return REC_P (X (X'FIRST + 1 .. X'LAST), DEPUIS + 1);
		end REC_P;
	begin
		for I in 1 .. N + 1 loop
			FE (I) := I;
			FS (I).V := I;
		end loop;
		for I in 1 .. N loop
			FP (I) := (K => LIT, CLOS => FALSE, C => CHARACTER'VAL (96 + I));
		end loop;
		FP (2).CLOS := TRUE;
		TEXT_IO.PUT_LINE ("entiers, tout     :" & INTEGER'IMAGE (VOIR_E (FE)));
		TEXT_IO.PUT_LINE ("entiers, tranche  :" & INTEGER'IMAGE (VOIR_E (FE (3 .. FE'LAST))));
		TEXT_IO.PUT_LINE ("articles, tout    :" & INTEGER'IMAGE (VOIR_S (FS)));
		TEXT_IO.PUT_LINE ("articles, tranche :" & INTEGER'IMAGE (VOIR_S (FS (3 .. FS'LAST))));
		TEXT_IO.PUT_LINE ("variantes, tout   :" & INTEGER'IMAGE (VOIR_P (FP)));
		TEXT_IO.PUT_LINE ("variantes, tranche:" & INTEGER'IMAGE (VOIR_P (FP (3 .. FP'LAST))));
		TEXT_IO.PUT_LINE ("variantes, recurs.:" & INTEGER'IMAGE (REC_P (FP, 1)));
		TEXT_IO.PUT_LINE ("fermeture de 2    : " & BOOLEAN'IMAGE (FP (2).CLOS) & " " & BOOLEAN'IMAGE (FP (3).CLOS));
	exception
		when CONSTRAINT_ERROR => TEXT_IO.PUT_LINE ("CONSTRAINT_ERROR");
		when PROGRAM_ERROR => TEXT_IO.PUT_LINE ("PROGRAM_ERROR");
		when STORAGE_ERROR => TEXT_IO.PUT_LINE ("STORAGE_ERROR");
		when NUMERIC_ERROR => TEXT_IO.PUT_LINE ("NUMERIC_ERROR");
	end ESSAI;
begin
	ESSAI (4);
end R1;
