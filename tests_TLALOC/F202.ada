with TEXT_IO, Map_Simple_Cached_Sequential_Bounded_Managed_Iterator;
procedure F202 is
	-- B04 : Map_Simple_Cached_Sequential_Bounded_Managed_Iterator
	TRACE : INTEGER := 0;
	VUS : INTEGER := 0;
	subtype PETIT is INTEGER range 0 .. 9;
	function IDENTITE (X : in INTEGER) return INTEGER;
	function HACHER (X : in INTEGER) return POSITIVE;
	package I is new Map_Simple_Cached_Sequential_Bounded_Managed_Iterator (
		Domain => INTEGER,
		Ranges => INTEGER,
		Hash_Of => HACHER);
	A, B, C : I.Map (5);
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
	procedure VOIR (The_Domain : in INTEGER; The_Range : in INTEGER; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 100 + The_Domain * 10 + The_Range;
		Continue := TRUE;
	end VOIR;
	procedure VOIR_DEUX (The_Domain : in INTEGER; The_Range : in INTEGER; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 100 + The_Domain * 10 + The_Range;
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
		when I.Domain_Is_Not_Bound => DIRE (1, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (1, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (1, "exception CONSTRAINT_ERROR");
		when others => DIRE (1, "exception AUTRE");
	end;
	begin
		DIRE (2, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (2, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (2, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (2, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (2, "exception CONSTRAINT_ERROR");
		when others => DIRE (2, "exception AUTRE");
	end;
	begin
		I.Bind (1, 5, A);
		DIRE (3, "Bind");
	exception
		when I.Overflow => DIRE (3, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (3, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (3, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (3, "exception CONSTRAINT_ERROR");
		when others => DIRE (3, "exception AUTRE");
	end;
	begin
		I.Bind (2, 6, A);
		DIRE (4, "Bind");
	exception
		when I.Overflow => DIRE (4, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (4, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (4, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (4, "exception CONSTRAINT_ERROR");
		when others => DIRE (4, "exception AUTRE");
	end;
	begin
		I.Bind (3, 7, A);
		DIRE (5, "Bind");
	exception
		when I.Overflow => DIRE (5, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (5, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (5, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (5, "exception CONSTRAINT_ERROR");
		when others => DIRE (5, "exception AUTRE");
	end;
	begin
		I.Bind (2, 9, A);
		DIRE (6, "Bind");
	exception
		when I.Overflow => DIRE (6, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (6, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (6, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (6, "exception CONSTRAINT_ERROR");
		when others => DIRE (6, "exception AUTRE");
	end;
	begin
		DIRE (7, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (7, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (7, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (7, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (7, "exception CONSTRAINT_ERROR");
		when others => DIRE (7, "exception AUTRE");
	end;
	begin
		DIRE (8, "Is_Bound " & BOOLEAN'IMAGE (I.Is_Bound (2, A)));
	exception
		when I.Overflow => DIRE (8, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (8, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (8, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (8, "exception CONSTRAINT_ERROR");
		when others => DIRE (8, "exception AUTRE");
	end;
	begin
		DIRE (9, "Is_Bound " & BOOLEAN'IMAGE (I.Is_Bound (8, A)));
	exception
		when I.Overflow => DIRE (9, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (9, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (9, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (9, "exception CONSTRAINT_ERROR");
		when others => DIRE (9, "exception AUTRE");
	end;
	begin
		DIRE (10, "Range_Of" & INTEGER'IMAGE (I.Range_Of (2, A)));
	exception
		when I.Overflow => DIRE (10, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (10, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (10, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (10, "exception CONSTRAINT_ERROR");
		when others => DIRE (10, "exception AUTRE");
	end;
	begin
		DIRE (11, "Range_Of" & INTEGER'IMAGE (I.Range_Of (8, A)));
	exception
		when I.Overflow => DIRE (11, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (11, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (11, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (11, "exception CONSTRAINT_ERROR");
		when others => DIRE (11, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (12, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (12, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (12, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (12, "exception MULTIPLE_BINDING");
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
		when I.Domain_Is_Not_Bound => DIRE (13, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (13, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (13, "exception CONSTRAINT_ERROR");
		when others => DIRE (13, "exception AUTRE");
	end;
	begin
		I.Copy (A, B);
		DIRE (14, "Copy");
	exception
		when I.Overflow => DIRE (14, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (14, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (14, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (14, "exception CONSTRAINT_ERROR");
		when others => DIRE (14, "exception AUTRE");
	end;
	begin
		DIRE (15, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (15, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (15, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (15, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (15, "exception CONSTRAINT_ERROR");
		when others => DIRE (15, "exception AUTRE");
	end;
	begin
		DIRE (16, "Range_Of" & INTEGER'IMAGE (I.Range_Of (3, B)));
	exception
		when I.Overflow => DIRE (16, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (16, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (16, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (16, "exception CONSTRAINT_ERROR");
		when others => DIRE (16, "exception AUTRE");
	end;
	begin
		I.Unbind (2, B);
		DIRE (17, "Unbind");
	exception
		when I.Overflow => DIRE (17, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (17, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (17, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (17, "exception CONSTRAINT_ERROR");
		when others => DIRE (17, "exception AUTRE");
	end;
	begin
		I.Unbind (8, B);
		DIRE (18, "Unbind");
	exception
		when I.Overflow => DIRE (18, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (18, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (18, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (18, "exception CONSTRAINT_ERROR");
		when others => DIRE (18, "exception AUTRE");
	end;
	begin
		DIRE (19, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (19, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (19, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (19, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (19, "exception CONSTRAINT_ERROR");
		when others => DIRE (19, "exception AUTRE");
	end;
	begin
		DIRE (20, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (B)));
	exception
		when I.Overflow => DIRE (20, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (20, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (20, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (20, "exception CONSTRAINT_ERROR");
		when others => DIRE (20, "exception AUTRE");
	end;
	begin
		DIRE (21, "Is_Bound " & BOOLEAN'IMAGE (I.Is_Bound (2, B)));
	exception
		when I.Overflow => DIRE (21, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (21, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (21, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (21, "exception CONSTRAINT_ERROR");
		when others => DIRE (21, "exception AUTRE");
	end;
	begin
		DIRE (22, "Range_Of" & INTEGER'IMAGE (I.Range_Of (2, B)));
	exception
		when I.Overflow => DIRE (22, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (22, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (22, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (22, "exception CONSTRAINT_ERROR");
		when others => DIRE (22, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (23, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (23, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (23, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (23, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (23, "exception CONSTRAINT_ERROR");
		when others => DIRE (23, "exception AUTRE");
	end;
	begin
		I.Bind (2, 4, B);
		DIRE (24, "Bind");
	exception
		when I.Overflow => DIRE (24, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (24, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (24, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (24, "exception CONSTRAINT_ERROR");
		when others => DIRE (24, "exception AUTRE");
	end;
	begin
		DIRE (25, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (25, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (25, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (25, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (25, "exception CONSTRAINT_ERROR");
		when others => DIRE (25, "exception AUTRE");
	end;
	begin
		DIRE (26, "Range_Of" & INTEGER'IMAGE (I.Range_Of (2, B)));
	exception
		when I.Overflow => DIRE (26, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (26, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (26, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (26, "exception CONSTRAINT_ERROR");
		when others => DIRE (26, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (B);
		DIRE (27, "Iterate B" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (27, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (27, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (27, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (27, "exception CONSTRAINT_ERROR");
		when others => DIRE (27, "exception AUTRE");
	end;
	begin
		I.Bind (4, 1, A);
		DIRE (28, "Bind");
	exception
		when I.Overflow => DIRE (28, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (28, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (28, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (28, "exception CONSTRAINT_ERROR");
		when others => DIRE (28, "exception AUTRE");
	end;
	begin
		I.Bind (5, 2, A);
		DIRE (29, "Bind");
	exception
		when I.Overflow => DIRE (29, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (29, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (29, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (29, "exception CONSTRAINT_ERROR");
		when others => DIRE (29, "exception AUTRE");
	end;
	begin
		I.Bind (6, 3, A);
		DIRE (30, "Bind");
	exception
		when I.Overflow => DIRE (30, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (30, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (30, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (30, "exception CONSTRAINT_ERROR");
		when others => DIRE (30, "exception AUTRE");
	end;
	begin
		I.Bind (7, 4, A);
		DIRE (31, "Bind");
	exception
		when I.Overflow => DIRE (31, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (31, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (31, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (31, "exception CONSTRAINT_ERROR");
		when others => DIRE (31, "exception AUTRE");
	end;
	begin
		DIRE (32, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (32, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (32, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (32, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (32, "exception CONSTRAINT_ERROR");
		when others => DIRE (32, "exception AUTRE");
	end;
	begin
		DIRE (33, "Range_Of" & INTEGER'IMAGE (I.Range_Of (5, A)));
	exception
		when I.Overflow => DIRE (33, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (33, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (33, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (33, "exception CONSTRAINT_ERROR");
		when others => DIRE (33, "exception AUTRE");
	end;
	begin
		DIRE (34, "Is_Bound " & BOOLEAN'IMAGE (I.Is_Bound (7, A)));
	exception
		when I.Overflow => DIRE (34, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (34, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (34, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (34, "exception CONSTRAINT_ERROR");
		when others => DIRE (34, "exception AUTRE");
	end;
	begin
		I.Unbind (1, A);
		DIRE (35, "Unbind");
	exception
		when I.Overflow => DIRE (35, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (35, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (35, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (35, "exception CONSTRAINT_ERROR");
		when others => DIRE (35, "exception AUTRE");
	end;
	begin
		I.Unbind (4, A);
		DIRE (36, "Unbind");
	exception
		when I.Overflow => DIRE (36, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (36, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (36, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (36, "exception CONSTRAINT_ERROR");
		when others => DIRE (36, "exception AUTRE");
	end;
	begin
		I.Unbind (5, A);
		DIRE (37, "Unbind");
	exception
		when I.Overflow => DIRE (37, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (37, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (37, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (37, "exception CONSTRAINT_ERROR");
		when others => DIRE (37, "exception AUTRE");
	end;
	begin
		DIRE (38, "Extent_Of" & INTEGER'IMAGE (I.Extent_Of (A)));
	exception
		when I.Overflow => DIRE (38, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (38, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (38, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (38, "exception CONSTRAINT_ERROR");
		when others => DIRE (38, "exception AUTRE");
	end;
	begin
		I.Clear (A);
		DIRE (39, "Clear");
	exception
		when I.Overflow => DIRE (39, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (39, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (39, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (39, "exception CONSTRAINT_ERROR");
		when others => DIRE (39, "exception AUTRE");
	end;
	begin
		DIRE (40, "Is_Empty " & BOOLEAN'IMAGE (I.Is_Empty (A)));
	exception
		when I.Overflow => DIRE (40, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (40, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (40, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (40, "exception CONSTRAINT_ERROR");
		when others => DIRE (40, "exception AUTRE");
	end;
	begin
		DIRE (41, "Is_Equal " & BOOLEAN'IMAGE (I.Is_Equal (A, B)));
	exception
		when I.Overflow => DIRE (41, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (41, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (41, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (41, "exception CONSTRAINT_ERROR");
		when others => DIRE (41, "exception AUTRE");
	end;
	begin
		I.Unbind (1, A);
		DIRE (42, "Unbind");
	exception
		when I.Overflow => DIRE (42, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (42, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (42, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (42, "exception CONSTRAINT_ERROR");
		when others => DIRE (42, "exception AUTRE");
	end;
	begin
		I.Bind (9, 9, A);
		DIRE (43, "Bind");
	exception
		when I.Overflow => DIRE (43, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (43, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (43, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (43, "exception CONSTRAINT_ERROR");
		when others => DIRE (43, "exception AUTRE");
	end;
	begin
		DIRE (44, "Range_Of" & INTEGER'IMAGE (I.Range_Of (9, A)));
	exception
		when I.Overflow => DIRE (44, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (44, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (44, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (44, "exception CONSTRAINT_ERROR");
		when others => DIRE (44, "exception AUTRE");
	end;
	begin
		TRACE := 0;
		PARCOURIR (A);
		DIRE (45, "Iterate A" & INTEGER'IMAGE (TRACE));
	exception
		when I.Overflow => DIRE (45, "exception OVERFLOW");
		when I.Domain_Is_Not_Bound => DIRE (45, "exception DOMAIN_IS_NOT_BOUND");
		when I.Multiple_Binding => DIRE (45, "exception MULTIPLE_BINDING");
		when CONSTRAINT_ERROR => DIRE (45, "exception CONSTRAINT_ERROR");
		when others => DIRE (45, "exception AUTRE");
	end;
	TEXT_IO.PUT_LINE ("F202 FIN");
end F202;
