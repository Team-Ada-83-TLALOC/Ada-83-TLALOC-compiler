-- LEGAL95 : lot 95.
--   Programme legal que les controles ajoutes au lot 95 doivent accepter :
--   concordance des actuels generiques (LRM 12.3.2 a 12.3.5) : formel prive a
--   discriminants (deux actuels) ; formel tableau
--   d'indice formel (<>) et de composant prive formel ; formel acces designant
--   un prive formel ; formels (<>), RANGE <>, DIGITS <>, DELTA <> ; types
--   prives (LRM 7.4.1) : avant la declaration complete, constante differee,
--   specification de sous-programme, sous-type, composant d'article ; apres,
--   objets ; type derive d'un prive hors du paquetage ; prive complete par un
--   derive d'un prive ; formel prive employe dans la specification generique.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL95 IS

     PACKAGE PRIVES IS
          TYPE P IS PRIVATE;
          TYPE LP IS LIMITED PRIVATE;
          SUBTYPE SP IS P;
          C : CONSTANT P;
          FUNCTION VAL (X : INTEGER) RETURN P;
          FUNCTION ENT (X : P) RETURN INTEGER;
          PROCEDURE METTRE (X : IN OUT LP; V : INTEGER);
          FUNCTION LIRE (X : LP) RETURN INTEGER;
          TYPE R IS
               RECORD
                    A : P := C;
                    B : INTEGER := 1;
               END RECORD;
          TYPE TP IS ARRAY (1 .. 2) OF SP;
     PRIVATE
          TYPE P IS NEW INTEGER;
          TYPE LP IS
               RECORD
                    V : INTEGER := 0;
               END RECORD;
          C : CONSTANT P := 7;
          D : P := C + 1;
          E : TP := (C, C);
     END PRIVES;

     USE PRIVES;

     PACKAGE AUTRE IS
          TYPE Q IS LIMITED PRIVATE;
          FUNCTION ENT (X : Q) RETURN INTEGER;
     PRIVATE
          TYPE Q IS NEW PRIVES.P;
          QQ : Q;
     END AUTRE;

     TYPE DP IS NEW P;

     TYPE ART (N : INTEGER) IS
          RECORD
               V : INTEGER := N;
          END RECORD;
     SUBTYPE NATUREL IS INTEGER RANGE 0 .. INTEGER'LAST;
     TYPE ART_NAT (N : INTEGER) IS
          RECORD
               V : INTEGER := N * 2;
          END RECORD;
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE VECTEUR IS ARRAY (COULEUR RANGE <>) OF P;
     TYPE TABLE_NAT IS ARRAY (NATUREL RANGE <>) OF INTEGER;
     TYPE ACC_P IS ACCESS P;
     TYPE REEL IS DIGITS 5;
     TYPE FIXE IS DELTA 0.25 RANGE 0.0 .. 10.0;

     GENERIC
          TYPE F (N : INTEGER) IS PRIVATE;
     FUNCTION DISCR (X : F) RETURN INTEGER;

     GENERIC
          TYPE IX IS (<>);
          TYPE EL IS PRIVATE;
          TYPE TAB IS ARRAY (IX RANGE <>) OF EL;
          TYPE ACC IS ACCESS EL;
     PACKAGE TABLES IS
          COPIE : EL;
          FUNCTION PREMIER (T : TAB) RETURN EL;
          FUNCTION POINTE (A : ACC) RETURN EL;
     END TABLES;

     GENERIC
          TYPE ENT_T IS RANGE <>;
          TYPE FLOT_T IS DIGITS <>;
          TYPE FIXE_T IS DELTA <>;
          TYPE DISC_T IS (<>);
          TYPE IND IS (<>);
          TYPE TABI IS ARRAY (IND RANGE <>) OF INTEGER;
     FUNCTION SOMME (E : ENT_T; F : FLOT_T; X : FIXE_T; D : DISC_T; T : TABI) RETURN INTEGER;

     GENERIC
          TYPE G IS PRIVATE;
     PACKAGE CONTENEUR IS
          TYPE BOITE IS PRIVATE;
          PROCEDURE RANGER (B : IN OUT BOITE; X : G);
          FUNCTION SORTIR (B : BOITE) RETURN G;
     PRIVATE
          TYPE BOITE IS
               RECORD
                    CONTENU : G;
               END RECORD;
     END CONTENEUR;

     PACKAGE BODY PRIVES IS
          FUNCTION VAL (X : INTEGER) RETURN P IS
          BEGIN
               RETURN P (X);
          END VAL;
          FUNCTION ENT (X : P) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X);
          END ENT;
          PROCEDURE METTRE (X : IN OUT LP; V : INTEGER) IS
          BEGIN
               X.V := V;
          END METTRE;
          FUNCTION LIRE (X : LP) RETURN INTEGER IS
          BEGIN
               RETURN X.V;
          END LIRE;
     END PRIVES;

     PACKAGE BODY AUTRE IS
          FUNCTION ENT (X : Q) RETURN INTEGER IS
          BEGIN
               RETURN PRIVES.ENT (PRIVES.P (X));
          END ENT;
     BEGIN
          QQ := Q (PRIVES.VAL (5));
     END AUTRE;

     FUNCTION DISCR (X : F) RETURN INTEGER IS
     BEGIN
          RETURN X.N;
     END DISCR;

     PACKAGE BODY TABLES IS
          FUNCTION PREMIER (T : TAB) RETURN EL IS
          BEGIN
               RETURN T (T'FIRST);
          END PREMIER;
          FUNCTION POINTE (A : ACC) RETURN EL IS
          BEGIN
               RETURN A.ALL;
          END POINTE;
     END TABLES;

     FUNCTION SOMME (E : ENT_T; F : FLOT_T; X : FIXE_T; D : DISC_T; T : TABI) RETURN INTEGER IS
     BEGIN
          RETURN INTEGER (E) + INTEGER (F) + INTEGER (X) + DISC_T'POS (D) + T (T'FIRST);
     END SOMME;

     PACKAGE BODY CONTENEUR IS
          PROCEDURE RANGER (B : IN OUT BOITE; X : G) IS
          BEGIN
               B.CONTENU := X;
          END RANGER;
          FUNCTION SORTIR (B : BOITE) RETURN G IS
          BEGIN
               RETURN B.CONTENU;
          END SORTIR;
     END CONTENEUR;

