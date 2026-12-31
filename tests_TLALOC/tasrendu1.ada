WITH REPORT; USE REPORT;
WITH UNCHECKED_DEALLOCATION;
PROCEDURE TASRENDU1 IS
     -- LOT 4 (BILAN) : UNCHECKED_DEALLOCATION REND LA PLACE (LRM 13.10.1).  CHAQUE PARTIE ALLOUE EN TOUT BIEN PLUS QUE LE TAS
     -- (64 MIO), SANS JAMAIS EN OCCUPER BEAUCOUP A LA FOIS.  UN BLOC REPRIS EST NEUF : SES ACCES SONT NULS.
     TYPE CELLULE;
     TYPE LIEN IS ACCESS CELLULE;
     TYPE CELLULE IS RECORD V : INTEGER; G, D : LIEN; END RECORD;
     TYPE TEXTE IS ACCESS STRING;
     TYPE VEC IS ARRAY (1 .. 50) OF INTEGER;
     TYPE A_VEC IS ACCESS VEC;
     TYPE ART (N : INTEGER := 3) IS RECORD S : STRING (1 .. N); L : LIEN; END RECORD;
     SUBTYPE TAILLE IS INTEGER RANGE 0 .. 300;
     TYPE DYN (N : TAILLE) IS RECORD S : STRING (1 .. N); L : LIEN; END RECORD;
     TYPE A_DYN IS ACCESS DYN;
     TYPE TABLE IS ARRAY (INTEGER RANGE <>) OF LIEN;
     TYPE A_TABLE IS ACCESS TABLE;
     PROCEDURE RENDRE IS NEW UNCHECKED_DEALLOCATION (CELLULE, LIEN);
     PROCEDURE RENDRE IS NEW UNCHECKED_DEALLOCATION (STRING, TEXTE);
     PROCEDURE RENDRE IS NEW UNCHECKED_DEALLOCATION (VEC, A_VEC);
     PROCEDURE RENDRE IS NEW UNCHECKED_DEALLOCATION (DYN, A_DYN);
     PROCEDURE RENDRE IS NEW UNCHECKED_DEALLOCATION (TABLE, A_TABLE);

     GENERIC
          TYPE OBJET IS PRIVATE;
     PACKAGE RESERVE IS
          TYPE ACC IS ACCESS OBJET;
          PROCEDURE LIBERER IS NEW UNCHECKED_DEALLOCATION (OBJET, ACC);
     END RESERVE;
     PACKAGE RV IS NEW RESERVE (VEC);
     USE RV;

     GRAINE : INTEGER := 12_345;
     FUNCTION HASARD (N : INTEGER) RETURN INTEGER IS              -- 0 .. N - 1
     BEGIN
          GRAINE := (GRAINE * 421 + 1_663) MOD 7_875;
          RETURN GRAINE MOD N;
     END HASARD;

     FUNCTION ARBRE (P : INTEGER) RETURN LIEN IS
     BEGIN
          IF P = 0 THEN RETURN NULL; END IF;
          RETURN NEW CELLULE'(P, ARBRE (P - 1), ARBRE (P - 1));
     END ARBRE;
     FUNCTION SOMME (A : LIEN) RETURN INTEGER IS
     BEGIN
          IF A = NULL THEN RETURN 0; END IF;
          RETURN A.V + SOMME (A.G) + SOMME (A.D);
     END SOMME;
     PROCEDURE ELAGUER (A : IN OUT LIEN) IS
     BEGIN
          IF A /= NULL THEN ELAGUER (A.G); ELAGUER (A.D); RENDRE (A); END IF;
     END ELAGUER;
