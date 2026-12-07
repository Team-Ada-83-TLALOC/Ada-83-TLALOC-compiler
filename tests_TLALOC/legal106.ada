-- LEGAL106 : lot 106.
--   Programme legal que les controles des clauses de representation ajoutes
--   au lot 106 doivent accepter (LRM 13.1 a 13.5), et qui exerce les
--   corrections de l'expanseur du lot :
--   clauses apres des occurrences non forcantes (declaration de type, de
--   sous-type, de composant, specification de sous-programme sans valeur
--   par defaut) ; tailles minimales legales (enumeration a valeurs de
--   representation, entier non signe, fixe dont la borne superieure est a
--   un small au-dela du champ, acces) ; clauses d'enumeration et de record
--   dans la partie privee pour un type de la partie visible ;
--   expanseur : T'SIZE d'un derive d'un prive a clause propre, 'SIZE d'un
--   composant a sous-type anonyme, A (I)'FIRST et A (I)'LENGTH pour un
--   composant d'acces a un tableau non contraint, 2 ** N.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL106 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     SUBTYPE CLAIRE IS COULEUR RANGE ROUGE .. BLEU;
     TYPE TABLE_C IS ARRAY (1 .. 3) OF CLAIRE;
     PROCEDURE PEINDRE (C : COULEUR);
     FOR COULEUR USE (ROUGE => 1, VERT => 2, BLEU => 4, NOIR => 7);
     FOR COULEUR'SIZE USE 3;

     TYPE OCTET IS RANGE 0 .. 127;
     FOR OCTET'SIZE USE 7;

     TYPE FIXE IS DELTA 2.0 ** (-4) RANGE 0.0 .. 8.0;
     FOR FIXE'SIZE USE 7;

     TYPE PTR_S IS ACCESS STRING;
     FOR PTR_S'SIZE USE 64;
     FOR PTR_S'STORAGE_SIZE USE 1024;

     PACKAGE P IS
          TYPE PRIVE IS PRIVATE;
          TYPE ETAT IS (ARRET, MARCHE);
          FUNCTION VALEUR RETURN PRIVE;
     PRIVATE
          TYPE PRIVE IS RANGE -63 .. 63;
          FOR ETAT USE (ARRET => 0, MARCHE => 5);
     END P;
     USE P;

     TYPE DERIVE IS NEW PRIVE;
     FOR DERIVE'SIZE USE 7;

     TYPE REC IS
          RECORD
               N : INTEGER RANGE 0 .. 127 := 127;
          END RECORD;

     TYPE TAB_P IS ARRAY (1 .. 2) OF PTR_S;

     T  : TABLE_C := (ROUGE, VERT, BLEU);
     O  : OCTET := 100;
     F  : FIXE := 7.5;
     E  : ETAT := MARCHE;
     R  : REC;
     AP : TAB_P := (NEW STRING'("ABC"), NEW STRING'("DEFGH"));
     N  : INTEGER := IDENT_INT (0);

     PACKAGE BODY P IS
          FUNCTION VALEUR RETURN PRIVE IS
          BEGIN
               RETURN 42;
          END VALEUR;
     END P;

     PROCEDURE PEINDRE (C : COULEUR) IS
     BEGIN
          IF C /= NOIR THEN
               FAILED ("PEINDRE");
          END IF;
     END PEINDRE;

BEGIN
     TEST ("LEGAL106", "CLAUSES DE REPRESENTATION, LOT 106");

     PEINDRE (NOIR);
     IF T (3) /= BLEU OR COULEUR'POS (NOIR) /= 3 THEN
          FAILED ("ENUMERATION REPRESENTEE");
     END IF;
     IF COULEUR'SIZE /= 3 OR OCTET'SIZE /= 7 OR FIXE'SIZE /= 7 THEN
          FAILED ("TAILLES");
     END IF;
     IF O /= 100 OR F /= 7.5 OR E /= MARCHE THEN
          FAILED ("VALEURS");
     END IF;
     IF DERIVE'SIZE /= 7 THEN
          FAILED ("DERIVE D'UN PRIVE :" & INTEGER'IMAGE (DERIVE'SIZE));
     END IF;
     IF R.N'SIZE < 7 THEN
          FAILED ("COMPOSANT A SOUS-TYPE ANONYME");
     END IF;
     IF AP (1)'FIRST /= 1 OR AP (2)'LAST /= 5 OR AP (2)'LENGTH /= 5 THEN
          FAILED ("A (I)'FIRST, ACCES A UN TABLEAU");
     END IF;
     IF 2 ** N /= 1 OR 2 ** (N + 3) /= 8 THEN
          FAILED ("2 ** N");
     END IF;

     RESULT;
END LEGAL106;
