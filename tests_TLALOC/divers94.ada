-- DIVERS94 : lot 94.
--   Nom simple d'un objet englobant, dans un paquetage qui declare plus loin un
--   homographe (LRM 8.3) : defaut d'un formel generique (c83024a), declaration
--   de paquetage ; type derive d'un formel generique entier, flottant, fixe
--   (LRM 3.4, 12.3, cc1227a, c38102e) ; conversion d'un litteral reel non plie ;
--   composant absent d'une variante : CONSTRAINT_ERROR (LRM 4.1.3, c41304b) ;
--   'AFT d'un fixe de DELTA 0.01, small 2**-7 : 2 (LRM 3.5.10).
WITH REPORT; USE REPORT;
PROCEDURE DIVERS94 IS
     TYPE T_FLOAT IS DIGITS 5 RANGE -4.0 .. 4.0;
     TYPE T_FIXED IS DELTA 0.01 RANGE 0.0 .. 1.5;
     TYPE PETIT IS RANGE 1 .. 10;
     TYPE V (DISC : INTEGER := 0) IS
          RECORD
               CASE DISC IS
                    WHEN 1 =>
                         X : INTEGER;
                    WHEN OTHERS =>
                         Y : INTEGER;
               END CASE;
          END RECORD;
     TYPE AV IS ACCESS V;

     A   : INTEGER := 2;
     OBJ : INTEGER := 3;
     J   : INTEGER;

     GENERIC
          X : IN INTEGER := A;
          A : IN OUT INTEGER;
     PACKAGE INNER IS
          C : INTEGER := A;
          XX : INTEGER := X;
     END INNER;

     PACKAGE Q IS
          B : INTEGER := A;
          A : INTEGER := 5;
     END Q;

     GENERIC
          TYPE FORM IS RANGE <>;
          TYPE FL IS DIGITS <>;
          TYPE FX IS DELTA <>;
     PACKAGE DER IS
          TYPE DI IS NEW FORM;
          TYPE DF IS NEW FL;
          TYPE DX IS NEW FX;
          PREM, DERN, CONV : DI;
          MANT : INTEGER := DF'MANTISSA;
          PETITS : BOOLEAN := DF'SMALL = FL'SMALL;
          AV, FO : INTEGER;
     END DER;

     FUNCTION F RETURN V IS
     BEGIN
          IF EQUAL (3, 3) THEN
               RETURN (DISC => 2, Y => 3);
          END IF;
          RETURN (DISC => 1, X => 4);
     END F;

     PROCEDURE LIRE (P : V) IS
     BEGIN
          J := P.X;
          FAILED ("PAS DE CONSTRAINT_ERROR - PARAMETRE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               NULL;
     END LIRE;

     PACKAGE BODY DER IS
     BEGIN
          PREM := DI'FIRST;
          DERN := DI'LAST;
          CONV := DI (3.0);
          AV := DX'AFT;
          FO := DX'FORE;
     END DER;

     PACKAGE NEW_INNER IS NEW INNER (A => OBJ);
     PACKAGE D1 IS NEW DER (PETIT, T_FLOAT, T_FIXED);
     PACKAGE D2 IS NEW DER (INTEGER, FLOAT, T_FIXED);

BEGIN
     TEST ("DIVERS94", "HOMOGRAPHES, DERIVES DE FORMELS, VARIANTES");

     IF NEW_INNER.XX /= 2 OR NEW_INNER.C /= 3 THEN
          FAILED ("DEFAUT D'UN FORMEL : HOMOGRAPHE");
     END IF;
     IF Q.B /= 2 THEN
          FAILED ("PAQUETAGE : HOMOGRAPHE DECLARE PLUS LOIN");
     END IF;

     IF INTEGER (D1.PREM) /= 1 OR INTEGER (D1.DERN) /= 10 OR INTEGER (D1.CONV) /= 3 THEN
          FAILED ("DERIVE D'UN FORMEL ENTIER");
     END IF;
     IF INTEGER (D2.PREM) /= INTEGER'FIRST OR INTEGER (D2.CONV) /= 3 THEN
          FAILED ("DERIVE D'UN FORMEL ENTIER (INTEGER)");
     END IF;
     IF D1.MANT /= T_FLOAT'MANTISSA OR NOT D1.PETITS THEN
          FAILED ("DERIVE D'UN FORMEL FLOTTANT");
     END IF;
     IF T_FIXED'AFT /= 2 THEN
          FAILED ("'AFT D'UN FIXE DE DELTA 0.01");
     END IF;
     IF D1.AV /= T_FIXED'AFT OR D1.FO /= T_FIXED'FORE THEN
          FAILED ("DERIVE D'UN FORMEL FIXE");
     END IF;

     DECLARE
          VR : V := (DISC => 0, Y => 4);
          P  : AV := NEW V'(DISC => 1, X => 3);
     BEGIN
          IF EQUAL (4, 4) THEN
               VR := (DISC => 1, X => 3);
          END IF;
          BEGIN
               J := VR.Y;
               FAILED ("PAS DE CONSTRAINT_ERROR - OBJET");
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    NULL;
          END;
          BEGIN
               VR.Y := 5;
               FAILED ("PAS DE CONSTRAINT_ERROR - CIBLE");
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    NULL;
          END;
          BEGIN
               J := P.Y;
               FAILED ("PAS DE CONSTRAINT_ERROR - ACCES");
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    NULL;
          END;
          BEGIN
               J := F.X;
               FAILED ("PAS DE CONSTRAINT_ERROR - APPEL");
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    NULL;
          END;
          LIRE ((DISC => 0, Y => 1));
          IF VR.X /= 3 OR P.X /= 3 OR F.Y /= 3 THEN
               FAILED ("COMPOSANT PRESENT");
          END IF;
     END;

     RESULT;
END DIVERS94;
