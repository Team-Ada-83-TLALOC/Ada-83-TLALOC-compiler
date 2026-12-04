-- RECOUV1 : lot 88.
--   affectation a recouvrement (LRM 5.2, 5.2.1) : agregat qui lit sa propre
--   cible, construit d'abord dans un temporaire ; tranches d'un meme objet
--   copiees dans les deux sens ; tranche hors des bornes de son prefixe ->
--   CONSTRAINT_ERROR (LRM 4.1.2), tranche nulle admise.
WITH REPORT; USE REPORT;
PROCEDURE RECOUV1 IS
     A : ARRAY (1 .. 4) OF INTEGER;
     B : ARRAY (INTEGER RANGE -4 .. 4) OF INTEGER;
     TYPE T IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     C : T (10 .. 15) := (10, 11, 12, 13, 14, 15);
     E : T (-20 .. 30) := (OTHERS => 0);
BEGIN
     TEST ("RECOUV1", "LOT 88 : AFFECTATIONS A RECOUVREMENT, TRANCHES");

     A := (11, 12, 13, 14);
     A := (1, A (1), A (2), A (1));
     IF A /= (1, 11, 12, 11) THEN FAILED ("AGREGAT"); END IF;

     B := (-4, -3, -2, -1, 100, 1, 2, 3, 4);
     B (0 .. 4) := B (-4 .. 0);
     IF B /= (-4, -3, -2, -1, -4, -3, -2, -1, 100) THEN FAILED ("TRANCHE MONTANTE"); END IF;
     B := (-4, -3, -2, -1, 100, 1, 2, 3, 4);
     B (-4 .. 0) := B (0 .. 4);
     IF B /= (100, 1, 2, 3, 4, 1, 2, 3, 4) THEN FAILED ("TRANCHE DESCENDANTE"); END IF;

     BEGIN
          E (9 .. 12) := C (9 .. 12);
          FAILED ("TRANCHE HORS BORNES");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          E (IDENT_INT (40) .. 39) := C (IDENT_INT (40) .. 39);
     EXCEPTION
          WHEN OTHERS => FAILED ("TRANCHE NULLE");
     END;

     RESULT;
END RECOUV1;
