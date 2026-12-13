with TEXT_IO, Semaphore;
procedure P01 is
	-- B07 : Semaphore -- exclusion mutuelle. N taches, K passages chacune ; la section critique lit le
	-- compteur, cede la main (delay 0.0), puis ecrit. Bilan independant de l'ordonnancement.
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, K : INTEGER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	declare
		S : Semaphore.Kind;
		COMPTE, DEDANS, VIOLATIONS : INTEGER := 0;
	begin
		declare
			task type OUVRIER is
				entry DEPART (RANG : in INTEGER);
			end OUVRIER;
			EQUIPE : array (1 .. N) of OUVRIER;
			task body OUVRIER is
				X, R : INTEGER;
			begin
				accept DEPART (RANG : in INTEGER) do
					R := RANG;
				end DEPART;
				for I in 1 .. K loop
					Semaphore.Seize (S);
					DEDANS := DEDANS + 1;
					if DEDANS > 1 then
						VIOLATIONS := VIOLATIONS + 1;
					end if;
					X := COMPTE;
					delay 0.0;
					COMPTE := X + R;
					DEDANS := DEDANS - 1;
					Semaphore.Release (S);
					if I mod 3 = 0 then
						delay 0.0;
					end if;
				end loop;
			end OUVRIER;
		begin
			for I in EQUIPE'RANGE loop
				EQUIPE (I).DEPART (I);
			end loop;
		end;
		TEXT_IO.PUT_LINE ("P01 compte juste : " & BOOLEAN'IMAGE (COMPTE = K * N * (N + 1) / 2));
		TEXT_IO.PUT_LINE ("P01 violations :" & INTEGER'IMAGE (VIOLATIONS));
	end;
	TEXT_IO.PUT_LINE ("P01 FIN");
end P01;
