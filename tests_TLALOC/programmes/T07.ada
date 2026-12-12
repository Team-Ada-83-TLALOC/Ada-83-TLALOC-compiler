with TEXT_IO, Storage_Manager_Concurrent;
procedure T07 is
	-- B04 : Storage_Manager_Concurrent
	type CELLULE;
	type LIEN is access CELLULE;
	type CELLULE is
		record
			VALEUR  : INTEGER := 0;
			SUIVANT : LIEN;
		end record;
	LIBERES : INTEGER := 0;
	A, B, C, D : LIEN;
	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;

	procedure VIDER (X : in out CELLULE) is
	begin
		X.VALEUR := -1;
		LIBERES := LIBERES + 1;
	end VIDER;

	procedure LIER (X : in out CELLULE; P : in LIEN) is
	begin
		X.SUIVANT := P;
	end LIER;

	function SUIVANT_DE (X : in CELLULE) return LIEN is
	begin
		return X.SUIVANT;
	end SUIVANT_DE;

	package MAGASIN is new Storage_Manager_Concurrent
		(Item => CELLULE, Pointer => LIEN, Free => VIDER, Set_Pointer => LIER, Pointer_Of => SUIVANT_DE);
begin
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("1 deux cellules neuves, distinctes " & BOOLEAN'IMAGE (A /= B) & ", valeurs" & INTEGER'IMAGE (A.VALEUR) & INTEGER'IMAGE (B.VALEUR));
	A.VALEUR := 11;
	B.VALEUR := 22;
	C := A;
	MAGASIN.Free (A);
	DIRE ("2 Free : pointeur nul " & BOOLEAN'IMAGE (A = null) & ", liberations" & INTEGER'IMAGE (LIBERES) & ", valeur" & INTEGER'IMAGE (C.VALEUR));
	D := MAGASIN.New_Item;
	DIRE ("3 New_Item reprend la cellule rendue " & BOOLEAN'IMAGE (D = C) & ", suivant nul " & BOOLEAN'IMAGE (D.SUIVANT = null));
	MAGASIN.Free (A);								-- pointeur nul : sans effet
	DIRE ("4 Free d'un pointeur nul, liberations" & INTEGER'IMAGE (LIBERES));
	B.SUIVANT := MAGASIN.New_Item;							-- une liste de trois cellules
	B.SUIVANT.VALEUR := 33;
	B.SUIVANT.SUIVANT := MAGASIN.New_Item;
	B.SUIVANT.SUIVANT.VALEUR := 44;
	C := B.SUIVANT;
	MAGASIN.Free (B);								-- rend toute la liste
	DIRE ("5 Free d'une liste de trois, liberations" & INTEGER'IMAGE (LIBERES) & ", pointeur nul " & BOOLEAN'IMAGE (B = null));
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("6 deux reprises, distinctes " & BOOLEAN'IMAGE (A /= B) & ", distinctes de D " & BOOLEAN'IMAGE (A /= D and B /= D));
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("7 encore deux, distinctes " & BOOLEAN'IMAGE (A /= B) & ", suivants nuls " & BOOLEAN'IMAGE (A.SUIVANT = null and B.SUIVANT = null));
	MAGASIN.Free (D);
	DIRE ("8 liberations" & INTEGER'IMAGE (LIBERES));
	declare										-- quatre taches prennent et rendent
		task type CLIENT;
		EQUIPE : array (1 .. 4) of CLIENT;
		task body CLIENT is
			Q : LIEN;
		begin
			for K in 1 .. 25 loop
				Q := MAGASIN.New_Item;
				Q.VALEUR := K;
				delay 0.0;
				MAGASIN.Free (Q);
			end loop;
		end CLIENT;
	begin
		null;
	end;
	DIRE ("9 quatre clients, liberations" & INTEGER'IMAGE (LIBERES));
	DIRE ("T07 FIN");
end T07;
