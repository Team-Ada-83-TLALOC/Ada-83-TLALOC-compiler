with TEXT_IO, Tree_Arbitrary_Double_Unbounded_Managed, Tree_Utilities_Arbitrary_Single, Tree_Utilities_Arbitrary_Double, Tree_Search_Arbitrary;
procedure U07 is
	-- B04 : Tree_Utilities_Arbitrary_Single Tree_Utilities_Arbitrary_Double Tree_Search_Arbitrary
	package T is new Tree_Arbitrary_Double_Unbounded_Managed (
		Item => INTEGER,
		Expected_Number_Of_Children => 3);
	package US is new Tree_Utilities_Arbitrary_Single (
		Tree => T.Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of);
	package UD is new Tree_Utilities_Arbitrary_Double (
		Tree => T.Tree,
		Null_Tree => T.Null_Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of,
		Parent_Of => T.Parent_Of);
	package S is new Tree_Search_Arbitrary (
		Tree => T.Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of);
	A, B, G, D : T.Tree;
	TRACE, VUS : INTEGER := 0;
	procedure VOIR (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		Continue := TRUE;
	end VOIR;
	procedure VOIR_TROIS (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		VUS := VUS + 1;
		Continue := VUS < 3;
	end VOIR_TROIS;
	procedure PREFIXE is new S.Traverse_Pre_Order (VOIR);
	procedure POSTFIXE is new S.Traverse_Post_Order (VOIR);
	procedure PREFIXE_3 is new S.Traverse_Pre_Order (VOIR_TROIS);
	procedure POSTFIXE_3 is new S.Traverse_Post_Order (VOIR_TROIS);
	function PARCOURS (K : in INTEGER; X : in T.Tree) return INTEGER is
	begin
		TRACE := 0;
		VUS := 0;
		case K is
			when 1 => PREFIXE (X);
			when 2 => POSTFIXE (X);
			when 3 => PREFIXE_3 (X);
			when others => POSTFIXE_3 (X);
		end case;
		return TRACE;
	end PARCOURS;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		T.Construct (5, G, 0, 0);
		DIRE (1, "T.Construct (5, G, 0, 0)");
	exception
		when UD.Tree_Is_Root => DIRE (1, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (1, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (1, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (1, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (1, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (1, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		T.Construct (6, D, 0, 0);
		DIRE (2, "T.Construct (6, D, 0, 0)");
	exception
		when UD.Tree_Is_Root => DIRE (2, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (2, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (2, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (2, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (2, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (2, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		T.Construct (2, A, 2, 0);
		DIRE (3, "T.Construct (2, A, 2, 0)");
	exception
		when UD.Tree_Is_Root => DIRE (3, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (3, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (3, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (3, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (3, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (3, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		T.Swap_Child (1, A, G);
		DIRE (4, "T.Swap_Child (1, A, G)");
	exception
		when UD.Tree_Is_Root => DIRE (4, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (4, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (4, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (4, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (4, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (4, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		T.Swap_Child (2, A, D);
		DIRE (5, "T.Swap_Child (2, A, D)");
	exception
		when UD.Tree_Is_Root => DIRE (5, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (5, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (5, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (5, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (5, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (5, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		T.Construct (7, B, 0, 0);
		DIRE (6, "T.Construct (7, B, 0, 0)");
	exception
		when UD.Tree_Is_Root => DIRE (6, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (6, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (6, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (6, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (6, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (6, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		T.Construct (4, B, 1, 1);
		DIRE (7, "T.Construct (4, B, 1, 1)");
	exception
		when UD.Tree_Is_Root => DIRE (7, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (7, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (7, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (7, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (7, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (7, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		T.Construct (3, G, 0, 0);
		DIRE (8, "T.Construct (3, G, 0, 0)");
	exception
		when UD.Tree_Is_Root => DIRE (8, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (8, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (8, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (8, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (8, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (8, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		T.Construct (1, A, 3, 1);
		DIRE (9, "T.Construct (1, A, 3, 1)");
	exception
		when UD.Tree_Is_Root => DIRE (9, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (9, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (9, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (9, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (9, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (9, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		T.Swap_Child (2, A, G);
		DIRE (10, "T.Swap_Child (2, A, G)");
	exception
		when UD.Tree_Is_Root => DIRE (10, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (10, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (10, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (10, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (10, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (10, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		T.Swap_Child (3, A, B);
		DIRE (11, "T.Swap_Child (3, A, B)");
	exception
		when UD.Tree_Is_Root => DIRE (11, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (11, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (11, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (11, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (11, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (11, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "PARCOURS (1, A)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (1, A))));
	exception
		when UD.Tree_Is_Root => DIRE (12, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (12, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (12, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (12, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (12, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (12, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "PARCOURS (2, A)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (2, A))));
	exception
		when UD.Tree_Is_Root => DIRE (13, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (13, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (13, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (13, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (13, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (13, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "PARCOURS (3, A)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (3, A))));
	exception
		when UD.Tree_Is_Root => DIRE (14, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (14, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (14, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (14, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (14, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (14, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "PARCOURS (4, A)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (4, A))));
	exception
		when UD.Tree_Is_Root => DIRE (15, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (15, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (15, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (15, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (15, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (15, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "PARCOURS (1, T.Child_Of (A, 1))" &
			INTEGER'IMAGE (INTEGER (PARCOURS (1, T.Child_Of (A, 1)))));
	exception
		when UD.Tree_Is_Root => DIRE (16, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (16, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (16, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (16, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (16, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (16, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "PARCOURS (2, T.Child_Of (A, 1))" &
			INTEGER'IMAGE (INTEGER (PARCOURS (2, T.Child_Of (A, 1)))));
	exception
		when UD.Tree_Is_Root => DIRE (17, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (17, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (17, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (17, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (17, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (17, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "PARCOURS (1, T.Null_Tree)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (1, T.Null_Tree))));
	exception
		when UD.Tree_Is_Root => DIRE (18, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (18, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (18, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (18, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (18, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (18, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "PARCOURS (2, T.Null_Tree)" &
			INTEGER'IMAGE (INTEGER (PARCOURS (2, T.Null_Tree))));
	exception
		when UD.Tree_Is_Root => DIRE (19, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (19, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (19, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (19, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (19, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (19, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		G := T.Child_Of (A, 1);
		DIRE (20, "G := T.Child_Of (A, 1)");
	exception
		when UD.Tree_Is_Root => DIRE (20, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (20, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (20, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (20, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (20, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (20, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		D := T.Child_Of (A, 3);
		DIRE (21, "D := T.Child_Of (A, 3)");
	exception
		when UD.Tree_Is_Root => DIRE (21, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (21, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (21, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (21, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (21, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (21, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		B := T.Child_Of (A, 2);
		DIRE (22, "B := T.Child_Of (A, 2)");
	exception
		when UD.Tree_Is_Root => DIRE (22, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (22, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (22, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (22, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (22, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (22, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "US.Is_Leaf (A) " &
			BOOLEAN'IMAGE (US.Is_Leaf (A)));
	exception
		when UD.Tree_Is_Root => DIRE (23, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (23, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (23, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (23, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (23, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (23, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "US.Is_Leaf (G) " &
			BOOLEAN'IMAGE (US.Is_Leaf (G)));
	exception
		when UD.Tree_Is_Root => DIRE (24, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (24, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (24, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (24, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (24, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (24, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "US.Is_Leaf (B) " &
			BOOLEAN'IMAGE (US.Is_Leaf (B)));
	exception
		when UD.Tree_Is_Root => DIRE (25, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (25, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (25, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (25, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (25, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (25, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "US.Is_Leaf (T.Null_Tree) " &
			BOOLEAN'IMAGE (US.Is_Leaf (T.Null_Tree)));
	exception
		when UD.Tree_Is_Root => DIRE (26, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (26, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (26, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (26, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (26, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (26, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "UD.Is_Leaf (B) " &
			BOOLEAN'IMAGE (UD.Is_Leaf (B)));
	exception
		when UD.Tree_Is_Root => DIRE (27, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (27, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (27, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (27, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (27, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (27, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "UD.Is_Root (A) " &
			BOOLEAN'IMAGE (UD.Is_Root (A)));
	exception
		when UD.Tree_Is_Root => DIRE (28, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (28, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (28, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (28, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (28, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (28, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "UD.Is_Root (D) " &
			BOOLEAN'IMAGE (UD.Is_Root (D)));
	exception
		when UD.Tree_Is_Root => DIRE (29, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (29, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (29, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (29, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (29, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (29, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "UD.Is_Root (T.Null_Tree) " &
			BOOLEAN'IMAGE (UD.Is_Root (T.Null_Tree)));
	exception
		when UD.Tree_Is_Root => DIRE (30, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (30, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (30, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (30, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (30, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (30, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "T.Item_Of (UD.Root_Of (T.Child_Of (D, 1)))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Root_Of (T.Child_Of (D, 1))))));
	exception
		when UD.Tree_Is_Root => DIRE (31, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (31, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (31, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (31, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (31, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (31, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "T.Item_Of (UD.Root_Of (A))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Root_Of (A)))));
	exception
		when UD.Tree_Is_Root => DIRE (32, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (32, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (32, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (32, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (32, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (32, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "T.Is_Null (UD.Root_Of (T.Null_Tree)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Root_Of (T.Null_Tree))));
	exception
		when UD.Tree_Is_Root => DIRE (33, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (33, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (33, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (33, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (33, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (33, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "UD.Child_Name_Of (G)" &
			INTEGER'IMAGE (INTEGER (UD.Child_Name_Of (G))));
	exception
		when UD.Tree_Is_Root => DIRE (34, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (34, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (34, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (34, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (34, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (34, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "UD.Child_Name_Of (B)" &
			INTEGER'IMAGE (INTEGER (UD.Child_Name_Of (B))));
	exception
		when UD.Tree_Is_Root => DIRE (35, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (35, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (35, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (35, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (35, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (35, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "UD.Child_Name_Of (D)" &
			INTEGER'IMAGE (INTEGER (UD.Child_Name_Of (D))));
	exception
		when UD.Tree_Is_Root => DIRE (36, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (36, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (36, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (36, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (36, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (36, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "UD.Child_Name_Of (A)" &
			INTEGER'IMAGE (INTEGER (UD.Child_Name_Of (A))));
	exception
		when UD.Tree_Is_Root => DIRE (37, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (37, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (37, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (37, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (37, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (37, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "UD.Number_Of_Siblings_Of (B)" &
			INTEGER'IMAGE (INTEGER (UD.Number_Of_Siblings_Of (B))));
	exception
		when UD.Tree_Is_Root => DIRE (38, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (38, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (38, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (38, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (38, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (38, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "UD.Number_Of_Siblings_Of (T.Child_Of (D, 1))" &
			INTEGER'IMAGE (INTEGER (UD.Number_Of_Siblings_Of (T.Child_Of (D, 1)))));
	exception
		when UD.Tree_Is_Root => DIRE (39, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (39, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (39, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (39, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (39, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (39, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "UD.Number_Of_Siblings_Of (A)" &
			INTEGER'IMAGE (INTEGER (UD.Number_Of_Siblings_Of (A))));
	exception
		when UD.Tree_Is_Root => DIRE (40, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (40, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (40, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (40, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (40, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (40, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "T.Item_Of (UD.Left_Sibling_Of (B))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Left_Sibling_Of (B)))));
	exception
		when UD.Tree_Is_Root => DIRE (41, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (41, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (41, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (41, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (41, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (41, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "T.Item_Of (UD.Right_Sibling_Of (B))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Right_Sibling_Of (B)))));
	exception
		when UD.Tree_Is_Root => DIRE (42, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (42, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (42, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (42, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (42, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (42, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "T.Is_Null (UD.Left_Sibling_Of (G)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Left_Sibling_Of (G))));
	exception
		when UD.Tree_Is_Root => DIRE (43, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (43, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (43, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (43, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (43, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (43, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "T.Is_Null (UD.Right_Sibling_Of (D)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Right_Sibling_Of (D))));
	exception
		when UD.Tree_Is_Root => DIRE (44, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (44, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (44, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (44, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (44, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (44, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "T.Item_Of (UD.Leftmost_Sibling_Of (D))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Leftmost_Sibling_Of (D)))));
	exception
		when UD.Tree_Is_Root => DIRE (45, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (45, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (45, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (45, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (45, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (45, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		DIRE (46, "T.Item_Of (UD.Rightmost_Sibling_Of (G))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Rightmost_Sibling_Of (G)))));
	exception
		when UD.Tree_Is_Root => DIRE (46, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (46, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (46, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (46, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (46, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (46, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "T.Item_Of (UD.Leftmost_Sibling_Of (G))" &
			INTEGER'IMAGE (INTEGER (T.Item_Of (UD.Leftmost_Sibling_Of (G)))));
	exception
		when UD.Tree_Is_Root => DIRE (47, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (47, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (47, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (47, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (47, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (47, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		DIRE (48, "T.Is_Null (UD.Left_Sibling_Of (A)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Left_Sibling_Of (A))));
	exception
		when UD.Tree_Is_Root => DIRE (48, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (48, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (48, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (48, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (48, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (48, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "T.Is_Null (UD.Rightmost_Sibling_Of (A)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Rightmost_Sibling_Of (A))));
	exception
		when UD.Tree_Is_Root => DIRE (49, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (49, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (49, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (49, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (49, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (49, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "T.Is_Null (UD.Right_Sibling_Of (T.Null_Tree)) " &
			BOOLEAN'IMAGE (T.Is_Null (UD.Right_Sibling_Of (T.Null_Tree))));
	exception
		when UD.Tree_Is_Root => DIRE (50, "exception TREE_IS_ROOT");
		when T.Tree_Is_Null => DIRE (50, "exception TREE_IS_NULL");
		when T.Not_At_Root => DIRE (50, "exception NOT_AT_ROOT");
		when T.Child_Error => DIRE (50, "exception CHILD_ERROR");
		when T.Tree_Is_Not_Null => DIRE (50, "exception TREE_IS_NOT_NULL");
		when T.Overflow => DIRE (50, "exception OVERFLOW");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U07 FIN");
end U07;
