-- AGRPAREN1 : lot 92.
--   bornes d'un sous-agregat composant (LRM 4.3.2, c43004b/c, c43205f) :
--   ((positionnel)) entre parentheses -- borne basse = 'FIRST du sous-type
--   d'indice, pas la contrainte du composant ; sous-type composant a bornes
--   dynamiques ; composant record tableau statique ou dependant d'un
--   discriminant ; composant de sous-type prive contraint ; litteral chaine
--   pour plusieurs composants (P | R => "ABC").
WITH REPORT; USE REPORT;
PROCEDURE AGRPAREN1 IS
     TYPE SUBINT IS RANGE 1 .. 10;
     TWO  : SUBINT := SUBINT (IDENT_INT (2));
     FOUR : SUBINT := SUBINT (IDENT_INT (4));
     ONE  : INTEGER := IDENT_INT (1);
     TEN  : INTEGER := IDENT_INT (10);
     TYPE OTHER_ARRAY IS ARRAY (SUBINT RANGE <>) OF INTEGER;
     SUBTYPE OA  IS OTHER_ARRAY (2 .. 4);
     SUBTYPE OA2 IS OTHER_ARRAY (TWO .. FOUR);
     SUBTYPE SUBINTEGER IS INTEGER RANGE ONE .. TEN;
     TYPE OTHER_ARRAY2 IS ARRAY (SUBINTEGER RANGE <>) OF BOOLEAN;
     SUBTYPE OA3 IS OTHER_ARRAY2 (2 .. 4);
     TYPE ARR  IS ARRAY (1 .. 1) OF OA;
     TYPE ARR2 IS ARRAY (1 .. 1) OF OA2;
     TYPE ARR3 IS ARRAY (1 .. 1) OF OA3;
     TYPE REC (D : SUBINT := 4) IS
          RECORD
               ARR_VAR : OTHER_ARRAY (2 .. D);
          END RECORD;
     TYPE RECS IS
          RECORD
               C : OA;
          END RECORD;
     PACKAGE P IS
          TYPE PRIV (D : INTEGER := 0) IS PRIVATE;
          FUNCTION INIT (I : INTEGER) RETURN PRIV;
     PRIVATE
          TYPE PRIV (D : INTEGER := 0) IS
               RECORD
                    NULL;
               END RECORD;
     END P;
     TYPE RECP IS
          RECORD
               H : P.PRIV (0);
          END RECORD;
     TYPE RECCH IS
          RECORD
               P, Q, R : STRING (1 .. 3);
          END RECORD;
     A : ARR;
     C : ARR2;
     E : ARR3;
     B : REC;
     S : RECS;
     Y : RECP;
     PACKAGE BODY P IS
          FUNCTION INIT (I : INTEGER) RETURN PRIV IS
               X : PRIV (I);
          BEGIN
               RETURN X;
          END INIT;
     END P;
     PROCEDURE ESSAI (K : INTEGER) IS
     BEGIN
          CASE K IS
               WHEN 1 => A := (1 => ((5, 10, 15)));
               WHEN 2 => C := (1 => (1 => 1, 2 => 2, 3 => 3));
               WHEN 3 => C := (1 => ((5, 10, 15)));
               WHEN 4 => E := (1 => ((FALSE, FALSE, TRUE)));
               WHEN 5 => B := (D => 4, ARR_VAR => ((1, 2, 3)));
               WHEN 6 => S := (C => ((1, 2, 3)));
               WHEN 7 => Y := (H => P.INIT (1));
               WHEN OTHERS => NULL;
          END CASE;
          FAILED ("PAS DE CONSTRAINT_ERROR - " & INTEGER'IMAGE (K));
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END ESSAI;
BEGIN
     TEST ("AGRPAREN1", "BORNES DES SOUS-AGREGATS COMPOSANTS");
     FOR K IN 1 .. 7 LOOP
          ESSAI (K);
     END LOOP;
     BEGIN
          A := (1 => (5, 10, 15));
          C := (1 => (2 => 1, 3 => 2, 4 => 3));
          B := (D => 4, ARR_VAR => (1, 2, 3));
          S := (C => (1, 2, 3));
          Y := (H => P.INIT (0));
          IF A (1)(2) /= 5 OR C (1)(4) /= 3 OR B.ARR_VAR (4) /= 3 OR S.C (3) /= 2 THEN
               FAILED ("VALEURS");
          END IF;
     EXCEPTION
          WHEN OTHERS => FAILED ("AGREGATS CORRECTS REFUSES");
     END;
     DECLARE
          X : RECCH := (P | R => "ABC", Q => "DEF");
     BEGIN
          IF X.P /= "ABC" OR X.R /= "ABC" OR X.Q /= "DEF" THEN
               FAILED ("P | R => ""ABC""");
          END IF;
     END;
     RESULT;
END AGRPAREN1;
