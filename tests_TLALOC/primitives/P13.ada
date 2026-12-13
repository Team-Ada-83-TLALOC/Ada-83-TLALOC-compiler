with TEXT_IO, Semaphore;
procedure P13 is
	-- B07 : famine etudiee -- N taches reprennent le semaphore en boucle sitot rendu ; une derniere le demande
	-- une seule fois. Les autres s'arretent quand elle l'a eu, ou au plafond.
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, K : INTEGER;
	S : Semaphore.Kind;
	PLAFOND : constant := 100_000;
	EU : BOOLEAN := FALSE;
	pragma SHARED (EU);
	AU_PLAFOND : INTEGER := 0;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	declare
		task type GOURMAND;
		task TIMIDE;
		GS : array (1 .. N) of GOURMAND;
		task body GOURMAND is
			X : INTEGER := 0;
		begin
			loop
				Semaphore.Seize (S);
				X := X + 1;
				Semaphore.Release (S);
				exit when EU;
				if X = PLAFOND then
					AU_PLAFOND := AU_PLAFOND + 1;
					exit;
				end if;
			end loop;
		end GOURMAND;
		task body TIMIDE is
		begin
			for X in 1 .. K loop
				delay 0.0;
			end loop;
			Semaphore.Seize (S);
			EU := TRUE;
			Semaphore.Release (S);
		end TIMIDE;
	begin
		null;
	end;
	TEXT_IO.PUT_LINE ("P13 semaphore obtenu : " & BOOLEAN'IMAGE (EU) & " ; gourmands au plafond" & INTEGER'IMAGE (AU_PLAFOND));
	TEXT_IO.PUT_LINE ("P13 FIN");
end P13;
