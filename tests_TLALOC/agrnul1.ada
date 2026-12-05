-- AGRNUL1 : lot 92.
--   agregats tableaux (LRM 4.3.2) : premiere dimension NULLE, bornes non nulles
--   de la seconde hors du sous-type d'indice (c43206a) ; positionnel hors
--   contexte, S'FIRST + N - 1 > S'LAST (c43215b) ; choix d'un composant agregat
--   multidimensionnel evalues une fois par composant (c43208b).
WITH REPORT; USE REPORT;
PROCEDURE AGRNUL1 IS
     SUBTYPE ST1 IS INTEGER RANGE 10 .. 15;
     SUBTYPE ST2 IS INTEGER RANGE 1 .. 5;
     TYPE T2 IS ARRAY (ST2 RANGE <>, ST1 RANGE <>) OF INTEGER;
     TYPE ENUM IS (A, B, C, D);
     SUBTYPE STB IS ENUM RANGE A .. C;
     TYPE TB IS ARRAY (STB RANGE <>) OF INTEGER;
     TYPE TM IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TM2 IS TM (1 .. 2, 9 .. 10);
     NH : INTEGER := 0;
     PROCEDURE PROC1 (X : T2) IS
     BEGIN
          NULL;
     END PROC1;
     FUNCTION FUN1 RETURN TB IS
     BEGIN
          RETURN (1, 2, 3, 4);
     END FUN1;
     FUNCTION H (V : INTEGER) RETURN INTEGER IS
     BEGIN
          NH := NH + 1;
          RETURN V;
     END H;
BEGIN
     TEST ("AGRNUL1", "AGREGATS : DIMENSION NULLE, POSITIONNEL, CHOIX REPETES");
     BEGIN
          PROC1 ((5 .. 3 => (IDENT_INT (INTEGER'LAST - 1) .. IDENT_INT (INTEGER'LAST) => -2)));
          FAILED ("DIMENSION NULLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          PROC1 ((5 .. 3 => (IDENT_INT (11) .. IDENT_INT (12) => -2)));
     EXCEPTION
          WHEN OTHERS => FAILED ("DIMENSION NULLE CORRECTE REFUSEE");
     END;
     BEGIN
          IF FUN1'LENGTH = 4 THEN
               FAILED ("POSITIONNEL : LONGUEUR 4");
          END IF;
          FAILED ("POSITIONNEL : PAS DE CONSTRAINT_ERROR");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          B1 : ARRAY (2 .. 3, 1 .. 2) OF TM2;
     BEGIN
          B1 := (2 .. 3 => (1 .. 2 => (1 .. 2 => (H (9) .. H (10) => 7))));
          IF NH /= 8 THEN
               FAILED ("CHOIX INTERNES EVALUES" & INTEGER'IMAGE (NH) & " FOIS");
          END IF;
          IF B1 (3, 2)(2, 10) /= 7 THEN
               FAILED ("VALEUR B1");
          END IF;
     END;
     RESULT;
END AGRNUL1;
