with TEXT_IO;
procedure R2 is
	type ETAT is (VIDE, EFFACE, PRIS);
	type NOEUD is
		record
			E : ETAT := VIDE;
			V : INTEGER;
		end record;
	type NOEUDS is array (POSITIVE range <>) of NOEUD;
	type TABLE (N : POSITIVE) is
		record
			ELEMS  : NOEUDS (1 .. N);
			COMPTE : NATURAL := 0;
		end record;
	type NOEUD7 is
		record
			E : INTEGER := 7;
		end record;
	type NOEUDS7 is array (POSITIVE range <>) of NOEUD7;
	type TABLE7 (N : POSITIVE) is
		record
			ELEMS : NOEUDS7 (1 .. N);
		end record;

	procedure SALIR (N : in POSITIVE) is						-- laisse la pile pleine de 2 et de 9
		T : TABLE (N);
		U : TABLE7 (N);
		W : NOEUDS (1 .. N);
	begin
		for I in 1 .. N loop
			T.ELEMS (I) := (PRIS, 9);
			U.ELEMS (I).E := 9;
			W (I) := (PRIS, 9);
		end loop;
		T.COMPTE := 5;
	end SALIR;

	procedure VOIR (NOM : in STRING; N : in POSITIVE) is
		T : TABLE (N);								-- discriminant non statique
		U : TABLE7 (N);
		W : NOEUDS (1 .. N);							-- tableau a bornes non statiques
		F : TABLE (8);								-- discriminant statique
		PRIS_T, SEPT_U, PRIS_W, PRIS_F : INTEGER := 0;
	begin
		for I in 1 .. N loop
			if T.ELEMS (I).E /= VIDE then PRIS_T := PRIS_T + 1; end if;
			if U.ELEMS (I).E = 7 then SEPT_U := SEPT_U + 1; end if;
			if W (I).E /= VIDE then PRIS_W := PRIS_W + 1; end if;
		end loop;
		for I in 1 .. 8 loop
			if F.ELEMS (I).E /= VIDE then PRIS_F := PRIS_F + 1; end if;
		end loop;
		TEXT_IO.PUT_LINE (NOM & " : T non vides" & INTEGER'IMAGE (PRIS_T) & ", T.COMPTE" & INTEGER'IMAGE (T.COMPTE) & ", U a 7"
			& INTEGER'IMAGE (SEPT_U) & " sur" & INTEGER'IMAGE (N) & ", W non vides" & INTEGER'IMAGE (PRIS_W) & ", F non vides" & INTEGER'IMAGE (PRIS_F));
	end VOIR;
begin
	VOIR ("pile neuve", 8);
	SALIR (8);
	VOIR ("pile salie", 8);
	SALIR (20);
	VOIR ("pile salie", 5);
end R2;
