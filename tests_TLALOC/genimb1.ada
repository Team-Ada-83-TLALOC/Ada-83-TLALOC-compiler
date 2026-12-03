WITH REPORT; USE REPORT;
PROCEDURE GENIMB1 IS
-- LOT 77 : GENERIQUES DECLARES DANS UNE INSTANCE (cc3019a, c83051a)
     SOMME : INTEGER := 0;
     TEXTE : STRING (1 .. 3) := "...";
     NT : NATURAL := 0;
     SUBTYPE I34 IS INTEGER RANGE 3 .. 4;
     SUBTYPE I12 IS INTEGER RANGE 1 .. 2;
     GENERIC
          TYPE ELEM IS PRIVATE;
          ZERO : ELEM;
     PACKAGE PILES IS
          TYPE PILE IS PRIVATE;
          PROCEDURE EMPILER (P : IN OUT PILE; E : ELEM);
          GENERIC
               WITH PROCEDURE TRAITER (E : ELEM);
          PROCEDURE PARCOURIR (P : PILE);
          PACKAGE INTERNE IS
               COMPTE : INTEGER := 0;
               GENERIC
                    DECALAGE : INTEGER;
               FUNCTION TAILLE (P : PILE) RETURN INTEGER;
          END INTERNE;
          GENERIC
               TYPE INDICE IS RANGE <>;
          PACKAGE SOUS_PILES IS
               TYPE TAB IS ARRAY (INDICE) OF ELEM;
               DERNIER : ELEM := ZERO;
               GENERIC
               FUNCTION PREMIER (T : TAB) RETURN ELEM;
          END SOUS_PILES;
     PRIVATE
          TYPE CONTENU IS ARRAY (1 .. 5) OF ELEM;
          TYPE PILE IS
               RECORD
                    C : CONTENU;
                    N : NATURAL := 0;
               END RECORD;
     END PILES;

     PACKAGE BODY PILES IS
          APPELS : INTEGER := 0;
          PROCEDURE EMPILER (P : IN OUT PILE; E : ELEM) IS
          BEGIN
               P.N := P.N + 1;
               P.C (P.N) := E;
          END EMPILER;
          PROCEDURE PARCOURIR (P : PILE) IS
          BEGIN
               APPELS := APPELS + 1;
               FOR I IN P.C'FIRST .. P.N LOOP
                    TRAITER (P.C (I));
               END LOOP;
          END PARCOURIR;
          PACKAGE BODY INTERNE IS
               FUNCTION TAILLE (P : PILE) RETURN INTEGER IS
               BEGIN
                    COMPTE := COMPTE + 1;
                    RETURN P.N + DECALAGE + APPELS;
               END TAILLE;
          END INTERNE;
          PACKAGE BODY SOUS_PILES IS
               FUNCTION PREMIER (T : TAB) RETURN ELEM IS
               BEGIN
                    DERNIER := T (T'FIRST);
                    RETURN T (T'FIRST);
               END PREMIER;
          END SOUS_PILES;
     END PILES;

     PACKAGE PI IS NEW PILES (INTEGER, 0);
     PACKAGE PC IS NEW PILES (CHARACTER, ' ');


     PROCEDURE AJOUTER (E : INTEGER) IS
     BEGIN
          SOMME := SOMME + E;
     END AJOUTER;
     PROCEDURE NOTER (E : CHARACTER) IS
     BEGIN
          NT := NT + 1;
          TEXTE (NT) := E;
     END NOTER;

     PROCEDURE SOMMER IS NEW PI.PARCOURIR (AJOUTER);
     PROCEDURE LIRE IS NEW PC.PARCOURIR (NOTER);
     FUNCTION TI IS NEW PI.INTERNE.TAILLE (100);
     PACKAGE SPI IS NEW PI.SOUS_PILES (I34);
     FUNCTION PREM IS NEW SPI.PREMIER;
     PACKAGE SPC IS NEW PC.SOUS_PILES (I12);
     FUNCTION PREMC IS NEW SPC.PREMIER;
BEGIN
     TEST ("GENIMB1", "GENERIQUES DECLARES DANS UNE INSTANCE");
     DECLARE
          P : PI.PILE;
          Q : PC.PILE;
     BEGIN
          PI.EMPILER (P, 4);
          PI.EMPILER (P, IDENT_INT (5));
          PC.EMPILER (Q, 'A');
          PC.EMPILER (Q, IDENT_CHAR ('B'));
          PC.EMPILER (Q, 'C');
          SOMMER (P);
          LIRE (Q);
          IF SOMME /= 9 THEN FAILED ("SOMME"); END IF;
          IF TEXTE /= "ABC" THEN FAILED ("TEXTE " & TEXTE); END IF;
          IF TI (P) /= 103 THEN FAILED ("TI" & INTEGER'IMAGE (TI (P))); END IF;
          IF PI.INTERNE.COMPTE /= 1 THEN FAILED ("COMPTE"); END IF;
          IF PC.INTERNE.COMPTE /= 0 THEN FAILED ("COMPTE PC"); END IF;
     END;
     IF PREM ((7, 8)) /= 7 OR SPI.DERNIER /= 7 THEN FAILED ("PREM"); END IF;
     IF PREMC (('X', 'Y')) /= 'X' OR SPC.DERNIER /= 'X' THEN FAILED ("PREMC"); END IF;
     RESULT;
END GENIMB1;
