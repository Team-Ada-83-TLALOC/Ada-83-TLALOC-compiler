with TEXT_IO, Storage_Manager_Concurrent;
procedure Q04 is
	-- B07 : Storage_Manager_Concurrent -- N clients prennent chacun M cellules, les marquent, cedent la main,
	-- verifient leur marque, puis rendent la chaine ; T tours. Bilan : aucune cellule donnee a deux clients.
	type CELLULE;
	type LIEN is access CELLULE;
	type CELLULE is
		record
			PROPRIO : INTEGER := 0;
			SUIVANT : LIEN;
		end record;
	type COMPTES is array (1 .. 16) of INTEGER;
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M, T : INTEGER := 0;
	LIBERES : INTEGER := 0;								-- modifie par le seul Manager
	CONFLITS, AUTRES : COMPTES := (others => 0);
	procedure VIDER (X : in out CELLULE) is
	begin
		X.PROPRIO := -1;
		LIBERES := LIBERES + 1;
	end VIDER;
	procedure LIER (X : in out CELLULE; P : in LIEN) is
	begin
		X.SUIVANT := P;
	end LIER;
	function SUIVANT_DE (X : in CELLULE) return LIEN is
	begin
		return X.SUIVANT;
	end SUIVANT_DE;
	package MAGASIN is new Storage_Manager_Concurrent (CELLULE, LIEN, VIDER, LIER, SUIVANT_DE);
	function SOMME (X : in COMPTES) return INTEGER is
		S : INTEGER := 0;
	begin
		for Q in X'RANGE loop
			S := S + X (Q);
		end loop;
		return S;
	end SOMME;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M); ES.GET (F, T);
	TEXT_IO.CLOSE (F);
	declare
		task type CLIENT is
			entry DEPART (RANG : in INTEGER);
		end CLIENT;
		CL : array (1 .. N) of CLIENT;
		task body CLIENT is
			RG : INTEGER;
			TETE, Q : LIEN;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			for TOUR in 1 .. T loop
				TETE := null;
				for J in 1 .. M loop
					Q := MAGASIN.New_Item;
					if Q.PROPRIO > 0 then
						CONFLITS (RG) := CONFLITS (RG) + 1;
					end if;
					Q.PROPRIO := RG;
					Q.SUIVANT := TETE;
					TETE := Q;
					if J mod 3 = 0 then
						delay 0.0;
					end if;
				end loop;
				delay 0.0;
				Q := TETE;
				while Q /= null loop
					if Q.PROPRIO /= RG then
						CONFLITS (RG) := CONFLITS (RG) + 1;
					end if;
					Q := Q.SUIVANT;
				end loop;
				MAGASIN.Free (TETE);
			end loop;
		exception
			when others =>
				AUTRES (RG) := AUTRES (RG) + 1;
		end CLIENT;
	begin
		for X in CL'RANGE loop
			CL (X).DEPART (X);
		end loop;
	end;
	TEXT_IO.PUT_LINE ("Q04 conflits" & INTEGER'IMAGE (SOMME (CONFLITS)) & " ; autres" & INTEGER'IMAGE (SOMME (AUTRES)));
	TEXT_IO.PUT_LINE ("Q04 liberations justes : " & BOOLEAN'IMAGE (LIBERES = N * M * T));
	TEXT_IO.PUT_LINE ("Q04 FIN");
end Q04;
