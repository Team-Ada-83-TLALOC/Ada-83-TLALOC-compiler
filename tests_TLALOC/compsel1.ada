WITH REPORT; USE REPORT;
PROCEDURE COMPSEL1 IS
     TYPE TABLE IS ARRAY (1 .. 8) OF INTEGER;
     SUBTYPE S4 IS STRING (1 .. 4);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 3) OF INTEGER;
     TYPE R IS RECORD
          A : STRING (1 .. 4);
          B : S4;
          T : TABLE;
          M : MAT;
          N : STRING (IDENT_INT (3) .. IDENT_INT (5));
     END RECORD;
     TYPE ENV IS RECORD
          K : INTEGER;
          IN_R : R;
     END RECORD;
     TYPE VEC IS ARRAY (1 .. 3) OF R;
     TYPE AR IS ACCESS R;
     X  : R;
     E  : ENV;
     VR : VEC;
     P  : AR := NEW R;
     V  : TABLE := (OTHERS => IDENT_INT (4));
     W  : STRING (2 .. 5) := "ABCD";
     W5 : STRING (1 .. 5) := "ZYXWV";
     MM : MAT := ((1, 2, 3), (4, 5, 6));
     FUNCTION F RETURN STRING IS
     BEGIN
          RETURN IDENT_STR ("EFGH");
     END F;
BEGIN
     TEST ("COMPSEL1", "AFFECTATION A UN COMPOSANT TABLEAU SELECTE");
     X.A := W;
     X.B := F;
     X.T := V;
     X.M := MM;
     X.N := W5 (2 .. 4);
     IF X.A /= "ABCD" OR X.B /= "EFGH" OR X.T (8) /= 4
        OR X.M (2, 3) /= 6 OR X.N /= "YXW" THEN
          FAILED ("X");
     END IF;
     E.IN_R.A := "IJKL";
     E.IN_R.M := X.M;
     VR (2).B := X.A;
     P.A := X.B;
     P.ALL.N := "123";
     IF E.IN_R.A /= "IJKL" OR E.IN_R.M (1, 2) /= 2 OR VR (2).B /= "ABCD"
        OR P.A /= "EFGH" OR P.N /= "123" THEN
          FAILED ("IMBRIQUES");
     END IF;
     BEGIN
          X.A := W5;
          FAILED ("PAS DE CONSTRAINT_ERROR (A)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          X.N := W5 (IDENT_INT (1) .. IDENT_INT (4));
          FAILED ("PAS DE CONSTRAINT_ERROR (N)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF X.A /= "ABCD" OR X.N /= "YXW" THEN
          FAILED ("DESTINATION MODIFIEE");
     END IF;
     RESULT;
END COMPSEL1;
