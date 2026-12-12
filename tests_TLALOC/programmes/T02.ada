with TEXT_IO, Monitor;
procedure T02 is
	-- B04 : Monitor
	M : Monitor.Kind;
	ETAT : INTEGER := 0;
	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;
begin
	Monitor.Start_Reading (M);
	Monitor.Start_Reading (M);							-- deux lecteurs ensemble
	DIRE ("1 deux lectures ouvertes");
	Monitor.Stop_Reading (M);
	Monitor.Stop_Reading (M);
	DIRE ("2 lectures fermees");
	Monitor.Start_Writing (M);
	DIRE ("3 ecriture ouverte");
	declare
		task LECTEUR;
		task body LECTEUR is
		begin
			Monitor.Start_Reading (M);					-- attend la fin de l'ecriture
			ETAT := ETAT + 10;
			Monitor.Stop_Reading (M);
		end LECTEUR;
	begin
		delay 0.5;
		DIRE ("4 lecteur en attente, etat" & INTEGER'IMAGE (ETAT));
		ETAT := ETAT + 1;
		Monitor.Stop_Writing (M);
	end;
	DIRE ("5 lecteur fini, etat" & INTEGER'IMAGE (ETAT));
	Monitor.Start_Reading (M);
	declare
		task REDACTEUR;
		task body REDACTEUR is
		begin
			Monitor.Start_Writing (M);					-- attend la fin de la lecture
			ETAT := ETAT + 100;
			Monitor.Stop_Writing (M);
		end REDACTEUR;
	begin
		delay 0.5;
		DIRE ("6 redacteur en attente, etat" & INTEGER'IMAGE (ETAT));
		Monitor.Stop_Reading (M);
	end;
	DIRE ("7 redacteur fini, etat" & INTEGER'IMAGE (ETAT));
	declare
		task type REDACTEUR;
		EQUIPE : array (1 .. 3) of REDACTEUR;
		task body REDACTEUR is
			LOCAL : INTEGER;
		begin
			for K in 1 .. 30 loop
				Monitor.Start_Writing (M);
				LOCAL := ETAT;
				delay 0.0;
				ETAT := LOCAL + 1;
				Monitor.Stop_Writing (M);
				Monitor.Start_Reading (M);
				Monitor.Stop_Reading (M);
			end loop;
		end REDACTEUR;
	begin
		null;
	end;
	DIRE ("8 trois redacteurs, etat" & INTEGER'IMAGE (ETAT));
	DIRE ("T02 FIN");
end T02;
