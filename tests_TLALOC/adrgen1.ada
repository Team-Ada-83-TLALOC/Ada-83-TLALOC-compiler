WITH REPORT; USE REPORT;
WITH SYSTEM; USE SYSTEM;
WITH ADRGEN1_0; USE ADRGEN1_0;
PROCEDURE ADRGEN1 IS
     -- LOT 72 : CLAUSES D'ADRESSE GENERALES (LRM 13.5).  UN OBJET A CLAUSE
     -- D'ADRESSE EST DESIGNE PAR UNE CELLULE-ADRESSE : ENTIER, ENUMERE,
     -- BOOLEEN, CARACTERE, FLOTTANT, FIXE, ACCES, TABLEAU, CHAINE, RECORD ;
     -- VALEUR INITIALE ECRITE A TRAVERS LA CELLULE, VALEUR IMPLICITE (NULL,
     -- COMPOSANTS PAR DEFAUT) ; X'ADDRESS = ADRESSE DONNEE ; DEUX OBJETS A LA
     -- MEME ADRESSE ; PARAMETRE OUT ; NOM DEVELOPPE P.V ; DEREFERENCE P.C ;
     -- RECOUVREMENT D'UNE VARIABLE LOCALE (ANCIENNE FORME C8) ; INSTANCE.
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE FIX IS DELTA 0.125 RANGE -100.0 .. 100.0;
     TYPE CELL;
     TYPE PTR IS ACCESS CELL;
     TYPE CELL IS
          RECORD
               V : INTEGER;
               N : PTR;
          END RECORD;
     TYPE TAB IS ARRAY (1 .. 10) OF INTEGER;
     TYPE REC IS
          RECORD
               A : INTEGER := 11;
               B : CHARACTER := 'B';
          END RECORD;
     TYPE ATAB IS ACCESS TAB;

     I  : INTEGER := 5;                   FOR I  USE AT Z1'ADDRESS;
     J  : INTEGER;                        FOR J  USE AT Z1'ADDRESS;
     C  : COULEUR := VERT;                FOR C  USE AT Z2 (1)'ADDRESS;
     B  : BOOLEAN := TRUE;                FOR B  USE AT Z2 (2)'ADDRESS;
     CH : CHARACTER := 'X';               FOR CH USE AT Z2 (3)'ADDRESS;
     F  : FLOAT := 2.5;                   FOR F  USE AT Z2 (4)'ADDRESS;
     X  : FIX := 1.5;                     FOR X  USE AT Z2 (5)'ADDRESS;
     P  : PTR;                            FOR P  USE AT Z2 (6)'ADDRESS;
     T  : TAB := (OTHERS => 7);           FOR T  USE AT Z2 (10)'ADDRESS;
     S  : STRING (1 .. 5) := "ABCDE";     FOR S  USE AT Z2 (20)'ADDRESS;
     R  : REC;                            FOR R  USE AT Z2 (25)'ADDRESS;
     PA : ATAB := NEW TAB'(OTHERS => 1);  FOR PA USE AT Z2 (30)'ADDRESS;

     PROCEDURE SET (V : OUT INTEGER) IS
     BEGIN
          V := IDENT_INT (42);
     END SET;

     PROCEDURE DOUBLE (V : IN OUT FLOAT) IS
     BEGIN
          V := V * 2.0;
     END DOUBLE;

     GENERIC
          TYPE ELEM IS PRIVATE;
          VAL : ELEM;
     PACKAGE GEN IS
          OBJ : ELEM := VAL;
          FOR OBJ USE AT Z1 (40)'ADDRESS;
     END GEN;

