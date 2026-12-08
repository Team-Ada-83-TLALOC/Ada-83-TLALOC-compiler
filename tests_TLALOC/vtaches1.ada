-- vtaches1.ada : temoin tasking E2, en vrai Ada 83 (aucun WITH TASKING). Verifie : type tache et taches simples,
-- activation au BEGIN, appel d'entree et accept avec parametres de tous modes (scalaires, record, chaine non
-- contrainte), accept sans corps, RETURN dans un accept, exception du corps d'un accept recue par l'appelant,
-- attributs CALLABLE, TERMINATED et COUNT, blocs et sous-programmes maitres quittes par la fin, par EXIT, par
-- RETURN et par exception, tache declaree dans une tache, echec d'activation.

with REPORT;
procedure VTACHES1 is

  use REPORT;

  TRACE	: STRING (1 .. 100)	:= (others => ' ');
  LG	: NATURAL			:= 0;

  procedure NOTER (C : CHARACTER) is
  begin
    LG := LG + 1;
    TRACE (LG) := C;
  end NOTER;

  procedure VERIFIER (ATTENDUE, QUOI : STRING) is
  begin
    if  TRACE (1 .. LG) /= ATTENDUE  then
      FAILED (QUOI & " : TRACE = " & TRACE (1 .. LG) & ", ATTENDUE = " & ATTENDUE);
    end if;
    LG := 0;
  end VERIFIER;

  -- 1. tampon, producteur, consommateur

  procedure TAMPONS is
    type PAIRE is record
      A, B : INTEGER;
    end record;

    task type TAMPON is
      entry DEPOSER (C : in CHARACTER);
      entry RETIRER (C : out CHARACTER);
      entry DOUBLER (N : in out INTEGER);
      entry ECHANGER (P : in out PAIRE);
      entry LONGUEUR (S : in STRING; L : out NATURAL);
      entry FIN;
    end TAMPON;

    task PRODUCTEUR;
    T		: TAMPON;
    RECU		: STRING (1 .. 3);
    N		: INTEGER	:= 21;
    P		: PAIRE	:= (1, 2);
    L		: NATURAL	:= 0;

    task body TAMPON is
      X : CHARACTER := ' ';
    begin
      for I in 1 .. 3 loop
        accept DEPOSER (C : in CHARACTER) do
          X := C;
        end DEPOSER;
        accept RETIRER (C : out CHARACTER) do
          C := X;
        end RETIRER;
      end loop;
      accept DOUBLER (N : in out INTEGER) do
        N := 2 * N;
      end DOUBLER;
      accept ECHANGER (P : in out PAIRE) do
        P := (P.B, P.A);
      end ECHANGER;
      accept LONGUEUR (S : in STRING; L : out NATURAL) do
        L := S'LENGTH + S'FIRST;
        if  S /= "abcd"  then
          L := 0;
        end if;
      end LONGUEUR;
      accept FIN;
      NOTER ('f');
    end TAMPON;

    task body PRODUCTEUR is
    begin
      for C in CHARACTER range 'a' .. 'c' loop
        T.DEPOSER (C);
      end loop;
    end PRODUCTEUR;

  begin
    for I in 1 .. 3 loop
      T.RETIRER (RECU (I));
    end loop;
    T.DOUBLER (N);
    T.ECHANGER (P);
    T.LONGUEUR ("abcd", L);
    if  RECU /= "abc"  or  N /= 42  or  P /= (2, 1)  or  L /= 5  then
      FAILED ("TAMPONS : RECU = " & RECU & INTEGER'IMAGE (N) & INTEGER'IMAGE (P.A) & INTEGER'IMAGE (L));
    end if;
    if  not T'CALLABLE  or  T'TERMINATED  then
      FAILED ("TAMPONS : ATTRIBUTS AVANT LA FIN");
    end if;
    T.FIN;
    NOTER ('p');
  end TAMPONS;

  -- 2. RETURN dans un accept, exception dans un accept, COUNT

  procedure ACCEPTS is
    MON_ERREUR	: exception;

    task SERVEUR is
      entry E (I : in INTEGER; O : out INTEGER);
      entry COMPTER (N : out NATURAL);
    end SERVEUR;

    task AUTRE;
    R	: INTEGER	:= 0;
    C	: NATURAL	:= 9;

    task body SERVEUR is
    begin
      for K in 1 .. 3 loop
        begin
          accept E (I : in INTEGER; O : out INTEGER) do
            O := 1;
            if  I = 1  then
              return;
            elsif  I = 2  then
              begin
                O := 2;
                for J in 1 .. 5 loop
                  if  J = 2  then
                    return;
                  end if;
                end loop;
              exception
                when others =>  NOTER ('!');
              end;
            end if;
            raise MON_ERREUR;
          end E;
          NOTER ('n');
        exception
          when MON_ERREUR =>  NOTER ('s');
        end;
      end loop;
      while  COMPTER'COUNT = 0  loop
        delay 0.01;
      end loop;
      accept COMPTER (N : out NATURAL) do
        N := COMPTER'COUNT + E'COUNT;
      end COMPTER;
    end SERVEUR;

    task body AUTRE is
    begin
      null;
    end AUTRE;

  begin
    SERVEUR.E (1, R);
    if  R /= 1  then  FAILED ("RETURN DIRECT : R =" & INTEGER'IMAGE (R));  end if;
    SERVEUR.E (2, R);
    if  R /= 2  then  FAILED ("RETURN DANS UN BLOC : R =" & INTEGER'IMAGE (R));  end if;
    begin
      R := 7;
      SERVEUR.E (3, R);
      NOTER ('!');
    exception
      when MON_ERREUR =>  NOTER ('M');
    end;
    if  R /= 7  then  FAILED ("EXCEPTION : R MODIFIE");  end if;
    SERVEUR.COMPTER (C);
    if  C /= 0  then  FAILED ("COUNT =" & NATURAL'IMAGE (C));  end if;
  end ACCEPTS;

  -- 3. maitres

  procedure MAITRES is
    E	: exception;

    function F (X : INTEGER) return INTEGER is
      task T;
      task body T is
      begin
        delay 0.05;
        NOTER ('t');
      end T;
    begin
      if  X > 0  then
        return  X + 1;									-- attend T
      end if;
      raise E;
    end F;

  begin
    declare										-- fin normale
      task T;
      task body T is
      begin
        delay 0.05;
        NOTER ('a');
      end T;
    begin
      NOTER ('1');
    end;
    NOTER ('2');

    for I in 1 .. 3 loop								-- EXIT a travers un maitre
      declare
        task T;
        task body T is
        begin
          delay 0.05;
          NOTER ('b');
        end T;
      begin
        NOTER ('3');
        exit when  I = 2;
      end;
    end loop;
    NOTER ('4');

    if  F (1) /= 2  then  FAILED ("F");  end if;					-- RETURN
    NOTER ('5');

    begin										-- exception
      if  F (0) /= 2  then  FAILED ("F");  end if;
      NOTER ('!');
    exception
      when E =>  NOTER ('6');
    end;

    declare										-- tache dans une tache
      task MERE;
      task body MERE is
        task FILLE;
        task body FILLE is
        begin
          delay 0.05;
          NOTER ('f');
        end FILLE;
      begin
        NOTER ('m');
      end MERE;
    begin
      null;
    end;
    NOTER ('7');
  end MAITRES;

  -- 4. echec d'activation

  procedure ECHECS is
  begin
    declare
      task type TT;
      BONNE, MAUVAISE : TT;
      N : INTEGER := 0;
      task body TT is
        X : POSITIVE := IDENT_INT (N);						-- CONSTRAINT_ERROR pour la premiere
      begin
        NOTER ('b');
      end TT;
    begin
      NOTER ('!');
    exception
      when TASKING_ERROR =>  NOTER ('T');					-- LRM 9.3(3) : levee apres le BEGIN du bloc,
      when others =>  NOTER ('!');						-- donc traitee par le bloc lui-meme
    end;
  exception
    when others =>  NOTER ('?');
  end ECHECS;

begin
  TEST ("VTACHES1", "TASKING E2 : TACHES, ENTREES ET ACCEPT EN VRAI ADA");
  TAMPONS;
  VERIFIER ("fp", "TAMPONS");
  ACCEPTS;
  VERIFIER ("nnsM", "ACCEPTS");
  MAITRES;
  VERIFIER ("1a23b3b4t5t6mf7", "MAITRES");
  ECHECS;
  VERIFIER ("T", "ECHECS");
  RESULT;
end VTACHES1;
