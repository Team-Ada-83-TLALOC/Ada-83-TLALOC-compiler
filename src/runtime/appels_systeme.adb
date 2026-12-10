with MACHINE_CODE, IO_EXCEPTIONS;
use  MACHINE_CODE;
					--------------
	package body			APPELS_SYSTEME
is					--------------
--|
--|	Fonctions de bibliotheque, niveau statique 1 : parametres en -8, -16, -24 (un mot
--|	chacun, le descripteur pour une chaine), resultat au mot suivant.  Memes macros et
--|	meme ordre d'empilement que l'ancien code des corps generiques, qui avait en plus le
--|	GFP entre les parametres et le resultat.
--|

  COMPTEUR_TEMPORAIRE	: NATURAL	:= 0;								-- lot 71 : NOM_TEMPORAIRE

			-----
  function		CREER		( NOM :STRING )		return INTEGER
  is			-----
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_CREATE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );							-- descripteur de fichier

  end	CREER;
	-----


			------
  function		OUVRIR		( NOM :STRING )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_OPEN );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );							-- descripteur de fichier

  end	OUVRIR;
	------


			------
  function		FERMER		( ID :INTEGER )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_CLOSE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	FERMER;
	------


			--------
  function		DETRUIRE		( NOM :STRING )		return INTEGER
  is			--------
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_DELETE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	DETRUIRE;
	--------


			-----------
  function		POSITIONNER	( ID :INTEGER; POSITION :INTEGER )	return INTEGER
  is			-----------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- POSITION en octets
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_SET_POS );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -24 );

  end	POSITIONNER;
	-----------


			--------
  function		POSITION		( ID :INTEGER )		return INTEGER
  is			--------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_GET_POS );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	POSITION;
	--------


			------
  function		TAILLE		( ID :INTEGER )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_GET_SIZE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	TAILLE;
	------


			----
  function		LIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER
  is			----
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- LONGUEUR en octets
    ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -24 );							-- ADR, adresse de la zone destination
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_READ );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -32 );							-- nombre d'octets lus

  end	LIRE;
	----


			------
  function		ECRIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- LONGUEUR en octets
    ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -24 );							-- ADR, adresse de la zone source
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_WRITE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -32 );

  end	ECRIRE;
	------


			--------------
  function		NOM_TEMPORAIRE		return STRING
  is			--------------
		--| Lot 71 : CREATE de SEQUENTIAL_IO, DIRECT_IO avec un nom nul (LRM 14.2.1(3)).  Le
		--| compteur est commun a toutes les instances (il est ici, hors des corps generiques
		--| copies) ; un nom deja pris par un fichier existant est saute.  Prefixe distinct de
		--| celui des fichiers temporaires de TEXT_IO.
    ID		: INTEGER;
    R		: INTEGER;
  begin
    loop
      COMPTEUR_TEMPORAIRE := COMPTEUR_TEMPORAIRE + 1;
      declare
        N	:constant STRING	:= INTEGER'IMAGE( COMPTEUR_TEMPORAIRE );
        NOM	:constant STRING	:= "TLALOC_TMPF_" & N( N'FIRST + 1 .. N'LAST ) & ".tmp";
      begin
        ID := OUVRIR( NOM );
        if  ID < 0  then
	return NOM;
        end if;
        R := FERMER( ID );
      end;
    end loop;

  end	NOM_TEMPORAIRE;
	--------------


			-----------
  function		LIRE_DOUBLE	( ADR :SYSTEM.ADDRESS )		return LONG_FLOAT
  is			-----------
  begin
    ASM_OP_2'( OPCODE => LIQ, LVL => 1, OFS => -8 );							-- le mot a l'adresse ADR
    ASM_OP_2'( OPCODE => SQ,  LVL => 1, OFS => -16 );							-- resultat

  end	LIRE_DOUBLE;
	-----------


			-------------
  procedure		ECRIRE_DOUBLE	( ADR :SYSTEM.ADDRESS; V :LONG_FLOAT )
  is			-------------
  begin
    ASM_OP_2'( OPCODE => LQ,  LVL => 1, OFS => -16 );							-- V
    ASM_OP_2'( OPCODE => SIQ, LVL => 1, OFS => -8 );							-- range a l'adresse ADR

  end	ECRIRE_DOUBLE;
	-------------


			---------
  function		EN_SIMPLE		( V :LONG_FLOAT )		return INTEGER
  is			---------
		--| Motif IEEE 754 simple (signe, exposant 8 bits biaise de 127, mantisse 23 bits) d'un
		--| double, arrondi au plus proche.  Puissances de 2 exactes en double : la mise a
		--| l'echelle est exacte, la conversion en entier arrondit (LRM 4.6).  Hors de l'etendue
		--| du simple : infini signe.
    A		: LONG_FLOAT	:= V;
    E		: INTEGER	:= 0;
    M		: INTEGER;
    MOTIF		: INTEGER;
    NEGATIF	: BOOLEAN	:= FALSE;
  begin
    if  V = 0.0  then
      return 0;
    end if;
    if  A < 0.0  then
      NEGATIF := TRUE;
      A := -A;
    end if;
    while  A >= 2.0  loop										-- A dans [1.0, 2.0[, V = A * 2**E
      A := A / 2.0;
      E := E + 1;
      exit when  E > 128;
    end loop;
    while  A < 1.0  loop
      A := A * 2.0;
      E := E - 1;
      exit when  E < -160;
    end loop;
    if  E >= -126  then										-- normalise
      M := INTEGER( A * 2.0 ** 23 );									-- dans [2**23, 2**24]
      if  M = 2 ** 24  then
        M := 2 ** 23;
        E := E + 1;
      end if;
      if  E > 127  then
        MOTIF := 255 * 2 ** 23;									-- infini
      else
        MOTIF := ( E + 127 ) * 2 ** 23 + ( M - 2 ** 23 );
      end if;
    elsif  E >= -150  then										-- denormalise : V / 2**(-149)
      MOTIF := INTEGER( A * 2.0 ** ( E + 149 ) );							-- 2**23 : plus petit normalise
    else
      MOTIF := 0;
    end if;
    if  NEGATIF  then
      MOTIF := MOTIF + INTEGER'FIRST;									-- bit de signe
    end if;
    return MOTIF;

  end	EN_SIMPLE;
	---------


			---------
  function		DE_SIMPLE		( MOTIF :INTEGER )		return LONG_FLOAT
  is			---------
		--| Valeur (exacte en double) d'un motif IEEE 754 simple.  Infini ou NaN : DATA_ERROR
		--| (LRM 14.2.2, element qui ne peut etre interprete).
    B		: INTEGER	:= MOTIF;
    NEGATIF	: BOOLEAN	:= FALSE;
    E, M		: INTEGER;
    V		: LONG_FLOAT;
  begin
    if  B < 0  then
      NEGATIF := TRUE;
      B := B - INTEGER'FIRST;
    end if;
    E := B / 2 ** 23;
    M := B mod 2 ** 23;
    if  E = 255  then
      raise IO_EXCEPTIONS.DATA_ERROR;
    elsif  E = 0  then
      V := LONG_FLOAT( M ) * 2.0 ** ( -149 );
    else
      V := ( 1.0 + LONG_FLOAT( M ) * 2.0 ** ( -23 ) ) * 2.0 ** ( E - 127 );
    end if;
    if  NEGATIF  then
      V := -V;
    end if;
    return V;

  end	DE_SIMPLE;
	---------


	--------------
end	APPELS_SYSTEME;
	--------------
