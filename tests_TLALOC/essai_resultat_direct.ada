with TEXT_IO, APPELS_SYSTEME;
procedure P2 is
  ID, R : INTEGER;
begin
  ID := APPELS_SYSTEME.OUVRIR( "ferme.txt" );
  if  APPELS_SYSTEME.ECRIRE( ID, 0, ID'ADDRESS ) < 0  then TEXT_IO.PUT_LINE( "direct : negatif" ); else TEXT_IO.PUT_LINE( "direct : PAS negatif" ); end if;
  if  APPELS_SYSTEME.ECRIRE( ID, 0, ID'ADDRESS ) = -9  then TEXT_IO.PUT_LINE( "direct = -9" ); else TEXT_IO.PUT_LINE( "direct /= -9" ); end if;
  TEXT_IO.PUT_LINE( "dans une expression :" & INTEGER'IMAGE( APPELS_SYSTEME.ECRIRE( ID, 0, ID'ADDRESS ) + 10 ) );
  R := APPELS_SYSTEME.ECRIRE( ID, 0, ID'ADDRESS );
  TEXT_IO.PUT_LINE( "par variable :" & INTEGER'IMAGE( R ) );
  if  APPELS_SYSTEME.OUVRIR( "absent.txt" ) < 0  then TEXT_IO.PUT_LINE( "OUVRIR absent direct : negatif" ); end if;
  TEXT_IO.PUT_LINE( "TAILLE directe :" & INTEGER'IMAGE( APPELS_SYSTEME.TAILLE( ID ) ) );
end P2;
