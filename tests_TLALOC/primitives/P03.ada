with TEXT_IO, Monitor;
procedure P03 is
	-- B07 : Monitor -- L lecteurs et E ecrivains, K passages chacun. Un ecrivain remplit un tableau en
	-- cedant la main entre deux cases ; un lecteur verifie que toutes les cases sont egales. Le GARDIEN
	-- (une tache, donc sans course sous GNAT) compte les entrees et les violations.
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	L, E, K : INTEGER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, L); ES.GET (F, E); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	declare
		M : Monitor.Kind;
		type TABLE is array (1 .. 8) of INTEGER;
		DONNEE : TABLE := (others => 0);
		task GARDIEN is
			entry LIRE_DEBUT;
			entry LIRE_FIN (DECHIREE : in BOOLEAN);
			entry ECRIRE_DEBUT;
			entry ECRIRE_FIN;
			entry BILAN (LU, ECRIT, VIOL, DECH, MAXL : out INTEGER);
		end GARDIEN;
		task body GARDIEN is
			LECTEURS, ECRIVAINS, LU, ECRIT, VIOL, DECH, MAXL : INTEGER := 0;
		begin
			loop
				select
					accept LIRE_DEBUT;
					if ECRIVAINS > 0 then
						VIOL := VIOL + 1;
					end if;
					LECTEURS := LECTEURS + 1;
					if LECTEURS > MAXL then
						MAXL := LECTEURS;
					end if;
				or
					accept LIRE_FIN (DECHIREE : in BOOLEAN) do
						if DECHIREE then
							DECH := DECH + 1;
						end if;
					end LIRE_FIN;
					LECTEURS := LECTEURS - 1;
					LU := LU + 1;
				or
					accept ECRIRE_DEBUT;
					if ECRIVAINS > 0 or LECTEURS > 0 then
						VIOL := VIOL + 1;
					end if;
					ECRIVAINS := ECRIVAINS + 1;
				or
					accept ECRIRE_FIN;
					ECRIVAINS := ECRIVAINS - 1;
					ECRIT := ECRIT + 1;
				or
					accept BILAN (LU, ECRIT, VIOL, DECH, MAXL : out INTEGER) do
						LU := GARDIEN.LU; ECRIT := GARDIEN.ECRIT; VIOL := GARDIEN.VIOL;
						DECH := GARDIEN.DECH; MAXL := GARDIEN.MAXL;
					end BILAN;
				or
					terminate;
				end select;
			end loop;
		end GARDIEN;
	begin
		declare
			task type LECTEUR;
			task type ECRIVAIN is
				entry DEPART (RANG : in INTEGER);
			end ECRIVAIN;
			LS : array (1 .. L) of LECTEUR;
			EC : array (1 .. E) of ECRIVAIN;
			task body LECTEUR is
				COPIE : TABLE;
			begin
				for I in 1 .. K loop
					Monitor.Start_Reading (M);
					GARDIEN.LIRE_DEBUT;
					for J in COPIE'RANGE loop
						COPIE (J) := DONNEE (J);
						if J = 4 then
							delay 0.0;
						end if;
					end loop;
					GARDIEN.LIRE_FIN (COPIE /= (COPIE'RANGE => COPIE (1)));
					Monitor.Stop_Reading (M);
					delay 0.0;
				end loop;
			end LECTEUR;
			task body ECRIVAIN is
				R : INTEGER;
			begin
				accept DEPART (RANG : in INTEGER) do
					R := RANG;
				end DEPART;
				for I in 1 .. K loop
					Monitor.Start_Writing (M);
					GARDIEN.ECRIRE_DEBUT;
					for J in DONNEE'RANGE loop
						DONNEE (J) := R * 1000 + I;
						delay 0.0;
					end loop;
					GARDIEN.ECRIRE_FIN;
					Monitor.Stop_Writing (M);
					delay 0.0;
				end loop;
			end ECRIVAIN;
		begin
			for I in EC'RANGE loop
				EC (I).DEPART (I);
			end loop;
		end;
		declare
			LU, ECRIT, VIOL, DECH, MAXL : INTEGER;
		begin
			GARDIEN.BILAN (LU, ECRIT, VIOL, DECH, MAXL);
			TEXT_IO.PUT_LINE ("P03 lectures justes : " & BOOLEAN'IMAGE (LU = L * K));
			TEXT_IO.PUT_LINE ("P03 ecritures justes : " & BOOLEAN'IMAGE (ECRIT = E * K));
			TEXT_IO.PUT_LINE ("P03 violations :" & INTEGER'IMAGE (VIOL));
			TEXT_IO.PUT_LINE ("P03 lectures dechirees :" & INTEGER'IMAGE (DECH));
			TEXT_IO.PUT_LINE ("P03 tableau uniforme : " & BOOLEAN'IMAGE (DONNEE = (DONNEE'RANGE => DONNEE (1))));
			TEXT_IO.PUT_LINE ("INFO P03 lecteurs simultanes au plus :" & INTEGER'IMAGE (MAXL));
		end;
	end;
	TEXT_IO.PUT_LINE ("P03 FIN");
end P03;
