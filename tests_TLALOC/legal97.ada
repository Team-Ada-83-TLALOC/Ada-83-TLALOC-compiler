-- LEGAL97 : lot 97.
--   Programme legal que les controles ajoutes au lot 97 doivent accepter :
--   conformite specification / corps (LRM 6.3.1) : nom simple contre nom
--   developpe, prefixe developpe plus long, litteral numerique d'une autre
--   forme, defauts identiques (appel, agregat qualifie, attribut, operateur),
--   mode IN ecrit des deux cotes, discriminants d'un prive et d'un incomplet ;
--   conversion en actuel OUT de la marque du formel (6.4.1) ; renommages
--   (8.5) : constante, composant d'une constante, composant non dependant
--   d'une variable non contrainte, composant d'une variable contrainte,
--   designe par un acces, modes identiques ; objet generique IN OUT (12.3.1) :
--   composant d'une variable contrainte ; agregats (4.3.2) : choix statiques
--   couvrant l'intervalle, intervalle nul, OTHERS ; incomplet (3.8.1) : acces
--   avant la declaration complete.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL97 IS

     SUBTYPE PETIT IS INTEGER RANGE 0 .. 100;
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     TYPE TAB IS ARRAY (1 .. 6) OF INTEGER;
     TYPE MAT IS ARRAY (COULEUR, 1 .. 2) OF INTEGER;

     PACKAGE P IS
          SUBTYPE S IS PETIT;
          V : S := 3;
          TYPE PRIV (D : INTEGER := 1) IS PRIVATE;
          FUNCTION LIRE (X : PRIV) RETURN INTEGER;
     PRIVATE
          TYPE PRIV (D : INTEGER := 1) IS
               RECORD
                    C : INTEGER := D;
               END RECORD;
     END P;
     USE P;

     TYPE ART (D : INTEGER := 2) IS
          RECORD
               FIXE : INTEGER := 0;
               CASE D IS
                    WHEN 1 => VAR : INTEGER := 5;
                    WHEN OTHERS => NULL;
               END CASE;
          END RECORD;

     TYPE NOEUD (N : INTEGER := 0);
     TYPE LIEN IS ACCESS NOEUD;
     TYPE NOEUD (N : INTEGER := 0) IS
          RECORD
               SUIVANT : LIEN;
               VALEUR  : INTEGER := N;
          END RECORD;

     SUBTYPE ART1 IS ART (1);

     C1 : CONSTANT ART := (D => 2, FIXE => 7);
     V1 : ART;
     V2 : ART1;
     L1 : LIEN := NEW NOEUD'(N => 4, SUIVANT => NULL, VALEUR => 9);
     T1 : TAB := (1 .. 2 => 1, 3 => 2, 4 .. 6 => 3);
     T2 : TAB := (6 | 5 => 4, 1 .. 4 => 0);
     T3 : TAB := TAB'(2 => 7, OTHERS => 0);
     T4 : MAT := (ROUGE .. VERT => (1 => 1, 2 => 2), BLEU | NOIR => (2 => 4, 1 => 3));
     N  : INTEGER := 0;

     R1 : INTEGER RENAMES C1.FIXE;
     R2 : INTEGER RENAMES V1.FIXE;
     R3 : INTEGER RENAMES V2.VAR;
     R4 : INTEGER RENAMES L1.VALEUR;
     R5 : ART RENAMES C1;

     PROCEDURE PROC_A (X : P.S := P.V; Y : IN INTEGER := 16#10#);
     PROCEDURE PROC_B (X : PETIT := COULEUR'POS (VERT) + 1;
                       Y : TAB := TAB'(1 .. 6 => 0));
     PROCEDURE PROC_C (X, Y : INTEGER := 1E2);
     PROCEDURE SORTIE (X : OUT PETIT);
     PROCEDURE AUTRE_SORTIE (X : OUT PETIT) RENAMES SORTIE;

     GENERIC
          OBJ : IN OUT INTEGER;
     PROCEDURE AJOUTER;

     PACKAGE BODY P IS
          FUNCTION LIRE (X : PRIV) RETURN INTEGER IS
          BEGIN
               RETURN X.C;
          END LIRE;
     END P;

     PROCEDURE PROC_A (X : S := V; Y : IN INTEGER := 16) IS
     BEGIN
          N := N + X + Y;
     END PROC_A;

     PROCEDURE PROC_B (X : PETIT := COULEUR'POS (VERT) + 1;
                       Y : TAB := TAB'(1 .. 6 => 0)) IS
     BEGIN
          N := N + X + Y (1);
     END PROC_B;

     PROCEDURE PROC_C (X, Y : INTEGER := 100) IS
     BEGIN
          N := N + X + Y;
     END PROC_C;

     PROCEDURE SORTIE (X : OUT PETIT) IS
     BEGIN
          X := 50;
     END SORTIE;

     PROCEDURE AJOUTER IS
     BEGIN
          OBJ := OBJ + 1000;
     END AJOUTER;

     PROCEDURE AJOUTER_FIXE IS NEW AJOUTER (V1.FIXE);
     PROCEDURE AJOUTER_VAR IS NEW AJOUTER (V2.VAR);

BEGIN
     TEST ("LEGAL97", "PROGRAMME LEGAL : CONFORMITE, RENOMMAGES, AGREGATS, INCOMPLETS (LOT 97)");

     PROC_A;
     PROC_B;
     PROC_C;
     IF N /= 3 + 16 + 2 + 0 + 200 THEN
          FAILED ("DEFAUTS CONFORMES : N =" & INTEGER'IMAGE (N));
     END IF;

     SORTIE (PETIT (N));
     AUTRE_SORTIE (PETIT (N));
     IF N /= 50 THEN
          FAILED ("CONVERSION EN ACTUEL OUT");
     END IF;

     AJOUTER_FIXE;
     AJOUTER_VAR;
     R2 := R2 + 1;
     IF R1 /= 7 OR R2 /= 1001 OR R3 /= 1005 OR R4 /= 9 OR R5.FIXE /= 7 THEN
          FAILED ("RENOMMAGES");
     END IF;

     IF T1 /= (1, 1, 2, 3, 3, 3) OR T2 /= (0, 0, 0, 0, 4, 4) OR T3 /= (0, 7, 0, 0, 0, 0)
        OR T4 (NOIR, 1) /= 3 OR T4 (VERT, 2) /= 2
     THEN
          FAILED ("AGREGATS");
     END IF;

     L1.SUIVANT := NEW NOEUD (3);
     IF L1.SUIVANT.VALEUR /= 3 THEN
          FAILED ("INCOMPLET");
     END IF;

     RESULT;
END LEGAL97;
