with TEXT_IO, Pipe_Bounded_Managed;
procedure Q01 is
	-- B07 : Pipe_Bounded_Managed -- P producteurs, C consommateurs, K valeurs par producteur ; Read et Write temporises,
	-- reprise sur Overflow. Bilan : nombre, somme, ordre par producteur vu de chaque consommateur.
	package TUBE is new Pipe_Bounded_Managed (Item => INTEGER, The_Size => 4);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	type COMPTES is array (1 .. 16) of INTEGER;
	F : TEXT_IO.FILE_TYPE;
	P, C, K, ATTENDU : INTEGER := 0;
	T : TUBE.Pipe;
	LUS, SOMMES, DEBORDS, DELAIS, DESORDRES, AUTRES : COMPTES := (others => 0);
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
	ES.GET (F, P); ES.GET (F, C); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	for X in 1 .. P loop
		for J in 1 .. K loop
			ATTENDU := ATTENDU + X * 1000 + J;
		end loop;
	end loop;
	declare
		task type PRODUCTEUR is
			entry DEPART (RANG : in INTEGER);
		end PRODUCTEUR;
		task type CONSOMMATEUR is
			entry DEPART (RANG, QUOTA : in INTEGER);
		end CONSOMMATEUR;
		PS : array (1 .. P) of PRODUCTEUR;
		CS : array (1 .. C) of CONSOMMATEUR;
		task body PRODUCTEUR is
			RG : INTEGER;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			for J in 1 .. K loop
				loop
					begin
						TUBE.Write (RG * 1000 + J, T, 5.0);
						exit;
					exception
						when TUBE.Overflow =>
							DEBORDS (RG) := DEBORDS (RG) + 1;
							delay 0.001;
						when TUBE.Timeout =>
							DELAIS (RG) := DELAIS (RG) + 1;
							exit;
						when others =>
							AUTRES (RG) := AUTRES (RG) + 1;
							exit;
					end;
				end loop;
			end loop;
		end PRODUCTEUR;
		task body CONSOMMATEUR is
			RG, Q, V : INTEGER;
			DERNIER : COMPTES := (others => 0);
		begin
			accept DEPART (RANG, QUOTA : in INTEGER) do
				RG := RANG; Q := QUOTA;
			end DEPART;
			for J in 1 .. Q loop
				begin
					TUBE.Read (V, T, 5.0);
					LUS (RG) := LUS (RG) + 1;
					SOMMES (RG) := SOMMES (RG) + V;
					if V mod 1000 <= DERNIER (V / 1000) then
						DESORDRES (RG) := DESORDRES (RG) + 1;
					end if;
					DERNIER (V / 1000) := V mod 1000;
				exception
					when TUBE.Timeout =>
						DELAIS (8 + RG) := DELAIS (8 + RG) + 1;
					when others =>
						AUTRES (8 + RG) := AUTRES (8 + RG) + 1;
				end;
			end loop;
		end CONSOMMATEUR;
	begin
		for X in PS'RANGE loop
			PS (X).DEPART (X);
		end loop;
		for X in CS'RANGE loop
			if X < C then
				CS (X).DEPART (X, P * K / C);
			else
				CS (X).DEPART (X, P * K - (C - 1) * (P * K / C));
			end if;
		end loop;
	end;
	TEXT_IO.PUT_LINE ("Q01 lectures justes : " & BOOLEAN'IMAGE (SOMME (LUS) = P * K) & " ; somme juste : "
		& BOOLEAN'IMAGE (SOMME (SOMMES) = ATTENDU));
	TEXT_IO.PUT_LINE ("Q01 desordres" & INTEGER'IMAGE (SOMME (DESORDRES)) & " ; delais" & INTEGER'IMAGE (SOMME (DELAIS))
		& " ; autres" & INTEGER'IMAGE (SOMME (AUTRES)) & " ; longueur finale" & INTEGER'IMAGE (TUBE.Extent_Of (T)));
	TEXT_IO.PUT_LINE ("INFO Q01 debordements" & INTEGER'IMAGE (SOMME (DEBORDS)));
	TEXT_IO.PUT_LINE ("Q01 FIN");
end Q01;
