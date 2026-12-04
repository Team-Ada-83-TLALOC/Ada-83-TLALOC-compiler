-- QUALIF1 : lot 89.
--   qualification d'un agregat par un sous-type tableau CONTRAINT (LRM 4.7) :
--   un choix nomme unique doit avoir les bornes du sous-type, dans chaque
--   dimension, agregat nul compris ; en affectation, en initialisation, en
--   allocateur, en parametre.  Conversion vers un sous-type d'acces contraint :
--   discriminant du designe controle (LRM 4.6).
WITH REPORT; USE REPORT;
PROCEDURE QUALIF1 IS
     TYPE ARR IS ARRAY (NATURAL RANGE <>) OF INTEGER;
     TYPE TARR IS ARRAY (NATURAL RANGE <>, NATURAL RANGE <>) OF INTEGER;
     SUBTYPE SARR IS ARR (IDENT_INT (1) .. IDENT_INT (1));
     SUBTYPE NULLA IS ARR (IDENT_INT (1) .. IDENT_INT (0));
     SUBTYPE STARR IS TARR (1 .. 1, 1 .. 5);
     TYPE A_SARR IS ACCESS SARR;
     TYPE REC (D : INTEGER) IS RECORD NULL; END RECORD;
     TYPE ACREC IS ACCESS REC;
     SUBTYPE ACREC3 IS ACREC (IDENT_INT (3));
     N : INTEGER := 0;
     A : ARR (IDENT_INT (2) .. IDENT_INT (2));
     B : ARR (IDENT_INT (2) .. IDENT_INT (1));
     T : TARR (1 .. 1, 1 .. 5);
     P : A_SARR;
     R : ACREC := NEW REC (IDENT_INT (0));
     R3 : ACREC3;
     PROCEDURE PROC (X : ARR) IS BEGIN NULL; END PROC;
BEGIN
     TEST ("QUALIF1", "LOT 89 : QUALIFICATION D'UN AGREGAT, CONVERSION D'ACCES");

     BEGIN A := SARR'(A'RANGE => 0); FAILED ("1");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN B := NULLA'(B'FIRST .. B'LAST => 0); FAILED ("2");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN T := STARR'(1 .. 1 => (2 .. 6 => 0)); FAILED ("3");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN P := NEW SARR'(IDENT_INT (4) .. IDENT_INT (4) => 5); FAILED ("4");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN PROC (SARR'(2 .. 2 => 1)); FAILED ("5");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE C : CONSTANT ARR := SARR'(3 .. 3 => 0); BEGIN FAILED ("6"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          R3 := ACREC3 (R);
          FAILED ("7");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 7 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     BEGIN
          A := SARR'(1 .. 1 => 7);
          IF A (2) /= 7 THEN FAILED ("GLISSEMENT"); END IF;
          T := STARR'(1 .. 1 => (1 .. 5 => 1));
          P := NEW SARR'(1 .. 1 => 5);
          R := NEW REC (3);
          R3 := ACREC3 (R);
          IF R3.D /= 3 THEN FAILED ("ACREC3 LICITE"); END IF;
     EXCEPTION WHEN OTHERS => FAILED ("VALEURS LICITES");
     END;

     RESULT;
END QUALIF1;
