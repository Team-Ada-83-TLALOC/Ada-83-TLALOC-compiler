with TEXT_IO, Pipe_Bounded_Managed;
procedure T03 is
	-- B04 : Pipe_Bounded_Managed
	package TUBE is new Pipe_Bounded_Managed (Item => INTEGER, The_Size => 4);
	P : TUBE.Pipe;
	X : INTEGER := 0;
	SOMME : INTEGER := 0;
	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;

	procedure ECRIRE (PAS : in INTEGER; V : in INTEGER) is
	begin
		TUBE.Write (V, P, 0.5);
		DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	exception
		when TUBE.Overflow => DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & " exception OVERFLOW");
		when TUBE.Timeout => DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & " exception TIMEOUT");
		when others => DIRE (INTEGER'IMAGE (PAS) & " Write exception AUTRE");
	end ECRIRE;

	procedure LIRE (PAS : in INTEGER) is
	begin
		X := -1;
		TUBE.Read (X, P, 0.5);
		DIRE (INTEGER'IMAGE (PAS) & " Read" & INTEGER'IMAGE (X) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	exception
		when TUBE.Overflow => DIRE (INTEGER'IMAGE (PAS) & " Read exception OVERFLOW");
		when TUBE.Timeout => DIRE (INTEGER'IMAGE (PAS) & " Read exception TIMEOUT, longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
		when others => DIRE (INTEGER'IMAGE (PAS) & " Read exception AUTRE");
	end LIRE;
begin
	DIRE (" 1 longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	LIRE (2);									-- tube vide : delai
	ECRIRE (3, 10);
	ECRIRE (4, 20);
	LIRE (5);
	ECRIRE (6, 30);
	ECRIRE (7, 40);
	ECRIRE (8, 50);
	ECRIRE (9, 60);									-- la forme bornee (4) deborde ici
	ECRIRE (10, 70);
	for K in 11 .. 17 loop
		LIRE (K);
	end loop;
	declare										-- un producteur, le programme principal consomme
		task PRODUCTEUR;
		task body PRODUCTEUR is
		begin
			for K in 1 .. 20 loop
				loop
					begin
						TUBE.Write (K, P, 5.0);
						exit;
					exception
						when TUBE.Overflow => delay 0.01;
					end;
				end loop;
			end loop;
		end PRODUCTEUR;
	begin
		for K in 1 .. 20 loop
			TUBE.Read (X, P, 5.0);
			SOMME := SOMME * 2 + X;						-- sensible a l'ordre
		end loop;
	end;
	DIRE (" 18 vingt valeurs en ordre, somme" & INTEGER'IMAGE (SOMME) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	DIRE ("T03 FIN");
end T03;
