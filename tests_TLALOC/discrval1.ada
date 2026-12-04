-- DISCRVAL1 : lot 87.
--   valeurs de discriminant controlees contre le sous-type du discriminant
--   (LRM 3.7.2) sans contrainte dependante : sous-type, composant de type
--   tableau (contraint, non contraint, statique ou non), composant de record,
--   objet, record dynamique, type d'acces contraint.
WITH REPORT; USE REPORT;
PROCEDURE DISCRVAL1 IS
     TYPE REC (D : POSITIVE) IS RECORD NULL; END RECORD;
     TYPE REC2 (D : POSITIVE) IS RECORD S : STRING (1 .. D); END RECORD;
     N : INTEGER := 0;
BEGIN
     TEST ("DISCRVAL1", "LOT 87 : VALEURS DE DISCRIMINANT");

     BEGIN
          DECLARE SUBTYPE S IS REC (IDENT_INT (-1)); BEGIN FAILED ("1"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (1 .. 10) OF REC (IDENT_INT (-1)); BEGIN FAILED ("2"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE R1 IS RECORD X : REC (IDENT_INT (-1)); END RECORD; BEGIN FAILED ("3"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE X : REC (IDENT_INT (-1)); BEGIN FAILED ("4"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (1 .. 10) OF REC (-1); BEGIN FAILED ("5"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (1 .. 10) OF REC2 (IDENT_INT (-1)); BEGIN FAILED ("6"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (INTEGER RANGE <>) OF REC (IDENT_INT (-1)); BEGIN FAILED ("7"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE P IS ACCESS REC (IDENT_INT (-1)); BEGIN FAILED ("8"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 8 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     DECLARE
          TYPE A IS ARRAY (1 .. 2) OF REC (IDENT_INT (3));
          X : A;
     BEGIN
          IF X (2).D /= 3 THEN FAILED ("VALEUR"); END IF;
     EXCEPTION WHEN OTHERS => FAILED ("VALEUR LICITE");
     END;

     RESULT;
END DISCRVAL1;
