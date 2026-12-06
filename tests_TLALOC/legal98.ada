-- LEGAL98 : lot 98.
--   Programme legal que les controles ajoutes au lot 98 doivent accepter :
--   goto (LRM 5.9) vers une etiquette de la meme suite ou d'une suite
--   englobante, y compris depuis une boucle et un bloc ; etiquettes de meme
--   nom dans deux corps differents (5.1) ; exit (5.7) d'une boucle nommee
--   englobante depuis une boucle interne et un bloc ; return (5.8) avec
--   expression dans une fonction, sans expression dans une procedure ;
--   parametre OUT (6.2) : discriminants, bornes et attributs FIRST, LAST,
--   LENGTH, RANGE, CONSTRAINED d'un formel non acces, ecriture d'un
--   composant, actuel OUT d'un appel ; attributs d'un formel IN OUT d'acces ;
--   expressions statiques (4.9) : nombres nommes, choix de case et de partie
--   variante (constantes, attributs de sous-types statiques, qualifications
--   statiques, intervalles), bornes de types.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL98 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     SUBTYPE CHAUDE IS COULEUR RANGE ROUGE .. VERT;
     TYPE PETIT IS RANGE 1 .. 10;
     SUBTYPE MINI IS PETIT RANGE 1 .. 3;
     C_BLEU : CONSTANT COULEUR := BLEU;
     C_SEPT : CONSTANT PETIT := PETIT'LAST - 3;
     N1     : CONSTANT := 4 * 25;
     N2     : CONSTANT := COULEUR'POS (NOIR) + MINI'POS (MINI'LAST);
     N3     : CONSTANT := 2.0 ** 3 * 0.5;
     N4     : CONSTANT := PETIT'POS (PETIT'(7)) - 1;
     TYPE ENTIER IS RANGE - N1 .. N1;
     TYPE FIXE IS DELTA 0.125 RANGE 0.0 .. N3;
     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE ENR (D : COULEUR := ROUGE) IS
          RECORD
               CASE D IS
                    WHEN CHAUDE      => I : INTEGER := 1;
                    WHEN C_BLEU      => F : FIXE := 1.5;
                    WHEN COULEUR'LAST => NULL;
               END CASE;
          END RECORD;
     TYPE ACC IS ACCESS TAB;
     TYPE COMPOSE (L : NATURAL := 2) IS
          RECORD
               T : TAB (1 .. L);
               N : INTEGER;
          END RECORD;

     N : INTEGER := 0;
     E1 : ENR (BLEU);
     E2 : ENR;
     T1 : TAB (5 .. 7);
     C1 : COMPOSE (3);
     B1 : BOOLEAN;
     A1 : ACC := NEW TAB'(1 => 40, 2 => 41);
     L1 : INTEGER;

     FUNCTION CLASSE (C : COULEUR; P : PETIT) RETURN INTEGER IS
          R : INTEGER := 0;
     BEGIN
          CASE C IS
               WHEN ROUGE | C_BLEU          => R := 1;
               WHEN COULEUR'SUCC (ROUGE)    => R := 2;
               WHEN COULEUR'LAST            => R := 3;
          END CASE;
          CASE P IS
               WHEN MINI                    => R := R + 10;
               WHEN 4 .. C_SEPT             => R := R + 20;
               WHEN PETIT'(8) | PETIT'LAST  => RETURN R + 30;
               WHEN OTHERS                  => NULL;
          END CASE;
          RETURN R;
     END CLASSE;

     PROCEDURE SAUTS (K : IN OUT INTEGER) IS
     BEGIN
          <<DEBUT>>
          K := K + 1;
          FOR I IN 1 .. 3 LOOP
               IF K < 3 THEN
                    GOTO DEBUT;
               END IF;
               DECLARE
               BEGIN
                    IF K = 3 THEN
                         K := 10;
                         GOTO FIN;
                    END IF;
               END;
          END LOOP;
          <<FIN>>
          IF K = 10 THEN
               RETURN;
          END IF;
          K := -1;
     END SAUTS;

     PROCEDURE AUTRES_SAUTS (K : IN OUT INTEGER) IS
     BEGIN
          GOTO DEBUT;
          K := -100;
          <<DEBUT>>
          EXTERNE :
          LOOP
               LOOP
                    K := K + 1;
                    EXIT EXTERNE WHEN K > 12;
                    BEGIN
                         EXIT WHEN K = 11;
                    END;
               END LOOP;
          END LOOP EXTERNE;
     END AUTRES_SAUTS;

     PROCEDURE SORTIE (E : OUT ENR; T : OUT TAB; C : OUT COMPOSE; B : OUT BOOLEAN) IS
          LOC : INTEGER;
     BEGIN
          IF E.D = BLEU THEN
               E.F := 2.5;
          ELSIF E.D IN CHAUDE THEN
               E.I := 5;
          END IF;
          FOR I IN T'RANGE LOOP
               T (I) := I;
          END LOOP;
          LOC := T'FIRST + T'LAST + T'LENGTH;
          C.N := C.T'LENGTH + C.L;
          FOR I IN C.T'RANGE LOOP
               C.T (I) := LOC;
          END LOOP;
          B := E'CONSTRAINED;
          T (T'FIRST) := 0;
     END SORTIE;

     PROCEDURE ECRIRE (X : OUT INTEGER) IS
     BEGIN
          X := 8;
     END ECRIRE;

     PROCEDURE RELAIS (X : OUT INTEGER) IS
     BEGIN
          ECRIRE (X);
     END RELAIS;

     PROCEDURE ACCES (A : IN OUT ACC; L : OUT INTEGER) IS
     BEGIN
          L := A'LENGTH + A (A'FIRST);
     END ACCES;


BEGIN
     TEST ("LEGAL98", "CONTROLES DU LOT 98 SUR UN PROGRAMME LEGAL");

     IF CLASSE (ROUGE, 2) /= 11 OR CLASSE (VERT, 5) /= 22 OR CLASSE (NOIR, 8) /= 33
        OR CLASSE (BLEU, 9) /= 1 OR N2 /= 6 OR N4 /= 6 OR ENTIER'LAST /= 100
     THEN
          FAILED ("STATIQUES");
     END IF;

     SAUTS (N);
     IF N /= 10 THEN
          FAILED ("GOTO : N =" & INTEGER'IMAGE (N));
     END IF;
     N := 0;
     AUTRES_SAUTS (N);
     IF N /= 13 THEN
          FAILED ("EXIT : N =" & INTEGER'IMAGE (N));
     END IF;

     SORTIE (E1, T1, C1, B1);
     IF E1.F /= 2.5 OR T1 /= (0, 6, 7) OR C1.N /= 6 OR C1.T /= (15, 15, 15) OR NOT B1 THEN
          FAILED ("PARAMETRES OUT (1)");
     END IF;
     SORTIE (E2, T1, C1, B1);
     IF E2.I /= 5 OR B1 THEN
          FAILED ("PARAMETRES OUT (2)");
     END IF;

     RELAIS (N);
     ACCES (A1, L1);
     IF N /= 8 OR L1 /= 42 THEN
          FAILED ("ACTUEL OUT, ACCES");
     END IF;

     RESULT;
END LEGAL98;
