with SYSTEM, APPELS_SYSTEME;
use  SYSTEM;
					----------
	package body			DIRECT_IO
is					----------
--|
--|	Lot 69 (temps 2 des generiques) : les instances sont des copies de ce corps, compilees a
--|	la profondeur de l'instance.  Plus de code machine ici (niveau statique et place du
--|	GFP figes) : les appels systeme passent par APPELS_SYSTEME.
--|
--|	Lot 71 : regles du LRM 14.2.1 et 14.2.4.  Fichier temporaire (nom nul), detruit a la
--|	fermeture ; STATUS_ERROR sur un fichier deja ouvert (CREATE, OPEN) ou non ouvert (CLOSE,
--|	DELETE, RESET...) ; NAME_ERROR quand le fichier externe ne peut etre cree ou ouvert ;
--|	taille d'un element : sa cellule.  L'index courant est la position du fichier.
--|

			--------
  type		PAIRE		is array( 1 .. 2 ) of ELEMENT_TYPE;

			----------
  function		EST_SIMPLE	return BOOLEAN
  is			----------
		--| Flottant simple (FLOAT, DIGITS 6 au plus, et leurs derives) : 32 bits de modele, mais
		--| calcule et range en double (cellule de 64 bits).  Dans le fichier, 4 octets IEEE
		--| simple, comme on l'attend d'un FLOAT : conversion a l'ecriture et a la lecture.
  begin
    return  ELEMENT_TYPE'SIZE = 32  and then  PAIRE'SIZE / 2 = 64;

  end	EST_SIMPLE;
	----------


			------
  function		OCTETS		return INTEGER
  is			------
		--| Octets d'un element dans le fichier.  ELEMENT_TYPE'SIZE / 8 ne convient pas a un
		--| scalaire plus petit qu'un octet (BOOLEAN : 1 bit).  Flottant simple : 4 octets.
		--| Jusqu'a un mot, la cellule (pas d'un tableau) ; au-dela, la taille en bits arrondie
		--| a l'octet (format inchange des fichiers de TLALOC : SECTOR, tables de la grammaire,
		--| sans le remplissage d'alignement final).
    PAS		:constant INTEGER	:= PAIRE'SIZE / 2;
  begin
    if  EST_SIMPLE  then
      return 4;
    elsif  PAS <= 64  then
      return PAS / STORAGE_UNIT;
    else
      return ( ELEMENT_TYPE'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;
    end if;

  end	OCTETS;
	------


			--------
  procedure		INSTALLER		( FILE :in out FILE_TYPE; ID :INTEGER; NAME :STRING;
					  MODE :FILE_MODE; TEMP :BOOLEAN )
  is			--------
  begin
    FILE.ID := ID;
    FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
    FILE.NAME_LEN := NAME'LENGTH;
    FILE.IS_OPENED := TRUE;
    FILE.IS_TEMP := TEMP;
    FILE.MODE := MODE;
    FILE.INDEX := 1;
    FILE.AT_END_OF_FILE := FALSE;

  end	INSTALLER;
	--------


			--   F I L E   M A N A G E M E N T

			------
  procedure		CREATE		( FILE :in out FILE_TYPE;
					  MODE :in FILE_MODE	:= INOUT_FILE;
					  NAME :in STRING		:= "";
					  FORM :in STRING		:= ""
					)
  is			------

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  then										-- LRM 14.2.1(3) : nom nul ->
      declare												-- fichier temporaire
        NOM	:constant STRING	:= APPELS_SYSTEME.NOM_TEMPORAIRE;
      begin
        ERR_OR_ID := APPELS_SYSTEME.CREER( NOM );
        if  ERR_OR_ID < 0  then raise USE_ERROR; end if;
        INSTALLER( FILE, ERR_OR_ID, NOM, MODE, TEMP => TRUE );
      end;
      return;
    end if;
    if  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.CREER( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(5)
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	CREATE;
	------


			----
  procedure		OPEN		( FILE : in out FILE_TYPE;
					  MODE : in FILE_MODE;
					  NAME : in STRING;
					  FORM : in STRING		:= ""
					)
  is			----

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  or else  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.OUVRIR( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(7)
    if  MODE /= IN_FILE  then											-- lot RO : le fichier existe mais n'a pu
      declare												-- etre ouvert qu'en lecture
        ERR	: INTEGER	:= APPELS_SYSTEME.ECRIRE( ERR_OR_ID, 0, ERR_OR_ID'ADDRESS );		-- (zero octet ; resultat pris par une variable)
      begin
        if  ERR < 0  then
          ERR := APPELS_SYSTEME.FERMER( ERR_OR_ID );
          raise USE_ERROR;										-- LRM 14.2.1(6)
        end if;
      end;
    end if;
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	OPEN;
	----


			-----
  procedure		CLOSE		( FILE :in out FILE_TYPE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(10)
    ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );
    if  FILE.IS_TEMP  then										-- temporaire : detruit a la fermeture
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;
    FILE.IS_TEMP := FALSE;

  end	CLOSE;
	-----


			------
  procedure		DELETE		( FILE :in out FILE_TYPE )
  is			------

    ERR_CODE	: INTEGER;
    TEMP		:constant BOOLEAN	:= FILE.IS_TEMP;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(13)
    CLOSE( FILE );
    if  not TEMP  then											-- CLOSE a deja detruit un temporaire
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;

  end	DELETE;
	------


			-----
  procedure		RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(16)
    if  MODE /= IN_FILE  then										-- lot RO2 : un fichier qui n'a pu etre ouvert
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 0, ERR_CODE'ADDRESS );				-- qu'en lecture refuse l'ecriture de zero octet ;
      if  ERR_CODE < 0  then raise USE_ERROR; end if;							-- il reste ouvert dans son mode (LRM 14.2.1(15))
    end if;
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, 0 );						-- index courant : 1 (LRM 14.2.1(15))
    FILE.MODE := MODE;
    FILE.INDEX := 1;
    FILE.AT_END_OF_FILE := FALSE;

  end	RESET;
	-----


			-----
  procedure		RESET		( FILE :in out FILE_TYPE )
  is			-----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    RESET( FILE, FILE.MODE );

  end	RESET;
	-----


			----
  function		MODE		( FILE :in FILE_TYPE )		return FILE_MODE
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.MODE;

  end	MODE;
	----


			----
  function		NAME		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.NAME( 1 .. FILE.NAME_LEN );

  end	NAME;
	----


			----
  function		FORM		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return "";

  end	FORM;
	----


			-------
  function		IS_OPEN		( FILE :in FILE_TYPE )		return BOOLEAN
  is			-------
  begin
    return FILE.IS_OPENED;

  end	IS_OPEN;
	-------


			--   I N P U T   /	 O U T P U T   O P E R A T I O N S


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE;
					  FROM :in  POSITIVE_COUNT
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;
    DUMMY		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
    DUMMY	     := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( FROM ) - 1 ) * SIZE_BYTES );
    if  EST_SIMPLE  then										-- 4 octets IEEE simple -> double
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, 4, MOTIF'ADDRESS );
      if  BYTES_READ = 4  then
        APPELS_SYSTEME.ECRIRE_DOUBLE( ITEM'ADDRESS, APPELS_SYSTEME.DE_SIMPLE( MOTIF ) );
      end if;
    else
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;											-- LRM 14.2.4(4) : index au-dela de la taille
    end if;

  end	READ;
	----


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
				-- Lit a la position courante du fichier (qui est l'index courant)
    if  EST_SIMPLE  then										-- 4 octets IEEE simple -> double
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, 4, MOTIF'ADDRESS );
      if  BYTES_READ = 4  then
        APPELS_SYSTEME.ECRIRE_DOUBLE( ITEM'ADDRESS, APPELS_SYSTEME.DE_SIMPLE( MOTIF ) );
      end if;
    else
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;
    end if;

  end	READ;
	----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE;
					  TO   :in POSITIVE_COUNT
					)
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;
    DUMMY		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
    DUMMY	   := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );
    if  EST_SIMPLE  then										-- double -> 4 octets IEEE simple
      MOTIF := APPELS_SYSTEME.EN_SIMPLE( APPELS_SYSTEME.LIRE_DOUBLE( ITEM'ADDRESS ) );
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 4, MOTIF'ADDRESS );
    else
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  ERR_CODE < SIZE_BYTES  then raise USE_ERROR; end if;

  end	WRITE;
	-----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE )
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
				-- Ecrit a la position courante
    if  EST_SIMPLE  then										-- double -> 4 octets IEEE simple
      MOTIF := APPELS_SYSTEME.EN_SIMPLE( APPELS_SYSTEME.LIRE_DOUBLE( ITEM'ADDRESS ) );
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 4, MOTIF'ADDRESS );
    else
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  ERR_CODE < SIZE_BYTES  then raise USE_ERROR; end if;

  end	WRITE;
	-----


			---------
  procedure		SET_INDEX ( FILE :in FILE_TYPE; TO :in POSITIVE_COUNT )
  is			---------

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
				-- Repositionne physiquement le fichier ; INDEX() lira la
				-- nouvelle position via lseek SEEK_CUR.
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );

  end	SET_INDEX;
	---------


			-----
  function		INDEX		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			-----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
				-- INDEX en base 1 : position 0 octet -> index 1
    return POSITIVE_COUNT( ( BYTES / SIZE_BYTES ) + 1 );

  end	INDEX;
	-----


			----
  function		SIZE		( FILE :in FILE_TYPE )		return COUNT
  is			----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    BYTES := APPELS_SYSTEME.TAILLE( FILE.ID );
    return COUNT( BYTES / SIZE_BYTES );

  end	SIZE;
	----


			-----------
  function		END_OF_FILE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------

    POS_BYTES	: INTEGER;
    SIZ_BYTES	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
    POS_BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
    SIZ_BYTES := APPELS_SYSTEME.TAILLE( FILE.ID );
    return POS_BYTES >= SIZ_BYTES;

  end	END_OF_FILE;
	-----------


	---------
end	DIRECT_IO;
	---------
