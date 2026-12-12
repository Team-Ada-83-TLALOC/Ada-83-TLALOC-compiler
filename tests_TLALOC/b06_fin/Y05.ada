with TEXT_IO, List_Double_Bounded_Managed;
procedure Y05 is
	-- B06 : List_Double_Bounded_Managed
	package I is new List_Double_Bounded_Managed (Item => INTEGER, The_Size => 5);
	A, B, T, Q : I.List;
	X : INTEGER := 0;
	C : CHARACTER := ' ';
	OUI : BOOLEAN := FALSE;
	function VL (L : in I.List) return INTEGER is					-- les elements, tete en premier
		P : I.List := L;
		S : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when I.Is_Null (P);
			S := S * 10 + I.Head_Of (P);
			P := I.Tail_Of (P);
		end loop;
		return S;
	end VL;
	procedure PREPARER is
	begin
		T := I.Null_List; B := I.Null_List; Q := I.Null_List;
		I.Clear (A);
		for K in 1 .. 3 loop
			I.Construct (K, A);
		end loop;
		T := I.Tail_Of (A);
	end PREPARER;
	procedure ETAT (QUOI : in STRING) is
	begin
		TEXT_IO.PUT_LINE (QUOI & " ; apres : " & "A =" & INTEGER'IMAGE (VL (A)) & ", longueur" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	PREPARER;
	begin
		X := I.Head_Of (I.Null_List);
		ETAT (" 1 X := I.Head_Of (I.Null_List) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 X := I.Head_Of (I.Null_List) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 1 X := I.Head_Of (I.Null_List) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 1 X := I.Head_Of (I.Null_List) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 X := I.Head_Of (I.Null_List) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 X := I.Head_Of (I.Null_List) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Tail_Of (I.Null_List);
		ETAT (" 2 Q := I.Tail_Of (I.Null_List) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 Q := I.Tail_Of (I.Null_List) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 2 Q := I.Tail_Of (I.Null_List) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 2 Q := I.Tail_Of (I.Null_List) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 Q := I.Tail_Of (I.Null_List) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 Q := I.Tail_Of (I.Null_List) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Set_Head (B, 1);
		ETAT (" 3 I.Set_Head (B, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 I.Set_Head (B, 1) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 3 I.Set_Head (B, 1) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 3 I.Set_Head (B, 1) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 I.Set_Head (B, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 I.Set_Head (B, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Tail (B, Q);
		ETAT (" 4 I.Swap_Tail (B, Q) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 I.Swap_Tail (B, Q) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 4 I.Swap_Tail (B, Q) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 4 I.Swap_Tail (B, Q) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 I.Swap_Tail (B, Q) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 I.Swap_Tail (B, Q) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Head_Of (B);
		ETAT (" 5 X := I.Head_Of (B) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 X := I.Head_Of (B) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 5 X := I.Head_Of (B) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 5 X := I.Head_Of (B) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 X := I.Head_Of (B) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 X := I.Head_Of (B) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Predecessor_Of (I.Null_List);
		ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 Q := I.Predecessor_Of (I.Null_List) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Construct (9, T);
		ETAT (" 7 I.Construct (9, T) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 I.Construct (9, T) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 7 I.Construct (9, T) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 7 I.Construct (9, T) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 I.Construct (9, T) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 I.Construct (9, T) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Tail (T, Q);
		ETAT (" 8 I.Swap_Tail (T, Q) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 I.Swap_Tail (T, Q) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 8 I.Swap_Tail (T, Q) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 8 I.Swap_Tail (T, Q) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 I.Swap_Tail (T, Q) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 I.Swap_Tail (T, Q) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Length_Of (I.Null_List);
		ETAT (" 9 X := I.Length_Of (I.Null_List) : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 X := I.Length_Of (I.Null_List) : OVERFLOW");
		when I.List_Is_Null => ETAT (" 9 X := I.Length_Of (I.Null_List) : LIST_IS_NULL");
		when I.Not_At_Head => ETAT (" 9 X := I.Length_Of (I.Null_List) : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 X := I.Length_Of (I.Null_List) : CONSTRAINT_ERROR");
		when others => ETAT (" 9 X := I.Length_Of (I.Null_List) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		for K in 4 .. 6 loop I.Construct (K, A); end loop;
		ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : aucune exception");
	exception
		when I.Overflow => ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : OVERFLOW");
		when I.List_Is_Null => ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : LIST_IS_NULL");
		when I.Not_At_Head => ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : CONSTRAINT_ERROR");
		when others => ETAT ("10 for K in 4 .. 6 loop I.Construct (K, A); end loop : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("Y05 FIN");
end Y05;
