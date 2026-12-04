-- PLANT3 : lot 83, plantages isoles et sous-types composants scalaires.
--   T'DELTA d'un fixe a bornes dynamiques, T'BASE'DELTA d'un derive ;
--   RETURN d'un operateur predefini de la vue complete d'un prive ;
--   constante differee d'un prive derive en actuel ;
--   sous-agregat "" d'un agregat a deux dimensions ;
--   discriminant en actuel dans la valeur par defaut d'un composant ;
--   composant scalaire a intervalle dynamique : controle de gamme, conversion ;
--   conversion entre tableaux de flottants de DIGITS differents ;
--   composant tableau d'un record, valeur par defaut nommee ;
--   conversion d'un composant selecte vers un type tableau.
WITH REPORT; USE REPORT;
PROCEDURE PLANT3 IS

     TYPE PARENT IS DELTA 2.0 ** (-7) RANGE -100.0 .. 100.0;
     TYPE T IS NEW PARENT DELTA 2.0 ** (-4)
          RANGE IDENT_INT (1) * (-30.0) .. IDENT_INT (1) * 30.0;

     PACKAGE P IS
          TYPE INT2 IS PRIVATE;
          FUNCTION "+" (LEFT, RIGHT : INT2) RETURN INT2;
          FUNCTION MK (I : INTEGER) RETURN INT2;
          FUNCTION VAL (X : INT2) RETURN INTEGER;
          TYPE SP IS PRIVATE;
          CONS : CONSTANT SP;
     PRIVATE
          TYPE INT2 IS RANGE -20 .. 20;
          TYPE SP IS RANGE 1 .. 100;
          CONS : CONSTANT SP := 50;
     END P;
     USE P;

     TYPE PRIV IS NEW SP;

     L : INTEGER := IDENT_INT (1);
     R : INTEGER := IDENT_INT (5);

     TYPE TA IS ARRAY (1 .. 5) OF INTEGER;
     TYPE UA IS ARRAY (INTEGER RANGE <>) OF INTEGER RANGE L .. R;
     TYPE UB IS ARRAY (INTEGER RANGE <>) OF INTEGER RANGE L .. R + 1;
     TYPE VA IS ARRAY (1 .. 3) OF INTEGER RANGE L .. R;
     TYPE F1 IS ARRAY (1 .. 2) OF FLOAT DIGITS 1;
     TYPE F3 IS ARRAY (1 .. 2) OF FLOAT DIGITS 3;
     TYPE M2 IS ARRAY (5 .. 6, 6 .. 4) OF CHARACTER;

     X1 : TA := (1, 2, 3, 4, 5);
     U1 : UA (1 .. 3) := (1, 2, 3);
     V1 : VA := (3, 4, 5);
     G1 : F1 := (1.0, 2.0);
     MM : M2 := (5 .. 6 => "");
     CPT : INTEGER := 0;

     TYPE REC_1 IS RECORD
          C1 : TA := X1;
          C2 : TA := (OTHERS => 7);
     END RECORD;
     R1 : REC_1;

     TYPE A2 IS ARRAY (1 .. 5) OF INTEGER RANGE L .. R;
     TYPE A4 IS ARRAY (2 .. 6) OF INTEGER RANGE L .. R;
     TYPE RC IS RECORD
          C8 : A2 := (1, 2, 3, 4, 5);
     END RECORD;
     RC1 : RC;

     FUNCTION F (I : INTEGER) RETURN INTEGER IS
     BEGIN
          CPT := CPT + I;
          RETURN I;
     END F;

     FUNCTION G (X : PRIV) RETURN PRIV IS
     BEGIN
          RETURN X;
     END G;

     PACKAGE BODY P IS
          FUNCTION "+" (LEFT, RIGHT : INT2) RETURN INT2 IS
          BEGIN
               RETURN LEFT - RIGHT;
          END "+";
          FUNCTION MK (I : INTEGER) RETURN INT2 IS
          BEGIN
               RETURN INT2 (I);
          END MK;
          FUNCTION VAL (X : INT2) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X);
          END VAL;
     END P;

BEGIN
     TEST ("PLANT3", "LOT 83 : PLANTAGES ISOLES, COMPOSANTS SCALAIRES");

     IF T'DELTA /= 2.0 ** (-4) THEN
          FAILED ("T'DELTA");
     END IF;
     IF T'BASE'DELTA /= 2.0 ** (-7) THEN
          FAILED ("T'BASE'DELTA");
     END IF;

     IF VAL (MK (7) + MK (3)) /= 4 THEN
          FAILED ("OPERATEUR DE LA VUE COMPLETE");
     END IF;

     IF G (PRIV (CONS)) /= PRIV (CONS) THEN
          FAILED ("CONSTANTE DIFFEREE EN ACTUEL");
     END IF;

     IF MM'FIRST (1) /= 5 OR MM'LAST (1) /= 6 OR MM'LENGTH (2) /= 0 THEN
          FAILED ("SOUS-AGREGAT VIDE");
     END IF;

     DECLARE
          TYPE DREC (D : INTEGER := 2) IS RECORD
               I : INTEGER := F (D);
          END RECORD;
          DR : DREC;
          D3 : DREC (3);
     BEGIN
          IF DR.I /= 2 OR D3.I /= 3 OR CPT /= 5 THEN
               FAILED ("DISCRIMINANT EN ACTUEL");
          END IF;
     END;

     IF R1.C1 /= X1 OR R1.C2 (3) /= 7 THEN
          FAILED ("COMPOSANT TABLEAU, DEFAUT NOMME");
     END IF;

     BEGIN
          V1 (2) := IDENT_INT (6);
          FAILED ("COMPOSANT SCALAIRE : CONSTRAINT_ERROR NON LEVEE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          V1 (2) := IDENT_INT (5);
          U1 (3) := IDENT_INT (1);
          IF V1 (2) /= 5 OR U1 (3) /= 1 THEN
               FAILED ("COMPOSANT SCALAIRE : VALEUR");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("COMPOSANT SCALAIRE : CONSTRAINT_ERROR A TORT");
     END;

     DECLARE
          W : UA (1 .. 3) := UA (U1);
     BEGIN
          IF W /= U1 THEN
               FAILED ("CONVERSION, MEMES COMPOSANTS");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("CONVERSION, MEMES COMPOSANTS : CONSTRAINT_ERROR");
     END;

     BEGIN
          IF UB (U1) = UB (U1) THEN
               FAILED ("CONVERSION, COMPOSANTS DIFFERENTS : PAS D'EXCEPTION");
          END IF;
          FAILED ("CONVERSION, COMPOSANTS DIFFERENTS : PAS D'EXCEPTION - 2");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;

     BEGIN
          IF F3 (G1) = F3 (G1) THEN
               FAILED ("CONVERSION, DIGITS DIFFERENTS : PAS D'EXCEPTION");
          END IF;
          FAILED ("CONVERSION, DIGITS DIFFERENTS : PAS D'EXCEPTION - 2");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;

     BEGIN
          IF UA (RC1.C8) /= (1, 2, 3, 4, 5) THEN
               FAILED ("CONVERSION D'UN COMPOSANT SELECTE, CIBLE NON CONTRAINTE");
          END IF;
          IF A4 (RC1.C8) /= (1, 2, 3, 4, 5) THEN
               FAILED ("CONVERSION D'UN COMPOSANT SELECTE, CIBLE CONTRAINTE");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("CONVERSION D'UN COMPOSANT SELECTE : CONSTRAINT_ERROR");
     END;

     RESULT;
END PLANT3;
