-- vtaches4.ada : temoin tasking E4, en vrai Ada 83. Verifie : type tache et taches dans un paquetage de bibliotheque
-- (specification et corps), paquetage sans corps declarant une tache, activation a l elaboration, taches de
-- bibliotheque sur un TERMINATE a la fin du programme.

package VTACHES4_P is
  task type SERVEUR is
    entry DOUBLER (X : in out INTEGER);
  end SERVEUR;
  task COMPTEUR is
    entry SUIVANT (N : out INTEGER);
  end COMPTEUR;
  S1 : SERVEUR;
  procedure VIA_CORPS (X : in out INTEGER);
end VTACHES4_P;

package body VTACHES4_P is
  S2 : SERVEUR;
  task body SERVEUR is
  begin
    loop
      select
        accept DOUBLER (X : in out INTEGER) do X := 2 * X; end DOUBLER;
      or
        terminate;
      end select;
    end loop;
  end SERVEUR;
  task body COMPTEUR is
    K : INTEGER := 0;
  begin
    loop
      select
        accept SUIVANT (N : out INTEGER) do K := K + 1; N := K; end SUIVANT;
      or
        terminate;
      end select;
    end loop;
  end COMPTEUR;
  procedure VIA_CORPS (X : in out INTEGER) is
  begin
    S2.DOUBLER (X);
  end VIA_CORPS;
end VTACHES4_P;

with VTACHES4_P;
package VTACHES4_Q is
  S3 : VTACHES4_P.SERVEUR;
end VTACHES4_Q;

with REPORT, VTACHES4_P, VTACHES4_Q; use REPORT;
procedure VTACHES4 is
  X : INTEGER := 1;
  N : INTEGER := 0;
begin
  TEST ("VTACHES4", "TACHES DANS DES PAQUETAGES DE BIBLIOTHEQUE");
  VTACHES4_P.S1.DOUBLER (X);
  VTACHES4_P.VIA_CORPS (X);
  VTACHES4_Q.S3.DOUBLER (X);
  VTACHES4_P.COMPTEUR.SUIVANT (N);
  VTACHES4_P.COMPTEUR.SUIVANT (N);
  if X /= 8 or N /= 2 then FAILED ("X =" & INTEGER'IMAGE (X) & INTEGER'IMAGE (N)); end if;
  RESULT;
end VTACHES4;
