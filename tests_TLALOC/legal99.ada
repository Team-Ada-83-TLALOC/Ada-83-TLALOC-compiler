-- LEGAL99 : lot 99.
--   Programme legal que les controles ajoutes au lot 99 doivent accepter :
--   types prives formels sans discriminants (LRM 12.3.2, AI-00037) servant
--   a une variable, a un composant, a un allocateur, au parent d'un type
--   prive, instancies avec des actuels contraints ou a discriminants par
--   defaut, y compris par un generique declare dans une instance ; actuel
--   non contraint pour un formel qui ne sert qu'a des constantes ; composant
--   d'un formel tableau et designe d'un formel acces (12.3.4, 12.3.5) ;
--   others d'un agregat tableau dans un contexte contraint (4.3.2) : objet,
--   affectation, qualification, parametre, resultat, avec des choix nommes
--   pour le resultat et le parametre seulement ; choix nul seul ; renommage d'un
--   formel tableau non contraint (expanseur).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL99 IS

     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE DREC (D : PETIT := 2) IS
          RECORD
               C : STRING (1 .. D);
          END RECORD;
     TYPE REC (D : INTEGER) IS
          RECORD
               NULL;
          END RECORD;
     SUBTYPE CREC IS REC (3);
     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE PARCOUL IS ARRAY (COULEUR) OF INTEGER;
     TYPE ATAB IS ACCESS TAB;
     TYPE ATAB3 IS ACCESS TAB3;
     SUBTYPE I2 IS INTEGER RANGE 1 .. 2;
     TYPE ACREC IS ARRAY (I2) OF CREC;
     C3  : CREC;
     T3  : TAB3 := (10, OTHERS => 0);
     PC  : PARCOUL := (OTHERS => 4);
     N   : INTEGER := 0;
     VIDE : CONSTANT TAB := (1 .. 0 => 0);

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     PACKAGE UTILISE IS
          TYPE ACC_T IS ACCESS T;
          TYPE ENR IS
               RECORD
                    C : T;
               END RECORD;
          TYPE ARR IS ARRAY (1 .. 2) OF T;
          X : T := V0;
          Q : ACC_T := NEW T;
          E : ENR;
          A : ARR := (V0, V0);
          PACKAGE PRIV IS
               TYPE PT IS PRIVATE;
          PRIVATE
               TYPE PT IS NEW T;
          END PRIV;
     END UTILISE;

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     FUNCTION CONSTANTE RETURN T;

     FUNCTION CONSTANTE RETURN T IS
          K : CONSTANT T := V0;
     BEGIN
          RETURN K;
     END CONSTANTE;

     GENERIC
          TYPE TO IS PRIVATE;
     PACKAGE EXTERNE IS
          GENERIC
               TYPE TI IS PRIVATE;
          PACKAGE INTERNE IS
               Y : TI;
          END INTERNE;
     END EXTERNE;

     GENERIC
          TYPE E IS PRIVATE;
          TYPE FT IS ARRAY (I2) OF E;
          TYPE FA IS ACCESS TAB3;
     PACKAGE CORRESPOND IS
          L : CONSTANT INTEGER := FT'LENGTH;
     END CORRESPOND;

     PACKAGE U1 IS NEW UTILISE (INTEGER, 5);
     PACKAGE U2 IS NEW UTILISE (CREC, C3);
     PACKAGE U3 IS NEW UTILISE (DREC, (2, "AB"));
     PACKAGE U4 IS NEW UTILISE (TAB3, (7, 8, 9));
     FUNCTION F1 IS NEW CONSTANTE (TAB, (1, 2, 3, 4));
     FUNCTION F2 IS NEW CONSTANTE (STRING, "ABC");
     PACKAGE EX IS NEW EXTERNE (INTEGER);
     PACKAGE IN1 IS NEW EX.INTERNE (DREC);
     PACKAGE P1 IS NEW CORRESPOND (CREC, ACREC, ATAB3);

     FUNCTION SOMME (X : TAB3) RETURN INTEGER IS
     BEGIN
          RETURN X (1) + X (2) + X (3);
     END SOMME;

     FUNCTION INIT RETURN PARCOUL IS
     BEGIN
          RETURN (VERT => 2, OTHERS => 1);
     END INIT;

     PROCEDURE MARQUE (T : IN OUT TAB) IS
          R : TAB RENAMES T;
     BEGIN
          R (R'LAST) := R'FIRST + R'LENGTH;
     END MARQUE;

BEGIN
     TEST ("LEGAL99", "CONTROLES DU LOT 99 SUR UN PROGRAMME LEGAL");

     IF U1.X /= 5 OR U4.A (2) /= (7, 8, 9)
        OR F1 /= (1, 2, 3, 4) OR P1.L /= 2 OR F2 /= "ABC" OR IN1.Y.D /= 2
     THEN
          FAILED ("GENERIQUES");
     END IF;

     T3 := (1, 20, OTHERS => 1);
     N := SOMME ((3 => 5, OTHERS => 2)) + SOMME (TAB3'(OTHERS => 1));
     PC := INIT;
     IF T3 /= (1, 20, 1) OR N /= 12 OR PC /= (1, 2, 1) THEN
          FAILED ("OTHERS");
     END IF;

     T3 := (4, 5, 6);
     MARQUE (T3);
     IF T3 /= (4, 5, 4) OR VIDE'LENGTH /= 0 THEN
          FAILED ("RENOMMAGE : " & INTEGER'IMAGE (T3 (3)));
     END IF;

     RESULT;
END LEGAL99;
