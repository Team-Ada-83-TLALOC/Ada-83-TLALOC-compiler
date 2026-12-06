-- LEGAL100 : lot 100.
--   Programme legal que les controles ajoutes au lot 100 doivent accepter,
--   et qui exerce les corrections de l'expanseur du lot :
--   contrainte d'indice ou de discriminant sur un acces non contraint a un
--   designe non contraint (LRM 3.3.2, 3.8) ; types incomplets completes dans
--   la meme partie, ou dans le corps pour la partie privee (3.8.1) ;
--   attributs de tableau d'un objet acces (3.8) ; 'CONSTRAINED d'un type
--   prive (7.4.2) ; type derive d'un derive dans la partie privee (3.4) ;
--   instances : agregat d'article a composant d'un type formel, allocateur
--   qualifie d'un actuel composite ; resultat composant d'un tableau.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL100 IS

     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     TYPE ATAB IS ACCESS TAB;
     SUBTYPE ATAB3 IS ATAB (1 .. 3);
     TYPE REC (D : INTEGER) IS
          RECORD
               N : INTEGER;
          END RECORD;
     SUBTYPE CREC IS REC (3);
     TYPE AREC IS ACCESS REC;
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE DREC (D : PETIT := 2) IS
          RECORD
               C : STRING (1 .. D);
          END RECORD;
     TYPE TT IS ARRAY (1 .. 2) OF TAB3;
     TYPE NUM IS RANGE 1 .. 10;
     TYPE ENR IS
          RECORD
               C : TAB3;
          END RECORD;

     PACKAGE LISTES IS
          TYPE CELLULE;
          TYPE LIEN IS ACCESS CELLULE;
          TYPE CELLULE IS
               RECORD
                    V : INTEGER;
                    S : LIEN;
               END RECORD;
          TYPE DNUM IS NEW NUM;
          TYPE PRIVE IS PRIVATE;
          FUNCTION CREER (N : INTEGER) RETURN PRIVE;
          FUNCTION VALEUR (P : PRIVE) RETURN INTEGER;
     PRIVATE
          TYPE CACHE;
          TYPE PRIVE IS ACCESS CACHE;
          TYPE DDNUM IS NEW DNUM;
     END LISTES;

     PA  : ATAB3 := NEW TAB'(1 => 4, 2 => 5, 3 => 6);
     PR  : AREC (3) := NEW REC'(3, 7);
     L   : LISTES.LIEN := NEW LISTES.CELLULE'(1, NULL);
     N   : INTEGER := 0;

     PACKAGE BODY LISTES IS
          TYPE CACHE IS
               RECORD
                    N : INTEGER;
               END RECORD;
          FUNCTION CREER (N : INTEGER) RETURN PRIVE IS
               X : DDNUM := 4;
          BEGIN
               RETURN NEW CACHE'(N => N + INTEGER (X) - 4);
          END CREER;
          FUNCTION VALEUR (P : PRIVE) RETURN INTEGER IS
          BEGIN
               RETURN P.N;
          END VALEUR;
     END LISTES;

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     PACKAGE UTILISE IS
          TYPE ACC_T IS ACCESS T;
          TYPE BOITE IS
               RECORD
                    C : T;
               END RECORD;
          X : T := V0;
          B : BOITE := (C => X);
          P : ACC_T := NEW T'(X);
     END UTILISE;

     GENERIC
          TYPE PT IS PRIVATE;
     FUNCTION CONTRAINT RETURN BOOLEAN;

     FUNCTION CONTRAINT RETURN BOOLEAN IS
     BEGIN
          RETURN PT'CONSTRAINED;
     END CONTRAINT;

     FUNCTION PREMIER (A : TT) RETURN TAB3 IS
     BEGIN
          RETURN A (1);
     END PREMIER;

     FUNCTION CHAMP (E : ENR) RETURN TAB3 IS
     BEGIN
          RETURN E.C;
     END CHAMP;

     PACKAGE U1 IS NEW UTILISE (INTEGER, 5);
     PACKAGE U2 IS NEW UTILISE (CREC, (3, 11));
     PACKAGE U3 IS NEW UTILISE (DREC, (2, "AB"));
     PACKAGE U4 IS NEW UTILISE (TAB3, (7, 8, 9));
     FUNCTION C1 IS NEW CONTRAINT (DREC);
     FUNCTION C2 IS NEW CONTRAINT (CREC);

BEGIN
     TEST ("LEGAL100", "CONTROLES DU LOT 100 SUR UN PROGRAMME LEGAL");

     N := PA'FIRST + PA'LAST + PA'LENGTH + PR.N;
     FOR I IN PA'RANGE LOOP
          N := N + PA (I);
     END LOOP;
     L.S := NEW LISTES.CELLULE'(2, NULL);
     IF N /= 29 OR L.S.V /= 2 OR LISTES.VALEUR (LISTES.CREER (6)) /= 6 THEN
          FAILED ("ACCES, INCOMPLETS, DERIVES");
     END IF;

     IF U1.B.C /= 5 OR U1.P.ALL /= 5 OR U2.B.C.N /= 11 OR U2.P.D /= 3
        OR U3.P.C /= "AB" OR U4.B.C /= (7, 8, 9) OR U4.P.ALL (3) /= 9
     THEN
          FAILED ("INSTANCES");
     END IF;

     IF NOT C2 THEN                     -- C1 (DREC) : voir temoins_lot100.md
          FAILED ("CONSTRAINED");
     END IF;

     IF PREMIER (((1, 2, 3), (4, 5, 6))) /= (1, 2, 3) OR CHAMP ((C => (7, 8, 9))) /= (7, 8, 9) THEN
          FAILED ("RESULTAT COMPOSANT");
     END IF;

     RESULT;
END LEGAL100;
