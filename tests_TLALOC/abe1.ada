-- ABE1 : lot 85, acces avant elaboration (LRM 3.9).
--   appel d'une fonction declaree, avant l'elaboration de son corps :
--   valeur initiale d'un objet, corps de paquetage, valeur par defaut ;
--   apres l'elaboration du corps, l'appel passe ;
--   sous-programmes d'un paquetage generique instancie.
WITH REPORT; USE REPORT;
PROCEDURE ABE1 IS
     N : INTEGER := 0;
BEGIN
     TEST ("ABE1", "LOT 85 : ACCES AVANT ELABORATION");

     BEGIN
          DECLARE
               FUNCTION F (A : INTEGER) RETURN INTEGER;
               V : INTEGER := F (1);
               FUNCTION F (A : INTEGER) RETURN INTEGER IS
               BEGIN
                    RETURN A + IDENT_INT (1);
               END F;
          BEGIN
               FAILED ("VALEUR INITIALE : PAS D'EXCEPTION");
          END;
     EXCEPTION
          WHEN PROGRAM_ERROR => N := N + 1;
     END;

     DECLARE
          PACKAGE P IS
               FUNCTION G RETURN INTEGER;
               PROCEDURE ESSAI (R : OUT BOOLEAN);
          END P;
          PACKAGE BODY P IS
               PROCEDURE ESSAI (R : OUT BOOLEAN) IS
                    X : INTEGER;
               BEGIN
                    X := G;
                    R := FALSE;
               EXCEPTION
                    WHEN PROGRAM_ERROR => R := TRUE;
               END ESSAI;
               PACKAGE INTERNE IS
                    OK : BOOLEAN;
               END INTERNE;
               PACKAGE BODY INTERNE IS
               BEGIN
                    ESSAI (OK);
                    IF NOT OK THEN
                         FAILED ("CORPS DE PAQUETAGE : PAS D'EXCEPTION");
                    ELSE
                         N := N + 1;
                    END IF;
               END INTERNE;
               FUNCTION G RETURN INTEGER IS
               BEGIN
                    RETURN IDENT_INT (7);
               END G;
          END P;
     BEGIN
          IF P.G /= 7 THEN
               FAILED ("APRES ELABORATION : VALEUR");
          END IF;
     EXCEPTION
          WHEN PROGRAM_ERROR =>
               FAILED ("APRES ELABORATION : PROGRAM_ERROR A TORT");
     END;

     BEGIN
          DECLARE
               FUNCTION H RETURN INTEGER;
               PACKAGE Q IS
                    PROCEDURE DEFAUT (A : INTEGER := H);
               END Q;
               PACKAGE BODY Q IS
                    PROCEDURE DEFAUT (A : INTEGER := H) IS
                    BEGIN
                         NULL;
                    END DEFAUT;
               BEGIN
                    DEFAUT (2);
                    DEFAUT;
                    FAILED ("VALEUR PAR DEFAUT : PAS D'EXCEPTION");
               END Q;
               FUNCTION H RETURN INTEGER IS
               BEGIN
                    RETURN 1;
               END H;
          BEGIN
               NULL;
          END;
     EXCEPTION
          WHEN PROGRAM_ERROR => N := N + 1;
     END;

     DECLARE
          GENERIC
               TYPE T IS RANGE <>;
          PACKAGE G IS
               FUNCTION DOUBLE (X : T) RETURN T;
          END G;
          PACKAGE BODY G IS
               FUNCTION DOUBLE (X : T) RETURN T IS
               BEGIN
                    RETURN X + X;
               END DOUBLE;
          END G;
     BEGIN
          DECLARE
               PACKAGE NG IS NEW G (INTEGER);
          BEGIN
               IF NG.DOUBLE (IDENT_INT (21)) /= 42 THEN
                    FAILED ("INSTANCE : VALEUR");
               END IF;
          END;
     EXCEPTION
          WHEN PROGRAM_ERROR =>
               FAILED ("INSTANCE : PROGRAM_ERROR A TORT");
     END;

     IF N /= 3 THEN
          FAILED ("NOMBRE D'EXCEPTIONS :" & INTEGER'IMAGE (N));
     END IF;
     RESULT;
END ABE1;
