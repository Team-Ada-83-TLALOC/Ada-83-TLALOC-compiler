with TEXT_IO, Ring_Sequential_Bounded_Managed_Noniterator;
procedure X373 is
	-- B06 : Ring_Sequential_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Ring_Sequential_Bounded_Managed_Noniterator (
		Item => INTEGER);
	A, B, D : I.Ring (5);
	P : I.Ring (1);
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
				I.Insert (K, A);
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
		I.Pop (A);
		ETAT (" 1 vide  I.Pop (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  I.Pop (A) : OVERFLOW");
		when I.Underflow => ETAT (" 1 vide  I.Pop (A) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 1 vide  I.Pop (A) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  I.Pop (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  I.Pop (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		X := I.Top_Of (A);
		ETAT (" 2 vide  X := I.Top_Of (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 vide  X := I.Top_Of (A) : OVERFLOW");
		when I.Underflow => ETAT (" 2 vide  X := I.Top_Of (A) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 2 vide  X := I.Top_Of (A) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 vide  X := I.Top_Of (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 vide  X := I.Top_Of (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Rotate (A, I.Forward);
		ETAT (" 3 vide  I.Rotate (A, I.Forward) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 vide  I.Rotate (A, I.Forward) : OVERFLOW");
		when I.Underflow => ETAT (" 3 vide  I.Rotate (A, I.Forward) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 3 vide  I.Rotate (A, I.Forward) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 vide  I.Rotate (A, I.Forward) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 vide  I.Rotate (A, I.Forward) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Rotate (A, I.Backward);
		ETAT (" 4 vide  I.Rotate (A, I.Backward) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 vide  I.Rotate (A, I.Backward) : OVERFLOW");
		when I.Underflow => ETAT (" 4 vide  I.Rotate (A, I.Backward) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 4 vide  I.Rotate (A, I.Backward) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 vide  I.Rotate (A, I.Backward) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 vide  I.Rotate (A, I.Backward) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Mark (A);
		ETAT (" 5 vide  I.Mark (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 vide  I.Mark (A) : OVERFLOW");
		when I.Underflow => ETAT (" 5 vide  I.Mark (A) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 5 vide  I.Mark (A) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 vide  I.Mark (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 vide  I.Mark (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Rotate_To_Mark (A);
		ETAT (" 6 vide  I.Rotate_To_Mark (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 vide  I.Rotate_To_Mark (A) : OVERFLOW");
		when I.Underflow => ETAT (" 6 vide  I.Rotate_To_Mark (A) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 6 vide  I.Rotate_To_Mark (A) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 vide  I.Rotate_To_Mark (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 vide  I.Rotate_To_Mark (A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Insert (6, A);
		ETAT (" 7 plein I.Insert (6, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 plein I.Insert (6, A) : OVERFLOW");
		when I.Underflow => ETAT (" 7 plein I.Insert (6, A) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 7 plein I.Insert (6, A) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 plein I.Insert (6, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 plein I.Insert (6, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT (" 8 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 plein I.Copy (A, P) : OVERFLOW");
		when I.Underflow => ETAT (" 8 plein I.Copy (A, P) : UNDERFLOW");
		when I.Rotate_Error => ETAT (" 8 plein I.Copy (A, P) : ROTATE_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X373 FIN");
end X373;
