-- divers_e5.ada : defauts sans rapport avec les taches, reveles par les tests du chapitre 9 (lot E5).
-- 1. renommage d'objet a marque selectionnee (P.T renames)
-- 2. renommage d'un tableau designe par un nom quelconque (P.all, R.C), puis d'un renommage ; formel in out
-- 3. agregat OTHERS affecte a un formel ou a un renommage de type non contraint, a une tranche qu'il lit
-- 4. nom developpe du parametre d'une boucle (L.I), GOTO vers un nom developpe, renommage du parametre
-- 5. allocateurs de types enumeres ; P.ALL'SIZE ; attribut de tableau a prefixe d'acces nul
with REPORT; use REPORT;
procedure DIVERS_E5 is

  type TAB is array (POSITIVE range <>) of INTEGER;
  type ACC_TAB is access TAB;

  package PACK1 is
    type PRIVY is private;
    ZERO : constant PRIVY;
    function SUIVANT (X : PRIVY) return PRIVY;
  private
    type PRIVY is range 0 .. 127;
    ZERO : constant PRIVY := 0;
  end PACK1;

  generic
    GA : in out TAB;
  package GENERIQUE is
  end GENERIQUE;

  type REC is record
    C : TAB (1 .. 3) := (others => 0);
  end record;

  package body PACK1 is
    function SUIVANT (X : PRIVY) return PRIVY is
    begin
      return X + 1;
    end SUIVANT;
  end PACK1;

  package body GENERIQUE is
  begin
    GA := (others => GA (GA'FIRST) + 1);
  end GENERIQUE;

  procedure INCREMENTER (PA : in out TAB) is
  begin
    PA := (others => PA (PA'FIRST) + 1);
  end INCREMENTER;

begin
  TEST ("DIVERS_E5", "DEFAUTS REVELES PAR LE CHAPITRE 9, HORS TACHES");

  declare									-- 1
    V1 : PACK1.PRIVY := PACK1.ZERO;
    XV1 : PACK1.PRIVY renames V1;
  begin
    XV1 := PACK1.SUIVANT (XV1);
    if PACK1."/=" (V1, PACK1.SUIVANT (PACK1.ZERO)) then  FAILED ("1 : P.T RENAMES");  end if;
  end;

  declare									-- 2
    A : ACC_TAB := new TAB'(0, 0, 0);
    R : REC;
    X : TAB renames A.all;
    Y : TAB renames X;
    Z : TAB renames R.C;
  begin
    if X'FIRST /= 1 or Y'LAST /= 3 or Z'LENGTH /= 3 then  FAILED ("2 : BORNES");  end if;
    Y := (Y (1) + 1, Y (2) + 1, Y (3) + 1);
    declare
      package G1 is new GENERIQUE (X);
      package G2 is new GENERIQUE (Z);
    begin
      null;
    end;
    if A.all /= (2, 2, 2) or R.C /= (1, 1, 1) then  FAILED ("2 : VALEURS");  end if;
  end;

  declare									-- 3
    T : TAB (1 .. 8) := (others => 0);
    X : TAB renames T (2 .. 4);
  begin
    INCREMENTER (X);
    X := (others => X (X'FIRST) + 1);
    if T /= (0, 2, 2, 2, 0, 0, 0, 0) then  FAILED ("3 : FORMEL, RENOMMAGE");  end if;
    T (X'RANGE) := (others => T (X'FIRST) + 1);
    if T /= (0, 3, 3, 3, 0, 0, 0, 0) then  FAILED ("3 : TRANCHE");  end if;
  end;

  BLOC :									-- 4
  declare
    N : INTEGER := 0;
    C : CHARACTER := '*';
  begin
    LP : for I in 1 .. 2 loop
      if BLOC.LP.I = IDENT_INT (2) or LP.I = IDENT_INT (1) then
        goto BLOC.SUITE;
      end if;
      C := '+';
      <<SUITE>>
      declare
        X : INTEGER renames I;
      begin
        N := N + X;
      end;
    end loop LP;
    if N /= 3 or C /= '*' then  FAILED ("4 : BOUCLE");  end if;
  end BLOC;

  declare									-- 5
    type COULEUR is (ROUGE, VERT, BLEU);
    type ACC_CAR is access CHARACTER;
    type ACC_COU is access COULEUR;
    type ACC_REC is access REC;
    type FIXE is array (1 .. 4) of INTEGER;
    type ACC_FIXE is access FIXE;
    PC : ACC_CAR := new CHARACTER;
    PE : ACC_COU := new COULEUR;
    PR : ACC_REC := new REC;
    PF : ACC_FIXE;
    N : INTEGER;
  begin
    PC.all := 'A';
    PE.all := BLEU;
    if PC.all /= IDENT_CHAR ('A') or PE.all /= BLEU then  FAILED ("5 : ALLOCATEURS");  end if;
    if PR.all'SIZE /= REC'SIZE then  FAILED ("5 : 'SIZE");  end if;
    begin
      N := IDENT_INT (PF'FIRST);
      FAILED ("5 : PAS DE CONSTRAINT_ERROR - 'FIRST");
    exception
      when CONSTRAINT_ERROR =>  null;
    end;
    begin
      N := IDENT_INT (PF'LENGTH);
      FAILED ("5 : PAS DE CONSTRAINT_ERROR - 'LENGTH");
    exception
      when CONSTRAINT_ERROR =>  null;
    end;
  end;

  RESULT;
end DIVERS_E5;
