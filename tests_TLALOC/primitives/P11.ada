with TEXT_IO, Stack_Guarded_Bounded_Managed_Noniterator;
procedure P11 is
	-- B07 : TEMOIN Guarded SANS Seize -- deux consommateurs lisent le sommet, cedent la main, puis retirent,
	-- sans prendre le verrou : l'essai doit voir une somme consommee fausse.
	package I is new Stack_Guarded_Bounded_Managed_Noniterator (Item => INTEGER);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, K : INTEGER;
	A : I.Stack (200);
	SOM : array (1 .. 2) of INTEGER := (0, 0);
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	for X in 1 .. K loop
		I.Push (X, A);
	end loop;
	declare
		task type CONSOMMATEUR is
			entry DEPART (RANG : in INTEGER);
		end CONSOMMATEUR;
		CS : array (1 .. 2) of CONSOMMATEUR;
		task body CONSOMMATEUR is
			RG, V : INTEGER;
		begin
			accept DEPART (RANG : in INTEGER) do
				RG := RANG;
			end DEPART;
			loop
				exit when I.Is_Empty (A);
				V := I.Top_Of (A);
				delay 0.0;
				I.Pop (A);
				SOM (RG) := SOM (RG) + V;
				delay 0.0;
			end loop;
		exception
			when others => null;
		end CONSOMMATEUR;
	begin
		for X in CS'RANGE loop
			CS (X).DEPART (X);
		end loop;
	end;
	TEXT_IO.PUT_LINE ("P11 somme consommee fausse : " & BOOLEAN'IMAGE (SOM (1) + SOM (2) /= K * (K + 1) / 2));
	TEXT_IO.PUT_LINE ("P11 FIN");
end P11;
