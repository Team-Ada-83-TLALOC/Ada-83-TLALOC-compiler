with TEXT_IO;
procedure S1 is
	type ITEMS is array (POSITIVE range <>) of INTEGER;
	type RING (SIZE : POSITIVE) is
		record
			TOP, BACK : NATURAL := 0;
			IT : ITEMS (1 .. SIZE);
		end record;
	subtype PETIT is INTEGER range 0 .. 9;
	type BITS is array (PETIT) of BOOLEAN;
	type SET is
		record
			B : BITS := BITS'(others => FALSE);
		end record;
	R : RING (5);
	V : ITEMS (1 .. 5) := (1, 2, 3, 4, 5);
	L, M : SET;
	procedure DIRE (NOM : STRING; T : ITEMS) is
		S : INTEGER := 0;
	begin
		for I in T'RANGE loop S := S * 10 + T (I); end loop;
		TEXT_IO.PUT_LINE (NOM & INTEGER'IMAGE (S));
	end DIRE;
	procedure GLISSER (X : in out RING; A, B : NATURAL) is
	begin
		X.IT (A + 1 .. B + 1) := X.IT (A .. B);
	exception
		when CONSTRAINT_ERROR => TEXT_IO.PUT_LINE ("CONSTRAINT_ERROR");
	end GLISSER;
	function SOUS_ENSEMBLE (G, D : SET) return BOOLEAN is
		I : SET := SET'(B => G.B and D.B);
	begin
		return G = I;
	end SOUS_ENSEMBLE;
begin
	R.IT := (1, 2, 3, 4, 5);
	GLISSER (R, 1, 3);  DIRE ("composant, vers le haut (11235) :", R.IT);
	R.IT := (1, 2, 3, 4, 5);
	R.IT (1 .. 3) := R.IT (2 .. 4);  DIRE ("composant, vers le bas (23445) :", R.IT);
	V (2 .. 4) := V (1 .. 3);  DIRE ("variable, vers le haut (11235) :", V);
	R.IT := (1, 2, 3, 4, 5);
	GLISSER (R, 1, 5);  DIRE ("apres debordement (12345) :", R.IT);
	L.B (2) := TRUE;  M.B (2) := TRUE;  M.B (3) := TRUE;
	TEXT_IO.PUT_LINE ("sous-ensemble (TRUE) : " & BOOLEAN'IMAGE (SOUS_ENSEMBLE (L, M)));
	TEXT_IO.PUT_LINE ("sous-ensemble (FALSE) : " & BOOLEAN'IMAGE (SOUS_ENSEMBLE (M, L)));
end S1;
