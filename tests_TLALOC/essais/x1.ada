WITH TEXT_IO;
PROCEDURE X1 IS
	TYPE BLOC IS ARRAY (INTEGER RANGE <>) OF INTEGER;
	TYPE A_BLOC IS ACCESS BLOC;
	TYPE VIDE IS ARRAY (1 .. 0) OF INTEGER;
	TYPE A_VIDE IS ACCESS VIDE;
	TYPE A_INT IS ACCESS INTEGER;
	P : A_BLOC;
	V : A_VIDE;
	Q : A_INT;
	N : INTEGER := 0;
	TASK TYPE T IS
		ENTRY GO;
		ENTRY BILAN (K : OUT INTEGER);
	END T;
	TT : ARRAY (1 .. 2) OF T;
	TASK BODY T IS
		R : A_BLOC;
		C : INTEGER := 0;
	BEGIN
		ACCEPT GO;
		BEGIN
			LOOP
				R := NEW BLOC (1 .. 100_000);
				R (100_000) := C;
				C := C + 1;
			END LOOP;
		EXCEPTION
			WHEN STORAGE_ERROR => NULL;
		END;
		ACCEPT BILAN (K : OUT INTEGER) DO
			K := C;
		END BILAN;
	END T;
BEGIN
	FOR K IN 1 .. 1000 LOOP							-- demandes vides : jamais d'echec
		V := NEW VIDE;
	END LOOP;
	TEXT_IO.PUT_LINE ("1000 allocations vides");
	BEGIN									-- demande plus grande que le tas
		P := NEW BLOC (1 .. 15_000_000);
		TEXT_IO.PUT_LINE ("60 Mo alloues");
		P := NEW BLOC (1 .. 15_000_000);
		TEXT_IO.PUT_LINE ("120 Mo alloues ?");
	EXCEPTION
		WHEN STORAGE_ERROR => TEXT_IO.PUT_LINE ("STORAGE_ERROR sur le second bloc de 60 Mo");
	END;
	Q := NEW INTEGER'(5);
	TEXT_IO.PUT_LINE ("petite allocation encore possible :" & INTEGER'IMAGE (Q.ALL));
	TT (1).GO; TT (2).GO;
	FOR I IN TT'RANGE LOOP
		TT (I).BILAN (N);
		TEXT_IO.PUT_LINE ("tache" & INTEGER'IMAGE (I) & " : STORAGE_ERROR rattrapee, blocs obtenus > 0 : " & BOOLEAN'IMAGE (N >= 0));
	END LOOP;
	LOOP									-- jusqu'au bout, sans traite-exception
		Q := NEW INTEGER'(N);
		N := N + 1;
	END LOOP;
END X1;
