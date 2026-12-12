with TEXT_IO, Semaphore;
procedure T01 is
	-- B04 : Semaphore
	S, S2 : Semaphore.Kind;
	COMPTE : INTEGER := 0;
	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;
begin
	Semaphore.Seize (S);
	DIRE ("1 pris");
	Semaphore.Release (S);
	DIRE ("2 rendu");
	Semaphore.Seize (S);
	Semaphore.Seize (S2);
	DIRE ("3 deux semaphores pris");
	declare
		task CLIENT;
		task body CLIENT is
		begin
			Semaphore.Seize (S);						-- attend que le programme principal rende S
			COMPTE := COMPTE + 10;
			Semaphore.Release (S);
		end CLIENT;
	begin
		delay 0.5;
		DIRE ("4 client en attente, compte" & INTEGER'IMAGE (COMPTE));
		COMPTE := COMPTE + 1;
		Semaphore.Release (S);
	end;										-- attend la fin du client
	DIRE ("5 client fini, compte" & INTEGER'IMAGE (COMPTE));
	Semaphore.Seize (S);
	DIRE ("6 repris");
	Semaphore.Release (S);
	Semaphore.Release (S2);
	declare
		task type OUVRIER;
		EQUIPE : array (1 .. 4) of OUVRIER;
		task body OUVRIER is
			LOCAL : INTEGER;
		begin
			for K in 1 .. 50 loop						-- section critique : lire, ceder, ecrire
				Semaphore.Seize (S);
				LOCAL := COMPTE;
				delay 0.0;
				COMPTE := LOCAL + 1;
				Semaphore.Release (S);
			end loop;
		end OUVRIER;
	begin
		null;
	end;
	DIRE ("7 quatre ouvriers, compte" & INTEGER'IMAGE (COMPTE));
	DIRE ("T01 FIN");
end T01;
