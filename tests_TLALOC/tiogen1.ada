WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE TIOGEN1 IS
     -- LOT 69 : GENERIQUES DE TEXT_IO PAR COPIE.  SOUS-TYPES CONTRAINTS
     -- (LES CALCULS INTERNES DE FLOAT_IO SORTAIENT DU SOUS-TYPE NUM) ;
     -- FLOTTANT DE 3 CHIFFRES RELU EXACTEMENT ; DEFAUTS FORE ET AFT D'UN
     -- FIXE ; INSTANCES DANS UN SOUS-PROGRAMME INTERNE.
     TYPE FL IS NEW FLOAT RANGE -3.0 .. 3.0;
     TYPE F3 IS DIGITS 3;
     TYPE FX IS DELTA 0.125 RANGE -10.0 .. 10.0;
     S : STRING (1 .. 20);

     PROCEDURE INTERNE IS
          PACKAGE FIO IS NEW FLOAT_IO (FL);
          PACKAGE F3IO IS NEW FLOAT_IO (F3);
          PACKAGE XIO IS NEW FIXED_IO (FX);
          PACKAGE IIO IS NEW INTEGER_IO (NATURAL);
          X : FL := 0.0;
          Y : F3 := 0.0;
          V : F3 := -1.225;
          L : POSITIVE;
          N : NATURAL := 0;
     BEGIN
          FIO.GET ("-3.0", X, L);
          IF X /= -3.0 THEN FAILED ("FLOAT_IO : GET -3.0"); END IF;
          FIO.PUT (S, X, 2, 0);
          IF S (S'LAST - 4 .. S'LAST) /= "-3.00" THEN FAILED ("FLOAT_IO : PUT " & S); END IF;
          BEGIN
               FIO.GET ("5.0", X, L);
               FAILED ("FLOAT_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
          F3IO.GET ("-1_2.2_5E-1", Y, L);
          IF Y /= V THEN FAILED ("FLOAT_IO : DIGITS 3 RELU"); END IF;
          IF XIO.DEFAULT_FORE /= 3 OR XIO.DEFAULT_AFT /= 1 THEN FAILED ("FIXED_IO : FORE, AFT"); END IF;
          XIO.PUT (S, 2.25);
          IF S (S'LAST - 2 .. S'LAST) /= "2.2" AND S (S'LAST - 2 .. S'LAST) /= "2.3" THEN
               FAILED ("FIXED_IO : PUT " & S);
          END IF;
          IIO.GET (" 17", N, L);
          IF N /= 17 THEN FAILED ("INTEGER_IO : GET"); END IF;
          BEGIN
               IIO.GET ("-1", N, L);
               FAILED ("INTEGER_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;

BEGIN
     TEST ("TIOGEN1", "GENERIQUES DE TEXT_IO PAR COPIE");
     INTERNE;
     RESULT;
END TIOGEN1;
