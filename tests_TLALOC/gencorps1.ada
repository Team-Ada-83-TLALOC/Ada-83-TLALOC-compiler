WITH REPORT; USE REPORT;
PROCEDURE GENCORPS1 IS
     -- LOT 63 : COPIE DES CORPS GENERIQUES PAR LE FRONTAL. LE CORPS
     -- CONTIENT LES NOEUDS QUE LA COPIE DOIT RECOPIER (BOUCLE NOMMEE,
     -- ETIQUETTE ET GOTO EN AVANT, BLOC, TYPE ET SOUS-TYPE LOCAUX,
     -- AGREGAT, CASE, FONCTION LOCALE, GESTIONNAIRE) ; DEUX INSTANCES.
     -- L'EXPANSEUR NE VOIT PAS ENCORE LA COPIE (LOT 63) : LE TEMOIN
     -- GARDE LA COPIE SOUS CONTROLE QUAND LES LOTS SUIVANTS LA COMPILERONT.
     TYPE MF IS DIGITS 5;
     TYPE LF IS DIGITS 8;

     GENERIC
          TYPE T IS DIGITS <>;
     FUNCTION ECHELLE (X : T; N : INTEGER) RETURN T;

     FUNCTION ECHELLE (X : T; N : INTEGER) RETURN T IS
          TYPE PAIRE IS RECORD
               A, B : INTEGER;
          END RECORD;
          SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
          P : PAIRE := (A => 0, B => 1);
          K : PETIT := 0;
          R : T := 0.0;
          FUNCTION DOUBLE (I : INTEGER) RETURN INTEGER IS
          BEGIN
               RETURN I + I;
          END DOUBLE;
     BEGIN
          IF N < 0 THEN
               GOTO FIN;
          END IF;
          COMPTE :
          LOOP
               EXIT COMPTE WHEN K >= N;
               K := K + 1;
               P := (A => P.A + 1, B => DOUBLE (P.B));
          END LOOP COMPTE;
          DECLARE
               M : INTEGER := P.A;
          BEGIN
               CASE M IS
                    WHEN 0      => R := 0.0;
                    WHEN 1 .. 5 => R := X * T (P.B);
                    WHEN OTHERS => R := X;
               END CASE;
          END;
          RETURN R;
     <<FIN>>
          RETURN -X;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               RETURN X;
     END ECHELLE;

     FUNCTION E1 IS NEW ECHELLE (MF);
     FUNCTION E2 IS NEW ECHELLE (LF);


BEGIN
     TEST ("GENCORPS1", "COPIE DES CORPS GENERIQUES (LOT 63)");
     IF E1 (1.5, 2) /= 6.0 OR E2 (0.25, 3) /= 2.0 OR E1 (1.5, -1) /= -1.5
          OR E2 (2.0, 11) /= 2.0 OR E1 (3.0, 0) /= 0.0 THEN
          FAILED ("ECHELLE");
     END IF;
     RESULT;
END GENCORPS1;
