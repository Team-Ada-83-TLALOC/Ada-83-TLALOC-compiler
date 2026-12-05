-- DISCINIT1 : lot 91.
--   valeur initiale d'un objet de sous-type contraint a discriminants (LRM
--   3.2.1, 3.7.2) : agregat dont les discriminants different (constante,
--   variable, contrainte dynamique, sous-type prive contraint, constante
--   differee) ; valeurs justes acceptees ; valeur par defaut d'un composant
--   tableau, sans glissement (LRM 3.7), statique ou dependant d'un discriminant.
WITH REPORT; USE REPORT;
PROCEDURE DISCINIT1 IS
     TYPE REC (D : INTEGER) IS RECORD NULL; END RECORD;
     SUBTYPE R5 IS REC (IDENT_INT (5));
     C : CONSTANT STRING (2 .. 4) := "XYZ";
     PACKAGE P IS
          TYPE PR (D : INTEGER := 0) IS PRIVATE;
          SUBTYPE PR1 IS PR (IDENT_INT (1));
          K : CONSTANT PR1;
     PRIVATE
          TYPE PR (D : INTEGER := 0) IS RECORD NULL; END RECORD;
          K : CONSTANT PR1 := (D => IDENT_INT (1));
     END P;
     PROCEDURE ESSAI (K : INTEGER) IS
     BEGIN
          CASE K IS
               WHEN 1 => DECLARE X : CONSTANT R5 := (D => IDENT_INT (6)); BEGIN NULL; END;
               WHEN 2 => DECLARE X : R5 := (D => IDENT_INT (4)); BEGIN NULL; END;
               WHEN 3 => DECLARE X : CONSTANT REC (IDENT_INT (2)) := (D => 3); BEGIN NULL; END;
               WHEN 4 => DECLARE X : CONSTANT P.PR (IDENT_INT (0)) := P.K; BEGIN NULL; END;
               WHEN 5 =>
                    DECLARE
                         TYPE T IS RECORD
                              S : STRING (1 .. 3) := C;
                         END RECORD;
                         X : T;
                    BEGIN
                         NULL;
                    END;
               WHEN 6 =>
                    DECLARE
                         TYPE T (N : INTEGER) IS RECORD
                              S : STRING (1 .. N) := C;
                         END RECORD;
                         X : T (3);
                    BEGIN
                         NULL;
                    END;
               WHEN OTHERS => NULL;
          END CASE;
          FAILED ("PAS DE CONSTRAINT_ERROR - " & INTEGER'IMAGE (K));
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END ESSAI;
BEGIN
     TEST ("DISCINIT1", "LOT 91 : VALEUR INITIALE D'UN OBJET CONTRAINT");
     FOR K IN 1 .. 6 LOOP
          ESSAI (K);
     END LOOP;
     DECLARE
          X : CONSTANT R5 := (D => IDENT_INT (5));
          Y : P.PR1 := P.K;
          TYPE T IS RECORD
               S : STRING (2 .. 4) := C;
          END RECORD;
          Z : T;
     BEGIN
          IF X.D /= 5 THEN FAILED ("X"); END IF;
          IF Y.D /= 1 THEN FAILED ("Y"); END IF;
          IF Z.S /= "XYZ" THEN FAILED ("Z"); END IF;
     END;
     RESULT;
END DISCINIT1;
