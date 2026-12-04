-- COMPATIDX1 : lot 87.
--   compatibilite des intervalles discrets ecrits MARQUE RANGE L .. R
--   (LRM 3.3.2, 3.6.1) : type tableau, type derive, objet, type d'acces, boucle,
--   choix d'agregat, tranche ; contrainte d'indice dans le sous-type d'indice de
--   la base ; intervalles nuls admis ; objet a contrainte T RANGE F'RANGE.
WITH REPORT; USE REPORT;
PROCEDURE COMPATIDX1 IS
     TYPE INT_10 IS NEW INTEGER RANGE -10 .. 10;
     SUBTYPE I_5 IS INT_10 RANGE -5 .. 5;
     TYPE I_5_ARRAY IS ARRAY (I_5 RANGE <>) OF I_5;
     TYPE WEEK IS (SUN, MON, TUE, WED, THU, FRI, SAT);
     TYPE WEEK_ARRAY IS ARRAY (WEEK RANGE <>) OF WEEK;
     SUBTYPE WORK_WEEK IS WEEK RANGE MON .. FRI;
     SUBTYPE MID_WEEK IS WORK_WEEK RANGE TUE .. THU;
     TYPE ARR_TYPE IS ARRAY (INTEGER RANGE IDENT_INT (1) .. IDENT_INT (10)) OF INTEGER;
     N : INTEGER := 0;
     FUNCTION F RETURN ARR_TYPE IS
     BEGIN
          RETURN (ARR_TYPE'RANGE => 0);
     END F;
BEGIN
     TEST ("COMPATIDX1", "LOT 87 : COMPATIBILITE DES INTERVALLES DISCRETS");

     BEGIN
          DECLARE TYPE A IS ARRAY (I_5 RANGE 0 .. 6) OF I_5; BEGIN FAILED ("1"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE A IS ARRAY (I_5 RANGE 0 .. INT_10 (IDENT_INT (6))) OF I_5; BEGIN FAILED ("2"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE X : I_5_ARRAY (I_5 RANGE 0 .. 6); BEGIN FAILED ("3"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE P IS ACCESS I_5_ARRAY (0 .. 6); BEGIN FAILED ("4"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          FOR I IN I_5 RANGE 0 .. INT_10 (IDENT_INT (6)) LOOP NULL; END LOOP;
          FAILED ("5");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE TYPE W IS NEW WEEK_ARRAY (MID_WEEK RANGE SUN .. TUE); BEGIN FAILED ("6"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     DECLARE
          W : WEEK_ARRAY (MID_WEEK);
     BEGIN
          W := (MID_WEEK RANGE MON .. WED => WED);
          FAILED ("7");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     DECLARE
          W : WEEK_ARRAY (WORK_WEEK);
     BEGIN
          W := (W'RANGE => WED);
          W (MON .. WED) := W (MID_WEEK RANGE MON .. WED);
          FAILED ("8");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     DECLARE
          X : INTEGER RANGE F'RANGE;
     BEGIN
          X := IDENT_INT (0);
          FAILED ("9");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 9 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     BEGIN
          DECLARE
               TYPE A IS ARRAY (I_5 RANGE 7 .. 6) OF I_5;
               X : I_5_ARRAY (I_5 RANGE -10 .. -11);
          BEGIN
               FOR I IN MID_WEEK RANGE SAT .. SUN LOOP FAILED ("VIDE"); END LOOP;
          END;
     EXCEPTION WHEN OTHERS => FAILED ("INTERVALLE NUL");
     END;

     RESULT;
END COMPATIDX1;
