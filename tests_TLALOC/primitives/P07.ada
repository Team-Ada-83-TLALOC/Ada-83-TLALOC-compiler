with TEXT_IO, Semaphore, Monitor;
procedure P07 is
	-- B07 : terminaison -- des semaphores et des moniteurs dans un tableau, dans un bloc repete, utilises
	-- puis abandonnes : leurs taches doivent finir par l'alternative terminate a chaque sortie de bloc.
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, K : INTEGER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	for TOUR in 1 .. K loop
		declare
			SS : array (1 .. N) of Semaphore.Kind;
			MM : array (1 .. N) of Monitor.Kind;
		begin
			for I in 1 .. N loop
				Semaphore.Seize (SS (I));
				Monitor.Start_Reading (MM (I));
				Monitor.Start_Reading (MM (I));
				Semaphore.Release (SS (I));
				Monitor.Stop_Reading (MM (I));
				Monitor.Stop_Reading (MM (I));
				Monitor.Start_Writing (MM (I));
				Monitor.Stop_Writing (MM (I));
			end loop;
		end;
	end loop;
	TEXT_IO.PUT_LINE ("P07 blocs termines :" & INTEGER'IMAGE (K));
	TEXT_IO.PUT_LINE ("P07 FIN");
end P07;
