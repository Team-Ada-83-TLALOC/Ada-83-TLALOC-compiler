-- FIXEATTR1 : lot 92.
--   attributs d'un type fixe derive a bornes DYNAMIQUES (LRM 3.5.9, 3.5.10, c34004a) :
--   'FORE, 'MANTISSA, 'LARGE calcules a l'execution ; 'SMALL, 'SAFE_SMALL,
--   'SAFE_LARGE plies (ne dependent que du delta et de la base) ; 'BASE'LARGE
--   emis avec 17 chiffres ; nombre nomme reel passe a un formel fixe.
WITH REPORT; USE REPORT;
PROCEDURE FIXEATTR1 IS
     TYPE PARENT IS DELTA 2.0 ** (-7) RANGE -100.0 .. 100.0;
     SUBTYPE SUBPARENT IS PARENT RANGE
               IDENT_INT (1) * (-50.0) .. IDENT_INT (1) * ( 50.0);
     TYPE T IS NEW SUBPARENT DELTA 2.0 ** (-4) RANGE
               IDENT_INT (1) * (-30.0) .. IDENT_INT (1) * ( 30.0);
     R : CONSTANT := 1.0;
     FUNCTION IDENT (X : T) RETURN T IS
     BEGIN
          RETURN X;
     END IDENT;
BEGIN
     TEST ("FIXEATTR1", "ATTRIBUTS D'UN FIXE A BORNES DYNAMIQUES");
     IF T'FORE /= 3 OR T'BASE'FORE < 4 THEN
          FAILED ("'FORE");
     END IF;
     IF T'MANTISSA /= 9 OR T'BASE'MANTISSA < 14 THEN
          FAILED ("'MANTISSA");
     END IF;
     IF T'LARGE /= (2 ** T'MANTISSA - 1) * T'SMALL THEN
          FAILED ("'LARGE");
     END IF;
     IF T'BASE'LARGE /= (2 ** (T'BASE'MANTISSA - 1) - 1 +
                         2 ** (T'BASE'MANTISSA - 1)) * T'BASE'SMALL THEN
          FAILED ("'BASE'LARGE");
     END IF;
     IF T'SMALL /= 2.0 ** (-4) OR T'BASE'SMALL > 2.0 ** (-7) THEN
          FAILED ("'SMALL");
     END IF;
     IF T'SAFE_LARGE /= T'BASE'LARGE OR T'BASE'SAFE_LARGE /= T'SAFE_LARGE THEN
          FAILED ("'SAFE_LARGE");
     END IF;
     IF T'SAFE_SMALL /= T'BASE'SMALL OR T'BASE'SAFE_SMALL /= T'SAFE_SMALL THEN
          FAILED ("'SAFE_SMALL");
     END IF;
     IF IDENT (R) /= 1.0 THEN
          FAILED ("NOMBRE NOMME REEL VERS UN FORMEL FIXE");
     END IF;
     RESULT;
END FIXEATTR1;
