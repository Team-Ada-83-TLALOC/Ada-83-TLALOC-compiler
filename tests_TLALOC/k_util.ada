generic
	type ITEM is private;
package K_UTIL is
	procedure AJOUTER (X : ITEM);
	generic
		with procedure PROCESS (X : in ITEM; CONTINUE : out BOOLEAN);
	procedure ITERATE;
end K_UTIL;
package body K_UTIL is
	TAB : array (1 .. 10) of ITEM;
	N : NATURAL := 0;
	procedure AJOUTER (X : ITEM) is
	begin
		N := N + 1;
		TAB (N) := X;
	end AJOUTER;
	procedure ITERATE is
		ENCORE : BOOLEAN;
	begin
		for I in 1 .. N loop
			PROCESS (TAB (I), ENCORE);
			exit when not ENCORE;
		end loop;
	end ITERATE;
end K_UTIL;
