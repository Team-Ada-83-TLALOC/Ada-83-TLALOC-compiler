with TEXT_IO, Queue_Priority_Nonbalking_Concurrent_Bounded_Managed_Noniterator;
procedure X327 is
	-- B06 : Queue_Priority_Nonbalking_Concurrent_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Queue_Priority_Nonbalking_Concurrent_Bounded_Managed_Noniterator (
		Item => INTEGER,
		Priority => INTEGER,
		Priority_Of => IDENTITE,
		"<=" => "<=");
	A, B, D : I.Queue (5);
	P : I.Queue (1);
	X : INTEGER := 0;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is
	begin
		return (X / 2 ** (N - 1)) mod 2 = 1;
	end BIT;
	function HACHER (X : in INTEGER) return POSITIVE is
	begin
		return X mod 3 + 1;
	end HACHER;
	function IDENTITE (X : in INTEGER) return INTEGER is
	begin
		return X;
	end IDENTITE;
	procedure PREPARER (PLEIN : in BOOLEAN) is
	begin
		I.Clear (A);
		if PLEIN then
			for K in 1 .. 5 loop
				I.Add (K, A);
			end loop;
		end if;
		I.Copy (A, B);
	end PREPARER;
	procedure ETAT (QUOI : in STRING) is
	begin
		TEXT_IO.PUT_LINE (QUOI & " ; apres : etendue" & INTEGER'IMAGE (I.Length_Of (A)) & ", egal a la copie " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	PREPARER (FALSE);
	begin
		I.Pop (A);
		ETAT (" 1 vide  I.Pop (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  I.Pop (A) : OVERFLOW");
		when I.Underflow => ETAT (" 1 vide  I.Pop (A) : UNDERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  I.Pop (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  I.Pop (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		X := I.Front_Of (A);
		ETAT (" 2 vide  X := I.Front_Of (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 vide  X := I.Front_Of (A) : OVERFLOW");
		when I.Underflow => ETAT (" 2 vide  X := I.Front_Of (A) : UNDERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 vide  X := I.Front_Of (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 vide  X := I.Front_Of (A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Add (6, A);
		ETAT (" 3 plein I.Add (6, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 plein I.Add (6, A) : OVERFLOW");
		when I.Underflow => ETAT (" 3 plein I.Add (6, A) : UNDERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 plein I.Add (6, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 plein I.Add (6, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT (" 4 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 plein I.Copy (A, P) : OVERFLOW");
		when I.Underflow => ETAT (" 4 plein I.Copy (A, P) : UNDERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X327 FIN");
end X327;
