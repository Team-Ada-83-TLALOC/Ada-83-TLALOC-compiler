WITH REPORT; USE REPORT;
PROCEDURE COMPIDX1 IS
     SUBTYPE S3 IS STRING (1 .. 3);
     TYPE TN IS ARRAY (1 .. 4) OF S3;
     TYPE TA IS ARRAY (1 .. 4) OF STRING (2 .. 4);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 2) OF INTEGER;
     TYPE TM IS ARRAY (BOOLEAN) OF MAT;
     TYPE R IS RECORD
          K : INTEGER;
          V : TN;
     END RECORD;
     XN : TN;
     XA : TA;
     XM : TM;
     XR : R;
     W  : STRING (5 .. 7) := "ABC";
     W4 : STRING (1 .. 4) := "WXYZ";
     M  : MAT := ((1, 2), (3, 4));
     FUNCTION F RETURN STRING IS
     BEGIN
          RETURN IDENT_STR ("DEF");
     END F;
BEGIN
     TEST ("COMPIDX1", "AFFECTATION A UN ELEMENT TABLEAU D'UN TABLEAU DE TABLEAUX");
     XN (1) := W;
     XN (2) := F;
     XN (3) := "GHI";
     XN (4) := W4 (2 .. 4);
     XA (IDENT_INT (1)) := W;
     XA (2) := "JKL";
     XM (TRUE) := M;
     XR.V (3) := XN (2);
     IF XN (1) /= "ABC" OR XN (2) /= "DEF" OR XN (3) /= "GHI" OR XN (4) /= "XYZ"
        OR XA (1) /= "ABC" OR XA (2) /= "JKL" OR XM (TRUE) (2, 1) /= 3
        OR XR.V (3) /= "DEF" THEN
          FAILED ("VALEURS");
     END IF;
     BEGIN
          XN (1) := W4;
          FAILED ("PAS DE CONSTRAINT_ERROR (TN)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          XA (2) := "ABCD";
          FAILED ("PAS DE CONSTRAINT_ERROR (TA)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF XN (1) /= "ABC" OR XA (2) /= "JKL" THEN
          FAILED ("DESTINATION MODIFIEE");
     END IF;
     RESULT;
END COMPIDX1;
