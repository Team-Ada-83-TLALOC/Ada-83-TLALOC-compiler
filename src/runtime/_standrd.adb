-- INCLUSION DE RUNTIME VIA BODY STANDARD

				--------
package body			_standrd
is				--------

  type ENUM_USE_INFO	is record
			  SIZ		: NATURAL;
			  FST, LST	: INTEGER;
			end record;

  type FIXED_USE_INFO	is record
			  SIZ		: NATURAL;
			  FST, LST	: LONG_INTEGER;
			  NUMER, DENOM	: LONG_INTEGER;
			end record;

  type FLOAT_USE_INFO	is record							-- info d'un type flottant (EMIT_FLOAT_MODEL_INFO) :
			  SIZ		: NATURAL;					-- grandeurs du MODELE (LRM 3.5.7, 3.5.8) lues par
			  FST, LST	: LONG_FLOAT;					-- un corps generique pour un formel DIGITS <>
			  NB_DIGITS, MANTISSA, SAFE_EMAX	: INTEGER;
			  BASE_DIGITS, BASE_MANTISSA	: INTEGER;
			end record;


				-- EXCEPTIONS SERVICE

  EXCEPTIONS_TOP_CTX	: LONG_INTEGER;								-- PILIER 11 : sommet de la pile des contextes de reprise
  EXCEPTIONS_CURRENT	: LONG_INTEGER;								-- identite (@doublet STR) de l'exception en cours

  type FP_ARRAY		is array ( 0 .. 31 ) of LONG_INTEGER;
  type EXCEPTION_CONTEXT	is record
			  PREV_CTX, DISPATCH,
			  RBP, RSP, R13, R14,
			  NXT_LVL			: LONG_INTEGER;
			  FRAME_POINTERS		: FP_ARRAY;
			end record;
  EXC_CTX0		: EXCEPTION_CONTEXT;							-- contexte-sentinelle : 7 qwords d'en-tete + FP(0)


				-- PRIMITIVES APPELEES PAR L'EXPANSEUR (CALL STANDARD. ,NOM_Lnn) : declarees ici,
				-- avant tout corps, pour que leurs etiquettes ne dependent pas du code des corps.
				-- Ajouter une primitive EN FIN de liste ; resynchroniser l'expanseur si l'on change
				-- ce qui precede (types, objets).
  function		WIDTH		( BIT_SIZE :INTEGER )			return INTEGER;
  function		INTEGER_IMAGE	( ITEM :LONG_INTEGER )			return STRING;
  function		ENUM_IMAGE	( IMAGES :STRING; REP :INTEGER )	return STRING;
  function		INTEGER_VALUE	( S :STRING )				return LONG_INTEGER;
  function		INTEGER_POW	( X, N : LONG_INTEGER )			return LONG_INTEGER;
  function		CONCAT_STRING	( L, R :STRING )			return STRING;
  function		ENUM_VALUE	( IMAGES :STRING; S :STRING )		return LONG_INTEGER;
  function		ENUM_WIDTH	( IMAGES :STRING; LO, HI :INTEGER )	return INTEGER;
  function		INTEGER_WIDTH	( LO, HI :LONG_INTEGER )		return INTEGER;	-- lot 87
  function		RESERVER		( OCTETS :LONG_INTEGER )		return LONG_INTEGER;	-- lot 4 : L12, allocateurs
  procedure	RENDRE		( ADRESSE :LONG_INTEGER );						-- lot 4 : L13, UNCHECKED_DEALLOCATION


				-- LE TAS (lot 4)
				-- L'expanseur appelle RESERVER pour tout allocateur et RENDRE pour UNCHECKED_DEALLOCATION.
				--
				-- Le tas est un tableau de mots de 8 octets (4 en P32).  Un bloc est repere par le rang de son premier
				-- mot et ne porte aucun en-tete : son etat et sa longueur sont dans la CARTE, un octet par mot.
				-- Les blocs neufs sont pris du haut vers le bas (SOMMET), les blocs rendus sont repris par
				-- longueur exacte (LIBRES) ou dans la liste des grands ; le premier mot d'un bloc libre porte
				-- le rang du suivant.  Un bloc repris est remis a zero : le code engendre compte dessus.
				--
				-- CARTE( I ), I premier mot d'un bloc de L mots :
				--	1 .. 60	occupe, L = CARTE( I )
				--	61	occupe, L > 60, ecrite en base 100 dans CARTE( I+1 .. I+4 ) sous la forme -1 - chiffre
				--	65 .. 125	les memes, libre
				-- Ailleurs la carte est nulle ou negative : une adresse qui n'est pas celle d'un bloc occupe se
				-- reconnait, et RENDRE n'en fait rien.
				--
				-- Les types _tas et _carte ont un nom qu'aucun programme ne peut ecrire : leurs NEW sont les seuls
				-- que l'expanseur code par HEAP_ALLOC.

  OCTETS_PAR_MOT	:constant		:= 8;								-- lot 8 : comp_PREDEFS_P32 met 4
  MOT_ENTAME	:constant		:= OCTETS_PAR_MOT - 1;
  DERNIER_MOT	:constant		:= 8 * 1024 * 1024 - 1;						-- 64 Mio moins un mot (P32 : 32 Mio)
  PETIT		:constant		:= 60;
  LIBRE		:constant		:= 64;
  ESSAIS		:constant		:= 64;								-- grands blocs examines avant de prendre du neuf

  subtype MOT		is INTEGER range 1 .. DERNIER_MOT;
  subtype RANG		is INTEGER range 0 .. DERNIER_MOT + 1;						-- 0 : fin de liste
  type ETAT		is range -128 .. 127;

  type LES_MOTS		is array ( MOT ) of LONG_INTEGER;
  type LES_ETATS		is array ( MOT ) of ETAT;
  type _tas		is access LES_MOTS;
  type _carte		is access LES_ETATS;
  type TETES		is array ( INTEGER range 1 .. PETIT ) of RANG;

  TAS		: _tas		:= new LES_MOTS;
  CARTE		: _carte		:= new LES_ETATS;
  BASE		: LONG_INTEGER;									-- adresse du mot 1 ; 0 tant que le tas n'a pas servi
  SOMMET		: RANG		:= DERNIER_MOT + 1;							-- premier mot du dernier bloc neuf
  LIBRES		: TETES		:= ( TETES'RANGE => 0 );
  GRANDS		: RANG		:= 0;
  A_REGROUPER	: BOOLEAN		:= FALSE;								-- un bloc a ete rendu depuis le dernier regroupement

			-----
  function		WIDTH	( BIT_SIZE :INTEGER )	return INTEGER
  is			-----
  begin
    if  BIT_SIZE <= 8  then  return 4;									-- +255
    elsif  BIT_SIZE <= 16  then  return 6;								-- +32767
    elsif  BIT_SIZE <= 32  then  return 11;								-- +4294967295
    elsif  BIT_SIZE <= 64  then  return 21;								-- +1,844674407371E19
    else  return 40;										-- 128 bits 3,4028236692094E38
    end if;

  end	WIDTH;
	-----


			-------------
  function		INTEGER_IMAGE	( ITEM :LONG_INTEGER )	return STRING
  is			-------------
			--| ITEM et N en LONG_INTEGER : la valeur arrive sur 64 bits pour tout
			--| type entier ; en INTEGER, LONG_INTEGER'IMAGE (2**32) rendait " 0",
			--| y compris dans T2 (constantes de fixes de CODE_STATIC_FIXED_VALUE).

    LEN	: INTEGER;

  begin
		-------------------
		INTEGER_IMAGE_WIDTH:
    declare
      N	: LONG_INTEGER := ITEM;

    begin
      LEN := 1;
      if N = 0 then
        LEN := 2;

      else
        if N > 0 then
	N := -N;
        end if;

        while N /= 0 loop
	LEN := LEN + 1;
	N := N / 10;
        end loop;

      end if;

    end	INTEGER_IMAGE_WIDTH;
	-------------------
    declare
      BUF : STRING (1 .. LEN);
      POS : INTEGER := LEN;
      N	: LONG_INTEGER := ITEM;
      DIG : INTEGER;
    begin
      if N = 0 then
        BUF(POS) := '0';
        POS := POS - 1;

      else
    -- On travaille en négatif pour éviter le cas INTEGER'FIRST.
        if N > 0 then
	N := -N;
        end if;

        while N /= 0 loop
	DIG := INTEGER (-(N rem 10));
	BUF(POS) := CHARACTER'VAL(CHARACTER'POS('0') + DIG);
	POS := POS - 1;
	N := N / 10;
        end loop;
      end if;

      if ITEM < 0 then
        BUF(POS) := '-';
      else
        BUF(POS) := ' ';
      end if;

      return BUF;
    end;

  end	INTEGER_IMAGE;
	-------------


			----------
  function		ENUM_IMAGE	( IMAGES :STRING; REP :INTEGER )	return STRING
  is			----------
  -- Primitive Ada cachee de l''IMAGE des ENUMERES, pendant d'INTEGER_IMAGE.
  -- Appelee par le code genere : CODE_IMAGE empile le descripteur resultat,
  -- REP (l'argument de l'attribut, deja empile par l'appelant), puis le
  -- doublet IMAGES du type -- qui est le doublet contractuel pose par
  -- END_BLOC_DEF a use__info+16 (SIZ@0, FST@4, LST@8, pad, data_ptr@16,
  -- info_ptr@24 ; pieges n 29 et 87) : directement un doublet STRING,
  -- zero copie.  Format IMAGES : triplets ( REP, LEN, caracteres... ),
  -- dans l'ordre des positions (lot 108 : REP = position mod 256, la
  -- position est le rang du triplet),
  -- le meme que celui parcouru par TEXT_IO.ENUMERATION_IO (PUT/GET).
    I		: POSITIVE	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
    LEN		: INTEGER;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
      LEN	     := CHARACTER'POS( IMAGES( I + 1 ) );

      if  ITEM_REP = REP  then
        declare
	-- Rebasage OBLIGATOIRE a 1..LEN (LRM 3.5.5 : la borne basse du
	-- resultat de 'IMAGE est 1) : LEX compte dessus (IMAGE(4..LGR)).
	-- Initialisation par tranche : c'est le patch n 3 de
	-- COMPILE_ARRAY_VAR qui rend cette declaration compilable.
	IMG	: constant STRING( 1 .. LEN ) := IMAGES( I + 2 .. I + 1 + LEN );
        begin
	return IMG;
        end;
      end if;

      I := I + 2 + LEN;
    end loop;

    raise PROGRAM_ERROR;										-- valeur hors table : bruyant (piege n 53)

  end	ENUM_IMAGE;
	----------


			-------------
  function		INTEGER_VALUE	( S :STRING )	return LONG_INTEGER
  is			-------------
  -- Primitive Ada cachee de 'VALUE des ENTIERS, reciproque
  -- d'INTEGER_IMAGE.  Appelee par le code genere : CODE_VALUE empile
  -- le lieu resultat (qword), puis @doublet de la chaine (l'argument,
  -- deja empile par l'appelant de la forme appel).
  -- LRM 3.5.5 (lot 87) : blancs de tete/queue, un signe optionnel, puis
  -- la syntaxe d'un litteral entier (LRM 2.4) : numeral, litteral base
  -- 2..16 delimite par # ou : (2.10), exposant E/e sans signe moins,
  -- soulignes entre deux chiffres seulement.  Chaine illicite ou
  -- depassement de LONG_INTEGER -> CONSTRAINT_ERROR.  Le resultat est
  -- du type de base : pas de controle du sous-type (c35503c/e).
    I		: INTEGER		:= S'FIRST;
    N		: LONG_INTEGER	:= 0;				-- accumule en NEGATIF
    B		: LONG_INTEGER	:= 10;
    E		: LONG_INTEGER	:= 0;
    NEGATIVE	: BOOLEAN		:= FALSE;
    DELIM		: CHARACTER;

    function	CHIFFRE	( C :CHARACTER )	return LONG_INTEGER
    is		-------
    begin
      if     C >= '0'  and then  C <= '9'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( '0' );
      elsif  C >= 'A'  and then  C <= 'F'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( 'A' ) + 10;
      elsif  C >= 'a'  and then  C <= 'f'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( 'a' ) + 10;
      end if;
      return  -1;
    end	CHIFFRE;

    procedure	LIRE	( BASE :LONG_INTEGER; R :out LONG_INTEGER )	-- chiffre {[_] chiffre}
    is		----									-- valeur en NEGATIF
      V		: LONG_INTEGER	:= 0;
      DV		: LONG_INTEGER;
    begin
      loop
        if  I > S'LAST  then  raise CONSTRAINT_ERROR;  end if;
        DV := CHIFFRE( S(I) );
        if  DV < 0  or else  DV >= BASE  then  raise CONSTRAINT_ERROR;  end if;
        if  V < ( LONG_INTEGER'FIRST + DV ) / BASE  then  raise CONSTRAINT_ERROR;  end if;
        V := V * BASE - DV;
        I := I + 1;
        exit when  I > S'LAST;
        if  S(I) = '_'  then
	I := I + 1;									-- un chiffre doit suivre
        else
	DV := CHIFFRE( S(I) );
	exit when  DV < 0  or else  DV >= BASE;
        end if;
      end loop;
      R := V;
    end	LIRE;

  begin
    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de tete
      I := I + 1;
    end loop;

    if  I <= S'LAST  and then  ( S(I) = '-'  or else  S(I) = '+' )  then
      NEGATIVE := S(I) = '-';
      I := I + 1;
    end if;

    LIRE( 10, N );
    if  I <= S'LAST  and then  ( S(I) = '#'  or else  S(I) = ':' )  then	-- litteral base
      if  N < -16  or else  N > -2  then  raise CONSTRAINT_ERROR;  end if;
      B := -N;
      DELIM := S(I);
      I := I + 1;
      LIRE( B, N );
      if  I > S'LAST  or else  S(I) /= DELIM  then  raise CONSTRAINT_ERROR;  end if;
      I := I + 1;
    end if;

    if  I <= S'LAST  and then  ( S(I) = 'E'  or else  S(I) = 'e' )  then	-- exposant
      I := I + 1;
      if  I <= S'LAST  and then  S(I) = '+'  then  I := I + 1;  end if;
      LIRE( 10, E );
      if  N /= 0  then
        while  E < 0  loop								-- E en NEGATIF
	if  N < LONG_INTEGER'FIRST / B  then  raise CONSTRAINT_ERROR;  end if;
	N := N * B;
	E := E + 1;
        end loop;
      end if;
    end if;

    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de queue
      I := I + 1;
    end loop;

    if  I <= S'LAST  then  raise CONSTRAINT_ERROR;  end if;			-- reliquat illicite

    if  NEGATIVE  then
      return  N;
    elsif  N = LONG_INTEGER'FIRST  then
      raise CONSTRAINT_ERROR;
    else
      return  -N;
    end if;

  end	INTEGER_VALUE;
	-------------


		-----------
  function	INTEGER_POW	( X, N : LONG_INTEGER )	return LONG_INTEGER
  is		-----------

    R	: LONG_INTEGER	:= 1;
    B	: LONG_INTEGER	:= X;
    E	: LONG_INTEGER	:= N;

  begin
    if  E < 0  then
      raise  CONSTRAINT_ERROR;
    end if;
    while  E > 0  loop
      R := R * B;
      E := E - 1;
    end loop;

    return  R;

  end	INTEGER_POW;
	-----------


			-------------
  function		CONCAT_STRING	( L, R :STRING )	return STRING
  is			-------------
  -- Concatenation HORS LIGNE (taille de TLALOC, 26 novembre 2026).  Le code
  -- genere appelle cette fonction pour tout "&" dont les composants font un
  -- octet (CONCATENATION_OPERATOR) : convention fonction-tableau, descripteur
  -- resultat, puis R, puis L.  Meme resultat que le developpement en ligne :
  -- octets de L puis de R.  Ecrite SANS "&" (elle s'appellerait elle-meme).
  -- Etiquette fixee par la declaration en tete de corps (CONCAT_STRING_L8,
  -- lot 30).  Lot 88 (LRM 4.5.3) : L nul -> R ; sinon bornes L'FIRST ..
  -- (c42007e, c45342a).  Une borne L'FIRST < 1 (indice d'un autre type) garde
  -- 1 .. N : un STRING ne la porte pas.
  begin
    if  L'LENGTH = 0  then
      return  R;
    end if;
    if  L'FIRST < 1  then
      declare
        RES	: STRING( 1 .. L'LENGTH + R'LENGTH );
      begin
        RES( 1 .. L'LENGTH ) := L;
        RES( L'LENGTH + 1 .. RES'LAST ) := R;
        return  RES;
      end;
    end if;
    declare
      RES	: STRING( L'FIRST .. L'LAST + R'LENGTH );
    begin
      RES( L'FIRST .. L'LAST ) := L;
      RES( L'LAST + 1 .. RES'LAST ) := R;
      return  RES;
    end;
  end	CONCAT_STRING;
	-------------


			----------
  function		ENUM_VALUE	( IMAGES :STRING; S :STRING )	return LONG_INTEGER
  is			----------
  -- Lot 61 : primitive Ada cachee de 'VALUE des ENUMERES, reciproque
  -- d'ENUM_IMAGE.  Appelee par le code genere : CODE_VALUE empile le lieu
  -- resultat (qword), puis @doublet de S (l'argument, deja empile par
  -- l'appelant), puis le doublet IMAGES du type (use__info+16) -- les
  -- parametres arrivent en ordre inverse, comme pour ENUM_IMAGE.
  -- LRM 3.5.5 : blancs (espaces) de tete et de queue ignores ; un
  -- identificateur se compare sans tenir compte de la casse (les images
  -- de la table sont en majuscules), un litteral caractere tel quel.
  -- Aucune correspondance -> CONSTRAINT_ERROR.  Rend la POSITION (lot 60).
    F		: INTEGER	:= S'FIRST;
    L		: INTEGER	:= S'LAST;
    I		: INTEGER	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
    LEN		: INTEGER;
    K		: INTEGER;
    C		: CHARACTER;
    EGAL	: BOOLEAN;
  begin
    while  F <= L  and then  S( F ) = ' '  loop					-- blancs de tete
      F := F + 1;
    end loop;
    while  L >= F  and then  S( L ) = ' '  loop					-- blancs de queue
      L := L - 1;
    end loop;
    if  F > L  then
      raise CONSTRAINT_ERROR;
    end if;

    while  I <= IMAGES'LAST  loop
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
      LEN	     := CHARACTER'POS( IMAGES( I + 1 ) );
      if  LEN = L - F + 1  then
        EGAL := TRUE;
        K := 0;
        while  EGAL  and then  K < LEN  loop
	C := S( F + K );
	if  S( F ) /= '''  and then  C >= 'a'  and then  C <= 'z'  then		-- identificateur : majuscules
	  C := CHARACTER'VAL( CHARACTER'POS( C ) - 32 );
	end if;
	EGAL := C = IMAGES( I + 2 + K );
	K := K + 1;
        end loop;
        if  EGAL  then
	return  LONG_INTEGER( ITEM_REP );
        end if;
      end if;
      I := I + 2 + LEN;
    end loop;

    raise CONSTRAINT_ERROR;

  end	ENUM_VALUE;
	----------


			----------
  function		ENUM_WIDTH	( IMAGES :STRING; LO, HI :INTEGER )	return INTEGER
  is			----------
  -- Lot 61 : 'WIDTH d'un sous-type ENUMERE a bornes dynamiques (LRM 3.5.5) :
  -- plus longue image des litteraux de positions LO .. HI (0 si l'intervalle
  -- est nul).  Les bornes statiques sont pliees par l'expanseur.  Appel :
  -- lieu resultat, puis HI, LO, IMAGES (ordre inverse, comme ENUM_IMAGE).
    I		: INTEGER	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
    LEN		: INTEGER;
    W		: INTEGER	:= 0;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
      LEN	     := CHARACTER'POS( IMAGES( I + 1 ) );
      if  ITEM_REP >= LO  and then  ITEM_REP <= HI  and then  LEN > W  then
        W := LEN;
      end if;
      I := I + 2 + LEN;
    end loop;
    return  W;
  end	ENUM_WIDTH;
	----------


			-------------
  function		INTEGER_WIDTH	( LO, HI :LONG_INTEGER )	return INTEGER
  is			-------------
  -- Lot 87 : 'WIDTH d'un sous-type ENTIER a bornes dynamiques (LRM 3.5.5) :
  -- plus longue image (signe ou blanc compris) des valeurs LO .. HI, atteinte
  -- a l'une des bornes ; 0 si l'intervalle est nul (c35503b).  Les bornes
  -- statiques sont pliees par l'expanseur.  Appel : lieu resultat, puis HI,
  -- LO (ordre inverse, comme ENUM_WIDTH).
    W1		: INTEGER;
    W2		: INTEGER;
  begin
    if  LO > HI  then
      return  0;
    end if;
    W1 := INTEGER_IMAGE( LO )'LENGTH;
    W2 := INTEGER_IMAGE( HI )'LENGTH;
    if  W1 > W2  then
      return  W1;
    end if;
    return  W2;
  end	INTEGER_WIDTH;
	-------------


			--------
  function		LONGUEUR		( I :MOT )	return INTEGER						-- en mots, bloc occupe ou libre
  is			--------
    E		: INTEGER	:= INTEGER( CARTE( I ) );
    L		: INTEGER	:= 0;
  begin
    if  E >= LIBRE  then
      E := E - LIBRE;
    end if;
    if  E <= PETIT  then
      return  E;
    end if;
    for  K in 1 .. 4  loop
      L := 100 * L - 1 - INTEGER( CARTE( I + K ) );
    end loop;
    return  L;
  end	LONGUEUR;
	--------


			-------
  procedure		MARQUER		( I :MOT;  L, ETAT_LIBRE :INTEGER )					-- ETAT_LIBRE : 0 ou LIBRE
  is			-------
    Q		: INTEGER	:= L;
  begin
    if  L <= PETIT  then
      CARTE( I ) := ETAT( L + ETAT_LIBRE );
      return;
    end if;
    CARTE( I ) := ETAT( PETIT + 1 + ETAT_LIBRE );
    for  K in reverse 1 .. 4  loop
      CARTE( I + K ) := ETAT( -1 - Q mod 100 );
      Q := Q / 100;
    end loop;
  end	MARQUER;
	-------


			-------
  procedure		RANGER		( I :MOT;  L :INTEGER )							-- bloc libre, en tete de sa liste
  is			-------
  begin
    MARQUER( I, L, LIBRE );
    if  L <= PETIT  then
      TAS( I )    := LONG_INTEGER( LIBRES( L ) );
      LIBRES( L ) := I;
    else
      TAS( I ) := LONG_INTEGER( GRANDS );
      GRANDS   := I;
    end if;
  end	RANGER;
	-------


			--------
  procedure		DECOUPER		( I :MOT;  L, VOULU :INTEGER;  PRIS :out RANG )				-- I est hors des listes
  is			--------
  begin
    if  L > VOULU  then
      RANGER( I, L - VOULU );									-- le bas reste libre
    end if;
    PRIS := I + ( L - VOULU );
    MARQUER( I + ( L - VOULU ), VOULU, 0 );
  end	DECOUPER;
	--------


			------------------
  procedure		CHERCHER_UN_GRAND	( VOULU, LIMITE :INTEGER;  PRIS :out RANG )				-- premier qui convient ; 0 : aucun
  is			------------------
    AVANT		: RANG	:= 0;
    I		: RANG	:= GRANDS;
    L		: INTEGER;
    N		: INTEGER	:= 0;
  begin
    PRIS := 0;
    while  I /= 0  and then  N < LIMITE  loop
      L := LONGUEUR( I );
      if  L >= VOULU  then
        if  AVANT = 0  then  GRANDS := RANG( TAS( I ) );  else  TAS( AVANT ) := TAS( I );  end if;
        DECOUPER( I, L, VOULU, PRIS );
        return;
      end if;
      AVANT := I;
      I     := RANG( TAS( I ) );
      N     := N + 1;
    end loop;
  end	CHERCHER_UN_GRAND;
	------------------


			---------
  procedure		REGROUPER									-- refait les listes, voisins libres reunis
  is			---------
    I, J		: INTEGER	:= SOMMET;
    L		: INTEGER;
  begin
    LIBRES := ( TETES'RANGE => 0 );
    GRANDS := 0;
    while  I <= DERNIER_MOT  loop
      L := LONGUEUR( I );
      if  CARTE( I ) > LIBRE  then
        J := I + L;
        while  J <= DERNIER_MOT  and then  CARTE( J ) > LIBRE  loop
	L	:= L + LONGUEUR( J );
	CARTE( J ) := 0;
	J	:= I + L;
        end loop;
        RANGER( I, L );
      end if;
      I := I + L;
    end loop;
    A_REGROUPER := FALSE;
  end	REGROUPER;
	---------


			-------------
  procedure		DANS_LE_RENDU	( L :INTEGER;  PRIS :out RANG )						-- plus de neuf : un bloc rendu plus long
  is			-------------
    I		: RANG;
  begin
    PRIS := 0;
    if  L <= PETIT  then
      for  K in L .. PETIT  loop
        I := LIBRES( K );
        if  I /= 0  then
	LIBRES( K ) := RANG( TAS( I ) );
	DECOUPER( I, K, L, PRIS );
	return;
        end if;
      end loop;
    end if;
    CHERCHER_UN_GRAND( L, INTEGER'LAST, PRIS );
  end	DANS_LE_RENDU;
	-------------


			--------
  function		RESERVER		( OCTETS :LONG_INTEGER )	return LONG_INTEGER
  is			--------
  -- LRM 4.8 : place d'un objet alloue ; rend son adresse.  STORAGE_ERROR si elle manque (4.8(13), 11.1), ou
  -- si OCTETS est negatif (taille refusee, lot Booch A22).
    L		: INTEGER;
    I		: RANG	:= 0;
  begin
    if  OCTETS < 0  or else  OCTETS > OCTETS_PAR_MOT * DERNIER_MOT  then
      raise STORAGE_ERROR;
    end if;
    L := INTEGER( ( OCTETS + MOT_ENTAME ) / OCTETS_PAR_MOT );
    if  L = 0  then
      L := 1;											-- objet vide : une adresse a lui
    end if;

    if  L <= PETIT  then
      I := LIBRES( L );
      if  I /= 0  then
        LIBRES( L ) := RANG( TAS( I ) );
        CARTE( I )  := ETAT( L );
      end if;
    elsif  GRANDS /= 0  then
      CHERCHER_UN_GRAND( L, ESSAIS, I );
    end if;

    if  I = 0  then
      if  SOMMET > L  then									-- du neuf, a zero depuis l'amorcage
        SOMMET := SOMMET - L;
        MARQUER( SOMMET, L, 0 );
        if  BASE = 0  then
	BASE := LONG_INTEGER( TAS( 1 )'ADDRESS );
        end if;
        return  BASE + OCTETS_PAR_MOT * LONG_INTEGER( SOMMET - 1 );
      end if;
      DANS_LE_RENDU( L, I );
      if  I = 0  and then  A_REGROUPER  then
        REGROUPER;
        DANS_LE_RENDU( L, I );
      end if;
      if  I = 0  then
        raise STORAGE_ERROR;
      end if;
    end if;

    for  K in I .. I + L - 1  loop
      TAS( K ) := 0;
    end loop;
    return  BASE + OCTETS_PAR_MOT * LONG_INTEGER( I - 1 );
  end	RESERVER;
	--------


			------
  procedure		RENDRE		( ADRESSE :LONG_INTEGER )
  is			------
  -- LRM 13.10.1 : la place du bloc d'adresse ADRESSE est rendue.  Sans effet si ce n'est pas celle d'un bloc
  -- occupe : null, second appel par un autre nom, objet qui ne vient pas d'un allocateur.
    D		: LONG_INTEGER	:= ADRESSE - BASE;
    I		: MOT;
  begin
    if  BASE = 0  or else  D < 0  or else  D >= OCTETS_PAR_MOT * DERNIER_MOT  or else  D mod OCTETS_PAR_MOT /= 0  then
      return;
    end if;
    I := INTEGER( D / OCTETS_PAR_MOT ) + 1;
    if  CARTE( I ) in 1 .. PETIT + 1  then
      RANGER( I, LONGUEUR( I ) );
      A_REGROUPER := TRUE;
    end if;
  end	RENDRE;
	------


	--------
end	_standrd;
	--------
