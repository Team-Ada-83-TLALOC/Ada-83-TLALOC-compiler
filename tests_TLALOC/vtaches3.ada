-- vtaches3.ada : temoin tasking E4, en vrai Ada 83. Verifie : taches composantes de records et de tableaux, taches
-- allouees (new T, new R, allocateur dans une fonction, type acces local : son bloc attend la tache), taches
-- d un paquetage emboite (specification et corps), paquetage generique a tache instancie deux fois, corps de
-- tache separe.

with REPORT; use REPORT;
procedure VTACHES3 is
  task type T is
    entry E (N : out INTEGER);
    entry FIN;
  end T;
  type REC is record
    A : INTEGER := 3;
    X, Y : T;
  end record;
  type TAB is array (1 .. 3) of T;
  type TABR is array (1 .. 2) of REC;
  type ACC is access T;
  type ACCR is access REC;
  NUMERO : INTEGER := 0;
  S : INTEGER := 0;
  V : INTEGER;
  K : INTEGER := 7;
  task SEP is entry E (N : out INTEGER); end SEP;

  task body T is
    MOI_MEME : INTEGER;
  begin
    NUMERO := NUMERO + 1;
    MOI_MEME := NUMERO;
    select
      accept E (N : out INTEGER) do N := MOI_MEME; end E;
    or
      accept FIN;
    or
      terminate;
    end select;
  end T;

  procedure UNITES is
    R : REC;
    A : TAB;
    B : TABR;
  begin
    R.X.E (V); S := S + V;
    R.Y.E (V); S := S + V;
    for I in A'RANGE loop A (I).E (V); S := S + V; end loop;
    for I in B'RANGE loop B (I).X.E (V); S := S + V; B (I).Y.FIN; end loop;
    if S /= 1 + 2 + 3 + 4 + 5 + 6 + 8 or R.A /= 3 then FAILED ("UNITES : S =" & INTEGER'IMAGE (S)); end if;
  end UNITES;

  procedure ALLOCATIONS is
    P : ACC;
    Q : ACCR;
    function NEUVE return ACC is
    begin
      return new T;
    end NEUVE;
  begin
    NUMERO := 100; S := 0;
    P := new T;
    P.E (V); S := S + V;
    Q := new REC;
    Q.X.E (V); S := S + V;
    Q.Y.E (V); S := S + V;
    P := NEUVE;
    P.all.E (V); S := S + V;
    if S /= 101 + 102 + 103 + 104 then FAILED ("ALLOCATIONS : S =" & INTEGER'IMAGE (S)); end if;
    declare
      type LOCAL is access T;
      L : LOCAL := new T;
    begin
      null;
    end;
    if NUMERO /= 105 then FAILED ("ALLOCATIONS : LOCAL"); end if;
  end ALLOCATIONS;

  procedure PAQUETS is
    package INTERNE is
      U : T;
      task SIMPLE is entry E; end SIMPLE;
    end INTERNE;
    package body INTERNE is
      W : T;
      task body SIMPLE is
      begin
        accept E;
        W.E (V); S := S + V;
      end SIMPLE;
    end INTERNE;
    generic
      BASE : INTEGER;
    package GEN is
      task G is entry E (N : out INTEGER); end G;
    end GEN;
    package body GEN is
      task body G is
      begin
        accept E (N : out INTEGER) do N := BASE; end E;
      end G;
    end GEN;
    package I1 is new GEN (1000);
    package I2 is new GEN (2000);
  begin
    NUMERO := 200; S := 0;
    INTERNE.U.E (V); S := S + V;
    INTERNE.SIMPLE.E;
    I1.G.E (V); S := S + V;
    I2.G.E (V); S := S + V;
  end PAQUETS;

  task body SEP is separate;

  procedure SEPAREES is
  begin
    SEP.E (V);
    if V /= 77 then FAILED ("SEPAREES"); end if;
  end SEPAREES;

begin
  TEST ("VTACHES3", "TACHES COMPOSANTES, ALLOUEES, EN PAQUETAGE, SEPAREES");
  UNITES;
  ALLOCATIONS;
  PAQUETS;
  if S /= 3213 then FAILED ("PAQUETS : S =" & INTEGER'IMAGE (S)); end if;
  SEPAREES;
  RESULT;
end VTACHES3;

separate (VTACHES3)
task body SEP is
begin
  accept E (N : out INTEGER) do N := 11 * K; end E;
end SEP;
