with TEXT_IO, String_Concurrent_Bounded_Managed_Noniterator;
procedure X449 is
	-- B06 : String_Concurrent_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new String_Concurrent_Bounded_Managed_Noniterator (
		Item => INTEGER,
		Substring => SOUS,
		"<" => "<");
	A, B, D : I.String (5);
	P : I.String (1);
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
				I.Append (SOUS'(1 .. 1 => K), A);
			end loop;
		end if;
		begin
			I.Copy (A, B);
		exception
			when others => TEXT_IO.PUT_LINE ("   preparation : Copy leve une exception");
		end;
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
		X := I.Item_Of (A, 1);
		ETAT (" 1 vide  X := I.Item_Of (A, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  X := I.Item_Of (A, 1) : OVERFLOW");
		when I.Position_Error => ETAT (" 1 vide  X := I.Item_Of (A, 1) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  X := I.Item_Of (A, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  X := I.Item_Of (A, 1) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Delete (A, 1, 1);
		ETAT (" 2 vide  I.Delete (A, 1, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 vide  I.Delete (A, 1, 1) : OVERFLOW");
		when I.Position_Error => ETAT (" 2 vide  I.Delete (A, 1, 1) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 vide  I.Delete (A, 1, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 vide  I.Delete (A, 1, 1) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		X := I.Item_Of (A, 9);
		ETAT (" 3 plein X := I.Item_Of (A, 9) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 plein X := I.Item_Of (A, 9) : OVERFLOW");
		when I.Position_Error => ETAT (" 3 plein X := I.Item_Of (A, 9) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 plein X := I.Item_Of (A, 9) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 plein X := I.Item_Of (A, 9) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Delete (A, 4, 9);
		ETAT (" 4 plein I.Delete (A, 4, 9) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 plein I.Delete (A, 4, 9) : OVERFLOW");
		when I.Position_Error => ETAT (" 4 plein I.Delete (A, 4, 9) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 plein I.Delete (A, 4, 9) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 plein I.Delete (A, 4, 9) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Delete (A, 4, 2);
		ETAT (" 5 plein I.Delete (A, 4, 2) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 plein I.Delete (A, 4, 2) : OVERFLOW");
		when I.Position_Error => ETAT (" 5 plein I.Delete (A, 4, 2) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 plein I.Delete (A, 4, 2) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 plein I.Delete (A, 4, 2) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Insert (SOUS'(7, 7), A, 9);
		ETAT (" 6 plein I.Insert (SOUS'(7, 7), A, 9) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 plein I.Insert (SOUS'(7, 7), A, 9) : OVERFLOW");
		when I.Position_Error => ETAT (" 6 plein I.Insert (SOUS'(7, 7), A, 9) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 plein I.Insert (SOUS'(7, 7), A, 9) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 plein I.Insert (SOUS'(7, 7), A, 9) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Replace (A, 4, SOUS'(7, 7, 7));
		ETAT (" 7 plein I.Replace (A, 4, SOUS'(7, 7, 7)) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 plein I.Replace (A, 4, SOUS'(7, 7, 7)) : OVERFLOW");
		when I.Position_Error => ETAT (" 7 plein I.Replace (A, 4, SOUS'(7, 7, 7)) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 plein I.Replace (A, 4, SOUS'(7, 7, 7)) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 plein I.Replace (A, 4, SOUS'(7, 7, 7)) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Set_Item (A, 9, 7);
		ETAT (" 8 plein I.Set_Item (A, 9, 7) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 plein I.Set_Item (A, 9, 7) : OVERFLOW");
		when I.Position_Error => ETAT (" 8 plein I.Set_Item (A, 9, 7) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 plein I.Set_Item (A, 9, 7) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 plein I.Set_Item (A, 9, 7) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Append (SOUS'(1 .. 1 => 6), A);
		ETAT (" 9 plein I.Append (SOUS'(1 .. 1 => 6), A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 plein I.Append (SOUS'(1 .. 1 => 6), A) : OVERFLOW");
		when I.Position_Error => ETAT (" 9 plein I.Append (SOUS'(1 .. 1 => 6), A) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 plein I.Append (SOUS'(1 .. 1 => 6), A) : CONSTRAINT_ERROR");
		when others => ETAT (" 9 plein I.Append (SOUS'(1 .. 1 => 6), A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Insert (SOUS'(7, 7), A, 2);
		ETAT ("10 plein I.Insert (SOUS'(7, 7), A, 2) : aucune exception");
	exception
		when I.Overflow => ETAT ("10 plein I.Insert (SOUS'(7, 7), A, 2) : OVERFLOW");
		when I.Position_Error => ETAT ("10 plein I.Insert (SOUS'(7, 7), A, 2) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("10 plein I.Insert (SOUS'(7, 7), A, 2) : CONSTRAINT_ERROR");
		when others => ETAT ("10 plein I.Insert (SOUS'(7, 7), A, 2) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT ("11 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT ("11 plein I.Copy (A, P) : OVERFLOW");
		when I.Position_Error => ETAT ("11 plein I.Copy (A, P) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("11 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT ("11 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X449 FIN");
end X449;
