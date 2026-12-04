-- ACCCONTR1 : lot 88.
--   contraintes d'un sous-type d'acces anonyme (LRM 3.7.2, 3.6.1, 4.8) :
--   ACC (E) en objet, en composant de tableau et de record, en designe d'un
--   type d'acces, en allocateur ; ACC (L .. R) d'un tableau : intervalle dans le
--   sous-type d'indice.
WITH REPORT; USE REPORT;
PROCEDURE ACCCONTR1 IS
     TYPE REC (D : POSITIVE) IS RECORD NULL; END RECORD;
     TYPE ACC IS ACCESS REC;
     TYPE ACC_ACC IS ACCESS ACC;
     TYPE INT IS RANGE 1 .. 5;
     TYPE UA IS ARRAY (INT RANGE <>) OF INTEGER;
     TYPE A_UA IS ACCESS UA;
     TYPE AA_UA IS ACCESS A_UA;
     N : INTEGER := 0;
     V : AA_UA;
     W : ACC_ACC;
BEGIN
     TEST ("ACCCONTR1", "LOT 88 : CONTRAINTES D'ACCES ANONYMES");

     BEGIN
          DECLARE X : ACC (IDENT_INT (-1)); BEGIN FAILED ("1"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (1 .. 2) OF ACC (IDENT_INT (-1)); BEGIN FAILED ("2"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE R IS RECORD C : ACC (IDENT_INT (-1)); END RECORD; BEGIN FAILED ("3"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE P IS ACCESS ACC (IDENT_INT (-1)); BEGIN FAILED ("4"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          W := NEW ACC (IDENT_INT (-1));
          FAILED ("5");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          V := NEW A_UA (1 .. INT (IDENT_INT (6)));
          FAILED ("6");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 6 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     BEGIN
          W := NEW ACC (IDENT_INT (3));
          V := NEW A_UA (2 .. INT (IDENT_INT (4)));
     EXCEPTION WHEN OTHERS => FAILED ("VALEURS LICITES");
     END;

     RESULT;
END ACCCONTR1;
