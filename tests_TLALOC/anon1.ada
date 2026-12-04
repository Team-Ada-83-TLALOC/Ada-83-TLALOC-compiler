-- LOT 82 : PATRONS DES SOUS-TYPES ANONYMES, NOMMES D'APRES LEUR PORTEUR
-- DESIGNE D'UN TYPE D'ACCES (ACCESS ARR1 (1 .. 10), BORNES DYNAMIQUES) ;
-- COMPOSANT D'UN TYPE TABLEAU (ARRAY (...) OF STRING (F (3) .. 5)), ELABORE
-- UNE FOIS AVEC LE TYPE ; ALLOCATEUR NEW ARR1 (L .. H) ; G'FIRST, G'RANGE
-- D'UNE FONCTION RENDANT UN ACCES ; VUE COMPLETE D'UN PRIVE EN ACCES CONTRAINT
WITH REPORT; USE REPORT;
PROCEDURE ANON1 IS
     COMPTE : INTEGER := 0;
     FUNCTION F (X : INTEGER) RETURN INTEGER IS
     BEGIN
          COMPTE := COMPTE + 1;
          RETURN IDENT_INT (X);
     END F;

     PACKAGE PK IS
          TYPE P IS PRIVATE;
          FUNCTION FAIT RETURN P;
          FUNCTION LIT (X : P) RETURN INTEGER;
     PRIVATE
          TYPE REC (D : INTEGER) IS RECORD
               V : INTEGER := D;
          END RECORD;
          TYPE AREC IS ACCESS REC;
          TYPE P IS ACCESS REC (5);
     END PK;

     PACKAGE BODY PK IS
          FUNCTION FAIT RETURN P IS
          BEGIN
               RETURN NEW REC (5);
          END FAIT;
          FUNCTION LIT (X : P) RETURN INTEGER IS
          BEGIN
               RETURN X.V;
          END LIT;
     END PK;
BEGIN
     TEST ("ANON1", "PATRONS DES SOUS-TYPES ANONYMES PORTES (LOT 82)");
     DECLARE
          TYPE ARR1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
          TYPE ARR2 IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
          TYPE ACC1 IS ACCESS ARR1 (1 .. 10);
          TYPE ACC2 IS ACCESS ARR2 (1 .. 2, F (6) .. 7);
          TYPE ACCD IS ACCESS ARR1 (F (4) .. 6);
          TYPE MAT IS ARRAY (1 .. 2) OF STRING (F (3) .. 5);
          TYPE NC IS ARRAY (INTEGER RANGE <>) OF STRING (1 .. F (2));

          A1 : ACC1 := NEW ARR1 (1 .. 10);
          A2 : ACC2 := NEW ARR2 (1 .. 2, 6 .. 7);
          AD : ACCD;
          M  : MAT;
          N  : NC (1 .. 3);
          NB : INTEGER;

          FUNCTION G RETURN ACC1 IS
          BEGIN
               COMPTE := COMPTE + 100;
               RETURN A1;
          END G;
     BEGIN

          IF COMPTE /= 4 THEN
               FAILED ("CONTRAINTES ELABOREES" & INTEGER'IMAGE (COMPTE));
          END IF;

          A1 (3) := 5;
          IF A1'FIRST /= 1 OR A1'LAST /= 10 OR A1 (3) /= 5 OR A1'LENGTH /= 10 THEN
               FAILED ("A1");
          END IF;
          A2 (2, 7) := 27;
          IF A2'FIRST (2) /= 6 OR A2'LAST (2) /= 7 OR A2 (2, 7) /= 27 THEN
               FAILED ("A2");
          END IF;

          AD := NEW ARR1 (4 .. 6);
          AD (5) := 55;
          IF AD'FIRST /= 4 OR AD'LAST /= 6 OR AD (5) /= 55 THEN
               FAILED ("AD");
          END IF;

          M (2) := "XYZ";
          IF M (1)'FIRST /= 3 OR M (2)'LAST /= 5 OR M (2) /= "XYZ" OR M (2)(4) /= 'Y' THEN
               FAILED ("MAT");
          END IF;
          N (3) := "AB";
          IF N (3)'LAST /= 2 OR N (3) /= "AB" THEN
               FAILED ("NC");
          END IF;

          NB := COMPTE;
          AD := NEW ARR1 (F (4) .. F (6));
          IF AD'FIRST /= 4 OR AD'LAST /= 6 OR COMPTE /= NB + 2 THEN
               FAILED ("ALLOCATEUR");
          END IF;

          NB := COMPTE;
          IF G'FIRST /= 1 OR G'LAST /= 10 OR COMPTE /= NB + 200 THEN
               FAILED ("G'FIRST");
          END IF;
          FOR I IN G'RANGE LOOP
               NULL;
          END LOOP;

          IF PK.LIT (PK.FAIT) /= 5 THEN
               FAILED ("PRIVE EN ACCES CONTRAINT");
          END IF;

     END;

     RESULT;
END ANON1;
