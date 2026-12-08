-- taches4.ada : temoin du noyau TASKING, lot N2, ecrit "deja expanse".
-- Verifie : attente selective a gardes (tampon borne), ELSE, DELAY echu et DELAY devance par un appel,
-- PROGRAM_ERROR quand rien n'est ouvert, appel conditionnel refuse puis accepte, appel temporise echu
-- (l'appelant quitte la file) puis accepte.

with REPORT, TASKING, SYSTEM;
procedure TACHES4 is

  use REPORT;

  type BLOC_ENTIER is record
    V : INTEGER;
  end record;

  -- 1. Tampon borne :  select  when N < 3 => accept DEPOSER ...  or  when N > 0 => accept RETIRER ...  end select;

  procedure TAMPON_BORNE is
    DEPOSER	: constant := 1;
    RETIRER	: constant := 2;
    TAMPON, PRODUCTEUR, CONSOMMATEUR	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;
    MAXIMUM		: NATURAL	:= 0;
    SOMME		: INTEGER	:= 0;

    procedure CORPS_TAMPON is
    begin
      begin
        declare
          CASES	: array (0 .. 2) of INTEGER;
          N, TETE	: NATURAL	:= 0;
          A	: SYSTEM.ADDRESS;
          K	: NATURAL;
        begin
          TASKING.FIN_D_ACTIVATION (TRUE);
          for I in 1 .. 40 loop
            if  N < 3  then  TASKING.OUVRIR (1, DEPOSER);  end if;
            if  N > 0  then  TASKING.OUVRIR (2, RETIRER);  end if;
            TASKING.SELECTIONNER (TASKING.SANS_FIN, FALSE, K, A);
            declare
              P : BLOC_ENTIER;
              for P use at A;
            begin
              if  K = 1  then
                CASES ((TETE + N) mod 3) := P.V;
                N := N + 1;
                if  N > MAXIMUM  then  MAXIMUM := N;  end if;
              else
                P.V  := CASES (TETE);
                TETE := (TETE + 1) mod 3;
                N    := N - 1;
              end if;
            end;
            TASKING.FIN_DE_RENDEZ_VOUS;
          end loop;
        end;
      exception when others => FAILED ("EXCEPTION DANS LE TAMPON");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_TAMPON;

    procedure CORPS_PRODUCTEUR is
      P : BLOC_ENTIER;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        for I in 1 .. 20 loop
          P.V := I;
          TASKING.APPELER (TAMPON, DEPOSER, P'ADDRESS);
        end loop;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_PRODUCTEUR;

    procedure CORPS_CONSOMMATEUR is
      P : BLOC_ENTIER;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.1);							-- le producteur remplit le tampon
        for I in 1 .. 20 loop
          TASKING.APPELER (TAMPON, RETIRER, P'ADDRESS);
          if  P.V /= I  then  FAILED ("TAMPON : RECU" & INTEGER'IMAGE (P.V));  end if;
          SOMME := SOMME + P.V;
        end loop;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CONSOMMATEUR;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (TAMPON,       (CORPS_TAMPON'ADDRESS,       2, 5, 0), LISTE);
    TASKING.CREER_TACHE (PRODUCTEUR,   (CORPS_PRODUCTEUR'ADDRESS,   0, 5, 0), LISTE);
    TASKING.CREER_TACHE (CONSOMMATEUR, (CORPS_CONSOMMATEUR'ADDRESS, 0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.QUITTER_MAITRE;
    if  SOMME /= 210  or  MAXIMUM /= 3  then
      FAILED ("TAMPON : SOMME =" & INTEGER'IMAGE (SOMME) & ", MAXIMUM =" & INTEGER'IMAGE (MAXIMUM));
    end if;
  end TAMPON_BORNE;

  -- 2. ELSE, DELAY, gardes toutes fermees.

  procedure SELECTIONS is
    SERVEUR, CLIENT	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;
    SANS_APPEL, ECHUS, TROP_TOT	: NATURAL	:= 0;
    FERME_VU	: BOOLEAN	:= FALSE;

    procedure CORPS_SERVEUR is
      A	: SYSTEM.ADDRESS;
      K	: NATURAL;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);

        loop										-- select accept E; else ... end select;
          TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (0.0, FALSE, K, A);
          exit when  K = 1;
          SANS_APPEL := SANS_APPEL + 1;
          TASKING.ATTENDRE (0.02);
        end loop;
        TASKING.FIN_DE_RENDEZ_VOUS;

        TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (0.05, FALSE, K, A);			-- personne n'appelle : le DELAY echoit
        if  K = 0  then  ECHUS := ECHUS + 1;  else  TASKING.FIN_DE_RENDEZ_VOUS;  end if;

        TASKING.OUVRIR (1, 1);  TASKING.SELECTIONNER (5.0, FALSE, K, A);			-- le client appelle avant 5 s
        if  K = 1  then  TASKING.FIN_DE_RENDEZ_VOUS;  else  TROP_TOT := TROP_TOT + 1;  end if;

        begin										-- select when FALSE => accept E; end select;
          if  IDENT_BOOL (FALSE)  then  TASKING.OUVRIR (1, 1);  end if;
          TASKING.SELECTIONNER (TASKING.SANS_FIN, FALSE, K, A);
        exception
          when PROGRAM_ERROR =>  FERME_VU := TRUE;
        end;
      exception when others => FAILED ("EXCEPTION DANS LE SERVEUR");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_CLIENT is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.1);
        TASKING.APPELER (SERVEUR, 1, SANS_APPEL'ADDRESS);
        TASKING.ATTENDRE (0.2);
        TASKING.APPELER (SERVEUR, 1, SANS_APPEL'ADDRESS);
      exception when others => FAILED ("EXCEPTION DANS LE CLIENT");  TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CLIENT;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 1, 5, 0), LISTE);
    TASKING.CREER_TACHE (CLIENT,  (CORPS_CLIENT'ADDRESS,  0, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.QUITTER_MAITRE;
    if  SANS_APPEL < 2  or  ECHUS /= 1  or  TROP_TOT /= 0  or  not FERME_VU  then
      FAILED ("SELECTIONS : SANS_APPEL =" & INTEGER'IMAGE (SANS_APPEL) & ", ECHUS =" & INTEGER'IMAGE (ECHUS)
	      & ", TROP_TOT =" & INTEGER'IMAGE (TROP_TOT) & ", FERME_VU = " & BOOLEAN'IMAGE (FERME_VU));
    end if;
  end SELECTIONS;

  -- 3. Appels conditionnels et temporises.

  procedure APPELS is
    SERVEUR	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;
    FAIT		: BOOLEAN;
    EN_FILE	: NATURAL	:= 99;
    SERVIS	: NATURAL	:= 0;

    procedure CORPS_SERVEUR is
      A	: SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.3);							-- occupe : les premiers appels echouent
        EN_FILE := TASKING.NOMBRE_D_APPELANTS (1);
        for I in 1 .. 2 loop
          TASKING.ACCEPTER (1, A);
          SERVIS := SERVIS + 1;
          TASKING.FIN_DE_RENDEZ_VOUS;
        end loop;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 1, 5, 0), LISTE);
    TASKING.ACTIVER (LISTE);

    TASKING.APPELER_AVANT (SERVEUR, 1, FAIT'ADDRESS, 0.0, FAIT);			-- select SERVEUR.E; else ... end select;
    if  FAIT  then  FAILED ("APPEL CONDITIONNEL ACCEPTE PAR UN SERVEUR OCCUPE");  end if;

    TASKING.APPELER_AVANT (SERVEUR, 1, FAIT'ADDRESS, 0.1, FAIT);			-- select SERVEUR.E; or delay 0.1; end select;
    if  FAIT  then  FAILED ("APPEL TEMPORISE ACCEPTE PAR UN SERVEUR OCCUPE");  end if;

    TASKING.APPELER_AVANT (SERVEUR, 1, FAIT'ADDRESS, 5.0, FAIT);			-- le serveur accepte avant 5 s
    if  not FAIT  then  FAILED ("APPEL TEMPORISE NON ACCEPTE");  end if;

    TASKING.ATTENDRE (0.05);								-- le serveur attend sur son second accept
    TASKING.APPELER_AVANT (SERVEUR, 1, FAIT'ADDRESS, 0.0, FAIT);
    if  not FAIT  then  FAILED ("APPEL CONDITIONNEL NON ACCEPTE PAR UN SERVEUR QUI ATTEND");  end if;

    TASKING.QUITTER_MAITRE;
    if  EN_FILE /= 1  or  SERVIS /= 2  then						-- l'appel echu a quitte la file
      FAILED ("APPELS : EN_FILE =" & INTEGER'IMAGE (EN_FILE) & ", SERVIS =" & INTEGER'IMAGE (SERVIS));
    end if;
  end APPELS;

begin
  TEST ("TACHES4", "TASKING LOT N2 : ATTENTE SELECTIVE, APPELS CONDITIONNELS ET TEMPORISES");
  TAMPON_BORNE;
  SELECTIONS;
  APPELS;
  RESULT;
end TACHES4;
