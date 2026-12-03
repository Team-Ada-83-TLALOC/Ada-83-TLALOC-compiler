WITH REPORT; USE REPORT;
PROCEDURE GENMOD1 IS
-- LOT 77 : INSTANCIATION DANS UN CORPS GENERIQUE D'UN GENERIQUE DONT LE CORPS
-- VIENT PLUS LOIN (cc1305b)
     TRACE : INTEGER := 0;

     GENERIC
          TYPE T IS (<>);
     FUNCTION SUIVANT (X : T) RETURN T;

     GENERIC
          TYPE T IS (<>);
     PROCEDURE AVANCER (X : IN OUT T);

     GENERIC
          TYPE T IS (<>);
          INIT : T;
     PACKAGE COMPTEUR IS
          V : T := INIT;
     END COMPTEUR;

     GENERIC
          TYPE T IS (<>);
     PACKAGE USAGE IS
          FUNCTION LIRE RETURN T;
     END USAGE;

     GENERIC
          TYPE T IS (<>);
     PACKAGE EXTERNE IS
          GENERIC
               PAS : POSITIVE;
          PROCEDURE SAUTER (X : IN OUT T);
     END EXTERNE;

     PROCEDURE AVANCER (X : IN OUT T) IS
          FUNCTION S IS NEW SUIVANT (T);
     BEGIN
          X := S (X);
     END AVANCER;

     PROCEDURE AVB IS NEW AVANCER (BOOLEAN);

     PACKAGE BODY USAGE IS
          PACKAGE C IS NEW COMPTEUR (T, T'SUCC (T'FIRST));
          FUNCTION LIRE RETURN T IS
          BEGIN
               RETURN C.V;
          END LIRE;
     END USAGE;

     PACKAGE BODY EXTERNE IS
          PROCEDURE SAUTER (X : IN OUT T) IS
               PROCEDURE A IS NEW AVANCER (T);
          BEGIN
               FOR I IN 1 .. PAS LOOP
                    A (X);
               END LOOP;
          END SAUTER;
     END EXTERNE;

     FUNCTION SUIVANT (X : T) RETURN T IS
     BEGIN
          TRACE := TRACE + 1;
          IF X = T'LAST THEN
               RETURN T'FIRST;
          ELSE
               RETURN T'SUCC (X);
          END IF;
     END SUIVANT;

     PACKAGE BODY COMPTEUR IS
     BEGIN
          V := T'SUCC (V);
     END COMPTEUR;

BEGIN
     TEST ("GENMOD1", "INSTANCIATION MODELE AVANT LE CORPS DU GENERIQUE");
     DECLARE
          TYPE COULEUR IS (ROUGE, VERT, BLEU);
          PROCEDURE AV IS NEW AVANCER (COULEUR);
          PROCEDURE AI IS NEW AVANCER (INTEGER);
          PACKAGE UC IS NEW USAGE (COULEUR);
          PACKAGE UB IS NEW USAGE (CHARACTER);
          PACKAGE EC IS NEW EXTERNE (COULEUR);
          PROCEDURE SC IS NEW EC.SAUTER (4);
          C : COULEUR := VERT;
          I : INTEGER := IDENT_INT (41);
     BEGIN
          AV (C);
          IF C /= BLEU THEN FAILED ("AV 1"); END IF;
          AV (C);
          IF C /= ROUGE THEN FAILED ("AV 2"); END IF;
          AI (I);
          IF I /= 42 THEN FAILED ("AI"); END IF;
          IF UC.LIRE /= BLEU THEN FAILED ("UC"); END IF;
          IF UB.LIRE /= CHARACTER'VAL (2) THEN FAILED ("UB"); END IF;
          SC (C);
          IF C /= VERT THEN FAILED ("SC"); END IF;
          DECLARE
               B : BOOLEAN := IDENT_BOOL (TRUE);
          BEGIN
               AVB (B);
               IF B THEN FAILED ("AVB"); END IF;
          END;
          IF TRACE /= 8 THEN FAILED ("TRACE" & INTEGER'IMAGE (TRACE)); END IF;
     END;
     RESULT;
END GENMOD1;
