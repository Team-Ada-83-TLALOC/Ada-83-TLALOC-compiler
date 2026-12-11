with TEXT_IO;
procedure D1 is
	type NODE;
	type LIEN is access NODE;
	type NODE is
		record
			V : INTEGER;
			NEXT : LIEN;
		end record;
	type Q is
		record
			FRONT, BACK : LIEN;
		end record;
	X : Q;
	L : LIEN;
	R : INTEGER;
	procedure ESSAI (NOM : STRING; CAS : INTEGER) is
		procedure LIRE_PARAM (P : in Q) is
		begin
			R := P.FRONT.V;
		end LIRE_PARAM;
		procedure SUIVANT_PARAM (P : in out Q) is
		begin
			P.FRONT := P.FRONT.NEXT;
		end SUIVANT_PARAM;
		procedure ECRIRE_PARAM (P : in out Q) is
		begin
			P.FRONT.V := 3;
		end ECRIRE_PARAM;
	begin
		case CAS is
			when 1 => R := X.FRONT.V;
			when 2 => X.FRONT := X.FRONT.NEXT;
			when 3 => X.FRONT.V := 3;
			when 4 => LIRE_PARAM (X);
			when 5 => SUIVANT_PARAM (X);
			when 6 => ECRIRE_PARAM (X);
			when 7 => R := L.NEXT.V;
			when 8 => L := X.BACK.NEXT.NEXT;
			when others => null;
		end case;
		TEXT_IO.PUT_LINE (NOM & " : PAS D'EXCEPTION");
	exception
		when CONSTRAINT_ERROR => TEXT_IO.PUT_LINE (NOM & " : CONSTRAINT_ERROR");
	end ESSAI;
begin
	L := new NODE'(1, null);
	X.BACK := new NODE'(1, null);
	ESSAI ("7 L.NEXT.V", 7);
	ESSAI ("8 X.BACK.NEXT.NEXT", 8);
	ESSAI ("1 R := X.FRONT.V", 1);
	ESSAI ("2 X.FRONT := X.FRONT.NEXT", 2);
	ESSAI ("3 X.FRONT.V := 3", 3);
	ESSAI ("4 PARAM IN : P.FRONT.V", 4);
	ESSAI ("6 PARAM IN OUT : P.FRONT.V := 3", 6);
	ESSAI ("5 PARAM IN OUT : P.FRONT := P.FRONT.NEXT", 5);
end D1;
