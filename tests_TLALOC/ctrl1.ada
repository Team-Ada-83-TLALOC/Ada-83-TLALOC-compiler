-- CTRL1 : lot 84, controles absents.
--   objet formel IN d'un type prive formel, actuel tableau contraint ;
--   allocateurs : designe scalaire a intervalle ecrit, designe tableau contraint ;
--   fonction qui atteint sa fin sans RETURN (LRM 6.5) ;
--   agregat positionnel de longueur fausse, cible contrainte dynamique ;
--   composant enumere a intervalle ecrit.
WITH REPORT; USE REPORT;
PROCEDURE CTRL1 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE ARR IS ARRAY (1 .. 2) OF INTEGER;
     TYPE UA IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE CA13 IS UA (1 .. 3);
     SUBTYPE CA24 IS UA (2 .. 4);
     TYPE A_CA24 IS ACCESS UA (2 .. 4);
     TYPE A_INT IS ACCESS INTEGER RANGE IDENT_INT (2) .. IDENT_INT (6);
     TYPE TC IS ARRAY (1 .. 3) OF COULEUR RANGE ROUGE .. VERT;
     SUBTYPE DYN IS UA (IDENT_INT (5) .. IDENT_INT (7));

     GENERIC
          TYPE T IS PRIVATE;
          C, D : T;
     PACKAGE G IS
          E : T := C;
          FUNCTION EGAUX RETURN BOOLEAN;
     END G;

     VA : A_CA24;
     VI : A_INT;
     VC : TC := (ROUGE, VERT, ROUGE);
     Y  : DYN := (OTHERS => 0);
     N  : INTEGER := 0;

     FUNCTION SANS_RETOUR (X : INTEGER) RETURN INTEGER IS
     BEGIN
          IF X > 100 THEN
               RETURN X;
          END IF;
     END SANS_RETOUR;

     FUNCTION HANDLER_SANS_RETOUR RETURN INTEGER IS
     BEGIN
          RAISE CONSTRAINT_ERROR;
          RETURN 0;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               N := N + 1;
     END HANDLER_SANS_RETOUR;

     PACKAGE BODY G IS
          FUNCTION EGAUX RETURN BOOLEAN IS
          BEGIN
               RETURN C = D;
          END EGAUX;
     END G;

BEGIN
     TEST ("CTRL1", "LOT 84 : CONTROLES ABSENTS");

     DECLARE
          PACKAGE NG IS NEW G (ARR, (2, 3), (4, 5));
     BEGIN
          IF NG.E /= (2, 3) OR NG.EGAUX THEN
               FAILED ("FORMEL IN, ACTUEL TABLEAU CONTRAINT");
          END IF;
     END;

     BEGIN
          VI := NEW INTEGER'(IDENT_INT (7));
          FAILED ("DESIGNE SCALAIRE : PAS D'EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          VI := NEW INTEGER'(IDENT_INT (4));
          IF VI.ALL /= 4 THEN
               FAILED ("DESIGNE SCALAIRE : VALEUR");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("DESIGNE SCALAIRE : CONSTRAINT_ERROR A TORT");
     END;

     BEGIN
          VA := NEW CA13;
          FAILED ("DESIGNE TABLEAU : PAS D'EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          VA := NEW CA24'(7, 8, 9);
          IF VA (3) /= 8 THEN
               FAILED ("DESIGNE TABLEAU : VALEUR");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("DESIGNE TABLEAU : CONSTRAINT_ERROR A TORT");
     END;

     BEGIN
          IF SANS_RETOUR (IDENT_INT (1)) = 0 THEN
               NULL;
          END IF;
          FAILED ("FIN DE FONCTION : PAS D'EXCEPTION");
     EXCEPTION
          WHEN PROGRAM_ERROR => NULL;
     END;
     IF SANS_RETOUR (IDENT_INT (200)) /= 200 THEN
          FAILED ("FIN DE FONCTION : VALEUR");
     END IF;
     BEGIN
          IF HANDLER_SANS_RETOUR = 0 THEN
               NULL;
          END IF;
          FAILED ("FIN DE HANDLER : PAS D'EXCEPTION");
     EXCEPTION
          WHEN PROGRAM_ERROR =>
               IF N /= 1 THEN
                    FAILED ("FIN DE HANDLER : HANDLER NON EXECUTE");
               END IF;
     END;

     BEGIN
          Y := (1, 2);
          FAILED ("LONGUEUR D'AGREGAT : PAS D'EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          Y := (1, 2, 3);
          IF Y (6) /= 2 THEN
               FAILED ("LONGUEUR D'AGREGAT : VALEUR");
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               FAILED ("LONGUEUR D'AGREGAT : CONSTRAINT_ERROR A TORT");
     END;

     BEGIN
          VC (IDENT_INT (2)) := COULEUR'VAL (IDENT_INT (2));
          FAILED ("COMPOSANT ENUMERE : PAS D'EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF VC (2) /= VERT THEN
          FAILED ("COMPOSANT ENUMERE : VALEUR");
     END IF;

     RESULT;
END CTRL1;
