------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				---------
	package body		ATTRIBUTS
				---------
is


  package CODI	renames EXPANDER.UTILS;
  use CODI;


		-----------------
    function	IS_BASE_ATTRIBUTE		( A : TREE )	return BOOLEAN
    is		-----------------
    begin
      if  A.TY = DN_ATTRIBUTE  then
        declare
	A_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, A ) ) );
        begin
	return  A_NAME = "BASE";
        end;
      end if;

      return FALSE;

    end	IS_BASE_ATTRIBUTE;
	-----------------


		----------------------
    function	NORMALIZED_PREFIX_NAME	( RAW_PREFIX :TREE )	return TREE
    is		----------------------
    begin
      if  IS_BASE_ATTRIBUTE( RAW_PREFIX )  then
        return  LAST_OF_SELECTED( D( AS_NAME, RAW_PREFIX ) );
      else
        return  LAST_OF_SELECTED( RAW_PREFIX );
      end if;

    end	NORMALIZED_PREFIX_NAME;
	----------------------


		---------------
    function	PREFIX_NAME_STR	( PREFIX_NAME :TREE )	return STRING
    is		---------------
	-- Dette D10 : prefixe non nomme (appel de fonction, indexe, tranche)
	-- -- pas de LX_SYMREP. Chaine vide : les branches nominales de
	-- CODE_ATTRIBUTE ne sont jamais prises pour ces prefixes (interception
	-- en tete du begin), mais l'ELABORATION ne doit plus tuer l'entree.
    begin
      if  PREFIX_NAME.TY = DN_FUNCTION_CALL
       or else  PREFIX_NAME.TY = DN_INDEXED
       or else  PREFIX_NAME.TY = DN_SLICE
       or else  PREFIX_NAME.TY = DN_ALL							--| Q1b : X.all'LENGTH
      then
        return "";
      else
        return  PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) );
      end if;

    end	PREFIX_NAME_STR;
	---------------


		------------
    function	DEFN_OU_VIDE	( N :TREE )	return TREE
    is		------------
	-- Q1b : un prefixe X.all (DN_ALL) n'a pas de SM_DEFN.
    begin
      if  N.TY in CLASS_DESIGNATOR  then
        return D( SM_DEFN, N );
      end if;
      return TREE_VOID;
    end	DEFN_OU_VIDE;
	------------


				--------------
  procedure			CODE_ATTRIBUTE		( ATTRIBUTE :TREE )
  is				--------------

    RAW_PREFIX		: TREE		:= D( AS_NAME, ATTRIBUTE );
    CHN_ATTR_NAME		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ATTRIBUTE ) ) );

    PREFIX_NAME		: TREE		:= NORMALIZED_PREFIX_NAME( RAW_PREFIX );
    PREFIX_HAS_BASE		: BOOLEAN		:= IS_BASE_ATTRIBUTE( RAW_PREFIX );
    CHN_PREFIX		:constant STRING	:= PREFIX_NAME_STR( PREFIX_NAME );
    subtype CHN_STD		is STRING( 1 .. CHN_ATTR_NAME'LENGTH );
    CHN_ATTR		: CHN_STD		:= CHN_ATTR_NAME;						-- NORMALISER EN STRING A FIRST=1

		----------------
    function	PREFIX_TYPE_SPEC	return TREE
    is		----------------
      PREFIX_DEFN : TREE := D( SM_DEFN, PREFIX_NAME );
      TYPE_SPEC   : TREE := TREE_VOID;
    begin
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );

      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        return  TREE_VOID;
      end if;

      if  TYPE_SPEC /= TREE_VOID  then
        if  TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE  then
	TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
        end if;

        if  PREFIX_HAS_BASE  then
	case  TYPE_SPEC.TY  is
	  when DN_INTEGER
	     | DN_ENUMERATION
	     | DN_FLOAT
	     | DN_FIXED
	     | DN_CONSTRAINED_ARRAY
	     | DN_CONSTRAINED_RECORD
	     | DN_CONSTRAINED_ACCESS =>
	    TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );

	  when others =>
	    null;							-- INTENTIONNEL : type sans vue de base a
								-- normaliser, TYPE_SPEC reste tel quel.
	end case;
        end if;
      end if;

      return  TYPE_SPEC;

    end	PREFIX_TYPE_SPEC;
	----------------

		----------
    function	FLOAT_BITS	return INTEGER
    is		----------
      T : TREE := PREFIX_TYPE_SPEC;
    begin
      if T /= TREE_VOID and then T.TY = DN_FLOAT then

        if  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )  then
	-- Type formel digits <> d'un corps generique PARTAGE : tout
	-- actuel flottant est represente en double a l'execution
	-- (conventions TLALOC -- FLOAT et LONG_FLOAT tous deux en
	-- double ; CVTIF / FMUL 64 bits dans le corps).  Les
	-- attributs MACHINE_* decrivent la representation machine :
	-- famille 64 (53 / 1024 / -1021), meme regle "valeur
	-- machine" que la branche 'DIGITS pour un formel non resolu.
	-- Temoin : FLOAT_IO(LONG_FLOAT).GET -- P=24 arrondissait
	-- 1.0E38 a 24 bits et refusait 1.0E308 (EMAX 128).
	  return 64;
        end if;

        if DI( CD_IMPL_SIZE, T ) <= 32 then
	return 32;
        else
	return 64;
        end if;
      end if;

      return 64;

    end	FLOAT_BITS;
	----------

    procedure PUSH_INT ( I : INTEGER )
    is
    begin
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( I ) );
    end PUSH_INT;

		------------------
    procedure	PUSH_FLOAT_LITERAL  ( S : STRING )
    is		------------------
    begin
      PUT_LINE( tab & "LIF" & tab & S );

    end	PUSH_FLOAT_LITERAL;
	------------------

		---------
    function	FIXED_AFT		( FIXED_SPEC : TREE )	return INTEGER
    is		---------

	-- F-4a -- RM 14.3.8 : AFT = plus petit N >= 1 tel que
	-- 10**N * DELTA >= 1. Avec DELTA = Na/Da : 10**N * Na >= Da.
	-- Valeurs VRAIES, calculees de l'ACTUEL -- pas le 3 de sem-3.

      ACCURACY	: TREE		:= D( SM_ACCURACY, FIXED_SPEC );
      NA  : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, ACCURACY ) ) );
      DA  : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, ACCURACY ) ) );
      P		: LONG_INTEGER	:= 10 * NA;
      N		: INTEGER := 1;
    begin
      while  P < DA  loop
        P := P * 10;
        N := N + 1;
      end loop;
      return N;

    end	FIXED_AFT;
	---------

		----------
    function	FIXED_FORE	( FIXED_SPEC : TREE )	return INTEGER
    is		----------

	-- F-4a -- RM 14.3.8 : FORE = nombre de chiffres de la partie
	-- entiere de la plus grande borne en valeur absolue, PLUS UN
	-- (signe ou espace) ; minimum 2, garanti par N >= 1 ci-dessous.
	-- Bornes lues sur SM_RANGE du spec RESOLU : pour un actuel
	-- sous-type contraint, c'est bien le FORE de la contrainte.

      R	: TREE		:= D( SM_RANGE, FIXED_SPEC );
      FN  : LONG_INTEGER	:= abs LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, D( SM_VALUE, D( AS_EXP1, R ) ) ) ) );
      FD  : LONG_INTEGER	:=     LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, D( SM_VALUE, D( AS_EXP1, R ) ) ) ) );
      LN  : LONG_INTEGER	:= abs LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, D( SM_VALUE, D( AS_EXP2, R ) ) ) ) );
      LD  : LONG_INTEGER	:=     LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, D( SM_VALUE, D( AS_EXP2, R ) ) ) ) );
      M		: LONG_INTEGER;
      N		: INTEGER := 1;
    begin
      FN := FN / FD;										-- partie entiere de |FST|
      LN := LN / LD;										-- partie entiere de |LST|
      if  FN > LN  then M := FN;  else M := LN;  end if;							-- pas de 'MAX : hote Ada 83
      while  M >= 10  loop
        M := M / 10;
        N := N + 1;
      end loop;
      return N + 1;

    end	FIXED_FORE;
	----------

		---------------------
    procedure	CODE_FOLDED_ATTRIBUTE
    is		---------------------
	-- Attribut PLIE par sem (dump F-1) : SM_VALUE porte la valeur,
	-- SM_EXP_TYPE le type du CONTEXTE. Emettre le litteral, rien d'autre.
	-- Regle post-'DIGITS : exactement UNE valeur emise, sinon ANOMALIE.
      VAL		: TREE	:= D( SM_VALUE,    ATTRIBUTE );
      EXP_TYPE	: TREE	:= D( SM_EXP_TYPE, ATTRIBUTE );
    begin
      if  VAL = TREE_VOID  then
	-- Noeud PARTAGE de spec generique : sem ne peut pas plier par
	-- instance. A l'instanciation, resoudre le formel vers l'ACTUEL
	-- (table F-4a) et calculer statiquement. Valeurs VRAIES (RM
	-- 14.3.8), a la difference du pliage sem-3 (3 en dur) -- deux
	-- chemins, deux verites : CONSIGNE, argument pour corriger sem-3.
        if  CODI.IN_GENERIC_INSTANTIATION  then

	PUT_LINE( "; F4A GET  cle=" & PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) )
		  & "  ty=" & NODE_NAME'IMAGE( D( LX_SYMREP, PREFIX_NAME ).TY ) );

	declare
	  ACTUAL  : TREE	:= CODI.GENERIC_ACTUAL_TYPE_OF( PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) ) );
	begin
	  if  ACTUAL /= TREE_VOID  and then  ACTUAL.TY = DN_FIXED  then
	    if	 CHN_ATTR( 1 ) = 'A'  and then  CHN_ATTR( 2 ) = 'F'  then	-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( ACTUAL ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then	-- FORE
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( ACTUAL ) ) );
	      return;
	    end if;
	    -- DELTA/SMALL de formel en instanciation : pas encore vus en
	    -- contexte reel -- l'ANOMALIE ci-dessous les revelera.
	  end if;
	end;
        end if;
        PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem"
		& " ( instanciation = " & BOOLEAN'IMAGE( CODI.IN_GENERIC_INSTANTIATION )
		& ", actuel trouve = " & BOOLEAN'IMAGE(
		CODI.GENERIC_ACTUAL_TYPE_OF( PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) ) ) /= TREE_VOID ) & " )" );
        raise PROGRAM_ERROR;
      end if;

      if  VAL.PT = HI  then										-- entier plie (AFT, FORE)
        PUT_LINE( tab & "LI" & tab & IMAGE( NATURAL( VAL.ABSS ) ) );

      elsif  EXP_TYPE /= TREE_VOID  and then  EXP_TYPE.TY = DN_FIXED  then					-- rationnel, contexte fixed
        CODE_STATIC_FIXED_VALUE( VAL, EXP_TYPE );

      elsif  EXP_TYPE /= TREE_VOID  and then  ( EXP_TYPE.TY = DN_FLOAT  or else  EXP_TYPE.TY = DN_UNIVERSAL_REAL )  then	-- rationnel, contexte FLOTTANT ou universel
	--| lot 45 : contexte universal_real (T'SMALL /= 2.0), code en flottant comme toute
	--| expression universal_real ; levait PROGRAM_ERROR (contexte non traite).
	-- A83041C : FLT := D'DELTA -- l'attribut fixed consomme en flottant.
	-- Meme idiome que CODE_SMALL (rationnel -> LONG_FLOAT -> LIF).
        declare
	NV	: LONG_FLOAT	:= LONG_FLOAT( LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) ) );
	DV	: LONG_FLOAT	:= LONG_FLOAT( LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) ) );
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
	PUT( tab & "LIF" & tab ); LF_IO.PUT( NV / DV ); NEW_LINE;
        end;

      else
        PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " contexte non traite" );
        raise PROGRAM_ERROR;
      end if;

    end	CODE_FOLDED_ATTRIBUTE;
	---------------------

		-----------------
    procedure	CODE_FLOAT_DIGITS
    is		-----------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_INT( 6 );
      else
        PUSH_INT( 15 );
      end if;
    end	CODE_FLOAT_DIGITS;
	-----------------

		-------------------
    procedure	CODE_FLOAT_MANTISSA
    is		-------------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_INT( 24 );
      else
        PUSH_INT( 53 );
      end if;
    end	CODE_FLOAT_MANTISSA;
	-------------------

		------------------
    procedure	CODE_FLOAT_EPSILON
    is		------------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_FLOAT_LITERAL( "1.1920928955078125E-7" );
      else
        PUSH_FLOAT_LITERAL( "2.2204460492503131E-16" );
      end if;
    end	CODE_FLOAT_EPSILON;
	------------------

		---------------
    procedure	CODE_FLOAT_EMAX
    is		---------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_INT( 128 );
      else
        PUSH_INT( 1024 );
      end if;
    end	CODE_FLOAT_EMAX;
	---------------

		---------------
    procedure	CODE_FLOAT_EMIN
    is		---------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_INT( -125 );
      else
        PUSH_INT( -1021 );
      end if;
    end	CODE_FLOAT_EMIN;
	---------------

		----------------
    procedure	CODE_FLOAT_SMALL
    is		----------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_FLOAT_LITERAL( "1.1754943508222875E-38" );
      else
        PUSH_FLOAT_LITERAL( "2.2250738585072014E-308" );
      end if;
    end	CODE_FLOAT_SMALL;
	----------------

		----------------
    procedure	CODE_FLOAT_LARGE
    is		----------------
    begin
      if FLOAT_BITS <= 32 then
        PUSH_FLOAT_LITERAL( "3.4028234663852886E38" );
      else
        PUSH_FLOAT_LITERAL( "1.7976931348623157E308" );
      end if;
    end	CODE_FLOAT_LARGE;
	----------------

		---------------
    function	FORMEL_FLOTTANT	return TREE
    is		---------------						--| prefixe : formel DIGITS <> d'un corps generique
      PREFIX_DEFN	: TREE	:= D( SM_DEFN, PREFIX_NAME );			--| PARTAGE (T ou T'BASE) -> sa specification
      T		: TREE;
    begin
      if  not CODI.IN_GENERIC_BODY  or else  PREFIX_DEFN.TY not in CLASS_TYPE_NAME  then
        return  TREE_VOID;
      end if;
      T := D( SM_TYPE_SPEC, PREFIX_DEFN );
      if  T /= TREE_VOID  and then  T.TY = DN_FLOAT
        and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
      then
        return  T;
      end if;
      return  TREE_VOID;
    end	FORMEL_FLOTTANT;
	---------------

		------------------
    function	EST_FLOTTANT_MODELE	return BOOLEAN
    is		------------------						--| attributs du modele traitables : prefixe flottant
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| non formel a precision connue, ou formel DIGITS <>
    begin
      if  FORMEL_FLOTTANT /= TREE_VOID  then
        return  TRUE;
      end if;
      return  T /= TREE_VOID  and then  T.TY = DN_FLOAT
	and then  not IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
	and then  D( SM_ACCURACY, T ) /= TREE_VOID;
    end	EST_FLOTTANT_MODELE;
	------------------

		---------
    function	FIXE_PLIE		return BOOLEAN
    is		---------							--| lot 47 : prefixe fixe non formel dont le frontal a plie
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| l'attribut (LARGE, MANTISSA : LRM 3.5.10)
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
	and then  not ( CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) ) )
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID;
    end	FIXE_PLIE;
	---------

		----------------
    procedure	CODE_FLOAT_MODEL	( QUOI : CHARACTER )
    is		----------------
      --| Attributs du MODELE (LRM 3.5.7, 3.5.8) d'un type flottant de precision D :
      --|   B = MANTISSA ; EMAX = 4 * B ; EPSILON = 2**(1-B) ; SMALL = 2**(-EMAX-1) ;
      --|   LARGE = 2**EMAX * (1 - 2**(-B)) = 2**(4B) - 2**(3B) ;
      --|   SAFE_EMAX (base), SAFE_SMALL = 2**(-SAFE_EMAX-1), SAFE_LARGE = 2**SAFE_EMAX - 2**(SAFE_EMAX - B de la base).
      --| QUOI : 'D' DIGITS, 'M' MANTISSA, 'E' EMAX, 'P' EPSILON, 'S' SMALL, 'L' LARGE,
      --|        'e' SAFE_EMAX, 's' SAFE_SMALL, 'l' SAFE_LARGE.
      --| Type non formel : valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2,
      --| convertis exactement par FLOAT_IO.GET (lot 7).
      --| Formel DIGITS <> : entiers lus dans l'info de l'actuel (STANDARD._FLOAT_USE_INFO, par T__u),
      --| reels construits par FEXP (2.0 ** N, N >= 0, exact pour une puissance de 2).
      F		: TREE		:= FORMEL_FLOTTANT;
      T		: TREE		:= PREFIX_TYPE_SPEC;

			-----
      function		EXPO		( E : INTEGER )	return STRING
      is			-----
      begin
        if  E < 0  then  return  "-" & IMAGE( -E );
        else  return  "+" & IMAGE( E );
        end if;
      end	EXPO;
	-----

			---------
      procedure		PUISSANCE	( E : INTEGER )						--| 2**E
      is			---------
      begin
        PUSH_FLOAT_LITERAL( "2#1.0#E" & EXPO( E ) );
      end	PUISSANCE;
	---------

			----------
      procedure		PLUS_GRAND	( NB_UNS, E : INTEGER )					--| 2**E * (1 - 2**(-NB_UNS))
      is			----------
        UNS	: STRING( 1 .. NB_UNS )	:= ( others => '1' );
      begin
        PUSH_FLOAT_LITERAL( "2#0." & UNS & "#E" & EXPO( E ) );
      end	PLUS_GRAND;
	----------

			-----
      procedure		CHAMP		( NOM : STRING )					--| formel : entier NOM de l'info de l'actuel
      is			-----
        TYPE_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, F ) ) );
      begin
        PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
        PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs, STANDARD._FLOAT_USE_INFO." & NOM );
      end	CHAMP;
	-----

			------
      procedure		OP		( MNEMO : STRING )
      is			------
      begin
        PUT_LINE( tab & MNEMO );
      end	OP;
	------

			---
      procedure		LI		( N : INTEGER )
      is			---
      begin
        PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
      end	LI;
	---

    begin
      if  F /= TREE_VOID  then
			---------------
			FORMEL_GENERIQUE:
        declare
	M	: constant STRING	:= "MANTISSA";
	BM	: constant STRING	:= "BASE_MANTISSA";
	MB	: constant BOOLEAN	:= PREFIX_HAS_BASE;
        begin
	case  QUOI  is
	when 'D' =>
	  if  MB  then  CHAMP( "BASE_DIGITS" );  else  CHAMP( "NB_DIGITS" );  end if;
	when 'M' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	when 'E' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );
	when 'P' =>										-- 1.0 / 2.0 ** (B - 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 1 );  OP( "SUB" );  OP( "FEXP" );  OP( "FDIV" );
	when 'S' =>										-- 1.0 / 2.0 ** (4 B + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'L' =>										-- 2.0 ** (4 B) - 2.0 ** (3 B)
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 3 );  OP( "MUL" );  OP( "FEXP" );  OP( "FSUB" );
	when 'e' =>
	  CHAMP( "SAFE_EMAX" );
	when 's' =>										-- 1.0 / 2.0 ** (SAFE_EMAX + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  CHAMP( "SAFE_EMAX" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'l' =>										-- 2.0 ** SE - 2.0 ** (SE - B de la base)
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  CHAMP( BM );  OP( "SUB" );
	  OP( "FEXP" );  OP( "FSUB" );
	when others =>
	  PUT_LINE( "; ANOMALIE CODE_FLOAT_MODEL : " & QUOI );
	  raise PROGRAM_ERROR;
	end case;
        end	FORMEL_GENERIQUE;
		---------------
        return;
      end if;

			--------------
			TYPE_NON_FORMEL:
      declare
        PREC	: INTEGER	:= MODELE_FLOTTANT( T, 'D' );
        B	: INTEGER	:= MODELE_FLOTTANT( T, 'B' );
        SE	: INTEGER	:= MODELE_FLOTTANT( T, 'S' );
        B_BASE	: INTEGER	:= MODELE_FLOTTANT( T, 'b' );
      begin
        case  QUOI  is
        when 'D' =>  LI( PREC );
        when 'M' =>  LI( B );
        when 'E' =>  LI( 4 * B );
        when 'P' =>  PUISSANCE( 1 - B );
        when 'S' =>  PUISSANCE( -( 4 * B ) - 1 );
        when 'L' =>  PLUS_GRAND( B, 4 * B );
        when 'e' =>  LI( SE );
        when 's' =>  PUISSANCE( -SE - 1 );
        when 'l' =>  PLUS_GRAND( B_BASE, SE );
        when others =>
	PUT_LINE( "; ANOMALIE CODE_FLOAT_MODEL : " & QUOI );
	raise PROGRAM_ERROR;
        end case;
      end	TYPE_NON_FORMEL;
		--------------
    end	CODE_FLOAT_MODEL;
	----------------

		------------
    procedure	CODE_ADDRESS
    is		------------
    begin
      if  CODI.IN_GENERIC_BODY  and then  RAW_PREFIX.TY = DN_USED_OBJECT_ID  then
				-----------------
				OBJECT_IN_GENERIC:
        declare
	PREFIX_DEFN : TREE := D( SM_DEFN, RAW_PREFIX );
        begin
	if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then
				----------------
				PARAM_IN_GENERIC:
	  declare
	    PREFIX_LVL : INTEGER := DI( CD_LEVEL, PREFIX_DEFN );
	    TYPE_SPEC  : TREE    := D( SM_OBJ_TYPE, PREFIX_DEFN );
	    TYPE_NAME  : TREE    := D( XD_SOURCE_NAME, TYPE_SPEC );
	    TYPE_STR   : constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	  begin

	    if  IS_GENERIC_FORMAL_TYPE( TYPE_NAME )  then

	      if  PREFIX_DEFN.TY = DN_IN_ID  then
	        PUT_LINE( tab & "LVA" & tab & IMAGE( PREFIX_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	        PUT_LINE( tab & "LA" & tab & ", -" & TYPE_STR & "__inadr_ofs" );				-- Conversion pout IN

	      elsif  PREFIX_DEFN.TY  in  CLASS_PARAM_IO_O  then
	        PUT_LINE( tab & "LVA" & tab & IMAGE( PREFIX_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	        PUT_LINE( tab & "LA" & tab & ", -" & TYPE_STR & "__outadr_ofs" );				-- Conversion pour OUT ou IN_OUT

	      else
	        CODE_OBJECT_ADDRESS( RAW_PREFIX );
	        return;

	      end if;

	      PUT_LINE( tab & "CALLI" );
	      return;
	    end if;
	  end		PARAM_IN_GENERIC;
			----------------
	end if;
        end	OBJECT_IN_GENERIC;
		-----------------
      end if;

      -- Cas général : ne pas utiliser PREFIX_NAME ici.
      -- Pour C3.Y'ADDRESS, RAW_PREFIX est encore le DN_SELECTED complet.
      CODE_OBJECT_ADDRESS( RAW_PREFIX );

    end	CODE_ADDRESS;
	------------


		----------------
    procedure	CODE_CONSTRAINED
    is		----------------
      PREFIX_DEFN		: TREE	:= TREE_VOID;
      TYPE_SPEC		: TREE	:= TREE_VOID;
    begin
      if  RAW_PREFIX.TY = DN_ALL  then							--| lot 33 (LRM 3.7.4, 4.8) : objet designe,
	PUT_LINE( tab & "LI" & tab & "1" );							--| toujours contraint
	return;
      elsif  RAW_PREFIX.TY = DN_INDEXED  then						--| lot 33 : composant de tableau
	TYPE_SPEC := FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) );
	if  TYPE_SPEC.TY = DN_RECORD  and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC )  then
	  if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then				--| __MUTABLE de l'objet composant
	    CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	    PUT( tab & "LD" & tab & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	    PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	    PUT_LINE( tab & "LI" & tab & "1" );
	    PUT_LINE( tab & "OUX" );
	  else
	    PUT_LINE( tab & "LI" & tab & "0" );
	  end if;
	else
	  PUT_LINE( tab & "LI" & tab & "1" );
	end if;
	return;
      end if;
      PREFIX_DEFN := D( SM_DEFN, PREFIX_NAME );
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );

      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        TROU( "CODE_CONSTRAINED prefixe non traite", PREFIX_DEFN );						--| vague 2 (cat. D) : LI 0 mentait, conserve
        PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        return;
      end if;

      if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then
	declare
	  TYPE_NAME	: TREE := D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_STR	: constant STRING := PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  -- Convention provisoire :
	  -- un type formel est considere contraint ssi sa taille n'est pas -1.
	  -- Cela couvre correctement le cas vise pour DIRECT_IO : type private contraint.
	  PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	  PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );
	  PUT_LINE( tab & "LI" & tab & "-1" );
	  PUT_LINE( tab & "CNE" );
	end;

      else
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

        case TYPE_SPEC.TY is
        when DN_ARRAY =>
	  PUT_LINE( tab & "LI" & tab & "0" );

        when DN_CONSTRAINED_RECORD =>							-- pilier 3.7 : objet contraint
	  PUT_LINE( tab & "LI" & tab & "1" );

        when DN_RECORD =>
		-- RM83 3.7.4 : X'CONSTRAINED, decidable statiquement par objet.
		-- Variable NON contrainte d'un type a defauts (mutable) -> FALSE ;
		-- constante -> TRUE ; type sans discriminants -> TRUE (une variable
		-- non contrainte d'un type a discriminants SANS defauts est illegale).
		-- Formels : la valeur exacte suit l'ACTUEL.  Sans defauts, tout
		-- actuel est necessairement contraint -> TRUE exact.  Avec defauts,
		-- approximation statique FALSE, commentee dans le FINC (precedent
		-- des conventions provisoires d'attributs ; exige par les A-tests
		-- ACVC -- A62006D applique l'attribut dans un corps jamais appele).
	  declare
	    HAS_DEFAULTS	: BOOLEAN := FALSE;
	    IS_FORMAL	: BOOLEAN := PREFIX_DEFN.TY = DN_IN_ID
					or PREFIX_DEFN.TY = DN_IN_OUT_ID
					or PREFIX_DEFN.TY = DN_OUT_ID;
	    DSCRMT_DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) );
	    DSCRMT_DECL	: TREE;
	  begin
	    while  not IS_EMPTY( DSCRMT_DECL_S )  loop
	      POP( DSCRMT_DECL_S, DSCRMT_DECL );

	      declare
	        DISCR_ID_S  : SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
	        DISCR_ID	: TREE;
	      begin
	        while  not IS_EMPTY( DISCR_ID_S )  loop
		POP( DISCR_ID_S, DISCR_ID );

		if  D( SM_INIT_EXP, DISCR_ID ) /= TREE_VOID
		  and then  D( SM_INIT_EXP, DISCR_ID ) /= TREE_NIL
		then
		  HAS_DEFAULTS := TRUE;
		end if;
	        end loop;
	      end;
	    end loop;

	    if  not HAS_DEFAULTS  or else  PREFIX_DEFN.TY = DN_IN_ID  then		-- formel in = constante (3.7.4)
	      PUT_LINE( tab & "LI" & tab & "1" );					-- exact, formel compris
	    elsif  IS_FORMAL  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	      -- option B, etape 3 : l'objet porte __MUTABLE -> valeur EXACTE de l'actuel
	      CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	      PUT( tab & "LD" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );							-- contraint = non mutable
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	      --| lot 32 : composant MUTABLE d'un record -- __MUTABLE de l'objet composant
	      --| (approximation : le composant d'une CONSTANTE devrait rendre TRUE)
	      CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	      PUT( tab & "LD" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	      PUT_LINE( tab & "LI" & tab & "0" );						--| lot 32 : composant non contraint, defauts
	    elsif  IS_FORMAL  and then  not CODI.IN_GENERIC_BODY
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
	    then
	      --| lot 51 (LRM 3.7.4, 6.2) : valeur EXACTE de l'actuel, lue dans le patron
	      --| du doublet recu : _CONTR (deplacement 4, apres SIZ__)
	      PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, PREFIX_DEFN ) ) & ", -"
		      & PRINT_NAME( D( LX_SYMREP, PREFIX_DEFN ) ) & "_ofs" );			-- @doublet de l'actuel
	      PUT_LINE( tab & "LA  ,  8" );							-- @patron
	      PUT_LINE( tab & "LD  ,  4" );							-- _CONTR
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CNE" );
	    elsif  IS_FORMAL  then
	      PUT_LINE( "; ATTRIBUTE CONSTRAINED formel mutable : approximation statique FALSE"
			& " (valeur exacte = celle de l'actuel)" );
	      PUT_LINE( tab & "LI" & tab & "0" );
	    elsif  PREFIX_DEFN.TY = DN_VARIABLE_ID  then
	      PUT_LINE( tab & "LI" & tab & "0" );					-- variable mutable non contrainte
	    else
	      PUT_LINE( tab & "LI" & tab & "1" );					-- constante
	    end if;
	  end;

        when DN_CONSTRAINED_ARRAY
	   | DN_INTEGER
	   | DN_FLOAT
	   | DN_ENUMERATION
	   | DN_ACCESS | DN_CONSTRAINED_ACCESS =>
	  PUT_LINE( tab & "LI" & tab & "1" );

        when others =>
	  TROU( "'CONSTRAINED type non traite", TYPE_SPEC );			--| vague 2 (cat. D) : LI 0 mentait, conserve
	  PUT_LINE( tab & "LI" & tab & "0" );					--| apres TROU pour l'equilibre en RECENSEMENT
        end case;
      end if;

    end	CODE_CONSTRAINED;
	----------------


		------------------------------
    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN )
    is		------------------------------
      SUBTYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID ) );
      TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );

    begin
      PUT( tab & OPER_LOAD_STR( TYPE_SPEC ) & tab & IMAGE( TYPE_LVL ) & ", " );

      if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, SUBTYPE_ID ).TY = DN_PACKAGE_ID  then
        REGIONS_PATH( SUBTYPE_ID );
      end if;

      PUT( SUBTYPE_STR & "." );

      if  IS_LAST  then
        PUT_LINE( "LST" );
      else
        PUT_LINE( "FST" );
      end if;

    end	CODE_SCALAR_SUBTYPE_FIRST_LAST;
	------------------------------

		---------------
    procedure	CODE_FIRST_LAST	( IS_LAST :BOOLEAN )
    is		---------------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      PREFIX_LVL		: INTEGER;

    begin
      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then					--| Q1b : borne lue dans l'en-tete
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
	DIM	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  DIM := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( tab & "DROP" );								-- @donnees inutile
	if  IS_LAST  then
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( DIM ) );
	else
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( DIM ) );
	end if;
        end;
        return;
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : borne lue dans le descripteur
        declare										--| de l'objet ; lot 55 : dimension K
	CID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
	K	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  K := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	if  IS_LAST  then
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( K, CODI.DESC_DIMS( CID ) ) ) );
	else
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( K, CODI.DESC_DIMS( CID ) ) ) );
	end if;
        end;
        return;
      end if;

      if  PREFIX_NAME.TY = DN_USED_OBJECT_ID  then

        if  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	declare
	  PARENT_TYPE_SPEC	: TREE	:= D( SM_TYPE_SPEC, D( XD_REGION, PREFIX_DEFN ) );
	begin
	  PREFIX_LVL := DI( CD_LEVEL, PARENT_TYPE_SPEC );
	end;
        else
	PREFIX_LVL := DI( CD_LEVEL, PREFIX_DEFN );
        end if;

        declare
	PREFIX_TYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
        begin
	while  PREFIX_TYPE.TY = DN_PRIVATE  or else  PREFIX_TYPE.TY = DN_L_PRIVATE  loop
	  PREFIX_TYPE := D( SM_TYPE_SPEC, PREFIX_TYPE );
	end loop;

          if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
	    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
	      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	    end loop;

	    if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	      DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	    end if;

	    if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY or else DESIG_TYPE.TY = DN_ARRAY  then
	      declare
	        TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
	        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	        TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, DESIG_TYPE );
	        DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
	        NUM_DIM	: INTEGER		:= 1;
	      begin
	        if  DIM_EXP /= TREE_VOID  then
		NUM_DIM := DI( SM_VALUE, DIM_EXP );
	        end if;

	        PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );
	        REGIONS_PATH( TYPE_NAME );
	        PUT( TYPE_STR );

	        if  IS_LAST  then
		PUT( "._LST_" );
	        else
		PUT( "._FST_" );
	        end if;

	        PUT_LINE( IMAGE( NUM_DIM ) );
	        return;
	      end;
	    end if;
	  end;
	end if;
        end;

        if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME							--| formel : voie du doublet ci-dessous (c64109d)
        and then  ( ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )				-- UNE VARIABLE TABLEAU
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID ) )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
        then
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );
	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_TYPE );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;

	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;

	  PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	  REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	  PUT( CHN_PREFIX & "__u" & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );
	  PUT( TYPE_STR );
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );

	end;

        elsif  ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY
	       or  D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )
	and  PREFIX_DEFN.TY in CLASS_PARAM_NAME
        then
	-- Parametre array : acces useinfo via le doublet
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );
	  TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, PREFIX_TYPE	) ) );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;
	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " & TYPE_STR );
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );
	end;

        end if;

      elsif  PREFIX_NAME.TY = DN_USED_NAME_ID  then							-- UN NOM DE TYPE
        if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then

	if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then

				------------------
				GENERIC_FIRST_LAST:
	  declare
	    CHN_LID	:constant STRING
			 := tab & "LID , -" & CHN_PREFIX & "__u_ofs, STANDARD._ENUM_USE_INFO";

	  begin
	    PUT_LINE( tab & "LA " & IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    if  IS_LAST  then
	      PUT_LINE( CHN_LID & ".LST" );
	    else
	      PUT_LINE( CHN_LID & ".FST" );
	    end if;

	  end	GENERIC_FIRST_LAST;
		------------------
	else
				-----------------
				NORMAL_FIRST_LAST:
	  declare
	    TYPE_SPEC	: TREE	:= PREFIX_TYPE_SPEC;
	  begin

	    if  TYPE_SPEC.TY = DN_FLOAT  then
	      declare
	        TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	        TYPE_STR	: constant STRING	:= TYPE_INFO_STR( TYPE_SPEC );
	        TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );
	      begin
	        PUT( tab & "LQ" & tab & IMAGE( TYPE_LVL ) & ", " );

	        if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, TYPE_NAME ).TY = DN_PACKAGE_ID
	        then
		REGIONS_PATH( TYPE_NAME );
	        end if;

	        PUT( TYPE_STR & "." );
	        if  IS_LAST  then
		PUT_LINE( "LST" );
	        else
		PUT_LINE( "FST" );
	        end if;
	      end;

	    elsif PREFIX_DEFN.TY = DN_SUBTYPE_ID  and then  not PREFIX_HAS_BASE  and then		--| S'BASE'FIRST : bornes de la BASE (ci-dessous)
		( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
		  or else  TYPE_SPEC.TY = DN_FIXED )  then
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> TYPE_SPEC, IS_LAST=> IS_LAST );

	    else
	      declare
	        PREFIX_TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
	        TYPE_RANGE  : TREE;
	        DIM		: INTEGER	:= 1;
	      begin
	        if  PREFIX_HAS_BASE  then							--| T'BASE'FIRST : la base (PREFIX_TYPE_SPEC),
		PREFIX_TS := TYPE_SPEC;							--| pas le sous-type nomme (c34001c, c34002c)
	        end if;
	        -- Marque de sous-type de tableau CONTRAINT (VEC5'FIRST/'LAST) :
	        -- le DN_CONSTRAINED_ARRAY ne porte pas SM_RANGE.  Les bornes sont
	        -- dans les sous-types d'indice (SM_INDEX_SUBTYPE_S), qui portent
	        -- chacun SM_RANGE (meme idiome que CODE_RANGE_ATTRIBUTE_BOUND, D9,
	        -- et que les sites 3872/4078).  Dimension voulue = AS_EXP de
	        -- l'attribut (defaut 1).
	        if  PREFIX_TS.TY = DN_CONSTRAINED_ARRAY  then
		declare
		  DIM_EXP : TREE		:= D( AS_EXP, ATTRIBUTE );
		  NUM_DIM : INTEGER		:= 1;
		  IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, PREFIX_TS ) );
		  IDX_TYPE	: TREE;
		begin
		  if  DIM_EXP /= TREE_VOID  then
		    NUM_DIM := DI( SM_VALUE, DIM_EXP );
		  end if;
		  for K in 1 .. NUM_DIM  loop			-- avancer jusqu'a la dimension
		    POP( IDX_S, IDX_TYPE );
		  end loop;
		  DIM := NUM_DIM;
		  TYPE_RANGE := D( SM_RANGE, IDX_TYPE );
		end;
	        else
		TYPE_RANGE := D( SM_RANGE, PREFIX_TS ); -- scalaires : comportement d'origine
	        end if;

	        declare
		BORNE	: TREE	:= D( AS_EXP1, TYPE_RANGE );
		SV	: TREE;
	        begin
		if  IS_LAST  then
		  BORNE := D( AS_EXP2, TYPE_RANGE );
		end if;
		SV := D( SM_VALUE, BORNE );
		if  ( SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL )
		  or else  ( SV.PT /= HI  and then  SV.TY = DN_NUM_VAL )
		then
		  PUT_LINE( tab & "LI" & tab & PRINT_NUM( SV ) );					-- borne statique

		elsif  PREFIX_TS.TY = DN_CONSTRAINED_ARRAY  then					--| type tableau DERIVE a contrainte dynamique
		  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, PREFIX_TS ) ) & ", " );		--| (TYPE T IS NEW P (F (5) .. 7)) : borne
		  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TS ) );					--| elaboree dans le patron, _T._FST_n
		  if  IS_LAST  then								--| (c34005c)
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._LST_" & IMAGE( DIM ) );
		  else
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._FST_" & IMAGE( DIM ) );
		  end if;

		elsif  PREFIX_TS.TY = DN_INTEGER  or else  PREFIX_TS.TY = DN_ENUMERATION		--| entier ou enumere DERIVE a contrainte dynamique
		  or else  PREFIX_TS.TY = DN_FIXED  or else  PREFIX_TS.TY = DN_FLOAT  then		--| lot 61 : fixe ou flottant derive (borne reelle)
		  CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> PREFIX_TS,	--| (TYPE I IS NEW INTEGER RANGE F (2) .. 9) :
						  IS_LAST=> IS_LAST );				--| patron _I.FST / _I.LST

		else										--| (enumere : _T.FST est une VAR depuis
		  TROU( "CODE_FIRST_LAST borne non statique d'un type derive", PREFIX_TS );		--| le lot 18, base dans _T__base)
		end if;
	        end;
	      end;
	    end if;

	  end		NORMAL_FIRST_LAST;
			-----------------
	end if;
        end if;
      end if;

    end	CODE_FIRST_LAST;
	---------------

		----------
    procedure	CODE_IMAGE
    is		----------
    begin

      -- Appel de la primitive Ada cachée de STANDARD.
      declare
        TS	: TREE	:= PREFIX_TYPE_SPEC;
      begin
      -- Depouiller les vues privees et remonter au type de BASE :
      -- 'IMAGE est un attribut du type de base (LRM 3.5.5).
        while  TS /= TREE_VOID
	and then  ( TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE )  loop
	TS := D( SM_TYPE_SPEC, TS );
        end loop;
        while  TS /= TREE_VOID
	and then  D( SM_BASE_TYPE, TS ) /= TREE_VOID
	and then  D( SM_BASE_TYPE, TS ) /= TS  loop
	TS := D( SM_BASE_TYPE, TS );
        end loop;

        if      TS /= TREE_VOID								--| lot 61 : CHARACTER aussi ('A' entre
	and then  TS.TY = DN_ENUMERATION						--| apostrophes, NUL... : table sans '_')
	and then  D( XD_SOURCE_NAME, TS ) /= TREE_VOID
        then
        -- ENUMERE : primitive Ada cachee ENUM_IMAGE( REP, IMAGES ).
        -- REP est deja empile par l'appelant (convention fonction-tableau :
        -- descripteur resultat, puis parametres en ordre source) ; on
        -- empile IMAGES = use__info+16 du type de base, le doublet
        -- contractuel pose par END_BLOC_DEF (pieges n 29 et 87) --
        -- directement un doublet STRING, zero copie.
	declare
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TS );
	  TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( TS );			-- _T__base pour une derivee contrainte
	begin
	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "LI" & tab & "16" );
	  PUT_LINE( tab & "ADD" );
	  PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_IMAGE_L5" );					-- ATTENTION a ceci : changer avec STANDARD
	end;

        else
        -- ENTIERS : comportement d'origine.  CHARACTER'IMAGE (guillemets,
        -- LRM 3.5.5) et prefixes non resolus : retombee BRUYANTE sur
        -- l'image de la position, comme avant (piege n 53).
	if  TS = TREE_VOID  or else  TS.TY /= DN_INTEGER  then
	  PUT_LINE( "; CODE_IMAGE : prefixe non entier -- retombee image de position" );
	end if;
	PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_IMAGE_L4" );					-- ATTENTION a ceci : changer avec STANDARD
        end if;
      end;

    end	CODE_IMAGE;
	----------

		-----------
    procedure	CODE_LENGTH
    is		-----------

      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );					-- toujours present
      PREFIX_TYPE		: TREE		:= TREE_VOID;						-- differe : marque de type -> pas de SM_EXP_TYPE

    begin
      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then					--| Q1b : LST - FST + 1 de l'en-tete
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
	DIM	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  DIM := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( tab & "DROP" );
	CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( DIM ) );
	CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( DIM ) );
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );
        end;
        return;
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : LST - FST + 1 du descripteur
        declare
	DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
	LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	CID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );		--| lot 55 : dimension K
	K	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  K := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( "VAR " & DESC & ", Q" );
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_LST( K, CODI.DESC_DIMS( CID ) ) ) );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST( K, CODI.DESC_DIMS( CID ) ) ) );
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );
        end;
        return;
      end if;
      -- 'LENGTH d'une MARQUE de sous-type de tableau CONTRAINT (VEC5'LENGTH).
      -- Le prefixe designe un type, pas un objet : il ne porte pas SM_EXP_TYPE,
      -- et la longueur est STATIQUE.  On la calcule ici (LST - FST + 1, borne a 0
      -- par CLAMP0) depuis les sous-types d'indice, meme idiome que C-U1
      -- (CODE_FIRST_LAST) et CODE_RANGE_ATTRIBUTE_BOUND.  Sortie anticipee AVANT
      -- toute lecture de SM_EXP_TYPE.
      if  PREFIX_DEFN.TY = DN_SUBTYPE_ID  or else  PREFIX_DEFN.TY = DN_TYPE_ID  then
        declare
	TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
        begin
	if  TS.TY = DN_CONSTRAINED_ARRAY  then
	  declare
	    DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
	    NUM_DIM	: INTEGER		:= 1;
	    IDX_S : SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TS ) );
	    IDX_TYPE	: TREE;
	    RNG	: TREE;
	    LO, HI_B	: INTEGER;
	    LEN	: INTEGER;

	    function	VALEUR_ENTIERE	( E :TREE )	return BOOLEAN		--| lot 59 : SM_VALUE entier pose (statique)
	    is
	      VAL	: TREE	:= D( SM_VALUE, E );
	    begin
	      return  VAL /= TREE_VOID
		and then  ( ( VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL )  or else  VAL.TY = DN_NUM_VAL );
	    end	VALEUR_ENTIERE;

	  begin
	    if  DIM_EXP /= TREE_VOID  then
	      NUM_DIM := DI( SM_VALUE, DIM_EXP );
	    end if;
	    for K in 1 .. NUM_DIM  loop
	      POP( IDX_S, IDX_TYPE );
	    end loop;
	    RNG	:= D( SM_RANGE, IDX_TYPE );
	    if  RNG.TY /= DN_RANGE
	      or else  not VALEUR_ENTIERE( D( AS_EXP1, RNG ) )
	      or else  not VALEUR_ENTIERE( D( AS_EXP2, RNG ) )
	    then								--| lot 59 : sous-type d'indice DYNAMIQUE
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );		--| (SNI : -N .. N, c34005a, c36204a) :
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );		--| longueur calculee par la regle C2
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	      return;
	    end if;
	    LO	:= DI( SM_VALUE, D( AS_EXP1, RNG ) );
	    HI_B  := DI( SM_VALUE, D( AS_EXP2, RNG ) );
	    LEN	:= HI_B - LO + 1;
	    if  LEN < 0  then  LEN := 0;  end if;			-- intervalle nul
	    PUT_LINE( tab & "LI" & tab & IMAGE( LEN ) );
	    return;
	  end;
	end if;
        end;
      end if;

      PREFIX_TYPE := D( SM_EXP_TYPE, PREFIX_NAME );				-- prefixe = objet : chemin d'origine


		-- Cas Ada 83 : attribut LENGTH sur une valeur access-to-array.
		-- A1'LENGTH est implicitement A1.all'LENGTH.
		-- A1 est scalaire access : pas de A1__u.
      declare
        PTYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
      begin
        while  PTYPE.TY = DN_PRIVATE or else PTYPE.TY = DN_L_PRIVATE  loop
	PTYPE := D( SM_TYPE_SPEC, PTYPE );
        end loop;

        if  CODI.EST_ACCES( PTYPE )  then
	declare
	  DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PTYPE );
	begin
	  while  DESIG_TYPE.TY = DN_PRIVATE or else DESIG_TYPE.TY = DN_L_PRIVATE  loop
	    DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	  end loop;

	  if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	    DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	  end if;

	  if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY  or else  DESIG_TYPE.TY = DN_ARRAY  then
	    declare
	      TYPE_NAME : TREE := D( XD_SOURCE_NAME, DESIG_TYPE );
	      TYPE_STR  : constant STRING := TYPE_INFO_STR( DESIG_TYPE );
	      TYPE_LVL  : INTEGER := DI( CD_LEVEL, DESIG_TYPE );
	      DIM_EXP   : TREE := D( AS_EXP, ATTRIBUTE );
	      NUM_DIM   : INTEGER := 1;
	    begin
	      if  DIM_EXP /= TREE_VOID  then
	        NUM_DIM := DI( SM_VALUE, DIM_EXP );
	      end if;

	      PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );
	      REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TYPE_STR & "._LST_" & IMAGE( NUM_DIM ) );

	      PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );
	      REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TYPE_STR & "._FST_" & IMAGE( NUM_DIM ) );

	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );
	      return;
	    end;
	  end if;
	end;
        end if;
      end;

      if  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
        PREFIX_DEFN := D( SM_OBJ_TYPE, PREFIX_DEFN );
      end if;

      declare
        ARRAY_LVL		: INTEGER		:= DI( CD_LEVEL, PREFIX_DEFN );
        DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
        NUM_DIM		: INTEGER		:= 1;
        NB_DIM		: INTEGER		:= 0;						--| lot 60 : deplacements NUMERIQUES dans
        IDX_S		: SEQ_TYPE;							--| l'info (disposition d'un patron,
        IDX		: TREE;								--| DESC_FST / DESC_LST) : un objet de
     begin										--| sous-type ANONYME n'a pas de _<nom>
        if  DIM_EXP /= TREE_VOID  then							--| portant FST_k / LST_k (symbole
	NUM_DIM := DI( SM_VALUE, DIM_EXP );						--| introuvable _T.LST_1)
        end if;
        IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( PREFIX_TYPE ) ) ) ) );
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	NB_DIM := NB_DIM + 1;
        end loop;

        if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then							-- On a juste l'adresse de la VAR disp

	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NB_DIM ) ) );		-- Offset LST_n
	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NB_DIM ) ) );		-- Offset FST_n
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );

        else
	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT( CHN_PREFIX & "__u" & "," );
	PUT_LINE( INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NB_DIM ) ) );

	PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	PUT(  CHN_PREFIX & "__u" & "," );
	PUT_LINE( INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NB_DIM ) ) );

	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );
        end if;
      end;

    end	CODE_LENGTH;
	-----------


		---------
    procedure	CODE_SIZE
    is		---------
      PREFIX_DEFN		: TREE	:= D( SM_DEFN, PREFIX_NAME );
      TYPE_SPEC		: TREE;
    begin
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );

      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        TROU( "'SIZE prefixe non traite", PREFIX_DEFN );							--| vague 5 : TYPE_SPEC resterait indefini
      end if;

      if  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  and then  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
			--| Lot 59 (LRM 13.7.2) : T'SIZE d'un type tableau NON contraint, ou T'BASE'SIZE
			--| d'un type tableau : nombre de bits du plus grand objet possible -- produit
			--| des longueurs des sous-types d'indice, s'ils sont statiques, par la taille
			--| d'un composant (c34005a : T'BASE'SIZE >= (LAST - FIRST + 1) * COMPONENT'SIZE ;
			--| rendait la taille de T, ou -1 pour la base).  Indices non statiques, ou
			--| produit trop grand : chemin historique ci-dessous.
        declare
	ARR	: TREE	:= FULL_TYPE_VIEW( TYPE_SPEC );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	BITS	: INTEGER	:= 0;
	LONG	: INTEGER;
	STATIQUE	: BOOLEAN	:= TRUE;

	function  ENTIER	( E :TREE )	return BOOLEAN	is
	  VAL	: TREE	:= D( SM_VALUE, E );
	begin
	  return  VAL /= TREE_VOID  and then  VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL;
	end	ENTIER;

        begin
	if  PREFIX_HAS_BASE  and then  ARR.TY = DN_CONSTRAINED_ARRAY  then
	  ARR := FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) );
	end if;
	if  ARR.TY = DN_ARRAY  then
	  BITS := COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) );
	  IDX_S := LIST( D( SM_INDEX_S, ARR ) );
	  while  STATIQUE  and then  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    if  IDX.TY = DN_INDEX  then
	      RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	    else
	      RNG := D( SM_RANGE, IDX );
	    end if;
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE
	      or else  not ENTIER( D( AS_EXP1, RNG ) )  or else  not ENTIER( D( AS_EXP2, RNG ) )
	    then
	      STATIQUE := FALSE;
	    else
	      LONG := DI( SM_VALUE, D( AS_EXP2, RNG ) ) - DI( SM_VALUE, D( AS_EXP1, RNG ) ) + 1;
	      if  LONG < 0  then  LONG := 0;  end if;
	      if  LONG > 0  and then  BITS > ( 2 ** 30 ) / LONG  then
	        STATIQUE := FALSE;
	      else
	        BITS := BITS * LONG;
	      end if;
	    end if;
	  end loop;
	  if  STATIQUE  then
	    PUT_LINE( tab & "LI" & tab & IMAGE( BITS ) );
	    return;
	  end if;
	end if;
        end;
      end if;
			---------
			TYPE_SIZE:
      declare
        TYPE_NAME		: TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
        if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then							-- TYPE FORMEL GENERIQUE
	PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );

        else
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
	PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )		--| SUBTYPE C IS LP (prive) n'a pas de
		& ".use__info" );								--| patron _C (c34006g, c34005s)
        end if;

      end		TYPE_SIZE;
		---------

    end	CODE_SIZE;
	---------


		----------
    procedure	CODE_SMALL
    is		----------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, PREFIX_DEFN );

    begin
      if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TYPE_SPEC ) )  then		-- Passer par le use__info
        declare
	TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	TYPE_STR		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        begin
	PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER " );			-- Charge l'entier NUMER
	PUT_LINE( tab & "CVTIF" );

	PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );			-- Charge l'entier DENOM
	PUT_LINE( tab & "CVTIF" );
	PUT_LINE( tab & "FDIV" );									-- / DENOM
        end;

      else
        declare
	BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
	BASE_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_TYPE );
	BASE_SPEC		: TREE		:= D( SM_TYPE_SPEC, BASE_TYPE_NAME );
	SMALL_VAL		: TREE		:= D( CD_IMPL_SMALL, BASE_SPEC );

	NUM_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
	DEN_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	REAL_SMALL	: LONG_FLOAT	:= LONG_FLOAT( NUM_PART ) / LONG_FLOAT( DEN_PART );
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
	PUT( tab & "LIF" & tab ); LF_IO.PUT( REAL_SMALL ); NEW_LINE;
        end;
      end if;

    end	CODE_SMALL;
	----------


		----------
    procedure	CODE_VALUE
    is		----------
    -- 'VALUE des ENTIERS : appel de la primitive cachee
    -- STANDARD.INTEGER_VALUE (reciproque de CODE_IMAGE ; une seule
    -- primitive 64 bits pour INTEGER et LONG_INTEGER, INTG_SIZE = 8).
    -- A l'entree, l'appelant (forme appel) a DEJA empile @doublet de
    -- la chaine ; le lieu resultat doit passer DESSOUS (convention
    -- fonction scalaire) : detour par un temporaire, codi n'a pas
    -- d'echange de sommet et n'en gagnera pas (machine a pile, pas
    -- le runtime).
      ARG_TMP	:constant STRING	:= "VALARG_" & NEW_LABEL;
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      TS	: TREE		:= PREFIX_TYPE_SPEC;
    begin
      -- Meme depouillement que CODE_IMAGE : vues privees puis type de
      -- base ('VALUE est un attribut du type de base, LRM 3.5.5).
      while  TS /= TREE_VOID
      and then  ( TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE )  loop
        TS := D( SM_TYPE_SPEC, TS );
      end loop;
      while  TS /= TREE_VOID
      and then  D( SM_BASE_TYPE, TS ) /= TREE_VOID
      and then  D( SM_BASE_TYPE, TS ) /= TS  loop
        TS := D( SM_BASE_TYPE, TS );
      end loop;

      if  TS /= TREE_VOID  and then  TS.TY = DN_INTEGER  then
        PUT_LINE( "VAR" & tab & ARG_TMP & ", Q" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ARG_TMP );			-- depiler @doublet chaine
        PUT( tab & "LI" & tab & '0' );
        if  CODI.DEBUG  then  PUT( tab50 & "; lieu resultat sur pile" );  end if;
        NEW_LINE;
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- re-empiler @doublet
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_VALUE_L6" );		-- ATTENTION a ceci : changer synchro avec STANDARD

      elsif  TS /= TREE_VOID  and then  TS.TY = DN_ENUMERATION
        and then  D( XD_SOURCE_NAME, TS ) /= TREE_VOID
      then
			--| Lot 61 : ENUMERE (CHARACTER et BOOLEAN compris) : primitive cachee
			--| ENUM_VALUE( IMAGES, S ) -- la table de CODE_IMAGE parcourue en sens
			--| inverse ; parametres empiles en ordre inverse (S, puis IMAGES).
        PUT_LINE( "VAR" & tab & ARG_TMP & ", Q" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ARG_TMP );			-- depiler @doublet chaine
        PUT_LINE( tab & "LI" & tab & '0' );						-- lieu resultat
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- S
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );			-- IMAGES = use__info + 16
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TS ) );
        PUT_LINE( TYPE_INFO_STR( TS ) & ".use__info" );
        PUT_LINE( tab & "LI" & tab & "16" );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_VALUE_L9" );		-- ATTENTION a ceci : changer synchro avec STANDARD

      else
        TROU( "CODE_ATTRIBUTE 'VALUE prefixe non discret" );			-- reels : 'VALUE n'existe pas (LRM 3.5.5)
      end if;

    end	CODE_VALUE;
	----------


		--------------
    function	BORNE_STATIQUE	( E :TREE )	return BOOLEAN			--| lot 61 : SM_VALUE entier (petit) pose
    is		--------------
      V	: TREE	:= D( SM_VALUE, E );
    begin
      return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
    end	BORNE_STATIQUE;
	--------------

		---------------
    function	LARGEUR_ENTIERE	( RNG :TREE )	return INTEGER			--| lot 61 : 'WIDTH d'un intervalle entier
    is		---------------							--| statique (image : signe ou blanc)
      LO	: INTEGER	:= DI( SM_VALUE, D( AS_EXP1, RNG ) );
      HI	: INTEGER	:= DI( SM_VALUE, D( AS_EXP2, RNG ) );
      W1	: INTEGER	:= INTEGER'IMAGE( LO )'LENGTH;
      W2	: INTEGER	:= INTEGER'IMAGE( HI )'LENGTH;
    begin
      if  LO > HI  then
        return  0;
      elsif  W1 > W2  then
        return  W1;
      end if;
      return  W2;
    end	LARGEUR_ENTIERE;
	---------------

		----------
    procedure	CODE_WIDTH
    is		----------
      PREFIX_DEFN	: TREE := D( SM_DEFN, PREFIX_NAME );
      TYPE_SPEC	: TREE := TREE_VOID;
      BITS	: INTEGER := 0;
    begin
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );

      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        TROU( "'WIDTH prefixe non traite", PREFIX_DEFN );							--| vague 2 (cat. D) : LI 0 mentait, conserve
        PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        return;
      end if;

      if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
        TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
      end if;

      if  PREFIX_HAS_BASE  and then  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )		--| lot 61 : T'BASE'WIDTH porte sur le
        and then  D( SM_BASE_TYPE, TYPE_SPEC ) /= TREE_VOID				--| type de base (c34001d)
      then
        TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );
      end if;

      if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then
	declare
	  TYPE_NAME	: TREE := D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_STR	: constant STRING := PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  if  CODI.DEBUG  then  PUT_LINE( "; WIDTH POUR FORMAL TYPE" );  end if;
	  PUT_LINE( tab & "LI" & tab & '0' );								-- lieu resultat sur pile
	  PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	  PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );						-- Charge le SIZ en bits
	  PUT_LINE( tab & "CALL" & tab & "STANDARD. ,WIDTH_L3" );						-- Calculer le nombre de chiffres plus signe
	end;

      else
        case TYPE_SPEC.TY is
        when DN_INTEGER =>
	declare
	  RNG	: TREE	:= D( SM_RANGE, TYPE_SPEC );
			----------------------
	  function	SIGNED_WIDTH_FROM_SIZE	( BITS : INTEGER ) return INTEGER
	  is		----------------------
	  begin
	    case BITS is
	    when 8  => return 4;   -- -128 .. 127
	    when 16 => return 6;   -- -32768 .. 32767
	    when 32 => return 11;  -- -2147483648 .. 2147483647
	    when 64 => return 20;  -- -9223372036854775808 .. 9223372036854775807
	    when others =>
	      if	  BITS <= 8   then return 4;
	      elsif BITS <= 16  then return 6;
	      elsif BITS <= 32  then return 11;
	      elsif BITS <= 64  then return 21;
	      else	         return 40;								-- 128 bits
	      end if;
	    end case;

	  end	SIGNED_WIDTH_FROM_SIZE;
		----------------------

	begin
	  if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
	    and then  BORNE_STATIQUE( D( AS_EXP1, RNG ) )  and then  BORNE_STATIQUE( D( AS_EXP2, RNG ) )
	  then									--| lot 61 (LRM 3.5.5) : plus longue image des
	    PUT_LINE( tab & "LI" & tab						--| valeurs du SOUS-TYPE (1 .. 10 -> 3),
		    & INTEGER'IMAGE( LARGEUR_ENTIERE( RNG ) ) );			--| 0 pour un intervalle nul
	  else
	    BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );				-- bornes dynamiques : approximation par
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( SIGNED_WIDTH_FROM_SIZE( BITS ) ) );	-- la taille (comportement d'origine)
	  end if;
	end;

        when DN_ENUMERATION =>							--| lot 61 (LRM 3.5.5) : plus longue image
	declare									--| des litteraux du sous-type (positions
	  BASE	: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );		--| FST .. LST) ; caractere : 'A' (3) ;
	  LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, BASE ) );		--| non graphique de STANDARD : _nul -> NUL
	  LIT	: TREE;
	  RNG	: TREE		:= D( SM_RANGE, TYPE_SPEC );
	  LO	: INTEGER		:= INTEGER'FIRST;
	  HI	: INTEGER		:= INTEGER'LAST;
	  W	: INTEGER		:= 0;
	begin
	  if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE  then
	    if  not BORNE_STATIQUE( D( AS_EXP1, RNG ) )  or else  not BORNE_STATIQUE( D( AS_EXP2, RNG ) )  then
			--| bornes DYNAMIQUES (TYPE T IS NEW P RANGE IDENT (A) .. B, c34001a ;
			--| sous-types de BOOLEAN, c35508a) : primitive ENUM_WIDTH sur la table,
			--| bornes elaborees du patron du sous-type ; ordre inverse des parametres.
	      PUT_LINE( tab & "LI" & tab & '0' );						-- lieu resultat
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => TRUE );
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => FALSE );
	      PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );				-- IMAGES = use__info + 16
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	      PUT_LINE( TYPE_INFO_STR( BASE ) & ".use__info" );
	      PUT_LINE( tab & "LI" & tab & "16" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_WIDTH_L10" );			-- ATTENTION : synchro avec STANDARD
	      return;
	    end if;
	    LO := DI( SM_VALUE, D( AS_EXP1, RNG ) );
	    HI := DI( SM_VALUE, D( AS_EXP2, RNG ) );
	  end if;
	  while  not IS_EMPTY( LITS )  loop
	    POP( LITS, LIT );
	    if  DI( SM_POS, LIT ) >= LO  and then  DI( SM_POS, LIT ) <= HI  then
	      declare
	        NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LIT ) );
	        LG	: INTEGER		:= NOM'LENGTH;
	      begin
	        if  LG > 1  and then  NOM( NOM'FIRST ) = '_'  then  LG := LG - 1;  end if;
	        if  LG > W  then  W := LG;  end if;
	      end;
	    end if;
	  end loop;
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( W ) );
	end;

        when others =>
	  TROU( "CODE_WIDTH type non traite", TYPE_SPEC );						--| vague 2 (cat. D) : LI 0 mentait, conserve
	  PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        end case;
      end if;

    end	CODE_WIDTH;
	----------


		------------------
    procedure	CODE_BIT_ATTRIBUTE	( QUOI :CHARACTER )
    is		------------------
		--| Lot 62 (LRM 13.7.2) : R.C'POSITION (octets depuis le debut du record),
		--| R.C'FIRST_BIT, R.C'LAST_BIT (bits depuis cet octet).  Composant d'une
		--| clause de representation : valeurs de la clause (GET_COMPONENT_REP) ;
		--| sinon composant aligne sur l'octet : POSITION = deplacement STATOFS du
		--| composant (le symbole de CODE_SELECTED), FIRST_BIT = 0, LAST_BIT =
		--| C'SIZE - 1.  Composant dynamique (option B) : refus bruyant.
      CID		: TREE	:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
      OCTET, PREMIER, DERNIER, LARGEUR	: INTEGER;
    begin
      if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( CID )  then
        REPRESENTED_ITEMS.GET_COMPONENT_REP( CID, OCTET, PREMIER, DERNIER, LARGEUR );
        case  QUOI  is
        when  'P'	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( OCTET ) );
        when  'F'	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( PREMIER ) );
        when  others	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DERNIER ) );
        end case;

      elsif  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then
        TROU( "CODE_BIT_ATTRIBUTE composant dynamique (option B)", CID );

      else
        case  QUOI  is
        when  'P'	=> PUT( tab & "LI" & tab );
		   REGIONS_PATH( CID );
		   PUT_LINE( PRINT_NAME( D( LX_SYMREP, CID ) ) );
        when  'F'	=> PUT_LINE( tab & "LI" & tab & "0" );
        when  others	=> CODE_SIZE;							-- C'SIZE - 1 : coherent avec
		   PUT_LINE( tab & "DEC" );						-- l'attribut 'SIZE du composant
        end case;
      end if;
    end	CODE_BIT_ATTRIBUTE;
	------------------

		-----------------
    procedure	CODE_STORAGE_SIZE
    is		-----------------
		--| Lot 62 (LRM 13.2, 13.7.2) : T'STORAGE_SIZE d'un type d'ACCES : valeur
		--| de la clause FOR T'STORAGE_SIZE USE E (SM_STORAGE_SIZE, posee par le
		--| frontal sur le type, ou sur un ancetre pour un type derive), sinon 0
		--| (tas commun, aucune reserve propre a la collection).  E est evaluee a
		--| l'emploi (regle C2).  Type tache : hors champ (tasking).
      PREFIX_DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
      TS		: TREE	:= TREE_VOID;
      PRECEDENT	: TREE	:= TREE_VOID;
    begin
      if  PREFIX_DEFN /= TREE_VOID  and then  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TS := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PREFIX_DEFN ) );
      end if;
      if  TS = TREE_VOID  or else  TS.TY = DN_TASK_SPEC  then
        TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (tache ou prefixe non traite)" );
      end if;

      while  TS /= TREE_VOID  and then  TS /= PRECEDENT  loop
        if  TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID  then
	CODE_EXP( D( SM_STORAGE_SIZE, TS ) );
	return;
        end if;
        PRECEDENT := TS;
        if  D( SM_BASE_TYPE, TS ) /= TREE_VOID  and then  D( SM_BASE_TYPE, TS ) /= TS  then
	TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
        elsif  TS.TY = DN_ACCESS  and then  D( SM_DERIVED, TS ) /= TREE_VOID  then
	TS := FULL_TYPE_VIEW( D( SM_DERIVED, TS ) );
        end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );								-- pas de clause
    end	CODE_STORAGE_SIZE;
	-----------------

		------------------------------
    procedure	CODE_FUNCTION_PREFIX_ATTRIBUTE
    is		------------------------------
	-- Dette D10, volet appel : F'FIRST / F'LAST / F'LENGTH, F fonction
	-- tableau (TOKEN'FIRST dans IDL.READ_GRMR). RM83 4.1.4 : le prefixe
	-- est EVALUE -- l'appel remplit le doublet + bloc anonymes de
	-- PREPARE_ARRAY_RESULT_PLACE ; bornes runtime dans <anon>_info, 1-dim
	-- (_FST_1/_LST_1 ; dette D6 pour multi-dim).
      ANON	:constant STRING	:= ANONYMOUS_NAME_AT( PREFIX_NAME );	-- MEME nom que PREPARE_ARRAY_RESULT_PLACE
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
      DIM_K	: INTEGER		:= 1;
      RES_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );

      procedure	CHAMP_INFO	( NOM :STRING )						--| lot 35 : [info + offset NOM du type]
      is
      begin
        PUT( tab & "LID " & LVL_STR & ", " & ANON & "_inf, " );
        REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );
        PUT_LINE( TYPE_INFO_STR( RES_TYPE ) & "." & NOM );
      end	CHAMP_INFO;
    begin
      if  D( SM_EXP_TYPE, PREFIX_NAME ).TY /= DN_ARRAY
        and then  D( SM_EXP_TYPE, PREFIX_NAME ).TY /= DN_CONSTRAINED_ARRAY
      then
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe appel non tableau, attribut " & CHN_ATTR );
        raise PROGRAM_ERROR;						-- refus bruyant (piege n 53)
      end if;

      if  DIM_EXP /= TREE_VOID  and then  DI( SM_VALUE, DIM_EXP ) > 1  then		--| lot 35 (dette D6) : dimension K
        DIM_K := DI( SM_VALUE, DIM_EXP );							--| du bloc info du lieu-resultat
      end if;

      CODE_EXP( PREFIX_NAME );						-- appel : laisse @doublet
      PUT_LINE( tab & "LA  ,  8" );						--| lot 35 : bornes lues par l'info du DOUBLET,
      PUT_LINE( "VAR" & tab & ANON & "_inf, Q" );					--| aux offsets du type du resultat (lieu-resultat
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );			--| anonyme, ou patron d'un sous-type contraint)

      if	   CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'I'  then -- FIRST
        CHAMP_INFO( "FST_" & IMAGE( DIM_K ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'A'  then -- LAST
        CHAMP_INFO( "LST_" & IMAGE( DIM_K ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'E'  then -- LENGTH
        CHAMP_INFO( "LST_" & IMAGE( DIM_K ) );
        CHAMP_INFO( "FST_" & IMAGE( DIM_K ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );					-- D7 : intervalle nul -> 0 (idiome CODE_LENGTH)

      else
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe appel, attribut " & CHN_ATTR & " non gere (D10)" );
        raise PROGRAM_ERROR;
      end if;

    end	CODE_FUNCTION_PREFIX_ATTRIBUTE;
	------------------------------

  begin
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL  then
      CODE_FUNCTION_PREFIX_ATTRIBUTE;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_INDEXED  and then  CHN_ATTR'LENGTH = 11
      and then  CHN_ATTR = "CONSTRAINED"
    then											--| lot 33 : A (I)'CONSTRAINED
      CODE_CONSTRAINED;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE  then
      PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche non gere (D10)" );
      raise PROGRAM_ERROR;
    end if;
    case  CHN_ATTR( 1 )  is

    when  'A' =>
      if  CHN_ATTR( 2 ) = 'D'  then CODE_ADDRESS;					-- ADDRESS
      else CODE_FOLDED_ATTRIBUTE;						-- AFT
      end if;

    when  'B' => null;							-- INTENTIONNEL : 'BASE = identite, la vue de
									-- base ne change pas la valeur deja empilee.

    when  'C' =>
      if  CHN_ATTR( 2 ) = 'A'  then TROU( "CODE_ATTRIBUTE 'CALLABLE (tasking)" );	-- CALLABLE
      elsif  CHN_ATTR( 2 .. 3 ) = "ON"  then CODE_CONSTRAINED;			-- CONSTRAINED
      elsif  CHN_ATTR( 2 .. 3 ) = "OU"  then TROU( "CODE_ATTRIBUTE 'COUNT (tasking)" );	-- COUNT
      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'D' =>
      if  CHN_ATTR( 2 ) = 'E'  then CODE_FOLDED_ATTRIBUTE;				-- DELTA
      elsif  FORMEL_FLOTTANT /= TREE_VOID  then				-- DIGITS d'un formel DIGITS <> (et 'BASE)
        CODE_FLOAT_MODEL( 'D' );						-- : celui de l'actuel, par T__u
      else								-- DIGITS
        if  PREFIX_HAS_BASE  then
	CODE_FLOAT_DIGITS;
        else
	declare
	  TYPE_SPEC   : TREE  := PREFIX_TYPE_SPEC;
	  ACCURACY    : TREE;
	begin
	  if  TYPE_SPEC /= TREE_VOID  and then  TYPE_SPEC.TY = DN_FLOAT  then
	    ACCURACY := D( SM_ACCURACY, TYPE_SPEC );
	    if  ACCURACY /= TREE_VOID  then
	      if  ACCURACY.PT = HI  then
	        PUT_LINE( tab & "LI" & tab & IMAGE( NATURAL( ACCURACY.ABSS ) ) );
	      else
	        PUT_LINE( tab & "LI" & tab & PRINT_NUM( ACCURACY ) );
	      end if;
	    else
	      CODE_FLOAT_DIGITS;			   			 -- pas d'accuracy : valeur machine
	    end if;
	  else
	    CODE_FLOAT_DIGITS;	    					  -- type formel / non resolu : valeur machine (comportement historique)
	  end if;
	end;
        end if;
      end if;

    when  'E' =>
      if  CHN_ATTR( 2 ) = 'M'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'E' );						-- EMAX
        else CODE_FLOAT_EMAX;
        end if;
      else
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'P' );						-- EPSILON
        else CODE_FLOAT_EPSILON;
        end if;
      end if;

    when  'F' =>
      if  CHN_ATTR = "FIRST_BIT"  then CODE_BIT_ATTRIBUTE( 'F' );						--| lot 62 : FIRST_BIT (prenait FIRST)
      elsif  CHN_ATTR( 2 ) = 'I'  then									-- FIRST
        CODE_FIRST_LAST( IS_LAST => FALSE );
      else CODE_FOLDED_ATTRIBUTE;									-- FORE
      end if;

    when  'I' => CODE_IMAGE;										-- IMAGE

    when  'L' =>
      if  CHN_ATTR( 2 .. 3 ) = "AR"  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'L' );						-- LARGE
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'LARGE plie par le frontal
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "AS"  then
        if  CHN_ATTR'LENGTH = 4  then									-- LAST
	CODE_FIRST_LAST( IS_LAST => TRUE );
        else CODE_BIT_ATTRIBUTE( 'L' );									--| lot 62 : LAST_BIT
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "EN"  then CODE_LENGTH;							-- LENGTH

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'M' =>
      if  CHN_ATTR( 3 ) = 'N'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'M' );						-- MANTISSA
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'MANTISSA plie (rendait 53)
        else CODE_FLOAT_MANTISSA;
        end if;
      elsif  CHN_ATTR( 11 ) = 'A'  then
         CODE_FLOAT_EMAX;							-- MACHINE_EMAX
     elsif  CHN_ATTR( 11 ) =  'I'  then
        CODE_FLOAT_EMIN;							-- MACHINE_EMIN
      elsif  CHN_ATTR( 9 ) = 'M'   then
        CODE_FLOAT_MANTISSA;							-- MACHINE_MANTISSA
      elsif  CHN_ATTR( 9 ) = 'O'   then
        PUSH_INT( 1 );							-- MACHINE_OVERFLOWS
      elsif  CHN_ATTR( 10 ) = 'A'  then
        PUSH_INT( 2 );							-- MACHINE_RADIX
      elsif  CHN_ATTR( 10 ) = 'O'  then
        PUSH_INT( 1 );							-- MACHINE_ROUNDS

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'P' =>
      if  CHN_ATTR'LENGTH = 8  then CODE_BIT_ATTRIBUTE( 'P' );						--| lot 62 : POSITION
      elsif  CHN_ATTR( 2 ) = 'O'  then						-- POS
        -- T'POS(X) : numero d'ordre = identite (sans clause de rep).
        -- CONTRAT forme appel : l'argument est evalue et empile par
        -- CODE_FUNCTION_CALL avant d'arriver ici ; AS_EXP est vide
        -- (recensement 28/07). Rien a emettre.
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'POS : forme directe AS_EXP imprevue" );
        end if;

      elsif  CHN_ATTR( 2 ) = 'R'  then						-- PRED
        -- T'PRED(X) = X-1 sur l'argument DEJA en pile (contrat forme
        -- appel, cf. 'POS).
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'PRED : forme directe AS_EXP imprevue" );
        end if;
        PUT_LINE( tab & "DEC" );
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE );		--| lot 48 : LRM 3.5.5

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'R' =>
			-- 'RANGE en discrete_range est porte par
			-- CODE_RANGE_ATTRIBUTE_BOUND ; l'atteindre ICI
			-- = contexte expression, non modelise.
      TROU( "CODE_ATTRIBUTE 'RANGE en contexte expression" );							-- RANGE

    when  'S' =>
      if  CHN_ATTR( 2 ) = 'I'		then CODE_SIZE;				-- SIZE
      elsif  CHN_ATTR( 2 ) = 'M'	then					-- SMALL

        declare
	T	: TREE	:= PREFIX_TYPE_SPEC;
        begin
	if  EST_FLOTTANT_MODELE  then
	  CODE_FLOAT_MODEL( 'S' );						-- FLOAT'SMALL du modele
	elsif T /= TREE_VOID and then T.TY = DN_FLOAT then
	  CODE_FLOAT_SMALL;							-- FLOAT'SMALL (formel : valeur machine)
	else
	  if  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID  then
	    CODE_FOLDED_ATTRIBUTE;						-- FIXED'SMALL plie (cas normal)
	  else
	    CODE_SMALL;							-- corps generique : via use__info
	  end if;
	end if;
        end;

      elsif  CHN_ATTR( 2 ) = 'T'  then						-- STORAGE_SIZE
        CODE_STORAGE_SIZE;										--| lot 62
      elsif  CHN_ATTR( 2 ) = 'U'  then						-- SUCC
        -- T'SUCC(X) = X+1 sur l'argument DEJA en pile (contrat forme
        -- appel, cf. 'POS).
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'SUCC : forme directe AS_EXP imprevue" );
        end if;
        PUT_LINE( tab & "INC" );
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE );		--| lot 48 : LRM 3.5.5
      elsif  CHN_ATTR( 6 ) = 'E'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'e' );						-- SAFE_EMAX
        else CODE_FLOAT_EMAX;
        end if;
      elsif  CHN_ATTR( 6 ) = 'L'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'l' );						-- SAFE_LARGE
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 6 ) = 'S'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 's' );						-- SAFE_SMALL
        else CODE_FLOAT_SMALL;
        end if;
      end if;

    when  'T' =>	TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (rep/tasking)" );		-- TERMINATED

    when  'V' =>
      if  CHN_ATTR'LENGTH = 5  then CODE_VALUE;					-- VALUE
      else								-- VAL
        -- T'VAL(N) : valeur de position = identite (sans clause de
        -- rep), argument DEJA en pile (contrat forme appel, cf. 'POS).
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'VAL : forme directe AS_EXP imprevue" );
        end if;
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE, OCTETS_PERMIS => TRUE );		--| lot 48 : LRM 3.5.5
      end if;

    when  'W' => CODE_WIDTH;							-- WIDTH

    when others =>  TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );				-- SIGNALER SI ANOMALIE
    end case;

  end	CODE_ATTRIBUTE;
	--------------


	---------
end	ATTRIBUTS;
	---------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
