			------------
  function		IMAGE_EXACTE	( NEGATIF	:in BOOLEAN;
					  ENTIER	:in INTEGER;						-- partie entiere, en negatif
					  FRAC	:in FRACTION;						-- partie fractionnaire, en positif
					  FORE	:in FIELD;
					  AFT	:in FIELD;
					  EXP	:in INTEGER
					)				return STRING
  is			------------
		-- Lot 8 : mise en forme d'un fixe (LRM 14.3.8).  C'est le developpement decimal exact : 10 chiffres
		-- avant le point, 31 apres ; l'arrondi est fait dessus, la moitie s'eloigne de zero.
    AVANT		:constant		:= 10;
    DERNIER	:constant		:= AVANT + 31;
    subtype CHIFFRE	is INTEGER range 0 .. 9;
    C		: array( INTEGER range 1 .. DERNIER ) of CHIFFRE	:= ( others => 0 );
    LIMBES	: array( INTEGER range 1 .. 3 ) of INTEGER;						-- FRAC en base 2 ** 15
    N		: INTEGER		:= ENTIER;
    F		: FRACTION	:= FRAC;
    H		: QUINZE_BITS;
    RETENUE	: INTEGER;
    TETE	: INTEGER		:= AVANT;								-- rang du premier chiffre ecrit
    APRES	: INTEGER		:= AFT + BOOLEAN'POS( AFT = 0 );					-- un chiffre au moins apres le point
    E		: INTEGER		:= 0;

    procedure	ARRONDIR	( RANG :INTEGER )									-- C( RANG ) est le dernier garde
    is		--------
      I	: INTEGER	:= RANG;
    begin
      if  RANG < DERNIER  and then  C( RANG + 1 ) >= 5  then
        while  C( I ) = 9  loop
	C( I ) := 0;
	I := I - 1;
        end loop;
        C( I ) := C( I ) + 1;
      end if;
    end	ARRONDIR;

    function	CHIFFRES	( DE, A :INTEGER )	return STRING						-- des zeros au-dela de C
    is		--------
      R	: STRING( 1 .. A - DE + 1 )	:= ( others => '0' );
    begin
      for  I in R'RANGE  loop
        if  DE + I - 1 <= DERNIER  then
	R( I ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + C( DE + I - 1 ) );
        end if;
      end loop;
      return  R;
    end	CHIFFRES;

    function	AVEC_FORE	( S :STRING )		return STRING						-- signe, et blancs de tete
    is		---------
      L	: INTEGER		:= S'LENGTH + BOOLEAN'POS( NEGATIF );
      B	: STRING( 1 .. FORE )	:= ( others => ' ' );
      N	: INTEGER		:= 0;
    begin
      if  FORE > L  then  N := FORE - L;  end if;
      if  NEGATIF  then  return  B( 1 .. N ) & '-' & S;  end if;
      return  B( 1 .. N ) & S;
    end	AVEC_FORE;

  begin
    for  I in reverse 1 .. AVANT  loop
      C( I ) := - ( N rem 10 );
      N := N / 10;
    end loop;
    for  I in LIMBES'RANGE  loop
      H := QUINZE_BITS( F );
      LIMBES( I ) := INTEGER( H * 32_768 );
      F := ( F - FRACTION( H ) ) * 32_768;
    end loop;
    for  I in INTEGER range AVANT + 1 .. DERNIER  loop									-- FRAC * 10 : la retenue est le chiffre
      RETENUE := 0;
      for  K in reverse LIMBES'RANGE  loop
        RETENUE := RETENUE + 10 * LIMBES( K );
        LIMBES( K ) := RETENUE mod 32_768;
        RETENUE := RETENUE / 32_768;
      end loop;
      C( I ) := RETENUE;
    end loop;

    if  EXP <= 0  then
      if  APRES < 31  then  ARRONDIR( AVANT + APRES );  end if;
      for  I in 1 .. AVANT  loop
        if  C( I ) /= 0  then
	TETE := I;
	exit;
        end if;
      end loop;
      return  AVEC_FORE( CHIFFRES( TETE, AVANT ) ) & '.' & CHIFFRES( AVANT + 1, AVANT + APRES );
    end if;

    for  I in C'RANGE  loop										-- un chiffre non nul avant le point
      if  C( I ) /= 0  then
        TETE := I;
        E := AVANT - I;
        exit;
      end if;
    end loop;
    if  APRES < DERNIER  then  ARRONDIR( TETE + APRES );  end if;
    if  TETE > 1  and then  C( TETE - 1 ) /= 0  then							-- 9.99 est devenu 10.0
      TETE := TETE - 1;
      E := E + 1;
    end if;
    if  E < 0  then
      return  AVEC_FORE( CHIFFRES( TETE, TETE ) ) & '.' & CHIFFRES( TETE + 1, TETE + APRES ) & "E-" & IMAGE_EXPOSANT( -E, EXP );
    end if;
    return  AVEC_FORE( CHIFFRES( TETE, TETE ) ) & '.' & CHIFFRES( TETE + 1, TETE + APRES ) & "E+" & IMAGE_EXPOSANT( E, EXP );

  end	IMAGE_EXACTE;
	------------


			-------------
  procedure		VALEUR_EXACTE	( S	:in STRING;							-- lexeme LEX_REEL complet
					  ENTIER	:out INTEGER;						-- les deux parties, signees ; un entier
					  FRAC	:out FRACTION;						-- trop grand : NUMERIC_ERROR
					  PAR_EXCES	:in BOOLEAN							-- FRAC non exacte : par exces
					)
  is			------------
		-- Lot 8 : la fraction est lue dans ses chiffres, en base BASE, par doublements successifs : chaque
		-- retenue est un bit de FRAC, 31 en tout.  S'il en reste, FRAC est par defaut ou, a la demande, par
		-- exces : 0.91 doit donner 91 a un fixe de small 0.01, dont la conversion tronque.
    MAXI		:constant		:= 100;
    D		: array( INTEGER range 1 .. MAXI ) of INTEGER	:= ( others => 0 );
    NB		: INTEGER		:= 0;									-- chiffres gardes, zeros de tete otes
    POINT		: INTEGER		:= 0;									-- rang du dernier chiffre avant le point
    APRES		: BOOLEAN		:= FALSE;
    I		: INTEGER		:= S'FIRST;
    J		: INTEGER;
    X		: INTEGER;
    B		: INTEGER		:= 0;
    BASE		: INTEGER		:= 10;
    BASEE		: BOOLEAN		:= FALSE;
    NEG, E_NEG	: BOOLEAN		:= FALSE;
    E		: INTEGER		:= 0;
    N		: INTEGER		:= 0;									-- partie entiere, en negatif
    F		: FRACTION	:= 0.0;
    POIDS		: FRACTION	:= 0.5;
  begin
    if  S( I ) = '-'  or else  S( I ) = '+'  then
      NEG := S( I ) = '-';
      I := I + 1;
    end if;
    J := I;
    while  J <= S'LAST  and then  ( S( J ) in '0' .. '9'  or else  S( J ) = '_' )  loop
      if  S( J ) /= '_'  and then  B <= 16  then  B := 10 * B + VALEUR_CHIFFRE( S( J ) );  end if;
      J := J + 1;
    end loop;
    if  J <= S'LAST  and then  ( S( J ) = '#'  or else  S( J ) = ':' )  then
      if  B < 2  or else  B > 16  then  raise DATA_ERROR;  end if;						-- LRM 2.4.2
      BASE  := B;
      BASEE := TRUE;
      I := J + 1;
    end if;

    while  I <= S'LAST  loop										-- mantisse
      exit when  S( I ) = '#'  or else  S( I ) = ':'
	or else  ( not BASEE  and then  ( S( I ) = 'E'  or else  S( I ) = 'e' ) );
      if  S( I ) = '.'  then
        APRES := TRUE;
      elsif  S( I ) /= '_'  then
        X := VALEUR_CHIFFRE( S( I ) );
        if  X >= BASE  then  raise DATA_ERROR;  end if;
        if  NB > 0  or else  X /= 0  then
	if  NB < MAXI  then
	  NB := NB + 1;
	  D( NB ) := X;
	end if;
	if  not APRES  then  POINT := POINT + 1;  end if;
        elsif  APRES  then
	POINT := POINT - 1;
        end if;
      end if;
      I := I + 1;
    end loop;
    if  BASEE  then  I := I + 1;  end if;								-- delimiteur fermant
    if  I <= S'LAST  then										-- exposant : puissance de la base
      I := I + 1;
      if  S( I ) = '-'  or else  S( I ) = '+'  then
        E_NEG := S( I ) = '-';
        I := I + 1;
      end if;
      while  I <= S'LAST  loop
        if  S( I ) /= '_'  and then  E < 10_000  then  E := 10 * E + VALEUR_CHIFFRE( S( I ) );  end if;
        I := I + 1;
      end loop;
    end if;
    if  E_NEG  then  POINT := POINT - E;  else  POINT := POINT + E;  end if;

    if  NB > 0  then
      for  K in 1 .. POINT  loop
        X := 0;
        if  K <= NB  then  X := D( K );  end if;
        N := N * BASE - X;
      end loop;
      if  POINT < 0  then										-- 0.00d : les zeros comptent
        if  POINT < -60  then
	NB := 0;											-- moins de 2 ** (-31) dans toute base
        else
	for  K in reverse 1 .. MAXI  loop
	  if  K + POINT >= 1  then  D( K ) := D( K + POINT );  else  D( K ) := 0;  end if;
	end loop;
	NB := NB - POINT;
	if  NB > MAXI  then  NB := MAXI;  end if;
        end if;
        POINT := 0;
      end if;
      for  BIT in 1 .. 31  loop
        X := 0;
        for  K in reverse POINT + 1 .. NB  loop
	X := X + 2 * D( K );
	D( K ) := X mod BASE;
	X := X / BASE;
        end loop;
        if  X /= 0  then  F := F + POIDS;  end if;
        POIDS := POIDS / 2;
      end loop;
      if  PAR_EXCES  and then  F < FRACTION'LAST  then
        for  K in POINT + 1 .. NB  loop
	if  D( K ) /= 0  then
	  F := F + FRACTION'SMALL;
	  exit;
	end if;
        end loop;
      end if;
    end if;
    if  NEG  then
      ENTIER := N;
      FRAC   := - F;
    else
      ENTIER := - N;
      FRAC   := F;
    end if;

  end	VALEUR_EXACTE;
	-------------



				--------
  package body			FIXED_IO
  is				--------
		-- Lot 8 : corps propre au profil P32, ou FLOAT (24 bits) porte moins de chiffres qu'un fixe (31).

		---------------
    procedure	PARTIES_EXACTES	( V :in NUM; ENTIER :out INTEGER; EXACTES :out BOOLEAN )
    is		---------------
		-- EXACTES : V = NUM( ENTIER ) + une fraction, sans erreur et sans sortir de NUM.  Faux si zero n'est
		-- pas dans NUM ou si le small ne divise pas les entiers : FLOAT fait alors l'affaire.
      N		: INTEGER;
    begin
      N := INTEGER( UNITES( V ) );									-- tronque (conversion de fixes)
      ENTIER  := N;
      EXACTES := NUM'FIRST <= 0.0  and then  NUM'LAST >= 0.0  and then  NUM'SMALL <= 1.0
	       and then  INTEGER( UNITES( NUM( N ) ) ) = N;
    end	PARTIES_EXACTES;
	---------------


		-----
    function	IMAGE		( V :NUM; FORE, AFT :FIELD; EXP :INTEGER )		return STRING
    is		-----
      N		: INTEGER;
      R		: FLOAT;
      OK		: BOOLEAN;
      F		: FRACTION;
    begin
      PARTIES_EXACTES( V, N, OK );
      if  OK  then
        F := FRACTION( V - NUM( N ) );
      else
        R := FLOAT( V ) - FLOAT( N );
        if  R >= 1.0  or else  R <= -1.0  then  R := 0.0;  end if;						-- N arrondi en flottant
        F := FRACTION( R );
      end if;
      if  N > 0  then  N := - N;  end if;
      if  F < 0.0  then  F := - F;  end if;
      return  IMAGE_EXACTE( V < 0.0, N, F, FORE, AFT, EXP );
    end	IMAGE;
	-----



			---
    procedure		GET		( FILE  :in FILE_TYPE;
					  ITEM  :out NUM;
					  WIDTH :in FIELD		:= 0
					)
    is			---

      TAMPON		: STRING( 1 .. MAX_LEXEME );
      LONG		: NATURAL;
      V			: NUM;
      DERNIER		: POSITIVE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      LIRE_LEXEME( FILE, WIDTH, LEX_REEL, TAMPON, LONG );						-- LRM 14.3.8 : lexeme du fichier,
      begin												-- converti par le GET sur chaine
        GET( TAMPON( 1 .. LONG ), V, DERNIER );
      exception
        when END_ERROR =>  raise DATA_ERROR;								-- champ blanc ou vide
      end;
      FIN_DE_CHAMP( TAMPON( 1 .. LONG ), DERNIER );
      ITEM := V;											-- ITEM intact en cas d'erreur

    end	GET;
	---


			---
    procedure		GET		( ITEM  :out NUM; WIDTH :in FIELD := 0 )
    is			---
    begin
      GET( DEFAULT_INPUT, ITEM, WIDTH );

    end	GET;
	----


			---
    procedure		PUT		( FILE :in FILE_TYPE;
					  ITEM :in NUM;
					  FORE :in FIELD		:= DEFAULT_FORE;
					  AFT  :in FIELD		:= DEFAULT_AFT;
					  EXP  :in FIELD		:= DEFAULT_EXP
					)
    is			---
    begin
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
      declare
        S		:constant STRING	:= IMAGE( ITEM, FORE, AFT, EXP );
      begin
        for  K in S'RANGE  loop
	PUT( FILE, S( K ) );
        end loop;
      end;
      FIN_ELEMENT( FILE );

    exception
      when others =>										-- rien n'est ecrit
        ABANDON_ELEMENT;
        raise;
    end	PUT;
	---


			---
    procedure		PUT		( ITEM :in NUM;
					  FORE :in FIELD		:= DEFAULT_FORE;
					  AFT  :in FIELD		:= DEFAULT_AFT;
					  EXP  :in FIELD		:= DEFAULT_EXP
					)
    is			---
    begin
      PUT( DEFAULT_OUTPUT, ITEM, FORE, AFT, EXP );

    end	PUT;
	----


			---
    procedure		GET		( FROM :in STRING;
					  ITEM :out NUM;
					  LAST :out POSITIVE
					)
    is			---

      DEBUT, FIN		: INTEGER;
      N			: INTEGER;
      F			: FRACTION;
      V			: FLOAT;
      OK			: BOOLEAN;

    begin
      ANALYSER( FROM, LEX_REEL, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
      begin
        VALEUR_EXACTE( FROM( DEBUT .. FIN ), N, F, PAR_EXCES => NUM'SMALL > 2.0 ** (-24) );	-- DATA_ERROR (base, chiffre)
        OK := NUM'FIRST <= 0.0  and then  NUM'LAST >= 0.0  and then  NUM'SMALL <= 1.0
	    and then  INTEGER( UNITES( NUM( N ) ) ) = N;
        if  OK  then
	ITEM := NUM( N ) + NUM( F );							-- troncature, comme un litteral du programme
        else
	V := VALEUR_REELLE( FROM( DEBUT .. FIN ) );
	if  V < FLOAT( NUM'FIRST )  or else  V > FLOAT( NUM'LAST )  then  raise DATA_ERROR;  end if;
	ITEM := NUM( V );								-- d'un flottant, la conversion arrondit
        end if;
      exception
        when CONSTRAINT_ERROR | NUMERIC_ERROR =>  raise DATA_ERROR;					-- LRM 14.3.8 : hors du sous-type NUM
      end;
      LAST := FIN;

    end	GET;
	---


			---
    procedure		PUT		( TO   :out STRING;
					  ITEM :in NUM;
					  AFT  :in FIELD		:= DEFAULT_AFT;
					  EXP  :in INTEGER		:= DEFAULT_EXP
					)
    is			---
      S		:constant STRING	:= IMAGE( ITEM, 0, AFT, EXP );
    begin
      if  S'LENGTH > TO'LENGTH  then
        raise LAYOUT_ERROR;									-- LRM 14.3.8(15)
      end if;
      TO := ( TO'RANGE => ' ' );
      TO( TO'LAST - S'LENGTH + 1 .. TO'LAST ) := S;

    end	PUT;
	---

	--------
  end	FIXED_IO;
