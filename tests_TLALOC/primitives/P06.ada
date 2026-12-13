with TEXT_IO, Monitor;
procedure P06 is
	-- B07 : interblocage etudie -- un lecteur demande a ecrire sans avoir rendu sa lecture : l'ecrivain
	-- attend, dans le rendez-vous, un Stop_Reading que lui seul pourrait faire. Attendu : blocage.
	M : Monitor.Kind;
begin
	Monitor.Start_Reading (M);
	TEXT_IO.PUT_LINE ("P06 lecture commencee");
	Monitor.Start_Writing (M);
	TEXT_IO.PUT_LINE ("P06 ecriture commencee : NE DOIT PAS ETRE ECRIT");
end P06;
