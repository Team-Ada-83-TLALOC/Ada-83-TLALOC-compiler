-- LEGAL108 : lot 108.
--   Programme legal dont l'execution couvre les corrections du lot 108 :
--   attribut d'un type incomplet complete par un derive flottant ;
--   nombre nomme hors d'INTEGER passe en parametre (CONSTRAINT_ERROR) ;
--   boucle FOR sur des bornes universelles hors d'INTEGER ; P.F renommant
--   un litteral d'enumeration ; division flottante par zero et 0.0 ** (-1)
--   (NUMERIC_ERROR, 'MACHINE_OVERFLOWS vrai) ; comparaison statique de
--   reels universels (exacte) ; 'LENGTH d'un tableau a bornes 64 bits nul ;
--   'IMAGE et 'VALUE d'une enumeration a clause de representation ;
--   article a clause de representation sans clause 'SIZE.
WITH REPORT; USE REPORT;
WITH SYSTEM;
PROCEDURE LEGAL108 IS

     TYPE T_FLOAT IS DIGITS 5 RANGE -4.0 .. 4.0;
     TYPE INC;
     TYPE INC IS NEW T_FLOAT;

     TYPE GRAND IS RANGE SYSTEM.MIN_INT .. SYSTEM.MAX_INT;
     TYPE VIDE IS ARRAY (GRAND RANGE SYSTEM.MAX_INT .. SYSTEM.MIN_INT) OF INTEGER;

     TYPE ETAT IS (BAS, MOYEN, HAUT);
     FOR ETAT USE (BAS => 2, MOYEN => 4, HAUT => 300);

     TYPE MOT IS
          RECORD
               V : INTEGER;
          END RECORD;
     FOR MOT USE
          RECORD
               V AT 0 RANGE 0 .. INTEGER'SIZE - 1;
          END RECORD;

     PACKAGE P IS
          TYPE COULEUR IS (ROUGE, VERT);
     END P;
     PACKAGE Q IS
          FUNCTION ROUGE RETURN P.COULEUR RENAMES P.ROUGE;
          FUNCTION VERT RETURN P.COULEUR RENAMES P.VERT;
     END Q;

     ENORME  : CONSTANT := SYSTEM.MAX_INT - 10;
     ENORME2 : CONSTANT := ENORME - 15;
     X       : FLOAT := 0.0;
     B       : BOOLEAN;
     I       : INTEGER;
     M       : MOT;
     COMPTE  : INTEGER := 0;

     FUNCTION IDENT_F (F : FLOAT) RETURN FLOAT IS
     BEGIN
          IF EQUAL (3, 3) THEN
               RETURN F;
          ELSE
               RETURN 1.0;
          END IF;
     END IDENT_F;

BEGIN
     TEST ("LEGAL108", "CORRECTIONS DU LOT 108");

     IF INC'MANTISSA /= T_FLOAT'MANTISSA OR INC'MANTISSA /= 18 THEN
          FAILED ("INC'MANTISSA");
     END IF;

     BEGIN
          I := IDENT_INT (SYSTEM.MAX_INT);
          FAILED ("MAX_INT VERS INTEGER SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     BEGIN
          FOR K IN ENORME .. ENORME2 LOOP
               COMPTE := COMPTE + 1;
          END LOOP;
          FAILED ("BORNES DE BOUCLE HORS D'INTEGER SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     IF P."/=" (Q.ROUGE, P.ROUGE) OR P."/=" (Q.VERT, P.VERT) THEN
          FAILED ("LITTERAL RENOMME");
     END IF;

     BEGIN
          X := 1.0 / IDENT_F (X);
          FAILED ("DIVISION FLOTTANTE PAR ZERO SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     BEGIN
          X := IDENT_F (0.0) ** (-1);
          FAILED ("0.0 ** (-1) SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     B := 0.1 * 0.1 /= 0.01;
     IF B THEN
          FAILED ("COMPARAISON STATIQUE DE REELS UNIVERSELS");
     END IF;

     IF VIDE'LENGTH /= 0 THEN
          FAILED ("'LENGTH D'UN TABLEAU NUL A BORNES 64 BITS");
     END IF;

     IF ETAT'IMAGE (HAUT) /= "HAUT" OR ETAT'VALUE ("MOYEN") /= MOYEN
        OR ETAT'POS (HAUT) /= 2 OR ETAT'WIDTH /= 5 THEN
          FAILED ("ENUMERATION A CLAUSE DE REPRESENTATION");
     END IF;

     M.V := IDENT_INT (7);
     IF M.V /= 7 THEN
          FAILED ("ARTICLE A CLAUSE DE REPRESENTATION");
     END IF;

     RESULT;
END LEGAL108;
