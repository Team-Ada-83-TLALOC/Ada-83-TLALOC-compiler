with TEXT_IO;
procedure K10 is
	-- B09 : temporaires de co-pile dans une boucle (charge : M MODE)
	-- MODE 1 : concatenation ; 2 : fonction qui rend un tableau ; 3 : tranche recouvrante vers le haut
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	M, MODE : INTEGER;
	type TABLE is array (POSITIVE range <>) of INTEGER;
	A : TABLE (1 .. 1000) := (others => 1);
	S : STRING (1 .. 1000) := (others => 'a');
	function DOUBLE (X : in TABLE) return TABLE is
		R : TABLE (X'RANGE);
	begin
		for K in X'RANGE loop
			R (K) := 2 * X (K) mod 7;
		end loop;
		return R;
	end DOUBLE;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, M); ES.GET (F, MODE);
	TEXT_IO.CLOSE (F);
	for R in 1 .. M loop
		case MODE is
			when 1 => S := S (2 .. 1000) & S (1);
			when 2 => A := DOUBLE (A);
			when others => A (2 .. 1000) := A (1 .. 999);
		end case;
	end loop;
	TEXT_IO.PUT_LINE ("K10 controle " & S (1) & INTEGER'IMAGE (A (1)));
end K10;
