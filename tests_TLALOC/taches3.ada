-- taches3.ada : temoin du noyau TASKING, lot N1, ecrit "deja expanse".
-- Verifie le reemploi des blocs memoire : 10 000 taches creees et terminees une a une (le tas de 64 Mio n'en
-- tiendrait pas 500 sans reemploi), puis 40 taches vivantes ensemble qui appellent toutes une meme entree.

with REPORT, TASKING, SYSTEM;
procedure TACHES3 is

  use REPORT;

  COMPTE	: NATURAL	:= 0;

  procedure UNE_PAR_UNE (N : NATURAL) is

    procedure CORPS is
    begin
      begin
        declare
          T : array (1 .. IDENT_INT (100)) of INTEGER;					-- un peu de co-pile
        begin
          TASKING.FIN_D_ACTIVATION (TRUE);
          T (100) := 1;
          COMPTE := COMPTE + T (100);
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS;

  begin
    for I in 1 .. N loop
      TASKING.ENTRER_MAITRE;
      declare
        T	: TASKING.TACHE;
        LISTE	: TASKING.LISTE_D_ACTIVATION;
      begin
        TASKING.CREER_TACHE (T, (CORPS'ADDRESS, 0, 5, 0), LISTE);
        TASKING.ACTIVER (LISTE);
      end;
      TASKING.QUITTER_MAITRE;
    end loop;
  end UNE_PAR_UNE;

  procedure ENSEMBLE (N : NATURAL) is

    GUICHET	: TASKING.TACHE;
    CLIENTS	: array (1 .. N) of TASKING.TACHE;
    LISTE	: TASKING.LISTE_D_ACTIVATION;
    SERVIS	: NATURAL	:= 0;

    procedure CORPS_GUICHET is
    begin
      begin
        declare
          A : SYSTEM.ADDRESS;
        begin
          TASKING.FIN_D_ACTIVATION (TRUE);
          for I in 1 .. N loop
            TASKING.ACCEPTER (1, A);
            SERVIS := SERVIS + 1;
            TASKING.FIN_DE_RENDEZ_VOUS;
          end loop;
        end;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_GUICHET;

    procedure CORPS_CLIENT is
    begin
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        TASKING.ATTENDRE (0.0);
        TASKING.APPELER (GUICHET, 1, COMPTE'ADDRESS);
        COMPTE := COMPTE + 1;
      exception when others => TASKING.EXCEPTION_NON_TRAITEE;
      end;
      TASKING.ACHEVER;
    end CORPS_CLIENT;

  begin
    TASKING.ENTRER_MAITRE;
    TASKING.CREER_TACHE (GUICHET, (CORPS_GUICHET'ADDRESS, 1, 5, 0), LISTE);
    for I in 1 .. N loop
      TASKING.CREER_TACHE (CLIENTS (I), (CORPS_CLIENT'ADDRESS, 0, 5, 32_768), LISTE);
    end loop;
    TASKING.ACTIVER (LISTE);
    TASKING.QUITTER_MAITRE;
    if  SERVIS /= N  then
      FAILED ("SERVIS =" & INTEGER'IMAGE (SERVIS));
    end if;
  end ENSEMBLE;

begin
  TEST ("TACHES3", "TASKING LOT N1 : REEMPLOI DES BLOCS, TACHES NOMBREUSES");

  UNE_PAR_UNE (IDENT_INT (10_000));
  if  COMPTE /= 10_000  then
    FAILED ("UNE PAR UNE : COMPTE =" & INTEGER'IMAGE (COMPTE));
  end if;

  COMPTE := 0;
  ENSEMBLE (IDENT_INT (40));
  ENSEMBLE (IDENT_INT (40));									-- les 40 blocs de 32 Kio sont reemployes
  if  COMPTE /= 80  then
    FAILED ("ENSEMBLE : COMPTE =" & INTEGER'IMAGE (COMPTE));
  end if;

  RESULT;
end TACHES3;
