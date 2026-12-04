-- VALEUR1 : lot 87.
--   T'VALUE entier selon la syntaxe d'un litteral (LRM 3.5.5, 2.4) : signe,
--   exposant, base 2 .. 16, delimiteur ':' , soulignes ; formes illicites ->
--   CONSTRAINT_ERROR ; resultat du type de base (pas de controle du sous-type) ;
--   T'WIDTH d'un sous-type entier a bornes dynamiques, et d'un intervalle nul.
WITH REPORT; USE REPORT;
PROCEDURE VALEUR1 IS
     TYPE NEWINT IS NEW INTEGER;
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     N : INTEGER := 0;
     PROCEDURE MAUVAIS (S : STRING) IS
     BEGIN
          IF INTEGER'VALUE (S) = 0 THEN NULL; END IF;
          FAILED ("PAS D'EXCEPTION : " & S);
     EXCEPTION
          WHEN CONSTRAINT_ERROR => N := N + 1;
     END MAUVAIS;
BEGIN
     TEST ("VALEUR1", "LOT 87 : 'VALUE ET 'WIDTH DES ENTIERS");

     IF NEWINT'VALUE (" -001E2 ") /= -100 THEN FAILED ("-001E2"); END IF;
     IF INTEGER'VALUE ("3_45") /= 345 THEN FAILED ("3_45"); END IF;
     IF NEWINT'VALUE ("-2#1111_1111#") /= -255 THEN FAILED ("BASE 2"); END IF;
     IF INTEGER'VALUE (IDENT_STR ("16#FF#")) /= 255 THEN FAILED ("BASE 16"); END IF;
     IF INTEGER'VALUE ("16:ff:") /= 255 THEN FAILED ("DEUX-POINTS"); END IF;
     IF NEWINT'VALUE ("  -16#E#E1") /= -224 THEN FAILED ("EXPOSANT BASE"); END IF;
     IF INTEGER'VALUE ("+7e+2") /= 700 THEN FAILED ("+7e+2"); END IF;
     IF PETIT'VALUE (IDENT_STR ("-500")) /= -500 THEN FAILED ("SOUS-TYPE"); END IF;

     MAUVAIS ("5/0");      MAUVAIS ("1.0");     MAUVAIS ("2__44");
     MAUVAIS ("_244");     MAUVAIS ("244_");    MAUVAIS ("244_E1");
     MAUVAIS ("244E_1");   MAUVAIS ("16#_FF#"); MAUVAIS ("1E-0");
     MAUVAIS ("244.");     MAUVAIS ("8#811#");  MAUVAIS ("1#000#");
     MAUVAIS ("17#0#");    MAUVAIS ("8#666");   MAUVAIS ("16:FF#");
     MAUVAIS (ASCII.HT & "244");                MAUVAIS ("");
     IF N /= 17 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     DECLARE
          SUBTYPE DYN IS INTEGER RANGE IDENT_INT (224) .. IDENT_INT (255);
          SUBTYPE NEG IS INTEGER RANGE IDENT_INT (-1000) .. IDENT_INT (5);
          SUBTYPE VIDE IS INTEGER RANGE IDENT_INT (255) .. IDENT_INT (224);
     BEGIN
          IF DYN'WIDTH /= 4 THEN FAILED ("DYN'WIDTH"); END IF;
          IF NEG'WIDTH /= 5 THEN FAILED ("NEG'WIDTH"); END IF;
          IF VIDE'WIDTH /= 0 THEN FAILED ("VIDE'WIDTH"); END IF;
     END;

     RESULT;
END VALEUR1;
