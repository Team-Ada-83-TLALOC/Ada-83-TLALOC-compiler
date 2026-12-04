-- CONCAT2 : lot 89.
--   "&" a composants record, prive, tableau (LRM 4.5.3) : composant isole en
--   operande gauche ou droit ; bornes du resultat (L nul : R, R nul compris) ;
--   CONSTRAINT_ERROR si la borne superieure sort du sous-type d'indice.
WITH REPORT; USE REPORT;
PROCEDURE CONCAT2 IS
     TYPE REC IS RECORD X : INTEGER; END RECORD;
     SUBTYPE INT IS INTEGER RANGE 1 .. 4;
     TYPE A IS ARRAY (INT RANGE <>) OF REC;
     TYPE PAIRE IS ARRAY (1 .. 2) OF INTEGER;
     TYPE AP IS ARRAY (INTEGER RANGE <>) OF PAIRE;
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     R1 : REC := (X => 4);
     R2 : REC := (X => 1);
     A1 : A (1 .. 2) := ((X => 1), (X => 2));
     A2 : A (1 .. 2) := ((X => 3), (X => 4));
     A3 : A (1 .. 4) := ((X => 1), (X => 2), (X => 3), (X => 4));
     A4 : A (1 .. 4);
     P1 : AP (1 .. 2) := ((1, 1), (2, 1));
     P3 : AP (1 .. 3);
     B1 : ARR (1 .. 8) := (1, 2, 3, 4, 5, 6, 7, 8);
     C : ARRAY (1 .. 10) OF INTEGER := (OTHERS => 0);

     PROCEDURE BORNES (X : ARR; F, L : INTEGER; M : STRING) IS
     BEGIN
          IF X'FIRST /= F OR X'LAST /= L THEN FAILED ("BORNES " & M); END IF;
     END BORNES;
BEGIN
     TEST ("CONCAT2", "LOT 89 : ""&"" A COMPOSANTS NON SCALAIRES, BORNES, DEBORDEMENT");

     A4 := A1 & A2 (1) & R1;
     IF A4 /= A3 THEN FAILED ("RECORD 1"); END IF;
     A4 := R2 & A1 (2) & (A2 (1) & R1);
     IF A4 /= A3 THEN FAILED ("RECORD 2"); END IF;
     P3 := P1 & PAIRE'(3, 1);
     IF P3 (3) /= (3, 1) THEN FAILED ("TABLEAU"); END IF;

     BORNES (B1 (1 .. 0) & B1 (IDENT_INT (2) .. 0), 2, 0, "NULS");
     BORNES (B1 (IDENT_INT (2) .. 8) & B1 (1 .. 0), 2, 8, "DROIT NUL");
     BORNES (B1 (5 .. 4) & B1 (3 .. 4), 3, 4, "GAUCHE NUL");

     BEGIN
          C := C (6 .. 9) & C (8 .. 9) & C (8 .. 9) & 0 & 0;
          FAILED ("DEBORDEMENT");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;

     RESULT;
END CONCAT2;
