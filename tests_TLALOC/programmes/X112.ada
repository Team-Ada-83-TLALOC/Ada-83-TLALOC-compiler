with TEXT_IO, Deque_Priority_Balking_Sequential_Bounded_Managed_Noniterator;
procedure X112 is
	-- B06 : Deque_Priority_Balking_Sequential_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Deque_Priority_Balking_Sequential_Bounded_Managed_Noniterator (
		Item => INTEGER,
		Priority => INTEGER,
		Priority_Of => IDENTITE,
		"<" => "<",
		"<=" => "<=");
	A, B, D : I.Deque (5);
	P : I.Deque (1);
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
				I.Add (K, A, I.Back);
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
		I.Pop (A, I.Front);
		ETAT (" 1 vide  I.Pop (A, I.Front) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 vide  I.Pop (A, I.Front) : OVERFLOW");
		when I.Underflow => ETAT (" 1 vide  I.Pop (A, I.Front) : UNDERFLOW");
		when I.Position_Error => ETAT (" 1 vide  I.Pop (A, I.Front) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 vide  I.Pop (A, I.Front) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 vide  I.Pop (A, I.Front) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Pop (A, I.Back);
		ETAT (" 2 vide  I.Pop (A, I.Back) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 vide  I.Pop (A, I.Back) : OVERFLOW");
		when I.Underflow => ETAT (" 2 vide  I.Pop (A, I.Back) : UNDERFLOW");
		when I.Position_Error => ETAT (" 2 vide  I.Pop (A, I.Back) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 vide  I.Pop (A, I.Back) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 vide  I.Pop (A, I.Back) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		X := I.Front_Of (A);
		ETAT (" 3 vide  X := I.Front_Of (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 vide  X := I.Front_Of (A) : OVERFLOW");
		when I.Underflow => ETAT (" 3 vide  X := I.Front_Of (A) : UNDERFLOW");
		when I.Position_Error => ETAT (" 3 vide  X := I.Front_Of (A) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 vide  X := I.Front_Of (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 vide  X := I.Front_Of (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		X := I.Back_Of (A);
		ETAT (" 4 vide  X := I.Back_Of (A) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 vide  X := I.Back_Of (A) : OVERFLOW");
		when I.Underflow => ETAT (" 4 vide  X := I.Back_Of (A) : UNDERFLOW");
		when I.Position_Error => ETAT (" 4 vide  X := I.Back_Of (A) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 vide  X := I.Back_Of (A) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 vide  X := I.Back_Of (A) : AUTRE EXCEPTION");
	end;
	PREPARER (FALSE);
	begin
		I.Remove_Item (A, 1);
		ETAT (" 5 vide  I.Remove_Item (A, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 vide  I.Remove_Item (A, 1) : OVERFLOW");
		when I.Underflow => ETAT (" 5 vide  I.Remove_Item (A, 1) : UNDERFLOW");
		when I.Position_Error => ETAT (" 5 vide  I.Remove_Item (A, 1) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 vide  I.Remove_Item (A, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 vide  I.Remove_Item (A, 1) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Remove_Item (A, 9);
		ETAT (" 6 plein I.Remove_Item (A, 9) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 plein I.Remove_Item (A, 9) : OVERFLOW");
		when I.Underflow => ETAT (" 6 plein I.Remove_Item (A, 9) : UNDERFLOW");
		when I.Position_Error => ETAT (" 6 plein I.Remove_Item (A, 9) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 plein I.Remove_Item (A, 9) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 plein I.Remove_Item (A, 9) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Add (6, A, I.Front);
		ETAT (" 7 plein I.Add (6, A, I.Front) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 plein I.Add (6, A, I.Front) : OVERFLOW");
		when I.Underflow => ETAT (" 7 plein I.Add (6, A, I.Front) : UNDERFLOW");
		when I.Position_Error => ETAT (" 7 plein I.Add (6, A, I.Front) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 plein I.Add (6, A, I.Front) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 plein I.Add (6, A, I.Front) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Add (6, A, I.Back);
		ETAT (" 8 plein I.Add (6, A, I.Back) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 plein I.Add (6, A, I.Back) : OVERFLOW");
		when I.Underflow => ETAT (" 8 plein I.Add (6, A, I.Back) : UNDERFLOW");
		when I.Position_Error => ETAT (" 8 plein I.Add (6, A, I.Back) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 plein I.Add (6, A, I.Back) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 plein I.Add (6, A, I.Back) : AUTRE EXCEPTION");
	end;
	PREPARER (TRUE);
	begin
		I.Copy (A, P);
		ETAT (" 9 plein I.Copy (A, P) : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 plein I.Copy (A, P) : OVERFLOW");
		when I.Underflow => ETAT (" 9 plein I.Copy (A, P) : UNDERFLOW");
		when I.Position_Error => ETAT (" 9 plein I.Copy (A, P) : POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 plein I.Copy (A, P) : CONSTRAINT_ERROR");
		when others => ETAT (" 9 plein I.Copy (A, P) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("X112 FIN");
end X112;
