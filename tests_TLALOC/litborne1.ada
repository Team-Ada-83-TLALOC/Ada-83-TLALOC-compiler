-- LITBORNE1 : lot 88.
--   bornes d'un litteral chaine d'un type tableau NON contraint (LRM 4.2) :
--   borne inferieure S'FIRST du sous-type d'indice (statique ou dynamique),
--   en parametre, en retour de fonction, en constante, en operande de "&" ;
--   CONSTRAINT_ERROR si la borne superieure sort de S, si un litteral nul n'a
--   pas de predecesseur, ou si un caractere sort du sous-type composant ;
--   "&" : bornes L'FIRST .. , le resultat est R si L est nul (LRM 4.5.3).
WITH REPORT; USE REPORT;
PROCEDURE LITBORNE1 IS
     SUBTYPE I5_10 IS INTEGER RANGE IDENT_INT (5) .. IDENT_INT (10);
     TYPE STR5_10 IS ARRAY (I5_10 RANGE <>) OF CHARACTER;
     SUBTYPE S2_10 IS INTEGER RANGE 2 .. 10;
     TYPE STR2 IS ARRAY (S2_10 RANGE <>) OF CHARACTER;
     SUBTYPE BAS IS INTEGER RANGE INTEGER'FIRST .. INTEGER'FIRST + 3;
     TYPE STRB IS ARRAY (BAS RANGE <>) OF CHARACTER;
     TYPE ABC IS ('A', 'B', 'C', 'D');
     TYPE ABC_STR IS ARRAY (POSITIVE RANGE <>) OF ABC RANGE 'B' .. 'C';
     N : INTEGER := 0;
     A : ABC_STR (1 .. 3);
     S : STRING (1 .. 6) := "ABCDEF";

     PROCEDURE P (X : STR5_10) IS
     BEGIN
          IF X'FIRST /= 5 OR X'LAST /= 9 THEN FAILED ("PARAMETRE"); END IF;
     END P;

     FUNCTION F RETURN STR5_10 IS
     BEGIN
          RETURN "HI";
     END F;

     FUNCTION G RETURN STR2 IS
     BEGIN
          RETURN "ABC" & STR2'(7 .. 8 => 'D');
     END G;

     FUNCTION H RETURN STR2 IS
     BEGIN
          RETURN STR2'(IDENT_INT (4) .. 3 => 'A') & "BC";
     END H;
BEGIN
     TEST ("LITBORNE1", "LOT 88 : BORNES DES LITTERAUX CHAINE ET DE ""&""");

     P ("HELLO");
     IF F'FIRST /= 5 OR F'LAST /= 6 OR F /= "HI" THEN FAILED ("RETOUR"); END IF;
     DECLARE
          C : CONSTANT STR2 := "WHO";
     BEGIN
          IF C'FIRST /= 2 OR C'LAST /= 4 THEN FAILED ("CONSTANTE"); END IF;
     END;
     IF G'FIRST /= 2 OR G'LAST /= 6 OR G /= "ABCDD" THEN FAILED ("& 1"); END IF;
     IF H'FIRST /= 2 OR H'LAST /= 3 THEN FAILED ("& 2"); END IF;
     DECLARE
          T : CONSTANT STRING := S (3 .. 4) & "XY";
     BEGIN
          IF T'FIRST /= 3 OR T'LAST /= 6 OR T /= "CDXY" THEN FAILED ("& 3"); END IF;
     END;

     BEGIN
          DECLARE C : CONSTANT STR2 := "ABCDEFGHIJ"; BEGIN FAILED ("1"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          DECLARE C : CONSTANT STRB := ""; BEGIN FAILED ("2"); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     BEGIN
          A := "BAB";
          FAILED ("3");
     EXCEPTION WHEN CONSTRAINT_ERROR => N := N + 1; END;
     IF N /= 3 THEN FAILED ("COMPTE" & INTEGER'IMAGE (N)); END IF;

     RESULT;
END LITBORNE1;
