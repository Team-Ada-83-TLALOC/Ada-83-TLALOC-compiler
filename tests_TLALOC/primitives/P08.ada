with TEXT_IO, Stack_Concurrent_Bounded_Managed_Noniterator;
procedure P08 is
	-- B07 : interblocage etudie -- Copy (A, B) et Copy (B, A) dans deux taches. Copy prend le verrou de la
	-- source puis celui de la destination : ordre de prise contraire dans les deux taches. Le blocage depend
	-- de l'ordonnancement ; on le cherche sur K essais.
	package I is new Stack_Concurrent_Bounded_Managed_Noniterator (Item => INTEGER);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, K : INTEGER;
	A, B : I.Stack (20);
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, K);
	TEXT_IO.CLOSE (F);
	for X in 1 .. 10 loop
		I.Push (X, A); I.Push (100 + X, B);
	end loop;
	declare
		task UN;
		task DEUX;
		task body UN is
		begin
			for X in 1 .. K loop
				I.Copy (A, B);
			end loop;
		end UN;
		task body DEUX is
		begin
			for X in 1 .. K loop
				I.Copy (B, A);
			end loop;
		end DEUX;
	begin
		null;
	end;
	TEXT_IO.PUT_LINE ("P08 copies croisees terminees : " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	TEXT_IO.PUT_LINE ("P08 FIN");
end P08;
