-- taches1.ada : temoin du noyau TASKING, lot N1. Programme ecrit "deja expanse" : de l'Ada sequentiel et des
-- appels au noyau, tels que l'expanseur les engendrera. Il correspond a :
--
--   task TAMPON is  entry DEPOSER (V : INTEGER);  entry RETIRER (V : out INTEGER);  end;
--   task PRODUCTEUR;  task CONSOMMATEUR;
--
-- Verifie : creation, activation, appel d'entree et accept avec parametres in et out, ordre des rendez-vous,
-- 'COUNT, 'CALLABLE, 'TERMINATED, attente des dependantes par le maitre, TASKING_ERROR a l'appel d'une tache terminee.

with REPORT, TASKING, SYSTEM;
procedure TACHES1 is

  use REPORT;

  DEPOSER	: constant := 1;
  RETIRER	: constant := 2;

  type BLOC_ENTIER is record
    V : INTEGER;
  end record;

  TAMPON, PRODUCTEUR, CONSOMMATEUR	: TASKING.TACHE;
  SOMME		: INTEGER	:= 0;
  RECUS		: NATURAL	:= 0;
  VU_COUNT	: NATURAL	:= 0;

  procedure CORPS_TAMPON is
  begin
    begin
      declare
        CONTENU	: INTEGER;
        A	: SYSTEM.ADDRESS;
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        for I in 1 .. 10 loop
          TASKING.ACCEPTER (DEPOSER, A);						-- accept DEPOSER (V : INTEGER) do CONTENU := V; end;
          declare
            P : BLOC_ENTIER;
            for P use at A;
          begin
            CONTENU := P.V;
          end;
          TASKING.FIN_DE_RENDEZ_VOUS;
          if  I = 5  then
            TASKING.ATTENDRE (0.2);							-- laisse le consommateur se mettre en file
            VU_COUNT := TASKING.NOMBRE_D_APPELANTS (RETIRER);			-- RETIRER'COUNT
          end if;
          TASKING.ACCEPTER (RETIRER, A);						-- accept RETIRER (V : out INTEGER) do V := CONTENU; end;
          declare
            P : BLOC_ENTIER;
            for P use at A;
          begin
            P.V := CONTENU;
          end;
          TASKING.FIN_DE_RENDEZ_VOUS;
        end loop;
      end;
    exception
      when others =>  TASKING.EXCEPTION_NON_TRAITEE;
    end;
    TASKING.ACHEVER;
  end CORPS_TAMPON;

  procedure CORPS_PRODUCTEUR is
  begin
    begin
      declare
        P : BLOC_ENTIER;
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        for I in 1 .. 10 loop
          P.V := I * I;
          TASKING.APPELER (TAMPON, DEPOSER, P'ADDRESS);				-- TAMPON.DEPOSER (I * I);
        end loop;
      end;
    exception
      when others =>  TASKING.EXCEPTION_NON_TRAITEE;
    end;
    TASKING.ACHEVER;
  end CORPS_PRODUCTEUR;

  procedure CORPS_CONSOMMATEUR is
  begin
    begin
      declare
        P : BLOC_ENTIER;
      begin
        TASKING.FIN_D_ACTIVATION (TRUE);
        for I in 1 .. 10 loop
          P.V := -1;
          TASKING.APPELER (TAMPON, RETIRER, P'ADDRESS);				-- TAMPON.RETIRER (X);
          if  P.V /= I * I  then
            FAILED ("VALEUR RECUE" & INTEGER'IMAGE (P.V) & " AU TOUR" & INTEGER'IMAGE (I));
          end if;
          SOMME := SOMME + P.V;
          RECUS := RECUS + 1;
        end loop;
      end;
    exception
      when others =>  TASKING.EXCEPTION_NON_TRAITEE;
    end;
    TASKING.ACHEVER;
  end CORPS_CONSOMMATEUR;

begin
  TEST ("TACHES1", "TASKING LOT N1 : TAMPON, PRODUCTEUR ET CONSOMMATEUR");

  TASKING.ENTRER_MAITRE;
  declare
    LISTE	: TASKING.LISTE_D_ACTIVATION;
  begin
    TASKING.CREER_TACHE (TAMPON,       (CORPS_TAMPON'ADDRESS,       2, 5, 0), LISTE);
    TASKING.CREER_TACHE (PRODUCTEUR,   (CORPS_PRODUCTEUR'ADDRESS,   0, 5, 0), LISTE);
    TASKING.CREER_TACHE (CONSOMMATEUR, (CORPS_CONSOMMATEUR'ADDRESS, 0, 5, 65_536), LISTE);
    if  TASKING.TERMINEE (TAMPON)  or  not TASKING.APPELABLE (TAMPON)  then
      FAILED ("ATTRIBUTS AVANT ACTIVATION");
    end if;
    TASKING.ACTIVER (LISTE);
  end;
  TASKING.QUITTER_MAITRE;									-- attend les trois taches

  if  RECUS /= 10  or  SOMME /= 385  then
    FAILED ("RECUS =" & INTEGER'IMAGE (RECUS) & ", SOMME =" & INTEGER'IMAGE (SOMME));
  end if;
  if  VU_COUNT /= 1  then
    FAILED ("RETIRER'COUNT =" & INTEGER'IMAGE (VU_COUNT));
  end if;
  if  not TASKING.TERMINEE (TAMPON)  or  not TASKING.TERMINEE (PRODUCTEUR)  or  TASKING.APPELABLE (CONSOMMATEUR)  then
    FAILED ("ATTRIBUTS APRES TERMINAISON");
  end if;

  declare
    P : BLOC_ENTIER;
  begin
    TASKING.APPELER (TAMPON, DEPOSER, P'ADDRESS);
    FAILED ("APPEL D'UNE TACHE TERMINEE SANS TASKING_ERROR");
  exception
    when TASKING_ERROR =>  null;
  end;

  RESULT;
end TACHES1;
