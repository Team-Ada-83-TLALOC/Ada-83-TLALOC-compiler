-- delai1.ada : temoin tasking E1. L'instruction DELAY dans un programme sans tache : le noyau TASKING est
-- joint au programme sans WITH, la duree est respectee, un DELAY nul ou negatif ne bloque pas.

with REPORT, CALENDAR;
procedure DELAI1 is

  use REPORT, CALENDAR;

  T0, T1	: TIME;
  D	: DURATION	:= 0.1;
  N	: INTEGER	:= IDENT_INT (2);

  procedure DORMIR (X : DURATION) is
  begin
    delay X;
  end DORMIR;

begin
  TEST ("DELAI1", "TASKING E1 : INSTRUCTION DELAY, NOYAU JOINT SANS WITH");
  T0 := CLOCK;
  delay 0.25;
  T1 := CLOCK;
  if  T1 - T0 < 0.25  or  T1 - T0 > 2.0  then
    FAILED ("DELAY 0.25 : DUREE FAUSSE");
  end if;

  T0 := CLOCK;
  delay D;
  delay N * D;
  DORMIR (D / 2);
  T1 := CLOCK;
  if  T1 - T0 < 0.35  or  T1 - T0 > 2.0  then
    FAILED ("DELAY VARIABLES : DUREE FAUSSE");
  end if;

  T0 := CLOCK;
  delay 0.0;
  delay -1.0;
  delay DURATION'FIRST;
  T1 := CLOCK;
  if  T1 - T0 > 0.5  then
    FAILED ("DELAY NUL OU NEGATIF : BLOQUE");
  end if;
  RESULT;
end DELAI1;
