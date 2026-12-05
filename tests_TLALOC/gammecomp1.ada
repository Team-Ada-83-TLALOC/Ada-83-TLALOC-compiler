-- GAMMECOMP1 : lot 91.
--   composant scalaire a intervalle dynamique (LRM 3.7, 3.3.2) : bornes
--   evaluees a l'elaboration du type, une fois par composant (A, B : ...),
--   controlees a l'affectation, dans un agregat et pour la valeur par defaut ;
--   intervalle compatible avec la marque ; contrainte de discriminant
--   independante controlee a l'elaboration de l'objet (c37213a).
WITH REPORT; USE REPORT;
PROCEDURE GAMMECOMP1 IS
     N : INTEGER := 0;
     FUNCTION F RETURN INTEGER IS
     BEGIN
          N := N + 1;
          RETURN N + 4;
     END F;
BEGIN
     TEST ("GAMMECOMP1", "LOT 91 : COMPOSANTS SCALAIRES A INTERVALLE DYNAMIQUE");
     DECLARE
          L : INTEGER := IDENT_INT (1);
          TYPE REC IS RECORD
               B : BOOLEAN RANGE (L > 0) .. TRUE := TRUE;
               I, J : INTEGER RANGE L .. F := 1;
          END RECORD;
          R : REC;
     BEGIN
          IF N /= 2 THEN
               FAILED ("BORNES : N =" & INTEGER'IMAGE (N));
          END IF;
          BEGIN
               R := (FALSE, 1, 1);
               FAILED ("AGREGAT B");
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
          BEGIN
               R.I := IDENT_INT (0);
               FAILED ("AFFECTATION I");
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
          R.J := IDENT_INT (6);
          IF R.J /= 6 THEN
               FAILED ("J");
          END IF;
     END;
     DECLARE
          SUBTYPE S IS INTEGER RANGE 1 .. 10;
     BEGIN
          DECLARE
               TYPE REC IS RECORD
                    A : S RANGE IDENT_INT (0) .. 5;
               END RECORD;
          BEGIN
               FAILED ("COMPATIBILITE : PAS DE CONSTRAINT_ERROR");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          SUBTYPE SM IS INTEGER RANGE 1 .. 10;
          TYPE D2 (A, B : SM) IS RECORD NULL; END RECORD;
     BEGIN
          DECLARE
               TYPE ENV (X : SM) IS RECORD
                    C : D2 (X, IDENT_INT (0));
               END RECORD;
               E : ENV (1);
          BEGIN
               FAILED ("DISCRIMINANT : PAS DE CONSTRAINT_ERROR");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END GAMMECOMP1;
