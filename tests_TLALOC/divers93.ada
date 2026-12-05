-- DIVERS93 : lot 93.
--   P.'C' litteral caractere selectionne (c41320a) ; symbole d'operateur en casse
--   mixte, FUNCTION "And" (c67002b) ; appel par renommage, agregat contraint par le
--   formel du renomme (LRM 8.5, c85013a) ; constante differee composite P.C en
--   defaut de parametre (c74209a) ; bornes fixes d'un flottant (c35704a/d) ;
--   'MANTISSA et 'LARGE d'un fixe (c35902b) ; contrainte d'un objet record evaluee
--   avant sa valeur initiale (c32107a, B).
WITH REPORT; USE REPORT;
PROCEDURE DIVERS93 IS
     PACKAGE P IS
          TYPE ROMAN IS ('I', 'V', 'X', 'C', 'M');
          TYPE HEX IS ('A', 'B', 'C', 'D', 'E', 'F');
          HEX_3 : HEX := 'C';
          TYPE PRIV IS PRIVATE;
          C_IN : CONSTANT PRIV;
     PRIVATE
          TYPE PRIV IS NEW STRING (1 .. 5);
          C_IN : CONSTANT PRIV := "ABCDE";
     END P;
     HC : P.HEX := P.'C';
     RC : P.ROMAN := P.'C';

     TYPE TA IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE STA1 IS TA (1 .. 5);
     SUBTYPE STA2 IS TA (11 .. 15);
     PREM : INTEGER := 0;
     PROCEDURE PROC1 (A : STA1);
     PROCEDURE PROC2 (A : STA2) RENAMES PROC1;
     TYPE F IS DELTA 0.5 RANGE -5.0 .. 5.0;
     F1 : CONSTANT F := -4.0;
     F2 : CONSTANT F := 4.0;
     TYPE G1 IS DIGITS 5 RANGE F1 .. F2;
     NFL1 : CONSTANT FLOAT := 0.125;
     TYPE FIX4 IS DELTA 0.125 RANGE NFL1 .. 1.125;

     BUMP : INTEGER := 0;
     GG : INTEGER;
     TYPE REC (D : INTEGER) IS
          RECORD
               COMP : INTEGER;
          END RECORD;
     FUNCTION "And" (I1, I2 : INTEGER) RETURN CHARACTER IS
     BEGIN
          IF I1 > I2 THEN
               RETURN 'G';
          ELSE
               RETURN 'L';
          END IF;
     END "And";

     PROCEDURE PROC1 (A : STA1) IS
     BEGIN
          PREM := A'FIRST;
     END PROC1;

     FUNCTION LONGUEUR (X : P.PRIV := P.C_IN) RETURN INTEGER IS
          USE P;
     BEGIN
          IF X = P.C_IN THEN
               RETURN 5;
          END IF;
          RETURN 0;
     END LONGUEUR;

     FUNCTION G RETURN INTEGER IS
     BEGIN
          BUMP := BUMP + 1;
          GG := BUMP;
          RETURN BUMP;
     END G;
     FUNCTION FF RETURN INTEGER IS
     BEGIN
          BUMP := BUMP + 1;
          RETURN BUMP;
     END FF;
BEGIN
     TEST ("DIVERS93", "LITTERAUX, OPERATEURS, RENOMMAGES, REELS, ORDRE");
     IF P."<" (HC, P.HEX_3) OR P.HEX'POS (HC) /= 2 OR P.ROMAN'POS (RC) /= 3 THEN
          FAILED ("P.'C'");
     END IF;
     IF (IDENT_INT (10) AND 1) /= 'G' OR (5 AnD 10) /= 'L' THEN
          FAILED ("""And""");
     END IF;
     PROC2 ((6, 7, 8, 9, 10));
     IF PREM /= 1 THEN
          FAILED ("RENOMMAGE :" & INTEGER'IMAGE (PREM));
     END IF;
     IF LONGUEUR /= 5 THEN
          FAILED ("DEFAUT P.C_IN");
     END IF;
     IF G1'FIRST /= -4.0 OR G1'LAST /= 4.0 THEN
          FAILED ("BORNES FIXES D'UN FLOTTANT");
     END IF;
     IF FIX4'MANTISSA /= 4 OR FIX4'LARGE /= 1.875 THEN
          FAILED ("FIX4'MANTISSA, 'LARGE");
     END IF;
     DECLARE
          R : REC (G * 100) := (GG * 100, FF * 1000);
     BEGIN
          IF R.D /= 100 OR R.COMP /= 2000 THEN
               FAILED ("ORDRE CONTRAINTE / VALEUR INITIALE");
          END IF;
     EXCEPTION
          WHEN OTHERS => FAILED ("EXCEPTION : CONTRAINTE APRES LA VALEUR");
     END;
     RESULT;
END DIVERS93;
