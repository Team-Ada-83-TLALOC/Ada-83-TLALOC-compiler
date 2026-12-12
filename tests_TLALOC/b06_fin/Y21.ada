with TEXT_IO, Tree_Arbitrary_Double_Bounded_Managed;
procedure Y21 is
	-- B06 : Tree_Arbitrary_Double_Bounded_Managed
	package I is new Tree_Arbitrary_Double_Bounded_Managed (Item => INTEGER, The_Size => 5, Maximum_Children => 3);
	A, B, T, Q : I.Tree;
	X : INTEGER := 0;
	C : CHARACTER := ' ';
	OUI : BOOLEAN := FALSE;
	function VA (L : in I.Tree) return INTEGER is					-- les elements, en descendant a gauche
		P : I.Tree := L;
		S : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when I.Is_Null (P);
			S := S * 10 + I.Item_Of (P);
			P := I.Child_Of (P, 1);
		end loop;
		return S;
	end VA;
	procedure PREPARER is
	begin
		T := I.Null_Tree; B := I.Null_Tree; Q := I.Null_Tree;
		I.Clear (A);
		for K in 1 .. 3 loop
			I.Construct (K, A, 3, 1);
		end loop;
		T := I.Child_Of (A, 1);
	end PREPARER;
	procedure ETAT (QUOI : in STRING) is
	begin
		TEXT_IO.PUT_LINE (QUOI & " ; apres : " & "A =" & INTEGER'IMAGE (VA (A)));
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	PREPARER;
	begin
		X := I.Item_Of (I.Null_Tree);
		ETAT (" 1 X := I.Item_Of (I.Null_Tree) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Child_Of (I.Null_Tree, 1);
		ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Set_Item (B, 1);
		ETAT (" 3 I.Set_Item (B, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 I.Set_Item (B, 1) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 3 I.Set_Item (B, 1) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 3 I.Set_Item (B, 1) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 3 I.Set_Item (B, 1) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 3 I.Set_Item (B, 1) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 I.Set_Item (B, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 I.Set_Item (B, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Number_Of_Children_In (I.Null_Tree);
		ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 X := I.Number_Of_Children_In (I.Null_Tree) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Child_Of (A, 9);
		ETAT (" 5 Q := I.Child_Of (A, 9) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 Q := I.Child_Of (A, 9) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 5 Q := I.Child_Of (A, 9) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 5 Q := I.Child_Of (A, 9) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 5 Q := I.Child_Of (A, 9) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 5 Q := I.Child_Of (A, 9) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 Q := I.Child_Of (A, 9) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 Q := I.Child_Of (A, 9) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Child (9, A, Q);
		ETAT (" 6 I.Swap_Child (9, A, Q) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 I.Swap_Child (9, A, Q) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 6 I.Swap_Child (9, A, Q) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 6 I.Swap_Child (9, A, Q) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 6 I.Swap_Child (9, A, Q) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 6 I.Swap_Child (9, A, Q) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 I.Swap_Child (9, A, Q) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 I.Swap_Child (9, A, Q) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Child (1, B, Q);
		ETAT (" 7 I.Swap_Child (1, B, Q) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 I.Swap_Child (1, B, Q) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 7 I.Swap_Child (1, B, Q) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 7 I.Swap_Child (1, B, Q) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 7 I.Swap_Child (1, B, Q) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 7 I.Swap_Child (1, B, Q) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 I.Swap_Child (1, B, Q) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 I.Swap_Child (1, B, Q) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Construct (9, B, 2, 5);
		ETAT (" 8 I.Construct (9, B, 2, 5) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 I.Construct (9, B, 2, 5) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 8 I.Construct (9, B, 2, 5) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 8 I.Construct (9, B, 2, 5) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 8 I.Construct (9, B, 2, 5) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 8 I.Construct (9, B, 2, 5) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 I.Construct (9, B, 2, 5) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 I.Construct (9, B, 2, 5) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Parent_Of (I.Null_Tree);
		ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : NOT_AT_ROOT");
		when I.Child_Error => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : CONSTRAINT_ERROR");
		when others => ETAT (" 9 Q := I.Parent_Of (I.Null_Tree) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Construct (9, T, 2, 1);
		ETAT ("10 I.Construct (9, T, 2, 1) : aucune exception");
	exception
		when I.Overflow => ETAT ("10 I.Construct (9, T, 2, 1) : OVERFLOW");
		when I.Tree_Is_Null => ETAT ("10 I.Construct (9, T, 2, 1) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT ("10 I.Construct (9, T, 2, 1) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT ("10 I.Construct (9, T, 2, 1) : NOT_AT_ROOT");
		when I.Child_Error => ETAT ("10 I.Construct (9, T, 2, 1) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("10 I.Construct (9, T, 2, 1) : CONSTRAINT_ERROR");
		when others => ETAT ("10 I.Construct (9, T, 2, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Child (2, A, T);
		ETAT ("11 I.Swap_Child (2, A, T) : aucune exception");
	exception
		when I.Overflow => ETAT ("11 I.Swap_Child (2, A, T) : OVERFLOW");
		when I.Tree_Is_Null => ETAT ("11 I.Swap_Child (2, A, T) : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT ("11 I.Swap_Child (2, A, T) : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT ("11 I.Swap_Child (2, A, T) : NOT_AT_ROOT");
		when I.Child_Error => ETAT ("11 I.Swap_Child (2, A, T) : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("11 I.Swap_Child (2, A, T) : CONSTRAINT_ERROR");
		when others => ETAT ("11 I.Swap_Child (2, A, T) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop;
		ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : aucune exception");
	exception
		when I.Overflow => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : OVERFLOW");
		when I.Tree_Is_Null => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : TREE_IS_NULL");
		when I.Tree_Is_Not_Null => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : TREE_IS_NOT_NULL");
		when I.Not_At_Root => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : NOT_AT_ROOT");
		when I.Child_Error => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : CHILD_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : CONSTRAINT_ERROR");
		when others => ETAT ("12 for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("Y21 FIN");
end Y21;
