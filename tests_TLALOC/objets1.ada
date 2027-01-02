-- Lot 7 bis : temoin de CODE /DEBUG, lu par gdb dans verifie_debug.sh. Un objet de chaque genre ; le programme
-- imprime 6. Les numeros de ligne 78 et 91 sont dans verifie_debug.sh.
PACKAGE OBJETS1_P IS
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE VECTEUR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE MATRICE IS ARRAY (1 .. 2, COULEUR) OF SHORT_INTEGER;
     TYPE NOEUD;
     TYPE LIEN IS ACCESS NOEUD;
     TYPE NOEUD IS
          RECORD
               VAL  : INTEGER;
               NOM  : STRING (1 .. 3);
               SUIV : LIEN;
          END RECORD;
     SUBTYPE TAILLE IS INTEGER RANGE 1 .. 8;
     TYPE TEXTE (N : TAILLE) IS
          RECORD
               S : STRING (1 .. N);
               K : INTEGER;
          END RECORD;
     TYPE FICHE (C : COULEUR) IS
          RECORD
               CASE C IS
                    WHEN ROUGE | BLEU => I : INTEGER;
                    WHEN OTHERS       => F : LONG_FLOAT;
               END CASE;
          END RECORD;
     TYPE MOT IS
          RECORD
               A : INTEGER RANGE 0 .. 7;
               B : BOOLEAN;
          END RECORD;
     FOR MOT USE
          RECORD
               A AT 0 RANGE 0 .. 2;
               B AT 0 RANGE 3 .. 3;
          END RECORD;
     TYPE PRIX IS DELTA 0.25 RANGE 0.0 .. 100.0;
     TYPE CHAINE IS ACCESS STRING;
     COMPTE : INTEGER := 7;
END OBJETS1_P;
WITH TEXT_IO, OBJETS1_P;
USE  OBJETS1_P;
PROCEDURE OBJETS1 IS
     FUNCTION FACT (N : INTEGER) RETURN INTEGER;
     PROCEDURE VOIR (ENTIER : IN OUT INTEGER; V : VECTEUR; T : TEXTE);
     FUNCTION FACT (N : INTEGER) RETURN INTEGER IS
          M : INTEGER := 10 * N;
          R : INTEGER := 1;
     BEGIN
          IF N > 1 THEN
               R := N * FACT (N - 1);
          ELSE
               M := M + 1;
          END IF;
          RETURN R;
     END FACT;
     PROCEDURE VOIR (ENTIER : IN OUT INTEGER; V : VECTEUR; T : TEXTE) IS
          C    : COULEUR     := VERT;
          CAR  : CHARACTER   := 'x';
          X    : LONG_FLOAT  := 2.5;
          P    : PRIX        := 1.75;
          W    : VECTEUR (-1 .. ENTIER) := (OTHERS => 4);
          M    : MATRICE     := ((1, 2, 3), (4, 5, 6));
          L    : LIEN        := NEW NOEUD'(5, "abc", NULL);
          S    : CHAINE      := NEW STRING'("hello");
          F1   : FICHE (BLEU) := (BLEU, 12);
          F2   : FICHE (VERT) := (VERT, 0.5);
          B    : MOT         := (A => 6, B => TRUE);
     BEGIN
          DECLARE
               INTERIEUR : BOOLEAN := C = VERT;
               AUTRE     : INTEGER RENAMES L.VAL;
          BEGIN
               FOR J IN 2 .. 3 LOOP
                    IF INTERIEUR THEN
                         ENTIER := ENTIER + J;
                         W (1) := AUTRE;
                    END IF;
               END LOOP;
               AUTRE := V (V'FIRST) + T.K + F1.I;
          END;
     END VOIR;
BEGIN
     DECLARE
          E : INTEGER := 1;
          T : TEXTE (4) := (4, "wxyz", 9);
     BEGIN
          VOIR (E, (3 => 30, 4 => 40), T);
          E := FACT (3);
          TEXT_IO.PUT_LINE (INTEGER'IMAGE (E));
     END;
END OBJETS1;
