WITH REPORT; USE REPORT;
PROCEDURE GENINST8 IS
     -- LOT 65 : CONTROLES A L'INSTANCIATION (LRM 12.3.4, 3.9), GESTIONNAIRE
     -- D'UN CORPS DE PAQUETAGE, EXCEPTION PROPRE A CHAQUE INSTANCE.
     SUBTYPE CI IS INTEGER RANGE 1 .. IDENT_INT (3);
     COMPTE : INTEGER := 0;

     GENERIC
          TYPE FT IS ARRAY (CI RANGE <>) OF INTEGER;
     PACKAGE P IS
          E : EXCEPTION;
          PROCEDURE LEVER;
     END P;

     PACKAGE BODY P IS
          PROCEDURE LEVER IS BEGIN RAISE E; END LEVER;
     BEGIN
          COMPTE := COMPTE + 1;
          IF COMPTE = 2 THEN
               RAISE CONSTRAINT_ERROR;
          END IF;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => COMPTE := 10;
     END P;

BEGIN
     TEST ("GENINST8", "CONTROLES A L'INSTANCIATION, GESTIONNAIRE DE CORPS DE PAQUETAGE");

     FOR I IN 1 .. IDENT_INT (2) LOOP
          DECLARE
               SUBTYPE INT IS INTEGER RANGE I .. IDENT_INT (3);
               TYPE ARR IS ARRAY (INT RANGE <>) OF INTEGER;
          BEGIN
               DECLARE
                    PACKAGE NP IS NEW P (ARR);
               BEGIN
                    IF I /= 1 THEN
                         FAILED ("CONSTRAINT_ERROR NON LEVEE");
                    END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 1 THEN
                         FAILED ("CONSTRAINT_ERROR LEVEE A TORT");
                    END IF;
          END;
     END LOOP;

     DECLARE
          TYPE A3 IS ARRAY (CI RANGE <>) OF INTEGER;
          PACKAGE N1 IS NEW P (A3);
          PACKAGE N2 IS NEW P (A3);
     BEGIN
          IF COMPTE /= 11 THEN                -- 1 (NP), 10 (N1 : CE RATTRAPEE), 11 (N2)
               FAILED ("GESTIONNAIRE DU CORPS :" & INTEGER'IMAGE (COMPTE));
          END IF;
          BEGIN
               N1.LEVER;
               FAILED ("N1.E NON LEVEE");
          EXCEPTION
               WHEN N2.E => FAILED ("EXCEPTION PARTAGEE ENTRE INSTANCES");
               WHEN N1.E => NULL;
          END;
     END;

     BEGIN
          DECLARE
               GENERIC
               PROCEDURE G;
               PROCEDURE NG IS NEW G;         -- AVANT LE CORPS : PROGRAM_ERROR
               PROCEDURE G IS BEGIN NULL; END G;
          BEGIN
               FAILED ("PROGRAM_ERROR NON LEVEE");
          END;
     EXCEPTION
          WHEN PROGRAM_ERROR => NULL;
     END;
     RESULT;
END GENINST8;
