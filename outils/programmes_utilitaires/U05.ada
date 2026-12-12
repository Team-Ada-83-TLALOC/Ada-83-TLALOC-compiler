with TEXT_IO, List_Double_Unbounded_Managed, List_Utilities_Double, List_Search;
procedure U05 is
	-- B04 : List_Utilities_Double List_Search List_Double_Unbounded_Managed
	package L is new List_Double_Unbounded_Managed (Item => INTEGER);
	package U is new List_Utilities_Double (
		Item => INTEGER,
		List => L.List,
		Clear => L.Clear,
		Construct => L.Construct,
		Swap_Tail => L.Swap_Tail,
		Is_Null => L.Is_Null,
		Tail_Of => L.Tail_Of,
		Predecessor_Of => L.Predecessor_Of);
	package S is new List_Search (
		Item => INTEGER,
		List => L.List,
		"=" => "=",
		Is_Null => L.Is_Null,
		Head_Of => L.Head_Of,
		Tail_Of => L.Tail_Of);
	A, B, C : L.List;
	function VL (X : in L.List) return INTEGER is
		P : L.List := X;
		N : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when L.Is_Null (P);
			N := N * 10 + L.Head_Of (P);
			P := L.Tail_Of (P);
		end loop;
		return N;
	end VL;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
