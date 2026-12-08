-- taches7.ada : temoin du noyau TASKING, lot N3 (suite), ecrit "deja expanse".
-- Verifie : ABORT d'une tache pendant son activation (celle qui l'active repart sans TASKING_ERROR), d'une mere
-- dont la fille est cliente d'un rendez-vous en cours (toutes deux anormales jusqu'a la fin du rendez-vous),
-- d'un serveur en attente sur un TERMINATE et de sa dependante, d'un serveur dont un appelant temporise est en
-- file ; exception levee dans un accept emboite, recue par les deux appelants.

with REPORT, TASKING, SYSTEM;
procedure TACHES7 is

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

  -- 1. abort pendant l'activation

  procedure ACTIVATION is
    TUEUSE, LENTE	: TASKING.TACHE;
    LISTE_1, LISTE_2	: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_TUEUSE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.05);
        NOTER ('k');
        TASKING.DESIGNER (LENTE);  TASKING.AVORTER;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_TUEUSE;

    procedure CORPS_LENTE is
    begin
      begin
        TASKING.ATTENDRE (5.0);							-- dans sa partie declarative
        NOTER ('!');
        TASKING.FIN_D_ACTIVATION (TRUE);
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_LENTE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (TUEUSE, (CORPS_TUEUSE'ADDRESS, 0, 5, 0), LISTE_1);
    TASKING.ACTIVER (LISTE_1);
    TASKING.CREER_TACHE (LENTE,  (CORPS_LENTE'ADDRESS,  0, 5, 0), LISTE_2);
    begin
      TASKING.ACTIVER (LISTE_2);							-- rendue par l'avortement de LENTE
      NOTER ('a');
    exception
      when TASKING_ERROR =>  NOTER ('!');
    end;
    if  not TASKING.TERMINEE (LENTE)  then  FAILED ("LENTE NON TERMINEE");  end if;
    TASKING.QUITTER_MAITRE;
  end ACTIVATION;

  -- 2. une mere avortee dont la fille est en rendez-vous

  procedure ANORMALES is
    SERVEUR, MERE, FILLE	: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_SERVEUR is
      A : SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ACCEPTER (1, A);
        TASKING.ATTENDRE (0.2);
        NOTER ('r');
        TASKING.FIN_DE_RENDEZ_VOUS;
        NOTER ('s');
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_FILLE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
        NOTER ('!');
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_FILLE;

    procedure CORPS_MERE is
    begin
      begin
        declare
          LISTE_M	: TASKING.LISTE_D_ACTIVATION;
        begin
          TASKING.CREER_TACHE (FILLE, (CORPS_FILLE'ADDRESS, 0, 5, 0), LISTE_M);
          TASKING.ACTIVER (LISTE_M);
          TASKING.FIN_D_ACTIVATION (TRUE);
          TASKING.ATTENDRE (5.0);
          NOTER ('!');
        end;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_MERE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 1, 5, 0), LISTE);
    TASKING.CREER_TACHE (MERE,    (CORPS_MERE'ADDRESS,    0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.ATTENDRE (0.05);
    TASKING.DESIGNER (MERE);  TASKING.AVORTER;
    if  TASKING.TERMINEE (MERE)  or  TASKING.TERMINEE (FILLE)
        or  TASKING.APPELABLE (MERE)  or  TASKING.APPELABLE (FILLE)  then
      FAILED ("MERE ET FILLE DEVRAIENT ETRE ANORMALES");
    end if;
    NOTER ('a');
    TASKING.ATTENDRE (0.3);
    if  not TASKING.TERMINEE (MERE)  or  not TASKING.TERMINEE (FILLE)  then
      FAILED ("MERE ET FILLE NON TERMINEES APRES LE RENDEZ-VOUS");
    end if;
    NOTER ('b');
    TASKING.QUITTER_MAITRE;
  end ANORMALES;

  -- 3. abort d'un serveur sur TERMINATE, et d'un serveur dont un appelant temporise attend

  procedure SERVEURS is
    PATIENT, OCCUPE, DEPENDANTE, CLIENTE	: TASKING.TACHE;
    LISTE					: TASKING.LISTE_D_ACTIVATION;
    ACCEPTEE				: BOOLEAN;

    procedure CORPS_DEPENDANTE is
      A	: SYSTEM.ADDRESS;
      K	: NATURAL;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (TASKING.SANS_FIN, TRUE, K, A);
        NOTER ('!');
        TASKING.FIN_DE_RENDEZ_VOUS;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_DEPENDANTE;

    procedure CORPS_PATIENT is
    begin
      begin
        declare
          LISTE_P	: TASKING.LISTE_D_ACTIVATION;
          A	: SYSTEM.ADDRESS;
          K	: NATURAL;
        begin
          TASKING.CREER_TACHE (DEPENDANTE, (CORPS_DEPENDANTE'ADDRESS, 1, 5, 0), LISTE_P);
          TASKING.ACTIVER (LISTE_P);
          TASKING.FIN_D_ACTIVATION (TRUE);
          TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (TASKING.SANS_FIN, TRUE, K, A);
          NOTER ('!');
          TASKING.FIN_DE_RENDEZ_VOUS;
        end;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_PATIENT;

    procedure CORPS_OCCUPE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (5.0);							-- n'accepte jamais
        NOTER ('!');
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_OCCUPE;

    procedure CORPS_CLIENTE is
      OK : BOOLEAN;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        begin
          TASKING.APPELER_AVANT (OCCUPE, 1, LG'ADDRESS, 5.0, OK);
          NOTER ('!');
        exception
          when TASKING_ERROR =>  NOTER ('e');
        end;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CLIENTE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (PATIENT, (CORPS_PATIENT'ADDRESS, 1, 5, 0), LISTE);
    TASKING.CREER_TACHE (OCCUPE,  (CORPS_OCCUPE'ADDRESS,  1, 5, 0), LISTE);
    TASKING.CREER_TACHE (CLIENTE, (CORPS_CLIENTE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.ATTENDRE (0.05);
    TASKING.DESIGNER (PATIENT);  TASKING.DESIGNER (OCCUPE);  TASKING.AVORTER;
    if  not TASKING.TERMINEE (PATIENT)  or  not TASKING.TERMINEE (DEPENDANTE)  or  not TASKING.TERMINEE (OCCUPE)  then
      FAILED ("SERVEURS NON TERMINES");
    end if;
    NOTER ('a');
    begin
      TASKING.APPELER_AVANT (DEPENDANTE, 1, LG'ADDRESS, 0.0, ACCEPTEE);
      NOTER ('!');
    exception
      when TASKING_ERROR =>  NOTER ('f');
    end;
    TASKING.QUITTER_MAITRE;
  end SERVEURS;

  -- 4. accept E1 do accept E2 do raise ... end; end;

  procedure EMBOITES is
    SERVEUR, SECONDE	: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;
    MON_ERREUR		: exception;

    procedure CORPS_SERVEUR is
      A1, A2 : SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        begin
          TASKING.ACCEPTER (1, A1);
          begin
            TASKING.ACCEPTER (2, A2);
            begin
              raise MON_ERREUR;
            exception
              when others =>  TASKING.FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;  raise;
            end;
            TASKING.FIN_DE_RENDEZ_VOUS;
          exception
            when others =>  TASKING.FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;  raise;
          end;
          TASKING.FIN_DE_RENDEZ_VOUS;
        exception
          when MON_ERREUR =>  NOTER ('s');
        end;
        if  TASKING.NOMBRE_D_APPELANTS (1) /= 0  or  TASKING.NOMBRE_D_APPELANTS (2) /= 0  then
          FAILED ("IL RESTE DES APPELANTS");
        end if;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_SECONDE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        begin
          TASKING.APPELER (SERVEUR, 2, LG'ADDRESS);
          NOTER ('!');
        exception
          when MON_ERREUR =>  NOTER ('2');
        end;
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SECONDE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 2, 5, 0), LISTE);
    TASKING.CREER_TACHE (SECONDE, (CORPS_SECONDE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    begin
      TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
      NOTER ('!');
    exception
      when MON_ERREUR =>  NOTER ('1');
    end;
    TASKING.QUITTER_MAITRE;
  end EMBOITES;

begin
  TEST ("TACHES7", "TASKING LOT N3 : ABORT ET ACTIVATION, TACHES ANORMALES, ACCEPT EMBOITES");
  ACTIVATION;
  VERIFIER ("ka", "ACTIVATION");
  ANORMALES;
  VERIFIER ("arsb", "ANORMALES");
  SERVEURS;
  VERIFIER ("afe", "SERVEURS");
  EMBOITES;
  VERIFIER ("s21", "EMBOITES");
  RESULT;
end TACHES7;
