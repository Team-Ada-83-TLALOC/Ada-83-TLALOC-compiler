-- COMPAT3 : lot 92.
--   compatibilite de la contrainte d'un type derive avec le sous-type parent
--   (LRM 3.3.2, 3.4, c34011b) : enumeration, flottant, fixe ; contrainte d'indice
--   d'un acces a tableau, en sous-type et en type derive.
WITH REPORT; USE REPORT;
PROCEDURE COMPAT3 IS
     SUBTYPE BOOL IS BOOLEAN RANGE FALSE .. FALSE;
     SUBTYPE FLT IS FLOAT RANGE -10.0 .. 10.0;
     SUBTYPE DUR IS DURATION RANGE 0.0 .. 10.0;
     SUBTYPE INT IS INTEGER RANGE 0 .. 10;
     TYPE ARR IS ARRAY (INT RANGE <>) OF INTEGER;
     TYPE ACC_ARR IS ACCESS ARR;
     PROCEDURE ESSAI (K : INTEGER) IS
     BEGIN
          CASE K IS
               WHEN 1 =>
                    DECLARE TYPE T IS NEW BOOL RANGE FALSE .. IDENT_BOOL (TRUE); BEGIN NULL; END;
               WHEN 2 =>
                    DECLARE TYPE T IS NEW FLT RANGE 0.0 .. 20.0; BEGIN NULL; END;
               WHEN 3 =>
                    DECLARE TYPE T IS NEW DUR RANGE -1.0 .. 5.0; BEGIN NULL; END;
               WHEN 4 =>
                    DECLARE SUBTYPE T IS ACC_ARR (0 .. IDENT_INT (11)); BEGIN NULL; END;
               WHEN 5 =>
                    DECLARE TYPE T IS NEW ACC_ARR (0 .. IDENT_INT (11)); BEGIN NULL; END;
               WHEN OTHERS => NULL;
          END CASE;
          FAILED ("PAS DE CONSTRAINT_ERROR - " & INTEGER'IMAGE (K));
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END ESSAI;
BEGIN
     TEST ("COMPAT3", "CONTRAINTES DES TYPES DERIVES ET DES ACCES A TABLEAU");
     FOR K IN 1 .. 5 LOOP
          ESSAI (K);
     END LOOP;
     DECLARE
          TYPE T1 IS NEW BOOL RANGE FALSE .. FALSE;
          TYPE T2 IS NEW FLT RANGE 0.0 .. 5.0;
          TYPE T3 IS NEW ACC_ARR (0 .. IDENT_INT (10));
     BEGIN
          IF T2'LAST /= 5.0 THEN
               FAILED ("T2'LAST");
          END IF;
     EXCEPTION
          WHEN OTHERS => FAILED ("CONTRAINTES COMPATIBLES REFUSEES");
     END;
     RESULT;
END COMPAT3;
