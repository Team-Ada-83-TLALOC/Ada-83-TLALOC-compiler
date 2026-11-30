------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with TEXT_IO; use TEXT_IO;

separate ( EXPANDER )

				-----------
	package body		EXPRESSIONS
				-----------
is


  package CODI	renames EXPANDER.UTILS;
  use CODI;

	--=====================================================================--
	--  Organisation (remaniement du 29 novembre 2026)                     --
	--                                                                     --
	--  Ce corps garde le NOYAU des expressions : aiguillage (CODE_EXP,    --
	--  CODE_NAME, CODE_EXP_EXP), noms (identificateurs, selection,        --
	--  tranche, .ALL), adresses, litteraux, formes de court-circuit.      --
	--  Le reste est reparti en paquetages internes a corps SEPARES, par   --
	--  categorie d'expressions ; chacun ne montre que sa specification :  --
	--                                                                     --
	--    ATTRIBUTS     attributs                                          --
	--    FIXES         arithmetique et valeurs statiques des types fixes  --
	--    CONTROLES     bornes discretes, controles, discriminants elabores--
	--    AGREGATS      agregats tableaux et records (etat encapsule)      --
	--    COMPOSITES    operandes et operateurs composites, copies         --
	--    CONVERSIONS   conversions, qualifications, appartenance          --
	--    APPELS        appels de fonctions et operateurs                  --
	--    ALLOCATEURS   allocateurs                                        --
	--                                                                     --
	--  plus CODE_INDEXED en sous-unite.  Les sous-programmes de la        --
	--  specification d'EXPRESSIONS portes par un paquetage interne y      --
	--  sont repris par un point d'entree d'une instruction (voir plus     --
	--  bas).  Toutes les specifications precedent les souches : chaque    --
	--  sous-unite voit les autres.                                        --
	--=====================================================================--


	-- Outils de tableaux du noyau, employes aussi par les sous-unites.
  function  PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE;
  procedure CHAMP_EN_TETE		( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING );
  function  CODE_INFO_ACCES		( ACC_EXP :TREE )				return LABEL_TYPE;
  function  COMP_SIZE_BITS		( T :TREE )					return INTEGER;		--| lot 53 : visible de CODE_INDEXED

			---------
  package			ATTRIBUTS
			---------
  is

    procedure CODE_ATTRIBUTE		( ATTRIBUTE :TREE );

  end	ATTRIBUTS;
	---------

			-----
  package			FIXES
			-----
  is

    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;
    procedure CODE_FIXED_MUL_DIV_CONVERSION ( CONVERSION : TREE );
    procedure EMIT_FIXED_RESCALE	( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT );
    function  TERME_SMALL		( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT;

  end	FIXES;
	-----

			---------
  package			CONTROLES
			---------
  is

    procedure CODE_DISCRETE_RANGE_BOUND	( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN );
    procedure CODE_RANGE_CHECK		( TYPE_SPEC :TREE );
    procedure CODE_ZERO_DIVIDE_CHECK;
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );
    procedure ELABORER_DISCRIMINANTS	( C :TREE );
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );

  end	CONTROLES;
	---------

			--------
  package			AGREGATS
			--------
  is

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_ARRAY_AGGREGATE_OPERAND	( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );
    procedure BORNES_CHOIX		( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN );
    function  NB_DIMENSIONS_DE		( T :TREE )		return NATURAL;

  end	AGREGATS;
	--------

			----------
  package			COMPOSITES
			----------
  is

    procedure CODE_ARRAY_OPERAND	( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE );
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING );
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE );
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );
    procedure CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING );
    function  INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN;
    procedure CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE );

  end	COMPOSITES;
	----------

			-----------
  package			CONVERSIONS
			-----------
  is

    procedure CODE_CONVERSION		( CONVERSION :TREE );
    procedure CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
					  DOUBLET_GARANTI :BOOLEAN := FALSE );
    procedure CODE_QUALIFIED		( QUALIFIED :TREE );
    procedure CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP :TREE );
    procedure CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP :TREE );

  end	CONVERSIONS;
	-----------

			------
  package			APPELS
			------
  is

    procedure CODE_FUNCTION_CALL	( FUNCTION_CALL :TREE );
    procedure PREPARE_FUNCTION_RESULT_PLACE	( FUNC_DEF, CALL_NODE :TREE );

  end	APPELS;
	------

			-----------
  package			ALLOCATEURS
			-----------
  is

    procedure CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE );
    procedure CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE );

  end	ALLOCATEURS;
	-----------


  package	body ATTRIBUTS	is separate;
  package	body FIXES	is separate;
  package	body CONTROLES	is separate;
  package	body AGREGATS	is separate;
  package	body COMPOSITES	is separate;
  package	body CONVERSIONS	is separate;
  package	body APPELS	is separate;
  package	body ALLOCATEURS	is separate;

  procedure CODE_INDEXED		( INDEXED :TREE ) is separate;


	--=====================================================================--
	--  Points d'entree : sous-programmes de la specification d'EXPRESSIONS  --
	--  dont le corps est dans un paquetage interne (l'Ada 83 n'a pas de   --
	--  renommage tenant lieu de corps).  Une instruction chacun.          --
	--=====================================================================--


	-- FIXES

			-----------------------
  procedure		CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE )
  is			-----------------------
  begin
    FIXES.CODE_STATIC_FIXED_VALUE( VALUE, FIXED_TYPE, BORNE_DE_TYPE );
  end	CODE_STATIC_FIXED_VALUE;

			--------------------
  function		VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )	return TREE
  is			--------------------
  begin
    return  FIXES.VALEUR_FIXE_STATIQUE( EXP, FIXED_TYPE );
  end	VALEUR_FIXE_STATIQUE;


	-- CONTROLES

			-------------------------
  procedure		CODE_DISCRETE_RANGE_BOUND	( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN )
  is			-------------------------
  begin
    CONTROLES.CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST );
  end	CODE_DISCRETE_RANGE_BOUND;

			----------------
  procedure		CODE_RANGE_CHECK	( TYPE_SPEC :TREE )
  is			----------------
  begin
    CONTROLES.CODE_RANGE_CHECK( TYPE_SPEC );
  end	CODE_RANGE_CHECK;

			----------------------
  procedure		CODE_ZERO_DIVIDE_CHECK
  is			----------------------
  begin
    CONTROLES.CODE_ZERO_DIVIDE_CHECK;
  end	CODE_ZERO_DIVIDE_CHECK;

			--------------------------
  procedure		CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
						  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
						  DISCRET :BOOLEAN := FALSE;
						  OCTETS_PERMIS :BOOLEAN := FALSE )
  is			--------------------------
  begin
    CONTROLES.CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE, EXCEPTION_LBL, DISCRET, OCTETS_PERMIS );
  end	CODE_CONTROLE_TYPE_DE_BASE;

			----------------------
  procedure		ELABORER_DISCRIMINANTS	( C :TREE )
  is			----------------------
  begin
    CONTROLES.ELABORER_DISCRIMINANTS( C );
  end	ELABORER_DISCRIMINANTS;

			------------------------
  procedure		CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE )
  is			------------------------
  begin
    CONTROLES.CODE_VALEUR_DISCRIMINANT( C, ACCES, DISCR_ID, EXP );
  end	CODE_VALEUR_DISCRIMINANT;


	-- AGREGATS

			--------------
  procedure		CODE_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE;
						  DST_SLICE_RANGE :TREE := TREE_VOID )
  is			--------------
  begin
    AGREGATS.CODE_AGGREGATE( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE );
  end	CODE_AGGREGATE;

			------------------------------
  procedure		CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING )
  is			------------------------------
  begin
    AGREGATS.CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGG, ARR_TYPE, DATA_VAR, FST_VAR, LST_VAR, PAS_VAR );
  end	CODE_AGREGAT_TABLEAU_DYNAMIQUE;

			-------------------------------
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE )
  is			-------------------------------
  begin
    AGREGATS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, VALEUR );
  end	CODE_VALEUR_COMPOSANT_DYNAMIQUE;

			------------
  procedure		BORNES_CHOIX	( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN )
  is			------------
  begin
    AGREGATS.BORNES_CHOIX( CH, BAS, HAUT, OK );
  end	BORNES_CHOIX;


	-- COMPOSITES

			------------------
  procedure		CODE_ARRAY_OPERAND	( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
						  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
  is			------------------
  begin
    COMPOSITES.CODE_ARRAY_OPERAND( E, ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );
  end	CODE_ARRAY_OPERAND;

			--------------------
  procedure		CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
						  A_CELL, B_CELL :STRING := "" )
  is			--------------------
  begin
    COMPOSITES.CODE_RECORD_EQUALITY( OP_STR, PRM_1, PRM_2, CONTEXT_TYPE, A_CELL, B_CELL );
  end	CODE_RECORD_EQUALITY;

			----------------------
  procedure		CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING )
  is			----------------------
  begin
    COMPOSITES.CODE_DOUBLET_DYNAMIQUE( SELECTED, ANON );
  end	CODE_DOUBLET_DYNAMIQUE;

			---------------------------
  procedure		CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE )
  is			---------------------------
  begin
    COMPOSITES.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, REC_TYPE );
  end	CODE_COPIE_RECORD_DYNAMIQUE;

			------------------
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I );
  end	CODE_COPIE_TABLEAU;

			-------------------
  procedure		CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING )
  is			-------------------
  begin
    COMPOSITES.CODE_INFO_COMPOSANT( E, ANON );
  end	CODE_INFO_COMPOSANT;

			-------------------------
  function		INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN
  is			-------------------------
  begin
    return  COMPOSITES.INFO_COMPOSANT_DISPONIBLE( E );
  end	INFO_COMPOSANT_DISPONIBLE;

			------------------------
  procedure		CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE )
  is			------------------------
  begin
    COMPOSITES.CODE_AFFECTATION_EN_TETE( DST_ALL, SRC_EXP );
  end	CODE_AFFECTATION_EN_TETE;


	-- CONVERSIONS

			---------------------------
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
						  DOUBLET_GARANTI :BOOLEAN := FALSE )
  is			---------------------------
  begin
    CONVERSIONS.CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE, DOUBLET_GARANTI );
  end	CONTROLE_CONVERSION_TABLEAU;

				--^^^^^^^^--
  procedure			  CODE_EXP		( EXP :TREE )
  is				------------
  begin
    if EXP.TY in CLASS_NAME  then
      CODE_NAME( EXP );

    elsif  EXP.TY in CLASS_EXP_EXP  then
      CODE_EXP_EXP( EXP );

    else
      TROU( "CODE_EXP", EXP );
    end if;

  end	CODE_EXP;
	--------


				---------
  procedure			CODE_NAME			( NAME : TREE )
  is				---------

			---------------
    procedure		CODE_DESIGNATOR		( DESIGNATOR : TREE )
    is			---------------

		--------------
      procedure	CODE_USED_NAME		( USED_NAME :TREE )
      is		--------------

      begin

        if USED_NAME.TY = DN_USED_OP  then
	CODE_USED_OP( USED_NAME );

        elsif USED_NAME.TY = DN_USED_NAME_ID  then
	CODE_USED_NAME_ID( USED_NAME );

        else
	TROU( "CODE_USED_NAME", USED_NAME );
        end if;

      end CODE_USED_NAME;
	--------------

		----------------
      procedure	CODE_USED_OBJECT		( USED_OBJECT :TREE )
      is		----------------
      begin

        if USED_OBJECT.TY = DN_USED_CHAR  then
	CODE_USED_CHAR( USED_OBJECT );

        elsif USED_OBJECT.TY = DN_USED_OBJECT_ID  then
	CODE_USED_OBJECT_ID( USED_OBJECT );

        else
	TROU( "CODE_USED_OBJECT", USED_OBJECT );
        end if;

      end CODE_USED_OBJECT;
	----------------

    begin
      if  DESIGNATOR.TY in CLASS_USED_NAME  then
        CODE_USED_NAME(  NAME );

      elsif  DESIGNATOR.TY in CLASS_USED_OBJECT  then
        CODE_USED_OBJECT( NAME );

      else
        TROU( "CODE_DESIGNATOR", DESIGNATOR );
      end if;

    end	CODE_DESIGNATOR;
	---------------


			-------------
    procedure		CODE_NAME_EXP		( NAME_EXP :TREE )
    is			-------------

		-------------
      procedure	CODE_NAME_VAL		( NAME_VAL : TREE )
      is		-------------

      begin
        if  NAME_VAL.TY = DN_SELECTED  then
	CODE_SELECTED( NAME_VAL );

        elsif  NAME_VAL.TY = DN_ATTRIBUTE  then
	ATTRIBUTS.CODE_ATTRIBUTE( NAME_VAL );

        elsif  NAME_VAL.TY = DN_FUNCTION_CALL  then
	APPELS.CODE_FUNCTION_CALL( NAME_VAL );

        else
	TROU( "CODE_NAME_VAL", NAME_VAL );
        end if;

      end CODE_NAME_VAL;
	-------------


    begin
      if  NAME_EXP.TY in CLASS_NAME_VAL  then
        CODE_NAME_VAL(  NAME_EXP );

      elsif NAME_EXP.TY = DN_ALL  then
        CODE_ALL( NAME_EXP );

      elsif  NAME_EXP.TY = DN_INDEXED  then
        CODE_INDEXED( NAME_EXP );									-- LAISSE UNE ADRESSE
        if  FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ).TY in CLASS_SCALAR					--| lot 50 : vue pleine (composant prive
	or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) )				--| scalaire, c61010a) ; composant d'acces :
        then											--| sa VALEUR (A(I)(J), A(I).all, X := A(I))
	PUT_LINE( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) ) );
        end if;

      elsif  NAME_EXP.TY = DN_SLICE  then
			--| Segfault 0x46ff17 (ERR_PHASE sur null_prog, TO_CHN_L187 d'idl.adb,
			--| 03/08) : une tranche en position de VALEUR (ici l'actual d'une
			--| instance UNCHECKED_CONVERSION, DN_CONVERSION sur tranche) passait
			--| par le mode destination -- @data, LEN, DEUX valeurs -- et l'appel
			--| partait avec un push de trop : -S_ofs recevait LEN (=24) et le
			--| La du corps synthetise le dereferencait.  CODE_EXP est un
			--| producteur de VALEUR : une tranche y suit la regle n 112
			--| (@doublet, mode source), comme aux quatre sites qui contournaient
			--| deja ce defaut (return, init d'objet, actual nu, alias).  Les
			--| consommateurs de @data+LEN appellent tous CODE_SLICE directement
			--| (IS_DESTINATION => TRUE explicite) : inchanges.
        CODE_SLICE( NAME_EXP, IS_DESTINATION => FALSE );

      else
        TROU( "CODE_NAME_EXP", NAME_EXP );
      end if;

    end	CODE_NAME_EXP;
	-------------

  begin
    if  NAME.TY in CLASS_DESIGNATOR  then
      CODE_DESIGNATOR(  NAME );

    elsif  NAME.TY in CLASS_NAME_EXP  then
      CODE_NAME_EXP( NAME );

    else
      TROU( "CODE_NAME", NAME );
    end if;

  end	CODE_NAME;
	---------


				------------
  procedure			CODE_EXP_EXP		( EXP_EXP :TREE; TYPE_SPEC_HINT :TREE := TREE_VOID )
  is				------------

			------------
    procedure		CODE_EXP_VAL		( EXP_VAL :TREE )
    is			------------

		----------------
      procedure	CODE_EXP_VAL_EXP		( EXP_VAL_EXP :TREE )
      is		----------------

		--------------
        procedure	CODE_QUAL_CONV	( QUAL_CONV :TREE )
        is	--------------

        begin

	if  QUAL_CONV.TY = DN_CONVERSION  then
	  CONVERSIONS.CODE_CONVERSION( QUAL_CONV );

	elsif  QUAL_CONV.TY = DN_QUALIFIED  then
	  CONVERSIONS.CODE_QUALIFIED( QUAL_CONV );

	else
	  TROU( "CODE_QUAL_CONV", QUAL_CONV );
	end if;

        end	CODE_QUAL_CONV;
		--------------


		---------------
        procedure	CODE_MEMBERSHIP	( MEMBERSHIP :TREE )
        is	---------------

        begin
	if  MEMBERSHIP.TY = DN_RANGE_MEMBERSHIP  then
	  CONVERSIONS.CODE_RANGE_MEMBERSHIP( MEMBERSHIP );

	elsif  MEMBERSHIP.TY = DN_TYPE_MEMBERSHIP  then
	  CONVERSIONS.CODE_TYPE_MEMBERSHIP( MEMBERSHIP );

	else
	  TROU( "CODE_MEMBERSHIP", MEMBERSHIP );
	end if;

        end	CODE_MEMBERSHIP;
		---------------

      begin
        if EXP_VAL_EXP.TY in CLASS_QUAL_CONV then
	CODE_QUAL_CONV( EXP_VAL_EXP );

        elsif EXP_VAL_EXP.TY in CLASS_MEMBERSHIP then
	CODE_MEMBERSHIP( EXP_VAL_EXP );

        elsif EXP_VAL_EXP.TY = DN_PARENTHESIZED then
	CODE_PARENTHESIZED( EXP_VAL_EXP );

        else
	TROU( "CODE_EXP_VAL_EXP", EXP_VAL_EXP );
        end if;

      end	CODE_EXP_VAL_EXP;
	----------------

    begin
      if  EXP_VAL.TY in CLASS_EXP_VAL_EXP  then
        CODE_EXP_VAL_EXP( EXP_VAL );

      elsif  EXP_VAL.TY = DN_NUMERIC_LITERAL then
        CODE_NUMERIC_LITERAL( EXP_VAL );

      elsif EXP_VAL.TY = DN_NULL_ACCESS  then
        CODE_NULL_ACCESS( EXP_VAL );

      elsif  EXP_VAL.TY = DN_SHORT_CIRCUIT  then
        CODE_SHORT_CIRCUIT( EXP_VAL );

      else
        TROU( "CODE_EXP_VAL", EXP_VAL );
      end if;

    end	CODE_EXP_VAL;
	------------


			------------
    procedure		CODE_AGG_EXP		( AGG_EXP, TYPE_SPEC_HINT :TREE )
    is			------------
    begin
      if AGG_EXP.TY = DN_AGGREGATE  then
        CODE_AGGREGATE( AGG_EXP, TYPE_SPEC_HINT );

      elsif AGG_EXP.TY = DN_STRING_LITERAL  then
			--| Segfault RETMICRO1/RETSLICE (BUF(1..9) := "NULL_PROG", 03/08) :
			--| CODE_EXP d'un litteral emettait la constante STR SANS RIEN
			--| EMPILER -- tous les sites qui marchent (operande, actuel, init,
			--| qualifie, branches litteral des affectations objet et indexee)
			--| contournent CODE_EXP avec leur propre STR+LCA ; seule
			--| l'affectation a destination TRANCHE tombait ici via
			--| CODE_COMPOSITE_DATA_ADDRESS, et son BLKMOV partait sans source.
			--| CODE_EXP est un producteur de VALEUR : le litteral rejoint la
			--| regle n 112 en poussant son @doublet STATIQUE (LCA .data_ptr) ;
			--| l'extraction (La) est chez CODE_COMPOSITE_DATA_ADDRESS, amendee
			--| dans le meme commit.
        declare
          ANON	:constant STRING	:= ANONYMOUS_NAME_AT( AGG_EXP );
        begin
          CODE_STRING_LITERAL( AGG_EXP, ANON );
          PUT_LINE( tab & "LCA" & tab & ANON & ".data_ptr" );					-- @doublet statique du litteral
        end;

      else
        TROU( "CODE_AGG_EXP", AGG_EXP );
      end if;

    end	CODE_AGG_EXP;
	------------

  begin
    if EXP_EXP.TY in CLASS_EXP_VAL  then
      CODE_EXP_VAL ( EXP_EXP );

    elsif EXP_EXP.TY in CLASS_AGG_EXP  then
      CODE_AGG_EXP( EXP_EXP, TYPE_SPEC_HINT );

    elsif EXP_EXP.TY = DN_QUALIFIED_ALLOCATOR  then
      ALLOCATEURS.CODE_QUALIFIED_ALLOCATOR( EXP_EXP );

    elsif EXP_EXP.TY = DN_SUBTYPE_ALLOCATOR  then
      ALLOCATEURS.CODE_SUBTYPE_ALLOCATOR( EXP_EXP );

    else
      TROU( "CODE_EXP_EXP", EXP_EXP );
    end if;

  end	CODE_EXP_EXP;
	------------


				------------
  procedure			CODE_USED_OP		( USED_OP :TREE )
  is				------------
    DEFN		: TREE		:= D( SM_DEFN, USED_OP ) ;
    SYM		: TREE		:= D( LX_SYMREP, DEFN );

  begin
    TROU( "CODE_USED_OP " & PRINT_NAME( SYM ) );

  end	CODE_USED_OP;
	------------


				-----------------
  procedure			CODE_USED_NAME_ID		( USED_NAME_ID :TREE )
  is				-----------------
  begin
    declare
      DEFN	: TREE	:= D( SM_DEFN,   USED_NAME_ID );
      SYMREP	: TREE	:= D( LX_SYMREP, USED_NAME_ID );

    begin
      if DEFN.TY = DN_EXCEPTION_ID then
        null;	-- INTENTIONNEL : nom d'exception employe comme NOM --
		-- rien a emettre ici, les usages porteurs (raise nomme,
		-- choix de handler) passent par EXCEPTION_ID_OF.

      elsif DEFN.TY = DN_PACKAGE_ID then
        if not DB( CD_COMPILED, DEFN ) then
	declare
	  PACKAGE_SPEC	: TREE	:= D( SM_SPEC, DEFN );
	begin
	  PUT_LINE( "; RFP" & PRINT_NAME( SYMREP ) );
	  DB( CD_COMPILED, DEFN, TRUE );
	  DECLARATIONS.CODE_DECL_S( D( AS_DECL_S1, PACKAGE_SPEC ) );
	end;
        end if;

      elsif DEFN.TY = DN_PROCEDURE_ID then
        if not DB( CD_COMPILED, DEFN ) then
	declare
	  PROC_LBL	:constant STRING	:= NEW_LABEL;
	begin
	  DI  ( CD_LEVEL,	   DEFN, 1 );
	  DI  ( CD_PARAM_SIZE, DEFN, 0 );
	  DB  ( CD_COMPILED,   DEFN, TRUE );
	end;
        end if;

      else
        TROU( "CODE_USED_NAME_ID", DEFN );
      end if;
    end;

  end	CODE_USED_NAME_ID;
	-----------------


				--------------
  procedure			CODE_USED_CHAR		( USED_CHAR :TREE )
  is				--------------
  begin
    PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, USED_CHAR ) ) );

  end	CODE_USED_CHAR;
	--------------


				-------------------
  procedure			CODE_USED_OBJECT_ID		( USED_OBJECT_ID :TREE )
  is				-------------------

    DEFN		: TREE		:= D( SM_DEFN, USED_OBJECT_ID ) ;

  begin
    case DEFN.TY is

    when DN_CONSTANT_ID | DN_VARIABLE_ID	=> CODE_VC_ID( DEFN );

    when DN_ITERATION_ID			=>
      declare
        ITERATION_ID	: TREE		renames DEFN;
        ITERATION_ID_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ITERATION_ID ) );
        ITERATION_ID_TAG	: LABEL_TYPE	:= LABEL_TYPE( DI( CD_OFFSET, ITERATION_ID ) );
        ITERATION_ID_VARSTR	:constant STRING	:= ITERATION_ID_STR & LABEL_STR( ITERATION_ID_TAG ) & "_disp";

      begin
        PUT_LINE( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, ITERATION_ID ) )
		& INTEGER'IMAGE( DI( CD_LEVEL, ITERATION_ID ) ) & ',' & tab & ITERATION_ID_VARSTR );
      end;

    when DN_ENUMERATION_ID | DN_CHARACTER_ID	=> PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, DEFN ) ) );

    when DN_IN_ID | DN_IN_OUT_ID		=>
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( DEFN );

      elsif  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) )  then
        PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );

        PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );

        if  DEFN.TY = DN_IN_ID  then
	PUT_LINE( tab & "LA ," & tab & '-'
	  & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__inadr_ofs" );
        else
	PUT_LINE( tab & "LA ," & tab & '-'
	  & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__outadr_ofs" );
        end if;
        PUT_LINE( tab & "CALLI" );

        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
        PUT_LINE( tab & "LA ," & tab & '-'
	& PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__ld_ofs" );
        PUT_LINE( tab & "CALLI" );

      else
        LOAD_MEM( DEFN );
      end if;

    when DN_OUT_ID				=>
			--| Chantier C3 (recensement 28/07, 2 traversees types_decls ;
			--| temoin OUT_RD1) : RELECTURE d'un out apres ecriture, toleree
			--| par le front-end (illegale en Ada 83 strict, LRM 6.2 -- le
			--| corpus en vit).  Protocole n 91/94 : le slot d'un out scalaire
			--| contient l'ADRESSE de la valeur, exactement comme in out --
			--| MEME chemin, LOAD_MEM (qui traite deja CLASS_PARAM_NAME).
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( DEFN );
      else
	TROU( "CODE_USED_OBJECT_ID lecture d'un OUT en corps generique", DEFN );				--| C3 : zero traversee observee en corps
												--| generique, on ne benit pas (n 122)
      end if;

    when DN_NUMBER_ID			=>
      if  VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ) /= TREE_VOID  then	--| lot 42 : nombre nomme reel en contexte
        CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ),	--| fixe (SM_EXP_TYPE = type du contexte,
			   FULL_TYPE_VIEW( D( SM_EXP_TYPE, USED_OBJECT_ID ) ) );			--| pose par RESOLVE_EXP comme pour un
      else											--| litteral)
	CODE_EXP( D( SM_INIT_EXP, DEFN ) );
      end if;

    when DN_DISCRIMINANT_ID			=>
	--| Option B : discriminant lu dans l'OBJET RECORD COURANT (bornes d'un
	--| composant dynamique, valeur par defaut d'un composant) -- l'adresse de
	--| l'objet est dans la variable de cadre posee par POSER_REC_COURANT.
	if  CODI.REC_COURANT_LEN = 0  then
	  TROU( "CODE_USED_OBJECT_ID discriminant hors objet record courant", DEFN );
	else
	  PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DEFN ) ) & tab & IMAGE( CODI.REC_COURANT_LVL ) & ", "
		& CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN ) & ", " );
	  REGIONS_PATH( DEFN );
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
	end if;

    when others => PUT_LINE( "; CODE_USED_OBJECT_ID : " & NODE_NAME'IMAGE( DEFN.TY ) & " pas gere !" );
	raise PROGRAM_ERROR;
    end case;

  end	CODE_USED_OBJECT_ID;
	-------------------


		--=====================================================================--
		--  Q1b : objet designe par un acces a tableau NON contraint.  Le tas  --
		--  porte [ bloc info (SIZ COMP_SIZ FST LST ...) | bourrage ][ donnees ]--
		--  la valeur d'acces est l'@donnees, l'@info = @donnees - H.          --
		--=====================================================================--

			---------------------
    function		PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE
    is			---------------------
	-- Expression qui donne la valeur d'acces quand NAME designe un objet
	-- a en-tete : NAME.all, ou NAME lui-meme (dereference IMPLICITE de
	-- X(I), X(L..H), X'FIRST...).  TREE_VOID sinon.
    begin
      if  NAME.TY = DN_ALL  then
        if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, NAME ) ) )  then
	return D( AS_NAME, NAME );
        end if;
      end if;
      if  IMPLICITE
        and then  ( NAME.TY = DN_USED_OBJECT_ID  or else  NAME.TY = DN_SELECTED
		or else  NAME.TY = DN_INDEXED  or else  NAME.TY = DN_FUNCTION_CALL
		or else  NAME.TY = DN_ALL )
        and then  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, NAME ) )
      then
        return NAME;
      end if;
      return TREE_VOID;
    end	PREFIXE_ACCES_TABLEAU;
	---------------------


			---------------
    function		CODE_INFO_ACCES	( ACC_EXP :TREE )	return LABEL_TYPE
    is			---------------
	-- Evalue la valeur d'acces, leve CONSTRAINT_ERROR si null (LRM 4.1),
	-- range l'@info dans __INF<n> (cadre courant) et laisse l'@donnees en
	-- sommet de pile.  Rend n.
      N		: LABEL_TYPE	:= NEW_LABEL;
      ARR		: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
    begin
      PUT_LINE( "VAR __INF" & LABEL_STR( N ) & ", Q" );
      CODE_EXP( ACC_EXP );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "0" );								-- 64 bits : BT/BF ne testent que l'octet bas
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );					-- acces null
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( ARR ) ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __INF" & LABEL_STR( N ) );
      return N;
    end	CODE_INFO_ACCES;
	---------------


			--------------
    procedure		CHAMP_EN_TETE	( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING )
    is			--------------
	-- Empile le champ D (FST_k, LST_k, SIZ_k, COMP_SIZ, ou SIZ = deplacement 0)
	-- du bloc info pointe par __INF<n>, aux deplacements du type de base.
    begin
      PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __INF" & LABEL_STR( N ) & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_EN_TETE;
	-------------


				--------
  procedure			CODE_ALL			( ADA_ALL :TREE )
  is				--------
    DESIG_TYPE	: TREE	:= D( SM_EXP_TYPE, ADA_ALL );
  begin
    CODE_OBJECT_ADDRESS( ADA_ALL );

    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
    end loop;

    if  DESIG_TYPE.TY in CLASS_SCALAR  or else CODI.EST_ACCES( DESIG_TYPE )  then
      PUT_LINE( tab & OPER_LOAD_STR( DESIG_TYPE ) );
    end if;

  end	CODE_ALL;
	--------


		--------------
    function	COMP_SIZE_BITS	( T : TREE )	return INTEGER
    is		--------------
      E	: TREE	:= CODI.FULL_TYPE_VIEW( T );

		-----------
      function	TAILLE_BASE	( C : TREE )	return INTEGER				--| lot 49 : taille statique de la
      is		-----------								--| base d'un record contraint, 0 sinon
        B	: TREE	:= C;
      begin
        while  B.TY = DN_CONSTRAINED_RECORD  loop
	B := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
        end loop;
        if  B.TY /= DN_RECORD  or else  D( CD_IMPL_SIZE, B ) = TREE_VOID  then
	return  0;
        end if;
        return  DI( CD_IMPL_SIZE, B );
      end	TAILLE_BASE;
		-----------
    begin
      if  CODI.EST_ACCES( E )  then
        return CODI.ADDR_SIZE * CODI.STORAGE_UNIT;

      elsif  E.TY = DN_FLOAT  then
        return CODI.ADDR_SIZE * CODI.STORAGE_UNIT;

      elsif  E.TY = DN_CONSTRAINED_RECORD  and then  TAILLE_BASE( E ) > 0  then
			--| Lot 49 : composant record contraint -- la place est celle de
			--| la BASE (disposition additive, toutes variantes ; meme regle que
			--| TYPE_SIZE_BITS de l'elaboration des tableaux, _COMP_SIZ).  La
			--| taille du sous-type contraint a variantes valait 1 octet : pas
			--| d'agregat faux (tableau de CONS (-6), c37213e).
        return  ( ( TAILLE_BASE( E ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;

      else
        -- CD_IMPL_SIZE est la taille minimale en BITS posee par le front-end
        -- (1 pour BOOLEAN, 3 pour un enumere a 7 valeurs...).  La convention
        -- de stockage TLALOC est l'octet (piege n 10) : arrondir.
        declare
	RAW : INTEGER := DI( CD_IMPL_SIZE, E );
        begin
	return ( ( RAW + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;
        end;
      end if;

    end	COMP_SIZE_BITS;
	--------------


				----------
  procedure			CODE_SLICE		( SLICE :TREE; IS_DESTINATION :BOOLEAN := TRUE )
  is				----------
    NAME			: TREE	:= D( AS_NAME, SLICE );
    DISCRETE_RANGE		: TREE	:= D( AS_DISCRETE_RANGE, SLICE );
    SLICE_TYPE		: TREE	:= D( SM_EXP_TYPE, SLICE );
    SLICE_ARRAY_TYPE	: TREE	:= SLICE_TYPE;
    SLICE_COMP_TYPE		: TREE;
    COMP_SIZE		: INTEGER;

		----------------
    function	OBJET_DU_PREFIXE	return TREE					--| lot 59 : objet designe par un nom simple
    is		----------------					--| ou par un nom etendu (P.V), sinon vide
    begin
      if  NAME.TY = DN_USED_OBJECT_ID  then
        return  D( SM_DEFN, NAME );
      elsif  NAME.TY = DN_SELECTED
        and then  ( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_VARIABLE_ID
		  or else  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_CONSTANT_ID )
      then
        return  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) );
      end if;
      return  TREE_VOID;
    end	OBJET_DU_PREFIXE;
	----------------

		------------------
    function	NOM_ETENDU_D_OBJET	return BOOLEAN
    is		------------------
    begin
      return  NAME.TY = DN_SELECTED  and then  OBJET_DU_PREFIXE /= TREE_VOID;
    end	NOM_ETENDU_D_OBJET;
	------------------

  begin
    -- Une tranche d'un tableau contraint a souvent pour SM_EXP_TYPE un
    -- DN_CONSTRAINED_ARRAY. Le type composant est alors porte par le
    -- DN_ARRAY de base, pas directement par le subtype contraint.
    if  SLICE_ARRAY_TYPE.TY = DN_CONSTRAINED_ARRAY  then
      SLICE_ARRAY_TYPE := D( SM_BASE_TYPE, SLICE_ARRAY_TYPE );
    end if;

    SLICE_COMP_TYPE := D( SM_COMP_TYPE, SLICE_ARRAY_TYPE );
    COMP_SIZE := COMP_SIZE_BITS( SLICE_COMP_TYPE );

    if  PREFIXE_ACCES_TABLEAU( NAME ) /= TREE_VOID  then					--| Q1b : X(L..H), X.all(L..H) --
      declare										--| FIRST(prefixe) lu dans l'en-tete
        ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( NAME );
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );				-- @donnees en sommet
        VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.2 : tranche NON vide
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );						-- dans les bornes du prefixe
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & VIDE );
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "FST_1" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "LST_1" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end if;
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
        CHAMP_EN_TETE( INF, ARR, "FST_1" );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  CODI.EST_SELECTION_DYNAMIQUE( NAME )  then						--| option B : R.A(L..H), A dynamique --
      declare										--| FIRST(prefixe) lu dans le descripteur
        DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & DESC & ", Q" );
        CODE_SELECTED( NAME, IS_SOURCE => FALSE );						-- @descripteur
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
        CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );			-- @data du composant
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );						-- FIRST(tranche)
        PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) ) /= TREE_VOID
	and then  TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) ).TY = DN_CONSTRAINED_ARRAY  then
			--| Lot 59 : dereference IMPLICITE d'un acces a tableau CONTRAINT (P (L .. H), F (X) (L .. H),
			--| F rendant un acces ; c41203a) : pas d'en-tete (Q1b ne vaut que pour le non contraint),
			--| valeur d'acces = @donnees ; FST(prefixe) par les sous-types d'indice du designe, comme
			--| la branche DN_ALL ci-dessous.  Acces null : CONSTRAINT_ERROR (LRM 4.1).
      declare
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
        IDX	: TREE;
      begin
        CODE_EXP( NAME );									-- @donnees du designe
        if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
        POP( IDX_S, IDX );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );				-- FIRST(prefixe)
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
    elsif  NAME.TY = DN_SELECTED  and then  not NOM_ETENDU_D_OBJET  then
      CODE_SELECTED( NAME );							-- @data de la BASE du composant

      declare
        SEL_DESIGNATOR	: TREE	:= D( AS_DESIGNATOR, NAME );
        SEL_DEFN		: TREE	:= D( SM_DEFN, SEL_DESIGNATOR );
      begin
        if  SEL_DEFN.TY = DN_COMPONENT_ID
        and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ).TY = DN_CONSTRAINED_ARRAY
        then
	-- Temoin REC_ARR_TEST test 37 (aout 2026) : recaler sur la borne basse de la
	-- tranche, meme arithmetique que la branche DN_USED_OBJECT_ID ci-dessous :
	-- @data + (FIRST(tranche) - FIRST(prefixe)) * comp_size.  FIRST(prefixe) est
	-- LU au bloc info ELABORE du composant (_<comp>__type anonyme du correctif
	-- record, _<TYPE> nomme) -- aucune re-evaluation d'expression de borne.
	-- Autres formes selectionnees (nom etendu PACK.OBJ(..)) : comportement
	-- historique conserve tel quel.
	  declare
	    PFX_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );
	    PFX_NAME	: TREE	:= D( XD_SOURCE_NAME, PFX_TYPE );
	    IS_ANON	: BOOLEAN	:= D( SM_TYPE_SPEC, PFX_NAME ) /= PFX_TYPE;
	    TYPE_LVL	: INTEGER	:= DI( CD_LEVEL, PFX_TYPE );
	  begin
	    CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );				-- FIRST(tranche)

	    PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );		-- FIRST(prefixe)
	    if  IS_ANON  then
	      REGIONS_PATH( SEL_DEFN );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type._FST_1" );
	    else
	      REGIONS_PATH( PFX_NAME );
	      PUT_LINE( TYPE_INFO_STR( PFX_TYPE ) & "._FST_1" );
	    end if;

	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "MUL" );
	    PUT_LINE( tab & "ADD" );
	  end;
        end if;
      end;

    elsif  NAME.TY = DN_USED_OBJECT_ID  or else  NOM_ETENDU_D_OBJET  then				--| lot 59 : P.V (L .. H), nom etendu d'un
      declare										--| objet (c41203a) : comme le nom simple
        DEFN		: TREE		:= OBJET_DU_PREFIXE;
        DEFN_LVL		: INTEGER		:= DI( CD_LEVEL, DEFN );
        DEFN_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
        PREFIX_ARRAY_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );

		---------------------
        procedure	PUT_PREFIX_TYPE_FIELD	( FIELD : STRING )
        is	---------------------

	TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, PREFIX_ARRAY_TYPE );
	TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_ARRAY_TYPE );
        begin
	CODI.REGIONS_PATH( TYPE_NAME );
	PUT( TYPE_NAME_STR & FIELD );

        end	PUT_PREFIX_TYPE_FIELD;
		---------------------

      begin
        if  PREFIX_ARRAY_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	PREFIX_ARRAY_TYPE := D( SM_BASE_TYPE, PREFIX_ARRAY_TYPE );
        end if;

        -- Adresse de début des données du tableau préfixe.
        if  DEFN.TY in CLASS_PARAM_NAME  then
	-- Paramètre composite : le slot -MSG_ofs contient l'adresse du doublet.
	-- On charge le data_ptr, offset 0 du doublet.
	PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", , 0" );

        else
	-- Variable tableau autonome : _disp contient directement data_ptr.
	PUT( tab & "LA " & IMAGE( DEFN_LVL ) & ", " );
	REGIONS_PATH( DEFN );
	PUT_LINE( DEFN_STR & "_disp" );

        end if;

        -- Offset de la borne inférieure de la slice :
        -- @data + (FIRST(slice) - FIRST(prefix)) * component_size
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );

        if  DEFN.TY in CLASS_PARAM_NAME  then
	-- Paramètre composite : use_info_ptr est à l'offset 8 du doublet.
	PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT( tab & "LD" & tab & ", " );
	PUT_PREFIX_TYPE_FIELD( ".FST_1" );
	NEW_LINE;

        else
	-- Variable autonome : __u contient use_info_ptr.
	PUT( tab & "LID " & IMAGE( DEFN_LVL ) & ", " );
	REGIONS_PATH( DEFN );
	PUT( DEFN_STR & "__u" & ", " );
	PUT_PREFIX_TYPE_FIELD( ".FST_1" );
	NEW_LINE;
        end if;

        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  ( NAME.TY = DN_INDEXED  or else  NAME.TY = DN_ALL )
	and then  D( SM_EXP_TYPE, NAME ).TY = DN_CONSTRAINED_ARRAY  then
			--| Chantier C6 v2 (NOTE validee + C6_decisions + correctif CD_LEVEL
			--| du 30/07).  UN idiome pour les deux formes :
			--|   @data(prefixe) = CODE_OBJECT_ADDRESS (regle n 112 -- reference
			--|     de composant @data nue [FINC ALLOC_PAGE], valeur d'acces
			--|     @data nu [HEAP_ALLOC/SQ]) ;
			--|   FST(prefixe) : le DN_CONSTRAINED_ARRAY ne porte NI SM_RANGE ni
			--|     bloc propre (les sous-types composants ANONYMES n'ont ni
			--|     CD_LEVEL ni use__info -- le v1 mourait la).  Les bornes sont
			--|     dans SM_INDEX_SUBTYPE_S, qui portent chacun SM_RANGE : meme
			--|     idiome que l'attribut 'FIRST sur marque de tableau (site
			--|     2400) ; emission par la regle CODE_DISCRETE_RANGE_BOUND (C2).
			--|     Bornes STATIQUES au corpus : la re-evaluation est sure ; si
			--|     dynamiques un jour, passer au descripteur, pas a l'expression.
			--| Le prefixe .all NON contraint (bornes objet au tas, Q1b) tombe au
			--| TROU ci-dessous par la garde du elsif : bruyant, pas silencieux.
      declare
        PREFIX_ARRAY_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );
        PREFIX_IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, PREFIX_ARRAY_TYPE ) );
        PREFIX_IDX_TYPE	: TREE;
      begin
        CODE_OBJECT_ADDRESS( NAME );									-- @data du prefixe (la regle)

        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- borne basse de la tranche

        POP( PREFIX_IDX_S, PREFIX_IDX_TYPE );								-- 1ere dimension du prefixe
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, PREFIX_IDX_TYPE ),						-- FST du prefixe, par la regle C2
				   IS_LAST => FALSE );

        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  NAME.TY = DN_FUNCTION_CALL  or else  NAME.TY = DN_SLICE  then
			--| Lot 59 : prefixe appel de fonction F (X) (L .. H) ou tranche T (A .. B) (L .. H).
			--| Le prefixe est une VALEUR tableau a une dimension : son @doublet (regle n 112)
			--| donne @donnees en [+0] et l'info des bornes de l'objet en [+8], FST en [info+8]
			--| (disposition d'un patron 1-dim, comme CODE_COPIE_TABLEAU).  Pas de re-evaluation.
      declare
        PFX	:constant STRING	:= "__SLP" & NEW_LABEL;
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & PFX & ", Q" );
        CODE_ARRAY_OPERAND( NAME, PFX & "_op", FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) );		-- @doublet du prefixe
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 0" );								-- @donnees du prefixe
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );								-- FIRST(tranche)
        PUT_LINE( tab & "LA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 8" );								-- @info du prefixe
        PUT_LINE( tab & "LD" & tab & ", 8" );								-- FIRST(prefixe)
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    else
      TROU( "CODE_SLICE forme de nom", NAME );								--| vague 5 : adresse de base absente ;
												--| reste : .all vers designe NON contraint (Q1b)
    end if;

    if  IS_DESTINATION  then										-- Taille pour un BLKMOV
      CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
      CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "MUL" );

    else
      declare
        ANON_NAME	:constant STRING		:= ANONYMOUS_NAME_AT( SLICE );
        LEVEL	: LEVEL_NUM		:= CODI.CUR_LEVEL;
      begin
        PUT( "namespace " & ANON_NAME );
        if  CODI.DEBUG  then PUT( tab50 & "; ensemble doublet @data/@info pour slice anonyme source" ); end if;
        NEW_LINE;
        PUT_LINE( "VAR " & ANON_NAME & "_disp, Q" );
        PUT_LINE( "VAR " & ANON_NAME & "__u, Q" );

        PUT_LINE( "VAR " & "SIZ__, D" );
        PUT_LINE( "VAR " & "COMP_SIZ, D" );
        PUT_LINE( "VAR " & "_FST_1, D" );
        PUT_LINE( "VAR " & "_LST_1, D" );

        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL )  & ", " & ANON_NAME & "_disp" );
        PUT_LINE( tab & "LVA" &  tab & IMAGE( CODI.CUR_LEVEL )  & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL )  & ", " & ANON_NAME & "__u" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );							-- En bits
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", COMP_SIZ" );
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _FST_1" );
        CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _LST_1" );

        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _LST_1" );
        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", _FST_1" );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );							-- En bits
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", SIZ__" );

        PUT_LINE( tab & "LVA" &  tab & IMAGE( CODI.CUR_LEVEL )  & ", " & ANON_NAME & "_disp" );

        PUT_LINE( "end namespace");
      end;

    end if;
  end	CODE_SLICE;
	----------


				-------------
  procedure			CODE_SELECTED	( SELECTED :TREE; IS_SOURCE :BOOLEAN := TRUE;
						  CONTEXT :TREE := TREE_VOID )
  is				-------------

    EXP_TYPE	: TREE	:= D( SM_EXP_TYPE, SELECTED );
    DEFN		: TREE	:= D( SM_DEFN, D( AS_DESIGNATOR, SELECTED ) );
    VAR_ID	: TREE;

			----------------
    procedure		RECURSE_SELECTED	( SELECTED :TREE )
    is			----------------

      NAME	: TREE		:= D( AS_NAME, SELECTED );

		-----------
      function	ROOT_RECORD	( T :TREE )	return TREE
      is		-----------
      -- Racine de derivation d'une vue record : depouille les vues
      -- (FULL_TYPE_VIEW), remonte contrainte -> base puis la chaine
      -- SM_DERIVED. TREE_VOID si la vue n'aboutit pas a un DN_RECORD.
        TS	: TREE	:= CODI.FULL_TYPE_VIEW( T );
      begin
        loop
	if  TS = TREE_VOID  then
	  return  TREE_VOID;
	elsif  TS.TY = DN_CONSTRAINED_RECORD  then
	  TS := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
	elsif  TS.TY = DN_RECORD  and then  D( SM_DERIVED, TS ) /= TREE_VOID  then
	  TS := CODI.FULL_TYPE_VIEW( D( SM_DERIVED, TS ) );
	elsif  TS.TY = DN_RECORD  then
	  return  TS;
	else
	  return  TREE_VOID;
	end if;
        end loop;

      end	ROOT_RECORD;
	-----------

		------------------
      procedure	PROCESS_DESIGNATOR
      is		------------------

        DESIGNATOR		: TREE		:= D( AS_DESIGNATOR, SELECTED );
        DESIGNATOR_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DESIGNATOR ) );
        DESIGNATOR_DEFN	: TREE		:= D( SM_DEFN, DESIGNATOR );
        DESIGNATOR_LEVEL	: INTEGER;

		----------
        function	DESIG_TYPE	return TREE
        is		----------
		--| Vue pleine du type du designateur (lue a l'usage : un nom de
		--| sous-programme n'a pas de SM_EXP_TYPE). Composant de type
		--| PRIVE a vue pleine scalaire : VALEUR, comme les objets (lot 10).
        begin
	return  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, DESIGNATOR ) );
        end	DESIG_TYPE;
		----------

      begin
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then

	if  ( DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE ) )
		and then  not IS_SOURCE
	then
	-- DESTINATION scalaire (ou access) : pousser l'ADRESSE du slot, pas
	-- sa valeur.  Le chemin d'affectation a cible selectionnee
	-- (IDL.PROJECT_PATH_LENGTH := ...) empile cette adresse, puis la
	-- valeur, puis emet un Sd nu ([adresse] := valeur) : pousser ici la
	-- valeur courante faisait ecrire A l'adresse <valeur> -- mov [0],n,
	-- segfault d'ADA_COMP au premier scalaire de package affecte.
	-- Symetrique des branches DN_COMPONENT_ID, qui testent IS_SOURCE.
	  PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );

	elsif  DESIG_TYPE.TY in CLASS_SCALAR  then
	  DESIGNATOR_LEVEL := DI( CD_LEVEL, DESIGNATOR_DEFN );
	  PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & IMAGE( DESIGNATOR_LEVEL ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );

	else
	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );

	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_COMPONENT_ID  or else  DESIGNATOR_DEFN.TY = DN_DISCRIMINANT_ID  then

	if  IS_SOURCE  and then  REPRESENTED_ITEMS.HAS_COMPONENT_REP( DESIGNATOR_DEFN )  then

	  if  NAME.TY = DN_USED_OBJECT_ID  then

	    if  D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME  then						-- Paramètre composite : le paramètre contient l'adresse doublet {data_ptr,use_info_ptr}.
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) )
			& ", " & '-' & PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_ofs" );
	      PUT_LINE( tab & "LA" & tab & "-1, 0" );							-- Extraction de data_ptr depuis le doublet.

	    else											-- Objet record autonome : NAME_disp contient le pointeur vers les données.
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	      REGIONS_PATH( D( SM_DEFN, NAME ) );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_disp" );

	    end if;

	  else
	      -- NAME est déjà un préfixe composite calculé par :
	      --	 RECURSE_SELECTED(NAME)
	      -- ou	 CODE_INDEXED(NAME)
	      -- ou	 CODE_EXP(appel) + La   (prefixe DN_FUNCTION_CALL)
	      -- Dans ce cas l'adresse des données est déjà au sommet de pile.
	    null;											-- INTENTIONNEL (cf. commentaire ci-dessus)
	  end if;

	  REPRESENTED_ITEMS.CODE_LOAD_REP_COMPONENT( DESIGNATOR_DEFN );
	  return;
	end if;

	if  NAME.TY = DN_USED_OBJECT_ID  then

	  if  D( SM_DEFN, NAME ).TY	in  CLASS_PARAM_NAME  then
	    if  D( SM_DEFN, NAME ).TY = DN_IN_ID
	    and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )
	    then
			--| Formel in d'ACCES (P.C, dereference implicite) : le slot
			--| contient la valeur d'acces elle-meme, pas l'@doublet d'un
			--| composite -- empiler l'@slot, l'indirection [@+0] rend P.
	      PUT_LINE( tab & "LVA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    else
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    end if;

	    if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );

	    else
	      PUT( tab & "LIVA " );
	    end	if;

	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
	    if	( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );
	    else
	      PUT( tab & "LIVA " );
	    end	if;

	    PUT( tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	    REGIONS_PATH( D( SM_DEFN, NAME ) );
	    PUT( PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_disp, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  end if;

	else
	    -- NAME est une expression composite resolue en adresse directe sur la pile
	  if  ( DESIG_TYPE.TY in CLASS_SCALAR
		   or else CODI.EST_ACCES( DESIG_TYPE ) )
		   and  IS_SOURCE  then
	      -- Champ scalaire terminal : load direct depuis l'adresse en sommet de pile
	    PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) );
	    PUT( tab & ", " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );
	  else
	      -- Champ composite : calculer l'adresse pour sélection ultérieure
	    PUT( tab & "LVA" & tab & ", " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );
	  end if;

	end if;

	if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( DESIGNATOR_DEFN )  then				--| lot 31 : @descripteur -> @objet composant
	  CODI.DESC_REC_VERS_OBJET( DESIGNATOR_DEFN );
	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_CONSTANT_ID  then
	if  IS_SOURCE  then
	  if  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
	  or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) )
	  then
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( SM_VALUE, DESIGNATOR ) ) );
	  else
			--| Piege n 1xx (temoin EMITS.TRAITS, 26/08) : PKG.CST d'un type
			--| COMPOSITE (record constant a agregat) n'a pas de SM_VALUE
			--| numerique -- PRINT_NUM plantait sur DN_VOID.  CONTRAT de la
			--| forme selectionnee (CODE_COMPOSITE_DATA_ADDRESS, regle unique
			--| n 112) : un DN_SELECTED composite laisse @DATA, pas @doublet --
			--| meme emission que PKG.VARIABLE composite ci-dessus (LA lvl,
			--| X_disp = data_ptr).  Un premier remede par CODE_VC_ID laissait
			--| @doublet : le BLKMOV appelant copiait le doublet lui-meme
			--| (TR.PROLOGUE_SIZE = octets d'info_ptr, placement STR incoherent
			--| P2B/P3 sur ADA_COMP).  Scalaires : LI inchange.
	    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR & "_disp" );
	  end if;
	else											-- contexte adresse (renames, ...)
	  PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );
	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_NUMBER_ID  or  DESIGNATOR_DEFN.TY = DN_ENUMERATION_ID  then
	if  not IS_SOURCE  then									-- pas d'objet, pas d'adresse (n 96)
	  PUT_LINE( "; CODE_SELECTED : adresse d'un nombre nomme / litteral d'enumeration" );
	  raise PROGRAM_ERROR;
	end if;
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( SM_VALUE, DESIGNATOR ) )	);

        elsif  DESIGNATOR_DEFN.TY = DN_FUNCTION_ID  or else  DESIGNATOR_DEFN.TY = DN_OPERATOR_ID
	then
	  APPELS.PREPARE_FUNCTION_RESULT_PLACE( DESIGNATOR_DEFN, CONTEXT );					--| lieu-resultat selon le TYPE du resultat (ex-LI 0 inconditionnel)
	  INSTRUCTIONS.CODE_PROCEDURE_CALL( CONTEXT, DESIGNATOR );

