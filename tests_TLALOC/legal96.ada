-- LEGAL96 : lot 96.
--   Programme legal que les controles ajoutes au lot 96 doivent accepter :
--   declarations d'operateurs (LRM 6.7) : "=" d'un prive limite, d'un article
--   a composant limite, par renommage d'un "=", formel generique "=" sur un
--   prive limite formel, instance "=" d'une fonction generique, "+" et "-"
--   unaires et binaires, "ABS", "NOT", "AND" ; variables (LRM 5.2, 6.4.1,
--   12.3.1) : variable, parametres OUT et IN OUT, renommage d'une variable,
--   composant, tranche, dereference explicite et implicite (parametre IN
--   d'acces, resultat de fonction), objet generique IN OUT (la conversion
--   d'une variable en actuel OUT ou IN OUT, admise par le frontal, fait
--   planter le code produit : defaut anterieur de l'expanseur, essai
--   convout1) ; types limites (LRM 7.4.2, 7.4.4) :
--   parametres OUT d'un prive limite dans la partie visible, y compris dans un
--   paquetage interne, composites a composant prive limite compares et
--   affectes la ou le type complet est visible, "=" explicite d'un tableau
--   declare dans un paquetage interne (c74409b).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL96 IS

     PACKAGE PL IS
          TYPE LP IS LIMITED PRIVATE;
          FUNCTION "=" (X, Y : LP) RETURN BOOLEAN;
          PROCEDURE METTRE (X : OUT LP; V : INTEGER);
          FUNCTION LIRE (X : LP) RETURN INTEGER;
          TYPE TAB IS ARRAY (1 .. 2) OF LP;
          TYPE ART IS
               RECORD
                    C : LP;
                    N : INTEGER := 0;
               END RECORD;
          FUNCTION MEMES (A, B : TAB) RETURN BOOLEAN;
          PACKAGE INTERNE IS
               PROCEDURE RAZ (X : OUT LP);
               TYPE TAB_I IS ARRAY (1 .. 2) OF LP;
          PRIVATE
               PROCEDURE RAZ2 (X : OUT LP);
          END INTERNE;
     PRIVATE
          TYPE LP IS NEW INTEGER;
     END PL;

     USE PL;

     TYPE ART_L IS
          RECORD
               C : LP;
          END RECORD;

     TYPE VEC IS
          RECORD
               X, Y : INTEGER;
          END RECORD;

     TYPE A_VEC IS ACCESS VEC;
     TYPE TABLE IS ARRAY (1 .. 5) OF INTEGER;
     TYPE A_TABLE IS ACCESS TABLE;

     GLOBAL : A_VEC := NEW VEC'(1, 2);

     G1 : INTEGER := 1;
     G2 : TABLE := (OTHERS => 1);
     G3 : INTEGER RENAMES G2 (3);
     L1, L2 : LP;
     W1, W2 : ART_L;
     O      : INTEGER := 0;
     IO     : VEC := (0, 0);
     U      : VEC := (1, 2);

     FUNCTION EGAL (X, Y : LP) RETURN BOOLEAN RENAMES PL."=";
     FUNCTION "=" (X, Y : LP) RETURN BOOLEAN RENAMES PL."=";

     PACKAGE BODY PL IS
          USE INTERNE;

          FUNCTION "=" (X, Y : LP) RETURN BOOLEAN IS
          BEGIN
               RETURN INTEGER (X) = INTEGER (Y);
          END "=";

          PROCEDURE METTRE (X : OUT LP; V : INTEGER) IS
          BEGIN
               X := LP (V);
          END METTRE;

          FUNCTION LIRE (X : LP) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X);
          END LIRE;

          PROCEDURE COPIER (A : OUT ART; B : ART) IS
          BEGIN
               A := B;
          END COPIER;

          FUNCTION MEMES (A, B : TAB) RETURN BOOLEAN IS
          BEGIN
               RETURN A = B;
          END MEMES;

          FUNCTION "=" (L, R : TAB_I) RETURN BOOLEAN IS
          BEGIN
               RETURN TRUE;
          END "=";

          PACKAGE BODY INTERNE IS
               PROCEDURE RAZ (X : OUT LP) IS
               BEGIN
                    X := 0;
               END RAZ;
               PROCEDURE RAZ2 (X : OUT LP) IS
               BEGIN
                    X := 0;
               END RAZ2;
          END INTERNE;
     END PL;

     FUNCTION "=" (A, B : ART_L) RETURN BOOLEAN IS
     BEGIN
          RETURN PL."=" (A.C, B.C);
     END "=";

     GENERIC
          TYPE LT IS LIMITED PRIVATE;
          WITH FUNCTION "=" (A, B : LT) RETURN BOOLEAN IS <>;
     FUNCTION MEME (A, B : LT) RETURN BOOLEAN;

     FUNCTION MEME (A, B : LT) RETURN BOOLEAN IS
     BEGIN
          RETURN A = B;
     END MEME;

     FUNCTION MEME_LP IS NEW MEME (LP);
     FUNCTION MEME_INT IS NEW MEME (INTEGER);

     GENERIC
          TYPE LT IS LIMITED PRIVATE;
     FUNCTION TOUJOURS (A, B : LT) RETURN BOOLEAN;

     FUNCTION TOUJOURS (A, B : LT) RETURN BOOLEAN IS
     BEGIN
          RETURN TRUE;
     END TOUJOURS;

     PACKAGE AUTRE IS
          TYPE LQ IS LIMITED PRIVATE;
     PRIVATE
          TYPE LQ IS
               RECORD
                    C : LP;
               END RECORD;
          FUNCTION "=" IS NEW TOUJOURS (LQ);
     END AUTRE;

     FUNCTION "+" (A, B : VEC) RETURN VEC IS
     BEGIN
          RETURN (A.X + B.X, A.Y + B.Y);
     END "+";

     FUNCTION "-" (A : VEC) RETURN VEC IS
     BEGIN
          RETURN (- A.X, - A.Y);
     END "-";

     FUNCTION "-" (A, B : VEC) RETURN VEC IS
     BEGIN
          RETURN A + (- B);
     END "-";

     FUNCTION "ABS" (A : VEC) RETURN INTEGER IS
     BEGIN
          RETURN ABS A.X + ABS A.Y;
     END "ABS";

     FUNCTION "NOT" (A : VEC) RETURN VEC IS
     BEGIN
          RETURN (A.Y, A.X);
     END "NOT";

     FUNCTION "and" (A : VEC; B : INTEGER) RETURN VEC IS
     BEGIN
          RETURN (A.X * B, A.Y * B);
     END "and";

     FUNCTION PTR RETURN A_VEC IS
     BEGIN
          RETURN GLOBAL;
     END PTR;

     PROCEDURE SORTIE (X : OUT INTEGER) IS
     BEGIN
          X := 5;
     END SORTIE;

     PROCEDURE INCR (X : IN OUT INTEGER) IS
     BEGIN
          X := X + 1;
     END INCR;

     PROCEDURE PAR_ACCES (P : A_VEC; T : A_TABLE) IS
     BEGIN
          P.X := 10;
          P.ALL.Y := 20;
          T (1) := 3;
          T.ALL (2 .. 3) := (4, 5);
          INCR (P.X);
     END PAR_ACCES;

     PROCEDURE VARIABLES (O : OUT INTEGER; IO : IN OUT VEC) IS
          V   : VEC := (0, 0);
          T   : TABLE := (OTHERS => 0);
          R   : INTEGER RENAMES V.X;
          RT  : TABLE RENAMES T;
          AT1 : A_TABLE := NEW TABLE'(OTHERS => 0);
     BEGIN
          O := 1;
          IO.X := 2;
          IO := IO;
          V.Y := 3;
          R := 4;
          RT (5) := 6;
          T (2 .. 3) := (7, 8);
          PTR.X := 11;
          PTR.ALL := (12, 13);
          SORTIE (R);
          INCR (RT (1));
          PAR_ACCES (NEW VEC'(0, 0), AT1);
          IF V /= (5, 3) OR T /= (1, 7, 8, 0, 6) OR PTR.ALL /= (12, 13)
             OR AT1.ALL /= (3, 4, 5, 0, 0)
          THEN
               FAILED ("VARIABLES");
          END IF;
     END VARIABLES;

     GENERIC
          OBJ : IN OUT INTEGER;
     PACKAGE AJOUT IS
          PROCEDURE FAIRE;
     END AJOUT;

     PACKAGE BODY AJOUT IS
          PROCEDURE FAIRE IS
          BEGIN
               OBJ := OBJ + 100;
          END FAIRE;
     END AJOUT;

     PACKAGE A1 IS NEW AJOUT (G1);
     PACKAGE A2 IS NEW AJOUT (G2 (2));
     PACKAGE A3 IS NEW AJOUT (G3);
     PACKAGE A4 IS NEW AJOUT (GLOBAL.X);


BEGIN
     TEST ("LEGAL96", "PROGRAMME LEGAL : OPERATEURS, VARIABLES, TYPES LIMITES (LOT 96)");

     METTRE (L1, IDENT_INT (3));
     METTRE (L2, IDENT_INT (3));
     METTRE (W1.C, 4);
     METTRE (W2.C, 4);
     IF NOT (L1 = L2) OR NOT EGAL (L1, L2) OR NOT MEME_LP (L1, L2)
        OR NOT MEME_INT (2, 2) OR NOT (W1 = W2)
     THEN
          FAILED ("EGALITES EXPLICITES");
     END IF;
     IF U + U /= (2, 4) OR - U /= (-1, -2) OR U - U /= (0, 0) OR ABS (- U) /= 3
        OR (NOT U) /= (2, 1) OR (U AND 3) /= (3, 6)
     THEN
          FAILED ("OPERATEURS");
     END IF;

     VARIABLES (O, IO);
     IF O /= 1 OR IO /= (2, 0) THEN
          FAILED ("PARAMETRES");
     END IF;

     A1.FAIRE;
     A2.FAIRE;
     A3.FAIRE;
     A4.FAIRE;
     IF G1 /= 101 OR G2 /= (1, 101, 101, 1, 1) OR GLOBAL.X /= 112 THEN
          FAILED ("OBJETS GENERIQUES IN OUT");
     END IF;

     RESULT;
END LEGAL96;