BEGIN
     TEST ("TASRENDU1", "UNCHECKED_DEALLOCATION REND LA PLACE");

     DECLARE                                                      -- PETITS BLOCS : 40 FOIS 1,5 MIO, ET LE CONTENU
          A : LIEN;
     BEGIN
          FOR K IN 1 .. 60 LOOP
               A := ARBRE (16);
               IF SOMME (A) /= 131_054 THEN FAILED ("ARBRE :" & INTEGER'IMAGE (SOMME (A))); END IF;
               ELAGUER (A);
               IF A /= NULL THEN FAILED ("ACCES NON NUL"); END IF;
          END LOOP;
          FOR K IN 1 .. 100 LOOP                                  -- REPRIS, REMIS A ZERO
               A := NEW CELLULE;
               IF A.G /= NULL OR A.D /= NULL THEN FAILED ("ACCES D'UN OBJET NEUF"); END IF;
               A.G := A;  RENDRE (A);
          END LOOP;
     END;

     DECLARE                                                      -- CHAINES DE TOUTES LONGUEURS, EN DESORDRE
          T : ARRAY (0 .. 199) OF TEXTE;
          I, L : INTEGER;
     BEGIN
          FOR K IN 1 .. 60_000 LOOP
               I := HASARD (200);
               IF T (I) /= NULL THEN
                    L := T (I)'LAST;
                    IF T (I)(1) /= CHARACTER'VAL (32 + I MOD 90) OR T (I)(L) /= T (I)(1) THEN FAILED ("CHAINE ABIMEE"); END IF;
                    RENDRE (T (I));
               END IF;
               L := 1 + HASARD (7_000);
               T (I) := NEW STRING (1 .. L);
               T (I)(1) := CHARACTER'VAL (32 + I MOD 90);  T (I)(L) := T (I)(1);
          END LOOP;
          FOR I IN T'RANGE LOOP RENDRE (T (I)); END LOOP;
     END;

     DECLARE                                                      -- UN BLOC QUI GRANDIT : LES VOISINS LIBRES SONT REUNIS
          T : TEXTE;
     BEGIN
          FOR K IN 1 .. 60 LOOP
               T := NEW STRING (1 .. K * 1_000_000);
               T (K * 1_000_000) := 'X';
               RENDRE (T);
          END LOOP;
     EXCEPTION
          WHEN STORAGE_ERROR => FAILED ("BLOC QUI GRANDIT");
     END;

     DECLARE                                                      -- ARTICLES DYNAMIQUES, TABLEAUX D'ACCES, INSTANCE LOCALE
          D : A_DYN;
          T : A_TABLE;
          V : A_VEC;
          G : ACC;
     BEGIN
          FOR K IN 1 .. 300_000 LOOP
               D := NEW DYN (K MOD 301);
               IF D.L /= NULL OR D.S'LAST /= K MOD 301 THEN FAILED ("ARTICLE"); END IF;
               RENDRE (D);
               V := NEW VEC'(OTHERS => K);
               IF V (50) /= K THEN FAILED ("VEC"); END IF;
               RENDRE (V);
               G := NEW VEC'(OTHERS => K + 1);
               IF G (1) /= K + 1 THEN FAILED ("GENERIQUE"); END IF;
               LIBERER (G);
          END LOOP;
          FOR K IN 1 .. 3_000 LOOP
               T := NEW TABLE (1 .. 1 + HASARD (6_000));
               FOR I IN T'RANGE LOOP
                    IF T (I) /= NULL THEN FAILED ("ACCES NON NUL DANS UN TABLEAU NEUF"); EXIT; END IF;
               END LOOP;
               T (T'LAST) := NEW CELLULE;  RENDRE (T (T'LAST));
               T (1) := NEW CELLULE;  RENDRE (T (1));
               RENDRE (T);
          END LOOP;
     END;

     DECLARE                                                      -- RENDRE NULL : SANS EFFET.  DEUX FOIS PAR DEUX NOMS : ERRONE (LRM 13.10.1), SANS EFFET SOUS TLALOC
          A, B, C, D : LIEN;
     BEGIN
          RENDRE (A);
          A := NEW CELLULE'(1, NULL, NULL);  B := A;
          RENDRE (A);  RENDRE (B);
          C := NEW CELLULE'(3, NULL, NULL);
          D := NEW CELLULE'(4, NULL, NULL);
          IF C = D OR C.V /= 3 OR D.V /= 4 THEN FAILED ("BLOC DONNE DEUX FOIS"); END IF;
     END;
     RESULT;
END TASRENDU1;
