WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE ENUMGEN1 IS
     -- LOT 70 : TEXT_IO.ENUMERATION_IO PAR COPIE (IMAGES PAR ENUM'IMAGE).
     -- SOUS-TYPE CONTRAINT, MINUSCULES, LARGEUR, LITTERAL CARACTERE,
     -- INSTANCE DANS UN SOUS-PROGRAMME INTERNE, VALEUR HORS DU SOUS-TYPE ;
     -- PUT SUR CHAINE : CADRE A GAUCHE, BLANCS A DROITE (LRM 14.3.9).
     TYPE COULEUR IS (ROUGE, VERT, BLEU, JAUNE);
     SUBTYPE FROIDE IS COULEUR RANGE VERT .. BLEU;
     TYPE SIGNE IS ('+', '-', NEUTRE);
     S : STRING (1 .. 10);

     PROCEDURE INTERNE IS
          PACKAGE CIO IS NEW ENUMERATION_IO (COULEUR);
          PACKAGE FIO IS NEW ENUMERATION_IO (FROIDE);
          PACKAGE SIO IS NEW ENUMERATION_IO (SIGNE);
          PACKAGE BIO IS NEW ENUMERATION_IO (BOOLEAN);
          C : COULEUR := ROUGE;
          F : FROIDE := VERT;
          G : SIGNE := NEUTRE;
          B : BOOLEAN := FALSE;
          L : POSITIVE;
     BEGIN
          CIO.PUT (S, JAUNE);
          IF S /= "JAUNE     " THEN FAILED ("PUT JAUNE : " & S); END IF;
          CIO.PUT (S, BLEU, LOWER_CASE);
          IF S /= "bleu      " THEN FAILED ("PUT LOWER_CASE : " & S); END IF;
          CIO.GET ("  vert ", C, L);
          IF C /= VERT OR L /= 6 THEN FAILED ("GET vert"); END IF;
          FIO.GET ("BLEU", F, L);
          IF F /= BLEU THEN FAILED ("GET BLEU (FROIDE)"); END IF;
          BEGIN
               FIO.GET ("ROUGE", F, L);
               FAILED ("DATA_ERROR ATTENDU (FROIDE)");
          EXCEPTION
               WHEN DATA_ERROR =>
                    IF F /= BLEU THEN FAILED ("ITEM MODIFIE"); END IF;
          END;
          SIO.PUT (S, '-');
          IF S /= "'-'       " THEN FAILED ("PUT CARACTERE : " & S); END IF;
          SIO.GET ("'+'", G, L);
          IF G /= '+' OR L /= 3 THEN FAILED ("GET CARACTERE"); END IF;
          SIO.PUT (S, NEUTRE, LOWER_CASE);
          IF S /= "neutre    " THEN FAILED ("PUT neutre : " & S); END IF;
          BIO.GET ("True", B, L);
          IF NOT B THEN FAILED ("GET True"); END IF;
          BEGIN
               BIO.GET ("VRAI", B, L);
               FAILED ("DATA_ERROR ATTENDU (BOOLEAN)");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;
BEGIN
     TEST ("ENUMGEN1", "ENUMERATION_IO PAR COPIE");
     INTERNE;
     RESULT;
END ENUMGEN1;
