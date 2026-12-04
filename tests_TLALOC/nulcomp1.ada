-- NULCOMP1 : lot 87.
--   initialisation implicite a NULL des composants d'acces (LRM 3.2.1) :
--   objet, tableau d'acces, composant record d'acces et de tableau d'acces,
--   pile salie avant l'appel.
WITH REPORT; USE REPORT;
PROCEDURE NULCOMP1 IS
     TYPE R IS RECORD I : INTEGER; END RECORD;
     TYPE P IS ACCESS R;
     TYPE PA IS ARRAY (1 .. 5) OF P;
     TYPE PR IS RECORD A : P; B : PA; END RECORD;
     PROCEDURE SALIR IS
          X : ARRAY (1 .. 50) OF INTEGER := (OTHERS => 7);
     BEGIN NULL; END SALIR;
     PROCEDURE ESSAI IS
          O : P;
          A : PA;
          C : PR;
     BEGIN
          IF O /= NULL THEN FAILED ("O"); END IF;
          FOR I IN 1 .. 5 LOOP
               IF A (I) /= NULL THEN FAILED ("A" & INTEGER'IMAGE (I)); END IF;
               IF C.B (I) /= NULL THEN FAILED ("C.B" & INTEGER'IMAGE (I)); END IF;
          END LOOP;
          IF C.A /= NULL THEN FAILED ("C.A"); END IF;
     END ESSAI;
BEGIN
     TEST ("NULCOMP1", "ACCES INITIALISES A NULL");
     SALIR;
     ESSAI;
     RESULT;
END NULCOMP1;
