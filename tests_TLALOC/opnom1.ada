WITH REPORT; USE REPORT;
PROCEDURE OPNOM1 IS
-- LOT 77 : OPERATEURS PREDEFINIS PAR NOM DEVELOPPE (c41324a, c83051a), P.ACC (I)
-- D'UN ACCES A UN TABLEAU CONTRAINT, X.COMP'FIRST D'UN PRIVE, P."&" HORS DU
-- PAQUETAGE (c41325a)
     PACKAGE P IS
          TYPE T3 IS NEW BOOLEAN;
          TYPE T4 IS NEW INTEGER RANGE -3 .. 8;
          TYPE T5 IS DIGITS 5;
          TYPE T67 IS DELTA 0.5 RANGE -2.0 .. 10.0;
          TYPE T9A IS ARRAY (INTEGER RANGE <>) OF T3;
          SUBTYPE T9B IS T9A (1 .. 10);
          TYPE T9C IS ACCESS T9B;
          TYPE CAT IS ARRAY (INTEGER RANGE <>) OF INTEGER;
          TYPE FILE_T IS PRIVATE;
          A_FLT : T5 := 3.0;
          A_FIX : T67 := -1.0;
          ZERO : CONSTANT T4 := 0;
          P1 : T9C := NEW T9B'(1 .. 5 => T3'(TRUE), 6 .. 10 => T3'(FALSE));
          C7 : CAT (1 .. 3) := (1, 2, 3);
          FUNCTION PREMIER (F : FILE_T) RETURN INTEGER;
     PRIVATE
          TYPE CONTENU IS ARRAY (2 .. 4) OF INTEGER;
          TYPE FILE_T IS
               RECORD
                    C : CONTENU := (OTHERS => 0);
               END RECORD;
     END P;
     PACKAGE BODY P IS
          FUNCTION PREMIER (F : FILE_T) RETURN INTEGER IS
          BEGIN
               RETURN F.C'FIRST + F.C'LAST;
          END PREMIER;
     END P;
     PACKAGE A IS
          PACKAGE B IS
               TYPE T3 IS NEW BOOLEAN;
               TYPE T9A IS ARRAY (INTEGER RANGE <>) OF T3;
               SUBTYPE T9B IS T9A (2 .. 8);
               TYPE T9C IS ACCESS T9B;
               P2 : T9C := NEW T9B'(2 .. 4 => T3'(FALSE), 5 .. 8 => T3'(TRUE));
          END B;
     END A;
BEGIN
     TEST ("OPNOM1", "OPERATEURS PAR NOM DEVELOPPE");
     DECLARE
          X : P.T3;
          F : P.FILE_T;
          C : P.CAT (1 .. 6);
     BEGIN
     IF P.">" (P.T5'(2.7), P.A_FLT) THEN FAILED ("FLOTTANT >"); END IF;
     IF NOT P."<" (P.T5'(2.7), P.A_FLT) THEN FAILED ("FLOTTANT <"); END IF;
     IF P."<" (P.A_FIX, P.T67'(P."-" (1.5))) THEN FAILED ("FIXE <"); END IF;
     IF P."/=" (P."/" (2.5, 4), 0.625) THEN FAILED ("FIXE /"); END IF;
     IF P."/=" (P."MOD" (6, 2), P.ZERO) THEN FAILED ("ENTIER MOD"); END IF;
     IF STANDARD."+" (IDENT_INT (2), 3) /= 5 THEN FAILED ("STANDARD.+"); END IF;
     IF P."/=" (P.P1 (3), P.T3 (IDENT_BOOL (TRUE))) THEN FAILED ("P.P1 (3)"); END IF;
     X := P.P1 (7);
     IF P."/=" (X, P.T3 (IDENT_BOOL (FALSE))) THEN FAILED ("X := P.P1 (7)"); END IF;
     IF A.B."/=" (A.B.P2 (6), A.B.T3 (IDENT_BOOL (TRUE))) THEN FAILED ("A.B.P2 (6)"); END IF;
     IF P.PREMIER (F) /= 6 THEN FAILED ("F.C'FIRST"); END IF;
     C := P."&" (P.C7, P.CAT'(4, 5, 6));
     IF C (4) /= 4 OR C (6) /= 6 OR C (1) /= 1 THEN FAILED ("P.""&"""); END IF;
     END;
     RESULT;
END OPNOM1;
