-- taches2.ada : temoin du noyau TASKING, lot N1, ecrit "deja expanse".
-- Verifie : constructions maitresses emboitees (un bloc attend ses dependantes, pas celles du bloc englobant),
-- tache qui declare elle-meme des taches, echec d'activation (TASKING_ERROR chez le createur, les autres taches
-- de la liste restent activees), tache creee et jamais activee (terminee a la sortie du maitre), ordre des
-- reveils de DELAY, DELAY 0.0.

with REPORT, TASKING, SYSTEM;
procedure TACHES2 is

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

  -- 1. Reveils de DELAY : trois taches dorment 0.3, 0.1 et 0.2 s.

  procedure DORMEURS is
    T1, T2, T3	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;

    procedure DORMIR (C : CHARACTER; D : DURATION) is
    begin
      TASKING.FIN_D_ACTIVATION (TRUE);
      TASKING.ATTENDRE (D);
      NOTER (C);
    end DORMIR;

    procedure CORPS_1 is
    begin
      begin  DORMIR ('1', 0.3);  exception when others => TASKING.EXCEPTION_NON_TRAITEE;  end;
      TASKING.ACHEVER;
    end CORPS_1;
    procedure CORPS_2 is
    begin
      begin  DORMIR ('2', 0.1);  exception when others => TASKING.EXCEPTION_NON_TRAITEE;  end;
      TASKING.ACHEVER;
    end CORPS_2;
    procedure CORPS_3 is
    begin
      begin  DORMIR ('3', 0.2);  exception when others => TASKING.EXCEPTION_NON_TRAITEE;  end;
      TASKING.ACHEVER;
    end CORPS_3;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (T1, (CORPS_1'ADDRESS, 0, 5, 0), LISTE);
    TASKING.CREER_TACHE (T2, (CORPS_2'ADDRESS, 0, 5, 0), LISTE);
    TASKING.CREER_TACHE (T3, (CORPS_3'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    NOTER ('p');
    TASKING.ATTENDRE (0.0);
    NOTER ('q');
    TASKING.QUITTER_MAITRE;
    NOTER ('f');
  end DORMEURS;

  -- 2. Maitres emboites, et tache mere de taches.

  procedure FAMILLE is
    MERE, LENTE	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_LENTE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.3);
        NOTER ('L');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_LENTE;

    procedure CORPS_MERE is
    begin
      begin
        declare
          FILLE_A, FILLE_B	: TASKING.TACHE;
          LISTE_M		: TASKING.LISTE_D_ACTIVATION;

          procedure CORPS_FILLE_A is
          begin
            begin
              TASKING.FIN_D_ACTIVATION (TRUE);
              TASKING.ATTENDRE (0.1);
              NOTER ('a');
            exception when others => TASKING.EXCEPTION_NON_TRAITEE;
            end;
            TASKING.ACHEVER;
          end CORPS_FILLE_A;

          procedure CORPS_FILLE_B is
          begin
            begin
              TASKING.FIN_D_ACTIVATION (TRUE);
              NOTER ('b');
            exception when others => TASKING.EXCEPTION_NON_TRAITEE;
            end;
            TASKING.ACHEVER;
          end CORPS_FILLE_B;

        begin
          TASKING.CREER_TACHE (FILLE_A, (CORPS_FILLE_A'ADDRESS, 0, 5, 0), LISTE_M);
          TASKING.CREER_TACHE (FILLE_B, (CORPS_FILLE_B'ADDRESS, 0, 5, 0), LISTE_M);
          TASKING.ACTIVER (LISTE_M);
          TASKING.FIN_D_ACTIVATION (TRUE);
          NOTER ('M');								-- la mere finit avant ses filles
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;								-- attend FILLE_A
    end CORPS_MERE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (LENTE, (CORPS_LENTE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);

    TASKING.ENTRER_MAITRE;								-- bloc interne : maitre de MERE seulement
    declare
      LISTE_2	: TASKING.LISTE_D_ACTIVATION;
    begin
      TASKING.CREER_TACHE (MERE, (CORPS_MERE'ADDRESS, 0, 5, 0), LISTE_2);
      TASKING.ACTIVER (LISTE_2);
      NOTER ('1');
    end;
    TASKING.QUITTER_MAITRE;								-- attend MERE (donc FILLE_A), pas LENTE
    NOTER ('2');
    if  not TASKING.TERMINEE (MERE)  or  TASKING.TERMINEE (LENTE)  then
      FAILED ("LE BLOC INTERNE N'A PAS ATTENDU CE QU'IL FALLAIT");
    end if;

    TASKING.QUITTER_MAITRE;								-- attend LENTE
    NOTER ('3');
  end FAMILLE;

  -- 3. Echec d'activation et tache jamais activee.

  procedure ECHECS is
    BONNE, MAUVAISE, OUBLIEE	: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_BONNE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        NOTER ('B');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_BONNE;

    procedure CORPS_MAUVAISE is
    begin
      begin
        declare
          N : POSITIVE := IDENT_INT (0);						-- CONSTRAINT_ERROR dans la partie declarative
        begin
          TASKING.FIN_D_ACTIVATION (TRUE);
          NOTER ('X');
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_MAUVAISE;

  begin
    TASKING.ENTRER_MAITRE;
    begin
      TASKING.CREER_TACHE (BONNE,    (CORPS_BONNE'ADDRESS,    0, 5, 0), LISTE);
      TASKING.CREER_TACHE (MAUVAISE, (CORPS_MAUVAISE'ADDRESS, 0, 5, 0), LISTE);
      TASKING.ACTIVER (LISTE);
      FAILED ("PAS DE TASKING_ERROR APRES UN ECHEC D'ACTIVATION");
    exception
      when TASKING_ERROR =>  NOTER ('E');
    end;
    TASKING.QUITTER_MAITRE;
    if  not TASKING.TERMINEE (BONNE)  or  not TASKING.TERMINEE (MAUVAISE)  then
      FAILED ("TACHES NON TERMINEES APRES L'ECHEC");
    end if;

    TASKING.ENTRER_MAITRE;
    declare
      LISTE_2	: TASKING.LISTE_D_ACTIVATION;
    begin
      TASKING.CREER_TACHE (OUBLIEE, (CORPS_BONNE'ADDRESS, 0, 5, 0), LISTE_2);
      raise PROGRAM_ERROR;								-- exception avant l'activation
    exception
      when PROGRAM_ERROR =>  NOTER ('O');
    end;
    TASKING.QUITTER_MAITRE;
    if  not TASKING.TERMINEE (OUBLIEE)  then
      FAILED ("TACHE JAMAIS ACTIVEE NON TERMINEE");
    end if;
  end ECHECS;

begin
  TEST ("TACHES2", "TASKING LOT N1 : MAITRES, ACTIVATION, DELAY");

  DORMEURS;
  VERIFIER ("pq231f", "DORMEURS");
  FAMILLE;
  VERIFIER ("bM1a2L3", "FAMILLE");
  ECHECS;
  VERIFIER ("BEO", "ECHECS");

  RESULT;
end TACHES2;
