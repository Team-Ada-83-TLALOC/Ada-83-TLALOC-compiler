-- ORDRE94 : lot 94.
--   Contraintes des composants evaluees dans l'ordre des composants (LRM 3.7,
--   c37010a) ; objets multiples a acces contraint (c32001d) et a valeur
--   initiale d'appel (c32001e) : une evaluation de la contrainte par objet,
--   avant la valeur initiale ; sous-type composant anonyme d'un tableau
--   anonyme (c32107a C) ; acces a tableau contraint (c32107a G) ; choix
--   intervalle d'un agregat evalue une fois (LRM 4.3.2).
WITH REPORT; USE REPORT;
PROCEDURE ORDRE94 IS
     TYPE R (D : INTEGER) IS
          RECORD
               NULL;
          END RECORD;
     TYPE ACCR IS ACCESS R;
     TYPE ARR IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
     TYPE ACCA IS ACCESS ARR;
     TYPE CELL (SIZE : INTEGER) IS
          RECORD
               VALUE : INTEGER;
          END RECORD;
     TYPE LINK IS ACCESS CELL;
     TYPE VECTOR IS ARRAY (NATURAL RANGE <>) OF INTEGER;
     TYPE PVEC IS ACCESS VECTOR;

     BUMP : INTEGER := 0;
     DER  : INTEGER := 0;

     FUNCTION F RETURN INTEGER IS
     BEGIN
          BUMP := BUMP + 1;
          RETURN BUMP;
     END F;

     FUNCTION G RETURN INTEGER IS
     BEGIN
          BUMP := BUMP + 1;
          DER := BUMP;
          RETURN BUMP;
     END G;

     FUNCTION INIT (I : INTEGER) RETURN CELL IS
     BEGIN
          RETURN (DER, I);
     END INIT;

BEGIN
     TEST ("ORDRE94", "ORDRE ET UNICITE DES EVALUATIONS DE CONTRAINTES");

     DECLARE
          TYPE REC1 IS
               RECORD
                    A1 : R (D => F);
                    B1 : STRING (1 .. F);
                    C1 : ACCR (F);
               END RECORD;
          R1 : REC1;
     BEGIN
          IF R1.A1.D /= 1 OR R1.B1'LAST /= 2 THEN
               FAILED ("ORDRE DES COMPOSANTS");
          END IF;
          R1.C1 := NEW R'(D => 3);
     EXCEPTION
          WHEN OTHERS =>
               FAILED ("EXCEPTION - COMPOSANTS");
     END;

     BUMP := 0;
     DECLARE
          L1, L2 : LINK (G) := NEW CELL'(DER, F);
     BEGIN
          IF L1.SIZE /= 1 OR L1.VALUE /= 2 OR L2.SIZE /= 3 OR L2.VALUE /= 4 THEN
               FAILED ("OBJETS MULTIPLES D'ACCES");
          END IF;
     EXCEPTION
          WHEN OTHERS =>
               FAILED ("EXCEPTION - OBJETS MULTIPLES D'ACCES");
     END;

     BUMP := 0;
     DECLARE
          C1, C2 : CELL (G) := INIT (IDENT_INT (7));
     BEGIN
          IF C1.SIZE /= 1 OR C2.SIZE /= 2 OR C2.VALUE /= 7 THEN
               FAILED ("OBJETS MULTIPLES, VALEUR D'APPEL");
          END IF;
     EXCEPTION
          WHEN OTHERS =>
               FAILED ("EXCEPTION - OBJETS MULTIPLES, VALEUR D'APPEL");
     END;

     BUMP := 0;
     DECLARE
          A1 : ARRAY (1 .. 3) OF INTEGER RANGE 1 .. F * 10;
     BEGIN
          A1 (1) := 10;
          BEGIN
               A1 (2) := IDENT_INT (11);
               FAILED ("COMPOSANT HORS DU SOUS-TYPE ANONYME");
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    NULL;
          END;
          IF BUMP /= 1 THEN
               FAILED ("SOUS-TYPE COMPOSANT EVALUE" & INTEGER'IMAGE (BUMP) & " FOIS");
          END IF;
     END;

     BUMP := 0;
     DECLARE
          A1 : ACCA (1 .. G) := NEW ARR (1 .. DER);
          V  : PVEC := NEW VECTOR'(1 .. F => F);
     BEGIN
          IF A1'LAST /= 1 OR V'LAST /= 2 OR V (1) /= 3 OR V (2) /= 4 OR BUMP /= 4 THEN
               FAILED ("ACCES A TABLEAU, AGREGAT");
          END IF;
     EXCEPTION
          WHEN OTHERS =>
               FAILED ("EXCEPTION - ACCES A TABLEAU, AGREGAT");
     END;

     RESULT;
END ORDRE94;
