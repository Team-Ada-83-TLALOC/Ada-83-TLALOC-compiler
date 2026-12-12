with TEXT_IO, Bag_Simple_Concurrent_Bounded_Managed_Noniterator;
procedure M010 is
	-- B05 : Bag_Simple_Concurrent_Bounded_Managed_Noniterator
	subtype PETIT is INTEGER range 0 .. 9;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new Bag_Simple_Concurrent_Bounded_Managed_Noniterator (
		Item => INTEGER);
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	A, B, C : I.Bag (100);
	P : I.Bag (1);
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
			for K in 1 .. 50 loop I.Add (K, A); end loop;
			for K in 1 .. 25 loop I.Add (K, A); end loop;
			NOTER (I.Extent_Of (A)); NOTER (I.Unique_Extent_Of (A)); NOTER (I.Number_Of (3, A));
			I.Copy (A, B);
			VERIFIER (I.Is_Equal (A, B));
			I.Union (A, B, C);
			NOTER (I.Extent_Of (C));
			I.Intersection (A, B, C);
			NOTER (I.Extent_Of (C));
			for K in 1 .. 25 loop I.Remove (K, A); end loop;
			NOTER (I.Extent_Of (A));
			I.Difference (B, A, C);
			NOTER (I.Extent_Of (C));
			I.Clear (A); I.Clear (C);
			VERIFIER (I.Is_Empty (A));
			for K in 1 .. 50 loop I.Remove (K, B); end loop;
			for K in 1 .. 25 loop I.Remove (K, B); end loop;
			VERIFIER (I.Is_Empty (B));
			null;
		exception
			when others => LEVEES := LEVEES + 1;
		end;
		begin
			I.Add (1, P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Add (2, P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Remove (1, P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		begin
			I.Remove (1, P);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("M010 FIN");
end M010;
