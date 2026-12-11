with TEXT_IO;
procedure T3 is
	generic
		N : in POSITIVE;
	package MAPS is
		type MAP is private;
		procedure POSER (M : in out MAP; K : POSITIVE; V : INTEGER);
		function LIRE (M : MAP; K : POSITIVE) return INTEGER;
	private
		type MAP is array (POSITIVE range 1 .. N) of INTEGER;
	end MAPS;
	package body MAPS is
		procedure POSER (M : in out MAP; K : POSITIVE; V : INTEGER) is
		begin
			M (K) := V;
		end POSER;
		function LIRE (M : MAP; K : POSITIVE) return INTEGER is
		begin
			return M (K);
		end LIRE;
	end MAPS;
	generic
		NN : in POSITIVE;
	package TREES is
		function F return INTEGER;
	end TREES;
	package body TREES is
		package CH is new MAPS (NN);
		type NODE is
			record
				IT   : INTEGER;
				CHN  : CH.MAP;
				NEXT : INTEGER;
			end record;
		function F return INTEGER is
			Z : NODE;
		begin
			Z.IT := 1;
			Z.NEXT := 5;
			CH.POSER (Z.CHN, NN, 3);
			return Z.IT + CH.LIRE (Z.CHN, NN) + Z.NEXT;
		end F;
	end TREES;
begin
	declare
		package I is new TREES (3);
	begin
		TEXT_IO.PUT_LINE ("T3 (9) :" & INTEGER'IMAGE (I.F));
	end;
end T3;
