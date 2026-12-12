with TEXT_IO, String_Sequential_Bounded_Managed_Iterator;
procedure F466 is
	-- B04 : String_Sequential_Bounded_Managed_Iterator
	TRACE : INTEGER := 0;
	VUS : INTEGER := 0;
	subtype PETIT is INTEGER range 0 .. 9;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	type SOUS is array (POSITIVE range <>) of INTEGER;
	type TAB is array (PETIT range <>) of INTEGER;
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;
	package I is new String_Sequential_Bounded_Managed_Iterator (
		Item => INTEGER,
		Substring => SOUS,
		"<" => "<");
	A, B, C : I.String (8);
	function BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is
	begin
		return (X / 2 ** (N - 1)) mod 2 = 1;
	end BIT;
	function NS (X : in SOUS) return INTEGER is
		S : INTEGER := 0;
	begin
		for K in X'RANGE loop
			S := S * 10 + X (K);
		end loop;
		return S;
	end NS;
	function NT (X : in TAB) return INTEGER is
		S : INTEGER := 0;
	begin
		for K in X'RANGE loop
			S := S * 10 + X (K);
		end loop;
		return S;
	end NT;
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
		DIRE (1, "I.Is_Null (A) " & BOOLEAN'IMAGE (I.Is_Null (A)));
	exception
		when I.Overflow => DIRE (1, "exception OVERFLOW");
		when I.Position_Error => DIRE (1, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (1, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "I.Length_Of (A)" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (2, "exception OVERFLOW");
		when I.Position_Error => DIRE (2, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (2, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		I.Copy (SOUS'(1, 2, 3), A);
		DIRE (3, "I.Copy (SOUS'(1, 2, 3), A)");
	exception
		when I.Overflow => DIRE (3, "exception OVERFLOW");
		when I.Position_Error => DIRE (3, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (3, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		DIRE (4, "I.Length_Of (A)" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (4, "exception OVERFLOW");
		when I.Position_Error => DIRE (4, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (4, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		DIRE (5, "I.Item_Of (A, 2)" & INTEGER'IMAGE (I.Item_Of (A, 2)));
	exception
		when I.Overflow => DIRE (5, "exception OVERFLOW");
		when I.Position_Error => DIRE (5, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (5, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		DIRE (6, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (6, "exception OVERFLOW");
		when I.Position_Error => DIRE (6, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (6, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "I.Is_Null (A) " & BOOLEAN'IMAGE (I.Is_Null (A)));
	exception
		when I.Overflow => DIRE (7, "exception OVERFLOW");
		when I.Position_Error => DIRE (7, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (7, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (8, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (8, "exception OVERFLOW");
		when I.Position_Error => DIRE (8, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (8, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		VUS := 0;
		PARCOURIR_DEUX (A);
		DIRE (9, "Iterate_2 A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (9, "exception OVERFLOW");
		when I.Position_Error => DIRE (9, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (9, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		I.Copy (A, B);
		DIRE (10, "I.Copy (A, B)");
	exception
		when I.Overflow => DIRE (10, "exception OVERFLOW");
		when I.Position_Error => DIRE (10, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (10, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "I.Is_Equal (A, B) " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (11, "exception OVERFLOW");
		when I.Position_Error => DIRE (11, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (11, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		DIRE (12, "I.Substring_Of (B)" & INTEGER'IMAGE (NS (I.Substring_Of (B))));
	exception
		when I.Overflow => DIRE (12, "exception OVERFLOW");
		when I.Position_Error => DIRE (12, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (12, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (12, "exception AUTRE");
	end;
	begin
		I.Append (SOUS'(4, 5), A);
		DIRE (13, "I.Append (SOUS'(4, 5), A)");
	exception
		when I.Overflow => DIRE (13, "exception OVERFLOW");
		when I.Position_Error => DIRE (13, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (13, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		DIRE (14, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (14, "exception OVERFLOW");
		when I.Position_Error => DIRE (14, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (14, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "I.Is_Equal (A, B) " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (15, "exception OVERFLOW");
		when I.Position_Error => DIRE (15, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (15, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "I.Is_Less_Than (B, A) " & BOOLEAN'IMAGE (I.Is_Less_Than (B, A)));
	exception
		when I.Overflow => DIRE (16, "exception OVERFLOW");
		when I.Position_Error => DIRE (16, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (16, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		DIRE (17, "I.Is_Less_Than (A, B) " & BOOLEAN'IMAGE (I.Is_Less_Than (A, B)));
	exception
		when I.Overflow => DIRE (17, "exception OVERFLOW");
		when I.Position_Error => DIRE (17, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (17, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		DIRE (18, "I.Is_Greater_Than (A, B) " & BOOLEAN'IMAGE (I.Is_Greater_Than (A, B)));
	exception
		when I.Overflow => DIRE (18, "exception OVERFLOW");
		when I.Position_Error => DIRE (18, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (18, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		I.Prepend (SOUS'(9, 8), B);
		DIRE (19, "I.Prepend (SOUS'(9, 8), B)");
	exception
		when I.Overflow => DIRE (19, "exception OVERFLOW");
		when I.Position_Error => DIRE (19, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (19, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "I.Substring_Of (B)" & INTEGER'IMAGE (NS (I.Substring_Of (B))));
	exception
		when I.Overflow => DIRE (20, "exception OVERFLOW");
		when I.Position_Error => DIRE (20, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (20, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "I.Length_Of (B)" & INTEGER'IMAGE (I.Length_Of (B)));
	exception
		when I.Overflow => DIRE (21, "exception OVERFLOW");
		when I.Position_Error => DIRE (21, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (21, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "I.Is_Less_Than (A, B) " & BOOLEAN'IMAGE (I.Is_Less_Than (A, B)));
	exception
		when I.Overflow => DIRE (22, "exception OVERFLOW");
		when I.Position_Error => DIRE (22, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (22, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		DIRE (23, "I.Is_Greater_Than (A, B) " & BOOLEAN'IMAGE (I.Is_Greater_Than (A, B)));
	exception
		when I.Overflow => DIRE (23, "exception OVERFLOW");
		when I.Position_Error => DIRE (23, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (23, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		DIRE (24, "I.Is_Equal (SOUS'(1, 2, 3, 4, 5), A) " & BOOLEAN'IMAGE (I.Is_Equal (SOUS'(1, 2, 3, 4, 5), A)));
	exception
		when I.Overflow => DIRE (24, "exception OVERFLOW");
		when I.Position_Error => DIRE (24, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (24, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "I.Is_Equal (A, SOUS'(1, 2, 3)) " & BOOLEAN'IMAGE (I.Is_Equal (A, SOUS'(1, 2, 3))));
	exception
		when I.Overflow => DIRE (25, "exception OVERFLOW");
		when I.Position_Error => DIRE (25, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (25, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "I.Is_Less_Than (SOUS'(1, 2), A) " & BOOLEAN'IMAGE (I.Is_Less_Than (SOUS'(1, 2), A)));
	exception
		when I.Overflow => DIRE (26, "exception OVERFLOW");
		when I.Position_Error => DIRE (26, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (26, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		DIRE (27, "I.Is_Less_Than (A, SOUS'(1, 2, 4)) " & BOOLEAN'IMAGE (I.Is_Less_Than (A, SOUS'(1, 2, 4))));
	exception
		when I.Overflow => DIRE (27, "exception OVERFLOW");
		when I.Position_Error => DIRE (27, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (27, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		DIRE (28, "I.Is_Greater_Than (SOUS'(1 => 2), A) " & BOOLEAN'IMAGE (I.Is_Greater_Than (SOUS'(1 => 2), A)));
	exception
		when I.Overflow => DIRE (28, "exception OVERFLOW");
		when I.Position_Error => DIRE (28, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (28, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		DIRE (29, "I.Is_Greater_Than (A, SOUS'(1, 2, 3, 4, 5, 6)) " & BOOLEAN'IMAGE (I.Is_Greater_Than (A, SOUS'(1, 2, 3, 4, 5, 6))));
	exception
		when I.Overflow => DIRE (29, "exception OVERFLOW");
		when I.Position_Error => DIRE (29, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (29, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		I.Insert (SOUS'(7, 7), A, 2);
		DIRE (30, "I.Insert (SOUS'(7, 7), A, 2)");
	exception
		when I.Overflow => DIRE (30, "exception OVERFLOW");
		when I.Position_Error => DIRE (30, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (30, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		DIRE (31, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (31, "exception OVERFLOW");
		when I.Position_Error => DIRE (31, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (31, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		I.Delete (A, 2, 3);
		DIRE (32, "I.Delete (A, 2, 3)");
	exception
		when I.Overflow => DIRE (32, "exception OVERFLOW");
		when I.Position_Error => DIRE (32, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (32, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (33, "exception OVERFLOW");
		when I.Position_Error => DIRE (33, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (33, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		I.Replace (A, 4, SOUS'(6, 6));
		DIRE (34, "I.Replace (A, 4, SOUS'(6, 6))");
	exception
		when I.Overflow => DIRE (34, "exception OVERFLOW");
		when I.Position_Error => DIRE (34, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (34, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		DIRE (35, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (35, "exception OVERFLOW");
		when I.Position_Error => DIRE (35, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (35, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		I.Set_Item (A, 1, 0);
		DIRE (36, "I.Set_Item (A, 1, 0)");
	exception
		when I.Overflow => DIRE (36, "exception OVERFLOW");
		when I.Position_Error => DIRE (36, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (36, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		DIRE (37, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (37, "exception OVERFLOW");
		when I.Position_Error => DIRE (37, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (37, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "I.Substring_Of (A, 2, 4)" & INTEGER'IMAGE (NS (I.Substring_Of (A, 2, 4))));
	exception
		when I.Overflow => DIRE (38, "exception OVERFLOW");
		when I.Position_Error => DIRE (38, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (38, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		DIRE (39, "I.Substring_Of (A, 5, 5)" & INTEGER'IMAGE (NS (I.Substring_Of (A, 5, 5))));
	exception
		when I.Overflow => DIRE (39, "exception OVERFLOW");
		when I.Position_Error => DIRE (39, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (39, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		I.Copy (B, C);
		DIRE (40, "I.Copy (B, C)");
	exception
		when I.Overflow => DIRE (40, "exception OVERFLOW");
		when I.Position_Error => DIRE (40, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (40, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		I.Insert (C, A, 1);
		DIRE (41, "I.Insert (C, A, 1)");
	exception
		when I.Overflow => DIRE (41, "exception OVERFLOW");
		when I.Position_Error => DIRE (41, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (41, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		DIRE (42, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (42, "exception OVERFLOW");
		when I.Position_Error => DIRE (42, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (42, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		DIRE (43, "I.Length_Of (A)" & INTEGER'IMAGE (I.Length_Of (A)));
	exception
		when I.Overflow => DIRE (43, "exception OVERFLOW");
		when I.Position_Error => DIRE (43, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (43, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		I.Append (B, C);
		DIRE (44, "I.Append (B, C)");
	exception
		when I.Overflow => DIRE (44, "exception OVERFLOW");
		when I.Position_Error => DIRE (44, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (44, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		DIRE (45, "I.Substring_Of (C)" & INTEGER'IMAGE (NS (I.Substring_Of (C))));
	exception
		when I.Overflow => DIRE (45, "exception OVERFLOW");
		when I.Position_Error => DIRE (45, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (45, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	begin
		I.Prepend (A, C);
		DIRE (46, "I.Prepend (A, C)");
	exception
		when I.Overflow => DIRE (46, "exception OVERFLOW");
		when I.Position_Error => DIRE (46, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (46, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (46, "exception AUTRE");
	end;
	begin
		DIRE (47, "I.Length_Of (C)" & INTEGER'IMAGE (I.Length_Of (C)));
	exception
		when I.Overflow => DIRE (47, "exception OVERFLOW");
		when I.Position_Error => DIRE (47, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (47, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (47, "exception AUTRE");
	end;
	begin
		I.Replace (B, 2, C);
		DIRE (48, "I.Replace (B, 2, C)");
	exception
		when I.Overflow => DIRE (48, "exception OVERFLOW");
		when I.Position_Error => DIRE (48, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (48, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (48, "exception AUTRE");
	end;
	begin
		DIRE (49, "I.Substring_Of (B)" & INTEGER'IMAGE (NS (I.Substring_Of (B))));
	exception
		when I.Overflow => DIRE (49, "exception OVERFLOW");
		when I.Position_Error => DIRE (49, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (49, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (49, "exception AUTRE");
	end;
	begin
		I.Replace (B, 4, C);
		DIRE (50, "I.Replace (B, 4, C)");
	exception
		when I.Overflow => DIRE (50, "exception OVERFLOW");
		when I.Position_Error => DIRE (50, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (50, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (50, "exception AUTRE");
	end;
	begin
		DIRE (51, "I.Item_Of (B, 9)" & INTEGER'IMAGE (I.Item_Of (B, 9)));
	exception
		when I.Overflow => DIRE (51, "exception OVERFLOW");
		when I.Position_Error => DIRE (51, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (51, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (51, "exception AUTRE");
	end;
	begin
		I.Set_Item (B, 9, 1);
		DIRE (52, "I.Set_Item (B, 9, 1)");
	exception
		when I.Overflow => DIRE (52, "exception OVERFLOW");
		when I.Position_Error => DIRE (52, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (52, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (52, "exception AUTRE");
	end;
	begin
		I.Delete (B, 4, 2);
		DIRE (53, "I.Delete (B, 4, 2)");
	exception
		when I.Overflow => DIRE (53, "exception OVERFLOW");
		when I.Position_Error => DIRE (53, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (53, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (53, "exception AUTRE");
	end;
	begin
		I.Delete (B, 2, 9);
		DIRE (54, "I.Delete (B, 2, 9)");
	exception
		when I.Overflow => DIRE (54, "exception OVERFLOW");
		when I.Position_Error => DIRE (54, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (54, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (54, "exception AUTRE");
	end;
	begin
		I.Insert (SOUS'(1, 1), B, 9);
		DIRE (55, "I.Insert (SOUS'(1, 1), B, 9)");
	exception
		when I.Overflow => DIRE (55, "exception OVERFLOW");
		when I.Position_Error => DIRE (55, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (55, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (55, "exception AUTRE");
	end;
	begin
		DIRE (56, "I.Substring_Of (B, 3, 9)" & INTEGER'IMAGE (NS (I.Substring_Of (B, 3, 9))));
	exception
		when I.Overflow => DIRE (56, "exception OVERFLOW");
		when I.Position_Error => DIRE (56, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (56, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (56, "exception AUTRE");
	end;
	begin
		DIRE (57, "I.Substring_Of (B)" & INTEGER'IMAGE (NS (I.Substring_Of (B))));
	exception
		when I.Overflow => DIRE (57, "exception OVERFLOW");
		when I.Position_Error => DIRE (57, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (57, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (57, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (58, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (58, "exception OVERFLOW");
		when I.Position_Error => DIRE (58, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (58, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (58, "exception AUTRE");
	end;
	begin
		I.Delete (B, 1, I.Length_Of (B));
		DIRE (59, "I.Delete (B, 1, I.Length_Of (B))");
	exception
		when I.Overflow => DIRE (59, "exception OVERFLOW");
		when I.Position_Error => DIRE (59, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (59, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (59, "exception AUTRE");
	end;
	begin
		DIRE (60, "I.Is_Null (B) " & BOOLEAN'IMAGE (I.Is_Null (B)));
	exception
		when I.Overflow => DIRE (60, "exception OVERFLOW");
		when I.Position_Error => DIRE (60, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (60, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (60, "exception AUTRE");
	end;
	begin
		DIRE (61, "I.Substring_Of (B)" & INTEGER'IMAGE (NS (I.Substring_Of (B))));
	exception
		when I.Overflow => DIRE (61, "exception OVERFLOW");
		when I.Position_Error => DIRE (61, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (61, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (61, "exception AUTRE");
	end;
	begin
		I.Clear (A);
		DIRE (62, "I.Clear (A)");
	exception
		when I.Overflow => DIRE (62, "exception OVERFLOW");
		when I.Position_Error => DIRE (62, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (62, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (62, "exception AUTRE");
	end;
	begin
		DIRE (63, "I.Is_Null (A) " & BOOLEAN'IMAGE (I.Is_Null (A)));
	exception
		when I.Overflow => DIRE (63, "exception OVERFLOW");
		when I.Position_Error => DIRE (63, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (63, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (63, "exception AUTRE");
	end;
	begin
		DIRE (64, "I.Is_Equal (A, B) " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (64, "exception OVERFLOW");
		when I.Position_Error => DIRE (64, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (64, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (64, "exception AUTRE");
	end;
	begin
		DIRE (65, "I.Is_Less_Than (A, C) " & BOOLEAN'IMAGE (I.Is_Less_Than (A, C)));
	exception
		when I.Overflow => DIRE (65, "exception OVERFLOW");
		when I.Position_Error => DIRE (65, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (65, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (65, "exception AUTRE");
	end;
	begin
		I.Append (SOUS'(3, 1), A);
		DIRE (66, "I.Append (SOUS'(3, 1), A)");
	exception
		when I.Overflow => DIRE (66, "exception OVERFLOW");
		when I.Position_Error => DIRE (66, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (66, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (66, "exception AUTRE");
	end;
	begin
		DIRE (67, "I.Substring_Of (A)" & INTEGER'IMAGE (NS (I.Substring_Of (A))));
	exception
		when I.Overflow => DIRE (67, "exception OVERFLOW");
		when I.Position_Error => DIRE (67, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (67, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (67, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (68, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (68, "exception OVERFLOW");
		when I.Position_Error => DIRE (68, "exception POSITION_ERROR");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (68, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");
		when others => DIRE (68, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("F466 FIN");
end F466;
