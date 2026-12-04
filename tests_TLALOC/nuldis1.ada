-- NULDIS1 : lot 86.
--   acces nul dereference : A.I, B (1), F.I, F (1), X.ALL ;
--   discriminants : conversion, qualification, initialisation de constante et de
--   variable vers un sous-type record contraint ;
--   sous-type contraint d'un prive declare avant sa vue complete (alias en avant) ;
--   paquetage utilisateur nomme STANDARD dans un bloc.
WITH REPORT; USE REPORT;
PROCEDURE NULDIS1 IS
     TYPE R IS RECORD I : INTEGER; END RECORD;
     TYPE AR IS ACCESS R;
     TYPE T1 IS ARRAY (1 .. 2) OF INTEGER;
     TYPE AT1 IS ACCESS T1;
     TYPE REC (D : INTEGER) IS RECORD NULL; END RECORD;
     SUBTYPE REC3 IS REC (IDENT_INT (3));
     A  : AR := NEW R'(I => 1);
     B  : AT1 := NEW T1'(1, 2);
     RR : REC (IDENT_INT (0));
     N  : INTEGER := 0;
     J  : INTEGER;
     FUNCTION F RETURN AR IS
     BEGIN
          IF EQUAL (1, 1) THEN RETURN NULL; END IF;
          RETURN A;
     END F;
     FUNCTION G RETURN AT1 IS
     BEGIN
          IF EQUAL (1, 1) THEN RETURN NULL; END IF;
          RETURN B;
     END G;
     PROCEDURE P (X : REC) IS BEGIN NULL; END P;
BEGIN
     TEST ("NULDIS1", "LOT 86 : ACCES NUL, DISCRIMINANTS, ALIAS EN AVANT, STANDARD");

     IF EQUAL (2, 2) THEN A := NULL; B := NULL; END IF;
     BEGIN J := A.I;    FAILED ("A.I");    EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN J := B (1);  FAILED ("B (1)");  EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN J := F.I;    FAILED ("F.I");    EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN J := G (1);  FAILED ("G (1)");  EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          IF A.ALL = (I => 0) THEN NULL; END IF;
          FAILED ("A.ALL");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1;
     END;
     IF N /= 5 THEN FAILED ("ACCES NUL :" & INTEGER'IMAGE (N)); END IF;

     N := 0;
     BEGIN P (REC3 (RR));   FAILED ("CONVERSION");    EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN P (REC3'(RR));   FAILED ("QUALIFICATION"); EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE C : CONSTANT REC3 := RR; BEGIN FAILED ("CONSTANTE"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1;
     END;
     BEGIN
          DECLARE V : REC3 := RR; BEGIN FAILED ("VARIABLE"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1;
     END;
     BEGIN
          DECLARE V : REC (IDENT_INT (0)) := RR; BEGIN NULL; END;
          P (REC (RR));
     EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("DISCRIMINANTS EGAUX : CONSTRAINT_ERROR A TORT");
     END;
     IF N /= 4 THEN FAILED ("DISCRIMINANTS :" & INTEGER'IMAGE (N)); END IF;

     DECLARE
          PACKAGE PKG IS
               TYPE PRIV (D : INTEGER) IS PRIVATE;
               SUBTYPE PRIV2 IS PRIV (IDENT_INT (2));
               FUNCTION MK (D : INTEGER) RETURN PRIV;
          PRIVATE
               TYPE PRIV (D : INTEGER) IS RECORD C : INTEGER := D; END RECORD;
          END PKG;
          USE PKG;
          PACKAGE BODY PKG IS
               FUNCTION MK (D : INTEGER) RETURN PRIV IS
               BEGIN
                    RETURN (D, D * 10);
               END MK;
          END PKG;
     BEGIN
          DECLARE
               X : PRIV2 := MK (2);
          BEGIN
               IF X.D /= 2 THEN FAILED ("ALIAS EN AVANT : VALEUR"); END IF;
          END;
          BEGIN
               DECLARE Y : PRIV2 := MK (5); BEGIN FAILED ("PRIVE : PAS D'EXCEPTION"); END;
          EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;

     DECLARE
          PACKAGE STANDARD IS
               CHARACTER : BOOLEAN;
          END STANDARD;
          V : INTEGER RANGE 1 .. 10;
     BEGIN
          STANDARD.CHARACTER := IDENT_BOOL (TRUE);
          IF NOT STANDARD.CHARACTER THEN FAILED ("STANDARD UTILISATEUR"); END IF;
          V := IDENT_INT (11);
          FAILED ("STANDARD : PAS D'EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;

     RESULT;
END NULDIS1;
