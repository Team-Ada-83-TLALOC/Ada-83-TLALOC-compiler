-- fin1.ada : temoin tasking E1, ecrit "deja expanse". Une tache d'un paquetage de bibliotheque depend du
-- programme : le programme principal revient aussitot, le programme lie attend la tache (FIN_DU_PROGRAMME,
-- LRM 9.4), qui ecrit le verdict.

package FIN1_PAQUET is
  FINI : BOOLEAN := FALSE;
end FIN1_PAQUET;

with REPORT, TASKING, SYSTEM;
package body FIN1_PAQUET is

  LENTE	: TASKING.TACHE;
  LISTE	: TASKING.LISTE_D_ACTIVATION;

  procedure CORPS_LENTE is
  begin
    begin
      TASKING.FIN_D_ACTIVATION (TRUE);
      TASKING.ATTENDRE (0.2);
      if  not FINI  then
        REPORT.FAILED ("LE PROGRAMME PRINCIPAL N'EST PAS REVENU");
      end if;
      REPORT.RESULT;
    exception when others => TASKING.EXCEPTION_NON_TRAITEE;
    end;
    TASKING.ACHEVER;
  end CORPS_LENTE;

begin
  TASKING.CREER_TACHE (LENTE, (CORPS_LENTE'ADDRESS, 0, 5, 0), LISTE);
  TASKING.ACTIVER (LISTE);
end FIN1_PAQUET;

with REPORT, FIN1_PAQUET;
procedure FIN1 is
begin
  REPORT.TEST ("FIN1", "TASKING E1 : LE PROGRAMME ATTEND LES TACHES DES PAQUETAGES DE BIBLIOTHEQUE");
  FIN1_PAQUET.FINI := TRUE;
end FIN1;