BEGIN
     TEST ("ADRGEN1", "CLAUSES D'ADRESSE GENERALES (LOT 72)");

     IF I'ADDRESS /= Z1'ADDRESS OR ELSE J'ADDRESS /= Z1'ADDRESS THEN
          FAILED ("ADRESSE DE I OU J");
     END IF;
     IF I /= 5 OR ELSE J /= 5 THEN
          FAILED ("VALEUR INITIALE DE I VUE PAR J");
     END IF;
     J := IDENT_INT (9);
     IF I /= 9 THEN
          FAILED ("J ECRIT, I NE LE VOIT PAS");
     END IF;
     SET (I);
     IF I /= 42 OR ELSE J /= 42 THEN
          FAILED ("PARAMETRE OUT");
     END IF;

     IF C /= VERT OR ELSE C'ADDRESS /= Z2 (1)'ADDRESS THEN
          FAILED ("ENUMERE");
     END IF;
     C := COULEUR'VAL (IDENT_INT (2));
     IF COULEUR'POS (C) /= 2 THEN
          FAILED ("ENUMERE ECRIT");
     END IF;
     IF NOT B OR ELSE CH /= 'X' THEN
          FAILED ("BOOLEEN OU CARACTERE");
     END IF;
     B := IDENT_BOOL (FALSE);
     CH := IDENT_CHAR ('Y');
     IF B OR ELSE CH /= 'Y' OR ELSE CH'ADDRESS /= Z2 (3)'ADDRESS THEN
          FAILED ("BOOLEEN OU CARACTERE ECRIT");
     END IF;
     IF F /= 2.5 OR ELSE X /= 1.5 THEN
          FAILED ("FLOTTANT OU FIXE");
     END IF;
     DOUBLE (F);
     X := X * 3;
     IF F /= 5.0 OR ELSE X /= 4.5 OR ELSE X'ADDRESS /= Z2 (5)'ADDRESS THEN
          FAILED ("FLOTTANT OU FIXE ECRIT");
     END IF;

     IF P /= NULL THEN
          FAILED ("ACCES : NULL IMPLICITE");
     END IF;
     P := NEW CELL'(1, NULL);
     P.V := IDENT_INT (2);
     P.N := P;
     IF P.N.V /= 2 OR ELSE P.ALL /= (2, P) OR ELSE P'ADDRESS /= Z2 (6)'ADDRESS THEN
          FAILED ("ACCES ECRIT, DEREFERENCE");
     END IF;

     IF T /= (1 .. 10 => 7) OR ELSE T'ADDRESS /= Z2 (10)'ADDRESS THEN
          FAILED ("TABLEAU INITIAL");
     END IF;
     T (3) := IDENT_INT (4);
     T (5 .. 6) := (8, 9);
     IF T /= (7, 7, 4, 7, 8, 9, 7, 7, 7, 7) THEN
          FAILED ("TABLEAU ECRIT");
     END IF;
     IF S /= "ABCDE" THEN
          FAILED ("CHAINE INITIALE");
     END IF;
     S (2 .. 3) := "XY";
     IF S /= "AXYDE" OR ELSE S'ADDRESS /= Z2 (20)'ADDRESS THEN
          FAILED ("CHAINE ECRITE");
     END IF;
     IF R.A /= 11 OR ELSE R.B /= 'B' THEN
          FAILED ("RECORD : COMPOSANTS PAR DEFAUT");
     END IF;
     R := (IDENT_INT (12), 'C');
     IF R /= (12, 'C') OR ELSE R'ADDRESS /= Z2 (25)'ADDRESS THEN
          FAILED ("RECORD ECRIT");
     END IF;
     PA (2) := IDENT_INT (5);
     IF PA.ALL (2) /= 5 OR ELSE PA (1) /= 1 THEN
          FAILED ("ACCES A TABLEAU");
     END IF;

     ADRGEN1_0.COMPTEUR := IDENT_INT (0);
     INCR;
     INCR;
     IF COMPTEUR /= 2 OR ELSE ADRGEN1_0.COMPTEUR /= 2
       OR ELSE COMPTEUR'ADDRESS /= Z3'ADDRESS THEN
          FAILED ("VARIABLE DE PAQUETAGE");
     END IF;

     DECLARE
          N  : INTEGER;
          NA : INTEGER;
          FOR NA USE AT N'ADDRESS;
          V  : TAB;
          W  : TAB;
          FOR W USE AT V'ADDRESS;
     BEGIN
          N := IDENT_INT (3);
          V := (OTHERS => IDENT_INT (6));
          IF NA /= 3 OR ELSE W (4) /= 6 THEN
               FAILED ("RECOUVREMENT D'UNE VARIABLE LOCALE");
          END IF;
     END;

     DECLARE
          PACKAGE INST IS NEW GEN (INTEGER, 77);
          K : INTEGER;
          FOR K USE AT Z1 (40)'ADDRESS;
     BEGIN
          IF K /= 77 OR ELSE INST.OBJ'ADDRESS /= Z1 (40)'ADDRESS THEN
               FAILED ("INSTANCE");
          END IF;
     END;

     RESULT;
END ADRGEN1;
