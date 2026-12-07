-- LEGAL107 : lot 107.
--   Programme legal que les controles ajoutes au lot 107 doivent accepter :
--   litteraux bases avec ':' a la place de '#' (LRM 2.10), et litteraux
--   decimaux et bases ordinaires ; etiquette d'un bloc homonyme d'une
--   declaration du corps englobant (declaree dans le bloc, LRM 5.1) ; memes
--   noms d'etiquette et de boucle dans deux corps differents ; case sur un
--   nombre nomme avec OTHERS ; case sur un objet formel IN OUT avec OTHERS ;
--   fonction sans parametre homonyme d'un litteral d'un type derive (le
--   litteral derive est implicite : la fonction le cache, LRM 8.3).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL107 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE TEINTE IS NEW COULEUR;

     FUNCTION ROUGE RETURN TEINTE;

     I     : INTEGER := 16:FF:;
     J     : INTEGER := 2#1010#;
     F     : FLOAT := 16:F.8:E1;
     DEUX  : CONSTANT := 2;
     MARQUE : EXCEPTION;
     N     : INTEGER := 0;

     GENERIC
          V : IN OUT INTEGER;
     PROCEDURE CLASSER;

     PROCEDURE CLASSER IS
     BEGIN
          CASE V IS
               WHEN 1 .. 5 => V := 1;
               WHEN OTHERS => V := 2;
          END CASE;
     END CLASSER;

     PROCEDURE CLASSER_N IS NEW CLASSER (N);

     FUNCTION ROUGE RETURN TEINTE IS
     BEGIN
          RETURN BLEU;
     END ROUGE;

     PROCEDURE P1 IS
     BEGIN
          BOUCLE : FOR K IN 1 .. 2 LOOP
               EXIT BOUCLE;
          END LOOP BOUCLE;
          << FIN >> NULL;
     END P1;

     PROCEDURE P2 IS
     BEGIN
          BOUCLE : FOR K IN 1 .. 2 LOOP
               EXIT BOUCLE;
          END LOOP BOUCLE;
          << FIN >> NULL;
     END P2;

BEGIN
     TEST ("LEGAL107", "LEXIQUE, CASE, ETIQUETTES, LOT 107");

     IF I /= 255 OR J /= 10 OR F /= 248.0 THEN
          FAILED ("LITTERAUX BASES");
     END IF;

     BLOC :
     DECLARE
     BEGIN
          << MARQUE >> NULL;
          GOTO SUITE;
          << SUITE >> NULL;
     END BLOC;

     CASE DEUX IS
          WHEN 1 => FAILED ("CASE UNIVERSEL 1");
          WHEN 2 => NULL;
          WHEN OTHERS => FAILED ("CASE UNIVERSEL 2");
     END CASE;

     N := IDENT_INT (3);
     CLASSER_N;
     IF N /= 1 THEN
          FAILED ("CASE SUR UN FORMEL IN OUT");
     END IF;

     IF TEINTE'(ROUGE) /= TEINTE'(BLEU) THEN
          FAILED ("FONCTION HOMONYME D'UN LITTERAL DERIVE");
     END IF;

     P1;
     P2;
     RESULT;
END LEGAL107;
