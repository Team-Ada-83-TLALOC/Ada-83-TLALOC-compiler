-- Lot 5 : 'STORAGE_SIZE d'un type tache. La valeur rendue etait celle par defaut (131072) des que l'octet bas de la
-- taille demandee etait nul (4096, 2048), et la clause d'un type derive reduisait la taille de son ancetre.
WITH REPORT; USE REPORT;
PROCEDURE TASTAIL1 IS

     TASK TYPE P IS
          ENTRY E;
     END P;
     FOR P'STORAGE_SIZE USE 40_960;

     TYPE D IS NEW P;
     FOR D'STORAGE_SIZE USE 2048;

     TASK TYPE Q IS
          ENTRY E;
     END Q;
     FOR Q'STORAGE_SIZE USE 4096;

     TYPE R IS NEW Q;
     FOR R'STORAGE_SIZE USE 65_536;

     TASK TYPE S;

     COMPTE    : INTEGER := 0;

     TASK BODY P IS
     BEGIN
          ACCEPT E DO
               COMPTE := COMPTE + 1;
          END E;
     END P;

     TASK BODY Q IS
     BEGIN
          ACCEPT E DO
               COMPTE := COMPTE + 10;
          END E;
     END Q;

     TASK BODY S IS
     BEGIN
          NULL;
     END S;

BEGIN
     TEST ("TASTAIL1", "'STORAGE_SIZE DES TYPES TACHES, DECLARES ET DERIVES");
     IF P'STORAGE_SIZE /= IDENT_INT (40_960) THEN
          FAILED ("P'STORAGE_SIZE =" & INTEGER'IMAGE (P'STORAGE_SIZE));
     END IF;
     IF D'STORAGE_SIZE < IDENT_INT (2048) OR D'STORAGE_SIZE > IDENT_INT (40_960) THEN
          FAILED ("D'STORAGE_SIZE =" & INTEGER'IMAGE (D'STORAGE_SIZE));
     END IF;
     IF Q'STORAGE_SIZE < IDENT_INT (4096) THEN
          FAILED ("Q'STORAGE_SIZE =" & INTEGER'IMAGE (Q'STORAGE_SIZE));
     END IF;
     IF R'STORAGE_SIZE /= IDENT_INT (65_536) THEN
          FAILED ("R'STORAGE_SIZE =" & INTEGER'IMAGE (R'STORAGE_SIZE));
     END IF;
     IF S'STORAGE_SIZE /= IDENT_INT (131_072) THEN
          FAILED ("S'STORAGE_SIZE =" & INTEGER'IMAGE (S'STORAGE_SIZE));
     END IF;

     DECLARE
          A    : P;
          B    : D;
          C    : R;
     BEGIN
          A.E;
          B.E;
          C.E;
     END;
     IF COMPTE /= 12 THEN
          FAILED ("RENDEZ-VOUS :" & INTEGER'IMAGE (COMPTE));
     END IF;
     RESULT;
END TASTAIL1;