begin
	begin
		U.Construct (U.Items'(1, 2, 3, 4), A);
		DIRE (1, "U.Construct (U.Items'(1, 2, 3, 4), A)");
	exception
		when U.Position_Error => DIRE (1, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (1, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (1, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (1, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (1, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (1, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (2, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (2, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (2, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (2, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (2, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (2, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "L.Length_Of (A)" &
			INTEGER'IMAGE (INTEGER (L.Length_Of (A))));
	exception
		when U.Position_Error => DIRE (3, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (3, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (3, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (3, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (3, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (3, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "VL (U.Foot_Of (A))" &
			INTEGER'IMAGE (INTEGER (VL (U.Foot_Of (A)))));
	exception
		when U.Position_Error => DIRE (4, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (4, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (4, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (4, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (4, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (4, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "S.Position_Of (3, A)" &
			INTEGER'IMAGE (INTEGER (S.Position_Of (3, A))));
	exception
		when U.Position_Error => DIRE (5, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (5, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (5, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (5, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (5, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (5, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "S.Position_Of (9, A)" &
			INTEGER'IMAGE (INTEGER (S.Position_Of (9, A))));
	exception
		when U.Position_Error => DIRE (6, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (6, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (6, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (6, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (6, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (6, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "VL (S.Location_Of (THE_ITEM => 4, IN_THE_LIST => A))" &
			INTEGER'IMAGE (INTEGER (VL (S.Location_Of (THE_ITEM => 4, IN_THE_LIST => A)))));
	exception
		when U.Position_Error => DIRE (7, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (7, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (7, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (7, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (7, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (7, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "VL (S.Location_Of (THE_POSITION => 5, IN_THE_LIST => A))" &
			INTEGER'IMAGE (INTEGER (VL (S.Location_Of (THE_POSITION => 5, IN_THE_LIST => A)))));
	exception
		when U.Position_Error => DIRE (8, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (8, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (8, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (8, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (8, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (8, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "VL (S.Location_Of (THE_ITEM => 7, IN_THE_LIST => A))" &
			INTEGER'IMAGE (INTEGER (VL (S.Location_Of (THE_ITEM => 7, IN_THE_LIST => A)))));
	exception
		when U.Position_Error => DIRE (9, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (9, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (9, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (9, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (9, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (9, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		U.Insert (9, A, 2);
		DIRE (10, "U.Insert (9, A, 2)");
	exception
		when U.Position_Error => DIRE (10, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (10, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (10, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (10, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (10, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (10, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (11, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (11, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (11, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (11, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (11, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (11, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		U.Insert (8, A);
		DIRE (12, "U.Insert (8, A)");
	exception
		when U.Position_Error => DIRE (12, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (12, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (12, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (12, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (12, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (12, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (13, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (13, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (13, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (13, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (13, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (13, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		U.Remove_Item (A, 3);
		DIRE (14, "U.Remove_Item (A, 3)");
	exception
		when U.Position_Error => DIRE (14, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (14, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (14, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (14, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (14, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (14, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (15, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (15, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (15, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (15, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (15, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (15, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		U.Remove_Item (A, 1);
		DIRE (16, "U.Remove_Item (A, 1)");
	exception
		when U.Position_Error => DIRE (16, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (16, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (16, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (16, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (16, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (16, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (17, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (17, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (17, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (17, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (17, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (17, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		U.Remove_Item (A, 9);
		DIRE (18, "U.Remove_Item (A, 9)");
	exception
		when U.Position_Error => DIRE (18, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (18, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (18, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (18, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (18, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (18, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (19, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (19, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (19, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (19, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (19, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (19, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		U.Split (A, 3, B);
		DIRE (20, "U.Split (A, 3, B)");
	exception
		when U.Position_Error => DIRE (20, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (20, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (20, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (20, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (20, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (20, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (21, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (21, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (21, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (21, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (21, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (21, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "VL (B)" &
			INTEGER'IMAGE (INTEGER (VL (B))));
	exception
		when U.Position_Error => DIRE (22, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (22, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (22, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (22, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (22, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (22, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		U.Construct (U.Items'(5, 6), C);
		DIRE (23, "U.Construct (U.Items'(5, 6), C)");
	exception
		when U.Position_Error => DIRE (23, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (23, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (23, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (23, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (23, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (23, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		U.Construct (C, A);
		DIRE (24, "U.Construct (C, A)");
	exception
		when U.Position_Error => DIRE (24, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (24, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (24, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (24, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (24, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (24, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (25, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (25, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (25, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (25, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (25, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (25, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		U.Insert (B, A, 1);
		DIRE (26, "U.Insert (B, A, 1)");
	exception
		when U.Position_Error => DIRE (26, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (26, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (26, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (26, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (26, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (26, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (27, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (27, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (27, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (27, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (27, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (27, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "L.Length_Of (A)" &
			INTEGER'IMAGE (INTEGER (L.Length_Of (A))));
	exception
		when U.Position_Error => DIRE (28, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (28, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (28, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (28, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (28, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (28, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		B := L.Null_List;
		DIRE (29, "B := L.Null_List");
	exception
		when U.Position_Error => DIRE (29, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (29, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (29, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (29, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (29, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (29, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		U.Construct (U.Items'(1 => 7), B);
		DIRE (30, "U.Construct (U.Items'(1 => 7), B)");
	exception
		when U.Position_Error => DIRE (30, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (30, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (30, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (30, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (30, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (30, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		U.Insert (B, A);
		DIRE (31, "U.Insert (B, A)");
	exception
		when U.Position_Error => DIRE (31, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (31, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (31, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (31, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (31, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (31, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "VL (A)" &
			INTEGER'IMAGE (INTEGER (VL (A))));
	exception
		when U.Position_Error => DIRE (32, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (32, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (32, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (32, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (32, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (32, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		U.Insert (0, A, 20);
		DIRE (33, "U.Insert (0, A, 20)");
	exception
		when U.Position_Error => DIRE (33, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (33, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (33, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (33, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (33, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (33, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		U.Split (A, 20, B);
		DIRE (34, "U.Split (A, 20, B)");
	exception
		when U.Position_Error => DIRE (34, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (34, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (34, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (34, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (34, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (34, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "VL (U.Foot_Of (L.Null_List))" &
			INTEGER'IMAGE (INTEGER (VL (U.Foot_Of (L.Null_List)))));
	exception
		when U.Position_Error => DIRE (35, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (35, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (35, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (35, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (35, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (35, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "S.Position_Of (7, A)" &
			INTEGER'IMAGE (INTEGER (S.Position_Of (7, A))));
	exception
		when U.Position_Error => DIRE (36, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (36, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (36, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (36, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (36, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (36, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "S.Position_Of (1, L.Null_List)" &
			INTEGER'IMAGE (INTEGER (S.Position_Of (1, L.Null_List))));
	exception
		when U.Position_Error => DIRE (37, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (37, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (37, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (37, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (37, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (37, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "VL (S.Location_Of (THE_POSITION => 1, IN_THE_LIST => L.Null_List))" &
			INTEGER'IMAGE (INTEGER (VL (S.Location_Of (THE_POSITION => 1, IN_THE_LIST => L.Null_List)))));
	exception
		when U.Position_Error => DIRE (38, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (38, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (38, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (38, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (38, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (38, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		B := L.Tail_Of (L.Tail_Of (A));
		DIRE (39, "B := L.Tail_Of (L.Tail_Of (A))");
	exception
		when U.Position_Error => DIRE (39, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (39, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (39, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (39, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (39, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (39, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "U.Is_Head (B) " &
			BOOLEAN'IMAGE (U.Is_Head (B)));
	exception
		when U.Position_Error => DIRE (40, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (40, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (40, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (40, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (40, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (40, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "U.Is_Head (A) " &
			BOOLEAN'IMAGE (U.Is_Head (A)));
	exception
		when U.Position_Error => DIRE (41, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (41, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (41, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (41, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (41, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (41, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "VL (U.Head_Of (B))" &
			INTEGER'IMAGE (INTEGER (VL (U.Head_Of (B)))));
	exception
		when U.Position_Error => DIRE (42, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (42, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (42, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (42, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (42, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (42, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "VL (U.Head_Of (L.Null_List))" &
			INTEGER'IMAGE (INTEGER (VL (U.Head_Of (L.Null_List)))));
	exception
		when U.Position_Error => DIRE (43, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (43, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (43, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (43, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (43, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (43, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "U.Is_Head (L.Null_List) " &
			BOOLEAN'IMAGE (U.Is_Head (L.Null_List)));
	exception
		when U.Position_Error => DIRE (44, "exception POSITION_ERROR");
		when S.Position_Error => DIRE (44, "exception POSITION_ERROR");
		when S.Item_Not_Found => DIRE (44, "exception ITEM_NOT_FOUND");
		when L.List_Is_Null => DIRE (44, "exception LIST_IS_NULL");
		when L.Overflow => DIRE (44, "exception OVERFLOW");
		when L.Not_At_Head => DIRE (44, "exception NOT_AT_HEAD");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("U05 FIN");
end U05;
