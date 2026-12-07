-- points1.ada : temoin de TASKING, etape 1. Trois points d'execution (le principal et deux crees) alternent.
-- Verifie a travers les bascules : la pile data et le display (procedures emboitees, recursion), la co-pile
-- (tableaux a bornes dynamiques), les variables du createur (niveaux 1 et 2), les exceptions levees et
-- traitees dans un point, et une exception relevee par RAISE apres une bascule faite dans son traite-exception.

with REPORT, TASKING;
procedure POINTS1 is

  use REPORT;

  TRACE	: STRING (1 .. 200)	:= (others => ' ');
  LG	: NATURAL			:= 0;

  procedure NOTER (C : CHARACTER) is
  begin
    LG := LG + 1;
    TRACE (LG) := C;
  end NOTER;

  procedure ORCHESTRE (TOURS : NATURAL) is

    PRINCIPAL, A, B	: TASKING.POINT;
    COMPTE		: NATURAL	:= 0;
    E_A, E_B		: exception;

    procedure SUIVANT (C : CHARACTER) is							-- note, puis passe la main au point suivant
    begin
      NOTER (C);
      COMPTE := COMPTE + 1;
      if    C = 'a'  then  TASKING.BASCULER (B);
      elsif C = 'b'  then  TASKING.BASCULER (PRINCIPAL);
      else                 TASKING.BASCULER (A);
      end if;
    end SUIVANT;

    procedure DESCENDRE (C : CHARACTER; N, GRAINE : NATURAL) is				-- recursion, un tableau dynamique par niveau
      T : array (1 .. N + GRAINE) of INTEGER;
      procedure FOND is
      begin
        SUIVANT (C);									-- bascule depuis le fond
      end FOND;
    begin
      for I in T'RANGE loop  T (I) := 100 * N + I + GRAINE;  end loop;
      if  N = 0  then  FOND;  else  DESCENDRE (C, N - 1, GRAINE);  end if;
      for I in T'RANGE loop
        if  T (I) /= 100 * N + I + GRAINE  then
          FAILED ("TABLEAU DYNAMIQUE ALTERE, POINT " & C);
        end if;
      end loop;
    end DESCENDRE;

    procedure CORPS_A is
    begin
      loop
        DESCENDRE ('a', 3, 5);
        begin
          raise E_A;
        exception
          when E_A =>
            begin
              SUIVANT ('a');								-- B leve et traite E_B pendant ce temps
              raise;									-- doit relever E_A
            exception
              when E_A    =>  NOTER ('x');
              when others =>  FAILED ("RAISE; N'A PAS RELEVE E_A");
            end;
        end;
      end loop;
    exception
      when others =>  FAILED ("EXCEPTION SORTIE DE CORPS_A");  SUIVANT ('a');
    end CORPS_A;

    procedure CORPS_B is
      U : STRING (1 .. IDENT_INT (7));
    begin
      loop
        U := (others => 'u');
        DESCENDRE ('b', 2, 9);
        begin
          if  U /= "uuuuuuu"  then  FAILED ("CHAINE DYNAMIQUE ALTEREE");  end if;
          raise E_B;
        exception
          when E_B    =>  NOTER ('y');
          when others =>  FAILED ("MAUVAISE EXCEPTION DANS B");
        end;
        SUIVANT ('b');
      end loop;
    exception
      when others =>  FAILED ("EXCEPTION SORTIE DE CORPS_B");  SUIVANT ('b');
    end CORPS_B;

  begin
    PRINCIPAL := TASKING.POINT_COURANT;
    A := TASKING.CREER (CORPS_A'ADDRESS);
    B := TASKING.CREER (CORPS_B'ADDRESS, 65_536);
    for I in 1 .. TOURS loop
      DESCENDRE ('p', 1, I);
    end loop;
    if  COMPTE /= 3 * TOURS  then
      FAILED ("COMPTE =" & INTEGER'IMAGE (COMPTE));
    end if;
  end ORCHESTRE;

begin
  TEST ("POINTS1", "TASKING ETAPE 1 : BASCULES ENTRE POINTS D'EXECUTION");
  ORCHESTRE (IDENT_INT (6));
  if  TRACE (1 .. LG) /= "pabpaybpxabpaybpxabpayb"  then
    FAILED ("TRACE = " & TRACE (1 .. LG));
  end if;
  RESULT;
end POINTS1;
