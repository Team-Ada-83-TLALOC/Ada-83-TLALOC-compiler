WITH REPORT; USE REPORT;
PROCEDURE OPTI1 IS
     -- LOT 2 (BILAN) : FORMES COURTES DE CODE /OPTIMIZE. LE MEME TEMOIN PASSE SANS L'OPTION.
     TYPE LONG IS RANGE -16#7FFF_FFFF_FFFF_FFFF# - 1 .. 16#7FFF_FFFF_FFFF_FFFF#;
     TYPE OCTET IS RANGE -128 .. 127;
     FOR OCTET'SIZE USE 8;
     TYPE REC IS RECORD  A : LONG;  B : INTEGER;  C : OCTET;  END RECORD;
     TYPE ACC IS ACCESS REC;
     TYPE MAT IS ARRAY (1 .. 3, 1 .. 5) OF LONG;
     X, Y, Z : LONG;
     N       : INTEGER;
     O       : OCTET;
     P       : ACC := NEW REC'(1, 2, 3);
     M       : MAT := (OTHERS => (OTHERS => 1));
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
BEGIN
     TEST ("OPTI1", "OPERANDES IMMEDIATS, SOMMET DANS UN REGISTRE, COMPARAISONS JOINTES AUX SAUTS");

     -- IMMEDIATS AUX BORNES DE 8, 31, 32 ET 33 BITS
     X := ID (10);
     EGAL (X + 127, 137, "+ 127");                 EGAL (X - 128, -118, "- 128");
     EGAL (X + 2_147_483_647, 2_147_483_657, "+ 2**31-1");
     EGAL (X - 2_147_483_647, -2_147_483_637, "- (2**31-1)");
     EGAL (X + 2_147_483_648, 2_147_483_658, "+ 2**31");
     EGAL (X - 4_294_967_296, -4_294_967_286, "- 2**32");
     EGAL (X * 3, 30, "* 3");                      EGAL (X * (-7), -70, "* -7");
     EGAL (X * 4_294_967_296, 42_949_672_960, "* 2**32");
     EGAL (5 - X, -5, "LITTERAL A GAUCHE");        EGAL (-X + X * X - (X - 1) * (X + 1), -9, "IMBRIQUE");

     -- COMPARAISONS, DANS UN SAUT ET EN VALEUR
     Y := ID (-1);
     IF Y > 0 OR Y >= 0 OR Y = 0 OR NOT (Y < 0) OR NOT (Y <= -1) OR NOT (Y /= 5) THEN FAILED ("SIGNES"); END IF;
     IF ID (2_147_483_648) <= 2_147_483_647 THEN FAILED ("2**31 <= 2**31-1"); END IF;
     IF ID (-2_147_483_649) >= -2_147_483_648 THEN FAILED ("-2**31-1 >= -2**31"); END IF;
     DECLARE
          B : BOOLEAN := X > 5;
          C : BOOLEAN := X < Y;
     BEGIN
          IF BOOLEAN'POS (B) /= 1 OR BOOLEAN'POS (C) /= 0 OR (B AND C) OR NOT (B XOR C) THEN FAILED ("BOOLEENS"); END IF;
     END;

     -- RANGEMENTS D'IMMEDIATS : CHAQUE LARGEUR, SANS DEBORDER SUR LE VOISIN
     P.A := -1;  P.B := -2_147_483_647;  P.C := -128;
     P.B := 7;   EGAL (P.A, -1, "VOISIN A");       IF P.C /= -128 THEN FAILED ("VOISIN C"); END IF;
     P.C := 127; IF P.B /= 7 THEN FAILED ("VOISIN B"); END IF;
     P.A := 0;   EGAL (P.A, 0, "ZERO");            P.A := 9_000_000_000;  EGAL (P.A, 9_000_000_000, "9E9");
     O := -1;    IF O /= -1 THEN FAILED ("OCTET"); END IF;

     -- TABLEAUX : INDEXATION EN CHAINE, r10 REUTILISE ENTRE DEUX CADRES
     FOR I IN 1 .. 3 LOOP
          FOR J IN 1 .. 5 LOOP
               M (I, J) := LONG (I * 10 + J);
          END LOOP;
     END LOOP;
     Z := 0;
     FOR I IN 1 .. 3 LOOP
          DECLARE
               L : LONG := 0;
               PROCEDURE AJOUTER IS
               BEGIN
                    FOR J IN 1 .. 5 LOOP
                         L := L + M (I, J) * M (4 - I, 6 - J);
                         Z := Z + L;
                    END LOOP;
               END AJOUTER;
          BEGIN
               AJOUTER;
          END;
     END LOOP;
     EGAL (Z, 20_715, "MATRICE");

     -- DEBORDEMENTS : MEMES EXCEPTIONS, PILE JUSTE ENSUITE
     X := ID (LONG'LAST);  Y := ID (LONG'FIRST);
     BEGIN Z := 3 + (X + 1);      FAILED ("X + 1");   EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     BEGIN Z := 3 + (Y - 1);      FAILED ("Y - 1");   EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     BEGIN Z := 3 + (X * 2);      FAILED ("X * 2");   EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     BEGIN Z := 3 + (X * Y);      FAILED ("X * Y");   EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     BEGIN Z := 3 + (-Y);         FAILED ("-Y");      EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     BEGIN Z := 3 + (Y - X);      FAILED ("Y - X");   EXCEPTION WHEN NUMERIC_ERROR | CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     N := IDENT_INT (6);
     BEGIN M (1, N) := 0;         FAILED ("INDICE");  EXCEPTION WHEN CONSTRAINT_ERROR => LEVEES := LEVEES + 1; END;
     IF LEVEES /= 7 THEN FAILED ("LEVEES :" & INTEGER'IMAGE (LEVEES)); END IF;
     EGAL (X + Y, -1, "APRES LES LEVEES");
     RESULT;
END OPTI1;
