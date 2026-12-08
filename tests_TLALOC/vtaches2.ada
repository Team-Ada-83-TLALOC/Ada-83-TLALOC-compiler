-- vtaches2.ada : temoin tasking E3, en vrai Ada 83. Verifie : attente selective (gardes, DELAY, ELSE, TERMINATE,
-- PROGRAM_ERROR si tout est ferme), appels conditionnel et temporise, familles d'entrees (bornes non statiques,
-- indice hors bornes, COUNT), ABORT, pragma PRIORITY, clause et attribut STORAGE_SIZE.

with REPORT, SYSTEM;
procedure VTACHES2 is

  use REPORT;

  pragma PRIORITY (4);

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

  -- 1. tampon borne : gardes et TERMINATE

  procedure TAMPONS is
    task TAMPON is
      entry DEPOSER (C : in CHARACTER);
      entry RETIRER (C : out CHARACTER);
    end TAMPON;

    task PRODUCTEUR;
    RECU	: STRING (1 .. 6);

    task body TAMPON is
      CONTENU	: STRING (1 .. 2);
      N, TETE, QUEUE	: NATURAL	:= 0;
    begin
      loop
        select
          when N < 2 =>
            accept DEPOSER (C : in CHARACTER) do
              CONTENU (QUEUE + 1) := C;
            end DEPOSER;
            QUEUE := (QUEUE + 1) mod 2;
            N := N + 1;
        or
          when N > 0 =>
            accept RETIRER (C : out CHARACTER) do
              C := CONTENU (TETE + 1);
            end RETIRER;
            TETE := (TETE + 1) mod 2;
            N := N - 1;
        or
          terminate;
        end select;
      end loop;
    end TAMPON;

    task body PRODUCTEUR is
    begin
      for C in CHARACTER range 'a' .. 'f' loop
        TAMPON.DEPOSER (C);
      end loop;
    end PRODUCTEUR;

  begin
    for I in RECU'RANGE loop
      TAMPON.RETIRER (RECU (I));
    end loop;
    if  RECU /= "abcdef"  then
      FAILED ("TAMPONS : RECU = " & RECU);
    end if;
    NOTER ('p');
  end TAMPONS;									-- le tampon termine ici

  -- 2. DELAY, ELSE, select ferme, appels conditionnel et temporise

  procedure SELECTS is
    task SERVEUR is
      entry E (I : in INTEGER);
      entry SUITE;
    end SERVEUR;
    X	: INTEGER	:= 0;

    task body SERVEUR is
    begin
      select									-- personne n'appelle : le plus court delai
        accept E (I : in INTEGER);
        NOTER ('!');
      or
        delay 5.0;
        NOTER ('!');
      or
        when IDENT_BOOL (TRUE) =>
          delay 0.05;
          NOTER ('d');
      or
        when IDENT_BOOL (FALSE) =>
          delay 0.01;
          NOTER ('!');
      end select;

      select									-- personne n'appelle : else
        accept E (I : in INTEGER);
        NOTER ('!');
      else
        NOTER ('e');
      end select;

      begin									-- tout est ferme
        select
          when IDENT_BOOL (FALSE) =>
            accept E (I : in INTEGER);
        or
          when IDENT_BOOL (FALSE) =>
            delay 1.0;
        end select;
        NOTER ('!');
      exception
        when PROGRAM_ERROR =>  NOTER ('P');
      end;

      accept SUITE;
      delay 0.2;								-- les appels bornes du principal echouent
      select
        accept E (I : in INTEGER) do
          X := I;
        end E;
        NOTER ('a');
      or
        delay 5.0;
        NOTER ('!');
      end select;
      delay 0.05;
      accept E (I : in INTEGER) do						-- l'appel conditionnel du principal reussit
        X := X + I;
      end E;
    end SERVEUR;

  begin
    SERVEUR.SUITE;
    select									-- le serveur dort
      SERVEUR.E (1);
      NOTER ('!');
    else
      NOTER ('c');
    end select;
    select
      SERVEUR.E (2);
      NOTER ('!');
    or
      delay 0.05;
      NOTER ('t');
    end select;
    select									-- il se reveille avant l'echeance
      SERVEUR.E (10);
      NOTER ('T');
    or
      delay 5.0;
      NOTER ('!');
    end select;
    delay 0.1;									-- il attend sur son accept
    select
      SERVEUR.E (5);
      NOTER ('C');
    else
      NOTER ('!');
    end select;
    if  X /= 15  then  FAILED ("SELECTS : X =" & INTEGER'IMAGE (X));  end if;
  end SELECTS;

  -- 3. familles d'entrees

  procedure FAMILLES is
    N	: INTEGER	:= IDENT_INT (3);
    type COULEUR is (ROUGE, VERT, BLEU);

    task T is
      entry AVANT;
      entry F (2 .. N) (X : in out INTEGER);
      entry MILIEU (C : out CHARACTER);
      entry G (COULEUR) (K : out COULEUR);
      entry COMPTE (I : in INTEGER; NB : out NATURAL);
    end T;
    V	: INTEGER	:= 1;
    C	: CHARACTER	:= ' ';
    K	: COULEUR	:= ROUGE;
    NB	: NATURAL	:= 0;

    task body T is
    begin
      accept AVANT;
      for I in reverse 2 .. 3 loop
        accept F (I) (X : in out INTEGER) do
          X := 10 * X + I;
        end F;
      end loop;
      accept MILIEU (C : out CHARACTER) do
        C := 'm';
      end MILIEU;
      for J in 1 .. 2 loop
        select
          accept G (BLEU) (K : out COULEUR) do
            K := BLEU;
          end G;
        or
          accept G (VERT) (K : out COULEUR) do
            K := VERT;
          end G;
        end select;
      end loop;
      accept COMPTE (I : in INTEGER; NB : out NATURAL) do
        NB := F (I)'COUNT + G (ROUGE)'COUNT + AVANT'COUNT;
      end COMPTE;
    end T;

  begin
    T.AVANT;
    T.F (3) (V);
    T.F (2) (V);
    T.MILIEU (C);
    T.G (VERT) (K);
    if  V /= 132  or  C /= 'm'  or  K /= VERT  then
      FAILED ("FAMILLES : V =" & INTEGER'IMAGE (V) & ' ' & C);
    end if;
    T.G (BLEU) (K);
    if  K /= BLEU  then  FAILED ("FAMILLES : G (BLEU)");  end if;
    T.COMPTE (2, NB);
    if  NB /= 0  then  FAILED ("FAMILLES : COUNT");  end if;
    begin
      T.F (IDENT_INT (4)) (V);
      NOTER ('!');
    exception
      when CONSTRAINT_ERROR =>  NOTER ('K');
    end;
  end FAMILLES;

  -- 4. abort

  procedure AVORTEMENTS is
    task type DORMEUSE;
    task SERVEUR is
      entry E;
    end SERVEUR;
    task CLIENTE;
    task MERE;
    task SUICIDAIRE;
    D	: DORMEUSE;

    task body DORMEUSE is
    begin
      delay 10.0;
      NOTER ('!');
    end DORMEUSE;

    task body SERVEUR is
    begin
      accept E do
        delay 0.2;
        NOTER ('r');
      end E;
      NOTER ('s');
      loop
        select
          accept E;
        or
          terminate;
        end select;
      end loop;
    end SERVEUR;

    task body CLIENTE is
    begin
      SERVEUR.E;
      NOTER ('!');
    end CLIENTE;

    task body MERE is
      F1, F2 : DORMEUSE;
    begin
      delay 10.0;
      NOTER ('!');
    end MERE;

    task body SUICIDAIRE is
    begin
      NOTER ('k');
      abort SUICIDAIRE;
      NOTER ('!');
    end SUICIDAIRE;

  begin
    delay 0.1;
    if  not SUICIDAIRE'TERMINATED  then  FAILED ("SUICIDAIRE NON TERMINEE");  end if;
    abort D, CLIENTE, MERE;
    if  not D'TERMINATED  or  D'CALLABLE  or  not MERE'TERMINATED  then
      FAILED ("AVORTEES NON TERMINEES");
    end if;
    if  CLIENTE'TERMINATED  or  CLIENTE'CALLABLE  then
      FAILED ("CLIENTE : DEVRAIT ETRE ANORMALE");
    end if;
    NOTER ('a');
    delay 0.2;
    if  not CLIENTE'TERMINATED  then  FAILED ("CLIENTE NON TERMINEE");  end if;
    NOTER ('b');
    abort SERVEUR;
    begin
      SERVEUR.E;
      NOTER ('!');
    exception
      when TASKING_ERROR =>  NOTER ('f');
    end;
  end AVORTEMENTS;

  -- 5. priorites et taille

  procedure PRIORITES is
    task type HAUTE is
      pragma PRIORITY (8);
      entry E;
    end HAUTE;
    task type BASSE is
      pragma PRIORITY (2);
    end BASSE;
    for HAUTE'STORAGE_SIZE use 4 * IDENT_INT (50_000);

    B	: BASSE;
    H	: HAUTE;

    task body HAUTE is
    begin
      NOTER ('H');
      accept E;
      NOTER ('h');
    end HAUTE;

    task body BASSE is
    begin
      NOTER ('B');
    end BASSE;

  begin
    NOTER ('m');								-- H a couru jusqu'a son accept, B attend
    H.E;									-- H reprend la main avant le principal
    NOTER ('n');
    if  HAUTE'STORAGE_SIZE < 200_000  or  BASSE'STORAGE_SIZE < 1  or  H'STORAGE_SIZE < 200_000  then
      FAILED ("STORAGE_SIZE");
    end if;
  end PRIORITES;

begin
  TEST ("VTACHES2", "TASKING E3 : SELECT, ABORT, FAMILLES, PRIORITES EN VRAI ADA");
  TAMPONS;
  VERIFIER ("p", "TAMPONS");
  SELECTS;
  VERIFIER ("dePctaTC", "SELECTS");
  FAMILLES;
  VERIFIER ("K", "FAMILLES");
  AVORTEMENTS;
  VERIFIER ("karsbf", "AVORTEMENTS");
  PRIORITES;
  VERIFIER ("HmhnB", "PRIORITES");
  RESULT;
end VTACHES2;
