WITH REPORT; USE REPORT;
PROCEDURE TRANCHE1 IS
     SUBTYPE INDEX IS INTEGER RANGE 0 .. 20;
     TYPE PARENT IS ARRAY (INDEX RANGE <>) OF INTEGER;
     SUBTYPE S6 IS PARENT (1 .. 6);
     TYPE AS6 IS ACCESS S6;
     N : INTEGER := IDENT_INT (2);
     SUBTYPE SN IS INTEGER RANGE -N .. N;
     TYPE TN IS ARRAY (SN) OF BOOLEAN;
     A : PARENT (1 .. 6) := (1, 2, 3, 4, 5, 6);
     P : AS6 := NEW S6'(11, 12, 13, 14, 15, 16);
     S : STRING (1 .. 8) := "ABCDEFGH";
     PACKAGE PK IS
          V : PARENT (3 .. 8) := (31, 32, 33, 34, 35, 36);
          FUNCTION CREE (F, L : INDEX) RETURN PARENT;
     END PK;
     PACKAGE Q IS
          TYPE PARENT2 IS ARRAY (INDEX RANGE <>) OF INTEGER;
          FUNCTION CREE2 (F, L : INDEX; DUMMY : PARENT2) RETURN PARENT2;
     END Q;
     USE Q;
     TYPE D IS NEW PARENT2 (IDENT_INT (5) .. IDENT_INT (7));
     X : D := (OTHERS => 0);
     PACKAGE BODY Q IS
          FUNCTION CREE2 (F, L : INDEX; DUMMY : PARENT2) RETURN PARENT2 IS
               R : PARENT2 (F .. L);
          BEGIN
               FOR I IN F .. L LOOP
                    R (I) := I * 10;
               END LOOP;
               RETURN R;
          END CREE2;
     END Q;
     PACKAGE BODY PK IS
          FUNCTION CREE (F, L : INDEX) RETURN PARENT IS
               R : PARENT (F .. L);
          BEGIN
               FOR I IN F .. L LOOP
                    R (I) := I * 10;
               END LOOP;
               RETURN R;
          END CREE;
     END PK;
     FUNCTION F RETURN PARENT IS
     BEGIN
          RETURN A;
     END F;
     FUNCTION G RETURN AS6 IS
     BEGIN
          RETURN P;
     END G;
BEGIN
     TEST ("TRANCHE1", "FORMES DE NOM D'UNE TRANCHE");
     IF F (2 .. 4) /= (2, 3, 4) THEN FAILED ("F (2 .. 4)"); END IF;
     IF A (2 .. 5) (3 .. 4) /= (3, 4) THEN FAILED ("A (2 .. 5) (3 .. 4)"); END IF;
     IF S (2 .. 7) (3 .. 5) /= "CDE" THEN FAILED ("S (2 .. 7) (3 .. 5)"); END IF;
     IF P (4 .. 6) /= (14, 15, 16) THEN FAILED ("P (4 .. 6)"); END IF;
     IF G (1 .. 2) /= (11, 12) THEN FAILED ("G (1 .. 2)"); END IF;
     IF PK.V (5 .. 6) /= (33, 34) THEN FAILED ("PK.V (5 .. 6)"); END IF;
     IF A (2 .. 5) (4) /= 4 OR S (3 .. 6) (5) /= 'E' THEN FAILED ("A (2 .. 5) (4)"); END IF;
     IF PK.CREE (2, 5) (3 .. 4) /= (30, 40) THEN FAILED ("CREE (2, 5) (3 .. 4)"); END IF;
     IF G (3) /= 13 THEN FAILED ("G (3)"); END IF;
     G (4) := 24;
     IF P (4) /= 24 THEN FAILED ("G (4) := 24"); END IF;
     A (2 .. 5) (3 .. 4) := (7, 8);
     S (1 .. 6) (2 .. 3) := S (7 .. 8);
     PK.V (7 .. 8) := A (3 .. 4);
     P (1 .. 2) := G (5 .. 6);
     IF A /= (1, 2, 7, 8, 5, 6) OR S /= "AGHDEFGH" OR PK.V (7) /= 7
        OR P (2) /= 16 THEN
          FAILED ("DESTINATIONS");
     END IF;
     BEGIN
          S (2 .. 4) := "XY";
          FAILED ("PAS DE CONSTRAINT_ERROR (TRANCHE DESTINATION)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          IF A (2 .. 3) (IDENT_INT (4)) = 0 THEN NULL; END IF;
          FAILED ("PAS DE CONSTRAINT_ERROR (INDICE HORS TRANCHE)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF S /= "AGHDEFGH" THEN FAILED ("S MODIFIEE"); END IF;
     DECLARE
          Y : PARENT (F'RANGE);
     BEGIN
          IF Y'FIRST /= 1 OR Y'LAST /= 6 THEN FAILED ("F'RANGE"); END IF;
     END;
     IF TN'LENGTH /= 5 THEN FAILED ("TN'LENGTH"); END IF;
     IF D'BASE'SIZE < 21 * INTEGER'SIZE THEN FAILED ("D'BASE'SIZE"); END IF;
     IF PARENT2 (CREE2 (2, 3, X)) /= (20, 30) THEN FAILED ("CREE DERIVE"); END IF;
     IF D'FIRST /= 5 OR D'LAST /= 7 OR X'FIRST /= 5 THEN
          FAILED ("PATRON DE D ECRASE PAR L'APPEL DERIVE");
     END IF;
     RESULT;
END TRANCHE1;
