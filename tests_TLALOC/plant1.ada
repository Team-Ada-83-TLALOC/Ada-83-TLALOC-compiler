-- LOT 80 : FORMES QUI FAISAIENT PLANTER L'EXPANSEUR
-- X'RANGE ET SOUS-TYPE DISCRET LA OU UN INTERVALLE EST ATTENDU (SOUS-TYPE,
-- TRANCHE, AGREGAT) ; A (I)'FIRST/'LAST/'LENGTH/'SIZE, TRANCHE'LENGTH ;
-- TABLEAU STATIQUE NUL ; AGREGAT QUALIFIE D'UN TYPE PRIVE ; SOUS-AGREGAT
-- ENTRE PARENTHESES ; COMPOSANT DE SOUS-TYPE SCALAIRE ANONYME ; AGREGAT
-- ACTUEL D'UN FORMEL DE TYPE TABLEAU CONTRAINT
WITH REPORT; USE REPORT;
PROCEDURE PLANT1 IS
     TYPE VEC IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     V : VEC (2 .. 6) := (10, 20, 30, 40, 50);
     W : VEC (1 .. 10) := (OTHERS => 0);
     SUBTYPE IDX IS INTEGER RANGE V'RANGE;
     SUBTYPE TROIS IS INTEGER RANGE 3 .. 5;
     TYPE MAT IS ARRAY (1 .. 2) OF STRING (3 .. 5);
     M : MAT := ("ABC", "DEF");
     TYPE NUL IS ARRAY (3 .. 1) OF INTEGER;
     N : NUL;
     COMPTE : INTEGER := 0;
     TYPE E IS (E1, E2, E3);
     TYPE VEC1 IS ARRAY (POSITIVE RANGE <>) OF INTEGER;   -- LOT 92 : ((1, 2, 3)) A POUR BORNES
     TYPE R IS RECORD                                     -- POSITIVE'FIRST .. (LRM 4.3.2, 4.3.1)
          C : E RANGE E2 .. E3 := E2;
          T : VEC1 (1 .. 3);
     END RECORD;
     TYPE A2 IS ARRAY (1 .. 2, 1 .. 2) OF INTEGER;
     RR : R;

     PACKAGE PK IS
          TYPE P IS PRIVATE;
          FUNCTION FAIT (X : INTEGER) RETURN P;
          FUNCTION LIT (Y : P) RETURN INTEGER;
     PRIVATE
          TYPE P IS RECORD
               A, B : INTEGER;
          END RECORD;
     END PK;

     PACKAGE BODY PK IS
          FUNCTION FAIT (X : INTEGER) RETURN P IS
          BEGIN
               RETURN P'(X, X + 1);
          END FAIT;
          FUNCTION LIT (Y : P) RETURN INTEGER IS
          BEGIN
               RETURN Y.A + Y.B;
          END LIT;
     END PK;

     FUNCTION F (I : INTEGER) RETURN INTEGER IS
     BEGIN
          COMPTE := COMPTE + 1;
          RETURN I;
     END F;

     FUNCTION REC RETURN R IS
     BEGIN
          RETURN ((E3, (7, 8, 9)));
     END REC;

     FUNCTION TRACE (X : A2) RETURN INTEGER IS
     BEGIN
          RETURN X (1, 1) + X (2, 2);
     END TRACE;
BEGIN
     TEST ("PLANT1", "FORMES QUI FAISAIENT PLANTER L'EXPANSEUR (LOT 80)");

     IF IDX'FIRST /= 2 OR IDX'LAST /= 6 THEN
          FAILED ("SUBTYPE IDX");
     END IF;
     W (V'RANGE) := V;
     W (TROIS) := (OTHERS => 7);
     IF W /= (0, 10, 7, 7, 7, 50, 0, 0, 0, 0) THEN
          FAILED ("TRANCHES");
     END IF;
     IF V (IDX) /= V OR V (TROIS)'FIRST /= 3 OR W (IDENT_INT (4) .. 8)'LENGTH /= 5 THEN
          FAILED ("V (IDX), TRANCHE'LENGTH");
     END IF;
     DECLARE
          X : VEC (V'RANGE) := (V'RANGE => 1);
     BEGIN
          IF X'FIRST /= 2 OR X'LAST /= 6 OR X (6) /= 1 THEN
               FAILED ("AGREGAT (V'RANGE => 1)");
          END IF;
     END;

     IF M (1)'FIRST /= 3 OR M (2)'LAST /= 5 OR M (IDENT_INT (1))'LENGTH /= 3 THEN
          FAILED ("M (I)'FIRST");
     END IF;
     IF M (F (1))'SIZE /= 3 * CHARACTER'SIZE OR COMPTE /= 1 THEN
          FAILED ("M (F (1))'SIZE" & INTEGER'IMAGE (COMPTE));
     END IF;

     IF N'LENGTH /= 0 THEN
          FAILED ("TABLEAU NUL");
     END IF;

     IF PK.LIT (PK.FAIT (4)) /= 9 THEN
          FAILED ("AGREGAT QUALIFIE PRIVE");
     END IF;

     RR := (C => E2, T => ((1, 2, 3)));
     IF RR.T (3) /= 3 OR REC.T (2) /= 8 OR REC.C /= E3 THEN
          FAILED ("SOUS-AGREGAT ENTRE PARENTHESES");
     END IF;
     W (1 .. 3) := ((4, 5, 6));
     IF W (2) /= 5 THEN
          FAILED ("TRANCHE := ((...))");
     END IF;

     IF TRACE (((1, 0), (0, 1))) /= 2 THEN
          FAILED ("AGREGAT ACTUEL A2");
     END IF;

     RESULT;
END PLANT1;
