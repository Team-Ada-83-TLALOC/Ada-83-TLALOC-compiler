-- COMPAT2 : lot 91.
--   compatibilite des contraintes avec la marque (LRM 3.3.2, 3.4, 3.7.2) :
--   type derive NEW T RANGE L .. R ; ACCESS S RANGE L .. R ; SUBTYPE S RANGE
--   A'RANGE ; ACCESS T (E) avec T encore incomplet, controle a la declaration
--   complete de T.
WITH REPORT; USE REPORT;
PROCEDURE COMPAT2 IS
     TYPE INT IS RANGE 1 .. 10;
     SUBTYPE SUBI IS INTEGER RANGE -10 .. 10;
     TYPE A1 IS ARRAY (0 .. 11) OF INTEGER;
     PROCEDURE ESSAI (K : INTEGER) IS
     BEGIN
          CASE K IS
               WHEN 1 =>
                    DECLARE TYPE T IS NEW INT RANGE 1 .. INT'SUCC (10); BEGIN NULL; END;
               WHEN 2 =>
                    DECLARE TYPE T IS ACCESS SUBI RANGE SUBI (IDENT_INT (-11)) .. 0; BEGIN NULL; END;
               WHEN 3 =>
                    DECLARE SUBTYPE T IS SUBI RANGE A1'RANGE; BEGIN NULL; END;
               WHEN 4 =>
                    DECLARE
                         PACKAGE P IS
                              TYPE CONS (D : INTEGER);
                              TYPE ACC IS ACCESS CONS (IDENT_INT (11));
                              SUBTYPE SM IS INTEGER RANGE 1 .. 10;
                              TYPE REC (D1 : SM) IS RECORD NULL; END RECORD;
                              TYPE CONS (D : INTEGER) IS RECORD
                                   C : REC (D);
                              END RECORD;
                         END P;
                    BEGIN
                         NULL;
                    END;
               WHEN OTHERS => NULL;
          END CASE;
          FAILED ("PAS DE CONSTRAINT_ERROR - " & INTEGER'IMAGE (K));
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END ESSAI;
BEGIN
     TEST ("COMPAT2", "LOT 91 : COMPATIBILITE DES CONTRAINTES AVEC LA MARQUE");
     FOR K IN 1 .. 4 LOOP
          ESSAI (K);
     END LOOP;
     DECLARE
          TYPE T1 IS NEW INT RANGE 2 .. 9;
          TYPE T2 IS ACCESS SUBI RANGE 0 .. 10;
          SUBTYPE T3 IS SUBI RANGE A1'FIRST .. 10;
          X : T2 := NEW SUBI'(3);
     BEGIN
          IF T1'LAST /= 9 OR X.ALL /= 3 OR T3'FIRST /= 0 THEN
               FAILED ("VALEURS JUSTES");
          END IF;
     END;
     RESULT;
END COMPAT2;
