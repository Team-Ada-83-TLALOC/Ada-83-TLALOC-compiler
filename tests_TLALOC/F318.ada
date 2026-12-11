with TEXT_IO, Queue_Priority_Balking_Sequential_Bounded_Managed_Iterator;
procedure F318 is
	-- B04 : Queue_Priority_Balking_Sequential_Bounded_Managed_Iterator
	TRACE : INTEGER := 0;
	VUS : INTEGER := 0;
	subtype PETIT is INTEGER range 0 .. 9;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	package I is new Queue_Priority_Balking_Sequential_Bounded_Managed_Iterator (
		Item => INTEGER,
		Priority => INTEGER,
		Priority_Of => IDENTITE,
		"<=" => "<=");
	A, B, C : I.Queue (5);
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
		when I.Position_Error => DIRE (1, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (1, "exception CONSTRAINT_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "Length_Of" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (2, "exception OVERFLOW");
		when I.Underflow => DIRE (2, "exception UNDERFLOW");
		when I.Position_Error => DIRE (2, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (2, "exception CONSTRAINT_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		I.Add (3, A);
		DIRE (3, "Add");
	exception
		when I.Overflow => DIRE (3, "exception OVERFLOW");
		when I.Underflow => DIRE (3, "exception UNDERFLOW");
		when I.Position_Error => DIRE (3, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (3, "exception CONSTRAINT_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		I.Add (1, A);
		DIRE (4, "Add");
	exception
		when I.Overflow => DIRE (4, "exception OVERFLOW");
		when I.Underflow => DIRE (4, "exception UNDERFLOW");
		when I.Position_Error => DIRE (4, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (4, "exception CONSTRAINT_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		I.Add (2, A);
		DIRE (5, "Add");
	exception
		when I.Overflow => DIRE (5, "exception OVERFLOW");
		when I.Underflow => DIRE (5, "exception UNDERFLOW");
		when I.Position_Error => DIRE (5, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (5, "exception CONSTRAINT_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "Length_Of" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (6, "exception OVERFLOW");
		when I.Underflow => DIRE (6, "exception UNDERFLOW");
		when I.Position_Error => DIRE (6, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (6, "exception CONSTRAINT_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "Front_Of" & INTEGER'IMAGE (I.Front_Of (A)));
	exception
		when I.Overflow => DIRE (7, "exception OVERFLOW");
		when I.Underflow => DIRE (7, "exception UNDERFLOW");
		when I.Position_Error => DIRE (7, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (7, "exception CONSTRAINT_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (8, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (8, "exception OVERFLOW");
		when I.Underflow => DIRE (8, "exception UNDERFLOW");
		when I.Position_Error => DIRE (8, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (8, "exception CONSTRAINT_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		VUS := 0;
		PARCOURIR_DEUX (A);
		DIRE (9, "Iterate_2 A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (9, "exception OVERFLOW");
		when I.Underflow => DIRE (9, "exception UNDERFLOW");
		when I.Position_Error => DIRE (9, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (9, "exception CONSTRAINT_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "Position_Of" & INTEGER'IMAGE (I.Position_Of (2, A)));
	exception
		when I.Overflow => DIRE (10, "exception OVERFLOW");
		when I.Underflow => DIRE (10, "exception UNDERFLOW");
		when I.Position_Error => DIRE (10, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (10, "exception CONSTRAINT_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "Position_Of" & INTEGER'IMAGE (I.Position_Of (8, A)));
	exception
		when I.Overflow => DIRE (11, "exception OVERFLOW");
		when I.Underflow => DIRE (11, "exception UNDERFLOW");
		when I.Position_Error => DIRE (11, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (11, "exception CONSTRAINT_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		I.Copy (A, B);
		DIRE (12, "Copy");
	exception
		when I.Overflow => DIRE (12, "exception OVERFLOW");
		when I.Underflow => DIRE (12, "exception UNDERFLOW");
		when I.Position_Error => DIRE (12, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (12, "exception CONSTRAINT_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		DIRE (13, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (13, "exception OVERFLOW");
		when I.Underflow => DIRE (13, "exception UNDERFLOW");
		when I.Position_Error => DIRE (13, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (13, "exception CONSTRAINT_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		I.Pop (B);
		DIRE (14, "Pop");
	exception
		when I.Overflow => DIRE (14, "exception OVERFLOW");
		when I.Underflow => DIRE (14, "exception UNDERFLOW");
		when I.Position_Error => DIRE (14, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (14, "exception CONSTRAINT_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (15, "exception OVERFLOW");
		when I.Underflow => DIRE (15, "exception UNDERFLOW");
		when I.Position_Error => DIRE (15, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (15, "exception CONSTRAINT_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "Front_Of" & INTEGER'IMAGE (I.Front_Of (B)));
	exception
		when I.Overflow => DIRE (16, "exception OVERFLOW");
		when I.Underflow => DIRE (16, "exception UNDERFLOW");
		when I.Position_Error => DIRE (16, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (16, "exception CONSTRAINT_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "Length_Of" & INTEGER'IMAGE (I.Length_Of (B)));
	exception
		when I.Overflow => DIRE (17, "exception OVERFLOW");
		when I.Underflow => DIRE (17, "exception UNDERFLOW");
		when I.Position_Error => DIRE (17, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (17, "exception CONSTRAINT_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (18, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (18, "exception OVERFLOW");
		when I.Underflow => DIRE (18, "exception UNDERFLOW");
		when I.Position_Error => DIRE (18, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (18, "exception CONSTRAINT_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		I.Add (1, A);
		DIRE (19, "Add");
	exception
		when I.Overflow => DIRE (19, "exception OVERFLOW");
		when I.Underflow => DIRE (19, "exception UNDERFLOW");
		when I.Position_Error => DIRE (19, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (19, "exception CONSTRAINT_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		I.Add (5, A);
		DIRE (20, "Add");
	exception
		when I.Overflow => DIRE (20, "exception OVERFLOW");
		when I.Underflow => DIRE (20, "exception UNDERFLOW");
		when I.Position_Error => DIRE (20, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (20, "exception CONSTRAINT_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		I.Add (4, A);
		DIRE (21, "Add");
	exception
		when I.Overflow => DIRE (21, "exception OVERFLOW");
		when I.Underflow => DIRE (21, "exception UNDERFLOW");
		when I.Position_Error => DIRE (21, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (21, "exception CONSTRAINT_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "Length_Of" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (22, "exception OVERFLOW");
		when I.Underflow => DIRE (22, "exception UNDERFLOW");
		when I.Position_Error => DIRE (22, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (22, "exception CONSTRAINT_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (23, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (23, "exception OVERFLOW");
		when I.Underflow => DIRE (23, "exception UNDERFLOW");
		when I.Position_Error => DIRE (23, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (23, "exception CONSTRAINT_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		I.Remove_Item (A, 2);
		DIRE (24, "Remove_Item");
	exception
		when I.Overflow => DIRE (24, "exception OVERFLOW");
		when I.Underflow => DIRE (24, "exception UNDERFLOW");
		when I.Position_Error => DIRE (24, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (24, "exception CONSTRAINT_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (25, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (25, "exception OVERFLOW");
		when I.Underflow => DIRE (25, "exception UNDERFLOW");
		when I.Position_Error => DIRE (25, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (25, "exception CONSTRAINT_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		I.Remove_Item (A, 9);
		DIRE (26, "Remove_Item");
	exception
		when I.Overflow => DIRE (26, "exception OVERFLOW");
		when I.Underflow => DIRE (26, "exception UNDERFLOW");
		when I.Position_Error => DIRE (26, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (26, "exception CONSTRAINT_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		I.Remove_Item (A, 1);
		DIRE (27, "Remove_Item");
	exception
		when I.Overflow => DIRE (27, "exception OVERFLOW");
		when I.Underflow => DIRE (27, "exception UNDERFLOW");
		when I.Position_Error => DIRE (27, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (27, "exception CONSTRAINT_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (28, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (28, "exception OVERFLOW");
		when I.Underflow => DIRE (28, "exception UNDERFLOW");
		when I.Position_Error => DIRE (28, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (28, "exception CONSTRAINT_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "Position_Of" & INTEGER'IMAGE (I.Position_Of (1, A)));
	exception
		when I.Overflow => DIRE (29, "exception OVERFLOW");
		when I.Underflow => DIRE (29, "exception UNDERFLOW");
		when I.Position_Error => DIRE (29, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (29, "exception CONSTRAINT_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (30, "Pop");
	exception
		when I.Overflow => DIRE (30, "exception OVERFLOW");
		when I.Underflow => DIRE (30, "exception UNDERFLOW");
		when I.Position_Error => DIRE (30, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (30, "exception CONSTRAINT_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "Front_Of" & INTEGER'IMAGE (I.Front_Of (A)));
	exception
		when I.Overflow => DIRE (31, "exception OVERFLOW");
		when I.Underflow => DIRE (31, "exception UNDERFLOW");
		when I.Position_Error => DIRE (31, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (31, "exception CONSTRAINT_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (32, "Pop");
	exception
		when I.Overflow => DIRE (32, "exception OVERFLOW");
		when I.Underflow => DIRE (32, "exception UNDERFLOW");
		when I.Position_Error => DIRE (32, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (32, "exception CONSTRAINT_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (33, "Pop");
	exception
		when I.Overflow => DIRE (33, "exception OVERFLOW");
		when I.Underflow => DIRE (33, "exception UNDERFLOW");
		when I.Position_Error => DIRE (33, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (33, "exception CONSTRAINT_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (34, "Pop");
	exception
		when I.Overflow => DIRE (34, "exception OVERFLOW");
		when I.Underflow => DIRE (34, "exception UNDERFLOW");
		when I.Position_Error => DIRE (34, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (34, "exception CONSTRAINT_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (35, "Pop");
	exception
		when I.Overflow => DIRE (35, "exception OVERFLOW");
		when I.Underflow => DIRE (35, "exception UNDERFLOW");
		when I.Position_Error => DIRE (35, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (35, "exception CONSTRAINT_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		I.Pop (A);
		DIRE (36, "Pop");
	exception
		when I.Overflow => DIRE (36, "exception OVERFLOW");
		when I.Underflow => DIRE (36, "exception UNDERFLOW");
		when I.Position_Error => DIRE (36, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (36, "exception CONSTRAINT_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "Front_Of" & INTEGER'IMAGE (I.Front_Of (A)));
	exception
		when I.Overflow => DIRE (37, "exception OVERFLOW");
		when I.Underflow => DIRE (37, "exception UNDERFLOW");
		when I.Position_Error => DIRE (37, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (37, "exception CONSTRAINT_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "Length_Of" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (38, "exception OVERFLOW");
		when I.Underflow => DIRE (38, "exception UNDERFLOW");
		when I.Position_Error => DIRE (38, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (38, "exception CONSTRAINT_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		I.Clear (B);
		DIRE (39, "Clear");
	exception
		when I.Overflow => DIRE (39, "exception OVERFLOW");
		when I.Underflow => DIRE (39, "exception UNDERFLOW");
		when I.Position_Error => DIRE (39, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (39, "exception CONSTRAINT_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "Is_Empty " & BOOLEAN'IMAGE (I.Is_Empty (B)));
	exception
		when I.Overflow => DIRE (40, "exception OVERFLOW");
		when I.Underflow => DIRE (40, "exception UNDERFLOW");
		when I.Position_Error => DIRE (40, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (40, "exception CONSTRAINT_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (41, "exception OVERFLOW");
		when I.Underflow => DIRE (41, "exception UNDERFLOW");
		when I.Position_Error => DIRE (41, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (41, "exception CONSTRAINT_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		I.Add (7, B);
		DIRE (42, "Add");
	exception
		when I.Overflow => DIRE (42, "exception OVERFLOW");
		when I.Underflow => DIRE (42, "exception UNDERFLOW");
		when I.Position_Error => DIRE (42, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (42, "exception CONSTRAINT_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "Front_Of" & INTEGER'IMAGE (I.Front_Of (B)));
	exception
		when I.Overflow => DIRE (43, "exception OVERFLOW");
		when I.Underflow => DIRE (43, "exception UNDERFLOW");
		when I.Position_Error => DIRE (43, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR => DIRE (43, "exception CONSTRAINT_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("F318 FIN");
end F318;
