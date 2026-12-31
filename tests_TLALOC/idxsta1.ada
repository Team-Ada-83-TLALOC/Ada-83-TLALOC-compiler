WITH REPORT; USE REPORT;
PROCEDURE IDXSTA1 IS
     -- LOT 3 (BILAN) : INDEXATION D'UN TABLEAU A BORNES STATIQUES, BORNES ET PAS EMIS EN LITTERAUX.  LE CONTROLE
     -- D'INDICE (LRM 4.1.1) N'EST OTE QUE POUR UN PARAMETRE DE BOUCLE DONT L'INTERVALLE STATIQUE EST DANS LES BORNES.
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     TYPE PAIRE IS RECORD A : INTEGER; B : BOOLEAN; END RECORD;
     TYPE CUBE IS ARRAY (INTEGER RANGE -2 .. 3, COULEUR, CHARACTER RANGE 'A' .. 'C') OF INTEGER;
     TYPE LIGNE IS ARRAY (0 .. 4) OF PAIRE;
     TYPE TABLE IS ARRAY (COULEUR RANGE VERT .. NOIR) OF LIGNE;
     TYPE VEC IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE VEC5 IS VEC (1 .. 5);
     TYPE ACC IS ACCESS VEC5;
     TYPE BOITE IS RECORD T : VEC (-1 .. 1); M : TABLE; END RECORD;
     TROIS : CONSTANT := 3;
     C : CUBE;
     T : TABLE;
     V : VEC5 := (10, 20, 30, 40, 50);
     W : VEC (3 .. 7) := (13, 14, 15, 16, 17);
     A : ACC := NEW VEC5'(1, 2, 3, 4, 5);
     B : BOITE;
     Y : ARRAY (5 .. 6) OF VEC (2 .. 3);
     S : STRING (2 .. 4) := "XYZ";
     N, LEVEES : INTEGER := 0;

     PROCEDURE EGAL (X, ATTENDU : INTEGER; QUOI : STRING) IS
     BEGIN
          IF X /= ATTENDU THEN FAILED (QUOI & " :" & INTEGER'IMAGE (X)); END IF;
     END EGAL;

     FUNCTION F RETURN VEC5 IS
     BEGIN
          RETURN (5, 4, 3, 2, 1);
     END F;

     PROCEDURE DOUBLE (P : IN OUT VEC5) IS
     BEGIN
          FOR I IN P'RANGE LOOP P (I) := 2 * P (I); END LOOP;
          P (5) := P (5) + 1;
     END DOUBLE;
BEGIN
     TEST ("IDXSTA1", "INDEXATION DES TABLEAUX A BORNES STATIQUES");

     -- CHAQUE CASE A SA PLACE
     FOR I IN INTEGER RANGE -2 .. 3 LOOP FOR K IN COULEUR LOOP FOR L IN CHARACTER RANGE 'A' .. 'C' LOOP
          C (I, K, L) := I * 100 + COULEUR'POS (K) * 10 + CHARACTER'POS (L);
     END LOOP; END LOOP; END LOOP;
     FOR I IN REVERSE CUBE'RANGE LOOP FOR K IN CUBE'RANGE (2) LOOP FOR L IN CUBE'RANGE (3) LOOP
          IF C (I, K, L) /= I * 100 + COULEUR'POS (K) * 10 + CHARACTER'POS (L) THEN FAILED ("CUBE"); END IF;
     END LOOP; END LOOP; END LOOP;
     EGAL (C (-2, ROUGE, 'A'), -135, "PREMIERE CASE");
     EGAL (C (TROIS, NOIR, 'C'), 397, "DERNIERE CASE");
     EGAL (C (IDENT_INT (0), BLEU, 'B'), 86, "INDICES MELES");

     FOR K IN VERT .. NOIR LOOP FOR I IN 0 .. 4 LOOP
          T (K) (I) := (COULEUR'POS (K) * 10 + I, I > 2);
     END LOOP; END LOOP;
     B.M := T;
     EGAL (T (BLEU) (3).A, 23, "TABLE");
     EGAL (B.M (NOIR) (IDENT_INT (4)).A, 34, "TABLE EN COMPOSANT");
     IF T (VERT) (2).B OR NOT T (VERT) (3).B THEN FAILED ("BOOLEENS"); END IF;
     B.T (-1) := 7;  B.T (IDENT_INT (1)) := 9;  B.T (0) := 8;
     EGAL (B.T (-1) * 100 + B.T (0) * 10 + B.T (1), 789, "COMPOSANT");
     Y (5) := (52, 53);  Y (6) := (62, 63);
     EGAL (Y (IDENT_INT (6)) (2), 62, "TABLEAU DE TABLEAUX");

     DOUBLE (V);
     EGAL (V (1), 20, "PARAMETRE");  EGAL (V (IDENT_INT (5)), 101, "PARAMETRE, FIN");
     EGAL (A (4) + A.ALL (IDENT_INT (5)), 9, "ACCES");
     EGAL (F (2) * 10 + F (IDENT_INT (5)), 41, "RESULTAT DE FONCTION");
     IF S (2) /= 'X' OR S (IDENT_INT (4)) /= 'Z' THEN FAILED ("CHAINE"); END IF;

     -- UN OBJET RENOMMANT GARDE LES BORNES DE L'OBJET RENOMME (LRM 8.5)
     DECLARE
          R : VEC5 RENAMES W;
     BEGIN
          EGAL (R (3), 13, "RENOMMANT");  EGAL (R (7), 17, "RENOMMANT, FIN");
          N := 0;
          FOR I IN R'RANGE LOOP N := N + R (I); END LOOP;
          EGAL (N, 75, "RENOMMANT'RANGE");
          BEGIN
               N := 0;
               FOR I IN R'RANGE LOOP N := N + V (I); END LOOP;
               FAILED ("RENOMMANT'RANGE HORS DE V");
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;

     -- LE CONTROLE RESTE LA OU IL EST UTILE
     FOR K IN 1 .. 10 LOOP
          BEGIN
               CASE K IS
                    WHEN 1  => N := V (IDENT_INT (0));
                    WHEN 2  => N := V (IDENT_INT (6));
                    WHEN 3  => N := V (6);
                    WHEN 4  => FOR I IN 1 .. 6 LOOP N := V (I); END LOOP;
                    WHEN 5  => FOR I IN 1 .. 5 LOOP N := V (I + 1); END LOOP;
                    WHEN 6  => FOR I IN 1 .. IDENT_INT (6) LOOP N := V (I); END LOOP;
                    WHEN 7  => N := C (0, COULEUR'VAL (IDENT_INT (3)), IDENT_CHAR ('D'));
                    WHEN 8  => N := T (COULEUR'VAL (IDENT_INT (0))) (0).A;
                    WHEN 9  => N := A (IDENT_INT (6));
                    WHEN 10 => B.T (IDENT_INT (2)) := 0;
               END CASE;
               FAILED ("PAS D'EXCEPTION, CAS" & INTEGER'IMAGE (K));
          EXCEPTION
               WHEN CONSTRAINT_ERROR => LEVEES := LEVEES + 1;
               WHEN OTHERS => FAILED ("AUTRE EXCEPTION, CAS" & INTEGER'IMAGE (K));
          END;
     END LOOP;
     EGAL (LEVEES, 10, "EXCEPTIONS");

     RESULT;
END IDXSTA1;
