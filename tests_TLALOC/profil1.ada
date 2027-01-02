-- profil1.ada (lot 8) : les bords du mot de 32 bits.  PASSED attendu sur toutes les cibles ; en P32 (ARMV6), INTEGER
-- est le mot de calcul, et chacun de ces cas y demande un soin que les 64 bits des autres cibles donnent d'avance.

with REPORT, TEXT_IO, CALENDAR;
use  REPORT, TEXT_IO, CALENDAR;
procedure PROFIL1 is

  PAS		:constant	:= 2.0 ** (-30);
  type FIN	is delta PAS range -1.0 .. 1.0 - PAS;
  type CENT	is delta 0.01 range -20_000_000.0 .. 20_000_000.0;
  for CENT'SMALL use 0.01;
  type TABLE	is array( INTEGER range <> ) of INTEGER;
  type OCTETS	is array( INTEGER range <> ) of CHARACTER;
  type GRILLE	is array( INTEGER range <>, INTEGER range <> ) of INTEGER;
  type ACCES	is access TABLE;

  package FIN_IO	is new FIXED_IO( FIN );
  package CENT_IO	is new FIXED_IO( CENT );

  N		: INTEGER	:= IDENT_INT( 3 );
  HAUT		: INTEGER	:= IDENT_INT( INTEGER'LAST );
  BAS		: INTEGER	:= IDENT_INT( INTEGER'FIRST );
  X, Y		: FIN		:= 0.5;
  C		: CENT;
  L		: POSITIVE;
  S12		: STRING( 1 .. 12 );
  P		: ACCES;
  T, U		: TIME;

  procedure VOIR ( BON :BOOLEAN; QUOI :STRING ) is
  begin
    if  not BON  then FAILED( QUOI ); end if;
  end VOIR;

begin
  TEST( "PROFIL1", "BORDS DU MOT DE 32 BITS" );

  declare									-- intervalles nuls, et extremes
    A	: TABLE( HAUT .. BAS );
    G	: GRILLE( 1 .. N, HAUT .. BAS );
  begin
    VOIR( A'LENGTH = 0  and then  G'LENGTH( 2 ) = 0, "LONGUEUR D'UN INTERVALLE NUL" );
  end;
  P := new TABLE'( 7, 8, 9 );							-- bornes : tout INTEGER
  VOIR( P'FIRST = INTEGER'FIRST  and then  P'LENGTH = 3  and then  P( BAS + 2 ) = 9, "AGREGAT A INTEGER'FIRST" );
  VOIR( BAS = - 2 ** 31  and then  HAUT = 2 ** 31 - 1, "BORNES ECRITES EN PUISSANCES DE 2" );

  begin										-- LRM 3.5.5
    N := INTEGER'SUCC( HAUT );
    FAILED( "'SUCC( INTEGER'LAST )" );
  exception
    when CONSTRAINT_ERROR => null;
    when others => FAILED( "'SUCC : AUTRE EXCEPTION" );
  end;
  begin										-- LRM 4.5.6
    N := 2 ** IDENT_INT( 31 );
    FAILED( "2 ** 31" );
  exception
    when NUMERIC_ERROR | CONSTRAINT_ERROR => null;
  end;

  begin										-- LRM 3.3.2, 11.1 : le type est permis, pas l'objet
    declare
      subtype GRAND is OCTETS( 1 .. HAUT );
    begin
      VOIR( GRAND'LAST = HAUT, "TYPE DE 2 GIO" );
      declare
        O : GRAND;
      begin
        FAILED( "OBJET DE 2 GIO" );
      end;
    end;
  exception
    when STORAGE_ERROR => null;
    when others => FAILED( "OBJET DE 2 GIO : AUTRE EXCEPTION" );
  end;

  if  EQUAL( 3, 3 )  then  X := 0.25;  end if;					-- LRM 4.5.5
  VOIR( FIN( X / Y ) = 0.5  and then  FIN( X / FIN'( -1.0 ) ) = -0.25, "QUOTIENT DE FIXES" );
  VOIR( FIN( X * Y ) = 0.125, "PRODUIT DE FIXES" );

  FIN_IO.GET( "0.123456789", X, L );						-- LRM 14.3.8 : 30 bits, FLOAT en a 24
  FIN_IO.PUT( S12, X, 8 );
  VOIR( S12 = "  0.12345679", "FIXE DE 30 BITS : " & S12 );
  CENT_IO.GET( "-12_345_678.91", C, L );
  CENT_IO.PUT( S12, C, 2 );
  VOIR( C = -12_345_678.91  and then  S12 = "-12345678.91", "FIXE DE SMALL 0.01 : " & S12 );

  T := TIME_OF( 1999, 12, 31, 80_000.0 );					-- LRM 9.6
  U := T + 86_000.0;
  VOIR( YEAR( U ) = 2000  and then  DAY( U ) = 1  and then  SECONDS( U ) = 79_600.0, "TIME + DURATION" );
  VOIR( U - T = 86_000.0  and then  T - U = -86_000.0  and then  U - 86_000.0 = T, "TIME - TIME" );
  VOIR( T < U  and then  TIME_OF( 1901, 1, 1 ) < T, "ORDRE DES TIME" );

  RESULT;
end PROFIL1;
