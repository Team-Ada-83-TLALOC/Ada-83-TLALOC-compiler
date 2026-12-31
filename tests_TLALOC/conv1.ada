WITH REPORT; USE REPORT;
PROCEDURE CONV1 IS
     -- LOT 2 BIS (BILAN) : UNE CONVERSION VERS UN TYPE QUI EST SON PROPRE TYPE DE BASE LEVE HORS DE CELUI-CI (LRM 4.6) ;
     -- UNE EXPRESSION STATIQUE DONT SEUL LE RESULTAT TIENT DANS LE TYPE DE BASE REND CE RESULTAT (LRM 11.6(6)).
     TYPE LONG IS RANGE -16#7FFF_FFFF_FFFF_FFFF# - 1 .. 16#7FFF_FFFF_FFFF_FFFF#;
     TYPE MOT IS RANGE -32768 .. 32767;
     TYPE NOUVEAU IS NEW INTEGER;
     TYPE REEL IS DIGITS 15;
     N       : CONSTANT := 32768;
     L       : LONG;
     I       : INTEGER;
     M       : MOT;
     R       : REEL;
     LEVEES  : INTEGER := 0;

     FUNCTION ID (V : LONG) RETURN LONG IS
     BEGIN
          IF EQUAL (3, 3) THEN RETURN V; END IF;
          RETURN 0;
     END ID;

     PROCEDURE EGAL (V, ATTENDU : LONG; QUOI : STRING) IS
     BEGIN
          IF V /= ATTENDU THEN FAILED (QUOI & " :" & LONG'IMAGE (V)); END IF;
     END EGAL;

     PROCEDURE AJOUTE (V : IN OUT INTEGER) IS
     BEGIN
          V := V + 1;
     END AJOUTE;

     PROCEDURE GRANDIT (V : IN OUT LONG) IS
     BEGIN
          V := V + 2_147_483_648;
     END GRANDIT;

     GENERIC
          TYPE T IS RANGE <>;
     FUNCTION VERS_INTEGER (V : T) RETURN INTEGER;

     FUNCTION VERS_INTEGER (V : T) RETURN INTEGER IS
     BEGIN
          RETURN INTEGER (V);
     END VERS_INTEGER;

     FUNCTION DE_LONG IS NEW VERS_INTEGER (LONG);
     FUNCTION DE_MOT  IS NEW VERS_INTEGER (MOT);
BEGIN
     TEST ("CONV1", "CONVERSIONS HORS DU TYPE DE BASE, ET -32768 POUR RANGE -32768 .. 32767");

     -- LES BORNES PASSENT
     L := ID (2_147_483_647);     EGAL (LONG (INTEGER (L)), 2_147_483_647, "INTEGER'LAST");
     L := ID (-2_147_483_648);    EGAL (LONG (INTEGER (L)), -2_147_483_648, "INTEGER'FIRST");
     EGAL (LONG (NOUVEAU (L)), -2_147_483_648, "NOUVEAU'FIRST");
     EGAL (LONG (DE_LONG (L)), -2_147_483_648, "GENERIQUE");
     EGAL (LONG (DE_MOT (-5)), -5, "GENERIQUE, MOT");
     R := 2_147_483_647.25;       EGAL (LONG (INTEGER (R)), 2_147_483_647, "REEL");

     -- AU DELA, CONSTRAINT_ERROR
     FOR K IN 1 .. 11 LOOP
          BEGIN
               CASE K IS
                    WHEN 1  => L := ID (2_147_483_648);          I := INTEGER (L);
                    WHEN 2  => L := ID (-2_147_483_649);         I := INTEGER (L);
                    WHEN 3  => L := ID (4_294_967_296);          I := INTEGER (L);
                    WHEN 4  => L := ID (LONG'LAST);              I := INTEGER (NOUVEAU (L));
                    WHEN 5  => L := ID (2_147_483_648);          I := DE_LONG (L);
                    WHEN 6  => R := REEL (ID (3_000_000_000));   I := INTEGER (R);
                    WHEN 7  => R := 1.0E30;                      L := LONG (R);
                    WHEN 8  => R := -1.0E19;                     L := LONG (R);
                    WHEN 9  => R := REEL (ID (LONG'LAST));       L := LONG (R);    -- 2.0**63
                    WHEN 10 => L := ID (5_000_000_000);          AJOUTE (INTEGER (L));
                    WHEN 11 => I := IDENT_INT (1);               GRANDIT (LONG (I));
               END CASE;
               FAILED ("PAS D'EXCEPTION, CAS" & INTEGER'IMAGE (K));
          EXCEPTION
               WHEN CONSTRAINT_ERROR => LEVEES := LEVEES + 1;
               WHEN OTHERS => FAILED ("AUTRE EXCEPTION, CAS" & INTEGER'IMAGE (K));
          END;
     END LOOP;
     IF LEVEES /= 11 THEN FAILED ("EXCEPTIONS :" & INTEGER'IMAGE (LEVEES)); END IF;
     EGAL (LONG (I), 1, "ACTUEL INTACT");

     -- L'OPERANDE HORS DU TYPE DE BASE, LE RESULTAT DEDANS
     BEGIN
          M := -32768;            EGAL (LONG (M), -32768, "-32768");
          M := MOT'(-32768) + 1;  EGAL (LONG (M), -32767, "-32768 + 1");
          M := -N;                EGAL (LONG (M), -32768, "-N");
          M := N - 1;             EGAL (LONG (M), 32767, "N - 1");
          IF MOT'FIRST /= -32768 THEN FAILED ("COMPARAISON"); END IF;
          I := -2_147_483_648;    EGAL (LONG (I), -2_147_483_648, "-2**31");
          L := -9_223_372_036_854_775_808;
          EGAL (L, LONG'FIRST, "-2**63");
     EXCEPTION
          WHEN OTHERS => FAILED ("EXCEPTION POUR UN RESULTAT REPRESENTABLE");
     END;

     RESULT;
END CONV1;
