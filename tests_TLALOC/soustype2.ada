-- SOUSTYPE2 : lot 93.
--   SUBTYPE S IS T sans contrainte (LRM 3.3.2, 12.3) : le noeud de T n'est plus
--   renomme (SUBTYPE INT IS STANDARD.INTEGER dans un generique, cc1301a) ; formel
--   tableau designant son actuel (cc3224a) ; sous-type contraint d'un prive dans la
--   partie visible, type complet plus loin (cc3605a) ; discriminant d'un formel
--   prive nomme autrement dans l'actuel (cc3240a).
WITH REPORT; USE REPORT;
PROCEDURE SOUSTYPE2 IS
     SUBTYPE INT3 IS INTEGER RANGE 1 .. 3;
     TYPE ARR IS ARRAY (1 .. 3) OF INTEGER;

     GENERIC
          TYPE INTEGER IS RANGE <>;
     PACKAGE PKG IS
          SUBTYPE INT IS STANDARD.INTEGER;
          DIFF : INT := -999;
     END PKG;

     GENERIC
          TYPE T IS ARRAY (INT3) OF STANDARD.INTEGER;
     PACKAGE PT IS
          SUBTYPE SUB_T IS T;
          X : SUB_T := (1, 2, 3);
     END PT;

     PACKAGE PP IS
          TYPE PRIV (N : INT3) IS PRIVATE;
          SUBTYPE PRIV2 IS PRIV (2);
          FUNCTION TAILLE (X : PRIV) RETURN STANDARD.INTEGER;
     PRIVATE
          TYPE TAB IS ARRAY (STANDARD.INTEGER RANGE <>) OF BOOLEAN;
          TYPE PRIV (N : INT3) IS
               RECORD
                    T : TAB (1 .. N);
               END RECORD;
     END PP;

     TYPE REC (L : STANDARD.INTEGER) IS
          RECORD
               A : STANDARD.INTEGER;
          END RECORD;
     R : REC (5) := (5, 7);
     TYPE NEWINT IS RANGE -1000 .. 1000;
     Y : PP.PRIV2;

     GENERIC
          TYPE TD (A : STANDARD.INTEGER) IS LIMITED PRIVATE;
          TX : IN OUT TD;
     PACKAGE LP IS
          V : STANDARD.INTEGER := TX.A;
     END LP;

     PACKAGE BODY PP IS
          FUNCTION TAILLE (X : PRIV) RETURN STANDARD.INTEGER IS
          BEGIN
               RETURN X.T'LENGTH;
          END TAILLE;
     END PP;

     PACKAGE P1 IS NEW PKG (NEWINT);
     PACKAGE P2 IS NEW PT (ARR);
     PACKAGE P3 IS NEW LP (REC, R);
BEGIN
     TEST ("SOUSTYPE2", "SOUS-TYPES SANS CONTRAINTE, FORMELS, PRIVES");
     IF P1.DIFF /= -999 THEN
          FAILED ("SUBTYPE INT IS STANDARD.INTEGER");
     END IF;
     IF NOT (P2.X IN ARR) OR P2.X (3) /= 3 THEN
          FAILED ("FORMEL TABLEAU");
     END IF;
     IF PP.TAILLE (Y) /= 2 THEN
          FAILED ("SOUS-TYPE CONTRAINT D'UN PRIVE");
     END IF;
     IF P3.V /= 5 THEN
          FAILED ("DISCRIMINANT DU FORMEL : " & STANDARD.INTEGER'IMAGE (P3.V));
     END IF;
     RESULT;
END SOUSTYPE2;
