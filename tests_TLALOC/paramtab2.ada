-- PARAMTAB2 : lot 92.
--   actuel APPEL DE FONCTION (resultat tableau non contraint) d'un formel de
--   sous-type tableau CONTRAINT : bornes egales a celles du formel, sinon
--   CONSTRAINT_ERROR avant l'appel (LRM 6.4.1, c34005u).
WITH REPORT; USE REPORT;
PROCEDURE PARAMTAB2 IS
     SUBTYPE INDEX IS INTEGER RANGE 0 .. 10;
     TYPE P1 IS ARRAY (INDEX RANGE <>) OF INTEGER;
     TYPE P2 IS ARRAY (INDEX RANGE <>, INDEX RANGE <>) OF INTEGER;
     SUBTYPE S1 IS P1 (4 .. 5);
     SUBTYPE S2 IS P2 (4 .. 5, 6 .. 8);
     APPELS : INTEGER := 0;
     FUNCTION F1 (A, B : INDEX) RETURN P1 IS
          R : P1 (A .. B) := (OTHERS => 0);
     BEGIN
          RETURN R;
     END F1;
     FUNCTION F2 (A, B, C, D : INDEX) RETURN P2 IS
          R : P2 (A .. B, C .. D) := (OTHERS => (OTHERS => 0));
     BEGIN
          RETURN R;
     END F2;
     PROCEDURE R1 (Y : S1) IS
     BEGIN
          APPELS := APPELS + 1;
     END R1;
     PROCEDURE R2 (Y : S2) IS
     BEGIN
          APPELS := APPELS + 1;
     END R2;
BEGIN
     TEST ("PARAMTAB2", "ACTUEL FONCTION D'UN FORMEL TABLEAU CONTRAINT");
     BEGIN
          R1 (F1 (4, 6));
          FAILED ("R1 (4 .. 6)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          R2 (F2 (4, 6, 6, 8));
          FAILED ("R2 (4 .. 6, 6 .. 8)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          R2 (F2 (4, 5, 6, 7));
          FAILED ("R2 (4 .. 5, 6 .. 7)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     R1 (F1 (4, 5));
     R2 (F2 (4, 5, 6, 8));
     IF APPELS /= 2 THEN
          FAILED ("APPELS CORRECTS NON FAITS");
     END IF;
     RESULT;
END PARAMTAB2;
