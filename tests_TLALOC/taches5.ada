-- taches5.ada : temoin du noyau TASKING, lot N2, ecrit "deja expanse".
-- Verifie les priorites (LRM 9.8) : une tache rechauffee plus prioritaire que la tache en cours prend la main
-- tout de suite ; un rendez-vous s'execute a la plus haute des priorites de l'appelant et du serveur.

with REPORT, TASKING, SYSTEM, CALENDAR;
procedure TACHES5 is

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

  -- 1. Le programme principal a la priorite 5 ; HAUTE 8, BASSE 3.

  procedure PREEMPTION is
    HAUTE, BASSE	: TASKING.TACHE;
    LISTE		: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_HAUTE is
      A : SYSTEM.ADDRESS;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        NOTER ('H');
        TASKING.ACCEPTER (1, A);
        NOTER ('h');
        TASKING.FIN_DE_RENDEZ_VOUS;							-- rechauffe le principal, moins prioritaire
        NOTER ('i');
        TASKING.ATTENDRE (0.05);
        NOTER ('j');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_HAUTE;

    procedure CORPS_BASSE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);						-- rechauffe le principal, plus prioritaire
        NOTER ('b');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_BASSE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (BASSE, (CORPS_BASSE'ADDRESS, 0, 3, 0), LISTE);
    TASKING.CREER_TACHE (HAUTE, (CORPS_HAUTE'ADDRESS, 1, 8, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    NOTER ('m');
    TASKING.APPELER (HAUTE, 1, LG'ADDRESS);
    NOTER ('n');
    TASKING.QUITTER_MAITRE;
  end PREEMPTION;

  -- 2. SERVEUR 2, MOYENNE 5, CLIENTE 8. Pendant le rendez-vous, SERVEUR passe devant MOYENNE.

  procedure RENDEZ_VOUS is
    SERVEUR, MOYENNE, CLIENTE	: TASKING.TACHE;
    LISTE			: TASKING.LISTE_D_ACTIVATION;

    procedure CORPS_SERVEUR is
      A	: SYSTEM.ADDRESS;
      T0	: CALENDAR.TIME;
      use CALENDAR;
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ACCEPTER (1, A);
        T0 := CLOCK;
        while  CLOCK - T0 < 0.1  loop  null;  end loop;				-- l'echeance de MOYENNE passe
        TASKING.ATTENDRE (0.0);							-- MOYENNE devient chaude ; SERVEUR garde la main
        NOTER ('S');
        TASKING.FIN_DE_RENDEZ_VOUS;
        NOTER ('s');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_SERVEUR;

    procedure CORPS_MOYENNE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.05);
        NOTER ('M');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_MOYENNE;

    procedure CORPS_CLIENTE is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.APPELER (SERVEUR, 1, LG'ADDRESS);
        NOTER ('C');
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CLIENTE;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (SERVEUR, (CORPS_SERVEUR'ADDRESS, 1, 2, 0), LISTE);
    TASKING.CREER_TACHE (MOYENNE, (CORPS_MOYENNE'ADDRESS, 0, 5, 0), LISTE);
    TASKING.CREER_TACHE (CLIENTE, (CORPS_CLIENTE'ADDRESS, 0, 8, 0), LISTE);
    TASKING.ACTIVER (LISTE);
    TASKING.QUITTER_MAITRE;
  end RENDEZ_VOUS;

begin
  TEST ("TACHES5", "TASKING LOT N2 : PRIORITES");
  PREEMPTION;
  VERIFIER ("Hmhinbj", "PREEMPTION");
  RENDEZ_VOUS;
  VERIFIER ("SCMs", "RENDEZ-VOUS");
  RESULT;
end TACHES5;
