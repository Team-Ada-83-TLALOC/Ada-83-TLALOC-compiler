-- GENINST10 : lot 90.
--   instance d'un sous-programme generique declaree dans la SPECIFICATION d'un
--   paquetage generique (partie visible et partie privee) : chaque instance du
--   paquetage a son propre corps d'instance, sur ses propres types.
WITH REPORT; USE REPORT;
PROCEDURE GENINST10 IS
     GENERIC
          TYPE T IS PRIVATE;
     FUNCTION ECHO (X : T) RETURN T;
     FUNCTION ECHO (X : T) RETURN T IS
     BEGIN
          RETURN X;
     END ECHO;
     GENERIC
          V : INTEGER;
     PACKAGE GP IS
          TYPE COUL IS (ROUGE, VERT, BLEU);
          FUNCTION EC IS NEW ECHO (COUL);
          FUNCTION F RETURN INTEGER;
     PRIVATE
          TYPE REC IS RECORD
               A : INTEGER := V;
          END RECORD;
          FUNCTION ER IS NEW ECHO (REC);
     END GP;
     PACKAGE BODY GP IS
          FUNCTION F RETURN INTEGER IS
               R : REC;
          BEGIN
               RETURN ER (R).A + COUL'POS (EC (BLEU));
          END F;
     END GP;
     PACKAGE P1 IS NEW GP (10);
     PACKAGE P2 IS NEW GP (20);
BEGIN
     TEST ("GENINST10", "LOT 90 : INSTANCE DANS UNE SPECIFICATION GENERIQUE");
     IF P1.F /= 12 OR P2.F /= 22 THEN
          FAILED ("F");
     END IF;
     IF P1."/=" (P1.EC (P1.VERT), P1.VERT) THEN
          FAILED ("EC");
     END IF;
     RESULT;
END GENINST10;
