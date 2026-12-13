with TEXT_IO, Semaphore;
procedure P04 is
	-- B07 : interblocage etudie -- Release sans Seize : la garde de Release est fermee, l'appelant attend
	-- pour toujours. Attendu : blocage (TLALOC l'annonce, GNAT reste bloque).
	S : Semaphore.Kind;
begin
	TEXT_IO.PUT_LINE ("P04 avant Release");
	Semaphore.Release (S);
	TEXT_IO.PUT_LINE ("P04 apres Release : NE DOIT PAS ETRE ECRIT");
end P04;
