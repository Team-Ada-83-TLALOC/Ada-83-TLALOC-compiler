with TEXT_IO;
procedure K09 is
	-- B09 : affectation de tranches de N entiers, M fois : sans recouvrement, avec recouvrement vers le bas,
	-- avec recouvrement vers le haut. Mesure separee par trois executions (charge : N M MODE).
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	N, M, MODE : INTEGER;
	type TABLE is array (POSITIVE range <>) of INTEGER;
begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");
	ES.GET (F, N); ES.GET (F, M); ES.GET (F, MODE);
	TEXT_IO.CLOSE (F);
	declare
		A, B : TABLE (1 .. N);
	begin
		for K in A'RANGE loop
			A (K) := K; B (K) := 0;
		end loop;
		for R in 1 .. M loop
			case MODE is
				when 1 => B (1 .. N - 1) := A (2 .. N);
				when 2 => A (1 .. N - 1) := A (2 .. N); A (N) := A (1);
				when others => A (2 .. N) := A (1 .. N - 1); A (1) := A (N);
			end case;
		end loop;
		TEXT_IO.PUT_LINE ("K09 controle" & INTEGER'IMAGE (A (1) + A (N / 2) + B (1)));
	end;
end K09;
