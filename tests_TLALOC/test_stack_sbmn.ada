with TEXT_IO, STACK_SEQUENTIAL_BOUNDED_MANAGED_NONITERATOR;
procedure TEST_STACK_SBMN is
	package PILES is new STACK_SEQUENTIAL_BOUNDED_MANAGED_NONITERATOR (ITEM => INTEGER);
	use PILES;
	S, T	: STACK (THE_SIZE => 4);
	KO	: BOOLEAN := FALSE;
	procedure VERIFIER (C : BOOLEAN; QUOI : STRING) is
	begin
		if not C then
			KO := TRUE;
			TEXT_IO.PUT_LINE ("ECHEC : " & QUOI);
		end if;
	end VERIFIER;
begin
	VERIFIER (IS_EMPTY (S), "VIDE AU DEPART");
	for I in 1 .. 4 loop
		PUSH (I * 10, S);
		VERIFIER (DEPTH_OF (S) = I and TOP_OF (S) = I * 10, "PUSH" & INTEGER'IMAGE (I));
	end loop;
	begin
		PUSH (50, S);
		VERIFIER (FALSE, "OVERFLOW NON LEVEE");
	exception
		when OVERFLOW => TEXT_IO.PUT_LINE ("OVERFLOW OK");
	end;
	COPY (S, T);
	VERIFIER (IS_EQUAL (S, T), "COPY PUIS IS_EQUAL");
	POP (T);
	VERIFIER (not IS_EQUAL (S, T) and TOP_OF (T) = 30 and DEPTH_OF (S) = 4, "POP SUR LA COPIE SEULE");
	for I in reverse 1 .. 4 loop
		VERIFIER (TOP_OF (S) = I * 10, "LIFO" & INTEGER'IMAGE (I));
		POP (S);
	end loop;
	begin
		POP (S);
		VERIFIER (FALSE, "UNDERFLOW NON LEVEE (POP)");
	exception
		when UNDERFLOW => TEXT_IO.PUT_LINE ("UNDERFLOW OK");
	end;
	begin
		VERIFIER (TOP_OF (S) = 0 and FALSE, "UNDERFLOW NON LEVEE (TOP_OF)");
	exception
		when UNDERFLOW => null;
	end;
	CLEAR (T);
	VERIFIER (IS_EMPTY (T) and IS_EQUAL (S, T), "CLEAR");
	if KO then
		TEXT_IO.PUT_LINE ("BOOCH STACK KO");
	else
		TEXT_IO.PUT_LINE ("BOOCH STACK OK");
	end if;
end TEST_STACK_SBMN;
