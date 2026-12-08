-- vtaches5.ada : tasking, lot E5 (ouverture du chapitre 9 de l'ACVC). Vrai Ada 83.
-- 1. nom de l'unite tache dans son corps (type et tache simple) : attribut, parametre, appel, abort
-- 2. type tache derive, type prive complete par un type tache, conversion, appartenance, 'SIZE, 'ADDRESS
-- 3. entree d'une tache englobante appelee sans prefixe par une tache interieure
-- 4. tableau de taches (liste d'activation), tache qui s'avorte dans un rendez-vous
-- 5. activation : TASKING_ERROR traitee par le bloc ; paquetage sans corps ; corps facultatif
-- 6. bloc declare dans un accept, avec une tache et un traite-exception
-- 7. famille : indice evalue avant les parametres, bornes controlees ; PRIORITY non statique ignore
-- 8. entrees renommees en procedures ; tableau de taches alloue, tranche renommee
with REPORT; use REPORT;
with SYSTEM;
procedure VTACHES5 is

  TRACE	: STRING (1 .. 40)	:= (others => ' ');
  LONGUEUR	: NATURAL		:= 0;

  procedure NOTER (C : CHARACTER) is
  begin
    if LONGUEUR < TRACE'LAST then
      LONGUEUR := LONGUEUR + 1;
      TRACE (LONGUEUR) := C;
    end if;
  end NOTER;

  procedure VERIFIER (ATTENDUE, TITRE : STRING) is
  begin
    if TRACE (1 .. LONGUEUR) /= ATTENDUE then
      FAILED (TITRE & " : TRACE = " & TRACE (1 .. LONGUEUR) & ", ATTENDUE = " & ATTENDUE);
    end if;
    LONGUEUR := 0;
  end VERIFIER;

  -- 1. nom de l'unite dans son corps

  procedure NOMS is
    task type TT is
      entry E;
    end TT;
    task T is
      entry E;
    end T;
    X : TT;
    procedure P (Q : TT) is
    begin
      if Q'CALLABLE then  NOTER ('p');  end if;
    end P;
    task body TT is
    begin
      if TT'CALLABLE and not TT'TERMINATED then  NOTER ('c');  end if;
      P (TT);
      select
        TT.E;
      else
        NOTER ('e');
      end select;
      abort TT;
      NOTER ('!');
    end TT;
    task body T is
    begin
      select
        T.E;
      or
        delay 0.05;
        NOTER ('d');
      end select;
      abort T;
      NOTER ('!');
    end T;
  begin
    delay 0.3;
    if not X'TERMINATED or not T'TERMINATED then  NOTER ('?');  end if;
  end NOMS;

  -- 2. types derives et prives

  package PRIVES is
    type LT is limited private;
    procedure APPELER (X : LT; N : in out INTEGER);
  private
    task type LT is
      entry E (N : in out INTEGER);
    end LT;
  end PRIVES;

  package body PRIVES is
    procedure APPELER (X : LT; N : in out INTEGER) is
    begin
      X.E (N);
    end APPELER;
    task body LT is
    begin
      accept E (N : in out INTEGER) do
        N := N + 1;
      end E;
    end LT;
  end PRIVES;

  procedure DERIVES is
    task type T is
      entry E (X : in out INTEGER);
    end T;
    type NT is new T;
    A : T;
    B : NT;
    C : PRIVES.LT;
    V : INTEGER := 0;
    task body T is
    begin
      accept E (X : in out INTEGER) do
        X := X + 10;
      end E;
    end T;
    procedure ADRESSE (X : SYSTEM.ADDRESS) is
    begin
      NOTER ('a');
    end ADRESSE;
  begin
    if B in NT and not (A not in T) then  NOTER ('m');  end if;
    if T (B)'CALLABLE then  NOTER ('c');  end if;
    if T'SIZE = NT'SIZE and B'SIZE >= T'SIZE and T'BASE'SIZE > 0 then  NOTER ('s');  end if;
    ADRESSE (T'ADDRESS);
    ADRESSE (B'ADDRESS);
    A.E (V);
    B.E (V);
    PRIVES.APPELER (C, V);
    if V /= 21 then  FAILED ("DERIVES : V =" & INTEGER'IMAGE (V));  end if;
  end DERIVES;

  -- 3. entree d'une tache englobante

  procedure ENGLOBANTES is
    task REGISTRE is
      entry SYNC;
    end REGISTRE;
    task type SERVEUR is
      entry SYNC;
    end SERVEUR;
    S : SERVEUR;
    task body REGISTRE is
      task INTERIEURE;
      task body INTERIEURE is
      begin
        SYNC;									-- REGISTRE.SYNC, pas la sienne
        NOTER ('1');
      end INTERIEURE;
    begin
      accept SYNC;
    end REGISTRE;
    task body SERVEUR is
      task INTERIEURE;
      task body INTERIEURE is
      begin
        SYNC;									-- l'entree de la tache qui execute SERVEUR
        NOTER ('2');
      end INTERIEURE;
    begin
      accept SYNC;
    end SERVEUR;
  begin
    null;
  end ENGLOBANTES;

  -- 4. tableau de taches, avortement de soi dans un rendez-vous

  procedure TABLEAUX is
    task type TT is
      entry E (P : INTEGER);
      entry BYE;
    end TT;
    X : array (1 .. 3) of TT;
    task body TT is
    begin
      accept E (P : INTEGER) do
        if P = 1 then
          abort TT;
          accept BYE;
        end if;
        NOTER (CHARACTER'VAL (CHARACTER'POS ('0') + P));
      end E;
    end TT;
  begin
    begin
      X (1).E (1);
      NOTER ('!');
    exception
      when TASKING_ERROR =>  NOTER ('T');
    end;
    X (2).E (2);
    X (3).E (3);
  end TABLEAUX;

  -- 5. activation

  procedure ACTIVATIONS is
    N : INTEGER := 0;
    task type TT is
      entry E;
    end TT;
    task body TT is
    begin
      N := N + 1;
      accept E;
    end TT;
  begin
    begin
      declare
        task type MAUVAISE;
        M : MAUVAISE;
        task body MAUVAISE is
          X : POSITIVE := IDENT_INT (0);						-- CONSTRAINT_ERROR a l'activation
        begin
          NOTER ('!');
        end MAUVAISE;
      begin
        NOTER ('!');
      exception
        when TASKING_ERROR =>  NOTER ('T');						-- LRM 9.3(3)
      end;
    exception
      when others =>  NOTER ('?');
    end;
    declare
      package SANS_CORPS is
        A : TT;
      end SANS_CORPS;
      I : INTEGER := N;								-- pas encore activee (LRM 9.3(2))
      package FACULTATIF is
        B : TT;
      end FACULTATIF;
      package body FACULTATIF is
      begin
        B.E;									-- activee a ce BEGIN
        NOTER ('f');
      exception
        when others =>  NOTER ('?');
      end FACULTATIF;
    begin
      if I /= 0 then  NOTER ('?');  end if;
      SANS_CORPS.A.E;
      NOTER ('s');
    end;
  end ACTIVATIONS;

  -- 6. bloc dans un accept

  procedure BLOCS is
    subtype PETIT is INTEGER range 1 .. 10;
    task T is
      entry E (M, N : in out INTEGER);
    end T;
    V, W : INTEGER := 0;
    task body T is
      FAUTE : PETIT;
    begin
      accept E (M, N : in out INTEGER) do
        begin
          M := IDENT_INT (1);
          FAUTE := IDENT_INT (11);
          NOTER ('!');
        exception
          when CONSTRAINT_ERROR =>  NOTER ('c');
        end;
        declare
          X : INTEGER renames N;
          task INTERNE is
            entry I (K : out INTEGER);
          end INTERNE;
          task body INTERNE is
          begin
            accept I (K : out INTEGER) do
              K := 7;
            end I;
          end INTERNE;
        begin
          INTERNE.I (X);
        end;
      end E;
    end T;
  begin
    T.E (V, W);
    if V /= 1 or W /= 7 then  FAILED ("BLOCS : V, W");  end if;
  end BLOCS;

  -- 7. familles, priorite

  procedure FAMILLES is
    type ENUM is (ALPHA, BETA, GAMMA);
    subtype SOUS is ENUM range ALPHA .. BETA;
    function PRIO return SYSTEM.PRIORITY is
    begin
      NOTER ('!');
      return SYSTEM.PRIORITY'FIRST;
    end PRIO;
    function INDICE return INTEGER is
    begin
      NOTER ('i');
      return 2;
    end INDICE;
    function PARAM return INTEGER is
    begin
      NOTER ('p');
      return 5;
    end PARAM;
    task T is
      entry F (1 .. 3) (X : INTEGER);
      pragma PRIORITY (PRIO);							-- non statique : ignore, non evalue
    end T;
    task body T is
    begin
      accept F (2) (X : INTEGER) do
        if X = 5 then  NOTER ('f');  end if;
      end F;
    end T;
  begin
    T.F (INDICE) (PARAM);
    begin
      declare
        task U is
          entry G (SOUS range ALPHA .. GAMMA);					-- CONSTRAINT_ERROR
        end U;
        task body U is
        begin
          NOTER ('!');
        end U;
      begin
        NOTER ('!');
      end;
    exception
      when CONSTRAINT_ERROR =>  NOTER ('c');
    end;
  end FAMILLES;

  -- 8. renommages, allocateurs

  procedure RENOMMAGES is
    task type TT is
      entry E (X : in out INTEGER);
      entry F (1 .. 3) (X : in out INTEGER);
    end TT;
    type TAB is array (POSITIVE range <>) of TT;
    type ACC_TAB is access TAB;
    A, B : TT;
    V : INTEGER := 0;
    function QUI return INTEGER is
    begin
      V := V + 100;
      return 2;
    end QUI;
    task body TT is
    begin
      loop
        select
          accept E (X : in out INTEGER) do
            X := X + 1;
          end E;
        or
          accept F (2) (X : in out INTEGER) do
            X := X + 10;
          end F;
        or
          terminate;
        end select;
      end loop;
    end TT;
  begin
    declare
      procedure PA (X : in out INTEGER) renames A.E;
      procedure PB (X : in out INTEGER) renames B.F (QUI);				-- QUI evaluee une fois, ici
      procedure PC (X : in out INTEGER) renames PB;
    begin
      PA (V);
      PB (V);
      PC (V);
    end;
    if V /= 121 then  FAILED ("RENOMMAGES : V =" & INTEGER'IMAGE (V));  end if;
    declare
      P : ACC_TAB := new TAB (1 .. 4);
      X : TAB renames P (3 .. 4);
      W : INTEGER := 0;
    begin
      for J in X'RANGE loop
        X (J).E (W);
      end loop;
      P (1).F (2) (W);
      if W /= 12 or X'FIRST /= 3 then  FAILED ("RENOMMAGES : W =" & INTEGER'IMAGE (W));  end if;
    end;
  end RENOMMAGES;

begin
  TEST ("VTACHES5", "TASKING E5 : CAS REVELES PAR LE CHAPITRE 9 DE L'ACVC");
  NOMS;
  VERIFIER ("cped", "NOMS");
  DERIVES;
  VERIFIER ("mcsaa", "DERIVES");
  ENGLOBANTES;
  VERIFIER ("12", "ENGLOBANTES");
  TABLEAUX;
  VERIFIER ("T23", "TABLEAUX");
  ACTIVATIONS;
  VERIFIER ("Tfs", "ACTIVATIONS");
  BLOCS;
  VERIFIER ("c", "BLOCS");
  FAMILLES;
  VERIFIER ("ipfc", "FAMILLES");
  RENOMMAGES;
  VERIFIER ("", "RENOMMAGES");
  RESULT;
end VTACHES5;
