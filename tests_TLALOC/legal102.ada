-- LEGAL102 : lot 102.
--   Programme legal que les controles ajoutes au lot 102 doivent accepter,
--   et qui exerce la correction de l'expanseur du lot :
--   corps exiges (LRM 3.9, 7.3, 9.1) : sous-programme declare puis defini
--   plus loin, paquetage dont la specification exige un corps, paquetage
--   generique sans corps exige, sous-programmes surcharges ;
--   constantes differees (7.4.3) : nommees dans une valeur par defaut de
--   composant et de parametre avant leur declaration complete, sous-type
--   nomme repete dans la declaration complete ;
--   choix d'un case et d'une partie variante (3.7.3, 5.4) : couverture
--   exacte d'un sous-type statique sans OTHERS, intervalles et sous-types
--   en choix, expression qualifiee, OTHERS seul et dernier ;
--   expanseur : type prive complete par un derive d'un sous-type article
--   contraint (objet, resultat de fonction).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL102 IS

     TYPE JOUR IS (LUN, MAR, MER, JEU, VEN, SAM, DIM);
     SUBTYPE OUVRE IS JOUR RANGE LUN .. VEN;
     SUBTYPE FIN IS JOUR RANGE SAM .. DIM;
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 10;

     TYPE DREC (D : INTEGER := 1) IS
          RECORD
               C : INTEGER := 0;
          END RECORD;
     SUBTYPE CREC IS DREC (2);

     TYPE VAR (J : OUVRE := LUN) IS
          RECORD
               CASE J IS
                    WHEN LUN | MAR =>
                         A : INTEGER := 1;
                    WHEN MER .. JEU =>
                         B : INTEGER := 2;
                    WHEN VEN =>
                         NULL;
               END CASE;
          END RECORD;

     PACKAGE DIFF IS
          TYPE T IS PRIVATE;
          SUBTYPE ST IS T;
          C0 : CONSTANT T;
          C1 : CONSTANT ST;
          TYPE R IS
               RECORD
                    X : T := C0;                  -- AVANT LA COMPLETE
               END RECORD;
          FUNCTION VAL (X : T := C1) RETURN INTEGER;
          FUNCTION VAL (X : R) RETURN INTEGER;    -- SURCHARGE
     PRIVATE
          TYPE T IS RANGE 0 .. 100;
          C0 : CONSTANT T := 7;
          C1 : CONSTANT ST := 9;
     END DIFF;

     GENERIC
          TYPE E IS PRIVATE;
     PACKAGE SANS_CORPS IS                        -- AUCUN CORPS EXIGE
          V : E;
     END SANS_CORPS;

     PACKAGE PRIV IS
          TYPE P1 IS PRIVATE;
          FUNCTION VAL (X : P1) RETURN INTEGER;
          FUNCTION MK RETURN P1;
     PRIVATE
          TYPE P1 IS NEW CREC;                    -- DERIVE CONTRAINT
     END PRIV;

     FUNCTION GENRE (J : JOUR) RETURN INTEGER;    -- CORPS PLUS LOIN

     PACKAGE I IS NEW SANS_CORPS (INTEGER);

     V1 : VAR;
     V2 : VAR (MER);
     RD : DIFF.R;

     PACKAGE BODY DIFF IS
          FUNCTION VAL (X : T := C1) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X);
          END VAL;
          FUNCTION VAL (X : R) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X.X);
          END VAL;
     END DIFF;

     PACKAGE BODY PRIV IS
          FUNCTION VAL (X : P1) RETURN INTEGER IS
          BEGIN
               RETURN X.D;
          END VAL;
          FUNCTION MK RETURN P1 IS
               R : P1;
          BEGIN
               R.C := 5;
               RETURN R;
          END MK;
     END PRIV;

     FUNCTION GENRE (J : JOUR) RETURN INTEGER IS
          K : FIN;
     BEGIN
          CASE J IS
               WHEN OUVRE =>
                    RETURN 1;
               WHEN SAM | DIM =>
                    K := J;
                    CASE K IS                     -- SOUS-TYPE STATIQUE
                         WHEN SAM => RETURN 2;
                         WHEN DIM => RETURN 3;
                    END CASE;
          END CASE;
     END GENRE;

     FUNCTION CLASSE (N : PETIT) RETURN INTEGER IS
     BEGIN
          CASE N IS
               WHEN 1 .. 3 | 5 => RETURN 1;
               WHEN 4 | 6 .. 9 => RETURN 2;
               WHEN 10 => RETURN 3;
          END CASE;
     END CLASSE;

     FUNCTION SIGNE (N : INTEGER) RETURN INTEGER IS
     BEGIN
          CASE PETIT'(N) IS                       -- QUALIFIEE
               WHEN PETIT'FIRST .. 5 => RETURN -1;
               WHEN 6 .. PETIT'LAST => RETURN 1;
          END CASE;
     END SIGNE;

     FUNCTION AUTRE (N : INTEGER) RETURN INTEGER IS
     BEGIN
          CASE N IS
               WHEN 0 => RETURN 0;
               WHEN OTHERS => RETURN 1;
          END CASE;
     END AUTRE;

BEGIN
     TEST ("LEGAL102", "CORPS EXIGES, CONSTANTES DIFFEREES, CHOIX D'UN CASE " &
                       "ET D'UNE VARIANTE (LOT 102)");

     IF GENRE (MAR) /= 1 OR GENRE (SAM) /= 2 OR GENRE (DIM) /= 3 THEN
          FAILED ("GENRE");
     END IF;
     IF CLASSE (5) /= 1 OR CLASSE (6) /= 2 OR CLASSE (10) /= 3 OR
        SIGNE (5) /= -1 OR SIGNE (6) /= 1 OR AUTRE (0) /= 0 OR AUTRE (9) /= 1
     THEN
          FAILED ("CASE");
     END IF;
     IF V1.A /= 1 OR V2.B /= 2 THEN
          FAILED ("VARIANTES");
     END IF;
     IF DIFF.VAL /= 9 OR DIFF.VAL (RD) /= 7 OR DIFF.VAL (DIFF.C0) /= 7 THEN
          FAILED ("CONSTANTES DIFFEREES");
     END IF;
     IF PRIV.VAL (PRIV.MK) /= 2 THEN
          FAILED ("PRIVE COMPLETE PAR UN DERIVE CONTRAINT");
     END IF;
     I.V := 3;
     IF I.V /= 3 THEN
          FAILED ("PAQUETAGE SANS CORPS");
     END IF;

     RESULT;
END LEGAL102;
