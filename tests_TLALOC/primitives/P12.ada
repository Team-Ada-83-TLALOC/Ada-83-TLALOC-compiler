with TEXT_IO, Monitor;
procedure P12 is
	-- B07 : famine etudiee -- L lecteurs lisent sans arret sous Monitor ; un ecrivain demande la main. Les
	-- lecteurs s'arretent quand l'ecrivain a fini, ou au plafond. Plafond atteint : l'ecrivain est affame.
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	L, K : INTEGER;
	M : Monitor.Kind;
	PLAFOND : constant := 100_000;
	ECRIT : BOOLEAN := FALSE;
	pragma SHARED (ECRIT);
	AU_PLAFOND : INTEGER := 0;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, L); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	declare
		task type LECTEUR;
		task ECRIVAIN;
		LS : array (1 .. L) of LECTEUR;
		task body LECTEUR is
			N : INTEGER := 0;
		begin
			loop
				Monitor.Start_Reading (M);
				delay 0.0;
				Monitor.Stop_Reading (M);
				N := N + 1;
				exit when ECRIT;
				if N = PLAFOND then
					AU_PLAFOND := AU_PLAFOND + 1;
					exit;
				end if;
			end loop;
		end LECTEUR;
		task body ECRIVAIN is
		begin
			for X in 1 .. K loop
				delay 0.0;
				Monitor.Start_Writing (M);
				Monitor.Stop_Writing (M);
			end loop;
			ECRIT := TRUE;
		end ECRIVAIN;
	begin
		null;
	end;
	TEXT_IO.PUT_LINE ("P12 ecrivain servi : " & BOOLEAN'IMAGE (ECRIT) & " ; lecteurs au plafond" & INTEGER'IMAGE (AU_PLAFOND));
	TEXT_IO.PUT_LINE ("P12 FIN");
end P12;
