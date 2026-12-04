-- PARAMTAB1 : lot 89.
--   objet tableau actuel d'un formel CONTRAINT (LRM 6.4.1, 3.6.1) : en tout
--   mode, il doit appartenir au sous-type du formel -- bornes egales, controlees
--   avant l'appel (pas de glissement en Ada 83).  Actuel S (V) d'un formel out
--   scalaire : pas de controle avant l'appel, sous-type de V au retour.
WITH REPORT; USE REPORT;
PROCEDURE PARAMTAB1 IS
     SUBTYPE S IS INTEGER RANGE 1 .. 5;
     TYPE T IS ARRAY (S RANGE <>, S RANGE <>) OF INTEGER;
     SUBTYPE ST IS T (1 .. 3, 1 .. 3);
     SUBTYPE STR3 IS STRING (1 .. 3);
     SUBTYPE PETIT IS INTEGER RANGE -10 .. 10;
     SUBTYPE MOYEN IS INTEGER RANGE -20 .. 20;
     N : INTEGER := 0;
     V : T (1 .. IDENT_INT (2), 1 .. 3) := (1 .. IDENT_INT (2) => (1 .. 3 => 0));
     W : STRING (IDENT_INT (2) .. IDENT_INT (4)) := "ABC";
     M : MOYEN := 20;

     PROCEDURE P_IN (A : ST) IS BEGIN NULL; END P_IN;
     PROCEDURE P_OUT (A : OUT STR3) IS BEGIN A := "XYZ"; END P_OUT;
     PROCEDURE P_IN_STR (A : STR3) IS
     BEGIN
          IF A /= "ABC" OR A'FIRST /= 1 THEN FAILED ("VALEUR"); END IF;
     END P_IN_STR;
     PROCEDURE P_SCAL (I : OUT PETIT) IS BEGIN I := PETIT'FIRST; END P_SCAL;
BEGIN
     TEST ("PARAMTAB1", "LOT 89 : PARAMETRES TABLEAU CONTRAINTS, CONVERSION EN OUT");

     BEGIN P_IN (V); FAILED ("1");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN P_OUT (W); FAILED ("2");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN P_IN_STR (W); FAILED ("3");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 3 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;
     IF W /= "ABC" THEN FAILED ("W MODIFIE"); END IF;

     DECLARE
          U : STRING (1 .. IDENT_INT (3)) := "ABC";
     BEGIN
          P_IN_STR (U);
          P_SCAL (PETIT (M));
          IF M /= -10 THEN FAILED ("OUT CONVERTI"); END IF;
     EXCEPTION WHEN OTHERS => FAILED ("APPELS LICITES");
     END;


     RESULT;
END PARAMTAB1;
