-- DISCAFF1 : lot 91.
--   affectation a un objet contraint a discriminants (LRM 5.2, 3.7.2) :
--   element de tableau de sous-type composant contraint ; formel generique
--   in out dont l'actuel est contraint ; formel d'un sous-type contraint passe
--   a un formel non contraint ('CONSTRAINED reste vrai) ; composant d'un record
--   de sous-type contraint passe en parametre.
WITH REPORT; USE REPORT;
PROCEDURE DISCAFF1 IS
     TYPE REC (D : INTEGER := 5) IS RECORD
          C : INTEGER := 0;
     END RECORD;
     SUBTYPE R6 IS REC (6);
     TYPE ARR IS ARRAY (1 .. 3) OF R6;
     TYPE ENV IS RECORD
          E : R6;
     END RECORD;
     A  : ARR;
     OC : R6;
     OU : REC;
     EN : ENV;
     GENERIC
          P : IN OUT REC;
     PROCEDURE GEN (CONTRAINT : BOOLEAN);
     PROCEDURE GEN (CONTRAINT : BOOLEAN) IS
     BEGIN
          P := (D => IDENT_INT (9), C => 1);
          IF CONTRAINT THEN
               FAILED ("GEN : PAS DE CONSTRAINT_ERROR");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               IF NOT CONTRAINT THEN
                    FAILED ("GEN : CONSTRAINT_ERROR");
               END IF;
     END GEN;
     PROCEDURE GC IS NEW GEN (OC);
     PROCEDURE GU IS NEW GEN (OU);
     PROCEDURE NC (P : IN OUT REC; ATTENDU : BOOLEAN) IS
     BEGIN
          IF P'CONSTRAINED /= ATTENDU THEN
               FAILED ("NC : 'CONSTRAINED");
          END IF;
     END NC;
     PROCEDURE PC (P : IN OUT R6) IS
     BEGIN
          NC (P, TRUE);
     END PC;
BEGIN
     TEST ("DISCAFF1", "LOT 91 : AFFECTATION A UN OBJET CONTRAINT A DISCRIMINANTS");
     BEGIN
          A (IDENT_INT (2)) := (D => IDENT_INT (7), C => 0);
          FAILED ("A (2) : PAS DE CONSTRAINT_ERROR");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     A (IDENT_INT (2)) := (D => IDENT_INT (6), C => 4);
     IF A (2).C /= 4 THEN
          FAILED ("A (2) : VALEUR");
     END IF;
     GC (TRUE);
     GU (FALSE);
     IF OU.D /= 9 THEN
          FAILED ("GU : DISCRIMINANT");
     END IF;
     OU := (D => 6, C => 0);
     PC (OU);
     PC (OC);
     PC (A (1));
     PC (EN.E);
     NC (EN.E, TRUE);
     NC (OU, FALSE);
     RESULT;
END DISCAFF1;
