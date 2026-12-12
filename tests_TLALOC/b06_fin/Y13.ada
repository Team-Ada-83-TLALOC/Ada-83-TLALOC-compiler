with TEXT_IO, Tree_Binary_Double_Bounded_Managed;
procedure Y13 is
	-- B06 : Tree_Binary_Double_Bounded_Managed
	package I is new Tree_Binary_Double_Bounded_Managed (Item => INTEGER, The_Size => 5);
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
			P := I.Child_Of (P, I.Left);
		end loop;
		return S;
	end VA;
	procedure PREPARER is
	begin
		T := I.Null_Tree; B := I.Null_Tree; Q := I.Null_Tree;
		I.Clear (A);
		for K in 1 .. 3 loop
			I.Construct (K, A, I.Left);
		end loop;
		T := I.Child_Of (A, I.Left);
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
		when I.Not_At_Root => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 X := I.Item_Of (I.Null_Tree) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Child_Of (I.Null_Tree, I.Left);
		ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 Q := I.Child_Of (I.Null_Tree, I.Left) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Set_Item (B, 1);
		ETAT (" 3 I.Set_Item (B, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 I.Set_Item (B, 1) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 3 I.Set_Item (B, 1) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 3 I.Set_Item (B, 1) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 I.Set_Item (B, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 I.Set_Item (B, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Child (I.Left, B, Q);
		ETAT (" 4 I.Swap_Child (I.Left, B, Q) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 I.Swap_Child (I.Left, B, Q) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 4 I.Swap_Child (I.Left, B, Q) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 4 I.Swap_Child (I.Left, B, Q) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 I.Swap_Child (I.Left, B, Q) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 I.Swap_Child (I.Left, B, Q) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Item_Of (B);
		ETAT (" 5 X := I.Item_Of (B) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 X := I.Item_Of (B) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 5 X := I.Item_Of (B) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 5 X := I.Item_Of (B) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 X := I.Item_Of (B) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 X := I.Item_Of (B) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		Q := I.Parent_Of (I.Null_Tree);
		ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 Q := I.Parent_Of (I.Null_Tree) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Construct (9, T, I.Left);
		ETAT (" 7 I.Construct (9, T, I.Left) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 I.Construct (9, T, I.Left) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 7 I.Construct (9, T, I.Left) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 7 I.Construct (9, T, I.Left) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 I.Construct (9, T, I.Left) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 I.Construct (9, T, I.Left) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Swap_Child (I.Right, A, T);
		ETAT (" 8 I.Swap_Child (I.Right, A, T) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 I.Swap_Child (I.Right, A, T) : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 8 I.Swap_Child (I.Right, A, T) : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 8 I.Swap_Child (I.Right, A, T) : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 I.Swap_Child (I.Right, A, T) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 I.Swap_Child (I.Right, A, T) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop;
		ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : OVERFLOW");
		when I.Tree_Is_Null => ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : TREE_IS_NULL");
		when I.Not_At_Root => ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : NOT_AT_ROOT");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : CONSTRAINT_ERROR");
		when others => ETAT (" 9 for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("Y13 FIN");
end Y13;
