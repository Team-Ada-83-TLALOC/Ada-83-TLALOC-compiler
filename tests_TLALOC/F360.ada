with TEXT_IO, Ring_Guarded_Bounded_Managed_Iterator;
procedure F360 is
	-- B04 : Ring_Guarded_Bounded_Managed_Iterator
	TRACE : INTEGER := 0;
	VUS : INTEGER := 0;
	subtype PETIT is INTEGER range 0 .. 9;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	package I is new Ring_Guarded_Bounded_Managed_Iterator (
		Item => INTEGER);
	A, B, C : I.Ring (5);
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
	procedure VOIR (The_Item : in INTEGER; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + The_Item;
		Continue := TRUE;
	end VOIR;
	procedure VOIR_DEUX (The_Item : in INTEGER; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + The_Item;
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
		when I.Underflow => DIRE (1, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (1, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (1, "exception CONSTRAINT_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (2, "exception OVERFLOW");
		when I.Underflow => DIRE (2, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (2, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (2, "exception CONSTRAINT_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		I.Seize (A);
		DIRE (3, "Seize");
	exception
		when I.Overflow => DIRE (3, "exception OVERFLOW");
		when I.Underflow => DIRE (3, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (3, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (3, "exception CONSTRAINT_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		I.Release (A);
		DIRE (4, "Release");
	exception
		when I.Overflow => DIRE (4, "exception OVERFLOW");
		when I.Underflow => DIRE (4, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (4, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (4, "exception CONSTRAINT_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		I.Insert (1, A);
		DIRE (5, "Insert");
	exception
		when I.Overflow => DIRE (5, "exception OVERFLOW");
		when I.Underflow => DIRE (5, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (5, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (5, "exception CONSTRAINT_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (6, "exception OVERFLOW");
		when I.Underflow => DIRE (6, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (6, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (6, "exception CONSTRAINT_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		I.Insert (2, A);
		DIRE (7, "Insert");
	exception
		when I.Overflow => DIRE (7, "exception OVERFLOW");
		when I.Underflow => DIRE (7, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (7, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (7, "exception CONSTRAINT_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		I.Insert (3, A);
		DIRE (8, "Insert");
	exception
		when I.Overflow => DIRE (8, "exception OVERFLOW");
		when I.Underflow => DIRE (8, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (8, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (8, "exception CONSTRAINT_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (9, "exception OVERFLOW");
		when I.Underflow => DIRE (9, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (9, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (9, "exception CONSTRAINT_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (10, "exception OVERFLOW");
		when I.Underflow => DIRE (10, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (10, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (10, "exception CONSTRAINT_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (11, "exception OVERFLOW");
		when I.Underflow => DIRE (11, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (11, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (11, "exception CONSTRAINT_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (12, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (12, "exception OVERFLOW");
		when I.Underflow => DIRE (12, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (12, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (12, "exception CONSTRAINT_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		VUS := 0;
		PARCOURIR_DEUX (A);
		DIRE (13, "Iterate_2 A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (13, "exception OVERFLOW");
		when I.Underflow => DIRE (13, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (13, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (13, "exception CONSTRAINT_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		I.Rotate (A, I.Forward);
		DIRE (14, "Rotate");
	exception
		when I.Overflow => DIRE (14, "exception OVERFLOW");
		when I.Underflow => DIRE (14, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (14, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (14, "exception CONSTRAINT_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (15, "exception OVERFLOW");
		when I.Underflow => DIRE (15, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (15, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (15, "exception CONSTRAINT_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (16, "exception OVERFLOW");
		when I.Underflow => DIRE (16, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (16, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (16, "exception CONSTRAINT_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		I.Mark (A);
		DIRE (17, "Mark");
	exception
		when I.Overflow => DIRE (17, "exception OVERFLOW");
		when I.Underflow => DIRE (17, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (17, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (17, "exception CONSTRAINT_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (18, "exception OVERFLOW");
		when I.Underflow => DIRE (18, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (18, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (18, "exception CONSTRAINT_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		I.Rotate (A, I.Backward);
		DIRE (19, "Rotate");
	exception
		when I.Overflow => DIRE (19, "exception OVERFLOW");
		when I.Underflow => DIRE (19, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (19, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (19, "exception CONSTRAINT_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (20, "exception OVERFLOW");
		when I.Underflow => DIRE (20, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (20, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (20, "exception CONSTRAINT_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		I.Rotate (A, I.Backward);
		DIRE (21, "Rotate");
	exception
		when I.Overflow => DIRE (21, "exception OVERFLOW");
		when I.Underflow => DIRE (21, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (21, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (21, "exception CONSTRAINT_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (22, "exception OVERFLOW");
		when I.Underflow => DIRE (22, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (22, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (22, "exception CONSTRAINT_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (23, "exception OVERFLOW");
		when I.Underflow => DIRE (23, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (23, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (23, "exception CONSTRAINT_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (24, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (24, "exception OVERFLOW");
		when I.Underflow => DIRE (24, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (24, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (24, "exception CONSTRAINT_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		I.Copy (A, B);
		DIRE (25, "Copy");
	exception
		when I.Overflow => DIRE (25, "exception OVERFLOW");
		when I.Underflow => DIRE (25, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (25, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (25, "exception CONSTRAINT_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (26, "exception OVERFLOW");
		when I.Underflow => DIRE (26, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (26, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (26, "exception CONSTRAINT_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "Top_Of" & INTEGER'IMAGE (I.Top_Of (B)));
	exception
		when I.Overflow => DIRE (27, "exception OVERFLOW");
		when I.Underflow => DIRE (27, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (27, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (27, "exception CONSTRAINT_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (B)));
	exception
		when I.Overflow => DIRE (28, "exception OVERFLOW");
		when I.Underflow => DIRE (28, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (28, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (28, "exception CONSTRAINT_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		I.Rotate_To_Mark (A);
		DIRE (29, "Rotate_To_Mark");
	exception
		when I.Overflow => DIRE (29, "exception OVERFLOW");
		when I.Underflow => DIRE (29, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (29, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (29, "exception CONSTRAINT_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		DIRE (30, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (30, "exception OVERFLOW");
		when I.Underflow => DIRE (30, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (30, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (30, "exception CONSTRAINT_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (31, "exception OVERFLOW");
		when I.Underflow => DIRE (31, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (31, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (31, "exception CONSTRAINT_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (32, "exception OVERFLOW");
		when I.Underflow => DIRE (32, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (32, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (32, "exception CONSTRAINT_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		I.Pop (B);
		DIRE (33, "Pop");
	exception
		when I.Overflow => DIRE (33, "exception OVERFLOW");
		when I.Underflow => DIRE (33, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (33, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (33, "exception CONSTRAINT_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (B)));
	exception
		when I.Overflow => DIRE (34, "exception OVERFLOW");
		when I.Underflow => DIRE (34, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (34, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (34, "exception CONSTRAINT_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "Top_Of" & INTEGER'IMAGE (I.Top_Of (B)));
	exception
		when I.Overflow => DIRE (35, "exception OVERFLOW");
		when I.Underflow => DIRE (35, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (35, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (35, "exception CONSTRAINT_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (36, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (36, "exception OVERFLOW");
		when I.Underflow => DIRE (36, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (36, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (36, "exception CONSTRAINT_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (37, "exception OVERFLOW");
		when I.Underflow => DIRE (37, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (37, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (37, "exception CONSTRAINT_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		I.Insert (4, A);
		DIRE (38, "Insert");
	exception
		when I.Overflow => DIRE (38, "exception OVERFLOW");
		when I.Underflow => DIRE (38, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (38, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (38, "exception CONSTRAINT_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		I.Insert (5, A);
		DIRE (39, "Insert");
	exception
		when I.Overflow => DIRE (39, "exception OVERFLOW");
		when I.Underflow => DIRE (39, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (39, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (39, "exception CONSTRAINT_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		I.Insert (6, A);
		DIRE (40, "Insert");
	exception
		when I.Overflow => DIRE (40, "exception OVERFLOW");
		when I.Underflow => DIRE (40, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (40, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (40, "exception CONSTRAINT_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (41, "exception OVERFLOW");
		when I.Underflow => DIRE (41, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (41, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (41, "exception CONSTRAINT_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (42, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (42, "exception OVERFLOW");
		when I.Underflow => DIRE (42, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (42, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (42, "exception CONSTRAINT_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (43, "Pop");
	exception
		when I.Overflow => DIRE (43, "exception OVERFLOW");
		when I.Underflow => DIRE (43, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (43, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (43, "exception CONSTRAINT_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (44, "Pop");
	exception
		when I.Overflow => DIRE (44, "exception OVERFLOW");
		when I.Underflow => DIRE (44, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (44, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (44, "exception CONSTRAINT_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (45, "Pop");
	exception
		when I.Overflow => DIRE (45, "exception OVERFLOW");
		when I.Underflow => DIRE (45, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (45, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (45, "exception CONSTRAINT_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (46, "Pop");
	exception
		when I.Overflow => DIRE (46, "exception OVERFLOW");
		when I.Underflow => DIRE (46, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (46, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (46, "exception CONSTRAINT_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (47, "Pop");
	exception
		when I.Overflow => DIRE (47, "exception OVERFLOW");
		when I.Underflow => DIRE (47, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (47, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (47, "exception CONSTRAINT_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (48, "Pop");
	exception
		when I.Overflow => DIRE (48, "exception OVERFLOW");
		when I.Underflow => DIRE (48, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (48, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (48, "exception CONSTRAINT_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (49, "Pop");
	exception
		when I.Overflow => DIRE (49, "exception OVERFLOW");
		when I.Underflow => DIRE (49, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (49, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (49, "exception CONSTRAINT_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		DIRE (50, "Top_Of" & INTEGER'IMAGE (I.Top_Of (A)));
	exception
		when I.Overflow => DIRE (50, "exception OVERFLOW");
		when I.Underflow => DIRE (50, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (50, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (50, "exception CONSTRAINT_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		I.Rotate (A, I.Forward);
		DIRE (51, "Rotate");
	exception
		when I.Overflow => DIRE (51, "exception OVERFLOW");
		when I.Underflow => DIRE (51, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (51, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (51, "exception CONSTRAINT_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		I.Rotate_To_Mark (A);
		DIRE (52, "Rotate_To_Mark");
	exception
		when I.Overflow => DIRE (52, "exception OVERFLOW");
		when I.Underflow => DIRE (52, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (52, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (52, "exception CONSTRAINT_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		DIRE (53, "At_Mark " & BOOLEAN'IMAGE (I.At_Mark (A)));
	exception
		when I.Overflow => DIRE (53, "exception OVERFLOW");
		when I.Underflow => DIRE (53, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (53, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (53, "exception CONSTRAINT_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		DIRE (54, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (54, "exception OVERFLOW");
		when I.Underflow => DIRE (54, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (54, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (54, "exception CONSTRAINT_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		I.Clear (B);
		DIRE (55, "Clear");
	exception
		when I.Overflow => DIRE (55, "exception OVERFLOW");
		when I.Underflow => DIRE (55, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (55, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (55, "exception CONSTRAINT_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "Is_Empty " & BOOLEAN'IMAGE (I.Is_Empty (B)));
	exception
		when I.Overflow => DIRE (56, "exception OVERFLOW");
		when I.Underflow => DIRE (56, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (56, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (56, "exception CONSTRAINT_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (57, "exception OVERFLOW");
		when I.Underflow => DIRE (57, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (57, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (57, "exception CONSTRAINT_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		I.Insert (7, B);
		DIRE (58, "Insert");
	exception
		when I.Overflow => DIRE (58, "exception OVERFLOW");
		when I.Underflow => DIRE (58, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (58, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (58, "exception CONSTRAINT_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		DIRE (59, "Top_Of" & INTEGER'IMAGE (I.Top_Of (B)));
	exception
		when I.Overflow => DIRE (59, "exception OVERFLOW");
		when I.Underflow => DIRE (59, "exception UNDERFLOW");
		when I.Rotate_Error => DIRE (59, "exception ROTATE_ERROR");
		when CONSTRAINT_ERROR => DIRE (59, "exception CONSTRAINT_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("F360 FIN");
end F360;
