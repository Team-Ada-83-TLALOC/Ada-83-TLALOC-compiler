-- AGRCHK1 : lot 89.
--   affectation d'un agregat dont un composant sort de son sous-type (LRM 5.2) :
--   CONSTRAINT_ERROR et cible intacte, record et tableau, bornes statiques et
--   dynamiques ; valeur par defaut d'un composant de sous-type anonyme statique
--   controlee (LRM 3.2.1).
WITH REPORT; USE REPORT;
PROCEDURE AGRCHK1 IS
     SUBTYPE SMALL IS INTEGER RANGE 1 .. 10;
     SUBTYPE DSMALL IS INTEGER RANGE IDENT_INT (1) .. IDENT_INT (10);
     TYPE REC IS RECORD C1, C2 : SMALL; END RECORD;
     TYPE DREC IS RECORD C1, C2 : DSMALL; END RECORD;
     TYPE SHORT IS ARRAY (1 .. 3) OF SMALL;
     TYPE DSHORT IS ARRAY (1 .. 3) OF DSMALL;
     TYPE DEF IS RECORD A : INTEGER RANGE 1 .. 10 := IDENT_INT (0); END RECORD;
     N : INTEGER := 0;
     R : REC := (5, 3);
     DR : DREC := (5, 3);
     S : SHORT := (2, 3, 4);
     DS : DSHORT := (2, 3, 4);
BEGIN
     TEST ("AGRCHK1", "LOT 89 : AGREGATS CONTROLES AVANT ECRITURE, DEFAUT CONTROLE");

     BEGIN R := (10, 11); FAILED ("1");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN DR := (10, 11); FAILED ("2");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN S := (1, 2, 0); FAILED ("3");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN DS := (1, 2, 0); FAILED ("4");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE X : DEF; BEGIN IF X.A = 0 THEN FAILED ("5A"); END IF; FAILED ("5"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 5 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;
     IF R /= (5, 3) OR DR /= (5, 3) OR S /= (2, 3, 4) OR DS /= (2, 3, 4) THEN
          FAILED ("CIBLE MODIFIEE");
     END IF;

     RESULT;
END AGRCHK1;
