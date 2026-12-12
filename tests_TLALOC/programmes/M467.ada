with TEXT_IO, String_Sequential_Bounded_Managed_Noniterator;
procedure M467 is
	-- B05 : String_Sequential_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new String_Sequential_Bounded_Managed_Noniterator (
		Item => INTEGER,
		Substring => SOUS,
		"<" => "<");
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	A, B, C : I.String (100);
	P : I.String (1);
	F : TEXT_IO.FILE_TYPE;
	CYCLES : INTEGER := 0;
	SOMME : INTEGER := 0;
	ERREURS : INTEGER := 0;
	LEVEES : INTEGER := 0;
	LIMITES : INTEGER := 0;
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
	procedure NOTER (X : in INTEGER) is
	begin
		SOMME := (SOMME * 31 + X) mod 1_000_003;
	end NOTER;
	procedure VERIFIER (VRAI : in BOOLEAN) is
	begin
		if not VRAI then
			ERREURS := ERREURS + 1;
		end if;
	end VERIFIER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "cycles.txt");
	ES.GET (F, CYCLES);
	TEXT_IO.CLOSE (F);
	for TOUR in 1 .. CYCLES loop
		begin
			I.Copy (SOUS'(1 .. 10 => TOUR mod 7), A);
			for K in 1 .. 15 loop I.Append (SOUS'(K, 5), A); end loop;
			NOTER (I.Length_Of (A)); NOTER (I.Item_Of (A, 12));
			I.Copy (A, B);
			VERIFIER (I.Is_Equal (A, B));
			I.Insert (SOUS'(7, 7), A, 2);
			I.Delete (A, 3, 6);
			I.Replace (A, 4, SOUS'(6, 6));
			NOTER (I.Length_Of (A)); NOTER (I.Item_Of (A, 5));
			I.Prepend (SOUS'(9, 8), B);
			NOTER (I.Length_Of (B));
			I.Clear (A);
			VERIFIER (I.Is_Null (A));
			I.Delete (B, 1, I.Length_Of (B));
			VERIFIER (I.Is_Null (B));
			null;
		exception
			when others => LEVEES := LEVEES + 1;
		end;
		begin
			I.Copy (SOUS'(1 .. 1 => 4), P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Append (SOUS'(1 .. 1 => 5), P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Delete (P, 1, 1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Delete (P, 1, 1);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("M467 FIN");
end M467;
