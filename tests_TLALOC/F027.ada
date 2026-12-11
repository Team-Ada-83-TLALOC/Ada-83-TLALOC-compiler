with TEXT_IO, Bag_Simple_Sequential_Bounded_Managed_Iterator;
procedure F027 is
	-- B04 : Bag_Simple_Sequential_Bounded_Managed_Iterator
	TRACE : INTEGER := 0;
	VUS : INTEGER := 0;
	subtype PETIT is INTEGER range 0 .. 9;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	package I is new Bag_Simple_Sequential_Bounded_Managed_Iterator (
		Item => INTEGER);
	A, B, C : I.Bag (5);
	function HACHER (X : in INTEGER) return POSITIVE is
	begin
		return X mod 3 + 1;
	end HACHER;
	function IDENTITE (X : in INTEGER) return INTEGER is
	begin
		return X;
	end IDENTITE;
	procedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (INTEGER'IMAGE (PAS) & " " & TEXTE);
	end DIRE;
	procedure VOIR (The_Item : in INTEGER; The_Count : in POSITIVE; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 100 + The_Item * 10 + The_Count;
		Continue := TRUE;
	end VOIR;
	procedure VOIR_DEUX (The_Item : in INTEGER; The_Count : in POSITIVE; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 100 + The_Item * 10 + The_Count;
		VUS := VUS + 1;
		Continue := VUS < 2;
	end VOIR_DEUX;
	procedure PARCOURIR is new I.Iterate (VOIR);
	procedure PARCOURIR_DEUX is new I.Iterate (VOIR_DEUX);
begin
	begin
		DIRE (1, "Is_Empty " & BOOLEAN'IMAGE (I.Is_Empty (A)));
	exception
		when I.Overflow => DIRE (1, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (1, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (1, "exception CONSTRAINT_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (2, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (2, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (2, "exception CONSTRAINT_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		DIRE (3, "Unique_Extent_Of" & INTEGER'IMAGE (I.Unique_Extent_Of (A)));
	exception
		when I.Overflow => DIRE (3, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (3, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (3, "exception CONSTRAINT_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		I.Add (1, A);
		DIRE (4, "Add");
	exception
		when I.Overflow => DIRE (4, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (4, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (4, "exception CONSTRAINT_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		I.Add (2, A);
		DIRE (5, "Add");
	exception
		when I.Overflow => DIRE (5, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (5, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (5, "exception CONSTRAINT_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		I.Add (2, A);
		DIRE (6, "Add");
	exception
		when I.Overflow => DIRE (6, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (6, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (6, "exception CONSTRAINT_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		I.Add (3, A);
		DIRE (7, "Add");
	exception
		when I.Overflow => DIRE (7, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (7, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (7, "exception CONSTRAINT_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (8, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (8, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (8, "exception CONSTRAINT_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "Unique_Extent_Of" & INTEGER'IMAGE (I.Unique_Extent_Of (A)));
	exception
		when I.Overflow => DIRE (9, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (9, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (9, "exception CONSTRAINT_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "Number_Of" & INTEGER'IMAGE (I.Number_Of (2, A)));
	exception
		when I.Overflow => DIRE (10, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (10, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (10, "exception CONSTRAINT_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "Number_Of" & INTEGER'IMAGE (I.Number_Of (5, A)));
	exception
		when I.Overflow => DIRE (11, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (11, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (11, "exception CONSTRAINT_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "Is_A_Member " & BOOLEAN'IMAGE (I.Is_A_Member (3, A)));
	exception
		when I.Overflow => DIRE (12, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (12, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (12, "exception CONSTRAINT_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "Is_A_Member " & BOOLEAN'IMAGE (I.Is_A_Member (5, A)));
	exception
		when I.Overflow => DIRE (13, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (13, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (13, "exception CONSTRAINT_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (14, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (14, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (14, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (14, "exception CONSTRAINT_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		VUS := 0;
		PARCOURIR_DEUX (A);
		DIRE (15, "Iterate_2 A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (15, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (15, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (15, "exception CONSTRAINT_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		I.Copy (A, B);
		DIRE (16, "Copy");
	exception
		when I.Overflow => DIRE (16, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (16, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (16, "exception CONSTRAINT_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (17, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (17, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (17, "exception CONSTRAINT_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "Is_A_Subset " & BOOLEAN'IMAGE (I.Is_A_Subset (B, A)));
	exception
		when I.Overflow => DIRE (18, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (18, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (18, "exception CONSTRAINT_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "Is_A_Proper_Subset " & BOOLEAN'IMAGE (I.Is_A_Proper_Subset (B, A)));
	exception
		when I.Overflow => DIRE (19, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (19, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (19, "exception CONSTRAINT_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		I.Remove (2, B);
		DIRE (20, "Remove");
	exception
		when I.Overflow => DIRE (20, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (20, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (20, "exception CONSTRAINT_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "Number_Of" & INTEGER'IMAGE (I.Number_Of (2, B)));
	exception
		when I.Overflow => DIRE (21, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (21, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (21, "exception CONSTRAINT_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (B)));
	exception
		when I.Overflow => DIRE (22, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (22, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (22, "exception CONSTRAINT_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (23, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (23, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (23, "exception CONSTRAINT_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "Is_A_Subset " & BOOLEAN'IMAGE (I.Is_A_Subset (B, A)));
	exception
		when I.Overflow => DIRE (24, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (24, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (24, "exception CONSTRAINT_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "Is_A_Proper_Subset " & BOOLEAN'IMAGE (I.Is_A_Proper_Subset (B, A)));
	exception
		when I.Overflow => DIRE (25, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (25, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (25, "exception CONSTRAINT_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "Is_A_Subset " & BOOLEAN'IMAGE (I.Is_A_Subset (A, B)));
	exception
		when I.Overflow => DIRE (26, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (26, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (26, "exception CONSTRAINT_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		I.Remove (5, B);
		DIRE (27, "Remove");
	exception
		when I.Overflow => DIRE (27, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (27, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (27, "exception CONSTRAINT_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		I.Remove (1, B);
		DIRE (28, "Remove");
	exception
		when I.Overflow => DIRE (28, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (28, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (28, "exception CONSTRAINT_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		I.Add (4, B);
		DIRE (29, "Add");
	exception
		when I.Overflow => DIRE (29, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (29, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (29, "exception CONSTRAINT_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (30, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (30, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (30, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (30, "exception CONSTRAINT_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		I.Union (A, B, C);
		DIRE (31, "Union");
	exception
		when I.Overflow => DIRE (31, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (31, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (31, "exception CONSTRAINT_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (C)));
	exception
		when I.Overflow => DIRE (32, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (32, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (32, "exception CONSTRAINT_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "Unique_Extent_Of" & INTEGER'IMAGE (I.Unique_Extent_Of (C)));
	exception
		when I.Overflow => DIRE (33, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (33, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (33, "exception CONSTRAINT_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (C);
		DIRE (34, "Iterate C" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (34, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (34, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (34, "exception CONSTRAINT_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		I.Intersection (A, B, C);
		DIRE (35, "Intersection");
	exception
		when I.Overflow => DIRE (35, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (35, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (35, "exception CONSTRAINT_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		DIRE (36, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (C)));
	exception
		when I.Overflow => DIRE (36, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (36, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (36, "exception CONSTRAINT_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (C);
		DIRE (37, "Iterate C" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (37, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (37, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (37, "exception CONSTRAINT_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		I.Difference (A, B, C);
		DIRE (38, "Difference");
	exception
		when I.Overflow => DIRE (38, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (38, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (38, "exception CONSTRAINT_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (C)));
	exception
		when I.Overflow => DIRE (39, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (39, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (39, "exception CONSTRAINT_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (C);
		DIRE (40, "Iterate C" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (40, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (40, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (40, "exception CONSTRAINT_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		I.Difference (B, A, C);
		DIRE (41, "Difference");
	exception
		when I.Overflow => DIRE (41, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (41, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (41, "exception CONSTRAINT_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (C)));
	exception
		when I.Overflow => DIRE (42, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (42, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (42, "exception CONSTRAINT_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (C);
		DIRE (43, "Iterate C" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (43, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (43, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (43, "exception CONSTRAINT_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "Is_A_Subset " & BOOLEAN'IMAGE (I.Is_A_Subset (C, B)));
	exception
		when I.Overflow => DIRE (44, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (44, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (44, "exception CONSTRAINT_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		I.Add (5, A);
		DIRE (45, "Add");
	exception
		when I.Overflow => DIRE (45, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (45, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (45, "exception CONSTRAINT_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		I.Add (6, A);
		DIRE (46, "Add");
	exception
		when I.Overflow => DIRE (46, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (46, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (46, "exception CONSTRAINT_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		I.Add (7, A);
		DIRE (47, "Add");
	exception
		when I.Overflow => DIRE (47, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (47, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (47, "exception CONSTRAINT_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		I.Add (7, A);
		DIRE (48, "Add");
	exception
		when I.Overflow => DIRE (48, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (48, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (48, "exception CONSTRAINT_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (49, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (49, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (49, "exception CONSTRAINT_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "Unique_Extent_Of" & INTEGER'IMAGE (I.Unique_Extent_Of (A)));
	exception
		when I.Overflow => DIRE (50, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (50, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (50, "exception CONSTRAINT_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		I.Clear (A);
		DIRE (51, "Clear");
	exception
		when I.Overflow => DIRE (51, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (51, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (51, "exception CONSTRAINT_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		DIRE (52, "Is_Empty " & BOOLEAN'IMAGE (I.Is_Empty (A)));
	exception
		when I.Overflow => DIRE (52, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (52, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (52, "exception CONSTRAINT_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (53, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (53, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (53, "exception CONSTRAINT_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "Is_A_Subset " & BOOLEAN'IMAGE (I.Is_A_Subset (A, B)));
	exception
		when I.Overflow => DIRE (54, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (54, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (54, "exception CONSTRAINT_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		I.Remove (1, A);
		DIRE (55, "Remove");
	exception
		when I.Overflow => DIRE (55, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (55, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (55, "exception CONSTRAINT_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		I.Add (8, A);
		DIRE (56, "Add");
	exception
		when I.Overflow => DIRE (56, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (56, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (56, "exception CONSTRAINT_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "Is_A_Member " & BOOLEAN'IMAGE (I.Is_A_Member (8, A)));
	exception
		when I.Overflow => DIRE (57, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (57, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (57, "exception CONSTRAINT_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (58, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (58, "exception OVERFLOW");
		when I.Item_Is_Not_In_Bag => DIRE (58, "exception ITEM_IS_NOT_IN_BAG");
		when CONSTRAINT_ERROR => DIRE (58, "exception CONSTRAINT_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("F027 FIN");
end F027;
