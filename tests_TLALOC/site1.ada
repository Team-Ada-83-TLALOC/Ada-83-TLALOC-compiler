-- Lot 7 : verifie_debug.sh. Sous /DEBUG, l'exception non rattrapee de la fin est annoncee a la ligne 32 : celle
-- de la levee d'origine, et non celle du RAISE nu qui la relance.
WITH TEXT_IO;
PROCEDURE SITE1 IS
     TYPE VECTEUR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     V    : VECTEUR (1 .. 5) := (OTHERS => 0);

     GENERIC
          TYPE T IS PRIVATE;
     PACKAGE CELLULE IS
          PROCEDURE ECRIRE (X : T; RANG : INTEGER);
     END CELLULE;

     PROCEDURE ZERO (N : INTEGER) IS
     BEGIN
          V (1) := 1 / N;
     END ZERO;

     PROCEDURE LIRE (I : INTEGER) IS
     BEGIN
          TEXT_IO.PUT_LINE (INTEGER'IMAGE (V (I)));
     EXCEPTION
          WHEN NUMERIC_ERROR => TEXT_IO.PUT_LINE ("JAMAIS");
     END LIRE;

     PACKAGE BODY CELLULE IS
          C    : ARRAY (1 .. 3) OF T;
          PROCEDURE ECRIRE (X : T; RANG : INTEGER) IS
          BEGIN
               LIRE (RANG + 3);
               -- HORS DES BORNES :
               C (RANG) := X;
          END ECRIRE;
     END CELLULE;

     PACKAGE C IS NEW CELLULE (INTEGER);
BEGIN
     BEGIN
          ZERO (0);
     EXCEPTION
          WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => TEXT_IO.PUT_LINE ("DIVISION");
     END;
     C.ECRIRE (7, 2);
     BEGIN
          C.ECRIRE (7, 0);
          C.ECRIRE (7, 4);
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               TEXT_IO.PUT_LINE ("RELANCEE");
               RAISE;
     END;
END SITE1;
