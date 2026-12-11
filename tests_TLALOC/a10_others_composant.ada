with TEXT_IO;
procedure U1 is
	function F (N : POSITIVE) return INTEGER is
		type V is array (1 .. N) of INTEGER;
		type R is
			record
				A : V;
				B : INTEGER;
			end record;
		X : R;
	begin
		X.B := 5;
		X.A := (others => 1);
		return X.A (N) + X.B;
	end F;
begin
	TEXT_IO.PUT_LINE ("U1 (6) :" & INTEGER'IMAGE (F (3)));
end U1;
