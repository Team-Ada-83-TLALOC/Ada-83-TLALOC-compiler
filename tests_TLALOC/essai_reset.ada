with TEXT_IO, SEQUENTIAL_IO, DIRECT_IO;
procedure ESSAI_RESET is
  package SIO is new SEQUENTIAL_IO( INTEGER );
  package DIO is new DIRECT_IO( INTEGER );
  F  : TEXT_IO.FILE_TYPE;
  S  : SIO.FILE_TYPE;
  D  : DIO.FILE_TYPE;
  V  : INTEGER;
  L  : STRING( 1 .. 80 );
  N  : NATURAL;
begin
  TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ferme.txt" );
  begin
    TEXT_IO.RESET( F, TEXT_IO.OUT_FILE );
    TEXT_IO.PUT_LINE( "1 TEXT RESET OUT_FILE : PAS D'EXCEPTION" );
  exception
    when TEXT_IO.USE_ERROR => TEXT_IO.PUT_LINE( "1 TEXT RESET OUT_FILE : USE_ERROR" );
  end;
  TEXT_IO.PUT_LINE( "1b IS_OPEN : " & BOOLEAN'IMAGE( TEXT_IO.IS_OPEN( F ) ) );
  if  TEXT_IO.IS_OPEN( F )  then
    TEXT_IO.GET_LINE( F, L, N );
    TEXT_IO.PUT_LINE( "1c encore lisible : [" & L( 1 .. N ) & "]" );
    TEXT_IO.CLOSE( F );
  end if;
  SIO.OPEN( S, SIO.IN_FILE, "seq_ferme.dat" );
  begin
    SIO.RESET( S, SIO.OUT_FILE );
    TEXT_IO.PUT_LINE( "2 SEQ RESET OUT_FILE : PAS D'EXCEPTION" );
  exception
    when SIO.USE_ERROR => TEXT_IO.PUT_LINE( "2 SEQ RESET OUT_FILE : USE_ERROR" );
  end;
  TEXT_IO.PUT_LINE( "2b IS_OPEN : " & BOOLEAN'IMAGE( SIO.IS_OPEN( S ) ) );
  if  SIO.IS_OPEN( S )  then
    SIO.READ( S, V );
    TEXT_IO.PUT_LINE( "2c encore lisible :" & INTEGER'IMAGE( V ) );
    SIO.CLOSE( S );
  end if;
  DIO.OPEN( D, DIO.IN_FILE, "seq_ferme.dat" );
  begin
    DIO.RESET( D, DIO.INOUT_FILE );
    TEXT_IO.PUT_LINE( "3 DIR RESET INOUT_FILE : PAS D'EXCEPTION" );
  exception
    when DIO.USE_ERROR => TEXT_IO.PUT_LINE( "3 DIR RESET INOUT_FILE : USE_ERROR" );
  end;
  TEXT_IO.PUT_LINE( "3b IS_OPEN : " & BOOLEAN'IMAGE( DIO.IS_OPEN( D ) ) );
  if  DIO.IS_OPEN( D )  then
    DIO.READ( D, V, 2 );
    TEXT_IO.PUT_LINE( "3c encore lisible :" & INTEGER'IMAGE( V ) );
    DIO.RESET( D, DIO.IN_FILE );
    DIO.READ( D, V );
    TEXT_IO.PUT_LINE( "3d RESET IN_FILE puis lecture :" & INTEGER'IMAGE( V ) );
    DIO.CLOSE( D );
  end if;
  -- fichiers inscriptibles : comme avant
  TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ouvert.txt" );
  TEXT_IO.RESET( F, TEXT_IO.OUT_FILE );
  TEXT_IO.PUT_LINE( F, "apres reset" );
  TEXT_IO.RESET( F, TEXT_IO.IN_FILE );
  TEXT_IO.GET_LINE( F, L, N );
  TEXT_IO.PUT_LINE( "4 TEXT inscriptible : [" & L( 1 .. N ) & "]" );
  TEXT_IO.CLOSE( F );
  SIO.OPEN( S, SIO.IN_FILE, "seq.dat" );
  SIO.RESET( S, SIO.OUT_FILE );
  SIO.WRITE( S, 77 );
  SIO.RESET( S, SIO.IN_FILE );
  SIO.READ( S, V );
  TEXT_IO.PUT_LINE( "5 SEQ inscriptible :" & INTEGER'IMAGE( V ) );
  SIO.CLOSE( S );
  DIO.OPEN( D, DIO.IN_FILE, "seq.dat" );
  DIO.RESET( D, DIO.INOUT_FILE );
  DIO.WRITE( D, 88, 1 );
  DIO.READ( D, V, 1 );
  TEXT_IO.PUT_LINE( "6 DIR inscriptible :" & INTEGER'IMAGE( V ) );
  DIO.CLOSE( D );
  TEXT_IO.PUT_LINE( "FIN" );
end ESSAI_RESET;
