with TEXT_IO, Map_Simple_Noncached_Sequential_Bounded_Managed_Noniterator;
procedure X229 is
	-- B06 : Map_Simple_Noncached_Sequential_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Map_Simple_Noncached_Sequential_Bounded_Managed_Noniterator (
		Domain => INTEGER,
		Ranges => INTEGER,
		Hash_Of => HACHER);
	A, B, D : I.Map (5);
	P : I.Map (1);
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
				I.Bind (K, 10 * K, A);
			end loop;
		end if;
		I.Copy (A, B);
	end PREPARER;
	procedure ETAT (QUOI : in STRING) is
	begin
		TEXT_IO.PUT_LINE (QUOI & " ; apres : etendue" & INTEGER'IMAGE (I.Extent_Of (A)) & ", egal a la copie " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	PREPARER (FALSE);
	begin
		I.Unbind (1, A);
		ETAT (" 1 vide  I.Unbind (1, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  I.Unbind (1, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 1 vide  I.Unbind (1, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 1 vide  I.Unbind (1, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  I.Unbind (1, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  I.Unbind (1, A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		X := I.Range_Of (1, A);
		ETAT (" 2 vide  X := I.Range_Of (1, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 vide  X := I.Range_Of (1, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 2 vide  X := I.Range_Of (1, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 2 vide  X := I.Range_Of (1, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 vide  X := I.Range_Of (1, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 vide  X := I.Range_Of (1, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Unbind (9, A);
		ETAT (" 3 plein I.Unbind (9, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 plein I.Unbind (9, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 3 plein I.Unbind (9, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 3 plein I.Unbind (9, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 plein I.Unbind (9, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 plein I.Unbind (9, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		X := I.Range_Of (9, A);
		ETAT (" 4 plein X := I.Range_Of (9, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 plein X := I.Range_Of (9, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 4 plein X := I.Range_Of (9, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 4 plein X := I.Range_Of (9, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 plein X := I.Range_Of (9, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 plein X := I.Range_Of (9, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Bind (3, 7, A);
		ETAT (" 5 plein I.Bind (3, 7, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 plein I.Bind (3, 7, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 5 plein I.Bind (3, 7, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 5 plein I.Bind (3, 7, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 plein I.Bind (3, 7, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 plein I.Bind (3, 7, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Bind (6, 60, A);
		ETAT (" 6 plein I.Bind (6, 60, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 plein I.Bind (6, 60, A) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 6 plein I.Bind (6, 60, A) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 6 plein I.Bind (6, 60, A) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 plein I.Bind (6, 60, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 plein I.Bind (6, 60, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT (" 7 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 plein I.Copy (A, P) : OVERFLOW");
		when I.Domain_Is_Not_Bound => ETAT (" 7 plein I.Copy (A, P) : DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => ETAT (" 7 plein I.Copy (A, P) : MULTIPLE_BINDING");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X229 FIN");
end X229;
