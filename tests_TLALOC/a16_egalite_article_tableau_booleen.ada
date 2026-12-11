with TEXT_IO;
procedure E1 is
	subtype PETIT is INTEGER range 0 .. 9;
	type BITS is array (PETIT) of BOOLEAN;
	type SET is
		record
			B : BITS := BITS'(others => FALSE);
		end record;
	L, M, I : SET;
	X, Y, Z : BITS := (others => FALSE);
	procedure DIRE (NOM : STRING; V : BOOLEAN) is
	begin
		TEXT_IO.PUT_LINE (NOM & " " & BOOLEAN'IMAGE (V));
	end DIRE;
	function ET (G, D : SET) return SET is
	begin
		return SET'(B => G.B and D.B);
	end ET;
	function EGAL (G, D : SET) return BOOLEAN is
	begin
		return G = D;
	end EGAL;
	function SOUS (G, D : SET) return BOOLEAN is
		T : SET := SET'(B => G.B and D.B);
	begin
		return G = T;
	end SOUS;
	function SOUS2 (G, D : SET) return BOOLEAN is
		T : SET;
	begin
		T.B := G.B and D.B;
		return G = T;
	end SOUS2;
begin
	L.B (2) := TRUE;  M.B (2) := TRUE;  M.B (3) := TRUE;
	X (2) := TRUE;  Y (2) := TRUE;  Y (3) := TRUE;
	Z := X and Y;				DIRE ("1 tableaux : (Y and X) = Y (FALSE)", Z = Y);
	DIRE ("2 articles M = L (FALSE)", M = L);
	DIRE ("3 parametres M = L (FALSE)", EGAL (M, L));
	I.B := M.B and L.B;			DIRE ("4 I.B := M.B and L.B ; M = I (FALSE)", M = I);
	DIRE ("5 I.B (3) (FALSE)", I.B (3));
	I := ET (M, L);				DIRE ("6 fonction ET ; M = I (FALSE)", M = I);
	DIRE ("7 EGAL (M, ET (M, L)) (FALSE)", EGAL (M, ET (M, L)));
	DIRE ("8 SOUS (M, L) (FALSE)", SOUS (M, L));
	DIRE ("9 SOUS2 (M, L) (FALSE)", SOUS2 (M, L));
	DIRE ("10 SOUS (L, M) (TRUE)", SOUS (L, M));
end E1;