BEGIN
     DECLARE
          A1 : ART (3);
          A2 : ART_NAT (4);
          V  : VECTEUR (VERT .. BLEU) := (VAL (11), VAL (12));
          AP : ACC_P := NEW P'(VAL (21));
          RR : R;
          DX : DP := DP (PRIVES.VAL (31));
          LX : LP;

     BEGIN
          DECLARE
               FUNCTION DISCR_ART IS NEW DISCR (ART);
               FUNCTION DISCR_NAT IS NEW DISCR (ART_NAT);
               PACKAGE TAB_P IS NEW TABLES (COULEUR, P, VECTEUR, ACC_P);
               FUNCTION SOMME_I IS NEW SOMME (INTEGER, REEL, FIXE, COULEUR, NATUREL, TABLE_NAT);
               FUNCTION SOMME_B IS NEW SOMME (INTEGER, REEL, FIXE, BOOLEAN, NATUREL, TABLE_NAT);
               PACKAGE CONT_DP IS NEW CONTENEUR (DP);

          BEGIN
               DECLARE
                    BX : CONT_DP.BOITE;
               BEGIN
                    TEST ("LEGAL95", "PROGRAMME LEGAL : ACTUELS GENERIQUES (LRM 12.3.2 " &
                          "A 12.3.5) ET TYPES PRIVES AVANT LEUR DECLARATION COMPLETE " &
                          "(LRM 7.4.1)");

                    IF DISCR_ART (A1) /= 3 OR DISCR_NAT (A2) /= 4 THEN
                         FAILED ("DISCRIMINANTS DE L'ACTUEL");
                    END IF;

                    IF ENT (TAB_P.PREMIER (V)) /= 11 OR ENT (TAB_P.POINTE (AP)) /= 21 THEN
                         FAILED ("TABLEAU OU ACCES FORMEL");
                    END IF;

                    IF SOMME_I (1, 2.0, 3.0, BLEU, (5 => 10, 6 => 20)) /= 18 THEN
                         FAILED ("FORMELS SCALAIRES (COULEUR)");
                    END IF;

                    IF SOMME_B (1, 2.0, 3.0, TRUE, (0 => 4)) /= 11 THEN
                         FAILED ("FORMELS SCALAIRES (BOOLEAN)");
                    END IF;

                    IF ENT (RR.A) /= 7 OR RR.B /= 1 THEN
                         FAILED ("COMPOSANT D'UN PRIVE, VALEUR PAR DEFAUT DIFFEREE");
                    END IF;

                    CONT_DP.RANGER (BX, DX);
                    IF ENT (P (CONT_DP.SORTIR (BX))) /= 31 THEN
                         FAILED ("PRIVE DU GENERIQUE, ACTUEL DERIVE D'UN PRIVE");
                    END IF;

                    METTRE (LX, IDENT_INT (41));
                    IF LIRE (LX) /= 41 THEN
                         FAILED ("LIMITE PRIVE");
                    END IF;

                    RESULT;
               END;
          END;
     END;
END LEGAL95;
