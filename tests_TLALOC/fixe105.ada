-- FIXE105 : lot 105.
--   Attributs des types fixes et operations associees (famille c35a) :
--   2 ** N a l'execution pour N = 0 (decalage), 'FORE d'apres la plus
--   grande borne (LRM 3.5.10), STANDARD."*" et STANDARD."/" en notation
--   prefixee dans une conversion, 'SMALL, 'LARGE, 'SAFE_LARGE et
--   'BASE'SAFE_LARGE d'un type formel (instance), 'LARGE d'un sous-type
--   a bornes dynamiques compare a 'FIRST (contexte fixe), 'MANTISSA d'un
--   type dont le delta est 2.0 ** (-64) (small sous 2 ** (-63)), nombre
--   nomme reel voisin de 2 ** 53 (litteral flottant exact).
WITH REPORT; USE REPORT;
PROCEDURE FIXE105 IS

     MM : CONSTANT := 63;

     TYPE QUART  IS DELTA 0.25  RANGE -0.5 .. 0.5;
     TYPE DIXIEME IS DELTA 0.1  RANGE -10_000.0 .. 10_000.0;
     TYPE PIXEL  IS DELTA 1.0 / 1024.0 RANGE 0.0 .. 1.0;
     TYPE T1     IS DELTA 2.0 ** (-4) RANGE -100.0 .. 100.0;
     TYPE FIN_MM IS DELTA 2.0 ** (-(MM+1)) RANGE -(2.0 ** (-1)) .. 2.0 ** (-1);
     TYPE BORD   IS DELTA 2.0 ** (-MM) RANGE -1.0 .. 1.0;

     SUBTYPE ST_BORD IS BORD DELTA 2.0 ** (-MM)
          RANGE BORD (-0.25) .. IDENT_INT (1) * BORD (0.25);

     X1 : T1 := 6.0;
     X2 : T1 := 2.0;
     X3 : T1;

     BASE_MANT  : CONSTANT := PIXEL'BASE'MANTISSA;
     SAFE_LARGE : CONSTANT := ( (2.0 ** (BASE_MANT - 1) - 1.0) +
                                2.0 ** (BASE_MANT - 1) ) * PIXEL'SAFE_SMALL;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION SM RETURN T;
     FUNCTION SM RETURN T IS
     BEGIN
          RETURN IDENT_INT (1) * T'SMALL;
     END SM;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION LG RETURN T;
     FUNCTION LG RETURN T IS
     BEGIN
          RETURN IDENT_INT (1) * T'LARGE;
     END LG;

     GENERIC
          TYPE T IS DELTA <>;
     FUNCTION SURS RETURN BOOLEAN;
     FUNCTION SURS RETURN BOOLEAN IS
     BEGIN
          RETURN T'SAFE_LARGE = T'BASE'SAFE_LARGE
             AND T'SAFE_SMALL = T'BASE'SAFE_SMALL;
     END SURS;

     FUNCTION SM_Q IS NEW SM (QUART);
     FUNCTION LG_Q IS NEW LG (QUART);
     FUNCTION SURS_P IS NEW SURS (PIXEL);
     FUNCTION SURS_D IS NEW SURS (DIXIEME);

BEGIN
     TEST ("FIXE105", "ATTRIBUTS DES TYPES FIXES, LOT 105");

     IF 2 ** IDENT_INT (0) /= 1 OR 2 ** IDENT_INT (1) /= 2
        OR 2 ** IDENT_INT (10) /= 1024 THEN
          FAILED ("2 ** N");
     END IF;

     IF QUART'FORE /= 2 OR DIXIEME'FORE /= 6 OR PIXEL'FORE /= 2 THEN
          FAILED ("'FORE");
     END IF;
     IF QUART'AFT /= 1 OR PIXEL'AFT /= 4 THEN
          FAILED ("'AFT");
     END IF;

     X3 := T1 (STANDARD."*" (X1, X2));
     IF X3 /= 12.0 THEN
          FAILED ("STANDARD.""*""");
     END IF;
     X3 := T1 (STANDARD."/" (X1, X2));
     IF X3 /= 3.0 THEN
          FAILED ("STANDARD.""/""");
     END IF;

     IF SM_Q /= 0.25 THEN
          FAILED ("'SMALL GENERIQUE");
     END IF;
     IF LG_Q /= 0.25 THEN
          FAILED ("'LARGE GENERIQUE");
     END IF;
     IF NOT SURS_P OR NOT SURS_D THEN
          FAILED ("'SAFE_LARGE GENERIQUE");
     END IF;

     IF ST_BORD'FIRST > -ST_BORD'LARGE OR ST_BORD'LAST < ST_BORD'LARGE THEN
          FAILED ("'LARGE DYNAMIQUE");
     END IF;

     IF FIN_MM'MANTISSA /= MM THEN
          FAILED ("'MANTISSA =" & INTEGER'IMAGE (FIN_MM'MANTISSA));
     END IF;

     IF PIXEL'SAFE_LARGE /= SAFE_LARGE THEN
          FAILED ("NOMBRE NOMME VOISIN DE 2 ** 53");
     END IF;

     RESULT;
END FIXE105;
