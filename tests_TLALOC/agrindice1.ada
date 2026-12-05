-- AGRINDICE1 : lot 93.
--   agregats tableaux (LRM 3.6, 4.3.2) : choix d'une dimension hors du sous-type
--   d'indice (TYPE A IS ARRAY (1 .. 3) : sous-type d'indice 1 .. 3, c36004a ;
--   WEEKDAY, c52101a) ; constante non contrainte a intervalle nul (10 .. 9,
--   c36174a) ; concatenation de chaines nulles ; tableau 4-D de chaines vides ;
--   ("WHO") parenthese en composant contraint (c42007f) ; borne non evaluee deux
--   fois (A : ARRAY (1 .. H) := (1 .. H1 => ...), c32107a).
WITH REPORT; USE REPORT;
PROCEDURE AGRINDICE1 IS
     TYPE DAY IS (MON, TUE, WED, THU, FRI, SAT, SUN);
     SUBTYPE WEEKDAY IS DAY RANGE MON .. FRI;
     TYPE ARRW IS ARRAY (WEEKDAY RANGE <>) OF INTEGER;
     TYPE A1 IS ARRAY (1 .. 3) OF INTEGER;
     SUBTYPE AR1_3 IS INTEGER RANGE 1 .. 3;
     TYPE A3 IS ARRAY (AR1_3 RANGE <>) OF INTEGER;
     NORM : ARRW (MON .. FRI);
     OBJ1 : A1;
     OBJ3 : A3 (1 .. 3);
     S0 : CONSTANT STRING := "";
     S2 : CONSTANT STRING := (1 .. 0 => 'Z');
     S3 : CONSTANT STRING := ('A', 'B', 'C');
     S9 : CONSTANT STRING := S0 & S2 & S3 (3 .. 1);
     S10 : CONSTANT STRING := (10 .. 9 => 'Q');
     TYPE A4 IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>,
                       INTEGER RANGE <>, INTEGER RANGE <>) OF STRING (1 .. 0);
     C4 : CONSTANT A4 := (-6 .. -4 => (4 .. 5 => (-4 .. -5 => (1000 .. 2000 => S9))));
     TYPE SF IS RANGE 2 .. 6;
     TYPE BASE IS ARRAY (SF RANGE <>) OF CHARACTER;
     SUBTYPE TF1 IS BASE (3 .. 5);
     TYPE TF2 IS ARRAY (1 .. 2) OF TF1;
     TYPE TFR IS
          RECORD
               REC : TF1;
          END RECORD;
     F1 : TF2;
     F2 : TFR;
     NH : INTEGER := 0;
     H1 : INTEGER := 0;
     FUNCTION H RETURN INTEGER IS
     BEGIN
          NH := NH + 1;
          H1 := 3;
          RETURN 3;
     END H;
     PROCEDURE ESSAI (K : INTEGER) IS
     BEGIN
          CASE K IS
               WHEN 1 => OBJ1 := (2 .. 4 => 0);
               WHEN 2 => OBJ3 := (0 .. 2 => 0);
               WHEN 3 => NORM := (WED .. SUN => 0);
               WHEN 4 => F1 := (1 .. 2 => ("WHO"));
               WHEN 5 => F2 := (REC => ("WHY"));
               WHEN OTHERS => NULL;
          END CASE;
          FAILED ("PAS DE CONSTRAINT_ERROR - " & INTEGER'IMAGE (K));
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END ESSAI;
BEGIN
     TEST ("AGRINDICE1", "BORNES ET SOUS-TYPES D'INDICE DES AGREGATS");
     FOR K IN 1 .. 5 LOOP
          ESSAI (K);
     END LOOP;
     OBJ1 := (1 .. 3 => 7);
     NORM := (MON .. FRI => 1);
     F1 := (1 .. 2 => "WHO");
     IF OBJ1 (3) /= 7 OR NORM (FRI) /= 1 OR F1 (2) (5) /= 'O' THEN
          FAILED ("AGREGATS JUSTES");
     END IF;
     IF S2'FIRST /= 1 OR S2'LAST /= 0 OR S10'FIRST /= 10 OR S10'LAST /= 9
        OR S9'FIRST /= 3 OR S9'LAST /= 1 THEN
          FAILED ("BORNES DES CONSTANTES NULLES");
     END IF;
     IF C4'FIRST (1) /= -6 OR C4'LAST (4) /= 2000 OR C4'LAST (3) /= -5 THEN
          FAILED ("BORNES DE C4");
     END IF;
     DECLARE
          A : CONSTANT ARRAY (1 .. H) OF INTEGER := (1 .. H1 => 5);
     BEGIN
          IF NH /= 1 OR A (3) /= 5 THEN
               FAILED ("H EVALUE" & INTEGER'IMAGE (NH) & " FOIS");
          END IF;
     END;
     RESULT;
END AGRINDICE1;
