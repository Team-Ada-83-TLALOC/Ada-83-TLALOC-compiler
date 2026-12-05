-- TAILLE1 : lot 90.
--   clause T'SIZE (LRM 13.2) non multiple de l'octet, donnee dans la partie
--   privee pour un type prive, limite ou incomplet : T'SIZE la rend ; conversion
--   non controlee vers T : valeur portee par ses T'SIZE bits (signe ou non selon
--   le sous-type) ; resultat scalaire lu en entier par l'appelant.
WITH REPORT; USE REPORT;
WITH UNCHECKED_CONVERSION;
PROCEDURE TAILLE1 IS
     PACKAGE P IS
          TYPE LP IS LIMITED PRIVATE;
          TYPE IP;
          TYPE AIP IS ACCESS IP;
          TYPE IP IS RANGE 0 .. 7;
          FUNCTION TL RETURN INTEGER;
     PRIVATE
          TYPE LP IS RANGE -8 .. 7;
          FOR LP'SIZE USE 5;
          FOR IP'SIZE USE 3;
     END P;
     TYPE S5 IS RANGE -8 .. 7;
     FOR S5'SIZE USE 5;
     TYPE U3 IS RANGE 0 .. 7;
     FOR U3'SIZE USE 3;
     TYPE OCT IS ARRAY (1 .. 8) OF BOOLEAN;
     FUNCTION VERS_S5 IS NEW UNCHECKED_CONVERSION (CHARACTER, S5);
     FUNCTION VERS_U3 IS NEW UNCHECKED_CONVERSION (CHARACTER, U3);
     V5 : S5;
     V3 : U3;
     PACKAGE BODY P IS
          FUNCTION TL RETURN INTEGER IS
          BEGIN
               RETURN LP'SIZE;
          END TL;
     END P;
BEGIN
     TEST ("TAILLE1", "LOT 90 : CLAUSE 'SIZE ET CONVERSION NON CONTROLEE");
     IF P.TL /= 5 THEN
          FAILED ("LP'SIZE");
     END IF;
     IF P.IP'SIZE /= 3 THEN
          FAILED ("IP'SIZE");
     END IF;
     V5 := VERS_S5 (CHARACTER'VAL (IDENT_INT (16#19#)));
     IF V5 /= -7 THEN
          FAILED ("S5 SIGNE");
     END IF;
     V5 := VERS_S5 (CHARACTER'VAL (IDENT_INT (16#E6#)));
     IF V5 /= 6 THEN
          FAILED ("S5 BITS HAUTS");
     END IF;
     V3 := VERS_U3 (CHARACTER'VAL (IDENT_INT (16#FF#)));
     IF V3 /= 7 THEN
          FAILED ("U3 NON SIGNE");
     END IF;
     RESULT;
END TAILLE1;
