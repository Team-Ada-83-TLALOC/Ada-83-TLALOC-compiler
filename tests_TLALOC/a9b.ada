with TEXT_IO;
procedure A9B is
	function F (N : POSITIVE) return INTEGER is
		type V is array (1 .. N) of INTEGER;
		type R is
			record
				A : V;
				B : INTEGER;
			end record;
		X : R;
	begin
		X.A := (others => 1);
		X.B := 5;
		return X.A (N) + X.B;
	end F;
begin
	TEXT_IO.PUT_LINE ("A9B (6) :" & INTEGER'IMAGE (F (3)));
end A9B;
