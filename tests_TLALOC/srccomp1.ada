WITH REPORT; USE REPORT;
PROCEDURE SRCCOMP1 IS
     SUBTYPE S3 IS STRING (1 .. 3);
     TYPE MAT IS ARRAY (1 .. 2, 1 .. 2) OF INTEGER;
     TYPE R IS RECORD
          A : STRING (1 .. 4);
          B : S3;
          M : MAT;
     END RECORD;
     TYPE TN IS ARRAY (1 .. 3) OF S3;
     TYPE TA IS ARRAY (1 .. 3) OF STRING (2 .. 5);
     TYPE VEC IS ARRAY (1 .. 2) OF R;
     TYPE AR IS ACCESS R;
     X  : STRING (1 .. 3) := "ABC";
     X4 : STRING (11 .. 14);
     MM : MAT;
     Y  : R := (A => "WXYZ", B => "DEF", M => ((1, 2), (3, 4)));
     XN : TN := ("GHI", "JKL", "MNO");
     XA : TA := ("PQRS", "TUVW", "1234");
     VR : VEC := (OTHERS => Y);
     P  : AR := NEW R'(Y);
     FUNCTION F RETURN R IS
     BEGIN
          RETURN Y;
     END F;
BEGIN
     TEST ("SRCCOMP1", "COPIE D'UN COMPOSANT TABLEAU EN LIGNE");
     BEGIN
          X := Y.A;
          FAILED ("PAS DE CONSTRAINT_ERROR (Y.A)");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          X := XA (2);
          FAILED ("PAS DE CONSTRAINT_ERROR (XA (2))");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF X /= "ABC" THEN FAILED ("X MODIFIE"); END IF;
     X := Y.B;
     IF X /= "DEF" THEN FAILED ("Y.B"); END IF;
     X := XN (IDENT_INT (2));
     IF X /= "JKL" THEN FAILED ("XN (2)"); END IF;
     X4 := XA (3);
     IF X4 /= "1234" THEN FAILED ("XA (3)"); END IF;
     X4 := VR (2).A;
     IF X4 /= "WXYZ" THEN FAILED ("VR (2).A"); END IF;
     X := P.B;
     IF X /= "DEF" THEN FAILED ("P.B"); END IF;
     MM := Y.M;
     IF MM (2, 1) /= 3 THEN FAILED ("Y.M"); END IF;
     X4 := F.A;
     IF X4 /= "WXYZ" THEN FAILED ("F.A"); END IF;
     RESULT;
END SRCCOMP1;
