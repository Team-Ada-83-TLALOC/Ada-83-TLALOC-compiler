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
        elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then							--| lot 108 : T incomplet complete
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| (c38102e : INC3'MANTISSA)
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

		------------
    procedure	GARDE_DU_MOT	( EXTREME :LONG_INTEGER )
    is		------------
	--| Lot 8 : INTEGER est le mot de calcul en P32 ; 'SUCC et 'PRED de son extreme y leveraient la faute de la
	--| machine, NUMERIC_ERROR, avant le controle du type de base, qui doit CONSTRAINT_ERROR (LRM 3.5.5).
    begin
      if  IDL.PROFIL_32  and then  CODI.CHECKS_ENABLED  and then  PREFIX_TYPE_SPEC.TY = DN_INTEGER  then
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( EXTREME ) );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;
    end	GARDE_DU_MOT;
	------------

		----------
    function	FLOAT_BITS	return INTEGER
    is		----------
      T : TREE := PREFIX_TYPE_SPEC;
    begin
      if T /= TREE_VOID and then T.TY = DN_FLOAT then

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

    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN );
    procedure	FORE_DYNAMIQUE		( DEFN, SPEC :TREE );					--| lot 92
    procedure	MANTISSE_DYNAMIQUE	( DEFN, SPEC :TREE;  LARGE :BOOLEAN;  FAIT :out BOOLEAN );		--| lot 92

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
	-- Lot 69 : instance copiee (TEXT_IO.FIXED_IO, DEFAULT_FORE := NUM'FORE) :
	-- le prefixe designe l'actuel, que sem n'a pas replie dans la copie.
	declare
	  DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
	  SPEC	: TREE	:= TREE_VOID;
	begin
	  if  DEFN.TY = DN_TYPE_ID  or else  DEFN.TY = DN_SUBTYPE_ID  then
	    SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DEFN ) );				--| lot 94 : incomplet (c38102e)
	  end if;
	  if  SPEC.TY = DN_FIXED  then
	    if  CHN_ATTR( 1 ) = 'A'  then							-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( SPEC ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then			-- FORE
	      if  PREFIX_HAS_BASE  then								--| lot 92 : T'BASE'FORE
	        SPEC := D( SM_BASE_TYPE, SPEC );
	      end if;
	      if  CODI.VALEUR_OU_VIDE( D( AS_EXP1, D( SM_RANGE, SPEC ) ) ) /= TREE_VOID
	        and then  CODI.VALEUR_OU_VIDE( D( AS_EXP2, D( SM_RANGE, SPEC ) ) ) /= TREE_VOID
	      then
	        PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
	      else
	        FORE_DYNAMIQUE( DEFN, SPEC );							--| lot 92 : bornes dynamiques (c34004a)
	      end if;
	      return;
	    elsif  CHN_ATTR = "DELTA"  then								--| lot 83 : T'DELTA, T a bornes
	      if  PREFIX_HAS_BASE  then								--| dynamiques : non statique pour
	        SPEC := D( SM_BASE_TYPE, SPEC );							--| sem (LRM 4.9), mais connu ici
	      end if;
	      VAL := D( SM_ACCURACY, SPEC );
	    end if;
	  end if;
	end;
        if  VAL = TREE_VOID  then
          PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem" );
          raise PROGRAM_ERROR;
        end if;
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
        declare											--| lot 92 : quotient calcule par la machine
	NV	: LONG_INTEGER;									--| (num, den en double, FDIV) -- arrondi
	DV	: LONG_INTEGER;									--| correct, et independant de l'image
	GRAND	: BOOLEAN	:= FALSE;							--| 15 chiffres de FLOAT_IO, que T2
        begin											--| n'imprime pas comme T1 au-dela
	begin											--| (T'BASE'LARGE, c34004a)
	  NV := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) );
	  DV := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) );
	exception
	  when CONSTRAINT_ERROR =>  GRAND := TRUE;						--| lot 105 : numerateur ou denominateur
	end;											--| hors de 64 bits (small 2**(-63),
	GRAND := GRAND  or else  abs NV > CODI.MOT_LAST  or else  DV > CODI.MOT_LAST;				--| lot 8
	if  GRAND  then										--| c35a04b) : double exact le plus proche
	  FIXES.CODE_VALEUR_STATIQUE( VAL, TREE_VOID );
	else
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NV ) );
	  PUT_LINE( tab & "CVTIF" );
	  if  DV /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DV ) );
	    PUT_LINE( tab & "CVTIF" );
	    PUT_LINE( tab & "FDIV" );
	  end if;
	end if;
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

		------------------
    function	EST_FLOTTANT_MODELE	return BOOLEAN
    is		------------------						--| attributs du modele traitables : prefixe flottant
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| non formel a precision connue, ou formel DIGITS <>
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FLOAT
	and then  D( SM_ACCURACY, T ) /= TREE_VOID;
    end	EST_FLOTTANT_MODELE;
	------------------

		---------
    function	FIXE_PLIE		return BOOLEAN
    is		---------							--| lot 47 : prefixe fixe non formel dont le frontal a plie
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| l'attribut (LARGE, MANTISSA : LRM 3.5.10)
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID;
    end	FIXE_PLIE;
	---------


		--------------
    function	FIXE_DYNAMIQUE		return BOOLEAN
    is		--------------							--| lot 92 : prefixe = sous-type fixe nomme,
      DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );				--| non plie (bornes dynamiques), hors 'BASE
    begin
      return  not PREFIX_HAS_BASE
	and then  ( DEFN.TY = DN_TYPE_ID  or else  DEFN.TY = DN_SUBTYPE_ID )
	and then  D( SM_TYPE_SPEC, DEFN ).TY = DN_FIXED
	and then  D( SM_VALUE, ATTRIBUTE ) = TREE_VOID;
    end	FIXE_DYNAMIQUE;
	--------------

		----------------
    procedure	CODE_FLOAT_MODEL	( QUOI : CHARACTER )
    is		----------------
      --| Attributs du MODELE (LRM 3.5.7, 3.5.8) d'un type flottant de precision D :
      --|   B = MANTISSA ; EMAX = 4 * B ; EPSILON = 2**(1-B) ; SMALL = 2**(-EMAX-1) ;
      --|   LARGE = 2**EMAX * (1 - 2**(-B)) = 2**(4B) - 2**(3B) ;
      --|   SAFE_EMAX (base), SAFE_SMALL = 2**(-SAFE_EMAX-1), SAFE_LARGE = 2**SAFE_EMAX - 2**(SAFE_EMAX - B de la base).
      --| QUOI : 'D' DIGITS, 'M' MANTISSA, 'E' EMAX, 'P' EPSILON, 'S' SMALL, 'L' LARGE,
      --|        'e' SAFE_EMAX, 's' SAFE_SMALL, 'l' SAFE_LARGE.
      --| Valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2, convertis
      --| exactement par FLOAT_IO.GET (lot 7).  Lot 70 : plus de formel DIGITS <> (corps partage), une
      --| instance copiee voit l'actuel.  Lot 94 : vue complete (T incomplet puis derive, c38102e).
      T		: TREE		:= FULL_TYPE_VIEW( PREFIX_TYPE_SPEC );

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

			---
      procedure		LI		( N : INTEGER )
      is			---
      begin
        PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
      end	LI;
	---

    begin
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
      DEFN	: TREE	:= TREE_VOID;
    begin
      if  RAW_PREFIX.TY = DN_USED_NAME_ID  then							--| P'ADDRESS, P sous-programme (LRM 13.7.2) :
        DEFN := D( SM_DEFN, RAW_PREFIX );								--| adresse de son code, par LSPA comme un CALL
      end if;
      if  DEFN.TY = DN_PROCEDURE_ID  or else  DEFN.TY = DN_FUNCTION_ID  then
        PUT( tab & "LSPA" & tab );
        CODI.REGIONS_PATH( DEFN );
        PUT_LINE( " ," & LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, DEFN ) ) ) & '_'
		& LABEL_STR( LABEL_TYPE( DI( CD_LABEL, DEFN ) ) ) );
        return;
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

	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : aussi derive d'un prive
												--| hors paquetage (c34009a, c74207b)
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

	    if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then					--| lot 101 (LRM 7.4.2) : T'CONSTRAINED,
	      if  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) ) )  then		--| T prive (formel : l'actuel) : FALSE
	        PUT_LINE( tab & "LI" & tab & "1" );					--| pour un type a discriminants non
	      else									--| contraint, avec ou sans defauts
	        PUT_LINE( tab & "LI" & tab & "0" );
	      end if;
	    elsif  not HAS_DEFAULTS  or else  PREFIX_DEFN.TY = DN_IN_ID  then		-- formel in = constante (3.7.4)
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
	    elsif  IS_FORMAL  and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
	    then
	      --| lot 51 (LRM 3.7.4, 6.2) : valeur EXACTE de l'actuel, lue dans le patron
	      --| du doublet recu : _CONTR (deplacement 4, apres SIZ__)
	      PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, PREFIX_DEFN ) ) & ", -"
		      & PRINT_NAME( D( LX_SYMREP, PREFIX_DEFN ) ) & "_ofs" );			-- @doublet de l'actuel
	      PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );					-- @patron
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
	   | DN_FLOAT  | DN_FIXED
	   | DN_ENUMERATION
	   | DN_ACCESS | DN_CONSTRAINED_ACCESS =>
	  PUT_LINE( tab & "LI" & tab & "1" );

        when others =>
	  TROU( "'CONSTRAINED type non traite", TYPE_SPEC );			--| vague 2 (cat. D) : LI 0 mentait, conserve
	  PUT_LINE( tab & "LI" & tab & "0" );					--| apres TROU pour l'equilibre en RECENSEMENT
        end case;

    end	CODE_CONSTRAINED;
	----------------


		------------------------------
    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN )
    is		------------------------------
      SUBTYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID ) );
      NIV		: TREE		:= D( CD_LEVEL, TYPE_SPEC );
      TYPE_LVL	: INTEGER;

    begin
      if  not ( ( NIV.PT = HI  and then  NIV.NOTY = DN_NUM_VAL )					--| lot 73 : type sans patron (base d'un
	      or else  ( NIV.PT = P  and then  NIV.TY = DN_NUM_VAL ) )				--| predefini : DURATION'BASE, FLOAT'BASE) --
        and then  D( SM_RANGE, TYPE_SPEC ) /= TREE_VOID						--| bornes statiques du frontal (LRM 3.5)
        and then  D( SM_RANGE, TYPE_SPEC ).TY = DN_RANGE
      then
        declare
	BORNE	: TREE;
        begin
	if  IS_LAST  then  BORNE := D( AS_EXP2, D( SM_RANGE, TYPE_SPEC ) );
	else  BORNE := D( AS_EXP1, D( SM_RANGE, TYPE_SPEC ) );
	end if;
	if  D( SM_VALUE, BORNE ) /= TREE_VOID  then
	  FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, BORNE ), TYPE_SPEC );
	  return;
	end if;
        end;
      end if;
      TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );

      if  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID						--| lot 66 : SUBTYPE S IS T, patron _S au
        and then  NIVEAU_SOUS_TYPE( SUBTYPE_ID ) >= 0						--| niveau de S (noeud de T)
      then
        TYPE_LVL := NIVEAU_SOUS_TYPE( SUBTYPE_ID );
      end if;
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


		--------------
    procedure	MAX_ABS_BORNES	( DEFN, SPEC :TREE;  M :STRING )
    is		--------------
	--| Lot 92 : VAR M := max( |FST|, |LST| ) du sous-type DEFN, en smalls d'implementation.
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      L_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR " & M & ", " & CODI.T_MOT );
      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => DEFN, TYPE_SPEC => SPEC, IS_LAST => FALSE );
      PUT_LINE( tab & "ABS" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & M );
      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => DEFN, TYPE_SPEC => SPEC, IS_LAST => TRUE );
      PUT_LINE( tab & "ABS" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BF" & tab & L_MAX );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "BRA" & tab & L_FIN );
      PUT_LINE( L_MAX & ':' );
      PUT_LINE( tab & "DROP" );
      PUT_LINE( L_FIN & ':' );
    end	MAX_ABS_BORNES;
	--------------


		--------------
    procedure	MODELE_RAPPORT	( SPEC :TREE;  R, MSN, MSD :out LONG_INTEGER )
    is		--------------
	--| Lot 92 (LRM 3.5.9) : small des nombres modeles du sous-type SPEC = MSN / MSD (la
	--| plus grande puissance de 2 <= son delta s'il a un delta propre, sinon le small
	--| d'implementation), et R = small modele / small d'implementation.  R = 0 si ce
	--| rapport n'est pas entier ou ne tient pas en 64 bits.
	--| Lot 105 : calcul exact (ENTIERS_EXACTS) ; un small de 2**(-63) ou moins (c35a03b)
	--| ne tient pas en LONG_INTEGER : MSN = MSD = 0 dit que le small modele n'est pas
	--| representable, R reste exact.
      use ENTIERS_EXACTS;
      IMPL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      ACC	: TREE		:= D( SM_ACCURACY, SPEC );
      B_ACC	: TREE		:= D( SM_ACCURACY, D( SM_BASE_TYPE, SPEC ) );
      I_N, I_D, AN, AD, P, XN, XD, DEUX, NUM, DEN	: ENTIER_EXACT;

      function  ENT	( N :TREE )	return ENTIER_EXACT	is
      begin
        return  LIRE( PRINT_NUM( N ) );
      end	ENT;

      function  INFERIEUR_OU_EGAL	( A, B :ENTIER_EXACT )	return BOOLEAN	is		--| A <= B, A et B positifs
      begin
        return  EGAL( A, B )  or else  ( QUOTIENT( A, B ).LONG = 0  and then  not EGAL( A, B ) );
      end	INFERIEUR_OU_EGAL;

    begin
      R := 0;  MSN := 1;  MSD := 1;				--| (Ada 83 : les out ne se relisent pas)
      if  IMPL = TREE_VOID  or else  ACC = TREE_VOID  or else  B_ACC = TREE_VOID  then  return;  end if;
      I_N := ENT( D( XD_NUMER, IMPL ) );  I_D := ENT( D( XD_DENOM, IMPL ) );
      AN  := ENT( D( XD_NUMER, ACC ) );   AD  := ENT( D( XD_DENOM, ACC ) );
      DEUX := EXACT( 2 );
      XN := EXACT( 1 );  XD := EXACT( 1 );
      if  PRINT_NUM( D( XD_NUMER, ACC ) ) = PRINT_NUM( D( XD_NUMER, B_ACC ) )
        and then  PRINT_NUM( D( XD_DENOM, ACC ) ) = PRINT_NUM( D( XD_DENOM, B_ACC ) )
      then
        XN := I_N;  XD := I_D;							-- pas de delta propre
      elsif  INFERIEUR_OU_EGAL( AD, AN )  then
        P := EXACT( 1 );
        while  INFERIEUR_OU_EGAL( PRODUIT( PRODUIT( DEUX, P ), AD ), AN )  loop  P := PRODUIT( DEUX, P );  end loop;
        XN := P;
      else
        P := EXACT( 1 );
        while  not INFERIEUR_OU_EGAL( AD, PRODUIT( AN, P ) )  loop  P := PRODUIT( DEUX, P );  end loop;
        XD := P;
      end if;
      if  TIENT_64( XN )  and then  TIENT_64( XD )  then
        MSN := VALEUR_64( XN );  MSD := VALEUR_64( XD );
      else
        MSN := 0;  MSD := 0;
      end if;
      NUM := PRODUIT( XN, I_D );
      DEN := PRODUIT( XD, I_N );
      if  EST_NUL( RESTE( NUM, DEN ) )  and then  TIENT_64( QUOTIENT( NUM, DEN ) )  then
        R := VALEUR_64( QUOTIENT( NUM, DEN ) );
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR | TROP_GRAND =>  R := 0;
    end	MODELE_RAPPORT;
	--------------


		--------------
    procedure	RAPPORT_SMALLS	( S1, S2 :TREE;  K :out LONG_INTEGER;  INVERSE :out BOOLEAN )
    is		--------------
	--| Lot 105 : S1 / S2 = K (INVERSE faux) ou 1 / K (INVERSE vrai), K entier de 64 bits ;
	--| K = 0 si le rapport n'est ni l'un ni l'autre.
      use ENTIERS_EXACTS;
      NUM, DEN	: ENTIER_EXACT;
    begin
      K := 0;  INVERSE := FALSE;
      if  S1 = TREE_VOID  or else  S2 = TREE_VOID  then  return;  end if;
      NUM := PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, S1 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, S2 ) ) ) );
      DEN := PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, S1 ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, S2 ) ) ) );
      if  EST_NUL( RESTE( NUM, DEN ) )  and then  TIENT_64( QUOTIENT( NUM, DEN ) )  then
        K := VALEUR_64( QUOTIENT( NUM, DEN ) );
      elsif  EST_NUL( RESTE( DEN, NUM ) )  and then  TIENT_64( QUOTIENT( DEN, NUM ) )  then
        K := VALEUR_64( QUOTIENT( DEN, NUM ) );  INVERSE := TRUE;
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR | TROP_GRAND =>  K := 0;
    end	RAPPORT_SMALLS;
	--------------


		------------------
    procedure	MANTISSE_DYNAMIQUE	( DEFN, SPEC :TREE;  LARGE :BOOLEAN;  FAIT :out BOOLEAN )
    is		------------------
	--| Lot 92 (LRM 3.5.9, 3.5.10) : T'MANTISSA / T'LARGE d'un fixe a bornes dynamiques.
	--| Comme le frontal (GET_FIXED_MANTISSA, lot 93) : B >= 1 minimal avec (M - r) / r
	--| <= 2**B - 1, soit M <= r * 2**B, M = max( |FST|, |LST| ) en smalls, r = small
	--| modele / small.
	--| LARGE = (2**B - 1) * small modele, en flottant (contexte universal_real).
      R, MSN, MSD	: LONG_INTEGER;
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      M	:constant STRING	:= "MANT_" & LABEL_STR( NEW_LABEL );
      B	:constant STRING	:= M & "_b";
      P	:constant STRING	:= M & "_p";
      L_BCL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_SORT	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      MODELE_RAPPORT( SPEC, R, MSN, MSD );
      FAIT := R > 0;
      if  R <= 0  then  return;  end if;
      PUT_LINE( "VAR " & B & ", " & CODI.T_MOT );
      PUT_LINE( "VAR " & P & ", " & CODI.T_MOT );
      MAX_ABS_BORNES( DEFN, SPEC, M );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & B );
      PUT_LINE( tab & "LI" & tab & "2" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & P );
      PUT_LINE( L_BCL & ':' );							-- tant que M > r * P (P = 2**B)
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & P );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BF" & tab & L_SORT );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & P );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & P );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & B );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & B );
      PUT_LINE( tab & "BRA" & tab & L_BCL );
      PUT_LINE( L_SORT & ':' );
      if  LARGE  then
        declare											--| lot 105 : LARGE dans un contexte fixe
	CONTEXTE	: TREE		:= D( SM_EXP_TYPE, ATTRIBUTE );			--| ('FIRST > -T'LARGE, c35a07a) : en
	K		: LONG_INTEGER	:= 0;						--| smalls du contexte, (2**B - 1) * R
	INVERSE	: BOOLEAN		:= FALSE;					--| multiplie par le rapport des smalls
        begin
	if  CONTEXTE /= TREE_VOID  then
	  CONTEXTE := FULL_TYPE_VIEW( CONTEXTE );
	end if;
	if  CONTEXTE /= TREE_VOID  and then  CONTEXTE.TY = DN_FIXED  then
	  RAPPORT_SMALLS( D( CD_IMPL_SMALL, SPEC ), D( CD_IMPL_SMALL, CONTEXTE ), K, INVERSE );
	end if;
	if  K > 0  then
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & P );
	  PUT_LINE( tab & "DEC" );
	  if  R /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
	    PUT_LINE( tab & "MUL" );
	  end if;
	  if  K /= 1  then
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( K ) );
	    if  INVERSE  then  PUT_LINE( tab & "DIV" );  else  PUT_LINE( tab & "MUL" );  end if;
	  end if;
	elsif  MSN /= 0  then
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & P );
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSN ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSD ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	  PUT_LINE( tab & "FMUL" );
	else											--| small modele hors de 64 bits :
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & P );				--| (2**B - 1) * R smalls d'implementation
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
	  PUT_LINE( tab & "MUL" );
	  PUT_LINE( tab & "CVTIF" );
	  FIXES.CODE_VALEUR_STATIQUE( D( CD_IMPL_SMALL, SPEC ), TREE_VOID );
	  PUT_LINE( tab & "FMUL" );
	end if;
        end;
      else
        PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & B );
      end if;
    end	MANTISSE_DYNAMIQUE;
	------------------


		--------------
    procedure	FORE_DYNAMIQUE	( DEFN, SPEC :TREE )
    is		--------------
	--| Lot 92 (LRM 3.5.10) : T'FORE d'un fixe a bornes dynamiques (TYPE T IS NEW P RANGE
	--| F (..) .. G (..)) -- a l'execution : M = max( |FST|, |LST| ) en smalls, partie
	--| entiere M * num / den du small, puis 1 + nombre de chiffres (au moins 2).
      SMALL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      M	:constant STRING	:= "FORE_" & LABEL_STR( NEW_LABEL );
      N	:constant STRING	:= M & "_n";
      L_BCL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_SORT	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR " & N & ", " & CODI.T_MOT );
      MAX_ABS_BORNES( DEFN, SPEC, M );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & M );			-- partie entiere
      if  PRINT_NUM( D( XD_NUMER, SMALL ) ) /= " 1"  and then  PRINT_NUM( D( XD_NUMER, SMALL ) ) /= "1"  then
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SMALL ) ) );
        PUT_LINE( tab & "MUL" );
      end if;
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SMALL ) ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "2" );							-- signe + un chiffre
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & N );
      PUT_LINE( L_BCL & ':' );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "10" );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & L_SORT );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "10" );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & M );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & N );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & N );
      PUT_LINE( tab & "BRA" & tab & L_BCL );
      PUT_LINE( L_SORT & ':' );
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & N );
    end	FORE_DYNAMIQUE;
	--------------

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
	  PARENT_TYPE_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_REGION, PREFIX_DEFN ) ) );	--| LOT 77 : RECORD D'UN TYPE PRIVE
	begin
	  PREFIX_LVL := DI( CD_LEVEL, PARENT_TYPE_SPEC );
	end;
        else
	PREFIX_LVL := DI( CD_LEVEL, PREFIX_DEFN );
        end if;

        declare
	PREFIX_TYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
        begin
	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );

          if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
	    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );

	    if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY or else DESIG_TYPE.TY = DN_ARRAY  then
	      declare
	        TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
	        TYPE_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );				--| lot 82 : regle unique (_A__desig)
	        TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, DESIG_TYPE );
	        DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
	        NUM_DIM	: INTEGER		:= 1;
	      begin
	        if  DIM_EXP /= TREE_VOID  then
		NUM_DIM := DI( SM_VALUE, DIM_EXP );
	        end if;

	        if  RAW_PREFIX.TY = DN_SELECTED  then							--| lot Booch A13 : R.P'LAST, P composant
		CODE_EXP( RAW_PREFIX );								--| d'acces -- le nom entier, pas le seul
	        else										--| composant (CODE_USED_OBJECT_ID levait)
	        CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
	        end if;
	        CONTROLE_ACCES_NUL;									--| d'acces, dereference implicite :
	        PUT_LINE( tab & "DROP" );								--| CONSTRAINT_ERROR s'il est nul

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

        declare										--| lot Booch A11 : vue complete du type du prefixe
	TYPE_PREFIXE	: TREE	:= CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) );		--| (type prive dont le corps voit le tableau) ;
        begin										--| sans elle, aucune borne n'etait empilee

        if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME							--| formel : voie du doublet ci-dessous (c64109d)
        and then  ( ( TYPE_PREFIXE.TY = DN_CONSTRAINED_ARRAY )				-- UNE VARIABLE TABLEAU
	or ( TYPE_PREFIXE.TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( TYPE_PREFIXE.TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID ) )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
        then
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= TYPE_PREFIXE;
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

        elsif  ( TYPE_PREFIXE.TY = DN_ARRAY
	       or  TYPE_PREFIXE.TY = DN_CONSTRAINED_ARRAY )
	and  PREFIX_DEFN.TY in CLASS_PARAM_NAME
        then
	-- Parametre array : acces useinfo via le doublet
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= TYPE_PREFIXE;
	  TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, PREFIX_TYPE	) ) );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;
	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );					--| lot 77 : chemin complet (copie d'un generique
	  PUT( TYPE_STR );								--| declare dans une instance, hors de l'espace du type)
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );
	end;

        end if;
        end;

      elsif  PREFIX_NAME.TY = DN_USED_NAME_ID  then							-- UN NOM DE TYPE
        if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then

				-----------------
				NORMAL_FIRST_LAST:
	  declare
	    TYPE_SPEC	: TREE	:= PREFIX_TYPE_SPEC;
	  begin

	    if  TYPE_SPEC.TY = DN_FLOAT  and then  PREFIX_HAS_BASE  then				--| lot 92 (LRM 3.5.7) : T'BASE'FIRST d'un
	      PUT( tab & "L" & CODI.T_MOT & tab & "0, STANDARD." );				--| flottant -- bornes du flottant predefini
	      if  MODELE_FLOTTANT( TYPE_SPEC, 'd' ) <= 6  then						--| qui porte la base (FLOAT : 6 chiffres ;
	        PUT( "_FLOAT" );									--| BASE_DIGITS) ; la base anonyme n'a pas
	      else											--| de niveau propre (c34003a/c)
	        PUT( "_LONG_FLOAT" );
	      end if;
	      if  IS_LAST  then
	        PUT_LINE( ".LST" );
	      else
	        PUT_LINE( ".FST" );
	      end if;

	    elsif  TYPE_SPEC.TY = DN_FLOAT  then
	      declare
	        TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	        TYPE_STR	: constant STRING	:= TYPE_INFO_STR( TYPE_SPEC );
	        TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );
	      begin
	        PUT( tab & "L" & CODI.T_MOT & tab & IMAGE( TYPE_LVL ) & ", " );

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
	        PREFIX_TS	: TREE	:= CODI.VUE_COMPLETE( D( SM_TYPE_SPEC, PREFIX_DEFN ) );		--| lot 81 : T'FIRST, T prive (c83031c)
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
		  TYPE_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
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
        if  TS /= TREE_VOID  then
	TS := CODI.VUE_COMPLETE( TS );							--| lot 90 : incomplet aussi (cd1009o)
        end if;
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
	  PUT_LINE( tab & "LI" & tab & CODI.OFS_IMAGES );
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
	PUT_LINE( "VAR " & DESC & ", " & CODI.T_ADR );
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
	    LO, HI_B	: LONG_INTEGER;								--| lot 108 : bornes sur 64 bits (c36202c :
	    LEN	: LONG_INTEGER;								--| MAX_INT .. MIN_INT)

	    function	VALEUR_64	( E :TREE )	return LONG_INTEGER
	    is
	    begin
	      return  ENTIERS_EXACTS.VALEUR_64( ENTIERS_EXACTS.LIRE( PRINT_NUM( D( SM_VALUE, E ) ) ) );
	    end	VALEUR_64;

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
	    RNG	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
	    if  RNG.TY /= DN_RANGE
	      or else  not VALEUR_ENTIERE( D( AS_EXP1, RNG ) )
	      or else  not VALEUR_ENTIERE( D( AS_EXP2, RNG ) )
	    then								--| lot 59 : sous-type d'indice DYNAMIQUE
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );		--| (SNI : -N .. N, c34005a, c36204a) :
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );		--| longueur calculee par la regle C2
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	      return;
	    end if;
	    LO	:= VALEUR_64( D( AS_EXP1, RNG ) );
	    HI_B  := VALEUR_64( D( AS_EXP2, RNG ) );
	    if  HI_B < LO  then
	      LEN := 0;							-- intervalle nul
	    elsif  LO < 0  and then  HI_B >= LO + CODI.MOT_LAST  then			--| longueur hors d'un mot
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      return;
	    else
	      LEN := HI_B - LO + 1;
	    end if;
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( LEN ) );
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
        PTYPE := CODI.VUE_COMPLETE( PTYPE );

        if  CODI.EST_ACCES( PTYPE )  then
	declare
	  DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PTYPE );
	begin
	  DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );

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

	      CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
	      CONTROLE_ACCES_NUL;									--| d'acces nul, CONSTRAINT_ERROR
	      PUT_LINE( tab & "DROP" );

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
      PREFIX_DEFN		: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE;
    begin
      if  PREFIX_NAME.TY = DN_INDEXED  then							--| lot 80 : A (I)'SIZE, taille du sous-type
        TYPE_SPEC := D( SM_EXP_TYPE, PREFIX_NAME );						--| du composant (comme un objet de ce type) ;
        if  D( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ).PT = P					--| sous-type composant ANONYME sans patron
          and then  D( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ).TY = DN_VIRGIN			--| (STRING (3 .. 5)) : sa taille statique,
        then											--| celle d'un composant (COMP_SIZE_BITS)
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE_BITS( TYPE_SPEC ) ) );
          return;
        end if;

      elsif  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );
        if  ( TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE )				--| lot 106 : derive d'un prive a clause
	and then  not PREFIX_HAS_BASE									--| SIZE propre, plie par le frontal
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID							--| (le patron est celui du parent ;
	and then  D( SM_VALUE, ATTRIBUTE ).PT = HI							--| cd1c04a, cd2a32c)
        then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, ATTRIBUTE ) ) );
	return;
        end if;

      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      elsif  PREFIX_NAME.TY = DN_ALL  then								--| tasking E5 (c87b26b) : P.ALL'SIZE, F.ALL'SIZE :
        CODE_EXP( D( AS_NAME, PREFIX_NAME ) );								--| le prefixe est evalue (appel, acces nul),
        CONTROLE_ACCES_NUL;										--| la taille est celle du sous-type designe
        PUT_LINE( tab & "DROP" );
        TYPE_SPEC := D( SM_EXP_TYPE, PREFIX_NAME );

      else
        TROU( "'SIZE prefixe non traite", PREFIX_DEFN );							--| vague 5 : TYPE_SPEC resterait indefini
      end if;

      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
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
	      RNG := D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );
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
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : prive, incomplet, derive d'un prive
												--| hors paquetage (c34009a, cd1009v)
	if  TYPE_SPEC.TY = DN_ACCESS  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then		--| lot 92 : acces -- 64 bits ; le
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );								--| patron d'un derive contraint
	  return;											--| (NEW PARENT (5 .. 7)) n'a pas
	end if;												--| de niveau propre (c34007d)
	declare											--| lot 106 : sous-type anonyme sans
	  NOMME	: TREE	:= TREE_VOID;							--| patron propre (composant INTEGER
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );					--| RANGE 0 .. 127, cd1c03h) : le
	begin											--| patron est celui du type nomme,
	  if  D( XD_SOURCE_NAME, TYPE_SPEC ).PT = P							--| a son niveau
	    and then  D( XD_SOURCE_NAME, TYPE_SPEC ).TY in CLASS_TYPE_NAME
	  then
	    NOMME := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) );
	  end if;
	  if  NOMME /= TREE_VOID  and then  NOMME /= TYPE_SPEC  and then  NOMME.PT = P
	    and then  D( CD_LEVEL, NOMME ).PT = HI
	    and then  TYPE_INFO_STR( NOMME ) = TYPE_INFO_STR( TYPE_SPEC )
	  then
	    NIVEAU := DI( CD_LEVEL, NOMME );
	  end if;
	  PUT( tab & "LID" & tab );
	  PUT( INTEGER'IMAGE( NIVEAU ) & ", " );
	end;
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".use__info" );					--| SUBTYPE C IS LP (prive) n'a pas de
												--| patron _C (c34006g, c34005s) ; lot 82 :
												--| regle unique (_T__comp, _A__desig)

      end		TYPE_SIZE;
		---------

    end	CODE_SIZE;
	---------


		----------
    procedure	CODE_SMALL
    is		----------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PREFIX_DEFN ) );	--| lot 81 : T'SMALL, T d'abord
												--| incomplet ou prive (c38102e)
    begin
      if  TYPE_SPEC.TY = DN_FLOAT  then								--| lot 94 : flottant non plie (derive
        CODE_FLOAT_MODEL( 'S' );								--| d'un formel, c38102e) : 2**(-EMAX-1)
        return;
      end if;
        declare
	BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
	BASE_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_TYPE );
	BASE_SPEC		: TREE		:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BASE_TYPE_NAME ) );
	SMALL_VAL		: TREE		:= D( CD_IMPL_SMALL, BASE_SPEC );
	CONTEXTE		: TREE		:= D( SM_EXP_TYPE, ATTRIBUTE );

	NUM_PART		: LONG_INTEGER;
	DEN_PART		: LONG_INTEGER;
	REAL_SMALL	: LONG_FLOAT;
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
	if  CONTEXTE /= TREE_VOID  then
	  CONTEXTE := FULL_TYPE_VIEW( CONTEXTE );
	end if;
	if  CONTEXTE /= TREE_VOID  and then  CONTEXTE.TY = DN_FIXED  then				--| lot 105 : contexte fixe (X : T :=
	  FIXES.CODE_STATIC_FIXED_VALUE( SMALL_VAL, CONTEXTE );					--| T'SMALL dans une instance, c35a04n) :
	  return;										--| valeur en smalls de T, pas en flottant
	end if;
	begin
	  NUM_PART := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
	  DEN_PART := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	exception
	  when CONSTRAINT_ERROR =>								--| lot 105 : small 2**(-63) ou moins :
	    FIXES.CODE_VALEUR_STATIQUE( SMALL_VAL, TREE_VOID );					--| double exact
	    return;
	end;
	REAL_SMALL := LONG_FLOAT( NUM_PART ) / LONG_FLOAT( DEN_PART );
	if  abs NUM_PART <= 2**31 - 1  and then  DEN_PART <= 2**31 - 1  then			--| lot 64 : rationnel exact (2**-24 n'a pas
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUM_PART ) );				--| d'image decimale exacte a 15 chiffres) ;
	  PUT_LINE( tab & "CVTIF" );								--| le quotient flottant est l'arrondi du
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DEN_PART ) );				--| rationnel, comme un litteral
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	else
	  PUT( tab & "LIF" & tab ); LF_IO.PUT( REAL_SMALL ); NEW_LINE;
	end if;
        end;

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
        PUT_LINE( "VAR" & tab & ARG_TMP & ", " & CODI.T_ADR );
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
        PUT_LINE( "VAR" & tab & ARG_TMP & ", " & CODI.T_ADR );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ARG_TMP );			-- depiler @doublet chaine
        PUT_LINE( tab & "LI" & tab & '0' );						-- lieu resultat
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- S
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );			-- IMAGES = use__info + 16
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TS ) );
        PUT_LINE( TYPE_INFO_STR( TS ) & ".use__info" );
        PUT_LINE( tab & "LI" & tab & CODI.OFS_IMAGES );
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

      if  PREFIX_HAS_BASE										--| lot 61 : T'BASE'WIDTH porte sur le
        and then  D( SM_BASE_TYPE, TYPE_SPEC ) /= TREE_VOID				--| type de base (c34001d)
      then
        TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );
      end if;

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
	  elsif  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE				--| lot 87 : bornes DYNAMIQUES d'un vrai
	    and then  TYPE_SPEC /= D( SM_BASE_TYPE, TYPE_SPEC )				--| sous-type (pas INTEGER) -- primitive
	  then
	    PUT_LINE( tab & "LI" & tab & '0' );						--| INTEGER_WIDTH sur les bornes elaborees
	    CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => TRUE );	--| du patron (c35503b) ; ordre inverse
	    CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => FALSE );
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_WIDTH_L11" );			-- ATTENTION : synchro avec STANDARD
	  else
	    BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );				-- sans intervalle : approximation par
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
	      PUT_LINE( tab & "LI" & tab & CODI.OFS_IMAGES );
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
      TROUVE	: BOOLEAN;
    begin
      REPRESENTED_ITEMS.COMPOSANT_DANS_CLAUSE( D( SM_EXP_TYPE, D( AS_NAME, RAW_PREFIX ) ), CID,	--| lot 90 : clause du TYPE du prefixe
				    TROUVE, OCTET, PREMIER, DERNIER );		--| (derive a clause propre, cd4051b)
      if  not TROUVE  and then  REPRESENTED_ITEMS.HAS_COMPONENT_REP( CID )  then
        REPRESENTED_ITEMS.GET_COMPONENT_REP( CID, OCTET, PREMIER, DERNIER, LARGEUR );
        TROUVE := TRUE;
      end if;
      if  TROUVE  then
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
      PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );				--| lot 35 : bornes lues par l'info du DOUBLET,
      PUT_LINE( "VAR" & tab & ANON & "_inf, " & CODI.T_ADR );				--| aux offsets du type du resultat (lieu-resultat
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

		---------------------------
    procedure	CODE_PREFIXE_TABLEAU_EVALUE
    is		---------------------------
	--| Lot 80 (dette D10, volet indexe / tranche) : A (I)'FIRST, A (I)'LAST, A (I)'LENGTH, S (L .. H)'LENGTH --
	--| prefixe de type tableau qui n'est ni un objet nomme ni un appel (tableau de tableaux, tranche).  Le
	--| prefixe est EVALUE (RM83 4.1.4) comme un operande : CODE_ARRAY_OPERAND laisse le doublet { donnees,
	--| info } ; les bornes sont lues dans l'info, a la disposition d'un descripteur (DESC_FST, DESC_LST),
	--| comme pour F (X)'RANGE (CODE_RANGE_ATTRIBUTE_BOUND).
      ARR	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, PREFIX_NAME ) );
      ANON	:constant STRING	:= "__PTE" & NEW_LABEL;
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
      DIM_K	: INTEGER		:= 1;
      NDIM	: NATURAL		:= 0;
      IDX_S	: SEQ_TYPE;
      IDX	: TREE;

      procedure	CHAMP	( OFS :NATURAL )
      is
      begin
        PUT_LINE( tab & "LID " & LVL_STR & ", " & ANON & "_inf," & INTEGER'IMAGE( OFS ) );
      end	CHAMP;
    begin
      if  ARR.TY /= DN_ARRAY  and then  ARR.TY /= DN_CONSTRAINED_ARRAY  then
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche non tableau, attribut " & CHN_ATTR );
        raise PROGRAM_ERROR;
      end if;

      IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;
      if  DIM_EXP /= TREE_VOID  then
        DIM_K := DI( SM_VALUE, DIM_EXP );
      end if;

      CODE_ARRAY_OPERAND( PREFIX_NAME, ANON, ARR );						-- @doublet du prefixe evalue
      PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );					-- @info
      PUT_LINE( "VAR" & tab & ANON & "_inf, " & CODI.T_ADR );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );

      if	   CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'I'  then				-- FIRST
        CHAMP( CODI.DESC_FST( DIM_K, NDIM ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'A'  then				-- LAST
        CHAMP( CODI.DESC_LST( DIM_K, NDIM ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'E'  then				-- LENGTH
        CHAMP( CODI.DESC_LST( DIM_K, NDIM ) );
        CHAMP( CODI.DESC_FST( DIM_K, NDIM ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );

      else
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche, attribut " & CHN_ATTR & " non gere (D10)" );
        raise PROGRAM_ERROR;
      end if;

    end	CODE_PREFIXE_TABLEAU_EVALUE;
	---------------------------

  begin
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL
      and then  CODI.EST_ACCES( CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) )
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID
      and then  CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) ) ).TY
		= DN_CONSTRAINED_ARRAY
      and then  ( CHN_ATTR = "FIRST"  or else  CHN_ATTR = "LAST"  or else  CHN_ATTR = "LENGTH" )
    then
	--| Lot 82 : F'FIRST, F rendant un acces a un tableau CONTRAINT (c38201a) : l'appel est evalue
	--| (RM83 4.1.4) puis jete ; les bornes sont celles du patron du designe (_A__desig, ou le type).
      declare
        DESIG	: TREE	:= CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) ) );
        NIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, DESIG ) );
        DIM_EXP	: TREE	:= D( AS_EXP, ATTRIBUTE );
        DIM	: INTEGER	:= 1;

        procedure	BORNE	( SUFFIXE :STRING )
        is
        begin
          PUT( tab & "LD" & tab & NIV & ", " );
          REGIONS_PATH( D( XD_SOURCE_NAME, DESIG ) );
          PUT_LINE( TYPE_INFO_STR( DESIG ) & SUFFIXE & IMAGE( DIM ) );
        end	BORNE;
      begin
        if  DIM_EXP /= TREE_VOID  then
          DIM := DI( SM_VALUE, DIM_EXP );
        end if;
        CODE_EXP( PREFIX_NAME );
        PUT_LINE( tab & "DROP" );
        if  CHN_ATTR = "FIRST"  then
          BORNE( "._FST_" );
        elsif  CHN_ATTR = "LAST"  then
          BORNE( "._LST_" );
        else
          BORNE( "._LST_" );
          BORNE( "._FST_" );
          PUT_LINE( tab & "SUB" );
          PUT_LINE( tab & "INC" );
          PUT_LINE( tab & "CLAMP0" );
        end if;
      end;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_FUNCTION_CALL
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID					--| lot 81 : F (X)'FIRST, F rendant un acces
    then												--| a un tableau (Q1b, c34007d) : chemin general
      CODE_FUNCTION_PREFIX_ATTRIBUTE;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_INDEXED  and then  CHN_ATTR'LENGTH = 11
      and then  CHN_ATTR = "CONSTRAINED"
    then											--| lot 33 : A (I)'CONSTRAINED
      CODE_CONSTRAINED;
      return;
    end if;

    if  ( PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE )
      and then  CHN_ATTR = "ADDRESS"
    then											--| lot 72 : A (I)'ADDRESS, A (L .. H)'ADDRESS
      CODE_ADDRESS;										--| (LRM 13.7.2 : adresse de tout objet)
      return;
    end if;

    if  PREFIX_NAME.TY = DN_INDEXED  and then  CHN_ATTR = "SIZE"  then				--| lot 80 : A (I)'SIZE ; le prefixe
      CODE_EXP( PREFIX_NAME );									--| est evalue (RM83 4.1.4 : index,
      PUT_LINE( tab & "DROP" );									--| controle ; c41403a)
      CODE_SIZE;
      return;
    end if;

    if  ( PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE )			--| lot 80 : A (I)'FIRST, S (L .. H)'LENGTH...
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID					--| lot 106 : pas A (I)'FIRST, A (I) acces a
    then												--| un tableau (Q1b, en-tete ; cd2a81a)
      CODE_PREFIXE_TABLEAU_EVALUE;
      return;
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
        elsif  FIXE_DYNAMIQUE  then									--| lot 92 : bornes dynamiques (c34004a)
	declare
	  FAIT	: BOOLEAN;
	begin
	  MANTISSE_DYNAMIQUE( DEFN_OU_VIDE( PREFIX_NAME ), D( SM_TYPE_SPEC, DEFN_OU_VIDE( PREFIX_NAME ) ), TRUE, FAIT );
	  if  not FAIT  then  CODE_FLOAT_LARGE;  end if;
	end;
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
        elsif  FIXE_DYNAMIQUE  then									--| lot 92 : bornes dynamiques (c34004a)
	declare
	  FAIT	: BOOLEAN;
	begin
	  MANTISSE_DYNAMIQUE( DEFN_OU_VIDE( PREFIX_NAME ), D( SM_TYPE_SPEC, DEFN_OU_VIDE( PREFIX_NAME ) ), FALSE, FAIT );
	  if  not FAIT  then  CODE_FLOAT_MANTISSA;  end if;
	end;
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
        GARDE_DU_MOT( CODI.MOT_FIRST );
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
        GARDE_DU_MOT( CODI.MOT_LAST );
        PUT_LINE( tab & "INC" );
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE );		--| lot 48 : LRM 3.5.5
      elsif  CHN_ATTR( 6 ) = 'E'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'e' );						-- SAFE_EMAX
        else CODE_FLOAT_EMAX;
        end if;
      elsif  CHN_ATTR( 6 ) = 'L'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'l' );						-- SAFE_LARGE
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 92 : FIXED'SAFE_LARGE plie
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 6 ) = 'S'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 's' );						-- SAFE_SMALL
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 92 : FIXED'SAFE_SMALL plie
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