elsif  DESIGNATOR_DEFN.TY in CLASS_PARAM_NAME  then
  declare
    OBJ_TYPE : TREE := D( SM_OBJ_TYPE, DESIGNATOR_DEFN );
  begin
    while  OBJ_TYPE.TY = DN_PRIVATE
      or else OBJ_TYPE.TY = DN_L_PRIVATE
    loop
      OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
    end loop;

    if  IS_SOURCE  then
      LOAD_MEM( DESIGNATOR_DEFN );

      if  not (OBJ_TYPE.TY in CLASS_SCALAR
               or else CODI.EST_ACCES( OBJ_TYPE ))
      then
        -- LOAD_MEM(param composite) -> @doublet
        -- CODE_SELECTED composite   -> @data
        PUT_LINE( tab & "LA" );
      end if;

    else
      -- expanded name employé comme destination
      if  DESIGNATOR_DEFN.TY = DN_IN_ID  then
        TROU( "CODE_SELECTED destination parametre IN", DESIGNATOR_DEFN );

      elsif  OBJ_TYPE.TY in CLASS_SCALAR
        or else CODI.EST_ACCES( OBJ_TYPE )
      then
        -- out/in_out scalaire : le slot contient @destination
        PUT_LINE( tab & "LA "
          & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) )
          & ", -" & DESIGNATOR_STR & "_ofs" );

      else
        -- out/in_out composite : slot -> @doublet -> data_ptr
        PUT_LINE( tab & "LA "
          & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) )
          & ", -" & DESIGNATOR_STR & "_ofs" );
        PUT_LINE( tab & "LA" );
      end if;
    end if;
  end;
        else
	PUT_LINE( "; CODE_SELECTED.RECURSE_SELECTED DESIGNATOR.TY PAS FAIT: " & NODE_NAME'IMAGE( DESIGNATOR_DEFN.TY	) );
        end if;

      end PROCESS_DESIGNATOR;
	------------------
    begin
      -- Prefixe en CONVERSION-VUE : TREE(X).COMP (SET_UTIL, derives
      -- prives de TREE, famille n 117). Meme racine de derivation =
      -- meme representation (hypothese : pas de rep propre sur les
      -- derives) : la conversion est transparente pour l'adressage,
      -- on rebranche NAME sur l'operande et le tri reprend. La boucle
      -- absorbe les conversions imbriquees ; hors meme-racine : TROU.
      while  NAME.TY = DN_CONVERSION  loop
        declare
	RA	: TREE	:= ROOT_RECORD( D( SM_EXP_TYPE, NAME ) );
        begin
	if  RA /= TREE_VOID
	and then  RA = ROOT_RECORD( D( SM_EXP_TYPE, D( AS_EXP, NAME ) ) )
	then
	  NAME := D( AS_EXP, NAME );

	else
	  TROU( "RECURSE_SELECTED conversion prefixe non transparente", NAME );
	  return;
	end if;
        end;
      end loop;

      if  NAME.TY = DN_SELECTED  then
        RECURSE_SELECTED( NAME ) ;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_INDEXED  then
        CODE_INDEXED( NAME ) ;
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| A(I).C, composant d'acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_ALL  then
        CODE_OBJECT_ADDRESS( NAME );
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| Z.all.C, Z.all lui-meme acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_USED_OBJECT_ID  then
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_USED_NAME_ID  then
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_FUNCTION_CALL  then
	-- Prefixe APPEL : F(...).COMP -- revele par la discipline
	-- TROU (temoin IDL_MAN.HASH_SEARCH : DABS(0,TXT_T).NSIZ,
	-- operande gauche jamais emis, CEQ sur fond de pile).
	-- Modele de CODE_INDEXED pour F(...)(I) (l.~755) : l'appel
	-- laisse l'@doublet du resultat anonyme (CODE_FUNCTION_CALL,
	-- retour DN_RECORD), La en extrait data_ptr.
	-- PROCESS_DESIGNATOR est deja outille "adresse en pile" :
	-- represente -> CODE_LOAD_REP_COMPONENT ; ordinaire ->
	-- "LD , CHAMP" du chemin "adresse directe sur la pile".
        declare
	RET_TS	: TREE	:= CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );
        begin
	if  RET_TS.TY = DN_RECORD  or else  RET_TS.TY = DN_CONSTRAINED_RECORD  then
	  CODE_EXP( NAME );					-- appel : laisse @doublet resultat anonyme
	  PUT_LINE( tab & "LA" );				-- @doublet -> data_ptr (pilier 3.7)
	  PROCESS_DESIGNATOR;

	elsif  CODI.EST_ACCES( RET_TS )  then			--| F(...).C, retour d'acces : la valeur
	  CODE_EXP( NAME );					--| EST l'@donnees du record designe
	  PROCESS_DESIGNATOR;

	else
	  -- Retour access (deref implicite, LRM 4.1.3) ou autre vue :
	  -- non instruit -- verdict a payer le jour du temoin.
	  TROU( "RECURSE_SELECTED prefixe appel non record", RET_TS );
	end if;
        end;

      else TROU( "RECURSE_SELECTED", NAME );
      end if;

    end	RECURSE_SELECTED;
	----------------

  begin
    RECURSE_SELECTED( SELECTED );

  end	CODE_SELECTED;
	-------------


			--^^^^^^^^^^^^^^^--
  procedure		CODE_OBJECT_ADDRESS		( NAME : TREE )
  is			-------------------
  begin
    case  NAME.TY  is
    when DN_USED_OBJECT_ID =>
				----------------------
				USED_OBJECT_ID_ADDRESS:
      declare
        DEFN	: TREE		:= D( SM_DEFN, NAME );
        OBJ_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );
        DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
        DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );

      begin
      -- Cas d’un alias déjà construit : son _disp contient l’adresse réelle.
        if  DEFN.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, DEFN )
        then
	PUT( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", " );
	REGIONS_PATH( DEFN );
	PUT_LINE( DEFN_STR & "_disp" );

        elsif  DEFN.TY in CLASS_PARAM_NAME  then
        -- Paramètre scalaire in : adresse de la copie locale.
	if  DEFN.TY = DN_IN_ID  and then  OBJ_TYPE.TY in CLASS_SCALAR  then
	  PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );

        -- Paramètre out/in_out scalaire : le slot contient déjà @destination.
	elsif  OBJ_TYPE.TY in CLASS_SCALAR  then
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );

        -- Paramètre composite : le slot contient @doublet ; on extrait data_ptr.
	else
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	  PUT_LINE( tab & "LA" & tab & ", 0" );
	end if;

        else
        -- Variable autonome.
	if  OBJ_TYPE.TY in CLASS_SCALAR  then
	  PUT( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", " );
	  REGIONS_PATH( DEFN );
	  PUT_LINE( DEFN_STR & "_disp" );
	else
	  PUT( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", " );
	  REGIONS_PATH( DEFN );
	  PUT_LINE( DEFN_STR & "_disp" );
	end if;
        end if;
      end		USED_OBJECT_ID_ADDRESS;
		----------------------

    when DN_SELECTED =>
      CODE_SELECTED( NAME, IS_SOURCE => FALSE );

    when DN_INDEXED =>
      CODE_INDEXED( NAME );

    when DN_SLICE =>
      -- Adresse brute du premier composant de la tranche.
      -- CODE_SLICE en mode destination laisse : @data_slice, taille_octets.
      -- Pour un calcul d'adresse d'objet, on conserve seulement @data_slice.
      CODE_SLICE( NAME, IS_DESTINATION => TRUE );
      PUT_LINE( tab & "DROP" );

    when DN_ALL =>
      CODE_EXP( D( AS_NAME, NAME ) );							-- valeur access = @objet designe

    when others =>
      PUT_LINE( "; CODE_OBJECT_ADDRESS: NAME.TY non gere " & NODE_NAME'IMAGE( NAME.TY ) );
    raise PROGRAM_ERROR;

    end case;

  end	CODE_OBJECT_ADDRESS;
	-------------------


			---------------------------
    procedure		CODE_COMPOSITE_DATA_ADDRESS	( EXP : TREE )
    is			---------------------------
    -- Compile EXP (composite) et laisse son @DATA sur la pile, quelle que
    -- soit la forme de EXP.  Discrimination d'OPERAND_DATA_ADDRESS
    -- (CODE_RECORD_EQUALITY) erigee en regle unique.
    --| Vague 2 (frontieres n 112) : DN_QUALIFIED AJOUTE aux producteurs
    --| d'@doublet -- CODE_QUALIFIED composite laisse LVA _disp (doublet
    --| anonyme), les deux sites d'affectation d'instructions le savaient
    --| deja, la regle unique avait le trou.  Amender l'enonce n 112 :
    --| @doublet = objet entier, appel de fonction, QUALIFIE, tranche via
    --| CODE_EXP (commits tranches 03/08), LITTERAL de chaine (ce commit).
    --| DN_SLICE : CODE_EXP en laisserait @data, LEN (DEUX valeurs) --
    --| refus bruyant pose (dette AUDITS "DN_SLICE en composant d'agregat").
    begin
      if  EXP.TY = DN_SLICE  then
        TROU( "CODE_COMPOSITE_DATA_ADDRESS tranche (@data,LEN hors contrat)", EXP );
      end if;

      CODE_EXP( EXP );
      declare
        E	: TREE	:= EXP;
      begin
			--| n 112, 5e occurrence (UARITH "<="/">=" BOOLEAN, FINC _LE__L31,
			--| erreur type A text_io/direct_io) : DN_PARENTHESIZED est
			--| TRANSPARENT pour la forme du resultat (CODE_PARENTHESIZED =
			--| CODE_EXP de l'AS_EXP) -- meme statut que la conversion C1-ter :
			--| classer le producteur sur l'operande deballe.
        while  E.TY = DN_CONVERSION  or else  E.TY = DN_PARENTHESIZED  loop
			--| C1-ter (temoin CONV_DER1 30/07, echecs S1 1-3 + S3 au FINC) :
			--| la conversion composite est une IDENTITE (C1), donc TRANSPARENTE
			--| pour la FORME du resultat -- classer le producteur sur son
			--| OPERANDE, comme RECURSE_SELECTED normalise la conversion-vue
			--| (n 120b).  Avant : Y := DR(X) laissait l'@doublet SANS le La,
			--| BLKMOV copiait le doublet lui-meme -- meme motif que le n 112
			--| (producteur d'@doublet absent de la regle unique).
          E := D( AS_EXP, E );
        end loop;

        if  E.TY = DN_USED_OBJECT_ID  or else  E.TY = DN_FUNCTION_CALL
        or else  E.TY = DN_QUALIFIED  or else  E.TY = DN_STRING_LITERAL
        then
          PUT_LINE( tab & "LA" );									-- @doublet -> data_ptr
        end if;										-- sinon : deja @data
      end;

    end	CODE_COMPOSITE_DATA_ADDRESS;
	---------------------------


			----------------------
  function		IS_GENERIC_FORMAL_TYPE	( TYPE_DEFN : TREE )	return BOOLEAN
  is			----------------------

    REGION_ID	: TREE	:= D( XD_REGION, TYPE_DEFN );

  begin
    if  REGION_ID.TY /= DN_GENERIC_ID  then
      return FALSE;
    end if;
				------------------
				SEARCH_FORMAL_TYPE:
    declare
      G_PARAMS	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, REGION_ID ) );
      G_PARAM	: TREE;
    begin
      while  not IS_EMPTY( G_PARAMS )  loop
        POP( G_PARAMS, G_PARAM );

        if  G_PARAM.TY = DN_TYPE_DECL
        and then  D( AS_SOURCE_NAME, G_PARAM ) = TYPE_DEFN
        then
	return TRUE;
        end if;
      end loop;
    end			SEARCH_FORMAL_TYPE;
			------------------
    return FALSE;

  end	IS_GENERIC_FORMAL_TYPE;
	----------------------


			------------------------
  function		IS_GENERIC_FORMAL_OBJECT	( DEFN : TREE )	return BOOLEAN
  is			------------------------

    REGION_ID	: TREE;

  begin
    if  not (DEFN.TY in CLASS_PARAM_NAME)  then
      return FALSE;
    end if;

    REGION_ID := D( XD_REGION, DEFN );

    if  REGION_ID.TY /= DN_GENERIC_ID  then
      return  FALSE;
    end if;

    declare
      G_PARAMS	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, REGION_ID ) );
      G_PARAM	: TREE;
    begin
      while not IS_EMPTY( G_PARAMS ) loop
        POP( G_PARAMS, G_PARAM );

        if G_PARAM.TY = DN_IN  or else  G_PARAM.TY = DN_IN_OUT  or else  G_PARAM.TY = DN_OUT  then
	declare
	  ID_SEQ  : SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, G_PARAM ) );
	  ID	: TREE;
	begin
	  while  not IS_EMPTY( ID_SEQ )  loop
	    POP( ID_SEQ, ID );

	    if  ID = DEFN  then
	      return  TRUE;
	    end if;
	  end loop;
	end;
        end if;
      end loop;
    end;

    return  FALSE;

  end	IS_GENERIC_FORMAL_OBJECT;
	------------------------


		----------------------------
  function	IS_GENERIC_FORMAL_SUBPROGRAM		( ID : TREE )	return BOOLEAN
  is		----------------------------

     GSEQ		: SEQ_TYPE;
     FORMAL	: TREE;

  begin
    if  not CODI.IN_GENERIC_BODY  or else  CODI.ENCLOSING_GENERIC = TREE_VOID  then
      return  FALSE;
    end if;

    GSEQ := LIST( D( SM_GENERIC_PARAM_S, CODI.ENCLOSING_GENERIC ) );

    while  not IS_EMPTY( GSEQ )  loop
      POP( GSEQ, FORMAL );

      if  FORMAL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_SOURCE_NAME, FORMAL ) = ID  then
        return  TRUE;
      end if;
    end loop;

    return  FALSE;

  end	IS_GENERIC_FORMAL_SUBPROGRAM;
	----------------------------


				-------------------
  procedure			CODE_STRING_LITERAL		( STRING_LITERAL :TREE; STR_NAME :STRING )
  is				-------------------

    CST_CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, STRING_LITERAL ) );
    STR_CONST	:STRING		renames	CST_CHN( CST_CHN'FIRST+1 .. CST_CHN'LAST-1 );

  begin
    PUT( "STR " & STR_NAME & ", """ & STR_CONST & '"' );
    if CODI.DEBUG then PUT( tab50 & "; constante string=""" & STR_CONST & """" );	end if;
    NEW_LINE;

  end	CODE_STRING_LITERAL;
	-------------------


				--------------------
  procedure			CODE_NUMERIC_LITERAL	( NUMERIC_LITERAL :TREE )
  is				--------------------

    VAL		: TREE	:= D( SM_VALUE, NUMERIC_LITERAL );
    NUM_LIT_TYPE	: TREE	:= D( SM_EXP_TYPE, NUMERIC_LITERAL );

  begin
    if  CODI.DEBUG  then PUT_LINE( "; CODE_NUMERIC_LITERAL " & NODE_NAME'IMAGE( NUM_LIT_TYPE.TY ) );
    end if;

    if  VAL.PT = HI  and then  VAl.NOTY = DN_NUM_VAL							-- Valuer entiere courte
    then
      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, NUMERIC_LITERAL ) ) );

    elsif  VAL.TY = DN_NUM_VAL  then									-- Valeur entiere longue INTEGER
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( VAL ) );

    elsif  VAL.TY = DN_REAL_VAL  then									-- Valeur decimale FLOAT ou FIXED
				------------------------
				PUSH_REAL_FLOAT_OR_FIXED:						-- Cible FIXED LONG_FLOAT deja empile
      declare
        LIT_STR		:constant STRING	:= PRINT_NAME( D( LX_NUMREP, NUMERIC_LITERAL ) );
        VALUE		: TREE		:= D( SM_VALUE, NUMERIC_LITERAL );

      begin
        if  NUM_LIT_TYPE.TY = DN_FIXED  then								-- Valeur FIXED limitation temporaire NUMER = 1

	if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, NUM_LIT_TYPE ) )  then	-- Passer par le use__info
	  declare
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, NUM_LIT_TYPE );
	    TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

	  begin		-- repr = Nv.Ds / (Dv.Ns), Ds et Ns via le use__info (formule unique)
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, VALUE ) ) );					-- Nv
	    PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );			-- Ds
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, VALUE ) ) );					-- Dv
	    PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );			-- Ns
	    PUT_LINE( tab & "MUL" );									-- Dv.Ns
	    PUT_LINE( tab & "CVTIX" );
	  end;

	else
	  CODE_STATIC_FIXED_VALUE( VALUE, NUM_LIT_TYPE );							--| lot 42 : calcul exact, formule unique
	end if;

        else											-- Valeur flottante
	declare
	  LIT_STR :constant STRING	:= PRINT_NAME( D( LX_NUMREP, NUMERIC_LITERAL ) );
	begin
	  PUT_LINE( tab	& "LIF" & tab & LIT_STR );
	end;
        end if;
      end		PUSH_REAL_FLOAT_OR_FIXED;
		------------------------
    end if;

  end	CODE_NUMERIC_LITERAL;
	--------------------


				----------------
  procedure			CODE_NULL_ACCESS		( NULL_ACCESS :TREE )
  is				----------------
  begin
    PUT_LINE( tab & "LI" & tab & "0" );
  end	CODE_NULL_ACCESS;
	----------------


				------------------
  procedure			CODE_SHORT_CIRCUIT		( SHORT_CIRCUIT :TREE )
  is				------------------

    EXP1		: TREE		:= D( AS_EXP1, SHORT_CIRCUIT );
    EXP2		: TREE		:= D( AS_EXP2, SHORT_CIRCUIT );
    OP		: TREE		:= D( AS_SHORT_CIRCUIT_OP, SHORT_CIRCUIT );
    LBL_SKIP	:constant STRING	:= NEW_LABEL;

  begin
    CODE_EXP( EXP1 );

    if  OP.TY = DN_AND_THEN  then
      -- A and then B : si A est FALSE, resultat = FALSE (ne pas evaluer B)
      PUT_LINE( tab & "DUP" );									-- dupliquer A pour le test
      PUT_LINE( tab & "BF" & tab & LBL_SKIP );								-- si A=FALSE, sauter (garder FALSE sur la pile)
      PUT_LINE( tab & "DROP" );									-- jeter le duplicat de A (A etait TRUE)
      CODE_EXP( EXP2 );										-- evaluer B, resultat = B
      PUT_LINE( LBL_SKIP & ':' );

    elsif  OP.TY = DN_OR_ELSE  then
      -- A or else B : si A est TRUE, resultat = TRUE (ne pas evaluer B)
      PUT_LINE( tab & "DUP" );									-- dupliquer A pour le test
      PUT_LINE( tab & "BT" & tab & LBL_SKIP );								-- si A=TRUE, sauter (garder TRUE sur la pile)
      PUT_LINE( tab & "DROP" );									-- jeter le duplicat de A (A etait FALSE)
      CODE_EXP( EXP2 );										-- evaluer B, resultat = B
      PUT_LINE( LBL_SKIP & ':' );

    end if;

  end	CODE_SHORT_CIRCUIT;
	------------------


				------------------
  procedure			CODE_PARENTHESIZED  ( PARENTHESIZED :TREE )
  is				------------------
  begin
    CODE_EXP( D( AS_EXP, PARENTHESIZED ) );

  end	CODE_PARENTHESIZED;
	------------------


				----------
  procedure			CODE_VC_ID		( VC_ID :TREE	)
  is				----------

    VC_TYPE	: TREE		:= D( SM_OBJ_TYPE, VC_ID );
    VC_LEVEL	: LEVEL_NUM	:= DI( CD_LEVEL, VC_ID );
    VC_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_ID ) );

  begin
    VC_TYPE := FULL_TYPE_VIEW( VC_TYPE );									--| regle unique de percage (suit SM_DERIVED) -- temoin CONV_DER1

    if  DB( SM_RENAMES_OBJ, VC_ID )  then
      if  VC_TYPE.TY in CLASS_SCALAR  then
        PUT( tab & OPER_LOADI_STR( VC_TYPE ) & tab & IMAGE( VC_LEVEL ) & ", " );
        REGIONS_PATH( VC_ID );
        PUT_LINE( VC_STR & "_disp, 0" );
      else
      -- Composite : renvoyer l’adresse du doublet alias (_disp, __u),
      -- exactement comme LOAD_MEM le fait pour une variable composite.
        PUT( tab & "LVA" & tab & IMAGE( VC_LEVEL ) & ", " );
        REGIONS_PATH( VC_ID );
        PUT_LINE( VC_STR & "_disp" );
      end if;

      return;
    end if;

    case VC_TYPE.TY is

    when DN_INTEGER | DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_ENUMERATION | DN_FLOAT | DN_FIXED
    =>
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( VC_ID );

      elsif  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, VC_TYPE ) )  then

	PUT( tab & "LVA " & IMAGE( VC_LEVEL ) & ',' & tab );
	if  VC_LEVEL /= INTEGER( CUR_LEVEL )
	or else	D( XD_REGION, VC_ID ).TY = DN_PACKAGE_ID
	then
	  REGIONS_PATH( VC_ID );
	end if;
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, VC_ID ) )  & "_disp" );

	-- Piege n 144 (jumeau CODE_VC_ID, temoin FLOAT_IO.GET/MAKE_FLOAT) :
	-- GFP est un PRM du PRO COURANT (propage a chaque appel) et le
	-- symbole GFP_ofs se resout au PRO englobant le plus proche --
	-- niveau GFP_LEVEL. Jamais GENERIC_BASE_LEVEL+1 (faux des
	-- l'imbrication 2 : pseudo-GFP lu dans le frame englobant -> CALLI
	-- dans la pile), jamais CUR_LEVEL (faux dans un bloc declare : le
	-- bloc a un frame mais pas de PRM ; segfault FLOAT_IO.PUT, ROUNDING).
	PUT_LINE( tab & "LA " & IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );

-- VC = variable ou constante LOCALE du corps partage : son slot porte
	-- la VALEUR (meme situation qu'un parametre in). Adaptateur INADR
	-- (no-op), JAMAIS outadr, qui ajouterait une dereference et lirait la
	-- valeur comme une adresse (segfault FLOAT_IO.PUT, lecture de VAL).
	-- L'ancien test VC_ID.TY = DN_IN_ID, copie du site parametre de
	-- CODE_USED_OBJECT_ID, etait toujours faux ici.
	PUT_LINE( tab & "LA ," & tab & '-' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, VC_ID ) ) ) ) & "__inadr_ofs" );
	PUT_LINE( tab & "CALLI" );

	PUT_LINE( tab & "LA " & IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LA ," & tab & '-' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, VC_TYPE ) ) )  & "__ld_ofs" );
	PUT_LINE( tab & "CALLI" );

      else
        LOAD_MEM( VC_ID );
      end if;

    when DN_RECORD | DN_CONSTRAINED_RECORD
	| DN_ARRAY | DN_CONSTRAINED_ARRAY
	| DN_PRIVATE | DN_L_PRIVATE =>
      LOAD_MEM( VC_ID );

    when others =>
      PUT_LINE( ';' & tab & "CODE_VC_ID ERROR " & NODE_NAME'IMAGE( VC_TYPE.TY ) );
      raise PROGRAM_ERROR;
    end case;

  end	CODE_VC_ID;
	----------


	-----------
end	EXPRESSIONS;
	-----------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

