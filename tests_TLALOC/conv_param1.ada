-- conv_param1.ada : conversion de type en parametre effectif out / in out, types scalaires differents (LRM 6.4.1).
-- 1. entier <-> entier : valeur convertie a l'aller (in out), au retour ; V inchange si le retour leve
-- 2. CONSTRAINT_ERROR avant l'appel (in out, hors du sous-type du formel) ; mode out : V n'est pas lu
-- 3. entier <-> flottant, flottant <-> fixe, arrondis
-- 4. V composant indexe, selectionne, designe ; nom evalue une seule fois
-- 5. appel d'entree
with REPORT; use REPORT;
procedure CONV_PARAM1 is

  type PETIT is range 1 .. 10;
  type GRAND is range -2**40 .. 2**40;
  subtype GRAND_POS is GRAND range 0 .. 1000;
  type FIXE is delta 0.125 range -100.0 .. 100.0;
  type TAB is array (1 .. 3) of PETIT;
  type ART is record
    C : PETIT := 4;
  end record;
  type ACC is access PETIT;

  P	: PETIT := 2;
  I	: INTEGER := 0;
  F	: FLOAT := 0.0;
  X	: FIXE := 0.0;
  T	: TAB := (1, 2, 3);
  R	: ART;
  A	: ACC := new PETIT'(5);
  APPELS	: INTEGER := 0;
  APPELE	: BOOLEAN := FALSE;

  procedure PLUS (G : in out GRAND; N : GRAND) is
  begin
    APPELE := TRUE;
    G := G + N;
  end PLUS;

  procedure POS (G : in out GRAND_POS) is
  begin
    APPELE := TRUE;
    G := G + 1;
  end POS;

  procedure DONNE (G : out GRAND; N : GRAND) is
  begin
    G := N;
  end DONNE;

  procedure DOUBLE_F (V : in out FLOAT) is
  begin
    V := V * 2.0 + 0.75;
  end DOUBLE_F;

  procedure DONNE_F (V : out FLOAT; N : FLOAT) is
  begin
    V := N;
  end DONNE_F;

  function RANG return INTEGER is
  begin
    APPELS := APPELS + 1;
    return IDENT_INT (2);
  end RANG;

  task TACHE is
    entry E (G : in out GRAND; N : GRAND);
  end TACHE;

  task body TACHE is
  begin
    loop
      select
        accept E (G : in out GRAND; N : GRAND) do
          G := G + N;
        end E;
      or
        terminate;
      end select;
    end loop;
  end TACHE;

begin
  TEST ("CONV_PARAM1", "CONVERSION EN PARAMETRE EFFECTIF OUT / IN OUT");

  -- 1.
  PLUS (GRAND (P), 3);
  if P /= 5 then
    FAILED ("1 : IN OUT ENTIER");
  end if;
  DONNE (GRAND (P), 7);
  if P /= 7 then
    FAILED ("1 : OUT ENTIER");
  end if;
  begin
    PLUS (GRAND (P), 4);
    FAILED ("1 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>
      if P /= 7 then
        FAILED ("1 : V MODIFIE");
      end if;
  end;

  -- 2.
  I := IDENT_INT (-1);
  APPELE := FALSE;
  begin
    POS (GRAND_POS (I));
    FAILED ("2 : PAS DE CONSTRAINT_ERROR AVANT L'APPEL");
  exception
    when CONSTRAINT_ERROR =>
      if APPELE then
        FAILED ("2 : APPEL FAIT");
      end if;
  end;
  I := IDENT_INT (5);
  POS (GRAND_POS (I));
  if I /= 6 then
    FAILED ("2 : SOUS-TYPE DU FORMEL");
  end if;
  F := 1.0E30;
  DONNE (GRAND (F), 12);
  if F /= 12.0 then
    FAILED ("2 : OUT, V NON CONVERTIBLE");
  end if;

  -- 3.
  I := 3;
  DOUBLE_F (FLOAT (I));
  if I /= 7 then
    FAILED ("3 : ENTIER <-> FLOTTANT" & INTEGER'IMAGE (I));
  end if;
  DONNE_F (FLOAT (I), 2.4);
  if I /= 2 then
    FAILED ("3 : ARRONDI" & INTEGER'IMAGE (I));
  end if;
  X := 1.5;
  DOUBLE_F (FLOAT (X));
  if X /= 3.75 then
    FAILED ("3 : FIXE <-> FLOTTANT");
  end if;
  F := 2.0;
  PLUS (GRAND (F), 5);
  if F /= 7.0 then
    FAILED ("3 : FLOTTANT <-> ENTIER");
  end if;
  begin
    DONNE_F (FLOAT (P), 11.0);
    FAILED ("3 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>  null;
  end;

  -- 4.
  PLUS (GRAND (T (RANG)), 6);
  if T /= (1, 8, 3) or APPELS /= 1 then
    FAILED ("4 : INDEXE");
  end if;
  PLUS (GRAND (R.C), 5);
  if R.C /= 9 then
    FAILED ("4 : SELECTIONNE");
  end if;
  DONNE (GRAND (A.all), 10);
  if A.all /= 10 then
    FAILED ("4 : DESIGNE");
  end if;

  -- 5.
  P := 2;
  TACHE.E (GRAND (P), 3);
  if P /= 5 then
    FAILED ("5 : ENTREE");
  end if;
  begin
    TACHE.E (GRAND (P), 6);
    FAILED ("5 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>
      if P /= 5 then
        FAILED ("5 : V MODIFIE");
      end if;
  end;

  RESULT;
end CONV_PARAM1;
