WITH REPORT; USE REPORT;
PROCEDURE D6FIN1 IS
     -- Lot 53 : fin de la dette D6.
     TYPE IDX IS (F, G, H, I);
     CNT : ARRAY (IDX) OF INTEGER := (IDX => 0);
     SUBTYPE SINT IS INTEGER RANGE 1 .. 8;
     TYPE T0 IS ARRAY (SINT RANGE <>, SINT RANGE <>) OF INTEGER;
     TYPE MT IS ARRAY (POSITIVE RANGE <>, POSITIVE RANGE <>) OF INTEGER;
     SUBTYPE MS IS MT (1 .. 2, 1 .. 3);
     TYPE RT IS RECORD
          C : CHARACTER;
          A : MS;
          B : MT (1 .. 3, 2 .. 3);
     END RECORD;
     TYPE T1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE T2 IS ARRAY (1 .. 2) OF T1 (2 .. 3);
     C2 : T0 (1 .. 4, 1 .. 3);
     R : RT := ('X', ((1, 2, 3), (4, 5, 6)), (1 .. 3 => (2 .. 3 => IDENT_INT (0))));
     A : T2;
     S : INTEGER := 0;
     FUNCTION CALC (X : IDX; V : INTEGER) RETURN INTEGER IS
     BEGIN
          CNT (X) := CNT (X) + 1;
          RETURN IDENT_INT (V);
     END CALC;
     PROCEDURE SOMME (M : MT; S : IN OUT INTEGER) IS
     BEGIN
          S := 0;
          FOR K IN M'RANGE (1) LOOP
               FOR L IN M'RANGE (2) LOOP
                    S := S + M (K, L);
               END LOOP;
          END LOOP;
     END SOMME;
     PROCEDURE REMPLIR (M : OUT MT) IS
     BEGIN
          FOR K IN M'RANGE (1) LOOP
               FOR L IN M'RANGE (2) LOOP
                    M (K, L) := 10 * K + L;
               END LOOP;
          END LOOP;
     END REMPLIR;
BEGIN
     TEST ("D6FIN1", "FIN DE LA DETTE D6 : SOUS-AGREGATS REPETES, COMPOSANTS 2-D, TABLEAUX DE TABLEAUX");

     -- 1. Choix d'un sous-agregat repete : evalues une seule fois (LRM 4.3.2, c43207c).
     C2 := (CALC (F, 1) .. CALC (G, 4) => (CALC (H, 1) .. CALC (I, 3) => 2));
     IF CNT /= (1, 1, 1, 1) THEN FAILED ("1 : NOMBRE D'EVALUATIONS (INTERVALLE)"); END IF;
     IF C2 /= (1 .. 4 => (1 .. 3 => 2)) THEN FAILED ("1 : VALEURS (INTERVALLE)"); END IF;
     CNT := (IDX => 0);
     C2 := ((0, 0, 0), OTHERS => (CALC (H, 1) .. CALC (I, 3) => 8));
     IF CNT /= (0, 0, 1, 1) THEN FAILED ("1 : NOMBRE D'EVALUATIONS (OTHERS)"); END IF;
     IF C2 /= ((0, 0, 0), (8, 8, 8), (8, 8, 8), (8, 8, 8)) THEN FAILED ("1 : VALEURS (OTHERS)"); END IF;
     CNT := (IDX => 0);
     IF C2 /= (1 => (0, 0, 0), 2 .. 4 => (CALC (H, 1) .. CALC (I, 3) => 8)) THEN
          FAILED ("1 : OPERANDE");
     END IF;
     IF CNT (H) /= 1 OR CNT (I) /= 1 THEN FAILED ("1 : NOMBRE D'EVALUATIONS (OPERANDE)"); END IF;
     BEGIN
          C2 := (1 .. 4 => (CALC (H, 2) .. CALC (I, 5) => 0));
          FAILED ("1 : PAS D'EXCEPTION, LONGUEUR");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;

     -- 2. Composant de record a deux dimensions (c64109b).
     IF R.A /= ((1, 2, 3), (4, 5, 6)) THEN FAILED ("2 : EGALITE NOMME"); END IF;
     IF R.B /= (1 .. 3 => (0, 0)) THEN FAILED ("2 : EGALITE ANONYME"); END IF;
     IF R.A (2, 3) /= 6 OR R.A (1, 2) /= 2 THEN FAILED ("2 : INDEXATION"); END IF;
     SOMME (R.A, S);
     IF S /= 21 THEN FAILED ("2 : ACTUEL IN"); END IF;
     REMPLIR (R.A);
     IF R.A /= ((11, 12, 13), (21, 22, 23)) OR R.A (2, 1) /= 21 THEN FAILED ("2 : ACTUEL OUT"); END IF;
     REMPLIR (R.B);
     IF R.B (3, 3) /= 33 OR R.B /= ((12, 13), (22, 23), (32, 33)) THEN FAILED ("2 : ACTUEL OUT ANONYME"); END IF;
     R.A (1, 1) := 0;
     IF R.A (1, 1) /= 0 OR R.C /= 'X' THEN FAILED ("2 : AFFECTATION D'UN COMPOSANT"); END IF;
     BEGIN
          R.A (IDENT_INT (3), 1) := 0;
          FAILED ("2 : PAS D'EXCEPTION, INDICE");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;

     -- 3. Tableau de tableaux : X (I) (J), agregat positionnel.
     A := ((5, 6), (7, IDENT_INT (8)));
     IF A /= ((5, 6), (7, 8)) THEN FAILED ("3 : EGALITE POSITIONNELLE"); END IF;
     IF A (1) (2) /= 5 OR A (2) (3) /= 8 THEN FAILED ("3 : A (I) (J)"); END IF;
     A (2) (2) := 70;
     IF A (2) /= (70, 8) OR A (1) /= (5, 6) THEN FAILED ("3 : A (2) (2) := 70"); END IF;
     BEGIN
          A (IDENT_INT (1)) (IDENT_INT (4)) := 0;
          FAILED ("3 : PAS D'EXCEPTION, INDICE 4");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END D6FIN1;
