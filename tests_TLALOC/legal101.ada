-- LEGAL101 : lot 101.
--   Programme legal que les controles ajoutes au lot 101 doivent accepter,
--   et qui exerce les corrections du lot :
--   sous-types non contraints (LRM 3.6.1, 3.7.2) : variable d'un type a
--   discriminants par defaut, constante d'un tableau non contraint ;
--   formels generiques (12.1) : prive a discriminants, tableau contraint
--   indexe par une marque de type, objet IN d'un type non limite ;
--   visibilite (8.3) : homonymes visibles hors de la specification d'un
--   sous-programme, d'une entree, d'une instanciation ; formels d'une partie
--   formelle nommes ailleurs (selection, choix d'agregat, association) ;
--   types prives (7.4.1) : completes dans la partie privee, par un type
--   contraint ; expanseur : P'CONSTRAINED d'un formel prive instancie par un
--   article a discriminant par defaut (FALSE), RETURN A (1) d'un formel
--   tableau contraint a composant formel.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL101 IS

     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     SUBTYPE I2 IS INTEGER RANGE 1 .. 2;
     TYPE ATAB IS ARRAY (I2) OF TAB3;
     TYPE DREC (D : INTEGER := 1) IS
          RECORD
               C : INTEGER := 0;
          END RECORD;
     SUBTYPE CREC IS DREC (2);

     V : DREC;                                    -- DISCRIMINANT PAR DEFAUT
     K : CONSTANT TAB := (4, 5, 6);               -- CONSTANTE NON CONTRAINTE
     W : DREC (3);

     TYPE T IS
          RECORD
               T : INTEGER;
          END RECORD;
     T_VAR : T := (T => 1);

     FUNCTION FUN (T : INTEGER) RETURN INTEGER IS
     BEGIN
          RETURN T + 1;
     END FUN;

     PROCEDURE E6 (T : INTEGER;
                   X : LEGAL101.T := (T => 3);
                   Y : INTEGER := T_VAR.T;
                   Z : INTEGER := FUN (T => 3)) IS
     BEGIN
          IF X.T /= 3 OR Y /= 1 OR Z /= 4 OR T /= 9 THEN
               FAILED ("PARTIE FORMELLE");
          END IF;
     END E6;

     PACKAGE PRIV IS
          TYPE P1 IS PRIVATE;
          TYPE P2 IS LIMITED PRIVATE;
          TYPE P3 (D : INTEGER := 2) IS PRIVATE;
          FUNCTION VAL (X : P1) RETURN INTEGER;
          FUNCTION MK RETURN P1;
     PRIVATE
          TYPE P1 IS NEW TAB3;                    -- DERIVE CONTRAINT
          TYPE P2 IS ARRAY (I2) OF INTEGER;
          TYPE P3 (D : INTEGER := 2) IS
               RECORD
                    C : INTEGER := 7;
               END RECORD;
     END PRIV;

     PACKAGE BODY PRIV IS
          FUNCTION VAL (X : P1) RETURN INTEGER IS
          BEGIN
               RETURN X'LAST;
          END VAL;
          FUNCTION MK RETURN P1 IS
               R : P1 := (OTHERS => 0);
          BEGIN
               RETURN R;
          END MK;
     END PRIV;

     GENERIC
          TYPE PD (D : INTEGER) IS PRIVATE;
          TYPE E IS PRIVATE;
          TYPE FT IS ARRAY (I2) OF E;
          V0 : E;
     PACKAGE GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E;
          X : E := V0;
     END GFORM;

     PACKAGE BODY GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E IS
          BEGIN
               RETURN A (1);
          END PREMIER;
     END GFORM;

     GENERIC
          TYPE PT IS PRIVATE;
     FUNCTION CST RETURN BOOLEAN;

     FUNCTION CST RETURN BOOLEAN IS
     BEGIN
          RETURN PT'CONSTRAINED;
     END CST;

     PACKAGE G1 IS NEW GFORM (DREC, TAB3, ATAB, (7, 8, 9));
     FUNCTION C1 IS NEW CST (CREC);
     FUNCTION C2 IS NEW CST (DREC);
     FUNCTION C3 IS NEW CST (INTEGER);

     PACKAGE HOM IS
          TYPE R IS
               RECORD
                    HP : INTEGER;
               END RECORD;
          HF : INTEGER := 5;
          RV : CONSTANT R := (HP => 2);
     END HOM;

     PROCEDURE HP (I : INTEGER) IS                -- HOM.HP N'EST PAS EN CAUSE
     BEGIN
          NULL;
     END HP;

     FUNCTION HF (I : INTEGER := HOM.RV.HP) RETURN INTEGER IS
     BEGIN
          RETURN I + HOM.HF;                      -- HORS DE LA SPECIFICATION
     END HF;

BEGIN
     TEST ("LEGAL101", "SOUS-TYPES NON CONTRAINTS, FORMELS GENERIQUES, " &
                       "VISIBILITE, TYPES PRIVES (LOT 101)");

     V := (D => 4, C => 1);
     IF V.D /= 4 OR K'LAST - K'FIRST /= 2 OR W.D /= 3 THEN
          FAILED ("OBJETS");
     END IF;

     E6 (9);

     IF PRIV.VAL (PRIV.MK) /= 3 THEN
          FAILED ("PRIVE COMPLETE PAR UN DERIVE CONTRAINT");
     END IF;

     IF G1.PREMIER (((1, 2, 3), (4, 5, 6))) /= (1, 2, 3) OR G1.X (2) /= 8 THEN
          FAILED ("FORMEL TABLEAU CONTRAINT");
     END IF;

     IF NOT C1 THEN FAILED ("CREC'CONSTRAINED"); END IF;
     IF C2 THEN FAILED ("DREC'CONSTRAINED"); END IF;
     IF NOT C3 THEN FAILED ("INTEGER'CONSTRAINED"); END IF;

     HP (1);
     IF HF /= 7 THEN
          FAILED ("HOMONYMES");
     END IF;

     RESULT;
END LEGAL101;
