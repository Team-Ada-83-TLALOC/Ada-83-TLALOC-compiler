with TEXT_IO, Semaphore;
procedure P05 is
	-- B07 : interblocage etudie -- deux Seize de suite par la meme tache (le semaphore n'est pas
	-- reentrant). Attendu : blocage.
	S : Semaphore.Kind;
begin
	Semaphore.Seize (S);
	TEXT_IO.PUT_LINE ("P05 premier Seize");
	Semaphore.Seize (S);
	TEXT_IO.PUT_LINE ("P05 second Seize : NE DOIT PAS ETRE ECRIT");
end P05;
