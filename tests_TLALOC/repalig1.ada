-- REPALIG1 : lot 90.
--   clause de representation de record ALIGNEE (LRM 13.4) : composants aux octets
--   de la clause (trous, ordre change), discriminant compris ; attributs
--   'POSITION, 'FIRST_BIT, 'LAST_BIT, agregats, affectation, egalite ; type derive
--   a clause propre ; conversion avec changement de representation (LRM 13.6) ;
--   clause sur la vue complete d'un type prive.
WITH REPORT; USE REPORT;
PROCEDURE REPALIG1 IS
     TYPE REC IS RECORD
          A : INTEGER;
          B : CHARACTER;
          C : BOOLEAN;
     END RECORD;
     TYPE REC1 IS NEW REC;
     FOR REC1 USE RECORD
          C AT 0 RANGE 0 .. 0;
          A AT 8 RANGE 0 .. INTEGER'SIZE - 1;
          B AT 16 RANGE 0 .. 7;
     END RECORD;
     TYPE REC2 IS NEW REC1;
     TYPE DREC (D : BOOLEAN) IS RECORD
          I : INTEGER;
     END RECORD;
     FOR DREC USE RECORD
          D AT 12 RANGE 0 .. 0;
          I AT 4 RANGE 0 .. INTEGER'SIZE - 1;
     END RECORD;
     PACKAGE P IS
          TYPE PR IS PRIVATE;
          FUNCTION MK (X : INTEGER) RETURN PR;
          FUNCTION VAL (R : PR) RETURN INTEGER;
     PRIVATE
          TYPE PR IS RECORD
               X : INTEGER;
               Y : INTEGER;
          END RECORD;
          FOR PR USE RECORD
               Y AT 0 RANGE 0 .. INTEGER'SIZE - 1;
               X AT 20 RANGE 0 .. INTEGER'SIZE - 1;
          END RECORD;
     END P;
     R  : REC  := (IDENT_INT (1), 'X', TRUE);
     R1 : REC1 := (IDENT_INT (2), 'Y', FALSE);
     R2 : REC2;
     DR : DREC (TRUE) := (TRUE, IDENT_INT (7));
     PV : P.PR;
     PACKAGE BODY P IS
          FUNCTION MK (X : INTEGER) RETURN PR IS
          BEGIN
               RETURN (X => X, Y => -X);
          END MK;
          FUNCTION VAL (R : PR) RETURN INTEGER IS
          BEGIN
               IF R.X'POSITION /= 20 OR R.Y'POSITION /= 0 THEN
                    FAILED ("POSITION PR");
               END IF;
               RETURN R.X + 2 * R.Y;
          END VAL;
     END P;
BEGIN
     TEST ("REPALIG1", "LOT 90 : CLAUSE DE REPRESENTATION DE RECORD ALIGNEE");
     IF R1.C'POSITION /= 0 OR R1.A'POSITION /= 8 OR R1.B'POSITION /= 16 OR
        R1.A'FIRST_BIT /= 0 OR R1.A'LAST_BIT /= INTEGER'SIZE - 1 OR
        R1.C'LAST_BIT /= 0 THEN
          FAILED ("ATTRIBUTS REC1");
     END IF;
     IF R1 /= (2, 'Y', FALSE) OR R1.A /= 2 OR R1.B /= 'Y' THEN
          FAILED ("AGREGAT REC1");
     END IF;
     R1.A := IDENT_INT (40);
     R1.B := 'Z';
     IF R1 /= (40, 'Z', FALSE) THEN
          FAILED ("AFFECTATION REC1");
     END IF;
     R2 := REC2 (R1);
     IF R2.A /= 40 OR R2.B'POSITION /= 16 THEN
          FAILED ("DERIVE SANS CLAUSE");
     END IF;
     IF REC1 (R) /= (1, 'X', TRUE) THEN
          FAILED ("CONVERSION REC -> REC1");
     END IF;
     IF REC (R1) /= (40, 'Z', FALSE) THEN
          FAILED ("CONVERSION REC1 -> REC");
     END IF;
     R := REC (R2);
     IF R.A /= 40 OR R.C THEN
          FAILED ("CONVERSION REC2 -> REC");
     END IF;
     IF DR.D'POSITION /= 12 OR DR.I'POSITION /= 4 OR DR.I /= 7 OR NOT DR.D THEN
          FAILED ("DISCRIMINANT");
     END IF;
     PV := P.MK (IDENT_INT (5));
     IF P.VAL (PV) /= -5 THEN
          FAILED ("PRIVE");
     END IF;
     RESULT;
END REPALIG1;
