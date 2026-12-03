-- LOT 79 : OBJET DESIGNE PAR UN NOM SELECTIONNE D'ACCES, EN CONTEXTE ADRESSE
-- (X.H.C, H COMPOSANT, VARIABLE OU CONSTANTE DE PAQUETAGE, SUR UN OU DEUX
-- NIVEAUX) : INDEXATION, TRANCHE, AFFECTATION DE COMPOSANT, ATTRIBUTS,
-- PARAMETRE IN OUT
WITH REPORT; USE REPORT;
PROCEDURE ACCSEL3 IS
     TYPE TAB IS ARRAY (1 .. 6) OF INTEGER;
     TYPE NOEUD;
     TYPE ACC_NOEUD IS ACCESS NOEUD;
     TYPE NOEUD IS RECORD
          VAL  : INTEGER := 0;
          A    : TAB := (OTHERS => 0);
          S    : STRING (1 .. 4);
          SUIV : ACC_NOEUD;
     END RECORD;
     TYPE BOITE IS RECORD
          K : INTEGER := 7;
          H : ACC_NOEUD;
     END RECORD;

     PACKAGE PK IS
          G : ACC_NOEUD := NEW NOEUD;
          C : CONSTANT ACC_NOEUD := NEW NOEUD;
     END PK;

     B : BOITE;
     P : ACC_NOEUD;

     PROCEDURE INCR (X : IN OUT INTEGER) IS
     BEGIN
          X := X + 1;
     END INCR;

     PROCEDURE REMPLIR (T : IN OUT TAB) IS
     BEGIN
          FOR I IN T'RANGE LOOP
               T (I) := I * 10;
          END LOOP;
     END REMPLIR;
BEGIN
     TEST ("ACCSEL3", "X.H.C EN CONTEXTE ADRESSE, H D'ACCES");

     B.H := NEW NOEUD;
     B.H.S := "ABCD";
     B.H.A (IDENT_INT (2)) := 22;
     B.H.A (3 .. 4) := (33, 44);
     B.H.S (2) := 'Z';
     B.H.VAL := 5;
     INCR (B.H.VAL);
     INCR (B.H.A (1));
     IF B.H.VAL /= 6 OR B.H.A /= (1, 22, 33, 44, 0, 0) THEN
          FAILED ("B.H");
     END IF;
     IF B.H.S /= "AZCD" OR B.H.S (1 .. 2) /= "AZ" THEN
          FAILED ("B.H.S");
     END IF;
     IF B.H.A'FIRST /= 1 OR B.H.A'LAST /= 6 OR B.H.A'LENGTH /= 6 THEN
          FAILED ("B.H.A'ATTRIBUTS");
     END IF;

     B.H.SUIV := NEW NOEUD;
     B.H.SUIV.A (6) := 66;
     REMPLIR (B.H.SUIV.A);
     B.H.SUIV.A (6) := B.H.SUIV.A (6) + B.H.A (4);
     IF B.H.SUIV.A /= (10, 20, 30, 40, 50, 104) THEN
          FAILED ("B.H.SUIV.A");
     END IF;

     PK.G.S := "ABCD";
     PK.G.A (5) := 55;
     PK.C.A (6) := 66;
     PK.G.S (4) := 'W';
     IF PK.G.A (IDENT_INT (5)) /= 55 OR PK.C.A (6) /= 66 OR PK.G.S /= "ABCW" THEN
          FAILED ("PK.G, PK.C");
     END IF;

     P := B.H;
     IF P.A (2) /= 22 OR P.SUIV.A (2) /= 20 THEN
          FAILED ("PARTAGE");
     END IF;

     FOR I IN B.H.SUIV.A'RANGE LOOP
          B.H.SUIV.A (I) := B.H.SUIV.A (I) - I * 10;
     END LOOP;
     IF B.H.SUIV.A /= (0, 0, 0, 0, 0, 44) THEN
          FAILED ("BOUCLE");
     END IF;

     RESULT;
END ACCSEL3;
