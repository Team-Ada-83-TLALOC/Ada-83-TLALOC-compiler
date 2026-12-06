WITH REPORT; USE REPORT;
PROCEDURE RECDYN2D1 IS
     -- Lot 55 : composants dynamiques multidimensionnels (descripteur a N dimensions).
     SUBTYPE INT IS INTEGER RANGE 1 .. 4;
     TYPE A2 IS ARRAY (INT RANGE <>, INT RANGE <>) OF INTEGER;
     SUBTYPE DINT IS INTEGER RANGE 0 .. 4;
     TYPE REC (D, E : DINT := 1) IS RECORD
          C : CHARACTER := 'C';
          U : A2 (1 .. D, E .. 3) := (1 .. D => (E .. 3 => IDENT_INT (7)));
          V : INTEGER := 5;
     END RECORD;
     TYPE A22 IS ARRAY (IDENT_INT (1) .. IDENT_INT (2), IDENT_INT (0) .. IDENT_INT (2)) OF INTEGER;
     TYPE A1 IS ARRAY (IDENT_INT (-1) .. IDENT_INT (1)) OF INTEGER;
     TYPE REG IS RECORD
          X : A1 := (OTHERS => IDENT_INT (1));
          Y : A22 := (OTHERS => (OTHERS => IDENT_INT (2)));
          Z : INTEGER := 9;
     END RECORD;
     L : REC (IDENT_INT (2), IDENT_INT (2));
     M : REC (3, 4);
     N : REC;
     G : REG;
     S : INTEGER := 0;
     PROCEDURE SOMME (T : A2; S : IN OUT INTEGER) IS
     BEGIN
          S := 0;
          FOR I IN T'RANGE (1) LOOP
               FOR J IN T'RANGE (2) LOOP
                    S := S + T (I, J);
               END LOOP;
          END LOOP;
     END SOMME;
BEGIN
     TEST ("RECDYN2D1", "COMPOSANTS DYNAMIQUES MULTIDIMENSIONNELS");
     IF L.U'FIRST (1) /= 1 OR L.U'LAST (1) /= 2 OR L.U'FIRST (2) /= 2 OR L.U'LAST (2) /= 3 THEN FAILED ("BORNES L"); END IF;
     IF M.U'LENGTH (1) /= 3 OR M.U'LENGTH (2) /= 0 THEN FAILED ("LONGUEURS M"); END IF;
     IF L.U (2, 3) /= 7 OR L.C /= 'C' OR L.V /= 5 THEN FAILED ("VALEURS IMPLICITES"); END IF;
     IF L.U /= ((7, 7), (7, 7)) THEN FAILED ("EGALITE AVEC UN AGREGAT"); END IF;
     L.U (1, 2) := 1;
     SOMME (L.U, S);
     IF S /= 22 OR L.V /= 5 THEN FAILED ("FORMEL, INDEXATION"); END IF;
     L := (2, 2, 'X', ((1, 2), (3, IDENT_INT (4))), 6);
     IF L.U (2, 2) /= 3 OR L.U (1, 3) /= 2 OR L.V /= 6 OR L.C /= 'X' THEN FAILED ("AGREGAT DE RECORD"); END IF;
     IF N.U'LAST (1) /= 1 OR N.U (1, 3) /= 7 THEN FAILED ("OBJET NON CONTRAINT"); END IF;
     N := L;
     IF N /= L OR N.D /= 2 OR N.U (2, 3) /= 4 THEN FAILED ("AFFECTATION A UN OBJET NON CONTRAINT"); END IF;
     BEGIN
          L := (IDENT_INT (2), 2, 'Y', (2 .. 3 => (2 .. 3 => 0)), 0);
          FAILED ("PAS D'EXCEPTION : BORNES DE L'AGREGAT (DIMENSION 1)");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          M := (3, 4, 'Y', (1 .. 3 => (IDENT_INT (1) .. IDENT_INT (0) => 0)), 0);
          FAILED ("PAS D'EXCEPTION : BORNES DE L'AGREGAT (DIMENSION 2)");
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF G.X /= (1, 1, 1) OR G.Y /= ((2, 2, 2), (2, 2, 2)) OR G.Z /= 9 THEN FAILED ("COMPOSANTS REGULIERS"); END IF;
     IF G.Y'FIRST (2) /= 0 OR G.Y (2, 2) /= 2 THEN FAILED ("COMPOSANT REGULIER 2-D"); END IF;
     G.Y (1, 0) := -1;
     IF G.Y /= ((-1, 2, 2), (2, 2, 2)) OR G.Z /= 9 THEN FAILED ("AFFECTATION D'UN COMPOSANT REGULIER"); END IF;
     RESULT;
END RECDYN2D1;
