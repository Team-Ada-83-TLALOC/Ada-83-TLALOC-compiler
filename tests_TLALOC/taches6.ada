-- taches6.ada : temoin du noyau TASKING, lot N3, ecrit "deja expanse".
-- Verifie : exception du corps d'un accept levee chez l'appelant et chez le serveur (LRM 11.5), alternative
-- TERMINATE (un serveur et son sous-serveur terminent quand leur maitre s'en va, pas avant la fin d'une soeur
-- encore active), ABORT d'une tache en DELAY, d'un serveur dont un appelant est en file, d'une cliente pendant
-- son rendez-vous, d'une tache et de ses dependantes, d'une tache par elle-meme.

with REPORT, TASKING, SYSTEM;
procedure TACHES6 is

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

  -- 1. accept E do raise ... end;

  procedure EXCEPTIONS is
    SERVEUR	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;
    MON_ERREUR	: exception;

    procedure CORPS_SERVEUR is
      A : SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        for I in 1 .. 3 loop
          begin
            TASKING.ACCEPTER (1, A);
            begin									-- le corps de l'accept
              if     I = 1  then  raise MON_ERREUR;
              elsif  I = 2  then  raise CONSTRAINT_ERROR;
              end if;
              NOTER ('c');
            exception
              when others =>  TASKING.FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;  raise;
            end;
            TASKING.FIN_DE_RENDEZ_VOUS;
          exception
            when MON_ERREUR       =>  NOTER ('s');
            when CONSTRAINT_ERROR =>  NOTER ('t');
          end;
        end loop;
      exception when others => FAILED ("EXCEPTION SORTIE DU SERVEUR");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 1, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    for I in 1 .. 3 loop
      begin
        TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
        NOTER ('n');
      exception
        when MON_ERREUR       =>  NOTER ('M');
        when CONSTRAINT_ERROR =>  NOTER ('C');
        when others           =>  FAILED ("AUTRE EXCEPTION CHEZ L'APPELANT");
      end;
    end loop;
    TASKING.QUITTER_MAITRE;
  end EXCEPTIONS;

  -- 2. loop select accept E; or terminate; end select; end loop;

  procedure TERMINAISONS is
    SERVEUR, OUVRIERE	: TASKING.TACHE;
    SOUS_SERVEUR		: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;
    SERVIS		: NATURAL	:= 0;

    procedure CORPS_SERVEUR is
    begin
      begin
        declare
          LISTE_S	: TASKING.LISTE_D_ACTIVATION;
          A	: SYSTEM.ADDRESS;
          K	: NATURAL;

          procedure CORPS_SOUS_SERVEUR is
            A	: SYSTEM.ADDRESS;
            K	: NATURAL;
          begin
            begin
              TASKING.FIN_D_ACTIVATION (TRUE);
              loop
                TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (TASKING.SANS_FIN, TRUE, K, A);
                TASKING.FIN_DE_RENDEZ_VOUS;
              end loop;
            exception when others => TASKING.EXCEPTION_NON_TRAITEE;
            end;
            TASKING.ACHEVER;
          end CORPS_SOUS_SERVEUR;

        begin
          TASKING.CREER_TACHE (SOUS_SERVEUR, (CORPS_SOUS_SERVEUR'ADDRESS, 1, 5, 0), LISTE_S);
          TASKING.ACTIVER (LISTE_S);
          TASKING.FIN_D_ACTIVATION (TRUE);
          loop
            TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (TASKING.SANS_FIN, TRUE, K, A);
            SERVIS := SERVIS + 1;
            TASKING.APPELER (SOUS_SERVEUR, 1, A);					-- le sous-serveur sert aussi
            TASKING.FIN_DE_RENDEZ_VOUS;
          end loop;
        end;
      exception when others => FAILED ("EXCEPTION DANS LE SERVEUR A TERMINATE");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      NOTER ('?');									-- jamais atteint : la tache termine dans le select
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_OUVRIERE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.15);							-- le maitre attend deja, le serveur est sur son TERMINATE
        TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);					-- mais il doit encore servir cet appel
        NOTER ('o');
      exception when others => FAILED ("L'OUVRIERE N'A PAS ETE SERVIE");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_OUVRIERE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR,  (CORPS_SERVEUR'ADDRESS,  1, 5, 0), LISTE);
    TASKING.CREER_TACHE (OUVRIERE, (CORPS_OUVRIERE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
    TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
    NOTER ('p');
    TASKING.QUITTER_MAITRE;
    NOTER ('q');
    if  SERVIS /= 3  or  not TASKING.TERMINEE (SERVEUR)  or  not TASKING.TERMINEE (SOUS_SERVEUR)
        or  not TASKING.TERMINEE (OUVRIERE)  then
      FAILED ("TERMINAISONS : SERVIS =" & INTEGER'IMAGE (SERVIS));
    end if;
  end TERMINAISONS;

  -- 3. abort

  procedure AVORTEMENTS is
    DORMEUSE, SERVEUR, CLIENTE, EN_FILE, MERE, SUICIDAIRE	: TASKING.TACHE;
    FILLE_1, FILLE_2	: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_DORMEUSE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (10.0);
        NOTER ('!');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_DORMEUSE;

    procedure CORPS_SERVEUR is
      A : SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ACCEPTER (1, A);							-- sert CLIENTE, qui sera avortee pendant ce temps
        TASKING.ATTENDRE (0.2);
        NOTER ('r');
        TASKING.FIN_DE_RENDEZ_VOUS;
        NOTER ('s');
        TASKING.ATTENDRE (10.0);							-- avorte a son tour, EN_FILE dans sa file
        NOTER ('!');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_CLIENTE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
        NOTER ('!');								-- avortee pendant le rendez-vous
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CLIENTE;

    procedure CORPS_EN_FILE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.05);
        begin
          TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);					-- jamais acceptee : le serveur est avorte
          NOTER ('!');
        exception
          when TASKING_ERROR =>  NOTER ('e');
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_EN_FILE;

    procedure CORPS_MERE is
    begin
      begin
        declare
          LISTE_M	: TASKING.LISTE_D_ACTIVATION;
        begin
          TASKING.CREER_TACHE (FILLE_1, (CORPS_DORMEUSE'ADDRESS, 0, 5, 0), LISTE_M);
          TASKING.CREER_TACHE (FILLE_2, (CORPS_DORMEUSE'ADDRESS, 0, 5, 0), LISTE_M);
          TASKING.ACTIVER (LISTE_M);
          TASKING.FIN_D_ACTIVATION (TRUE);
          TASKING.ATTENDRE (10.0);
          NOTER ('!');
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_MERE;

    procedure CORPS_SUICIDAIRE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        NOTER ('k');
        TASKING.DESIGNER (TASKING.MOI);  TASKING.AVORTER;					-- abort SUICIDAIRE;
        NOTER ('!');
      exception when others => NOTER ('!');  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SUICIDAIRE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (DORMEUSE,   (CORPS_DORMEUSE'ADDRESS,   0, 5, 0), LISTE);
    TASKING.CREER_TACHE (SERVEUR,    (CORPS_SERVEUR'ADDRESS,    1, 5, 0), LISTE);
    TASKING.CREER_TACHE (CLIENTE,    (CORPS_CLIENTE'ADDRESS,    0, 5, 0), LISTE);
    TASKING.CREER_TACHE (EN_FILE,    (CORPS_EN_FILE'ADDRESS,    0, 5, 0), LISTE);
    TASKING.CREER_TACHE (MERE,       (CORPS_MERE'ADDRESS,       0, 5, 0), LISTE);
    TASKING.CREER_TACHE (SUICIDAIRE, (CORPS_SUICIDAIRE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.ATTENDRE (0.1);

    if  not TASKING.TERMINEE (SUICIDAIRE)  then  FAILED ("SUICIDAIRE NON TERMINEE");  end if;

    TASKING.DESIGNER (DORMEUSE);  TASKING.DESIGNER (CLIENTE);  TASKING.DESIGNER (MERE);  TASKING.AVORTER;					-- abort DORMEUSE, CLIENTE, MERE;
    if  not TASKING.TERMINEE (DORMEUSE)  or  TASKING.APPELABLE (DORMEUSE)  then
      FAILED ("DORMEUSE NON TERMINEE");
    end if;
    if  not TASKING.TERMINEE (MERE)  or  not TASKING.TERMINEE (FILLE_1)  or  not TASKING.TERMINEE (FILLE_2)  then
      FAILED ("MERE ET FILLES NON TERMINEES");
    end if;
    if  TASKING.TERMINEE (CLIENTE)  or  TASKING.APPELABLE (CLIENTE)  then		-- anormale : son rendez-vous dure encore
      FAILED ("CLIENTE : DEVRAIT ETRE ANORMALE");
    end if;
    NOTER ('a');

    TASKING.ATTENDRE (0.2);								-- le rendez-vous est fini
    if  not TASKING.TERMINEE (CLIENTE)  then  FAILED ("CLIENTE NON TERMINEE APRES SON RENDEZ-VOUS");  end if;
    NOTER ('b');

    TASKING.DESIGNER (SERVEUR);  TASKING.AVORTER;							-- EN_FILE recoit TASKING_ERROR
    begin
      TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
      FAILED ("APPEL D'UNE TACHE AVORTEE SANS TASKING_ERROR");
    exception
      when TASKING_ERROR =>  NOTER ('f');
    end;
    TASKING.QUITTER_MAITRE;
  end AVORTEMENTS;

begin
  TEST ("TACHES6", "TASKING LOT N3 : EXCEPTIONS EN RENDEZ-VOUS, TERMINATE, ABORT");
  EXCEPTIONS;
  VERIFIER ("sMtCcn", "EXCEPTIONS");
  TERMINAISONS;
  VERIFIER ("poq", "TERMINAISONS");
  AVORTEMENTS;
  VERIFIER ("karsbfe", "AVORTEMENTS");
  RESULT;
end TACHES6;
