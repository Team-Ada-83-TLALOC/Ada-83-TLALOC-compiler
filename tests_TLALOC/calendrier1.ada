-- calendrier1.ada : CALENDAR leve TIME_ERROR (LRM 9.6) ; les dates limites restent admises.
-- 1. TIME_OF : jour hors du mois, annee bissextile ou non
-- 2. TIME_OF, "+", "-" : annee du resultat hors de 1901 .. 2099
-- 3. debordement de DURATION : TIME_ERROR et non CONSTRAINT_ERROR
-- 4. les bornes : 1901-01-01 0.0, 2099-12-31 86_399.0, SPLIT les redonne
with REPORT, CALENDAR;
use  REPORT, CALENDAR;
procedure CALENDRIER1 is

  T, U	: TIME;
  D	: DURATION;
  Y	: YEAR_NUMBER;
  M	: MONTH_NUMBER;
  J	: DAY_NUMBER;
  S	: DAY_DURATION;

  procedure REFUS ( AN, MOIS, JOUR : INTEGER; SEC : DAY_DURATION := 0.0 ) is
  begin
    T := TIME_OF (AN, MOIS, JOUR, SEC);
    FAILED ("PAS DE TIME_ERROR :" & INTEGER'IMAGE (AN) & INTEGER'IMAGE (MOIS) & INTEGER'IMAGE (JOUR));
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("AUTRE EXCEPTION :" & INTEGER'IMAGE (AN) & INTEGER'IMAGE (MOIS) & INTEGER'IMAGE (JOUR));
  end REFUS;

begin
  TEST ("CALENDRIER1", "CALENDAR : TIME_ERROR");

  -- 1. jour hors du mois
  REFUS (1984, 2, 30);
  REFUS (1983, 2, 29);
  REFUS (1984, 4, 31);
  REFUS (1984, 11, 31);
  T := TIME_OF (1984, 2, 29);
  T := TIME_OF (2000, 2, 29);
  T := TIME_OF (1984, 12, 31);

  -- 2. annee du resultat
  REFUS (2099, 12, 31, 86_400.0);
  begin
    T := TIME_OF (2099, 12, 31, 86_399.0);
    U := T + 10.5;
    FAILED ("2 : PAS DE TIME_ERROR, T + D");
  exception
    when TIME_ERROR =>  null;
  end;
  begin
    U := 10.5 + T;
    FAILED ("2 : PAS DE TIME_ERROR, D + T");
  exception
    when TIME_ERROR =>  null;
  end;
  begin
    T := TIME_OF (1901, 1, 1, 1.0);
    U := T - 10.5;
    FAILED ("2 : PAS DE TIME_ERROR, T - D");
  exception
    when TIME_ERROR =>  null;
  end;

  -- 3. debordement de DURATION
  begin
    T := TIME_OF (1984, 8, 13);
    U := (T + DURATION'LAST) + 1.0;
    FAILED ("3 : PAS DE TIME_ERROR, DURATION'LAST");
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("3 : AUTRE EXCEPTION, DURATION'LAST");
  end;
  begin
    U := (T + DURATION'FIRST) - 1.0;
    FAILED ("3 : PAS DE TIME_ERROR, DURATION'FIRST");
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("3 : AUTRE EXCEPTION, DURATION'FIRST");
  end;

  -- 4. les bornes
  T := TIME_OF (1901, 1, 1, 0.0);
  SPLIT (T, Y, M, J, S);
  if Y /= 1901 or M /= 1 or J /= 1 or S /= 0.0 then
    FAILED ("4 : 1901-01-01");
  end if;
  U := TIME_OF (2099, 12, 31, 86_399.0);
  SPLIT (U, Y, M, J, S);
  if Y /= 2099 or M /= 12 or J /= 31 or S /= 86_399.0 then
    FAILED ("4 : 2099-12-31");
  end if;
  D := U - T;
  if T + D /= U or U - D /= T or D < 86_400.0 * 365 * 198 then
    FAILED ("4 : DIFFERENCE DES BORNES");
  end if;
  if YEAR (CLOCK) < 2026 then
    FAILED ("4 : CLOCK");
  end if;

  RESULT;
end CALENDRIER1;
