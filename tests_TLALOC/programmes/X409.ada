with TEXT_IO, Set_Simple_Sequential_Bounded_Managed_Noniterator;
procedure X409 is
	-- B06 : Set_Simple_Sequential_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Set_Simple_Sequential_Bounded_Managed_Noniterator (
		Item => INTEGER);
	A, B, D : I.Set (5);
	P : I.Set (1);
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
		TEXT_IO.PUT_LINE (QUOI & " ; apres : etendue" & INTEGER'IMAGE (I.Extent_Of (A)) & ", egal a la copie " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	for K in 6 .. 9 loop
		I.Add (K, D);
	end loop;
	PREPARER (FALSE);
	begin
		I.Remove (1, A);
		ETAT (" 1 vide  I.Remove (1, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  I.Remove (1, A) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 1 vide  I.Remove (1, A) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 1 vide  I.Remove (1, A) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  I.Remove (1, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  I.Remove (1, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Remove (9, A);
		ETAT (" 2 plein I.Remove (9, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 plein I.Remove (9, A) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 2 plein I.Remove (9, A) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 2 plein I.Remove (9, A) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 plein I.Remove (9, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 plein I.Remove (9, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Add (3, A);
		ETAT (" 3 plein I.Add (3, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 plein I.Add (3, A) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 3 plein I.Add (3, A) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 3 plein I.Add (3, A) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 plein I.Add (3, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 plein I.Add (3, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Add (6, A);
		ETAT (" 4 plein I.Add (6, A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 plein I.Add (6, A) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 4 plein I.Add (6, A) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 4 plein I.Add (6, A) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 plein I.Add (6, A) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 plein I.Add (6, A) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT (" 5 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 plein I.Copy (A, P) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 5 plein I.Copy (A, P) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 5 plein I.Copy (A, P) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Union (A, D, P);
		ETAT (" 6 plein I.Union (A, D, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 plein I.Union (A, D, P) : OVERFLOW");
		when I.Item_Is_In_Set => ETAT (" 6 plein I.Union (A, D, P) : ITEM_IS_IN_SET");
		when I.Item_Is_Not_In_Set => ETAT (" 6 plein I.Union (A, D, P) : ITEM_IS_NOT_IN_SET");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 plein I.Union (A, D, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 plein I.Union (A, D, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X409 FIN");
end X409;
