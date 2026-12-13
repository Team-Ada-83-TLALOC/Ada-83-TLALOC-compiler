with TEXT_IO, Map_Simple_Noncached_Guarded_Unbounded_Unmanaged_Noniterator;
procedure X221 is
	-- B07 : Map_Simple_Noncached_Guarded_Unbounded_Unmanaged_Noniterator -- forme guarded
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	type COMPTES is array (1 .. 16) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Map_Simple_Noncached_Guarded_Unbounded_Unmanaged_Noniterator (
		Domain => INTEGER,
		Ranges => INTEGER,
		Number_Of_Buckets => 3,
		Hash_Of => HACHER);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	A, B : I.Map;
	F : TEXT_IO.FILE_TYPE;
	P, C, R, K, TOTAL, SOMME_ATTENDUE, N1, S1, E1, V, RG, J : INTEGER := 0;
	DISCRET : constant BOOLEAN := FALSE;
	ORDRE : BOOLEAN := TRUE;
	VU : array (1 .. 16) of BOOLEAN := (others => FALSE);
	DERNIER : COMPTES := (others => 0);
	HORS, AUTRES, OK, ECHECS, SOM : COMPTES := (others => 0);
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is
	begin
		return (X / 2 ** (N - 1)) mod 2 = 1;
	end BIT;
	function HACHER (X : in INTEGER) return POSITIVE is
	begin
		return X mod 3 + 1;
	end HACHER;
	function IDENTITE (X : in INTEGER) return INTEGER is
	begin
		return X;
	end IDENTITE;
	function NOMBRE (RANG : in INTEGER) return INTEGER is
	begin
		if DISCRET then
			return (10 - RANG) / P + 1;
		else
			return K;
		end if;
	end NOMBRE;
	function VALEUR (RANG, INDICE : in INTEGER) return INTEGER is
	begin
		if DISCRET then
			return (INDICE - 1) * P + RANG - 1;
		else
			return RANG * 1000 + INDICE;
		end if;
	end VALEUR;
	function SOMME (X : in COMPTES) return INTEGER is
		T : INTEGER := 0;
	begin
		for Q in X'RANGE loop
			T := T + X (Q);
		end loop;
		return T;
	end SOMME;
	procedure NOTER_ORDRE (V : in INTEGER) is						-- ordre des valeurs d'un meme producteur
		RG, J : INTEGER;
		CROISSANT : BOOLEAN;
	begin
		if DISCRET then
			RG := V mod P + 1; J := V / P + 1;
		else
			RG := V / 1000; J := V mod 1000;
		end if;
		CROISSANT := TRUE;
		if VU (RG) and then ((CROISSANT and J <= DERNIER (RG)) or (not CROISSANT and J >= DERNIER (RG))) then
			ORDRE := FALSE;
		end if;
		VU (RG) := TRUE; DERNIER (RG) := J;
	end NOTER_ORDRE;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, P); ES.GET (F, C); ES.GET (F, R); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	for X in 1 .. P loop
		for Y in 1 .. NOMBRE (X) loop
			TOTAL := TOTAL + 1;
			SOMME_ATTENDUE := SOMME_ATTENDUE + VALEUR (X, Y);
		end loop;
	end loop;
	declare									-- phase 1 : insertions et lectures concurrentes
		task type PRODUCTEUR is
			entry DEPART (RANG : in INTEGER);
		end PRODUCTEUR;
		task type LECTEUR is
			entry DEPART (RANG : in INTEGER);
		end LECTEUR;
		PS : array (1 .. P) of PRODUCTEUR;
		LS : array (1 .. R) of LECTEUR;
		task body PRODUCTEUR is
			RG : INTEGER;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			for J in 1 .. NOMBRE (RG) loop
				begin
					I.Seize (A);
					I.Bind (VALEUR (RG, J), 3 * VALEUR (RG, J), A);
					delay 0.0;
					I.Release (A);
				exception
					when others =>
						AUTRES (RG) := AUTRES (RG) + 1;
				end;
				delay 0.0;
			end loop;
		end PRODUCTEUR;
		task body LECTEUR is
			RG, E, AVANT : INTEGER := 0;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			for J in 1 .. 2 * K loop
				begin
					I.Seize (A);
					E := I.Extent_Of (A);
					I.Release (A);
				exception
					when others =>
						AUTRES (8 + RG) := AUTRES (8 + RG) + 1;
				end;
				if E < AVANT or E > TOTAL then
					HORS (RG) := HORS (RG) + 1;
				end if;
				AVANT := E;
				delay 0.0;
			end loop;
		end LECTEUR;
	begin
		for X in PS'RANGE loop
			PS (X).DEPART (X);
		end loop;
		for X in LS'RANGE loop
			LS (X).DEPART (X);
		end loop;
	end;
	E1 := I.Extent_Of (A);
	for X in 1 .. P loop
		for Y in 1 .. NOMBRE (X) loop
			V := VALEUR (X, Y);
			if I.Range_Of (V, A) = 3 * V then
				N1 := N1 + 1; S1 := S1 + V;
			end if;
		end loop;
	end loop;
	TEXT_IO.PUT_LINE ("X221 phase 1 : etendue " & BOOLEAN'IMAGE (E1 = TOTAL) & " ; contenu "
		& BOOLEAN'IMAGE (N1 = TOTAL and S1 = SOMME_ATTENDUE) & " ; ordre " & "SANS_OBJET");
	TEXT_IO.PUT_LINE ("X221 phase 1 : lectures hors bornes" & INTEGER'IMAGE (SOMME (HORS)) & " ; autres exceptions" & INTEGER'IMAGE (SOMME (AUTRES)));
	AUTRES := (others => 0);
	declare									-- phase 2 : retraits concurrents
		task type CONSOMMATEUR is
			entry DEPART (RANG : in INTEGER);
		end CONSOMMATEUR;
		CS : array (1 .. C) of CONSOMMATEUR;
		task body CONSOMMATEUR is
			RG, V, XX : INTEGER := 0;
			FINI : BOOLEAN := FALSE;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			for X in 1 .. P loop
				XX := (X + RG - 2) mod P + 1;				-- chacun commence ailleurs
				for J in 1 .. NOMBRE (XX) loop
					V := VALEUR (XX, J);
					I.Seize (A);
					begin
						if I.Is_Bound (V, A) then
							delay 0.0;
							I.Unbind (V, A);
							OK (RG) := OK (RG) + 1; SOM (RG) := SOM (RG) + V;
						end if;
					exception
						when others =>
							AUTRES (RG) := AUTRES (RG) + 1;
					end;
					I.Release (A);
					if J mod 2 = 0 then
						delay 0.0;
					end if;
				end loop;
			end loop;
		end CONSOMMATEUR;
	begin
		for X in CS'RANGE loop
			CS (X).DEPART (X);
		end loop;
	end;
	TEXT_IO.PUT_LINE ("X221 phase 2 : retraits " & BOOLEAN'IMAGE (SOMME (OK) = TOTAL) & " ; echecs " & "SANS_OBJET"
		& " ; somme " & BOOLEAN'IMAGE (SOMME (SOM) = SOMME_ATTENDUE));
	TEXT_IO.PUT_LINE ("X221 phase 2 : vide " & BOOLEAN'IMAGE (I.Is_Empty (A)) & " ; autres exceptions" & INTEGER'IMAGE (SOMME (AUTRES)));
	TEXT_IO.PUT_LINE ("INFO X221 retraits par consommateur :" & INTEGER'IMAGE (OK (1)) & INTEGER'IMAGE (OK (2)));
	TEXT_IO.PUT_LINE ("X221 FIN");
end X221;
