------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER )
				------------
	package body		DECLARATIONS
				------------
is


  package CODI	renames EXPANDER.UTILS;
  use CODI;

  MAX_DIFFEREES		:constant		:= 64;						--| lot 91 : compatibilites differees
											--| (COMPATIBILITES_DIFFEREES)
  type	T_DIFFEREES	is array( 1 .. MAX_DIFFEREES ) of TREE;
  NB_DIFFEREES		: NATURAL		:= 0;
  DIFFEREES_T		: T_DIFFEREES;
  DIFFEREES_ACCES		: T_DIFFEREES;
  DIFFEREES_BASE		: T_DIFFEREES;

  function  SOUS_TYPE_RECORD_CONTRAINT	( T :TREE )	return BOOLEAN;			--| lot 91


  -------			-----------
  package			TYPES_DECLS
  -------			-----------
  is

    procedure CODE_TYPE_DECL			( TYPE_DECL :TREE );
    procedure CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE );
    procedure PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC ( TYPE_SPEC :TREE; CONSTRAINT :TREE := TREE_VOID );
    procedure STATIC_BOUND_VALUE		( BOUND :TREE;  VAL :out INTEGER;  OK :out BOOLEAN );
    procedure CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING );			--| lot 66 (LRM 3.3.2)
    procedure CODE_COMPATIBILITE_BORNES	( TYPE_SPEC, MARQUE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING );	--| lot 87 : le coeur, bornes a FST_ADR, LST_ADR

  ---	-----------
  end	TYPES_DECLS;
  ---	-----------
  package body TYPES_DECLS is separate;


  procedure CODE_REP	( REP :TREE );
  procedure CODE_USE_PRAGMA	( USE_PRAGMA :TREE );



			--^^^^^^^^^--
  procedure		  CODE_DECL		( DECL :TREE )
  is			-------------
  begin
    if  DECL.TY in CLASS_ID_DECL  or else  DECL.TY in CLASS_ID_S_DECL  then					--| lot 7
      CODI.MARQUER( DECL );
    end if;
    if	 DECL.TY = DN_NULL_COMP_DECL  then  CODE_NULL_COMP_DECL( DECL );
    elsif  DECL.TY in CLASS_ID_DECL	then  CODE_ID_DECL	     ( DECL );
    elsif  DECL.TY in CLASS_ID_S_DECL	then  CODE_ID_S_DECL     ( DECL );
    elsif  DECL.TY in CLASS_REP	then  CODE_REP	     ( DECL );
    elsif  DECL.TY in CLASS_USE_PRAGMA  then  CODE_USE_PRAGMA    ( DECL );
    elsif  DECL.TY = DN_PRAGMA_ID									--| INTENTIONNEL (recensement _standrd, 28/07) :
    	or else  DECL.TY = DN_ATTRIBUTE_ID								--| entites PREDEFINIES de STANDARD (noms de pragmas,
    	or else  DECL.TY = DN_BLTN_OPERATOR_ID								--| d'attributs, operateurs intrinseques -- classe DIANA
    then  null;											--| INTENTIONNEL -- PREDEF_NAME) : AUCUNE elaboration a emettre.
												--| Tout autre PREDEF (argument_id...) continue de sonner.
    else  CODI.TROU( "CODE_DECL", DECL );								--| vague 4 : dispatch muet (fossile n 115)
    end if;

  end	CODE_DECL;
	---------



			--===========--
  procedure		  CODE_DECL_S		( DECL_S :TREE )
  is			--===========--

    DECL_SEQ	: SEQ_TYPE	:= LIST( DECL_S );
    DECL		: TREE;
  begin
    while  not IS_EMPTY( DECL_SEQ )  loop
      POP( DECL_SEQ, DECL );
      CODE_DECL( DECL );
    end loop;

  end	  CODE_DECL_S;
	--===========--


			-------------------
  procedure		CODE_NULL_COMP_DECL		( NULL_COMP_DECL :TREE )
  is			-------------------
  begin
    null;											--| INTENTIONNEL : composant null, aucun code

  end	CODE_NULL_COMP_DECL;
	-------------------


			------------
  procedure		CODE_ID_DECL		( ID_DECL :TREE )
  is			------------
  begin
    if	 ID_DECL.TY = DN_TYPE_DECL		then  TYPES_DECLS.CODE_TYPE_DECL   ( ID_DECL );
    elsif  ID_DECL.TY = DN_SUBTYPE_DECL		then  TYPES_DECLS.CODE_SUBTYPE_DECL( ID_DECL );
    elsif  ID_DECL.TY = DN_TASK_DECL		then  CODE_TASK_DECL         ( ID_DECL );
    elsif  ID_DECL.TY in CLASS_UNIT_DECL	then  CODE_UNIT_DECL         ( ID_DECL );
    elsif  ID_DECL.TY in CLASS_SIMPLE_RENAME_DECL then  CODE_SIMPLE_RENAME_DECL( ID_DECL );
    else   CODI.TROU( "CODE_ID_DECL", ID_DECL );						--| vague 4 : dispatch muet (fossile n 115)
    end if;

  end	CODE_ID_DECL;
	------------



			--------------
  procedure		CODE_ID_S_DECL		( ID_S_DECL :TREE )
  is			--------------
  begin
    if	 ID_S_DECL.TY in CLASS_EXP_DECL		then  CODE_EXP_DECL		   ( ID_S_DECL );
    elsif  ID_S_DECL.TY = DN_EXCEPTION_DECL		then  CODE_EXCEPTION_DECL	   ( ID_S_DECL );
    elsif  ID_S_DECL.TY = DN_DEFERRED_CONSTANT_DECL	then  CODE_DEFERRED_CONSTANT_DECL( ID_S_DECL );
    else   CODI.TROU( "CODE_ID_S_DECL", ID_S_DECL );						--| vague 4 : dispatch muet (fossile n 115)
    end if;

  end	CODE_ID_S_DECL;
	--------------



			--^^^^^^^^^^^--
  procedure		  CODE_HEADER		( HEADER :TREE )
  is			---------------
  begin

    if  HEADER.TY in CLASS_SUBP_ENTRY_HEADER
    then
      CODE_PARAM_S( D( AS_PARAM_S, HEADER ), (HEADER.TY = DN_FUNCTION_SPEC) );
      CODE_SUBP_ENTRY_HEADER( HEADER );

    elsif  HEADER.TY = DN_PACKAGE_SPEC
    then  CODE_PACKAGE_SPEC( HEADER );

    else
      CODI.TROU( "CODE_HEADER", HEADER );							--| vague 4 : dispatch muet (fossile n 115)

    end if;

  end	CODE_HEADER;
	-----------


			------------
  procedure		CODE_PARAM_S	( PARAM_S :TREE; FOR_FUNCTION :BOOLEAN := FALSE )
  is			------------
  begin
    declare
      PARAM_SEQ		: SEQ_TYPE	:= LIST( PARAM_S );
      PARAM		: TREE;
    begin
      CODI.NO_SUBP_PARAMS := IS_EMPTY( PARAM_SEQ );
      if  CODI.NO_SUBP_PARAMS  and  not FOR_FUNCTION  then
        return;
      end if;

      if  CODI.OUTPUT_CODE  then
        PUT( "PRMS" );
        if  CODI.DEBUG  then  PUT( tab50 & ";    debut parametrage" ); end if;
        NEW_LINE;
      end if;

      while  not IS_EMPTY( PARAM_SEQ )  loop
        POP( PARAM_SEQ, PARAM );
        CODE_PARAM( PARAM );
      end loop;

      if  CODI.OUTPUT_CODE  then
        if  FOR_FUNCTION  then
	PUT( tab & "PRM result__ofs" );
	if  CODI.DEBUG  then  PUT( tab50 & "; resultat de fonction" ); end if;
	NEW_LINE;
        end if;
        PUT( "endPRMS" );
        if CODI.DEBUG then PUT( tab50 & ";    fin parametrage" ); end if;
        NEW_LINE;
        SYMBOLIQUE.PARAMETRES( PARAM_S );								--| lot 7 bis
      end if;
    end;

  end	CODE_PARAM_S;
	------------


			----------
  procedure		CODE_PARAM	( PARAM :TREE )
  is			----------

    ID_LIST	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, PARAM ) );
    ID		: TREE;

  begin
    while  not IS_EMPTY( ID_LIST )  loop
      POP( ID_LIST, ID );

      DI( CD_LEVEL, ID, INTEGER( CODI.CUR_LEVEL ) );

      if  CODI.OUTPUT_CODE  then
        if  D( SM_OBJ_TYPE, ID ).TY in CLASS_SCALAR and PARAM.TY = DN_IN  then
	PUT( tab & "PRM " & PRINT_NAME( D( LX_SYMREP, ID ) ) & "_ofs" );
        else
	PUT( tab & "PRM " & PRINT_NAME( D( LX_SYMREP, ID ) ) & "_ofs" );
        end if;
      end if;

      if  PARAM.TY = DN_IN
      then  CODE_IN ( PARAM );

      elsif  PARAM.TY = DN_OUT
      then  CODE_OUT ( PARAM );

      elsif  PARAM.TY = DN_IN_OUT
      then  CODE_IN_OUT ( PARAM );

      else
        CODI.TROU( "CODE_PARAM mode", PARAM );							--| vague 4, HORS LISTE : chaine muette

      end if;
      if  CODI.OUTPUT_CODE  then NEW_LINE; end if;
    end loop;

  end	CODE_PARAM;
	----------


  --|-------------------------------------------------------------------------------------------
  procedure CODE_IN ( ADA_IN :TREE ) is
  begin
    if  CODI.OUTPUT_CODE  then
      if  CODI.DEBUG  then PUT( tab50 & "; in" ); end if;
    end if;
  end;

  --|-------------------------------------------------------------------------------------------
  procedure CODE_IN_OUT ( ADA_IN_OUT :TREE ) is
  begin
    if  CODI.OUTPUT_CODE  then
      if  CODI.DEBUG  then PUT( tab50 & "; in out" ); end if;
    end if;
  end;

  --|-------------------------------------------------------------------------------------------
  procedure CODE_OUT ( ADA_OUT :TREE ) is
  begin
    if  CODI.OUTPUT_CODE  then
      if  CODI.DEBUG  then PUT( tab50 & "; out" ); end if;
    end if;
  end;

			----------------------
  procedure		CODE_SUBP_ENTRY_HEADER	( SUBP_ENTRY_HEADER :TREE )
  is			----------------------
  begin
    if SUBP_ENTRY_HEADER.TY = DN_PROCEDURE_SPEC  then
      null;
    elsif SUBP_ENTRY_HEADER.TY = DN_FUNCTION_SPEC  then
      null;
    else
      CODI.TROU( "CODE_SUBP_ENTRY_HEADER", SUBP_ENTRY_HEADER );						--| vague 4 : dispatch muet
    end if;
  end	CODE_SUBP_ENTRY_HEADER;
	----------------------


			-----------------
  procedure		CODE_PACKAGE_SPEC		( PACKAGE_SPEC :TREE )
  is			-----------------
  begin
    if  CODI.DEBUG  then PUT( tab50 & "; CODE_PACKAGE_SPEC" ); end if;
    NEW_LINE;
    if  CODI.GENERATE_BINARY_MAP  then
      PUT_LINE( " hexa_show '" & " spec ', $" );
    end if;

    CODE_DECL_S( D( AS_DECL_S1, PACKAGE_SPEC ) );
    CODE_DECL_S( D( AS_DECL_S2, PACKAGE_SPEC ) );

  end	CODE_PACKAGE_SPEC;
	-----------------


			-------------------
  procedure		CODE_EXCEPTION_DECL		( EXCEPTION_DECL :TREE )
  is			-------------------

		------------------
    procedure	CODE_SOURCE_NAME_S		( SOURCE_NAME_S :TREE )
    is		------------------

      SOURCE_NAME_SEQ	: SEQ_TYPE	:= LIST( SOURCE_NAME_S );
      SOURCE_NAME		: TREE;

    begin
      while  not IS_EMPTY( SOURCE_NAME_SEQ )  loop
        POP( SOURCE_NAME_SEQ, SOURCE_NAME );
        declare
	EXC_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) );
        begin
	PUT_LINE( "STR " & EXC_STR & "__exc, " & """" & EXC_STR & """" );
        end;
      end loop;

    end	CODE_SOURCE_NAME_S;
	------------------

  begin
    CODE_SOURCE_NAME_S( D( AS_SOURCE_NAME_S, EXCEPTION_DECL ) );

  end	CODE_EXCEPTION_DECL;
	-------------------



		----------------------------------------------------

		--	DECL . ID_S_DECL .  E X P _ D E C L	--

		----------------------------------------------------


			-------------
  procedure		CODE_EXP_DECL		( EXP_DECL :TREE )
  is			-------------

  begin
    if  EXP_DECL.TY in CLASS_OBJECT_DECL
    then  CODE_OBJECT_DECL ( EXP_DECL );

    elsif  EXP_DECL.TY = DN_NUMBER_DECL
    then  CODE_NUMBER_DECL ( EXP_DECL );

    else
      CODI.TROU( "CODE_EXP_DECL", EXP_DECL );								--| vague 4, HORS LISTE : dispatch muet
    end if;

  end	CODE_EXP_DECL;
	-------------


			----------------
  procedure		CODE_OBJECT_DECL		( OBJECT_DECL :TREE )
  is			----------------

    SRC_NAME_SEQ	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, OBJECT_DECL ) );
    SRC_NAME	: TREE;

  begin
    while  not IS_EMPTY( SRC_NAME_SEQ )  loop
      POP( SRC_NAME_SEQ, SRC_NAME );
      CODE_VC_NAME( SRC_NAME, OBJECT_DECL );
    end loop;

  end	CODE_OBJECT_DECL;
	----------------


			----------------
  procedure		CODE_NUMBER_DECL		( NUMBER_DECL :TREE ) is
  begin
    null;												--| INTENTIONNEL : DN_NUMBER_ID est plie A L'USAGE via
												--| SM_INIT_EXP (expressions, CODE_USED_OBJECT_ID) --
												--| rien a elaborer ici (triage 28/07)
  end	CODE_NUMBER_DECL;
	----------------


			---------------------------
  procedure		CODE_DEFERRED_CONSTANT_DECL	( DEFERRED_CONSTANT_DECL :TREE )
  is			---------------------------
  begin
			--| INTENTIONNEL (reclassement n 6, recensement idl-sem_phase
			--| 28/07 -- la porte de sortie pre-ecrite en vague 4 est prise) :
			--| constante DIFFEREE, LRM 7.4.  L'elaboration a lieu a la
			--| COMPLETION : la declaration complete de la partie PRIVEE est
			--| un object_decl ordinaire, et CODE_PACKAGE_SPEC elabore bien
			--| AS_DECL_S1 PUIS AS_DECL_S2 (verifie).  Meme modele que les
			--| types prives << deferred to full type >>.  Caveat : les
			--| usages doivent resoudre vers l'objet COMPLETE (liaison
			--| front-end) -- atteste par l'historique du bootstrap.
    null;												--| INTENTIONNEL (cf. ci-dessus)

  end	CODE_DEFERRED_CONSTANT_DECL;
	---------------------------



			------------
  procedure		CODE_VC_NAME		( VC_NAME :TREE; OBJECT_DECL :TREE := TREE_VOID )
  is			------------

    VC_ADDRESS		: TREE			:= D( SM_ADDRESS, VC_NAME );				-- adresse eventuelle

			---------------
    procedure		CELLULE_ADRESSE
    is			---------------
			--| Lot 72 (LRM 13.5) : un objet a clause d'adresse est designe
			--| par une CELLULE-ADRESSE.  La cellule _disp recoit la valeur de
			--| l'expression d'adresse, evaluee a la declaration de l'objet ;
			--| aucune donnee n'est allouee.  Scalaire ou acces : lu et ecrit
			--| a travers la cellule (CODI.EST_INDIRECT, comme un renommant).
			--| Tableau ou record : la cellule est le data_ptr.  << for X use
			--| at Y'ADDRESS >> n'est qu'un cas particulier d'expression.
      VC_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
    begin
      PUT( "VAR " & VC_STR & "_disp, " & CODI.T_ADR );
      if  CODI.DEBUG  then PUT( tab50 & "; clause d'adresse : cellule-adresse" ); end if;
      NEW_LINE;
      DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
      EXPRESSIONS.CODE_EXP( VC_ADDRESS );
      PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & VC_STR & "_disp" );
    end	CELLULE_ADRESSE;
	---------------


  begin
    declare
      TYPE_SPEC	: TREE	:= D( SM_OBJ_TYPE, VC_NAME );

		-----------------------
      procedure	COMPILE_VC_NAME_INTEGER	( VC_NAME :TREE )
      is		-----------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;									--| valeur initiale ecrite A TRAVERS
        else											--| la cellule (CODI.STORE)
	PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50 & "; variable entiere" ); end if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;

	if  INIT_EXP /= TREE_VOID  then
	  EXPRESSIONS.CODE_EXP( INIT_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );							-- E-D1 : gamme du sous-type de l'objet
	  CODI.STORE( VC_NAME );
	end if;

      end COMPILE_VC_NAME_INTEGER;
	-----------------------


		---------------------
      procedure	COMPILE_VC_NAME_FIXED	( VC_NAME :TREE )
      is		---------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        VAR_NAME		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT( "VAR "  & VAR_NAME & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50  & "; variable fixed" ); end	if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;

        if  INIT_EXP /= TREE_VOID  then
	EXPRESSIONS.CODE_EXP( INIT_EXP );
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	CODI.STORE( VC_NAME );
        end if;

      end COMPILE_VC_NAME_FIXED;
	---------------------


		---------------------
      procedure	COMPILE_VC_NAME_FLOAT	( VC_NAME :TREE )
      is		---------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50 & "; variable flottante" ); end if;
	NEW_LINE;
	DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;

        if  INIT_EXP /= TREE_VOID  then
	EXPRESSIONS.CODE_EXP( INIT_EXP );
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );							-- E-D1 : gamme du sous-type de l'objet
	CODI.STORE( VC_NAME );
        end if;

      end COMPILE_VC_NAME_FLOAT;
	---------------------


			---------------------------
      procedure		COMPILE_VC_NAME_ENUMERATION	( VC_NAME, TYPE_SPEC :TREE )
      is			---------------------------

        NAME	:constant STRING	:= PRINT_NAME( D(LX_SYMREP, CODI.TYPE_SYMREP ) );

		-------------------------
        procedure	COMPILE_VC_NAME_BOOL_CHAR	( VC_NAME :TREE )
        is	-------------------------

	OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
	INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

        begin
	if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	  CELLULE_ADRESSE;
	else
	  PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	  if  CODI.DEBUG  then PUT( tab50 & "; variable bool char enum" ); end if;
	  NEW_LINE;

	  DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	end if;
	DB( CD_COMPILED,  VC_NAME, TRUE );

	if  INIT_EXP /= TREE_VOID  then
	  EXPRESSIONS.CODE_EXP( INIT_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	  CODI.STORE( VC_NAME );
	end if;

        end	COMPILE_VC_NAME_BOOL_CHAR;
		-------------------------

      begin
        if  NAME = "BOOLEAN"
        then  COMPILE_VC_NAME_BOOL_CHAR( VC_NAME );

        elsif  NAME = "CHARACTER"
        then  COMPILE_VC_NAME_BOOL_CHAR( VC_NAME );

        else  COMPILE_VC_NAME_INTEGER( VC_NAME );
        end if;

      end COMPILE_VC_NAME_ENUMERATION;
	---------------------------


		------------------
      procedure	COMPILE_ACCESS_VAR  ( VAR_ID, TYPE_SPEC :TREE )
      is		------------------

        LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR		: constant STRING := IMAGE( CODI.CUR_LEVEL );
        VAR_STR		: constant STRING := PRINT_NAME( D( LX_SYMREP, VAR_ID ) );

      begin
        DI( CD_LEVEL,     VAR_ID, INTEGER( LVL ) );
        DB( CD_COMPILED,  VAR_ID, TRUE );

        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT_LINE( "VAR " & VAR_STR & "_disp, " & CODI.T_ADR );
        end if;

        declare
		INIT_EXP		: TREE	:= D( SM_INIT_EXP, VAR_ID );
        begin
		if  INIT_EXP = TREE_VOID  then
		  PUT_LINE( tab & "LI" & tab & "0" );							-- null access
		else
		  EXPRESSIONS.CODE_EXP( INIT_EXP );
		  EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, VAR_ID ) );				-- sous-type d'acces contraint (3.8)
		end if;

		if  VC_ADDRESS /= TREE_VOID  then
		  CODI.STORE( VAR_ID );								--| lot 72 : a travers la cellule
		else
		  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VAR_STR & "_disp" );
		end if;
        end;

      end COMPILE_ACCESS_VAR;
	------------------


		-----------------
      procedure	COMPILE_ARRAY_VAR	( VC_NAME, TYPE_SPEC :TREE )
      is		-----------------
        VC_STR		:constant STRING		:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
        TYPE_NAME		: TREE			:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_LEVEL		: INTEGER;
        TYPE_NAME_STR	:constant STRING		:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        LOCAL_TYPE_INFO_STR	:constant STRING		:= '_' & VC_STR & "__type";
        DIM_NBR		: NATURAL			:= 1;
        LVL		: LEVEL_NUM		renames CODI.CUR_LEVEL;
        LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
        ANONYMOUS_SUBTYPE	: BOOLEAN			:= FALSE;
        USE_LOCAL_TYPE_INFO	: BOOLEAN			:= FALSE;
        PAR_ADRESSE		: BOOLEAN			:= VC_ADDRESS /= TREE_VOID;				-- lot 72 : clause d'adresse, cellule-adresse = data_ptr

			--------------------
        procedure		PUT_TYPE_INFO_PREFIX
        is		--------------------
        begin
	if  USE_LOCAL_TYPE_INFO  then
	  PUT( LOCAL_TYPE_INFO_STR );
	else
	  REGIONS_PATH( TYPE_NAME );
	  PUT( TYPE_NAME_STR );
	end if;
        end	PUT_TYPE_INFO_PREFIX;
		--------------------

			--------------
        procedure		COVAR_ALLOCATE
        is		--------------
        begin
	PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LOAD SIZ FOR ALLOCATION
	PUT_TYPE_INFO_PREFIX;
	PUT_LINE( ".SIZ__" );
	PUT_LINE( tab & "LI" & tab & '8' );
	PUT_LINE( tab & "DIV" );

	PUT_LINE( tab & "CO_VAR" );
	PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
	NEW_LINE;

        end	COVAR_ALLOCATE;
		--------------

			-----------------
	procedure		LONGUEUR_LITTERAL							--| lot 30 : longueur en octets du litteral
	is		-----------------							--| initial (SIZ de son info / 8)
	begin
	  PUT_LINE( tab & "LCA" & tab & VC_STR & ".info_ptr" );
	  PUT_LINE( tab & "LA" );
	  PUT_LINE( tab & "LD" & tab & ", 0" );
	  PUT_LINE( tab & "LI" & tab & "3" );
	  PUT_LINE( tab & "SAR" );
	end	LONGUEUR_LITTERAL;
		-----------------


		------------------
      function	NB_DIMENSIONS_TYPE	return INTEGER				--| lot 62 : dimensions de TYPE_SPEC
      is	------------------
        NB	: INTEGER	:= 0;
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );
        IDX	: TREE;
      begin
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	NB := NB + 1;
        end loop;
        return  NB;
      end	NB_DIMENSIONS_TYPE;
	------------------

		-------------------------------
      procedure	INIT_NON_CONTRAINTE_PAR_DOUBLET	( INIT_EXP :TREE )
      is	-------------------------------
	--| Lot 62 (LRM 3.6.1) : objet NON contraint initialise par une valeur tableau qui a
	--| un doublet (objet entier, conversion, agregat multidimensionnel) : les bornes de
	--| l'objet sont celles de la valeur.  Modele de la branche tranche (commit 6), a N
	--| dimensions : doublet par CODE_ARRAY_OPERAND, __u partage son info (bornes
	--| immuables), longueur = produit des (LST_k - FST_k + 1) x COMP_SIZ / 8, deplacements
	--| numeriques de l'info (DESC_FST / DESC_LST, disposition d'un patron).
        NB_DIM	:constant INTEGER	:= NB_DIMENSIONS_TYPE;
      begin
	PUT_LINE( "VAR " & VC_STR & "__isrc, " & CODI.T_ADR );
	PUT_LINE( "VAR " & VC_STR & "__ilen, " & CODI.T_ADR );
	EXPRESSIONS.CODE_ARRAY_OPERAND( INIT_EXP, VC_STR & "__init", TYPE_SPEC );		-- @doublet source
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA , " & CODI.OFS_INFO );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );			-- __u := info de la valeur
	PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, 4" );			-- COMP_SIZ (bits)
	PUT_LINE( tab & "LI" & tab & '8' );
	PUT_LINE( tab & "DIV" );
	for  K in 1 .. NB_DIM  loop
	  PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u," & INTEGER'IMAGE( CODI.DESC_LST( K, NB_DIM ) ) );
	  PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u," & INTEGER'IMAGE( CODI.DESC_FST( K, NB_DIM ) ) );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "CLAMP0" );
	  PUT_LINE( tab & "MUL" );
	end loop;
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	PUT_LINE( tab & "CO_VAR" );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );			-- LEN
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA" );								-- @SRC = data_ptr du doublet
	PUT_LINE( tab & "BLKMOV" );
      end	INIT_NON_CONTRAINTE_PAR_DOUBLET;
	-------------------------------

		------------------------------
      procedure	UNCONSTRAINED_AGGREGATE_OBJECT	( AGG :TREE )
      is		------------------------------
	-- Objet non contraint initialise par agregat (RM83 4.3.2) :
	-- bornes deduites, bloc info ANONYME, __u re-pointe dessus.
	-- Idiome du doublet anonyme (cf. CODE_ARRAY_AGGREGATE_OPERAND).
	-- Deliberement conservateur : positionnel a cardinal statique,
	-- ou nomme a choix DN_NUMERIC_LITERAL (precedent
	-- IS_STATIC_INTEGER_BOUND). Tout le reste : refus BRUYANT.

        BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
        COMP_TYPE		: TREE		:= D( SM_COMP_TYPE, BASE_TYPE );
        COMP_BITS		: INTEGER := DI( CD_IMPL_SIZE, COMP_TYPE );
        COMP_BYTES		: INTEGER := COMP_BITS / CODI.STORAGE_UNIT;
        INFO_STR		:constant STRING	:= '_' & VC_STR & "__agg_info";

        SEEN_POSITIONAL	: BOOLEAN := FALSE;
        SEEN_NAMED		: BOOLEAN := FALSE;
        ALL_CHOICES_STATIC	: BOOLEAN := TRUE;
        NB_ELEMENTS		: NATURAL := 0;
        MIN_CHOICE		: INTEGER := INTEGER'LAST;
        MAX_CHOICE		: INTEGER := INTEGER'FIRST;

			-------
        procedure	EMIT_LI		( VALUE :INTEGER )
        is		-------
        begin
	if  VALUE < 0  then						-- convention LI 1 / NEG
	  PUT_LINE( tab & "LI" & tab & IMAGE( -VALUE ) );
	  PUT_LINE( tab & "NEG" );
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( VALUE ) );
	end if;
        end	EMIT_LI;
	-------

		----------------------
        function	IS_STATIC_CHOICE_EXP	( EXP :TREE ) return BOOLEAN
        is	----------------------
        begin
	return  EXP /= TREE_VOID  and then  EXP.TY = DN_NUMERIC_LITERAL;
        end	IS_STATIC_CHOICE_EXP;
		----------------------

		-----------------
        procedure	NOTE_CHOICE_VALUE	( VALUE :INTEGER )
        is	-----------------
        begin
	if  VALUE < MIN_CHOICE  then  MIN_CHOICE := VALUE;  end if;
	if  VALUE > MAX_CHOICE  then  MAX_CHOICE := VALUE;  end if;
        end	NOTE_CHOICE_VALUE;
		-----------------

		-----------------
        procedure	ANALYSE_AGGREGATE
        is	-----------------
	NORM_SEQ  : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	ASSOC	: TREE;
        begin
	while not  IS_EMPTY( NORM_SEQ )  loop
	  POP( NORM_SEQ, ASSOC );

	  if  ASSOC.TY = DN_NAMED  then
	    SEEN_NAMED := TRUE;
				-------------------
				ANALYSE_CHOICE_LIST:
	    declare
	      CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	      CH		: TREE;
	      EXP1	: TREE;
	      EXP2	: TREE;
	    begin
	      while not  IS_EMPTY( CHOICES )  loop
	        POP( CHOICES, CH );

	        if  CH.TY = DN_CHOICE_EXP  then
		EXP1 := D( AS_EXP, CH );
		if  IS_STATIC_CHOICE_EXP( EXP1 )  then
		  NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP1 ) );
		else
		  ALL_CHOICES_STATIC := FALSE;
		end if;

	        elsif  CH.TY = DN_CHOICE_RANGE  then
		EXP1 := D( AS_EXP1, D( AS_DISCRETE_RANGE, CH ) );
		EXP2 := D( AS_EXP2, D( AS_DISCRETE_RANGE, CH ) );
		if  IS_STATIC_CHOICE_EXP( EXP1 )
		  and then  IS_STATIC_CHOICE_EXP( EXP2 )
		then
		  if  DI( SM_VALUE, EXP1 ) > DI( SM_VALUE, EXP2 )  then			--| lot 93 (LRM 4.3.2) : intervalle NUL,
		    MIN_CHOICE := DI( SM_VALUE, EXP1 );					--| choix unique -- bornes L .. R telles
		    MAX_CHOICE := DI( SM_VALUE, EXP2 );					--| quelles (c36174a : (10 .. 9 => 'Q'))
		  else
		    NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP1 ) );
		    NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP2 ) );
		  end if;
		else
		  ALL_CHOICES_STATIC := FALSE;
		end if;

	        else							-- DN_CHOICE_OTHERS...
				-- others : bornes indeterminables sur objet
				-- non contraint (RM83 4.3.2), sem aurait du
				-- refuser -- refus bruyant par prudence.
		ALL_CHOICES_STATIC := FALSE;
	        end if;
	      end loop;
	    end	ANALYSE_CHOICE_LIST;
		-------------------
	  else								-- expression nue
	    SEEN_POSITIONAL := TRUE;
	    NB_ELEMENTS := NB_ELEMENTS + 1;
	  end if;
	end loop;
        end	ANALYSE_AGGREGATE;
		-----------------

		-----------------
        function	FIRST_INDEX_RANGE	return TREE
        is	-----------------
	-- Range du sous-type d'index (idiome ADD_INDEX_DIMENSION) ;
	-- verifie au passage que le type est MONO-dimensionnel.
	IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, BASE_TYPE ) );
	IDX	: TREE;
        begin
	POP( IDX_S, IDX );

	if not  IS_EMPTY( IDX_S )  then
	  PUT_LINE( "; COMPILE_ARRAY_VAR : agregat non contraint MULTIDIM non fait" );
	  raise PROGRAM_ERROR;
	end if;

	if  IDX.TY = DN_INDEX  then
	  return D( SM_RANGE, D( SM_TYPE_SPEC, IDX ) );
	else
	  return D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );
	end if;
        end	FIRST_INDEX_RANGE;
		-----------------

      begin									-- UNCONSTRAINED_AGGREGATE_OBJECT

        ANALYSE_AGGREGATE;

        if  SEEN_POSITIONAL  and  SEEN_NAMED  then				-- melange : illegal RM83 4.3
	PUT_LINE( "; COMPILE_ARRAY_VAR : agregat mixte positionnel/nomme" );
	raise PROGRAM_ERROR;
        end if;

        if  SEEN_NAMED  and then  not ALL_CHOICES_STATIC  then			--| lot 62 : choix NON statiques (c36304a) :
	INIT_NON_CONTRAINTE_PAR_DOUBLET( AGG );					--| bornes evaluees par l'agregat operande
	return;									--| (doublet, CHOIX_EVALUE du lot 36)
        end if;

        if  SEEN_POSITIONAL  and then  NB_ELEMENTS = 0  then
	PUT_LINE( "; COMPILE_ARRAY_VAR : agregat vide" );
	raise PROGRAM_ERROR;
        end if;

        -- ---- Bloc info anonyme (layout aligne sur virtual at 4) ----
        PUT_LINE( "namespace " & INFO_STR );
        PUT_LINE( "  VAR SIZ__, D" );
        PUT_LINE( "  VAR _COMP_SIZ, D" );
        PUT_LINE( "  VAR _FST_1, D" );
        PUT_LINE( "  VAR _LST_1, D" );
        PUT_LINE( "end namespace" );

        -- ---- Bornes deduites ; laisse COUNT en sommet de pile ----
        if  SEEN_POSITIONAL  then
				-- RM83 4.3.2 : FST = INDEX'FIRST,
				-- LST = FST + n - 1 (n statique).
				-----------------
				POSITIONAL_BOUNDS:
	declare
	  RNG	: TREE	:= FIRST_INDEX_RANGE;
	begin
	  EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );			-- INDEX'FIRST
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._FST_1" );
	  EMIT_LI( INTEGER( NB_ELEMENTS ) - 1 );
	  PUT_LINE( tab & "ADD" );
	  PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._LST_1" );
	  EMIT_LI( INTEGER( NB_ELEMENTS ) );				-- COUNT
	end	POSITIONAL_BOUNDS;
		-----------------
        else								-- nomme statique
				-- RM83 4.3.2 : bornes = min/max des choix
				-- (couverture contigue garantie par sem).
	EMIT_LI( MIN_CHOICE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._FST_1" );
	EMIT_LI( MAX_CHOICE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._LST_1" );
	if  MAX_CHOICE < MIN_CHOICE  then						-- COUNT (lot 93 : nul -> 0)
	  EMIT_LI( 0 );
	else
	  EMIT_LI( MAX_CHOICE - MIN_CHOICE + 1 );
	end if;
        end if;

        -- ---- COMP_SIZ ; SIZ := COUNT * COMP_BITS ----
        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._COMP_SIZ" );
        PUT_LINE( tab & "DUP" );						-- COUNT preserve pour l'allocation
        if  COMP_BITS /= 1  then
	PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	PUT_LINE( tab & "MUL" );
        end if;
        CODI.CONTROLE_TAILLE;										--| lot Booch A22
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & ".SIZ__" );

        -- ---- Allocation co-pile : COUNT * COMP_BYTES octets ----
        if  COMP_BYTES /= 1  then
	PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );
	PUT_LINE( tab & "MUL" );
        end if;
        PUT_LINE( tab & "CO_VAR" );
        PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
        if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
        NEW_LINE;

        -- ---- Re-pointer __u sur le bloc anonyme (ecrase use__info du type) ----
        PUT_LINE( tab & "LVA " & LVL_STR & ", " & INFO_STR & ".SIZ__" );
        PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
        if  CODI.DEBUG  then PUT( tab50 & "; array info ptr at __u (agregat, bornes deduites)" ); end if;
        NEW_LINE;

        -- ---- Donnees : chemin existant inchange ----
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
        EXPRESSIONS.CODE_AGGREGATE( AGG, TYPE_SPEC );

      end UNCONSTRAINED_AGGREGATE_OBJECT;
	------------------------------

      begin
        declare
	SOURCE_CONSTRAINT		: TREE		:= TREE_VOID;
        begin
	if  OBJECT_DECL /= TREE_VOID  and then  D( AS_TYPE_DEF, OBJECT_DECL ) /= TREE_VOID  then
	  declare
	    TYPE_DEF	: TREE	:= D( AS_TYPE_DEF, OBJECT_DECL );
	  begin
	    if  TYPE_DEF.TY = DN_SUBTYPE_INDICATION  then
	      SOURCE_CONSTRAINT := D( AS_CONSTRAINT, TYPE_DEF );
	    elsif  TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF  then
	      SOURCE_CONSTRAINT := D( AS_CONSTRAINT, TYPE_DEF );
	    end if;
	  end;
	end if;

	if  SOURCE_CONSTRAINT /= TREE_VOID  or else  DB( CD_COMPILED, TYPE_SPEC ) = FALSE  then
	  ANONYMOUS_SUBTYPE := TRUE;
	  USE_LOCAL_TYPE_INFO := TRUE;
	  PUT_LINE( LOCAL_TYPE_INFO_STR & " = '" & LOCAL_TYPE_INFO_STR & "'" );
	  PUT( "namespace " & LOCAL_TYPE_INFO_STR );
	  if  CODI.DEBUG  then PUT( tab50 & "; array var constrained array type info" ); end if;
	  NEW_LINE;
	  TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, SOURCE_CONSTRAINT );
	end if;
        end;

        TYPE_LEVEL := DI( CD_LEVEL, TYPE_SPEC );

        if  PAR_ADRESSE  then										-- lot 72 : clause d'adresse (LRM 13.5) --
	CELLULE_ADRESSE;									--| data_ptr := adresse donnee, pas d'allocation
        else
	PUT( "VAR " & VC_STR & "_disp, " & CODI.T_ADR );
	if  CODI.DEBUG  then PUT( tab50 & "; variable array : pointeur aux data" ); end if;
	NEW_LINE;
        end if;

        PUT( "VAR " & VC_STR & "__u, " & CODI.T_ADR );
        if  CODI.DEBUG  then PUT( tab50 & "; variable array : useinfo pointeur au rec info" ); end if;
        NEW_LINE;

        DI( CD_LEVEL, VC_NAME, INTEGER( LVL ) );

        PUT( tab & "LA" & INTEGER'IMAGE( TYPE_LEVEL ) & ", " );						-- LOAD ADDRESS FOR INFO
        PUT_TYPE_INFO_PREFIX;
        PUT_LINE( ".use__info" );

        PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
        if  CODI.DEBUG  then PUT( tab50 & "; array info ptr at __u" ); end if;
        NEW_LINE;
				----------
				INITIALIZE:
        declare
	INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        begin
	if  PAR_ADRESSE  then									-- lot 72 : les donnees sont a l'adresse donnee --
			--| ni allocation, ni partage des donnees d'un litteral : la valeur
			--| initiale s'ecrit A TRAVERS le data_ptr (LRM 13.5 : l'elaboration
			--| ecrit l'emplacement vise ; print_nod, detection d'endianite).
	  if  INIT_EXP = TREE_VOID  then
	    null;
	  elsif  TYPE_SPEC.TY = DN_ARRAY  then
	    CODI.TROU( "COMPILE_ARRAY_VAR clause d'adresse : objet non contraint", INIT_EXP );
	  elsif  INIT_EXP.TY = DN_AGGREGATE  then
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  elsif  INIT_EXP.TY = DN_QUALIFIED  and then  D( AS_EXP, INIT_EXP ).TY = DN_AGGREGATE  then
	    EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( INIT_EXP );					--| lot 89 (LRM 4.7)
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( D( AS_EXP, INIT_EXP ), TYPE_SPEC );
	  else
	    EXPRESSIONS.CODE_COPIE_TABLEAU( INIT_EXP, TYPE_SPEC, VC_STR & "_disp", VC_STR & "__u" );	--| longueurs controlees (lot 30)
	  end if;
	elsif  INIT_EXP /= TREE_VOID  then

	  if  TYPE_SPEC.TY /= DN_ARRAY								--| lot 30 : objet CONTRAINT, valeur convertie
	    and then  INIT_EXP.TY /= DN_AGGREGATE							--| implicitement a son sous-type (LRM 3.2.1, 5.2.1) :
	    and then  INIT_EXP.TY /= DN_QUALIFIED							--| longueurs controlees, bornes de l'objet
	    and then  not ( ( INIT_EXP.TY = DN_INDEXED  or else  INIT_EXP.TY = DN_SELECTED )		--| composant tableau inline : copie
			    and then  not CODI.EST_SELECTION_DYNAMIQUE( INIT_EXP ) )		--| non controlee, comme avant (bornes
	  then											--| du composant non re-emissibles)
	    COVAR_ALLOCATE;
	    EXPRESSIONS.CODE_COPIE_TABLEAU( INIT_EXP, TYPE_SPEC, VC_STR & "_disp", VC_STR & "__u" );

	  elsif  INIT_EXP.TY = DN_STRING_LITERAL							-- objet NON contraint : bornes du litteral
	  then
	    EXPRESSIONS.CODE_DOUBLET_LITTERAL( INIT_EXP, VC_STR,						--| lot 88 (LRM 4.2) : info aux bornes
			TYPE_CTX => CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ),		--| S'FIRST .. ; seul info_ptr est lu
			CONTROLE_NUL => TRUE );
	    PUT_LINE( tab & "LA , " & CODI.OFS_INFO );							--| du doublet (data_ptr : le STR)
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );

	    if  VC_NAME.TY = DN_CONSTANT_ID  then							-- vraie constante chaine : donnees partagees
	      PUT_LINE( tab & "LCA" & tab & VC_STR & ".data_ptr" );
	      PUT_LINE( tab & "LA" );
	    else											--| lot 30 : VARIABLE -- copie propre ; partager
	      LONGUEUR_LITTERAL;								--| les donnees du litteral transmettait les
	      PUT_LINE( tab & "CO_VAR" );								--| modifications aux elaborations suivantes
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	      LONGUEUR_LITTERAL;									-- LEN
	      PUT_LINE( tab & "LCA" & tab & VC_STR & ".data_ptr" );
	      PUT_LINE( tab & "LA" );									-- @SRC
	      PUT_LINE( tab & "BLKMOV" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    end if;
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
	    NEW_LINE;

	  elsif  INIT_EXP.TY = DN_FUNCTION_CALL								-- retour de STRING par fonction par exemple
	  then
	    EXPRESSIONS.CODE_EXP( INIT_EXP );								-- appel fonction, resultat = adresse du descripteur

	    PUT_LINE( tab & "DUP" );									-- dupliquer l'adresse du descripteur
	    PUT_LINE( tab & "LA" );									-- charger data_ptr (qword a offset 0)
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array data ptr from function result" ); end if;
	    NEW_LINE;

	    PUT_LINE( tab & "LA , " & CODI.OFS_INFO );						-- offset +8 pour info_ptr
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array info ptr from function result" ); end if;
	    NEW_LINE;


	  elsif  INIT_EXP.TY = DN_AGGREGATE  then
	    if  TYPE_SPEC.TY = DN_ARRAY  and then  NB_DIMENSIONS_TYPE > 1  then			--| lot 62 : agregat MULTIDIMENSIONNEL
	      INIT_NON_CONTRAINTE_PAR_DOUBLET( INIT_EXP );							--| (c36174a, c36304a) : doublet (lot 35)
	    elsif  TYPE_SPEC.TY = DN_ARRAY  then								-- objet NON contraint : bornes déduites
	      UNCONSTRAINED_AGGREGATE_OBJECT( INIT_EXP );							-- nouveau, ci-dessous

	    else
	      COVAR_ALLOCATE;
	      if  CODI.DEBUG  then PUT( tab50 & "; array data aggregate" ); end if;
	      NEW_LINE;

	      PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	      if  USE_LOCAL_TYPE_INFO  and then  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY  then		--| lot 93 : bornes du patron local
	        EXPRESSIONS.CODE_AGGREGATE_INFO( INIT_EXP, TYPE_SPEC, LOCAL_TYPE_INFO_STR );		--| (H evalue une fois, c32107a)
	      else
	        EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	      end if;
	    end if;


	  elsif  INIT_EXP.TY = DN_QUALIFIED  then
  -- Initialiseur tableau qualifie : P.E2'(4 => 8, 5 => 3, OTHERS => 1).
  -- Il faut allouer l'objet destination ici, puis coder l'agregat
  -- dans les donnees de cet objet. CODE_QUALIFIED seul construit
  -- une valeur d'expression et ne remplace pas l'initialisation.
	    declare
	      QUAL_EXP : TREE := D( AS_EXP, INIT_EXP );
	    begin
	      if  QUAL_EXP.TY = DN_AGGREGATE  then
	        EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( INIT_EXP );				--| lot 89 (LRM 4.7)
	        COVAR_ALLOCATE;
	        if  CODI.DEBUG  then
		PUT( tab50 & "; array data qualified aggregate" );
	        end if;
	        NEW_LINE;

	        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	        EXPRESSIONS.CODE_AGGREGATE( QUAL_EXP, TYPE_SPEC );

	      else
      -- Repli defensif : expression qualifiee non-agregat retournant
      -- un doublet tableau ; on copie les donnees vers la destination.
	        if  TYPE_SPEC.TY = DN_ARRAY  then
	          CODI.TROU( "COMPILE_ARRAY_VAR init NON CONTRAINTE par qualifie non-agregat (remede : modele tranche, commit 6)", INIT_EXP );
	        end if;
	        COVAR_ALLOCATE;
	        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	        PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );
	        PUT_TYPE_INFO_PREFIX;
	        PUT_LINE( ".SIZ__" );
	        PUT_LINE( tab & "LI" & tab & '8' );
	        PUT_LINE( tab & "DIV" );
	        EXPRESSIONS.CODE_EXP( INIT_EXP );
	        PUT_LINE( tab & "LA" );
	        PUT_LINE( tab & "BLKMOV" );
	      end if;
	    end;

	  elsif  INIT_EXP.TY = DN_FUNCTION_CALL  then
	    EXPRESSIONS.CODE_EXP( INIT_EXP );

	  elsif  ( INIT_EXP.TY = DN_SELECTED
		  and then  D( SM_DEFN, D( AS_DESIGNATOR, INIT_EXP ) ).TY /= DN_FUNCTION_ID
		  and then  D( SM_DEFN, D( AS_DESIGNATOR, INIT_EXP ) ).TY /= DN_OPERATOR_ID )
	    or else  INIT_EXP.TY = DN_INDEXED
	  then
	  -- Initialiseur composant tableau INLINE (TXT := HTABLE(I).HN) : le
	  -- composant n'a pas de doublet {_disp,__u} propre, et la retombee
	  -- "non gere" ci-dessous laissait VC_disp NON ALLOUE -- deuxieme
	  -- segfault du bootstrap (GRMR_OPS.GRMR_OP_IMAGE), frere de celui de
	  -- HASH_SEARCH corrige dans CODE_ARRAY_OPERAND.  Allouer la destination
	  -- puis BLKMOV depuis l'@data du composant, obtenue directement par
	  -- CODE_OBJECT_ADDRESS (pas de doublet a dereferencer : PAS de "LA ,0",
	  -- contrairement au repli defensif de la branche DN_QUALIFIED).
	  -- Le designator fonction (P.F sans parametre) reste hors perimetre :
	  -- il retombe comme avant dans la branche bruyante.
	    if  TYPE_SPEC.TY = DN_ARRAY  then
	    -- OBJET NON CONTRAINT init par COMPOSANT inline (ITEM_NAME :=
	    -- BLTN_TEXT_ARRAY(OP_NAME), TROU leve par FIX_PRE, 6 aout) : bornes
	    -- DEDUITES du sous-type du composant.  CODE_ARRAY_OPERAND (promu au
	    -- spec, commit 8) normalise le composant en DOUBLET -- bornes
	    -- re-emises au perimetre du commit 3, bruyant au-dela -- puis meme
	    -- modele que la tranche non contrainte (commit 6).
	      PUT_LINE( "VAR " & VC_STR & "__isrc, " & CODI.T_ADR );
	      PUT_LINE( "VAR " & VC_STR & "__ilen, " & CODI.T_ADR );
	      EXPRESSIONS.CODE_ARRAY_OPERAND( INIT_EXP, VC_STR & "__init", TYPE_SPEC );		-- @doublet source
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA , " & CODI.OFS_INFO );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );			-- __u := info du composant normalise
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".LST_1" );
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".FST_1" );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "MUL" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );			-- LEN
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA" );								-- @SRC = data_ptr du doublet
	      PUT_LINE( tab & "BLKMOV" );
	    else
	      COVAR_ALLOCATE;
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- @DST
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LEN en octets : SIZ destination / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      EXPRESSIONS.CODE_OBJECT_ADDRESS( INIT_EXP );							-- @SRC = @data du composant
	      PUT_LINE( tab & "BLKMOV" );
	    end if;

	  elsif  INIT_EXP.TY = DN_SLICE  then
	  -- Initialiseur TRANCHE (TEMP_STRING := OP_TEXT(II..II+1), TRONQ :=
	  -- IMAGE(4..IMAGE'LENGTH) dans LEX.LEX_IMAGE) : troisieme membre de la
	  -- famille "operande sans doublet propre" -- la retombee "non gere"
	  -- laissait la aussi VC_disp NON ALLOUE (defaillance differee au premier
	  -- usage : CE ou segfault chez l'appelant, cf. HASH_POS).  CODE_SLICE en
	  -- mode SOURCE fabrique le doublet anonyme de la tranche (bornes de la
	  -- slice) ; ensuite meme copie que le repli defensif DN_QUALIFIED :
	  -- extraction du data_ptr par "LA ,0" puis BLKMOV vers la destination.

	    if  TYPE_SPEC.TY = DN_ARRAY  then
	    -- OBJET NON CONTRAINT init par tranche (NOM_TEXTE := CMD(1..N), classif
	    -- 6 aout, segfault OPEN) : bornes DEDUITES de la tranche (RM83 3.6.1).
	    -- L'ancien chemin lisait SIZ=-1 du PATRON pour l'allocation et laissait
	    -- __u sur le patron.  Le doublet source de CODE_SLICE porte l'info
	    -- NORMALISEE 1..len dans le frame courant : __u la partage, la longueur
	    -- s'y lit par l'idiome LId du "&".
	      PUT_LINE( "VAR " & VC_STR & "__isrc, " & CODI.T_ADR );					-- @doublet source (scratch)
	      PUT_LINE( "VAR " & VC_STR & "__ilen, " & CODI.T_ADR );					-- longueur en octets (scratch)
	      EXPRESSIONS.CODE_SLICE( INIT_EXP, IS_DESTINATION => FALSE );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA , " & CODI.OFS_INFO );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );			-- __u := info normalisee 1..len
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".LST_1" );
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".FST_1" );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );
	      PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, " & TYPE_NAME_STR & ".COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "MUL" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );			-- LEN
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	      PUT_LINE( tab & "LA" );								-- @SRC = data_ptr du doublet
	      PUT_LINE( tab & "BLKMOV" );
	    else
	      COVAR_ALLOCATE;
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- @DST
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LEN en octets : SIZ destination / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      EXPRESSIONS.CODE_SLICE( INIT_EXP, IS_DESTINATION => FALSE );					-- @doublet de la tranche
	      PUT_LINE( tab & "LA" );									-- @SRC = data_ptr du doublet
	      PUT_LINE( tab & "BLKMOV" );
	    end if;

	  elsif  INIT_EXP.TY = DN_USED_OBJECT_ID
	  or else  INIT_EXP.TY = DN_CONVERSION  then
	  -- Chantier C4 (recensement 28/07, 3 traversees : nod_walk, vis_util,
	  -- expander-expressions ; temoin ARRINI1) : X : ARR := Y, init par
	  -- OBJET ENTIER -- allocation puis copie, modele exact de la branche
	  -- tranche ci-dessus.  @SRC par la regle unique CCDA (@doublet -> La) ;
	  -- la regle etant TRANSPARENTE aux conversions depuis C1-ter, la forme
	  -- X : ARR := ARR(Z) (Z derive) passe par le meme chemin.  L'init par
	  -- APPEL DE FONCTION reste au TROU ci-dessous : protocole << lieu
	  -- resultat >> des fonctions a resultat composite SUSPENDU (carnet,
	  -- preuve CONV_DER1 v1 du 30/07) -- le bilan prescrivait cette forme
	  -- au temoin, il precedait la preuve.
	    if  TYPE_SPEC.TY = DN_ARRAY  then
			--| Lot 62 (LRM 3.6.1) : X : ARR := Y, ou ARR (Z), ARR NON contraint.
	      INIT_NON_CONTRAINTE_PAR_DOUBLET( INIT_EXP );
	    else
	      COVAR_ALLOCATE;
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- @DST
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LEN en octets : SIZ destination / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );						-- @SRC (@doublet -> La par la regle)
	      PUT_LINE( tab & "BLKMOV" );
	    end if;

	  else
	    CODI.TROU( "COMPILE_ARRAY_VAR forme d'initialisation", INIT_EXP );				--| vague 5 : ni allocation ni init emises ;
												--| reste : DN_FUNCTION_CALL (chantier suspendu)
	  end if;

	else											-- PAS D'INITIALISATION, ALLOUER
	  COVAR_ALLOCATE;
	  if  EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then							--| lot 27 : composants records dynamiques
	    declare
	      LEN	:constant STRING	:= VC_STR & "__ilg";
	      PAS	:constant STRING	:= VC_STR & "__ips";
	      GAB	:constant STRING	:= VC_STR & "__igb";
	    begin
	      PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & PAS & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & GAB & ", " & CODI.T_ADR );
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );					--| longueur en octets : SIZ / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & LEN );
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );					--| pas en octets : COMP_SIZ / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( "._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & PAS );
	      if  ELEMENT_TABLEAU( TYPE_SPEC ).TY = DN_CONSTRAINED_RECORD  then			--| composant contraint : gabarit du type
	        PUT( tab & "LA" & tab & IMAGE( TYPE_LEVEL ) & ", " );
	        PUT_TYPE_INFO_PREFIX;
	        PUT_LINE( "._GABARIT" );
	      else										--| non contraint : gabarit aux defauts,
	        CODE_OBJET_DYNAMIQUE( ELEMENT_TABLEAU( TYPE_SPEC ), ( TREE_NIL, TREE_NIL ),		--| controle maintenant (LRM 3.7.2)
				SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );
	      end if;
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & GAB );
	      CODE_INIT_IMPLICITE_TABLEAU( TYPE_SPEC, VC_STR & "_disp", LEN, PAS, GAB );
	    end;
	  elsif  A_INIT_IMPLICITE_TYPE( TYPE_SPEC )  then							--| lot 26 : composants records (LRM 3.2.1)
	    declare
	      LEN	:constant STRING	:= VC_STR & "__ilg";
	    begin
	      PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );						--| longueur en octets : SIZ / 8
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & LEN );
	      CODE_INIT_IMPLICITE_TABLEAU( TYPE_SPEC, VC_STR & "_disp", LEN );
	    end;
	  end if;

	end if;
        end			INITIALIZE;
				----------

        DI( CD_LEVEL,	VC_NAME, INTEGER( LVL ) );
        DB( CD_COMPILED,	VC_NAME, TRUE );

      end COMPILE_ARRAY_VAR;
	-----------------


		------------------
      procedure	COMPILE_RECORD_VAR		( VC_NAME, TYPE_SPEC :TREE )
      is		------------------

        VC_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR		:constant STRING	:= IMAGE( LVL );
        TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        OBJET_MUTABLE	: BOOLEAN;

      begin
        OBJET_MUTABLE := CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )					--| option B : objet NON CONTRAINT = variable d'un
		   and then  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD					--| type a defauts : taille MAXIMALE, discriminants
		   and then  VC_NAME.TY /= DN_CONSTANT_ID						--| modifiables (etape 3).  Une constante, ou une
		   and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC );				--| variable initialisee d'un type sans defauts, est
											--| contrainte par sa valeur (LRM 3.7.2).

        declare
	PAR_ADRESSE	: BOOLEAN		:= VC_ADDRESS /= TREE_VOID;					-- lot 72 : clause d'adresse (LRM 13.5)
        begin
	if  PAR_ADRESSE  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  CODI.TROU( "COMPILE_RECORD_VAR clause d'adresse : record dynamique (option B)", VC_NAME );
	end if;

	if  PAR_ADRESSE  then										--| cellule-adresse = data_ptr, pas de __dat ;
	  CELLULE_ADRESSE;									--| valeurs initiales ou implicites ecrites
	  PUT( "VAR " & VC_STR & "__u, " & CODI.T_ADR );						--| A TRAVERS (agregat, BLKMOV, discriminants)
	  if  CODI.DEBUG  then  PUT( tab50 & "; variable record : pointeur aux useinfo" ); end if;
	  NEW_LINE;

	else
	  PUT( "VAR " & VC_STR & "_disp, " & CODI.T_ADR );						-- Ptr to rec
	  if  CODI.DEBUG  then  PUT( tab50 & "; variable record : pointeur aux data record" ); end if;
	  NEW_LINE;
	  PUT( "VAR " & VC_STR & "__u, " & CODI.T_ADR );						-- Ptr to rec
	  if  CODI.DEBUG  then  PUT( tab50 & "; variable record : pointeur aux useinfo" ); end if;
	  NEW_LINE;

	  PUT( "VAR " & VC_STR & "__dat, " );								-- Espace data
	  REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".size" );

	  PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__dat" );
	  PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- Stocker l'adresse du rec dans le ptr
	  if  CODI.DEBUG   then  PUT( tab50 & "; record fin" ); end if;
	  NEW_LINE;
	end if;
        end;

        if  A_PATRON_CONTRAINTE( TYPE_SPEC )							--| lot 51 (LRM 3.7.4) : objet CONTRAINT
          and then  ( ( TYPE_SPEC.TY = DN_CONSTRAINED_RECORD						--| d'un sous-type anonyme (C : R (3)), ou
		      and then  not ( ( TYPE_NAME.TY = DN_SUBTYPE_ID  or else  TYPE_NAME.TY = DN_TYPE_ID )	--| constante : patron anonyme contraint
				      and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC )		--| (un sous-type nomme a le sien)
			      and then  not ( TYPE_NAME.TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID		--| lot 102 : prive complete par un
				      and then  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_NAME ) ) = TYPE_SPEC ) )	--| sous-type contraint (son patron)
		    or else  VC_NAME.TY = DN_CONSTANT_ID )
        then
	CODE_PATRON_CONTRAINT( VC_STR & "__pat", TYPE_SPEC );
	PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__pat" );
        else
	PUT( tab & "LVA" & tab & LVL_STR & ", " );
	REGIONS_PATH( TYPE_NAME );
	PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
        end if;
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );

        DI( CD_LEVEL, VC_NAME, INTEGER( LVL ) );									--| constante differee : recopie sur SM_FIRST
        DB( CD_COMPILED,  VC_NAME, TRUE );										--| a la fin de CODE_VC_NAME (toutes sortes)

        if  INIT_EXP /= TREE_VOID  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
			--| Option B : objet dynamique INITIALISE.
			--| Agregat : objet neuf dont les discriminants sont ceux de l'agregat
			--| (tete de SM_NORMALIZED_COMP_S), puis remplissage complet.
			--| Expression : copie integrale (__TAILLE de la SOURCE) -- les OFS
			--| des descripteurs sont relatifs, la copie est donc coherente.
			--| (Controle de discriminants, LRM 4.6/5.2 : a faire.)
	if  OBJET_MUTABLE  then
			--| Etape 3 : variable NON CONTRAINTE initialisee -- objet de taille
			--| maximale aux discriminants par defaut, puis AFFECTATION de la
			--| valeur (discriminants libres : ni controle, ni taille figee).
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => FALSE, MUTABLE => TRUE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	  if  INIT_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  else
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( INIT_EXP, TYPE_SPEC );
	  end if;

	elsif  INIT_EXP.TY = DN_AGGREGATE  then
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, INIT_EXP ) ), SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	  EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );						-- consomme @objet
	  if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 : idem, objet dynamique
	    PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );
	    PUT_LINE( tab & "DROP" );
	  end if;
	else
	  declare
	    PRE		:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 94 : contrainte d'abord (c32001e)
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & SRC & ", " & CODI.T_ADR );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );					-- @data source (regle n 112)
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );	--| lot 86 (LRM 3.2.1, 3.7.2)
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC );
	    PUT( tab & "LID" & tab & LVL_STR & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	    PUT( tab & "LID" & tab & LVL_STR & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );					-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & SRC );					-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "LI" & tab & "0" );								-- objet CONTRAINT, meme si la
	    PUT( tab & "SID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );				-- source etait mutable
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
	  end;
	end if;

        elsif  INIT_EXP.TY = DN_AGGREGATE  then
	declare
	  PRE	:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 93 : contrainte d'abord (c32107a)
	begin
	PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );					-- Adresse de debut data
	EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 (LRM 3.2.1, 3.7.2) : objet
	  PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );				--| d'un sous-type contraint, valeur
	  EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );		--| agregat (c37209b)
	  PUT_LINE( tab & "DROP" );
	end if;
	end;


        elsif  INIT_EXP /= TREE_VOID  then
	declare
	  PRE	:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 94 : contrainte d'abord (c32001e)
	begin
	-- Initialisation par expression quelconque (function_call, variable, ...) retournant un record
	-- @DST = data_ptr de la variable destination
	PUT_LINE( tab & "LA  " & LVL_STR & ", " & VC_STR & "_disp" );   -- @DST

	declare
	  TYPE_NAME2  : TREE	  := D( XD_SOURCE_NAME, TYPE_SPEC );
	  TN_STR2	    : constant STRING := '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME2 ) );
	begin
	  PUT( tab & "LI" & tab );
	  CODI.REGIONS_PATH( TYPE_NAME2 );
	  PUT_LINE( TN_STR2 & ".size" );			     -- LEN
	end;
			--| TTAIL1 (7/08) : miroir du n 112 au site de DECLARATION -- le
			--| "LA ,0" inconditionnel supposait un @doublet, mais une reference
			--| de composante (T_TAIL := S.NEXT, IDL_MAN.APPEND) produit l @data
			--| nue : le La lisait un data comme un data_ptr, la VALEUR 32 bits
			--| du TREE devenait l adresse source du BLKMOV (T_TAIL =
			--| [DN_ROOT,P0,L0], puis CONSTRAINT_ERROR au check de gamme
			--| CUR_VP := T.PG dans DABS). Regle unique n 112 :
			--| CODE_COMPOSITE_DATA_ADDRESS discrimine le La par producteur.
	EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );	     -- @SRC = @data source
	EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );		--| lot 86 (LRM 3.2.1, 3.7.2) : objet contraint

	PUT_LINE( tab & "BLKMOV" );
	end;

        else
				-- Pilier 3.7 : elaboration des VALEURS de discriminants.
				-- Vue contrainte : SM_NORMALIZED_DSCRMT_S (expressions dans
				-- l'ordre des discriminants du record de base).
				-- Type a defauts (3.7.1) : SM_INIT_EXP des DISCRIMINANT_ID.
				-- Les offsets sont adresses via le namespace du record de BASE
				-- (les vues contraintes, nommees ou anonymes, n'ont que des alias).
	declare
	  BASE_REC	: TREE	:= TYPE_SPEC;
	  DSCRMT_EXP_S	: SEQ_TYPE;
	  USE_NORM	: BOOLEAN := FALSE;
	begin
	  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then
	    BASE_REC     := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );			-- base PRIVEE possible : sans percage,
	    DSCRMT_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) );			-- les discriminants n'etaient pas ecrits
	    USE_NORM     := TRUE;
	  end if;

	  if  BASE_REC.TY = DN_RECORD  then
	    declare
	      BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
	      BASE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, BASE_NAME ) );
	      DSCRMT_DECL_S : SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
	      DSCRMT_DECL	: TREE;
	      DSCRMT_EXP	: TREE;
	    begin
	      while  not IS_EMPTY( DSCRMT_DECL_S )  loop
	        POP( DSCRMT_DECL_S, DSCRMT_DECL );
	        declare
		DISCR_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
		DISCR_ID  : TREE;
	        begin
		while  not IS_EMPTY( DISCR_ID_S )  loop
		  POP( DISCR_ID_S, DISCR_ID );

		  if  USE_NORM  then
		    if  IS_EMPTY( DSCRMT_EXP_S )  then
		      PUT_LINE( "; COMPILE_RECORD_VAR : contrainte normalisee incomplete" );
		      raise PROGRAM_ERROR;
		    end if;
		    POP( DSCRMT_EXP_S, DSCRMT_EXP );
		  else
		    DSCRMT_EXP := D( SM_INIT_EXP, DISCR_ID );		-- defaut eventuel (3.7.1)
		  end if;

		  if  DSCRMT_EXP /= TREE_VOID  and then  DSCRMT_EXP /= TREE_NIL  then

		    if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( DISCR_ID )  then
		      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VC_STR & "_disp" );				-- @data du record (meme idiome que BLKMOV)
		      REPRESENTED_ITEMS.CODE_STORE_REP_COMPONENT( DISCR_ID, DSCRMT_EXP );

		    elsif  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
		      PUT_LINE( "; COMPILE_RECORD_VAR : composant sans comp_rep dans un record represente" );
		      raise PROGRAM_ERROR;

		    else
		      PUT( tab & "LIVA " & LVL_STR & ", " );
		      CODI.REGIONS_PATH( VC_NAME );
		      PUT( VC_STR & "_disp, " );

		      CODI.REGIONS_PATH( BASE_NAME );
		      PUT_LINE( BASE_STR & "." & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		      EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( TYPE_SPEC, TREE_VOID, DISCR_ID, DSCRMT_EXP );	-- valeur ELABOREE d'un sous-type nomme
		      EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) );	-- LRM 3.7.2 : valeur dans le sous-type
		      PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) );
		    end if;
		  end if;
		end loop;
	        end;
	      end loop;
	    end;
	  end if;
	end;

				-- Option B : record a composants dynamiques.  La partie
				-- statique (discriminants poses) est dans __dat ; on calcule
				-- descripteurs et __TAILLE, puis on reloge l'objet dans un
				-- bloc co-pile de __TAILLE octets (copie de la partie statique).
	if  OBJET_MUTABLE  then
			--| Etape 3 : variable NON CONTRAINTE -- bloc de taille maximale,
			--| discriminants par defaut, __MUTABLE = 1.
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => FALSE, MUTABLE => TRUE );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );

	elsif  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  declare
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
	    BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
	    BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE_REC );
	  begin
	    CODE_INIT_DESCRIPTEURS( TYPE_SPEC, LVL, VC_STR & "_disp" );
	    PUT_LINE( tab & "LI" & tab & "0" );								-- objet CONTRAINT
	    PUT( tab & "SID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".__MUTABLE" );

	    PUT( tab & "LID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );			-- __TAILLE
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".__TAILLE" );
	    PUT_LINE( tab & "CO_VAR" );								-- @bloc
	    PUT_LINE( tab & "DUP" );								-- @DST
	    PUT( tab & "LI" & tab );								-- LEN = partie statique
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".size" );
	    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__dat" );			-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- l'objet est desormais le bloc
	    if  A_COMPOSANTS_RECORDS( BASE_REC )  then						--| lot 31 : composants records poses en place
	      CODE_POSER_COMPOSANTS_RECORDS( BASE_REC, LVL, VC_STR & "_disp" );
	    end if;
	  end;
	end if;

				-- No explicit aggregate : initialize
				-- fields that have default values
				-- (objet record courant : un defaut peut lire un
				-- discriminant, LRM 3.7.1)
	CODE_INIT_IMPLICITE( TYPE_SPEC, VC_STR & "_disp" );						--| lot 25 : variantes, composants records
        end if;
      end COMPILE_RECORD_VAR;
	------------------


		--------------------------
      procedure	ELABORER_SOUS_TYPE_ANONYME
      is		--------------------------
	-- Lot 66 (LRM 3.3.1, 3.3.2) : X : T RANGE A .. B.  La contrainte anonyme est
	-- evaluee a l'elaboration de l'objet ; ses bornes sont rangees dans _X__sta,
	-- ou le controle de gamme les lit (CONTROLES.CODE_RANGE_CHECK).  Meme critere
	-- d'anonymat que l'elision du controle (piege n 80), et contrainte ecrite.
	-- Pas dans un corps generique partage.  A, B : T RANGE .. : noeud partage,
	-- contrainte evaluee pour chaque objet (LRM 3.2, c32001a) ; la note
	-- designe le dernier objet elabore.
        BASE	: TREE;
        SOURCE	: TREE;
        RNG	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        SIZE_CHAR	: CHARACTER;
      begin
        if  not CODI.CHECKS_ENABLED  then
	return;
        end if;
        if  TYPE_SPEC.TY /= DN_INTEGER  and  TYPE_SPEC.TY /= DN_ENUMERATION
	and  TYPE_SPEC.TY /= DN_FLOAT  and  TYPE_SPEC.TY /= DN_FIXED
        then
	return;
        end if;
        BASE   := D( SM_BASE_TYPE, TYPE_SPEC );
        SOURCE := D( XD_SOURCE_NAME, TYPE_SPEC );
        RNG    := D( SM_RANGE, TYPE_SPEC );
        if  BASE = TREE_VOID  or else  BASE = TREE_NIL  or else  BASE = TYPE_SPEC  then
	return;
        end if;
        if  SOURCE /= D( XD_SOURCE_NAME, BASE )
	or else  ( SOURCE.TY in CLASS_TYPE_NAME  and then  D( SM_TYPE_SPEC, SOURCE ) = TYPE_SPEC )
        then
	return;											--| sous-type nomme
        end if;
        if  OBJECT_DECL = TREE_VOID									--| contrainte ECRITE dans la declaration :
	or else  D( AS_TYPE_DEF, OBJECT_DECL ).TY /= DN_SUBTYPE_INDICATION				--| un noeud partage (premier sous-type d'un
	or else  ( D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE			--| derive, TIME de CALENDAR) a le meme
	  and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE_ATTRIBUTE )	--| XD_SOURCE_NAME que sa base ; lot 87 :
        then											--| ou T RANGE A'RANGE (c36204c)
	return;
        end if;
        if  RNG = TREE_VOID  or else  RNG = TREE_NIL
	or else  ( RNG.TY /= DN_RANGE  and then  RNG.TY /= DN_RANGE_ATTRIBUTE )
        then
	return;
        end if;

        SIZE_CHAR := OPER_SIZ_CHAR( TYPE_SPEC );
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
        PUT_LINE( "end namespace" );
        NOTER_SOUS_TYPE_ANONYME( TYPE_SPEC, VC_NAME );

        declare										--| compatibilite avec la marque (LRM 3.3.2)
	MARQUE	: TREE	:= D( AS_NAME, D( AS_TYPE_DEF, OBJECT_DECL ) );
        begin
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	  and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	then
	  TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE( TYPE_SPEC,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	end if;
        end;

      end ELABORER_SOUS_TYPE_ANONYME;
	--------------------------


		-----------------------
      procedure	ELABORER_ACCES_ANONYME	( TABLEAU_FAIT :out BOOLEAN )
      is		-----------------------
	-- Lot 94 (LRM 3.2, 3.8, c32001d) : X : ACC (E) := ... ; la contrainte du designe
	-- est evaluee une fois, a l'elaboration de X, et rangee dans _X__sta (__D_<discr>) ;
	-- les controles (compatibilite, valeur initiale) la relisent.  A, B : ACC (E) :
	-- noeud partage, une evaluation par objet ; la note designe le dernier objet.
	-- Designe tableau, ACC (L .. R) a bornes non statiques : bornes rangees dans
	-- _X__sta (FST_k, LST_k), controlees ici (TABLEAU_FAIT : plus de
	-- CONTROLER_COMPATIBILITE), relues par CODE_ACCESS_CONSTRAINT_CHECK (c32107a G).
        T	: TREE		:= D( SM_OBJ_TYPE, VC_NAME );
        DES	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

		------
        procedure	BORNES_TABLEAU
        is		------
	  IDX_S	: SEQ_TYPE;
	  BASE_S	: SEQ_TYPE;
	  IDX	: TREE;
	  BI	: TREE;
	  RNG	: TREE;
	  K	: NATURAL	:= 0;
	  DYN	: BOOLEAN	:= FALSE;
        begin
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    RNG := D( SM_RANGE, CODI.FULL_TYPE_VIEW( IDX ) );
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
	      return;
	    end if;
	    if  CODI.VALEUR_OU_VIDE( D( AS_EXP1, RNG ) ) = TREE_VOID
	      or else  CODI.VALEUR_OU_VIDE( D( AS_EXP2, RNG ) ) = TREE_VOID
	    then
	      DYN := TRUE;
	    end if;
	  end loop;
	  if  not DYN  then
	    return;
	  end if;
	  PUT_LINE( NOM & " = '" & NOM & "'" );
	  PUT_LINE( "namespace " & NOM );
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    K := K + 1;
	    RNG := D( SM_RANGE, CODI.FULL_TYPE_VIEW( IDX ) );
	    PUT_LINE( "VAR FST_" & IMAGE( K ) & ", " & CODI.T_MOT );
	    PUT_LINE( "VAR LST_" & IMAGE( K ) & ", " & CODI.T_MOT );
	    EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
	    PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_S & ", FST_" & IMAGE( K ) );
	    EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
	    PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_S & ", LST_" & IMAGE( K ) );
	  end loop;
	  PUT_LINE( "end namespace" );
	  IDX_S  := LIST( D( SM_INDEX_SUBTYPE_S, DES ) );					--| LRM 3.6.1 : intervalle non nul
	  BASE_S := LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, DES ) ) ) );	--| dans le sous-type d'indice
	  K := 0;
	  while  not IS_EMPTY( IDX_S )  and then  not IS_EMPTY( BASE_S )  loop
	    POP( IDX_S, IDX );
	    POP( BASE_S, BI );
	    K := K + 1;
	    BI := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BI ) );
	    if  DI( CD_IMPL_SIZE, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BI ) ) ) <= 32  then
	      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( BI, BI, "L" & CODI.T_MOT, LVL_S & ", " & NOM & ".FST_" & IMAGE( K ),
					       LVL_S & ", " & NOM & ".LST_" & IMAGE( K ) );
	    end if;
	  end loop;
	  DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	  NOTER_SOUS_TYPE_ANONYME( T, VC_NAME );
	  TABLEAU_FAIT := TRUE;
        end	BORNES_TABLEAU;
		--------------

      begin
        TABLEAU_FAIT := FALSE;
        if  not CODI.CHECKS_ENABLED  then
	return;
        end if;
        DES := CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) );
        if  DES.TY = DN_CONSTRAINED_ARRAY  then
	BORNES_TABLEAU;
	return;
        end if;
        if  DES.TY /= DN_CONSTRAINED_RECORD  then
	return;
        end if;
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );
        PUT_LINE( "end namespace" );
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        NOTER_SOUS_TYPE_ANONYME( T, VC_NAME );
      end	ELABORER_ACCES_ANONYME;
	----------------------


		---------------------------
      procedure	ELABORER_COMPOSANT_ANONYME
      is		---------------------------
	-- Lot 94 (LRM 3.6.1, 3.2, c32107a C) : X : ARRAY (...) OF T RANGE L .. R ; le
	-- sous-type composant anonyme d'un tableau anonyme est elabore avec X, ses bornes
	-- rangees dans _X__sta (FST, LST), ou CODE_RANGE_CHECK les lit (meme modele
	-- que X : T RANGE L .. R, lot 66).  Ordre libre avec la contrainte d'indice.
        TD	: TREE;
        IND	: TREE;
        COMP	: TREE;
        RNG	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        C	: CHARACTER;
      begin
        if  not CODI.CHECKS_ENABLED  or else  OBJECT_DECL = TREE_VOID  then
	return;
        end if;
        TD := D( AS_TYPE_DEF, OBJECT_DECL );
        if  TD = TREE_VOID  or else  TD.TY /= DN_CONSTRAINED_ARRAY_DEF  then
	return;
        end if;
        IND := D( AS_SUBTYPE_INDICATION, TD );
        if  IND = TREE_VOID  or else  IND.TY /= DN_SUBTYPE_INDICATION
	or else  D( AS_CONSTRAINT, IND ) = TREE_VOID
	or else  ( D( AS_CONSTRAINT, IND ).TY /= DN_RANGE  and then  D( AS_CONSTRAINT, IND ).TY /= DN_RANGE_ATTRIBUTE )
        then
	return;
        end if;
        COMP := D( SM_COMP_TYPE, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) );
        if  COMP = TREE_VOID  or else  ( COMP.TY /= DN_INTEGER  and then  COMP.TY /= DN_ENUMERATION
				  and then  COMP.TY /= DN_FLOAT  and then  COMP.TY /= DN_FIXED )
        then
	return;
        end if;
        RNG := D( SM_RANGE, COMP );
        if  RNG = TREE_VOID  or else  ( RNG.TY /= DN_RANGE  and then  RNG.TY /= DN_RANGE_ATTRIBUTE )
	or else  D( SM_BASE_TYPE, COMP ) = COMP
        then
	return;
        end if;
        C := OPER_SIZ_CHAR( COMP );
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        PUT_LINE( "VAR FST, " & C );
        PUT_LINE( "VAR LST, " & C );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & 'S' & C & tab & LVL_S & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
        PUT_LINE( tab & 'S' & C & tab & LVL_S & ", LST" );
        PUT_LINE( "end namespace" );
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        DI( CD_LEVEL, COMP, INTEGER( CODI.CUR_LEVEL ) );
        NOTER_SOUS_TYPE_ANONYME( COMP, VC_NAME );
        declare										--| compatibilite avec la marque
	  MARQUE	: TREE	:= D( AS_NAME, IND );						--| (LRM 3.3.2)
        begin
	  if  MARQUE.TY = DN_SELECTED  then
	    MARQUE := D( AS_DESIGNATOR, MARQUE );
	  end if;
	  if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	    and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	  then
	    TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE( COMP,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	  end if;
        end;
      end	ELABORER_COMPOSANT_ANONYME;
	--------------------------


    begin
      TYPE_SPEC := CODI.FULL_TYPE_VIEW( TYPE_SPEC );

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;
      ELABORER_COMPOSANT_ANONYME;								--| lot 94
      if  D( SM_OBJ_TYPE, VC_NAME ).TY = DN_CONSTRAINED_ACCESS					--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        declare
	  FAIT	: BOOLEAN;
        begin
	  ELABORER_ACCES_ANONYME( FAIT );							--| lot 94
	  if  not FAIT  then
	    CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, VC_NAME ), ANONYME_SEUL => TRUE );	--| lot 88 : type BRUT (FULL_TYPE_VIEW
	  end if;
        end;
      end if;											--| suit l'acces contraint vers sa base)

      TACHES.DECLARER_UN_OBJET( VC_NAME );								--| tasking E4 : ses composants taches iront
												--| sur la liste d'activation de sa region

      case TYPE_SPEC.TY is
      when DN_ENUMERATION		=> TYPE_SYMREP := D( XD_SOURCE_NAME, TYPE_SPEC );
				   COMPILE_VC_NAME_ENUMERATION(	VC_NAME, TYPE_SPEC );
      when DN_INTEGER		=> COMPILE_VC_NAME_INTEGER(		VC_NAME );
      when DN_FIXED			=> COMPILE_VC_NAME_FIXED(		VC_NAME );
      when DN_FLOAT			=> COMPILE_VC_NAME_FLOAT(		VC_NAME );
      when DN_ACCESS | DN_CONSTRAINED_ACCESS		=> COMPILE_ACCESS_VAR(		VC_NAME, TYPE_SPEC );
      when DN_TASK_SPEC		=> TACHES.CODE_TASK_VAR(		VC_NAME, TYPE_SPEC );			--| tasking E2
      when DN_CONSTRAINED_RECORD
	| DN_RECORD		=> COMPILE_RECORD_VAR(		VC_NAME, TYPE_SPEC );
      when DN_CONSTRAINED_ARRAY
	| DN_ARRAY		=> COMPILE_ARRAY_VAR(		VC_NAME, TYPE_SPEC );
      when others =>
        PUT_LINE( "; ERREUR CODE_VC_NAME, TYPE_SPEC.TY = " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
        raise PROGRAM_ERROR;
      end case;

      if  VC_NAME.TY = DN_CONSTANT_ID  and then  D( SM_FIRST, VC_NAME ) /= VC_NAME  then				--| constante DIFFEREE (LRM 7.4.3) : les usages
        DI( CD_LEVEL, D( SM_FIRST, VC_NAME ), DI( CD_LEVEL, VC_NAME ) );						--| designent la declaration de la partie
        DB( CD_COMPILED, D( SM_FIRST, VC_NAME ), TRUE );							--| visible (SM_FIRST de la declaration
      end if;													--| complete) : meme niveau, meme nom
    end;
    NEW_LINE;

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show ' disp ', " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp" );
      end if;
      SYMBOLIQUE.OBJET( VC_NAME );									--| lot 7 bis

  end	CODE_VC_NAME;
	------------


			--------------
  procedure		CODE_TASK_DECL	( TASK_DECL :TREE )
  is			--------------
  begin
    TACHES.CODE_TASK_DECL( TASK_DECL );									--| tasking E2

  end	CODE_TASK_DECL;
	--------------


			---------------------
  procedure		CODE_RENAMES_OBJ_DECL	( RENAMES_OBJ_DECL :TREE )
  is			---------------------

    SOURCE_NAME	: TREE	:= D( AS_SOURCE_NAME, RENAMES_OBJ_DECL );

  begin
    if  SOURCE_NAME.TY in CLASS_VC_NAME  then
      declare
        NAME	: TREE		:= D( SM_INIT_EXP, SOURCE_NAME );
        SRC_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) );
        SRC_TYPE	: TREE		:= D( SM_OBJ_TYPE, SOURCE_NAME );
        LVL	: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR	: constant STRING	:= IMAGE( LVL );
      begin
        if NAME = TREE_VOID then
	NAME := D( AS_NAME, RENAMES_OBJ_DECL );
        end if;

        SRC_TYPE := CODI.VUE_COMPLETE( SRC_TYPE );

      -- Le renommage est représenté par un pointeur vers les données réelles.

      -- Cas particulier important : une tranche est un objet composite dont
      -- les bornes peuvent etre dynamiques. Il faut donc reprendre le doublet
      -- anonyme construit par CODE_SLICE, et non pointer vers le use_info du
      -- type source complet.
        declare
	IS_COMPOSITE : constant BOOLEAN :=
	    SRC_TYPE.TY = DN_RECORD
	    or else SRC_TYPE.TY = DN_CONSTRAINED_RECORD
	    or else SRC_TYPE.TY = DN_ARRAY
	    or else SRC_TYPE.TY = DN_CONSTRAINED_ARRAY;
        begin
	  if  IS_COMPOSITE  and then  NAME.TY = DN_SLICE  then
	    PUT_LINE( "VAR " & SRC_STR & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR " & SRC_STR & "__u, " & CODI.T_ADR );

	    EXPRESSIONS.CODE_SLICE( NAME, IS_DESTINATION => FALSE );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );
	    PUT_LINE( tab & "LA" & tab & ", " & CODI.OFS_INFO );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

	  elsif  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| tasking E5 (c85005e, c85006a) : tableau
	    and then  not ( NAME.TY = DN_USED_OBJECT_ID						--| designe par un nom quelconque (P.all, R.C,
			and then  ( D( SM_DEFN, NAME ).TY = DN_VARIABLE_ID				--| A (I), F (X)) : ses bornes sont celles de
				  or else  D( SM_DEFN, NAME ).TY = DN_CONSTANT_ID			--| l'objet, dans le doublet de l'operande, non
				  or else  D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME ) )		--| celles du type qui le nomme
	  then
	    PUT_LINE( "VAR " & SRC_STR & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR " & SRC_STR & "__u, " & CODI.T_ADR );
	    EXPRESSIONS.CODE_ARRAY_OPERAND( NAME, SRC_STR & "__ren", D( SM_OBJ_TYPE, SOURCE_NAME ) );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );
	    PUT_LINE( tab & "LA" & tab & ", " & CODI.OFS_INFO );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

	  else
	    PUT_LINE( "VAR " & SRC_STR & "_disp, " & CODI.T_ADR );

	    EXPRESSIONS.CODE_OBJECT_ADDRESS( NAME );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );

	  -- Pour les composites non-tranches, on garde le doublet TLALOC habituel.
	    if  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| lot 67 (LRM 8.5, 12.1.1) : renommage
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| d'un tableau (lot 78 : contraint aussi)
	      and then  ( D( SM_DEFN, NAME ).TY = DN_VARIABLE_ID					--| (formel in out STRING) : l'info est celle
		        or else  D( SM_DEFN, NAME ).TY = DN_CONSTANT_ID )				--| de l'objet renomme, ses bornes
	    then
	      PUT_LINE( "VAR " & SRC_STR & "__u, " & CODI.T_ADR );
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	      CODI.REGIONS_PATH( D( SM_DEFN, NAME ) );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, NAME ) ) ) & "__u" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

	    elsif  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| lot 99 : renommage d'un formel
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| tableau : l'info est la seconde
	      and then  D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME					--| moitie du doublet du formel
	    then											--| (ses bornes, pas celles du type)
	      PUT_LINE( "VAR " & SRC_STR & "__u, " & CODI.T_ADR );
	      PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", -"
		      & PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, NAME ) ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

	    elsif  IS_COMPOSITE  then
	      declare
	        TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, SRC_TYPE );
	        TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	        TYPE_LVL_STR	:constant STRING	:= IMAGE( DI( CD_LEVEL, SRC_TYPE ) );			-- niveau du TYPE (frame de sa def)
	      begin
	        PUT_LINE( "VAR " & SRC_STR & "__u, " & CODI.T_ADR );

	        PUT( tab & "LVA" & tab & TYPE_LVL_STR & ", " );
	        CODI.REGIONS_PATH( TYPE_NAME );
	        PUT_LINE( TYPE_NAME_STR & ".SIZ__" );

	        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );
	      end;
	    end if;
	  end if;
        end;

        DI( CD_LEVEL, SOURCE_NAME, INTEGER( LVL ) );
        DB( CD_COMPILED, SOURCE_NAME, TRUE );
        SYMBOLIQUE.OBJET( SOURCE_NAME );								--| lot 7 bis
      end;
    end if;

  end	CODE_RENAMES_OBJ_DECL;
	---------------------


		---------------------
  procedure	CODE_RENAMES_EXC_DECL	( RENAMES_EXC_DECL :TREE )
  is		--------------------
  begin
    null;		-- INTENTIONNEL -- PILIER 11, LRM 8.5 : un renames d'exception ne declare RIEN.
		-- L'identite est celle de l'exception d'ORIGINE, resolue au site
		-- d'usage par CODI.EXCEPTION_ID_OF.  PIEGE : emettre une STR ici
		-- creerait une identite DISTINCTE -- handlers inoperants a travers
		-- le renommage.
  end	CODE_RENAMES_EXC_DECL;
	---------------------


			-----------------------
  procedure		CODE_SIMPLE_RENAME_DECL	( SIMPLE_RENAME_DECL :TREE )
  is			-----------------------
  begin

    if SIMPLE_RENAME_DECL.TY = DN_RENAMES_OBJ_DECL then
      CODE_RENAMES_OBJ_DECL ( SIMPLE_RENAME_DECL );

    elsif SIMPLE_RENAME_DECL.TY = DN_RENAMES_EXC_DECL then
      CODE_RENAMES_EXC_DECL ( SIMPLE_RENAME_DECL );

    else
      CODI.TROU( "CODE_SIMPLE_RENAME_DECL", SIMPLE_RENAME_DECL );				--| vague 4, HORS LISTE : dispatch muet
    end if;

  end	CODE_SIMPLE_RENAME_DECL;
	-----------------------


 procedure CODE_NAMED_REP	( NAMED_REP :TREE );
 procedure CODE_RECORD_REP	( RECORD_REP :TREE );

			--------
 procedure		CODE_REP		( REP :TREE )
 is			--------
  begin

    if REP.TY in CLASS_NAMED_REP  then  CODE_NAMED_REP( REP );

    elsif REP.TY = DN_RECORD_REP  then  CODE_RECORD_REP( REP );

    else  CODI.TROU( "CODE_REP", REP );								--| vague 4 : dispatch muet (fossile n 115)

    end if;

  end	CODE_REP;
	--------


			--------------
  procedure		CODE_NAMED_REP	( NAMED_REP :TREE )
  is			--------------
  begin

    if  NAMED_REP.TY = DN_ADDRESS  then
      declare
        OBJ_DEFN	: TREE	:= D( SM_DEFN, D( AS_NAME, NAMED_REP ) );
      begin
        if  OBJ_DEFN.TY in CLASS_VC_NAME  and then  D( SM_ADDRESS, OBJ_DEFN ) /= TREE_VOID  then
			--| INTENTIONNEL : clause d'adresse d'OBJET entierement traitee a
			--| la DECLARATION via SM_ADDRESS (lot 72 : cellule-adresse,
			--| CELLULE_ADRESSE de CODE_VC_NAME, toutes sortes d'objets).
			--| Rien a emettre au site de la clause.
          null;
        else
          CODI.TROU( "rep-clause 'ADDRESS hors objet (sous-programme/entree systeme ?)", NAMED_REP );	--| carnet : clause de SOUS-PROGRAMME (16#...#) = chantier separe
        end if;
      end;

    elsif  NAMED_REP.TY = DN_LENGTH_ENUM_REP
    then
			--| Reclassement n 3 (recensement auto-compilation, 28/07) :
			--| le noeud couvre DEUX clauses, sorts distincts.
      if  D( AS_EXP, NAMED_REP ).TY = DN_AGGREGATE  then
			--| for T use (...) : representation d'ENUMERATION.  Lot 60,
			--| modele des POSITIONS (note conception_representation_enumeration) :
			--| la valeur d'un enumere est sa position partout dans le code
			--| genere ('POS/'VAL identite, 'SUCC/'PRED par INC/DEC,
			--| indexation, CASE, 'IMAGE), comme les valeurs statiques du
			--| frontal (SM_VALUE = SM_POS).  Les codes (SM_REP) ne servent
			--| qu'a une conversion non controlee, non traitee (limite connue).
        null;											--| INTENTIONNEL (cf. ci-dessus)
      else
			--| INTENTIONNEL : clause de LONGUEUR (for T'SIZE/'SMALL/... use N),
			--| pliee par le FRONT-END -- CD_IMPL_SIZE porte la taille (les
			--| acces passent par OPER_SIZ_CHAR sur la BASE), le small du
			--| fixed est porte par ses attributs (pilier F).  Rien a emettre
			--| au site.  Au premier temoin 'SIZE : verifier que CD_IMPL_SIZE
			--| reflete bien la clause, sinon rouvrir.  Restes n 117 :
			--| TYPE_SIZE scalaire ignore CD_IMPL_SIZE (arbitrage vague 2).
        TACHES.CODE_CLAUSE_DE_LONGUEUR( NAMED_REP );							--| tasking E3 : 'STORAGE_SIZE d'un type tache
      end if;
    else
      CODI.TROU( "CODE_NAMED_REP", NAMED_REP );								--| vague 4 : dispatch muet
    end if;

  end	CODE_NAMED_REP;
	--------------


			---------------
  procedure		CODE_RECORD_REP	( RECORD_REP :TREE )
  is			---------------
  begin
			--| Les clauses de COMPOSANTS sont traitees par represented_items
			--| via les ATTRIBUTS du type (n 117) : le noeud REP en position
			--| de declaration n'a rien a emettre.  Seule la clause
			--| d'ALIGNEMENT (at mod) reste non couverte : TROU si presente.
    if  D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) /= TREE_VOID
    and then  D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) /= TREE_NIL
    and then  D( AS_EXP, D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) ) /= TREE_VOID				--| lot 90 : noeud d'alignement toujours
    then												--| present, expression vide sans at mod
			--| Reclassement n 5 (recensement idl.ads/adb, 28/07) : l'at mod
			--| est DISCRIMINABLE.  L'alignement effectif du stockage est 8
			--| PARTOUT dans le modele x86_64 maison (pile en q, VAR q,
			--| STATOFS 8 -- defaut documente n 117) : une adresse multiple
			--| de 8 est multiple de tout diviseur de 8, donc at mod 1/2/4/8
			--| est SATISFAIT PAR CONSTRUCTION.  Seuls at mod > 8 ou une
			--| expression non statique restent des manques reels.
      declare
        ALIGN_VAL	: INTEGER;
        ALIGN_OK	: BOOLEAN;
      begin
        TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP, D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) ),
					ALIGN_VAL, ALIGN_OK );
        if  ALIGN_OK  and then  ALIGN_VAL > 0  and then  8 mod ALIGN_VAL = 0  then
	null;											--| INTENTIONNEL : garanti par l'alignement 8
        else
	CODI.TROU( "clause at mod > 8 ou non statique (croiser n 117)", RECORD_REP );
        end if;
      end;

    else
      null;											--| INTENTIONNEL : composants via represented_items
    end if;

  end	CODE_RECORD_REP;
	---------------


			----------------------------------------------------

			--	DECL . ID_DECL .  U N I T _ D E C L	--

			----------------------------------------------------


  procedure CODE_NON_GENERIC_DECL	( NON_GENERIC_DECL :TREE );

		--------------
  procedure	CODE_UNIT_DECL		( UNIT_DECL :TREE )
  is		--------------
  begin

    if UNIT_DECL.TY = DN_GENERIC_DECL
    then  CODE_GENERIC_DECL ( UNIT_DECL );

    elsif UNIT_DECL.TY in CLASS_NON_GENERIC_DECL
    then  CODE_NON_GENERIC_DECL ( UNIT_DECL );

    else
      CODI.TROU( "CODE_UNIT_DECL", UNIT_DECL );								--| vague 4 : dispatch muet (fossile n 115)
    end if;

  end	CODE_UNIT_DECL;
	--------------



			--^^^^^^^^^^^^^^^^^--
  procedure		  CODE_GENERIC_DECL		( GENERIC_DECL :TREE )
  is			---------------------

    GENERIC_ID	: TREE		:= D( AS_SOURCE_NAME, GENERIC_DECL );
    GEN_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
    G_PARAMS	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, GENERIC_ID ) );
    G_PARAM	: TREE;
    G_SPEC	: TREE		:= D( SM_SPEC, GENERIC_ID);

  begin
	-- Garde d'inclusion (piege n 97) : toute unite incluse via
		-- "if ~ definite X" doit definir X en tete de son FINC --
		-- convention deja suivie par CODE_PACKAGE_DECL. Sans elle,
		-- le FINC du modele est re-inclus a chaque with (et meme
		-- DEUX fois dans la meme unite : CODE_WITH_CONTEXT puis
		-- CODE_TRANS_WITH_INCLUDES). NB : "=" fasmg est une
		-- affectation redefinissable -- inoffensive par construction
		-- meme en cas de double emission.
    PUT_LINE( GEN_NAME & " = '" & GEN_NAME & "'" );
				------------------------
				TRAITE_FORMAL_PARAMETERS:
    while  not IS_EMPTY( G_PARAMS )  loop
      POP( G_PARAMS, G_PARAM );
      if  G_PARAM.TY = DN_TYPE_DECL  then
        if  D( AS_TYPE_DEF, G_PARAM ).TY = DN_FORMAL_INTEGER_DEF  then
	DI( CD_IMPL_SIZE, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, G_PARAM ) ), INTG_SIZE * STORAGE_UNIT );

        elsif  D( AS_TYPE_DEF, G_PARAM ).TY = DN_FORMAL_DSCRT_DEF  then
	DI( CD_IMPL_SIZE, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, G_PARAM ) ), INTG_SIZE * STORAGE_UNIT );
        end if;
      end if;
    end loop	TRAITE_FORMAL_PARAMETERS;
		------------------------

    if  G_SPEC.TY = DN_PROCEDURE_SPEC  or  G_SPEC.TY = DN_FUNCTION_SPEC  then
      PUT_LINE( "; GENERIC_SUBPROGRAM_SPEC" );

    else
      declare
        DECL_S	: SEQ_TYPE	:= LIST( D( AS_DECL_S1, D( AS_HEADER, GENERIC_DECL ) ) );
        DECL	: TREE;

      begin
        while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  IN_SPEC_UNIT  then
	  declare
	    LBL	: LABEL_TYPE	:= NEW_LABEL;
	    NAME  : TREE		:= D( AS_SOURCE_NAME, DECL );
	  begin
	    DI( CD_LABEL, NAME, INTEGER( LBL ) );
	    DI( CD_LEVEL, NAME, INTEGER( CODI.CUR_LEVEL ) + 1 );
	    DB( CD_COMPILED, D( AS_SOURCE_NAME, DECL ), TRUE );
	  end;
	end if;
        end loop;
      end;
    end if;

  end	CODE_GENERIC_DECL;
	--=============--



			---------------------
  procedure		CODE_NON_GENERIC_DECL	( NON_GENERIC_DECL :TREE )
  is			---------------------
  begin

    if  NON_GENERIC_DECL.TY = DN_SUBPROG_ENTRY_DECL
    then  CODE_SUBPROG_ENTRY_DECL( NON_GENERIC_DECL );

    elsif NON_GENERIC_DECL.TY = DN_PACKAGE_DECL
    then  CODE_PACKAGE_DECL( NON_GENERIC_DECL );

    else
      CODI.TROU( "CODE_NON_GENERIC_DECL", NON_GENERIC_DECL );					--| vague 4, HORS LISTE : dispatch muet
    end if;

  end	CODE_NON_GENERIC_DECL;
	---------------------


			------------------------------
  procedure		CODE_CONTROLES_D_INSTANCIATION	( UNIT_KIND :TREE; UNIT_ID :TREE )
  is			------------------------------
		--| Lot 65 (LRM 12.3.4, 12.3.5) : a l'instanciation, les sous-types d'indice et de composant
		--| d'un type tableau formel, le sous-type designe d'un type d'acces formel, doivent avoir les
		--| memes contraintes que ceux de l'actuel, sinon CONSTRAINT_ERROR.  Formels et declarations de
		--| SM_DECL_S vont dans le meme ordre (une declaration par identificateur formel).
    MODELE	: TREE		:= D( AS_NAME, UNIT_KIND );
    FORMELS	: SEQ_TYPE;
    DECLS		: SEQ_TYPE	:= LIST( D( SM_DECL_S, UNIT_KIND ) );
    FORMEL	: TREE;
    DECL		: TREE;
    MAX_PAIRES	:constant	:= 64;
    PAIRES	: array( 1 .. MAX_PAIRES ) of TREE;						--| (type formel, sous-type actuel) deja vus :
    ACTUELS	: array( 1 .. MAX_PAIRES ) of TREE;						--| un formel peut nommer un formel precedent
    NB_PAIRES	: NATURAL	:= 0;									--| (ARRAY (T RANGE <>) OF ...)

		-----------
    function	VU_D_ICI		( T :TREE )	return TREE
    is		-----------
    begin
      for  K in 1 .. NB_PAIRES  loop
        if  PAIRES( K ) = T  then
	return ACTUELS( K );
        end if;
      end loop;
      return T;
    end	VU_D_ICI;
	-----------

		----------------
    procedure	MEMES_CONTRAINTES	( SF, SA :TREE )
    is		----------------
      F		: TREE	:= CODI.FULL_TYPE_VIEW( SF );
      A		: TREE	:= CODI.FULL_TYPE_VIEW( SA );
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if  VU_D_ICI( SF ).TY = DN_CONSTRAINED_ACCESS  and then  SA.TY = DN_CONSTRAINED_ACCESS  then	--| lot 67 : acces a acces contraint
        if  VU_D_ICI( SF ) /= SA  then								--| (FULL_TYPE_VIEW rendrait l'acces de
	MEMES_CONTRAINTES( D( SM_DESIG_TYPE, VU_D_ICI( SF ) ), D( SM_DESIG_TYPE, SA ) );		--| base : cc3504c, cc3504g)
        end if;
        return;
      end if;
      if  F.TY = DN_INDEX  then F := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, F ) ); end if;
      if  A.TY = DN_INDEX  then A := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, A ) ); end if;
      F := CODI.FULL_TYPE_VIEW( VU_D_ICI( F ) );
      if  F = A  then
        return;
      end if;
      if  F.TY in CLASS_SCALAR  and then  A.TY in CLASS_SCALAR
        and then  D( SM_RANGE, F ) /= TREE_VOID  and then  D( SM_RANGE, A ) /= TREE_VOID
      then
        for  DERNIERE in BOOLEAN  loop
	CODE_BORNE_SOUS_TYPE( F, DERNIERE );
	CODE_BORNE_SOUS_TYPE( A, DERNIERE );
	if  F.TY = DN_FLOAT  then PUT_LINE( tab & "FCNE" ); else PUT_LINE( tab & "CNE" ); end if;
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      elsif  F.TY = DN_CONSTRAINED_ARRAY  and then  A.TY = DN_CONSTRAINED_ARRAY  then
        LF := LIST( D( SM_INDEX_SUBTYPE_S, F ) );
        LA := LIST( D( SM_INDEX_SUBTYPE_S, A ) );
        while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	POP( LF, XF ); POP( LA, XA );
	MEMES_CONTRAINTES( XF, XA );
        end loop;
      elsif  F.TY = DN_CONSTRAINED_RECORD  and then  A.TY = DN_CONSTRAINED_RECORD  then		--| lot 67 : contraintes de discriminants
        LF := LIST( D( SM_NORMALIZED_DSCRMT_S, F ) );						--| (valeurs, dans l'ordre normalise ;
        LA := LIST( D( SM_NORMALIZED_DSCRMT_S, A ) );						--| cc3504b, cc3504f)
        while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	POP( LF, XF ); POP( LA, XA );
	EXPRESSIONS.CODE_EXP( XF );
	EXPRESSIONS.CODE_EXP( XA );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end if;
    end	MEMES_CONTRAINTES;
	----------------

		-----------------
    procedure	CONTROLER_FORMEL	( SF, SA :TREE )
    is		-----------------
      F		: TREE	:= SF;
      A		: TREE	:= CODI.FULL_TYPE_VIEW( SA );
      BF, BA	: TREE;
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if  F.TY = DN_CONSTRAINED_ARRAY  or else  F.TY = DN_ARRAY  then
        if  A.TY /= DN_CONSTRAINED_ARRAY  and then  A.TY /= DN_ARRAY  then
	return;
        end if;
        if  F.TY = DN_CONSTRAINED_ARRAY  then
	MEMES_CONTRAINTES( F, A );							--| contrainte d'indice du formel contraint
	BF := D( SM_BASE_TYPE, F );
        else
	BF := F;
        end if;
        BA := A;
        if  BA.TY = DN_CONSTRAINED_ARRAY  then BA := D( SM_BASE_TYPE, BA ); end if;
        if  F.TY = DN_ARRAY  then								--| sous-types d'indice du formel non contraint
	LF := LIST( D( SM_INDEX_S, BF ) );
	LA := LIST( D( SM_INDEX_S, BA ) );
	while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	  POP( LF, XF ); POP( LA, XA );
	  MEMES_CONTRAINTES( XF, XA );
	end loop;
        end if;
        MEMES_CONTRAINTES( D( SM_COMP_TYPE, BF ), D( SM_COMP_TYPE, BA ) );		--| sous-type des composants

      elsif  F.TY = DN_ACCESS  or else  F.TY = DN_CONSTRAINED_ACCESS  then
        if  A.TY = DN_ACCESS  or else  A.TY = DN_CONSTRAINED_ACCESS  then
	MEMES_CONTRAINTES( D( SM_DESIG_TYPE, F ), D( SM_DESIG_TYPE, A ) );		--| sous-type designe
        end if;

      elsif  ( F.TY = DN_PRIVATE  or else  F.TY = DN_L_PRIVATE )					--| lot 67 (LRM 12.3.2) : sous-types des
        and then  A.TY = DN_RECORD									--| discriminants du formel prive et de
      then												--| l'actuel, un a un (cc3208a/b/c)
        declare
	DF	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, F ) );
	DA	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, A ) );
	IDF	: SEQ_TYPE	:= DF;
	IDA	: SEQ_TYPE	:= DA;
	EF, EA	: BOOLEAN	:= FALSE;
	XDF, XDA	: TREE;

	procedure SUIVANT ( DECLS, IDS :in out SEQ_TYPE; EN_COURS :in out BOOLEAN; ID :out TREE ) is
	  DECL	: TREE;
	begin
	  ID := TREE_VOID;
	  loop
	    if  EN_COURS  and then  not IS_EMPTY( IDS )  then
	      POP( IDS, ID );
	      return;
	    end if;
	    exit when  IS_EMPTY( DECLS );
	    POP( DECLS, DECL );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    EN_COURS := TRUE;
	  end loop;
	end SUIVANT;

        begin
	loop
	  SUIVANT( DF, IDF, EF, XDF );
	  SUIVANT( DA, IDA, EA, XDA );
	  exit when  XDF = TREE_VOID  or else  XDA = TREE_VOID;
	  MEMES_CONTRAINTES( D( SM_OBJ_TYPE, XDF ), D( SM_OBJ_TYPE, XDA ) );
	end loop;
        end;
      end if;
    end	CONTROLER_FORMEL;
	-----------------

		-----------------------
    function	REGION_D_ELABORATION	( ID :TREE )	return TREE
    is		-----------------------
      R		: TREE	:= D( XD_REGION, ID );						--| premiere region non paquetage : les declarations
    begin											--| d'un paquetage s'elaborent avec celles de son
      while  R /= TREE_VOID  and then  R.TY = DN_PACKAGE_ID  loop					--| englobant, dans l'ordre du texte
        R := D( XD_REGION, R );
      end loop;
      return R;
    end	REGION_D_ELABORATION;
	-----------------------

  begin
    while  MODELE.TY = DN_SELECTED  loop
      MODELE := D( AS_DESIGNATOR, MODELE );
    end loop;
    if  D( SM_BODY, D( SM_DEFN, MODELE ) ) /= TREE_VOID						--| LRM 3.9 : corps du generique pas encore
      and then  not CODI.CORPS_GENERIQUE_NOTE( D( SM_DEFN, MODELE ) )					--| elabore, dans la meme partie declarative
      and then  REGION_D_ELABORATION( D( SM_DEFN, MODELE ) ) = REGION_D_ELABORATION( UNIT_ID )		--| (ailleurs : instance dans un corps appele
      and then  REGION_D_ELABORATION( UNIT_ID ) /= TREE_VOID						--| plus tard, controle dynamique non fait ;
    then											--| bibliotheque : ordre d'elaboration des unites)
      PUT_LINE( tab & "LCA" & tab & "STANDARD.PROGRAM_ERROR__exc.data_ptr" );
      PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
      PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
    end if;
    FORMELS := LIST( D( SM_GENERIC_PARAM_S, D( SM_DEFN, MODELE ) ) );
    while  not IS_EMPTY( FORMELS )  and then  not IS_EMPTY( DECLS )  loop
      POP( FORMELS, FORMEL );
      if  FORMEL.TY = DN_TYPE_DECL  then
        POP( DECLS, DECL );
        if  DECL.TY = DN_SUBTYPE_DECL  then
	CONTROLER_FORMEL( D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, FORMEL ) ),
			  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) );
	if  NB_PAIRES < MAX_PAIRES  then
	  NB_PAIRES := NB_PAIRES + 1;
	  PAIRES( NB_PAIRES )  := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, FORMEL ) );
	  ACTUELS( NB_PAIRES ) := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) );
	end if;
        end if;
      elsif  FORMEL.TY = DN_IN  or else  FORMEL.TY = DN_IN_OUT  or else  FORMEL.TY = DN_OUT  then
        declare
	NOMS	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, FORMEL ) );
	NOM	: TREE;
        begin
	while  not IS_EMPTY( NOMS )  and then  not IS_EMPTY( DECLS )  loop
	  POP( NOMS, NOM );
	  POP( DECLS, DECL );
	end loop;
        end;
      elsif  FORMEL.TY = DN_SUBPROG_ENTRY_DECL  then
        POP( DECLS, DECL );
      end if;
    end loop;

  end	CODE_CONTROLES_D_INSTANCIATION;
	------------------------------


			----------------------------
  procedure		CODE_DECLARATIONS_D_INSTANCE	( UNIT_KIND :TREE )
  is			----------------------------
		--| SM_DECL_S d'une instance copiee (formels -> actuels).  SUBTYPE T IS ACTUEL : sans
		--| contrainte, T designe le sous-type actuel lui-meme (noeud partage ; le frontal fait
		--| d'ailleurs designer l'actuel par le formel dans la copie) : rien a elaborer, et les CD_*
		--| de l'actuel ne doivent pas etre ecrases.
		--| Lot 78 (LRM 12.3) : les actuels explicites sont evalues d'abord, puis les defauts des
		--| formels objets, dans l'ordre des formels (cc3123b) : deux passes.
    DECLS	: SEQ_TYPE;
    DECL	: TREE;

		----------
    function	EST_DEFAUT	( CHERCHEE :TREE )	return BOOLEAN
    is		----------
    -- Formels et declarations vont dans le meme ordre (CODE_CONTROLES_D_INSTANCIATION).  Une
    -- constante prise au defaut a pour expression celle du defaut du formel (meme position source).
      MODELE	: TREE		:= D( AS_NAME, UNIT_KIND );
      FORMELS	: SEQ_TYPE;
      RESTE	: SEQ_TYPE	:= LIST( D( SM_DECL_S, UNIT_KIND ) );
      FORMEL	: TREE;
      NOMS	: SEQ_TYPE;
      NOM	: TREE;
      X	: TREE;
    begin
      while  MODELE.TY = DN_SELECTED  loop
        MODELE := D( AS_DESIGNATOR, MODELE );
      end loop;
      FORMELS := LIST( D( SM_GENERIC_PARAM_S, D( SM_DEFN, MODELE ) ) );
      while  not IS_EMPTY( FORMELS )  and then  not IS_EMPTY( RESTE )  loop
        POP( FORMELS, FORMEL );
        if  FORMEL.TY = DN_IN  or else  FORMEL.TY = DN_IN_OUT  or else  FORMEL.TY = DN_OUT  then
	  NOMS := LIST( D( AS_SOURCE_NAME_S, FORMEL ) );
	  while  not IS_EMPTY( NOMS )  and then  not IS_EMPTY( RESTE )  loop
	    POP( NOMS, NOM );
	    POP( RESTE, X );
	    if  X = CHERCHEE  then
	      return  FORMEL.TY = DN_IN  and then  X.TY = DN_CONSTANT_DECL
		and then  D( SM_INIT_EXP, NOM ) /= TREE_VOID  and then  D( SM_INIT_EXP, NOM ).TY in CLASS_EXP
		and then  D( AS_EXP, X ) /= TREE_VOID  and then  D( AS_EXP, X ).TY in CLASS_EXP
		and then  D( LX_SRCPOS, D( AS_EXP, X ) ) = D( LX_SRCPOS, D( SM_INIT_EXP, NOM ) );
	    end if;
	  end loop;
        elsif  FORMEL.TY = DN_TYPE_DECL  or else  FORMEL.TY = DN_SUBPROG_ENTRY_DECL  then
	  POP( RESTE, X );
	  if  X = CHERCHEE  then
	    return  FALSE;
	  end if;
        end if;
      end loop;
      return  FALSE;
    end	EST_DEFAUT;
		----------

  begin
    for  PASSE_DES_DEFAUTS in BOOLEAN  loop
      DECLS := LIST( D( SM_DECL_S, UNIT_KIND ) );
      while  not IS_EMPTY( DECLS )  loop
        POP( DECLS, DECL );
        if  EST_DEFAUT( DECL ) /= PASSE_DES_DEFAUTS  then
	  null;
        elsif  DECL.TY = DN_SUBTYPE_DECL
	  and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
	  and then  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ).TY not in CLASS_SCALAR			--| lot 67 : scalaire compile (patron _T des
        then											--| defauts T'FIRST, cc1220a) : le CD_LEVEL de
											--| l'actuel est rendu (lot 66, PARTAGE)
	  null;
        else
	  CODE_DECL( DECL );
        end if;
      end loop;
    end loop;

  end	CODE_DECLARATIONS_D_INSTANCE;
	----------------------------


			--------------------
  procedure		CODE_INSTANCE_COPIEE	( SUBPROG_ENTRY_DECL :TREE )
  is			--------------------
		--| Lot 64 (LRM 12.3) : l'instance d'un sous-programme generique dont le
		--| frontal a copie le corps (XD_BODY de l'instance, lot 63) est un
		--| sous-programme ordinaire.  Les declarations qui relient formels et
		--| actuels (SM_DECL_S : sous-types, constantes des objets in, renommages)
		--| sont elaborees ICI, au point d'instanciation et au niveau courant
		--| (12.3 : l'actuel d'un objet in est evalue a l'instanciation), dans le
		--| namespace <instance>_L<n>__A, frere de celui du PRO : REGIONS_PATH les
		--| nomme ainsi (EST_DECLARATION_D_INSTANCE) ; dans <instance>_L<n>, fasmg
		--| prendrait pour leurs VAR la VARzone du PRO de l'instance.
    SOURCE_NAME	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    LBL		: LABEL_TYPE	:= NEW_LABEL;
    INSTANCE	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) )
					   & '_' & LABEL_STR( LBL );
  begin
    DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
    DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) + 1 );						--| niveau d'execution du corps (cf. CODE_SUBPROGRAM_BODY)
    DB( CD_COMPILED, SOURCE_NAME, TRUE );

    CODE_CONTROLES_D_INSTANCIATION( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ), SOURCE_NAME );
    PUT( "namespace " & INSTANCE & "__A" );								--| cf. CODI.EST_DECLARATION_D_INSTANCE
    if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee : formels et actuels" ); end if;
    NEW_LINE;
    CODI.OUVRIR_PAQUETAGE;									--| lot 94 : formels homographes
    CODE_DECLARATIONS_D_INSTANCE( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
    CODI.FERMER_PAQUETAGE;
    PUT_LINE( "end namespace" );

    STRUCTURES.CODE_SUBPROGRAM_BODY( D( XD_BODY, SOURCE_NAME ) );

  end	CODE_INSTANCE_COPIEE;
	--------------------


			-----------------------
  procedure		CODE_INSTANCE_INTRINSEQUE	( SUBPROG_ENTRY_DECL :TREE )
  is			-----------------------
		--| Lot 70 (temps 2c) : plus de modele partage, toute instance d'un generique est une copie
		--| de son corps (CODE_INSTANCE_COPIEE), sauf UNCHECKED_CONVERSION et UNCHECKED_DEALLOCATION
		--| (LRM 13.10), dont le corps est fabrique ici : un sous-programme ordinaire, de la
		--| specification de l'instance (SM_SPEC : formels remplaces par les actuels).
		--| UNCHECKED_CONVERSION : copie des octets de S dans le resultat (taille de la cible).
		--| UNCHECKED_DEALLOCATION : la place est rendue, puis X := null (LRM 13.10.1, lot 4).
    SOURCE_NAME		: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    UNIT_KIND		: TREE		:= D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL );
    MODELE		: TREE		:= D( AS_NAME, UNIT_KIND );
    HEADER		: TREE		:= D( SM_SPEC, SOURCE_NAME );
  begin
    while  MODELE.TY = DN_SELECTED  loop
      MODELE := D( AS_DESIGNATOR, MODELE );
    end loop;
    MODELE := D( SM_DEFN, MODELE );
    if  MODELE.TY /= DN_GENERIC_ID
      or else  ( PRINT_NAME( D( LX_SYMREP, MODELE ) ) /= "UNCHECKED_CONVERSION"
	       and  PRINT_NAME( D( LX_SYMREP, MODELE ) ) /= "UNCHECKED_DEALLOCATION" )
    then
      CODI.TROU( "CODE_SUBPROG_ENTRY_DECL : instance sans corps copie", UNIT_KIND );			--| refusee par le frontal (LRM 10.3)
      return;
    end if;

    INC_LEVEL;
    declare
      LBL		: LABEL_TYPE	:= NEW_LABEL;
    begin
      if  CODI.IN_SPEC_UNIT  or else  not DB( CD_COMPILED, SOURCE_NAME )
      then  DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      end if;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );
    end;

    declare
      SUB_NAME		:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
      LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, SOURCE_NAME ) );
      LABELED_SUB_STR	:constant STRING	:= SUB_NAME & '_' & LABEL_STR( LBL );

			----------------------------------
      procedure	CODE_UNCHECKED_CONVERSION_INSTANCE
      is		----------------------------------
        ACTUALS	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, UNIT_KIND ) );
        SRC_ACT	: TREE;
        DST_ACT	: TREE;
        SRC_TYPE	: TREE;
        DST_TYPE	: TREE;

        function	ACTUAL_EXP	( A :TREE )	return TREE
        is
        begin
	if  A.TY = DN_ASSOC  then
	  return D( AS_EXP, A );
	else
	  return A;
	end if;
        end	ACTUAL_EXP;

			--------------------
        procedure	EMIT_TYPE_SIZE_BYTES	( T :TREE )
        is		--------------------
	TT	: TREE	:= CODI.FULL_TYPE_VIEW( T );
        begin
	if  TT.TY = DN_RECORD  then
	  declare
	    TN	: TREE		:= D( XD_SOURCE_NAME, TT );
	    TS	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	  begin
	    PUT( tab & "LI" & tab );
	    REGIONS_PATH( TN );
	    PUT_LINE( TS & ".size" );
	  end;

	elsif  TT.TY = DN_CONSTRAINED_ARRAY  or else  TT.TY = DN_ARRAY  then
	  declare
	    TN	: TREE		:= D( XD_SOURCE_NAME, TT );
	    TS	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	  begin
	    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, TT ) ) & ", " );
	    REGIONS_PATH( TN );
	    PUT_LINE( TS & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );
	  end;

	elsif  TT.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( TT )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.TYPE_SIZE( TT ) ) );

	else
	  PUT_LINE( "; UNCHECKED_CONVERSION : taille cible non geree " & NODE_NAME'IMAGE( TT.TY ) );
	  raise PROGRAM_ERROR;
	end if;

        end	EMIT_TYPE_SIZE_BYTES;
		--------------------

        function	IS_COMPOSITE	( T :TREE )	return BOOLEAN
        is
	TT	: TREE	:= CODI.FULL_TYPE_VIEW( T );
        begin
	return  TT.TY = DN_RECORD  or else  TT.TY = DN_CONSTRAINED_RECORD
	  or else  TT.TY = DN_ARRAY  or else  TT.TY = DN_CONSTRAINED_ARRAY;
        end	IS_COMPOSITE;

			-------------
        function	CODES_PROPRES	( T :TREE )	return BOOLEAN
        is		-------------
		--| Lot 70 : enumeration a clause de representation (un code differe de la position)
	LITS	: SEQ_TYPE;
	LIT	: TREE;
        begin
	if  T.TY /= DN_ENUMERATION  then
	  return FALSE;
	end if;
	LITS := LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
	while  not IS_EMPTY( LITS )  loop
	  POP( LITS, LIT );
	  if  DI( SM_REP, LIT ) /= DI( SM_POS, LIT )  then
	    return TRUE;
	  end if;
	end loop;
	return FALSE;
        end	CODES_PROPRES;
	-------------

			--------
        procedure	TRADUIRE	( T :TREE; CELLULE :STRING; VERS_CODE :BOOLEAN )
        is		--------
		--| Lot 70 (limite connue du lot 60, note conception_representation_enumeration.md) :
		--| un enumere porte sa POSITION a l'execution ; la conversion non controlee est la
		--| frontiere ou le CODE de la clause (LRM 13.3) devient observable.  La cellule
		--| (parametre S, ou resultat) passe de la position au code, ou du code a la position.
	LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
	LIT	: TREE;
	FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
	DE, VERS	: INTEGER;
        begin
	PUT_LINE( tab & 'L' & OPER_SIZ_CHAR( T ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );
	while  not IS_EMPTY( LITS )  loop
	  POP( LITS, LIT );
	  if  VERS_CODE  then
	    DE := DI( SM_POS, LIT );  VERS := DI( SM_REP, LIT );
	  else
	    DE := DI( SM_REP, LIT );  VERS := DI( SM_POS, LIT );
	  end if;
	  if  DE /= VERS  then
	    declare
	      SUIVANT	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( DE ) );
	      PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "BF" & tab & SUIVANT );
	      PUT_LINE( tab & "DROP" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( VERS ) );
	      PUT_LINE( tab & "BRA" & tab & FIN );
	      PUT_LINE( SUIVANT & ':' );
	    end;
	  end if;
	end loop;
	PUT_LINE( FIN & ':' );
	if  VERS_CODE  then
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );	-- code : la cellule entiere (8 octets)
	else
	  PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( T ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );
	end if;
        end	TRADUIRE;
	--------

			--------------
        procedure	EXTRAIRE_TAILLE	( T :TREE )
        is		--------------
		--| Lot 90 (LRM 13.2, 13.10.2) : cible scalaire a clause T'SIZE (taille non
		--| multiple de l'octet) : sa valeur est portee par ses T'SIZE bits -- champ
		--| extrait, signe ou non selon le type (cd1009a/i : LENGTH_CHECK, 5 bits).
	BITS	: INTEGER;
        begin
	if  not ( T.TY = DN_INTEGER  or else  T.TY = DN_ENUMERATION )  then
	  return;
	end if;
	BITS := DI( CD_IMPL_SIZE, T );
	if  BITS > 0  and then  BITS mod CODI.STORAGE_UNIT /= 0  and then  BITS < 64  then
	  PUT_LINE( tab & "LI" & tab & '0' );
	  PUT_LINE( tab & "LI" & tab & IMAGE( BITS ) );
	  if  T.TY = DN_ENUMERATION
	    or else  ( D( SM_RANGE, T ) /= TREE_VOID  and then  D( SM_RANGE, T ).TY = DN_RANGE		--| signe : borne basse du
		     and then  CODI.VALEUR_OU_VIDE( D( AS_EXP1, D( SM_RANGE, T ) ) ) /= TREE_VOID	--| SOUS-TYPE (0 .. 7 sur
		     and then  DI( SM_VALUE, D( AS_EXP1, D( SM_RANGE, T ) ) ) >= 0 )		--| 3 bits : non signe)
	  then
	    PUT_LINE( tab & "UBFX" );
	  else
	    PUT_LINE( tab & "SBFX" );
	  end if;
	end if;
        end	EXTRAIRE_TAILLE;
		---------------

      begin
        POP( ACTUALS, SRC_ACT );
        POP( ACTUALS, DST_ACT );
        SRC_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, ACTUAL_EXP( SRC_ACT ) ) ) );
        DST_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, ACTUAL_EXP( DST_ACT ) ) ) );
        if  CODES_PROPRES( SRC_TYPE )  then								--| lot 70 : position -> code
	TRADUIRE( SRC_TYPE, "S_ofs", VERS_CODE => TRUE );
        end if;

        if  IS_COMPOSITE( SRC_TYPE )  and then  IS_COMPOSITE( DST_TYPE )  then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			-- @DST = result__ofs.data_ptr
	PUT_LINE( tab & "LA" );
	EMIT_TYPE_SIZE_BYTES( DST_TYPE );								-- LEN = taille de la cible en octets
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- @SRC = S.data_ptr
	PUT_LINE( tab & "LA" );
	PUT_LINE( tab & "BLKMOV" );

        elsif  IS_COMPOSITE( SRC_TYPE )
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- source composite : adresse du doublet
	PUT_LINE( tab & "LA" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );						-- octets bruts a la taille de la cible
	EXTRAIRE_TAILLE( DST_TYPE );								--| lot 90
	PUT_LINE( tab & "S" & CODI.T_MOT & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );		--| lot 90 : cellule entiere, valeur etendue (lue en Q)

        elsif  ( SRC_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( SRC_TYPE ) )			--| lot 70 : source scalaire (copie d'un formel
	and then  IS_COMPOSITE( DST_TYPE )								--| prive : ENUM_CHECK, LENGTH_CHECK de l'ACVC)
        then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			-- @DST = result__ofs.data_ptr
	PUT_LINE( tab & "LA" );
	EMIT_TYPE_SIZE_BYTES( DST_TYPE );
	PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- @SRC = la cellule du parametre
	PUT_LINE( tab & "BLKMOV" );

        elsif  ( SRC_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( SRC_TYPE ) )			--| lot 70 : scalaire vers scalaire
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );
	EXTRAIRE_TAILLE( DST_TYPE );								--| lot 90
	PUT_LINE( tab & "S" & CODI.T_MOT & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );		--| lot 90 : cellule entiere, valeur etendue (lue en Q)

        else
	PUT_LINE( "; UNCHECKED_CONVERSION : cas non encore gere "
		& NODE_NAME'IMAGE( SRC_TYPE.TY ) & " -> " & NODE_NAME'IMAGE( DST_TYPE.TY ) );
	raise PROGRAM_ERROR;
        end if;
        if  CODES_PROPRES( DST_TYPE )  then								--| lot 70 : code -> position
	TRADUIRE( DST_TYPE, "result__ofs", VERS_CODE => FALSE );
        end if;

      end	CODE_UNCHECKED_CONVERSION_INSTANCE;
	----------------------------------

			--------------------------------------
      procedure	CODE_UNCHECKED_DEALLOCATION_INSTANCE
      is		--------------------------------------
        PARAMS	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, HEADER ) );
        NOMS	: SEQ_TYPE;
        SECTION	: TREE;
        PARAM	: TREE;
        ACC	: TREE;
      begin
        POP( PARAMS, SECTION );
        NOMS := LIST( D( AS_SOURCE_NAME_S, SECTION ) );
        POP( NOMS, PARAM );
        ACC := D( SM_OBJ_TYPE, PARAM );
        if  not TACHES.CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( ACC ) ) )  then			--| lot 4 : la place est rendue ; une tache peut
	PUT_LINE( tab & "LI" & OPER_SIZ_CHAR( ACC ) & tab & IMAGE( CODI.CUR_LEVEL )			--| survivre a l'objet (LRM 13.10.1) : il reste
		  & ", -" & PRINT_NAME( D( LX_SYMREP, PARAM ) ) & "_ofs" );
	if  EST_ACCES_TABLEAU_NC( ACC )  then							-- le bloc commence a l'en-tete de bornes
	  PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( TABLEAU_DESIGNE( ACC ) ) ) );
	  PUT_LINE( tab & "SUB" );
	end if;
	PUT_LINE( tab & "CALL" & tab & "STANDARD. ,RENDRE_L13" );						-- ATTENTION : synchro avec STANDARD
        end if;
        PUT_LINE( tab & "LI" & tab & '0' );								-- X := null
        PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, PARAM ) ) & tab & IMAGE( CODI.CUR_LEVEL )
		& ", -" & PRINT_NAME( D( LX_SYMREP, PARAM ) ) & "_ofs" );				-- in out : la cellule porte l'adresse
      end	CODE_UNCHECKED_DEALLOCATION_INSTANCE;
	--------------------------------------

    begin
      PUT_LINE( "if defined " & LABELED_SUB_STR & '_' );
      PUT( "PRO" & tab & LABELED_SUB_STR );
      if  CODI.DEBUG  then PUT( tab50 & ";---------- PRO " & SUB_NAME ); end if;
      NEW_LINE;
      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
      end if;

      CODE_HEADER( HEADER );

      PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
      PUT_LINE( "begin:" );

      if  PRINT_NAME( D( LX_SYMREP, MODELE ) ) = "UNCHECKED_CONVERSION"  then
        CODE_UNCHECKED_CONVERSION_INSTANCE;
      else
        CODE_UNCHECKED_DEALLOCATION_INSTANCE;
      end if;

      PUT_LINE( tab & CODI.EXIT_UNLINK_MNEMONIC( HEADER ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );		--| chantier co-pile (n 163) : meme regle que ret_lbl
      if  CODI.NO_SUBP_PARAMS  then
        PUT_LINE( tab & "RTD" );
      elsif  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then			--| symetrie avec l'epilogue des corps reels
        PUT_LINE( tab & "RTD" & tab & "prm_siz" & INTEGER'IMAGE( - CODI.STACK_ELEMENT_SIZE ) );
      else
        PUT_LINE( tab & "RTD" & tab & "prm_siz" );
      end if;
      PUT( "endPRO" );
      if  CODI.DEBUG  then PUT( tab50 & ";---------- end PRO " & SUB_NAME); end if;
      NEW_LINE;
      PUT_LINE( "end if" );
    end;
    DEC_LEVEL;

  end	CODE_INSTANCE_INTRINSEQUE;
	-----------------------


			--=======================--
  procedure		  CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE )
  is			---------------------------

    SOURCE_NAME			: TREE	:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );

    SAVE_NO_SUB_PARAM		: BOOLEAN := CODI.NO_SUBP_PARAMS;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;
    IS_AN_INSTANTIATION		: BOOLEAN := D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_INSTANTIATION;

		---------------
    procedure	EMETTRE_DRAPEAU								--| lot 85 (LRM 3.9) : drapeau d'elaboration
    is		---------------								--| du corps, a 0 jusqu'a son elaboration
      DRAPEAU	:constant STRING	:= DRAPEAU_ELABORATION( SOURCE_NAME );
    begin
      if  DRAPEAU'LENGTH > 0  and then  SAVE_OUTPUT_CODE
        and then  D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY /= DN_RENAMES_UNIT
      then
        PUT_LINE( "VAR " & DRAPEAU & ", D" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DRAPEAU );
      end if;
    end	EMETTRE_DRAPEAU;
	---------------

  begin
    if  CODI.DEBUG  then PUT( tab50 & "; sub program entry decl" ); end if;
    NEW_LINE;

    if  not (SOURCE_NAME.TY in CLASS_SUBPROG_NAME)  then
      PUT_LINE( "ANOMALIE : EXPANDER.DECLARATIONS.CODE_SUBPROG_ENTRY_DECL ; SOURCE_NAME.TY pas dans CLASS_SUBPROG_NAME" );
      raise PROGRAM_ERROR;
    else
      if  CODI.IN_SPEC_UNIT
      then DB( CD_COMPILED, SOURCE_NAME, TRUE );
      else
        if  DB( CD_COMPILED, SOURCE_NAME )  then
	EMETTRE_DRAPEAU;										--| lot 85 : specification de bibliotheque
	return;											--| recodee par l'unite du corps
        end if;
      end if;
    end if;

    if  IS_AN_INSTANTIATION  then									--| lot 70 : plus de modele partage
      if  D( XD_BODY, SOURCE_NAME ).TY = DN_SUBPROGRAM_BODY  then					--| corps copie par le frontal (lot 63)
        CODE_INSTANCE_COPIEE( SUBPROG_ENTRY_DECL );
      else
        CODE_INSTANCE_INTRINSEQUE( SUBPROG_ENTRY_DECL );						--| UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION
        CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;							--| CODE_HEADER de l'instance l'a pose
        CODI.OUTPUT_CODE := SAVE_OUTPUT_CODE;
      end if;
      return;
    end if;

    INC_LEVEL;
    declare
      LBL		: LABEL_TYPE	:= NEW_LABEL;
    begin
      if  CODI.IN_SPEC_UNIT  or else  not DB( CD_COMPILED, SOURCE_NAME )
      then  DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      end if;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );

      CODI.OUTPUT_CODE := FALSE;									-- ne pas coder les parametres (le corps le fera)
      CODE_HEADER( D( AS_HEADER, SUBPROG_ENTRY_DECL ) );
      CODI.OUTPUT_CODE := TRUE;
      CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    end;
    DEC_LEVEL;

    EMETTRE_DRAPEAU;

    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    CODI.OUTPUT_CODE := SAVE_OUTPUT_CODE;

    if  D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_RENAMES_UNIT  and then  SAVE_OUTPUT_CODE  then	--| tasking E5 : procedure P renames T.E; la tache
      TACHES.CODE_RENOMMAGE_D_ENTREE( SUBPROG_ENTRY_DECL );						--| et l'indice sont evalues ici (LRM 8.5)
    end if;

   end	  CODE_SUBPROG_ENTRY_DECL;
	--=======================--



			--^^^^^^^^^^^^^^^^^--
  procedure		  CODE_PACKAGE_DECL		( PACKAGE_DECL :TREE )
  is			---------------------

    PACK_ID		: TREE			:= D( AS_SOURCE_NAME, PACKAGE_DECL );
    PACK_NAME		:constant STRING		:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    UNIT_KIND		: TREE			:= D( AS_UNIT_KIND, PACKAGE_DECL );
    SAVE_NO_SUB_PARAM	: BOOLEAN			:= CODI.NO_SUBP_PARAMS;
    CAS_NORMAL		: BOOLEAN			:= not EST_STANDARD_PREDEFINI( PACK_ID );		--| lot 86
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;

		---------------
    function	INSTANCE_COPIEE	return BOOLEAN
    is		---------------
		--| Lot 65 : instance d'un generique LOCAL (frontal : copie de la specification ou un type
		--| formel designe l'actuel, copie du corps), hors corps generique partage.  Lot 68 : aussi
		--| d'une unite generique de bibliotheque (hors runtime), ou d'un generique dont le frontal a
		--| copie le corps (analyse dans la compilation).  Lot 70 : plus de modele partage.
      MODELE	: TREE;
    begin
      if  UNIT_KIND.TY /= DN_INSTANTIATION  then
        return FALSE;
      end if;
      MODELE := D( AS_NAME, UNIT_KIND );
      while  MODELE.TY = DN_SELECTED  loop
        MODELE := D( AS_DESIGNATOR, MODELE );
      end loop;
      MODELE := D( SM_DEFN, MODELE );
      return  MODELE.TY = DN_GENERIC_ID
        and then  ( CODI.EST_GENERIQUE_LOCAL( MODELE )
		or else  CODI.EST_GENERIQUE_DE_BIBLIOTHEQUE( MODELE )					--| lot 68 : .BDY copie, ou pas de corps
		or else  D( XD_BODY, PACK_ID ).TY = DN_PACKAGE_BODY );					--| lot 68 : corps copie par le frontal
    end	INSTANCE_COPIEE;
	---------------

  begin
    if  UNIT_KIND.TY = DN_RENAMES_UNIT  then
			--| INTENTIONNEL (recensement system.ads, 28/07) : renommage de
			--| paquetage (package X renames Y) -- ne declare RIEN : ni
			--| namespace, ni en-tete (AS_HEADER est d'ailleurs VOID).
			--| L'identite est celle de l'ORIGINE, resolue au site d'usage
			--| -- meme modele que les renames de sous-programmes
			--| (SUBPROGRAM_ORIGIN) et d'exceptions (pilier 11).  Avant
			--| cette garde : namespace _SYSTEM VIDE emis + TROU CODE_HEADER.
      return;
    end if;


    if  INSTANCE_COPIEE  then
      CODE_CONTROLES_D_INSTANCIATION( UNIT_KIND, PACK_ID );
    end if;
    if  CAS_NORMAL  then
      PUT_LINE( PACK_NAME & " = '" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
      CODI.OUVRIR_PAQUETAGE;									--| lot 94
    end if;
    if  INSTANCE_COPIEE  then										--| lot 65 : paquetage ordinaire (LRM 12.3)
      if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee de paquetage generique" ); end if;
      NEW_LINE;
      CODE_DECLARATIONS_D_INSTANCE( UNIT_KIND );
      CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );

    elsif  UNIT_KIND.TY = DN_INSTANTIATION  then
      CODI.TROU( "CODE_PACKAGE_DECL : instance sans copie de la specification", UNIT_KIND );		--| lot 70 : plus de modele partage

    else
      if  CAS_NORMAL and CODI.DEBUG  then PUT( tab50 & ";---------- PACKAGE DECLARATION" ); end if;
      NEW_LINE;

      CODE_HEADER( D( AS_HEADER, PACKAGE_DECL ) );

      declare
        EXC_LBL		:constant STRING	:= NEW_LABEL;
      begin
        PUT_LINE( "; EXC_LBL" & tab & EXC_LBL );
      end;
    end if;

    if  UNIT_KIND.TY /= DN_INSTANTIATION  or else  INSTANCE_COPIEE  then				--| tasking E4 : taches d'un paquetage sans
      TACHES.FIN_DE_SPEC( PACK_ID, D( SM_SPEC, PACK_ID ) );						--| corps exige
    end if;
    if  CAS_NORMAL  then
      PUT_LINE( "end namespace" );
      CODI.FERMER_PAQUETAGE;
    end if;
    DB( CD_COMPILED, PACK_ID, TRUE );
    if  CODI.DEBUG  then  NEW_LINE; end if;

    if  INSTANCE_COPIEE  and then  D( XD_BODY, PACK_ID ).TY = DN_PACKAGE_BODY  then			--| lot 65 : corps de l'instance elabore
      STRUCTURES.CODE_PACKAGE_BODY( D( XD_BODY, PACK_ID ) );						--| aussitot apres sa specification (12.3)
    end if;

    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    CODI.OUTPUT_CODE := SAVE_OUTPUT_CODE;

  end	  CODE_PACKAGE_DECL;
	--=================--


			---------------
  procedure		CODE_USE_PRAGMA	( USE_PRAGMA :TREE )
  is			---------------
  begin
    if  USE_PRAGMA.TY = DN_USE  then
      null;											--| INTENTIONNEL : use = visibilite, aucun code
    elsif  USE_PRAGMA.TY = DN_PRAGMA  then
      TACHES.CODE_PRAGMA( USE_PRAGMA );									--| tasking E3 : PRIORITY du programme principal
												--| le reste INTENTIONNEL (partiel) : cf. CODE_STM_PRAGMA --
												--| trier ICI si un pragma declaratif devient signifiant
    else
      CODI.TROU( "CODE_USE_PRAGMA", USE_PRAGMA );								--| vague 4 : dispatch muet
    end if;

  end	CODE_USE_PRAGMA;
	---------------


			--------------------
  procedure		CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN )
  is			--------------------
	-- Option B : empile FIRST ou LAST d'un sous-type discret (litteral
	-- d'enumeration DEFINISSANT : SM_POS, regle de STATIC_BOUND_VALUE, lot 60).
    FT		: TREE	:= CODI.FULL_TYPE_VIEW( T );
    RNG		: TREE;
    E		: TREE;
  begin
    if  FT.TY = DN_INDEX  then
      FT := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FT ) );
    end if;
    RNG := D( SM_RANGE, FT );
    if  RNG.TY = DN_RANGE  then
      if  IS_LAST  then  E := D( AS_EXP2, RNG );  else  E := D( AS_EXP1, RNG );  end if;
      if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, E ) ) );
      else
        EXPRESSIONS.CODE_EXP( E );
      end if;
    else
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST );
    end if;

  end	CODE_BORNE_SOUS_TYPE;
	--------------------


			-----------
  function		BASE_RECORD		( T :TREE )			return TREE
  is			-----------
	--| Lot 31 : vue complete du record de base (contraintes depouillees)
    R			: TREE		:= CODI.FULL_TYPE_VIEW( T );
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    return  R;
  end	BASE_RECORD;
	-----------


			-------------------
  function		A_PATRON_CONTRAINTE	( T :TREE )			return BOOLEAN
  is			-------------------
	--| Lot 51 (LRM 3.7.4, 6.2) : record STATIQUE (non dynamique, non represente) a
	--| discriminants par defaut.  Son patron porte, apres SIZ__ (deplacement 0), le mot
	--| _CONTR (deplacement CODI.PATRON_CONTR) : 0 pour le type, 1 pour un sous-type
	--| contraint.  Un formel out / in out le lit dans le patron de son doublet.  Le
	--| record dynamique garde __MUTABLE (lot 32).
    B			: TREE		:= BASE_RECORD( T );
  begin
    return  B.TY = DN_RECORD
      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( B )
      and then  not CODI.EST_RECORD_DYNAMIQUE( B )
      and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( B );
  end	A_PATRON_CONTRAINTE;
	-------------------


			---------------------
  procedure		CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE )
  is			---------------------
	--| Lot 51 : patron d'un sous-type contraint ANONYME de T (C : R (3), composant de
	--| ARRAY (...) OF R (4)) dans deux cellules adjacentes du cadre courant, a la
	--| disposition du patron du type : NOM = SIZ__ (recopie), NOM_c = _CONTR = 1.
	--| L'appelant range @NOM dans le second mot du doublet.
    B			: TREE		:= BASE_RECORD( T );
    LVL			:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( "VAR " & NOM & ", D" );
    PUT_LINE( "VAR " & NOM & "_c, D" );
    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, B ) ) & ", " );
    REGIONS_PATH( D( XD_SOURCE_NAME, B ) );
    PUT_LINE( TYPE_INFO_STR( B ) & ".SIZ__" );
    PUT_LINE( tab & "SD" & tab & LVL & ", " & NOM );
    PUT_LINE( tab & "LI" & tab & "1" );
    PUT_LINE( tab & "SD" & tab & LVL & ", " & NOM & "_c" );
  end	CODE_PATRON_CONTRAINT;
	---------------------


		--^^^^^^^^^^^^^^^^^^--
  function	  RECORD_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		--------------------
	-- Lot 34 : record non represente a partie variante -- la disposition additive
	-- laisse des zones mortes : un BLKCMP de tableaux de tels records serait faux.
    R		: TREE		:= CODI.FULL_TYPE_VIEW( T );
    VP		: TREE;
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    if  R.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( R )  then
      return  FALSE;
    end if;
    VP := D( AS_VARIANT_PART, D( SM_COMP_LIST, R ) );
    return  VP /= TREE_VOID  and then  VP /= TREE_NIL;

  end	RECORD_A_VARIANTES;
	------------------


		--^^^^^^^^^^^^^^^^^--
  function	  CHAMP_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		-------------------
	-- Lot 34 : record SANS variantes dont un composant (liste racine) est un record a
	-- variantes : un BLKCMP total comparerait les zones mortes du composant.
    R		: TREE		:= CODI.FULL_TYPE_VIEW( T );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID		: TREE;
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    if  R.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( R )  then
      return  FALSE;
    end if;
    DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, R ) ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY /= DN_NULL_COMP_DECL  then
	ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  if  RECORD_A_VARIANTES( D( SM_OBJ_TYPE, ID ) )  then
	    return  TRUE;
	  end if;
	end loop;
      end if;
    end loop;
    return  FALSE;

  end	CHAMP_A_VARIANTES;
	-----------------


			------------------
  function		RACINE_DISPOSITION	( T :TREE )			return TREE
  is			------------------
	--| Lot 34 : record qui porte la disposition (un derive TYPE D IS NEW R partage la
	--| liste des composants : ses cellules elaborees au type sont celles du parent)
    R			: TREE		:= BASE_RECORD( T );
  begin
    while  D( SM_DERIVED, R ) /= TREE_VOID  loop
      R := BASE_RECORD( D( SM_DERIVED, R ) );
    end loop;
    return  R;
  end	RACINE_DISPOSITION;
	------------------


			-----------------------------
  procedure		POSER_DISCRIMINANTS_COMPOSANT	( COMP_TYPE :TREE; OBJ_VAR :STRING; CONTROLER :BOOLEAN;
						  COMP_ID, OWNER :TREE := TREE_VOID )
  is			-----------------------------
	--| Lot 31 : discriminants de la contrainte COMP_TYPE (record contraint) ecrits dans
	--| l'objet dont l'adresse est dans la cellule OBJ_VAR du cadre courant.  Valeur
	--| elaboree, ou expression (un discriminant englobant se lit dans l'objet courant) ;
	--| CONTROLER : gamme du sous-type du discriminant (LRM 3.7.2).
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
    MUTABLE		: BOOLEAN	:= CODI.FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_RECORD;		--| lot 32 : valeurs par DEFAUT
    EXPS		: SEQ_TYPE;
    DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
  begin
    if  not MUTABLE  then
      EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, COMP_TYPE ) );
    end if;
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, DISCR_ID );
	if  MUTABLE  then
	  EXP := D( SM_INIT_EXP, DISCR_ID );
	  if  EXP = TREE_VOID  or else  EXP = TREE_NIL  then
	    CODI.TROU( "POSER_DISCRIMINANTS_COMPOSANT : discriminant sans valeur par defaut", DISCR_ID );
	  end if;
	else
	  if  IS_EMPTY( EXPS )  then
	    CODI.TROU( "POSER_DISCRIMINANTS_COMPOSANT : contrainte incomplete", COMP_TYPE );
	  end if;
	  POP( EXPS, EXP );
	end if;
	if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then		--| lot 34 : valeur elaboree au type
	  PUT( tab & CODI.OPER_LOAD_STR( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab
	       & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	  PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		    & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
	else
	  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( COMP_TYPE, TREE_VOID, DISCR_ID, EXP );
	end if;
	if  CONTROLER  and then  CODI.CHECKS_ENABLED  and then  EXP.TY /= DN_NUMERIC_LITERAL  then
	  EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) );
	end if;
	PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab & LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( DISCR_ID );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      end loop;
    end loop;
  end	POSER_DISCRIMINANTS_COMPOSANT;
	-----------------------------


			------------------
  procedure		CODE_TEST_VARIANTE	( VP, VAR_E, BASE :TREE;  OBJ_LVL_STR, OBJ_VAR :STRING )
  is			------------------
	--| Lot 34 : empile 1 si la variante VAR_E de la partie variante VP est ACTIVE dans
	--| l'objet (adresse dans OBJ_VAR du niveau OBJ_LVL_STR), 0 sinon.  Choix statiques
	--| (LRM 3.7.3) ; others : aucun choix des autres variantes ne convient.
    GOV_ID		: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
    N			: NATURAL	:= 0;
    EST_OTHERS		: BOOLEAN	:= FALSE;

		-----------
    procedure	CHOIX_DE	( V :TREE )						--| OU des choix de la variante V
    is		-----------
      CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, V ) );
      CH		: TREE;
      LO, HI_B	: INTEGER;
      OK		: BOOLEAN;

      procedure	DISCR
      is
      begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, GOV_ID ) ) & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	PUT_LINE( TYPE_INFO_STR( BASE ) & "." & PRINT_NAME( D( LX_SYMREP, GOV_ID ) ) );
      end	DISCR;
    begin
      while  not IS_EMPTY( CHOICES )  loop
	POP( CHOICES, CH );
	if  CH.TY /= DN_CHOICE_OTHERS  then
	  EXPRESSIONS.BORNES_CHOIX( CH, LO, HI_B, OK );
	  if  not OK  then
	    TROU( "CODE_TEST_VARIANTE choix de variante non statique", CH );
	  end if;
	  DISCR;
	  if  LO = HI_B  then
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	    PUT_LINE( tab & "CEQ" );
	  else
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	    PUT_LINE( tab & "CLT" );
	    DISCR;
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( HI_B ) );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "OU" );
	    PUT_LINE( tab & "LI" & tab & "1" );
	    PUT_LINE( tab & "OUX" );
	  end if;
	  N := N + 1;
	  if  N >= 2  then
	    PUT_LINE( tab & "OU" );
	  end if;
	else
	  EST_OTHERS := TRUE;
	end if;
      end loop;
    end	CHOIX_DE;
		--------

  begin
    CHOIX_DE( VAR_E );
    if  EST_OTHERS  then									--| others : non ( choix des autres )
      declare
	VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	V	: TREE;
      begin
	N := 0;
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, V );
	  if  V.TY = DN_VARIANT  and then  V /= VAR_E  then
	    CHOIX_DE( V );
	  end if;
	end loop;
	if  N = 0  then
	  PUT_LINE( tab & "LI" & tab & "1" );
	else
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( tab & "OUX" );
	end if;
      end;
    end if;
  end	CODE_TEST_VARIANTE;
	------------------


			----------------------
  procedure		CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
						  BORNER :BOOLEAN := FALSE )
  is			----------------------
	-- Option B (claude/conception_records_discriminants.md).  L'objet a ses
	-- DISCRIMINANTS poses ; l'adresse de ses donnees (au moins la partie
	-- statique) est dans la variable de cadre OBJ_VAR du niveau OBJ_LVL.
	-- Pour chaque composant dynamique, dans l'ordre de la disposition (variantes
	-- comprises, disposition additive) : bornes evaluees avec l'objet comme
	-- OBJET RECORD COURANT, COMP_SIZ, SIZ, OFS ; puis __TAILLE.  Les donnees
	-- suivent la partie statique, chacune alignee sur 8 octets.
	-- BORNER (lot 27, calcul de la taille MAXIMALE) : un intervalle non vide est
	-- ramene dans le sous-type d'indice au lieu de lever CONSTRAINT_ERROR -- le
	-- maximum porte sur les valeurs LEGALES ; le controle reel se fait sur les
	-- discriminants effectifs de l'objet.

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    OBJ_LVL_STR		:constant STRING	:= IMAGE( OBJ_LVL );
    OFS_VAR		:constant STRING	:= "__OFS" & NEW_LABEL;				-- deplacement courant (octets)
    BASE_NAME		: TREE;
    BORNER_COURANT	: BOOLEAN		:= BORNER;					--| lot 34 : vrai aussi dans une variante ABSENTE

		----------
    procedure	DANS_OBJET	( COMP_ID :TREE; CHAMP :NATURAL )
    is		----------
	-- sommet de pile -> champ CHAMP du descripteur de COMP_ID dans l'objet
    begin
      PUT( tab & "SID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( CHAMP ) );
    end	DANS_OBJET;
	----------

		-------------
    procedure	DEPUIS_OBJET	( COMP_ID :TREE; CHAMP :NATURAL )
    is		-------------
	-- champ CHAMP du descripteur de COMP_ID dans l'objet -> sommet de pile
    begin
      PUT( tab & "LID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( CHAMP ) );
    end	DEPUIS_OBJET;
	------------

		-------------------
    procedure	BORNE_DISCR_OU_TYPE	( COMP_ID, IDX :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )
    is		-------------------
	-- Lot 34 : borne evaluee au type (cellule __BF_ / __BL_ du record qui porte la
	-- disposition : un derive lit celle de son parent), sinon dans l'objet courant.
	-- Lot 55 : dimension K (__BF<K>_ / __BL<K>_ au-dela de la premiere).
      R		: TREE		:= RACINE_DISPOSITION( BASE_REC );
    begin
      if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, R ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	PUT_LINE( TYPE_INFO_STR( R ) & "." & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
      else
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
      end if;
    end	BORNE_DISCR_OU_TYPE;
	-------------------

		------------
    procedure	UN_COMPOSANT	( COMP_ID :TREE )
    is		------------
	-- Lot 55 : N dimensions -- descripteur a la disposition d'un patron de type
	-- tableau (CODI.DESC_FST, DESC_LST, DESC_SIZ_K), suivi de OFS.
      COMP_TYPE		: TREE		:= CODI.TYPE_DU_COMPOSANT( COMP_ID );				--| lot Booch A9
      IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
      IDX			: TREE;
      IDX_B_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) ) ) );
      IDX_B		: TREE;
      N			: NATURAL		:= CODI.DESC_DIMS( COMP_ID );
      ELEM		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, COMP_TYPE ) ) );
      ELEM_BITS		: INTEGER		:= CODI.STORAGE_UNIT;
      ELEM_DYN		: BOOLEAN		:= EST_TABLEAU_DYNAMIQUE( COMP_TYPE );			--| lot 54 : records dynamiques, pas
												--| elabore avec le type tableau (_PAS)
		---------
      procedure	PAS_BITS
      is	---------
	-- Lot 54 : empile le pas des composants en bits -- statique, ou _PAS du patron
	-- du type tableau de base pour des composants records dynamiques (c52008b).
	BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) );
      begin
	if  ELEM_DYN  then
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	  PUT_LINE( TYPE_INFO_STR( BASE ) & "._PAS" );
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
	end if;
      end	PAS_BITS;
		--------

		-----------
      procedure	BORNES_DIM	( K :NATURAL )
      is	-----------
	-- bornes de la dimension K dans le descripteur, puis controle LRM 3.6.1
	FST	:constant NATURAL	:= CODI.DESC_FST( K, N );
	LST	:constant NATURAL	:= CODI.DESC_LST( K, N );
	KS	:constant STRING	:= IMAGE( K );
      begin
	if  CODI.EST_COMPOSANT_REGULIER( COMP_ID )  then
	-- Composant REGULIER : bornes elaborees UNE fois au type -- patron du
	-- sous-type nomme, ou bloc local _<comp>__type du type record.
	  declare
	    NOM	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	    NIVEAU	:constant STRING	:= IMAGE( DI( CD_LEVEL, COMP_TYPE ) );

	    procedure	BORNE	( CHAMP :STRING )
	    is
	    begin
	      PUT( tab & "LD" & tab & NIVEAU & ", " );
	      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
	        and then  D( SM_TYPE_SPEC, NOM ) = COMP_TYPE
	      then
	        REGIONS_PATH( NOM );
	        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & "." & CHAMP );
	      else
	        declare
		R	: TREE	:= BASE_REC;
	        begin
		while  R.TY = DN_CONSTRAINED_RECORD  loop
		  R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
		end loop;
		REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, R ) ) ) & "._"
		          & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & "__type." & CHAMP );
	        end;
	      end if;
	    end	BORNE;

	  begin
	    BORNE( "_FST_" & KS );
	    DANS_OBJET( COMP_ID, FST );
	    BORNE( "_LST_" & KS );
	    DANS_OBJET( COMP_ID, LST );
	  end;
	else
	-- bornes evaluees dans l'objet courant ; une borne sans discriminant est celle
	-- evaluee au type (lot 34)
	  BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => FALSE, K => K );
	  DANS_OBJET( COMP_ID, FST );
	  BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => TRUE, K => K );
	  DANS_OBJET( COMP_ID, LST );
	end if;

	-- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
	-- du type tableau de base, sinon CONSTRAINT_ERROR
	if  BORNER_COURANT  then
	  declare
	    VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    OK_F	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    OK_L	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  begin
	    DEPUIS_OBJET( COMP_ID, LST );
	    DEPUIS_OBJET( COMP_ID, FST );
	    PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	    PUT_LINE( tab & "BT" & tab & VIDE );
	    DEPUIS_OBJET( COMP_ID, FST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BF" & tab & OK_F );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );				-- FST := INDEX'FIRST
	    DANS_OBJET( COMP_ID, FST );
	    PUT_LINE( OK_F & ':' );
	    DEPUIS_OBJET( COMP_ID, LST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BF" & tab & OK_L );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );				-- LST := INDEX'LAST
	    DANS_OBJET( COMP_ID, LST );
	    PUT_LINE( OK_L & ':' );
	    PUT_LINE( VIDE & ':' );
	  end;

	elsif  CODI.CHECKS_ENABLED  then
	  declare
	    VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  begin
	    DEPUIS_OBJET( COMP_ID, LST );
	    DEPUIS_OBJET( COMP_ID, FST );
	    PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	    PUT_LINE( tab & "BT" & tab & VIDE );
	    DEPUIS_OBJET( COMP_ID, FST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    DEPUIS_OBJET( COMP_ID, LST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    PUT_LINE( VIDE & ':' );
	  end;
	end if;
      end	BORNES_DIM;
		----------

    begin
      if  ELEM_DYN  then
        if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  or else  N /= 1  then
	CODI.TROU( "CODE_INIT_DESCRIPTEURS composant regulier ou multidimensionnel de records dynamiques", COMP_ID );
        end if;
      elsif  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
        ELEM_BITS := CODI.ADDR_SIZE * CODI.STORAGE_UNIT;
      elsif  D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID  then
        ELEM_BITS := ( ( DI( CD_IMPL_SIZE, ELEM ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;
      else
        CODI.TROU( "CODE_INIT_DESCRIPTEURS element de taille non statique", ELEM );
      end if;

      for  K  in  1 .. N  loop								--| lot 55 : chaque dimension
        POP( IDX_S, IDX );
        POP( IDX_B_S, IDX_B );
        BORNES_DIM( K );
      end loop;

      -- COMP_SIZ (bits)
      PAS_BITS;
      DANS_OBJET( COMP_ID, CODI.DESC_COMP_SIZ );

      -- tailles (bits), de la dimension interieure vers l'exterieure : SIZ_K (K < N)
      -- = taille d'une tranche, pas de l'indice K ; SIZ = taille totale
      PAS_BITS;
      for  K  in reverse  1 .. N  loop
        if  K < N  then
	PUT_LINE( tab & "DUP" );
	DANS_OBJET( COMP_ID, CODI.DESC_SIZ_K( K, N ) );
        end if;
        DEPUIS_OBJET( COMP_ID, CODI.DESC_LST( K, N ) );
        DEPUIS_OBJET( COMP_ID, CODI.DESC_FST( K, N ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );
        PUT_LINE( tab & "MUL" );
      end loop;
      PUT_LINE( tab & "DUP" );
      CODI.CONTROLE_TAILLE;										--| lot Booch A22
      DANS_OBJET( COMP_ID, CODI.DESC_SIZ );

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS_N( N ) );

      -- deplacement courant += aligne8( COUNT * octets par element )
      -- (au-dela de LIMITE_COMPOSANT : STORAGE_ERROR, LRM 11.1 -- calcul en
      -- 64 bits, avant toute troncature des champs D)
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );				--| lot 55 : taille totale (bits) -> octets
      PUT_LINE( tab & "DIV" );
      declare
        OK_LBL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.LIMITE_COMPOSANT ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & OK_LBL );
        PUT_LINE( tab & "LCA" & tab & "STANDARD.STORAGE_ERROR__exc.data_ptr" );
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
        PUT_LINE( OK_LBL & ':' );
      end;
      PUT_LINE( tab & "LI" & tab & "7" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "LI" & tab & "-8" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );
    end	UN_COMPOSANT;
	------------

		---------
    procedure	UN_RECORD	( COMP_ID :TREE )
    is		---------
	-- Lot 31 : composant record dynamique CONTRAINT.  Sa taille demande ses
	-- discriminants et ses descripteurs : partie statique TEMPORAIRE du composant
	-- dans le cadre, discriminants de la contrainte (l'objet englobant reste l'objet
	-- courant), descripteurs par recursion ; puis OFS (deplacement courant) et TAILLE
	-- (__TAILLE du composant) dans le descripteur de l'englobant.  L'objet composant
	-- est pose EN PLACE apres l'allocation (CODE_POSER_COMPOSANTS_RECORDS).
      COMP_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
      C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
      C_NAME		: TREE		:= D( XD_SOURCE_NAME, C_BASE );
      TMP		:constant STRING	:= "__CRD" & NEW_LABEL;
      SAUVE_NOM		:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
      SAUVE_LVL		: LEVEL_NUM	:= CODI.REC_COURANT_LVL;
    begin
      PUT( "VAR " & TMP & "__dat, " );
      REGIONS_PATH( C_NAME );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".size" );
      PUT_LINE( "VAR " & TMP & "_disp, " & CODI.T_ADR );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );
      if  COMP_TYPE.TY = DN_RECORD  then							--| lot 32 : composant MUTABLE -- taille
	CODE_TAILLE_MAX( C_BASE, TMP & "_max" );						--| maximale (bornes ramenees) ; defauts
	CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );					--| controles a la pose de l'objet
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
	DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & TMP & "_max" );
      else
	POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => not BORNER_COURANT,
				       COMP_ID => COMP_ID, OWNER => RACINE_DISPOSITION( BASE_REC ) );
	CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER_COURANT );
	CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );					--| la recursion a ote l'objet courant

	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );				--| OFS = deplacement courant
	DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );				--| TAILLE = __TAILLE du composant
	REGIONS_PATH( C_NAME );
	PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__TAILLE" );
      end if;
      PUT_LINE( tab & "DUP" );
      DANS_OBJET( COMP_ID, CODI.DESC_REC_TAILLE );
      PUT_LINE( tab & "LI" & tab & "7" );							--| deplacement courant += aligne8( TAILLE )
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "LI" & tab & "-8" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );
    end	UN_RECORD;
	---------

		-----------
    procedure	PARCOURIR	( CL :TREE )
    is		-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return;
      end if;

      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY /= DN_NULL_COMP_DECL  then
	ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  then
	    UN_COMPOSANT( ID );
	  elsif  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then				--| lot 31
	    UN_RECORD( ID );
	  end if;
	end loop;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
        VAR_S := LIST( D( AS_VARIANT_S, VP ) );
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  and then  BORNER_COURANT  then
	  PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	elsif  VAR_E.TY = DN_VARIANT  then							--| lot 34 (LRM 3.7.2, 3.7.3) : une variante
	  declare									--| ABSENTE n'est pas controlee : ses
	    INACTIF	:constant STRING	:= NEW_LABEL;					--| bornes y sont ramenees dans leur
	    FIN	:constant STRING	:= NEW_LABEL;					--| sous-type (disposition additive)
	  begin
	    CODE_TEST_VARIANTE( VP, VAR_E, BASE_REC, OBJ_LVL_STR, OBJ_VAR );
	    PUT_LINE( tab & "BF" & tab & INACTIF );
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	    PUT_LINE( tab & "BRA" & tab & FIN );
	    PUT_LINE( INACTIF & ':' );
	    BORNER_COURANT := TRUE;
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	    BORNER_COURANT := FALSE;
	    PUT_LINE( FIN & ':' );
	  end;
	end if;
        end loop;
      end if;
    end	PARCOURIR;
	---------

  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );

    -- donnees : apres la partie statique, alignees sur 8
    PUT_LINE( "VAR " & OFS_VAR & ", D" );
    PUT( tab & "LI" & tab & "((" );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size+7)/8*8)" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );

    CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );
    PARCOURIR( D( SM_COMP_LIST, BASE_REC ) );
    CODI.OTER_REC_COURANT;

    -- __TAILLE = fin du dernier composant dynamique
    PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
    CODI.CONTROLE_TAILLE( EN_BITS => FALSE );								--| lot Booch A22
    PUT( tab & "SID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );

  end	CODE_INIT_DESCRIPTEURS;
	----------------------


			--------------------
  function		A_COMPOSANTS_RECORDS	( REC_TYPE :TREE )	return BOOLEAN
  is			--------------------
	--| Lot 31 : le record (variantes comprises) a un composant record dynamique contraint
			-----------
    function		DANS_LISTE	( CL :TREE )	return BOOLEAN
    is			-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return  FALSE;
      end if;
      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
	      or else  ( CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( CODI.TYPE_DU_COMPOSANT( ID ) ) )	--| lot 54
	    then
	      return  TRUE;
	    end if;
	  end loop;
	end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, VAR_E );
	  if  VAR_E.TY = DN_VARIANT  and then  DANS_LISTE( D( AS_COMP_LIST, VAR_E ) )  then
	    return  TRUE;
	  end if;
	end loop;
      end if;
      return  FALSE;
    end	DANS_LISTE;
	-----------
  begin
    return  DANS_LISTE( D( SM_COMP_LIST, BASE_RECORD( REC_TYPE ) ) );
  end	A_COMPOSANTS_RECORDS;
	--------------------


			-----------------------------
  procedure		CODE_POSER_COMPOSANTS_RECORDS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING )
  is			-----------------------------
	-- Lot 31.  L'objet (adresse dans OBJ_VAR, niveau OBJ_LVL) est alloue, sa partie
	-- statique et ses descripteurs sont poses.  Chaque composant record dynamique
	-- contraint (variantes comprises, disposition additive) est pose EN PLACE a
	-- objet + OFS : discriminants de la contrainte (reevalues sans effet de bord :
	-- discriminant englobant, LRM 3.7.1, ou valeur elaboree au type), descripteurs,
	-- __MUTABLE = 0, puis ses propres composants records (recursion).
    BASE_REC		: TREE		:= BASE_RECORD( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    OBJ_LVL_STR		:constant STRING	:= IMAGE( OBJ_LVL );

		---------
    procedure	UN_RECORD	( COMP_ID :TREE )
    is		---------
      COMP_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
      C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
      CELL		:constant STRING	:= "__CRP" & NEW_LABEL;
    begin
      PUT_LINE( "VAR " & CELL & ", " & CODI.T_ADR );
      PUT( tab & "LIVA" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );				--| @descripteur
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      CODI.DESC_REC_VERS_OBJET( COMP_ID );							--| @objet composant
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL );
      CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );						--| discriminant englobant : dans l'objet
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, CELL,					--| contraint : controles faits au calcul
				     CONTROLER => COMP_TYPE.TY = DN_RECORD,
				     COMP_ID => COMP_ID, OWNER => RACINE_DISPOSITION( BASE_REC ) );			--| de taille ; mutable (lot 32) : ICI
      CODI.OTER_REC_COURANT;
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, CELL );
      if  COMP_TYPE.TY = DN_RECORD  then
	PUT_LINE( tab & "LI" & tab & "1" );							--| composant MUTABLE (LRM 3.7.1)
      else
	PUT_LINE( tab & "LI" & tab & "0" );							--| composant CONTRAINT
      end if;
      PUT( tab & "SID" & tab & LVL_STR & ", " & CELL & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__MUTABLE" );
      if  A_COMPOSANTS_RECORDS( C_BASE )  then
	CODE_POSER_COMPOSANTS_RECORDS( C_BASE, CODI.CUR_LEVEL, CELL );
      end if;
    end	UN_RECORD;
	---------

		----------
    procedure	UN_TABLEAU	( COMP_ID :TREE )
    is		----------
	-- Lot 54 (c52008b) : composant dynamique dont les composants sont des records
	-- DYNAMIQUES (TYPE AR IS ARRAY (NATURAL RANGE <>) OF REC1 (3, 5) ; C : AR (1 .. D)).
	-- Chaque composant devient un objet valide, copie du gabarit fabrique avec le type
	-- tableau (CODE_UNCONSTRAINED_ARRAY_DECL), comme pour les objets du lot 27 ;
	-- longueur et pas lus dans le descripteur.
      COMP_TYPE		: TREE		:= CODI.TYPE_DU_COMPOSANT( COMP_ID );				--| lot Booch A9
      BASE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) );
      CELL		:constant STRING	:= "__CTP" & NEW_LABEL;

		------
      procedure	CHAMP	( DEPL :NATURAL;  DEST :STRING )
      is	------
      begin
	PUT( tab & "LID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( COMP_ID );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( DEPL ) );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );								-- bits -> octets
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & DEST );
      end	CHAMP;
	-----

    begin
      if  ELEMENT_TABLEAU( COMP_TYPE ).TY /= DN_CONSTRAINED_RECORD  then
	CODI.TROU( "CODE_POSER_COMPOSANTS_RECORDS tableau de records dynamiques non contraints en composant", COMP_ID );
      end if;
      PUT_LINE( "VAR " & CELL & "_d, " & CODI.T_ADR );
      PUT_LINE( "VAR " & CELL & "_l, " & CODI.T_ADR );
      PUT_LINE( "VAR " & CELL & "_p, " & CODI.T_ADR );
      PUT_LINE( "VAR " & CELL & "_g, " & CODI.T_ADR );
      PUT( tab & "LIVA" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );				--| @descripteur
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      CODI.DESC_VERS_DONNEES( COMP_ID );							--| @donnees
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL & "_d" );
      CHAMP( CODI.DESC_SIZ, CELL & "_l" );							--| longueur (octets)
      CHAMP( CODI.DESC_COMP_SIZ, CELL & "_p" );						--| pas (octets)
      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );				--| gabarit du type tableau
      REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( TYPE_INFO_STR( BASE ) & "._GABARIT" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL & "_g" );
      CODE_INIT_IMPLICITE_TABLEAU( COMP_TYPE, CELL & "_d", CELL & "_l", CELL & "_p", CELL & "_g" );
    end	UN_TABLEAU;
	----------

		-----------
    procedure	PARCOURIR	( CL :TREE )
    is		-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
      end if;
      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
	      UN_RECORD( ID );
	    elsif  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( CODI.TYPE_DU_COMPOSANT( ID ) )  then
	      UN_TABLEAU( ID );								--| lot 54
	    end if;
	  end loop;
	end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, VAR_E );
	  if  VAR_E.TY = DN_VARIANT  then							--| lot 34 : variante ACTIVE seule
	    declare
	      SAUT	:constant STRING	:= NEW_LABEL;
	    begin
	      CODE_TEST_VARIANTE( VP, VAR_E, BASE_REC, OBJ_LVL_STR, OBJ_VAR );
	      PUT_LINE( tab & "BF" & tab & SAUT );
	      PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	      PUT_LINE( SAUT & ':' );
	    end;
	  end if;
	end loop;
      end if;
    end	PARCOURIR;
	---------

  begin
    PARCOURIR( D( SM_COMP_LIST, BASE_REC ) );
  end	CODE_POSER_COMPOSANTS_RECORDS;
	----------------------


			---------------
  procedure		CODE_TAILLE_MAX	( REC_TYPE :TREE;  MAX_VAR :STRING )
  is			---------------
	-- Option B, taille MAXIMALE d'un objet NON CONTRAINT d'un type a discriminants
	-- par defaut : MAX_VAR (cellule D du cadre courant, declaree ici) := max du
	-- __TAILLE sur les combinaisons des bornes FIRST/LAST des sous-types de
	-- discriminants, posees dans une partie statique temporaire.  Les bornes
	-- des composants sont ramenees dans leur sous-type d'indice (BORNER) : aucun
	-- controle ici (lot 27) -- il revient aux discriminants effectifs de l'objet.
	-- Sortie de CODE_OBJET_DYNAMIQUE (etape 3) pour servir aussi au pas d'un
	-- tableau de records mutables, elabore avec le TYPE tableau.
    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    BASE_NAME	: TREE;
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP		:constant STRING	:= "__TMX" & NEW_LABEL;
    DISCRS	: array ( 1 .. 4 ) of TREE;
    NB		: NATURAL		:= 0;
    DECL_S2	: SEQ_TYPE;
    DECL2	: TREE;
    ID_S2	: SEQ_TYPE;
    ID2		: TREE;
    COMBI	: NATURAL;
    NB_COMB	: NATURAL		:= 1;							-- 2 ** NB (sans "**" : TLALOC refuse 0 .. 2 ** NB - 1)

		-----------
    procedure	BORNE_DISCR	( DISCR :TREE; IS_LAST :BOOLEAN )
    is		-----------
	-- empile FIRST ou LAST du sous-type du discriminant
    begin
      CODE_BORNE_SOUS_TYPE( D( SM_OBJ_TYPE, DISCR ), IS_LAST );
    end	BORNE_DISCR;
	-----------

  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );
    PUT( "VAR " & TMP & "__dat, " );								-- partie statique temporaire
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, " & CODI.T_ADR );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );
    DECL_S2 := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DECL_S2 )  loop
      POP( DECL_S2, DECL2 );
      ID_S2 := LIST( D( AS_SOURCE_NAME_S, DECL2 ) );
      while  not IS_EMPTY( ID_S2 )  loop
	POP( ID_S2, ID2 );
	if  NB = DISCRS'LAST  then
	  CODI.TROU( "CODE_OBJET_DYNAMIQUE taille max : plus de 4 discriminants", ID2 );
	else
	  NB := NB + 1;
	  DISCRS( NB ) := ID2;
	end if;
      end loop;
    end loop;

    PUT_LINE( "VAR " & MAX_VAR & ", D" );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
    for  I in 1 .. NB  loop
      NB_COMB := NB_COMB * 2;
    end loop;
    for  C in NATURAL range 0 .. NB_COMB - 1  loop
      COMBI := C;
      for  I in 1 .. NB  loop
	BORNE_DISCR( DISCRS( I ), IS_LAST => COMBI mod 2 = 1 );
	COMBI := COMBI / 2;
	PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCRS( I ) ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( DISCRS( I ) );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCRS( I ) ) ) );
      end loop;
      CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp", BORNER => TRUE );
      declare
	SKIP	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BF" & tab & SKIP );
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( SKIP & ':' );
      end;
    end loop;
  end	CODE_TAILLE_MAX;
	---------------


			---------------
  procedure		ELABORER_PATRON		( NOM :STRING;  T :TREE;  CONTRAINTE :TREE := TREE_VOID )
  is			---------------
	--| Lot 82 (conception_lot82.md) : le patron d'un sous-type tableau contraint ANONYME est elabore
	--| une fois, au point ou la LRM elabore la contrainte : declaration du porteur (type d'acces :
	--| _A__desig, LRM 3.8 ; type tableau : _T__comp, LRM 3.6) ou evaluation d'un allocateur (4.8).
	--| PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC pose CD_LEVEL et ferme l'espace.
	--| Lot 83 : sous-type composant SCALAIRE a intervalle ecrit (ARRAY (...) OF INTEGER RANGE
	--| L .. R) : patron _T__comp a bornes FST / LST, comme _X__sta d'un objet (lot 66) ; lu
	--| par le controle de gamme et la conversion vers un type tableau.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR	: CHARACTER;
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
    PUT_LINE( "namespace " & NOM );
    if  T.TY = DN_CONSTRAINED_ARRAY  then
      TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T, CONTRAINTE );				--| lot 87 : contrainte SOURCE (controle de
    else												--| compatibilite des intervalles, c36104a)
      SIZE_CHAR := OPER_SIZ_CHAR( T );
      PUT_LINE( "VAR use__info, " & CODI.T_ADR );
      PUT_LINE( "VAR SIZ__, D" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
      PUT_LINE( "VAR FST, " & SIZE_CHAR );
      PUT_LINE( "VAR LST, " & SIZE_CHAR );
      PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, D( SM_BASE_TYPE, T ) ) ) );
      CODI.CONTROLE_TAILLE( PATRON => TRUE );										--| lot Booch A22
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, T ), IS_LAST => FALSE );
      PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, T ), IS_LAST => TRUE );
      PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
      PUT_LINE( "end namespace" );
      DI( CD_LEVEL,    T, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, T, TRUE );
    end if;
  end	ELABORER_PATRON;
	---------------


			--------------------
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
						  MUTABLE :BOOLEAN := FALSE;  INITIALISER :BOOLEAN := FALSE )
  is			--------------------
	-- Option B.  Fabrique un objet record dynamique NEUF et laisse son adresse :
	--   1. partie statique temporaire dans le cadre ;
	--   2. discriminants : les premieres expressions de DSCRMT_EXP_S, dans
	--      l'ordre des discriminants (SM_NORMALIZED_DSCRMT_S d'une vue
	--      contrainte, ou SM_NORMALIZED_COMP_S d'un agregat : discriminants en tete) ;
	--      liste VIDE : valeurs par defaut des discriminants ;
	--   3. CODE_INIT_DESCRIPTEURS ;
	--   4. bloc de __TAILLE octets (co-pile, ou tas pour un allocateur) et copie
	--      de la partie statique.
	-- MUTABLE (objet NON CONTRAINT, etape 3) : avant tout, taille MAXIMALE --
	-- descripteurs evalues pour chaque combinaison des bornes FIRST/LAST des
	-- sous-types de discriminants (bornes de composants supposees monotones),
	-- plus grand __TAILLE garde ; le bloc a cette taille ; __MUTABLE = 1.
	-- Les autres composants restent a remplir (agregat, valeurs par defaut).

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP			:constant STRING	:= "__DYN" & NEW_LABEL;
    BASE_NAME		: TREE;
    EXPS		: SEQ_TYPE	:= DSCRMT_EXP_S;
    DSCRMT_DECL_S		: SEQ_TYPE;
    DSCRMT_DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
    MAX_VAR		:constant STRING	:= "__MAX" & NEW_LABEL;


  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );

    -- 1. partie statique temporaire
    PUT( "VAR " & TMP & "__dat, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, " & CODI.T_ADR );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );

    if  MUTABLE  then
      CODE_TAILLE_MAX( BASE_REC, MAX_VAR );							--| lot 27 : procedure partagee
    end if;

    -- 2. discriminants
    DSCRMT_DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DSCRMT_DECL_S )  loop
      POP( DSCRMT_DECL_S, DSCRMT_DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, DISCR_ID );
        if  IS_EMPTY( EXPS )  then									-- liste vide : valeurs par DEFAUT
	EXP := D( SM_INIT_EXP, DISCR_ID );								-- (new R : objet alloue contraint
	if  EXP = TREE_VOID  or else  EXP = TREE_NIL  then						--  par ses defauts, LRM 4.8)
	  CODI.TROU( "CODE_OBJET_DYNAMIQUE discriminant sans valeur", DISCR_ID );
	end if;
        else
	POP( EXPS, EXP );
        end if;
        EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( REC_TYPE, TREE_VOID, DISCR_ID, EXP );			-- valeur elaboree, ou l'expression
        PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
        REGIONS_PATH( DISCR_ID );
        PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      end loop;
    end loop;

    -- 3. descripteurs, __TAILLE, __MUTABLE
    CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp" );
    if  MUTABLE  then
      PUT_LINE( tab & "LI" & tab & "1" );
    else
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;
    PUT( tab & "SID" & tab & LVL_STR & ", " & TMP & "_disp, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );

    -- 4. bloc (__TAILLE, ou maximum si MUTABLE) et copie de la partie statique
    if  MUTABLE  then
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX_VAR );
    else
      PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
      REGIONS_PATH( BASE_NAME );
      PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
    end if;
    if  SUR_LE_TAS  then
      CODI.CODE_RESERVER;										--| lot 4
    else
      PUT_LINE( tab & "CO_VAR" );
    end if;
    PUT_LINE( tab & "DUP" );									-- @DST (reste : @objet)
    PUT( tab & "LI" & tab );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );						-- LEN
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );				-- @SRC
    PUT_LINE( tab & "BLKMOV" );

    if  A_COMPOSANTS_RECORDS( BASE_REC )  then							--| lot 31 : composants records poses en place
      PUT_LINE( "VAR " & TMP & "_obj, " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_obj" );
      CODE_POSER_COMPOSANTS_RECORDS( BASE_REC, CODI.CUR_LEVEL, TMP & "_obj" );
    end if;

    if  INITIALISER  and then  A_INIT_IMPLICITE( BASE_REC )  then				--| lot 34 : GABARIT d'un tableau de records
      PUT_LINE( "VAR " & TMP & "_ini, " & CODI.T_ADR );						--| dynamiques -- valeurs implicites posees
      PUT_LINE( tab & "DUP" );								--| avant les copies (evaluees une fois par
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_ini" );				--| gabarit, non par composant : ecart connu)
      CODE_INIT_IMPLICITE( REC_TYPE, TMP & "_ini" );
    end if;

  end	CODE_OBJET_DYNAMIQUE;
	--------------------


			---------------
  function		ELEMENT_TABLEAU	( T :TREE )		return TREE
  is			---------------
	-- Lot 27 : vue complete du type des composants d'un type tableau.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
  begin
    if  TS.TY = DN_CONSTRAINED_ARRAY  then
      TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end if;
    if  TS.TY /= DN_ARRAY  then
      return TREE_VOID;
    end if;
    return  FULL_TYPE_VIEW( D( SM_COMP_TYPE, TS ) );
  end	ELEMENT_TABLEAU;
	---------------


			---------------------
  function		EST_TABLEAU_DYNAMIQUE	( T :TREE )		return BOOLEAN
  is			---------------------
	-- Lot 27 : tableau dont les composants sont des records dynamiques (option B).
    E		: TREE		:= ELEMENT_TABLEAU( T );
  begin
    return  E /= TREE_VOID
	and then  ( E.TY = DN_RECORD  or else  E.TY = DN_CONSTRAINED_RECORD )
	and then  EST_RECORD_DYNAMIQUE( E );
  end	EST_TABLEAU_DYNAMIQUE;
	---------------------


			--------------
  function		TAILLE_STATIQUE	( T :TREE )		return NATURAL
  is			--------------
	-- Lot 26 : taille statique en octets d'un tableau contraint ou d'un record
	-- (CD_IMPL_SIZE arrondi a l'octet, comme le pas des tableaux de
	-- DECLARATIONS.TYPES_DECLS), 0 si elle n'est pas connue.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
  begin
    if  CODI.EST_ACCES( TS )  then								--| lot 87 : pas d'un composant d'acces
      return  NATURAL( CODI.ADDR_SIZE );							--| (COMP_SIZE_BITS)
    end if;
    if  TS.TY = DN_CONSTRAINED_RECORD  then
      TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end if;
    if  D( CD_IMPL_SIZE, TS ) = TREE_VOID  or else  D( CD_IMPL_SIZE, TS ) = TREE_NIL
      or else  DI( CD_IMPL_SIZE, TS ) <= 0
    then
      return 0;
    end if;
    return  NATURAL( ( DI( CD_IMPL_SIZE, TS ) + STORAGE_UNIT - 1 ) / STORAGE_UNIT );
  end	TAILLE_STATIQUE;
	--------------


			---------------------
  function		A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN
  is			---------------------
	-- Lot 26 : vrai si un objet du type T (record ou tableau contraint) recoit des
	-- valeurs implicites (LRM 3.2.1) : record contraint (discriminants a poser),
	-- record a discriminants par defaut ou a composants par defaut, tableau
	-- contraint dont les composants en recoivent.  Records dynamiques : seulement
	-- les discriminants d'un record contraint, et pas comme composants de tableau.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
    BASE		: TREE;
    ELEM		: TREE;
  begin
    if  TS.TY = DN_RECORD  or else  TS.TY = DN_CONSTRAINED_RECORD  then
      BASE := TS;
      if  TS.TY = DN_CONSTRAINED_RECORD  then
        BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      end if;
      if  BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )  then
        return FALSE;
      end if;
      if  TS.TY = DN_CONSTRAINED_RECORD  then
        return TRUE;
      end if;
      return  not EST_RECORD_DYNAMIQUE( BASE )
	and then  ( not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, BASE ) ) )  or else  A_INIT_IMPLICITE( BASE ) );

    elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      ELEM := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE ) );
      if  CODI.EST_ACCES( ELEM )  then								--| lot 87 (LRM 3.2.1) : composants d'acces
        return  TRUE;										--| a null
      elsif  ELEM.TY = DN_RECORD  or else  ELEM.TY = DN_CONSTRAINED_RECORD  then
        if  ELEM.TY = DN_CONSTRAINED_RECORD
          and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, ELEM ) ).TY = DN_RECORD
        then
	if  EST_RECORD_DYNAMIQUE( FULL_TYPE_VIEW( D( SM_BASE_TYPE, ELEM ) ) )  then
	  return FALSE;
	end if;
        elsif  ELEM.TY = DN_RECORD  and then  EST_RECORD_DYNAMIQUE( ELEM )  then
	return FALSE;
        end if;
        return  A_INIT_IMPLICITE_TYPE( ELEM );
      elsif  ELEM.TY = DN_CONSTRAINED_ARRAY  then
        return  TAILLE_STATIQUE( ELEM ) > 0  and then  A_INIT_IMPLICITE_TYPE( ELEM );
      end if;
    end if;
    return FALSE;
  end	A_INIT_IMPLICITE_TYPE;
	---------------------


			-----------------------------------
  function		COMPOSANT_A_CONTRAINTE_DEPENDANTE	( COMP_ID :TREE )		return BOOLEAN
  is			-----------------------------------
	--| Lot 49 (LRM 3.7.2) : composant de sous-type record contraint dont une expression
	--| de la contrainte reference un discriminant de l'englobant (C1 : REC (D3, F1)) :
	--| sa compatibilite depend des discriminants de l'objet.
    CT			: TREE;
    EXP_S		: SEQ_TYPE;
    EXP			: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
      return  FALSE;
    end if;
    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    if  CT.TY /= DN_CONSTRAINED_RECORD  then
      return  FALSE;
    end if;
    EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, CT ) );
    while  not IS_EMPTY( EXP_S )  loop
      POP( EXP_S, EXP );
      if  CODI.CONTIENT_DISCRIMINANT( EXP )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	COMPOSANT_A_CONTRAINTE_DEPENDANTE;
	---------------------------------


			-----------------------
  function		A_CONTRAINTE_DEPENDANTE	( REC_BASE :TREE )		return BOOLEAN
  is			-----------------------
	--| Lot 49 : un composant du record REC_BASE, variantes comprises, a une contrainte
	--| qui depend d'un discriminant (COMPOSANT_A_CONTRAINTE_DEPENDANTE).

		-----
    function	LISTE	( CL :TREE )		return BOOLEAN
    is		-----
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
      V_S	: SEQ_TYPE;
      V_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return  FALSE;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	declare
	  I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	  I	: TREE;
	begin
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  COMPOSANT_A_CONTRAINTE_DEPENDANTE( I )  then
	      return  TRUE;
	    end if;
	  end loop;
	end;
        end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return  FALSE;
      end if;
      V_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( V_S )  loop
        POP( V_S, V_E );
        if  V_E.TY = DN_VARIANT  and then  LISTE( D( AS_COMP_LIST, V_E ) )  then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    end	LISTE;
	-----

  begin
    if  REC_BASE.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    return  LISTE( D( SM_COMP_LIST, REC_BASE ) );
  end	A_CONTRAINTE_DEPENDANTE;
	-----------------------


			-------------
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  COMP_ID, OWNER :TREE := TREE_VOID;				--| lot 34 : composant d'un record
					  CONTROLES_SEULS :BOOLEAN := FALSE )				--| lot 49 : contraintes seules
  is			-------------
	-- Lot 26 : record (composant d'un record ou d'un tableau) dont l'adresse est dans
	-- OBJ_VAR : ses discriminants -- ceux de la contrainte (LRM 3.7.2), evalues avec
	-- l'objet courant de l'appelant, ou ses defauts (LRM 3.7.1) -- controles contre
	-- leur sous-type, puis ses propres valeurs implicites (CODE_INIT_IMPLICITE).
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_TYPE	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    C_BASE	: TREE		:= C_TYPE;
    C_EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
    CONTRAINT	: BOOLEAN		:= C_TYPE.TY = DN_CONSTRAINED_RECORD;
    C_EXP		: TREE;
    C_DECL_S	: SEQ_TYPE;
    C_DECL	: TREE;
  begin
    if  CONTRAINT  then
      C_BASE  := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
      C_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
    end if;
    if  C_BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  not ( CONTRAINT  or else  not EST_RECORD_DYNAMIQUE( C_BASE ) )
    then
      return;
    end if;
    C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
    while  not IS_EMPTY( C_DECL_S )  loop
      POP( C_DECL_S, C_DECL );
      declare
        C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
        C_ID	: TREE;
      begin
        while  not IS_EMPTY( C_ID_S )  loop
	POP( C_ID_S, C_ID );
	C_EXP := TREE_VOID;
	if  CONTRAINT  then
	  if  not IS_EMPTY( C_EXP_S )  then  POP( C_EXP_S, C_EXP );  end if;
	else
	  C_EXP := D( SM_INIT_EXP, C_ID );							-- defaut (3.7.1)
	end if;
	if  C_EXP /= TREE_VOID  and then  C_EXP /= TREE_NIL  then
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & OBJ_VAR );					-- @record
	  PUT( tab & "LI" & tab );								-- + deplacement du discriminant
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, C_BASE ) ) )
		& "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
	  PUT_LINE( tab & "ADD" );
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, C_EXP )  then		--| lot 34 : valeur elaboree au type
	    PUT( tab & CODI.OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) ) & tab
		 & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );						--| englobant
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );		-- valeur elaboree d'un sous-type nomme
	  end if;
	  EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
	end if;
        end loop;
      end;
    end loop;

    if  CONTROLES_SEULS  then									--| lot 49 : ses composants a contrainte
      CODE_INIT_IMPLICITE( C_TYPE, OBJ_VAR, CONTROLES_SEULS => TRUE );				--| dependante, sans valeur par defaut
    elsif  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
      CODE_INIT_IMPLICITE( C_TYPE, OBJ_VAR );
    end if;
  end	INIT_RECORD_A;
	-------------


			---------------------------
  procedure		CODE_INIT_IMPLICITE_TABLEAU	( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING;
							  PAS_VAR, GAB_VAR :STRING := "" )
  is			---------------------------
	-- Lot 26 (LRM 3.2.1) : valeurs implicites des composants d'un tableau contraint
	-- dont l'adresse des donnees est dans DATA_VAR et la longueur en octets dans
	-- LEN_VAR (variables de cadre du niveau courant).  Boucle a l'execution sur
	-- les composants, au pas de leur taille (celui de TYPES_DECLS : CD_IMPL_SIZE
	-- arrondi a l'octet, ou <record>.size) : record -> INIT_RECORD_A ; tableau
	-- contraint de taille statique -> recursion.
	-- Lot 27, composants records DYNAMIQUES : GAB_VAR contient l'adresse d'un
	-- gabarit (objet auto-relatif, discriminants et descripteurs poses) et
	-- PAS_VAR le pas en octets ; chaque composant en recoit une copie (BLKMOV
	-- du pas entier), puis ses valeurs implicites.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TS		: TREE		:= FULL_TYPE_VIEW( ARR_TYPE );
    ELEM		: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) ) );
    CUR		:constant STRING	:= "__INT" & NEW_LABEL;
    FIN		:constant STRING	:= CUR & "_F";
    BOUCLE	:constant STRING	:= NEW_LABEL;
    SORTIE	:constant STRING	:= NEW_LABEL;
  begin
    if  GAB_VAR = ""  and then  not A_INIT_IMPLICITE_TYPE( TS )  then
      return;
    end if;
    PUT_LINE( "VAR " & CUR & ", " & CODI.T_ADR );						-- @composant courant
    PUT_LINE( "VAR " & FIN & ", " & CODI.T_ADR );						-- @fin des donnees
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & DATA_VAR );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & DATA_VAR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & LEN_VAR );
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FIN );
    PUT_LINE( BOUCLE & ':' );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & FIN );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BF" & tab & SORTIE );

    if  GAB_VAR /= ""  then
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );						-- @DST
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PAS_VAR );					-- LEN
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & GAB_VAR );					-- @SRC
      PUT_LINE( tab & "BLKMOV" );
      if  A_INIT_IMPLICITE( ELEM )  then
        CODE_INIT_IMPLICITE( ELEM, CUR );
      end if;
    elsif  CODI.EST_ACCES( ELEM )  then								--| lot 87 : composant d'acces <- null
      TACHES.VALEUR_INITIALE( ELEM );									--| tasking E4 : composant tache <- une tache
      PUT_LINE( tab & "SI" & CODI.T_ADR & tab & LVL_STR & ", " & CUR & ", 0" );
    elsif  ELEM.TY = DN_CONSTRAINED_ARRAY  then
      declare
        E_LEN	:constant STRING	:= CUR & "_L";
      begin
        PUT_LINE( "VAR " & E_LEN & ", " & CODI.T_ADR );
        PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( ELEM ) ) );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & E_LEN );
        CODE_INIT_IMPLICITE_TABLEAU( ELEM, CUR, E_LEN );
      end;
    else
      INIT_RECORD_A( ELEM, CUR );
    end if;

    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );						-- composant suivant
    if  PAS_VAR /= ""  then
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PAS_VAR );
    elsif  TAILLE_STATIQUE( ELEM ) > 0  then
      PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( ELEM ) ) );
    else
      declare
        E_BASE	: TREE		:= ELEM;
      begin
        if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
	E_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
        end if;
        PUT( tab & "LI" & tab );								-- taille symbolique (TYPES_DECLS)
        REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, E_BASE ) ) ) & ".size" );
      end;
    end if;
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "BRA" & tab & BOUCLE );
    PUT_LINE( SORTIE & ':' );
  end	CODE_INIT_IMPLICITE_TABLEAU;
	---------------------------

			----------------
  function		A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN
  is			----------------
	-- Lot 25 : vrai si un objet du type record REC_TYPE recoit une valeur implicite
	-- (LRM 3.2.1) dans un composant, variantes comprises : valeur par defaut, ou
	-- composant record dont les discriminants sont a poser ou qui en recoit lui-meme.
    BASE		: TREE		:= FULL_TYPE_VIEW( REC_TYPE );

		-----------
    function	LISTE_A_INIT	( CL :TREE )		return BOOLEAN
    is		-----------
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
      V_S	: SEQ_TYPE;
      V_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return FALSE;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	declare
	  I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	  I	: TREE;
	  CT	: TREE;
	begin
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  D( SM_INIT_EXP, I ) /= TREE_VOID  then
	      return TRUE;
	    end if;
	    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, I ) );
	    if  CODI.EST_ACCES( CT )  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( I )		--| lot 87 (LRM 3.2.1) : composant d'acces,
	      and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( I )				--| valeur implicite null
	    then
	      return TRUE;
	    end if;
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( I )						--| lot 34 : composant record dynamique
	      and then  A_INIT_IMPLICITE( BASE_RECORD( CT ) )					--| (INIT_UN, lot 31) a valeurs implicites
	    then
	      return TRUE;
	    end if;
	    if  ( CT.TY = DN_CONSTRAINED_RECORD  or else  CT.TY = DN_RECORD			-- lot 26 : meme critere qu'INIT_UN
	          or else  CT.TY = DN_CONSTRAINED_ARRAY )						-- (record represente ou dynamique :
	      and then  A_INIT_IMPLICITE_TYPE( CT )							-- rien a produire)
	    then
	      return TRUE;
	    end if;
	  end loop;
	end;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return FALSE;
      end if;
      V_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( V_S )  loop
        POP( V_S, V_E );
        if  V_E.TY = DN_VARIANT  and then  LISTE_A_INIT( D( AS_COMP_LIST, V_E ) )  then
	return TRUE;
        end if;
      end loop;
      return FALSE;
    end	LISTE_A_INIT;
	-----------

  begin
    if  BASE.TY = DN_CONSTRAINED_RECORD  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE ) );
    end if;
    if  BASE.TY /= DN_RECORD  then
      return FALSE;
    end if;
    return  LISTE_A_INIT( D( SM_COMP_LIST, BASE ) );
  end	A_INIT_IMPLICITE;
	----------------


			------------------
  procedure		CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  CONTROLES_SEULS :BOOLEAN := FALSE )
  is			------------------
	-- Lot 25 (LRM 3.2.1, 3.7.2) : valeurs implicites des composants d'un objet record
	-- dont l'adresse des donnees est dans la variable de cadre OBJ_VAR (niveau courant)
	-- et dont les discriminants sont deja poses.  Commun a l'objet declare, a l'objet
	-- alloue (new R) et au composant record d'un record (recursion).
	--   - composants de la liste, puis ceux de la variante CHOISIE d'apres le
	--     discriminant gouvernant lu DANS L'OBJET (cascade a l'execution, choix
	--     statiques par EXPRESSIONS.BORNES_CHOIX ; variantes imbriquees : recursion) ;
	--     les autres variantes ne sont pas evaluees ;
	--   - composant avec defaut : sa valeur ; composant record sans defaut : ses
	--     discriminants (contrainte, ou defauts), puis ses propres valeurs implicites.
	-- L'objet record courant (lecture d'un discriminant dans un defaut) est OBJ_VAR
	-- pendant le parcours ; celui de l'appelant est restaure en sortie.
	-- Lot 49, CONTROLES_SEULS (objet d'essai de CONTROLER_COMPATIBILITE, LRM 3.7.2) :
	-- aucune valeur par defaut n'est evaluee ; seuls les composants a contrainte
	-- dependante recoivent leurs discriminants, controles, recursivement ; variante
	-- choisie seule, comme pour un objet.
    LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
    LVL_STR	:constant STRING	:= IMAGE( LVL );
    REC_BASE	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    SAUVE_NOM	:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
    SAUVE_LVL	:constant LEVEL_NUM	:= CODI.REC_COURANT_LVL;

		-------------
    procedure	ADR_COMPOSANT	( COMP_STR :STRING )						--| empile @objet.composant
    is		-------------
    begin
      PUT( tab & "LIVA " & LVL_STR & ", " & OBJ_VAR & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, REC_BASE ) );
      PUT_LINE( TYPE_INFO_STR( REC_BASE ) & "." & COMP_STR );
    end	ADR_COMPOSANT;
	-------------

		-------
    procedure	INIT_UN		( COMP_ID :TREE )						--| valeur implicite d'UN composant
    is		-------
      FIELD_INIT	: TREE		:= D( SM_INIT_EXP, COMP_ID );
      COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
      C_TYPE	: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
    begin
      if  CONTROLES_SEULS  then									--| lot 49 : contraintes seules
	if  COMPOSANT_A_CONTRAINTE_DEPENDANTE( COMP_ID )  then
	  declare
	    C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & C_OBJ & ", " & CODI.T_ADR );
	    ADR_COMPOSANT( COMP_STR );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	    INIT_RECORD_A( C_TYPE, C_OBJ, COMP_ID, RACINE_DISPOSITION( REC_BASE ), CONTROLES_SEULS => TRUE );
	  end;
	end if;

      elsif  EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then						--| lot 31 : objet composant deja pose
	if  FIELD_INIT /= TREE_VOID  then							--| (discriminants, descripteurs) a
	  ADR_COMPOSANT( COMP_STR );								--| objet + OFS : valeur par defaut comme
	  DESC_REC_VERS_OBJET( COMP_ID );							--| par affectation, sinon ses propres
	  if  FIELD_INIT.TY = DN_AGGREGATE  then						--| valeurs implicites
	    EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );
	  else
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( FIELD_INIT, COMP_TYPE );
	  end if;
	elsif  A_INIT_IMPLICITE( BASE_RECORD( C_TYPE ) )  then
	  declare
	    C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & C_OBJ & ", " & CODI.T_ADR );
	    ADR_COMPOSANT( COMP_STR );
	    DESC_REC_VERS_OBJET( COMP_ID );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	    CODE_INIT_IMPLICITE( C_TYPE, C_OBJ );
	  end;
	end if;

      elsif  FIELD_INIT /= TREE_VOID  and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
        ADR_COMPOSANT( COMP_STR );								--| @descripteur dans l'objet
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT, SANS_GLISSEMENT => TRUE );	--| lot 91

      elsif  FIELD_INIT /= TREE_VOID  then

        if  FIELD_INIT.TY = DN_AGGREGATE  then							-- composant composite : descente recursive
	if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	  PUT_LINE( "; CODE_INIT_IMPLICITE : composant composite d'un record represente non gere" );
	  raise PROGRAM_ERROR;
	end if;
	ADR_COMPOSANT( COMP_STR );
	EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );					-- l'adresse du champ est sur la pile, CODE_AGGREGATE la consomme

        elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY							--| lot 83 : composant tableau contraint,
	and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )				--| defaut qui n'est pas un agregat
	and then  not ( D( CD_LEVEL, C_TYPE ).PT = P  and then  D( CD_LEVEL, C_TYPE ).TY = DN_VIRGIN )
	and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| lot 91 : ou bloc local
        then												--| _<comp>__type (sous-type anonyme ;
													--| C : A1 := X1, C : A2 := X (L .. R),
	declare										--| conversion) : copie controlee
	  N	:constant STRING	:= "__ICT" & NEW_LABEL;					--| (longueurs, LRM 3.2.1), comme
	begin										--| pour un objet
	  PUT_LINE( "VAR " & N & "_d, " & CODI.T_ADR );
	  PUT_LINE( "VAR " & N & "_i, " & CODI.T_ADR );
	  ADR_COMPOSANT( COMP_STR );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_d" );
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, C_TYPE ) ) & ", " );
	  if  SUFFIXE_PORTEUR( C_TYPE )'LENGTH > 0							--| patron propre : nomme, ou porte
	    or else  ( D( XD_SOURCE_NAME, C_TYPE ).TY in CLASS_TYPE_NAME
		     and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C_TYPE ) ) ) = C_TYPE )
	  then
	    REGIONS_PATH( D( XD_SOURCE_NAME, C_TYPE ) );
	    PUT_LINE( TYPE_INFO_STR( C_TYPE ) & ".use__info" );
	  else											--| STRING (2 .. 4) : bloc local
	    REGIONS_PATH( COMP_ID );								--| du composant (le defaut etait
	    PUT_LINE( '_' & COMP_STR & "__type.use__info" );					--| range comme un scalaire)
	  end if;
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_i" );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( FIELD_INIT, C_TYPE, N & "_d", N & "_i", SANS_GLISSEMENT => TRUE );	--| lot 91
	end;

        else										-- composant scalaire : store direct
	if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & OBJ_VAR );				-- @data du record
	  REPRESENTED_ITEMS.CODE_STORE_REP_COMPONENT( COMP_ID, FIELD_INIT );
	else
	  ADR_COMPOSANT( COMP_STR );
	  EXPRESSIONS.CODE_EXP( FIELD_INIT );
	  EXPRESSIONS.CODE_RANGE_CHECK( C_TYPE );						-- LRM 3.2.1 : defaut dans le sous-type du composant
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );
	end if;
        end if;

      elsif  CODI.EST_ACCES( C_TYPE )								--| lot 87 (LRM 3.2.1) : composant d'acces
        and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| sans defaut : null
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
      then
        ADR_COMPOSANT( COMP_STR );
        TACHES.VALEUR_INITIALE( C_TYPE );								--| tasking E4 : composant tache <- une tache
        PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );

      elsif  ( C_TYPE.TY = DN_CONSTRAINED_RECORD  or else  C_TYPE.TY = DN_RECORD )
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )
      then
			-- Composant record sans defaut : discriminants (contrainte, evaluee avec
			-- l'objet englobant comme objet courant, ou defauts) et valeurs implicites,
			-- par INIT_RECORD_A sur une variable qui recoit l'adresse du composant.
        declare
	C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
        begin
	PUT_LINE( "VAR " & C_OBJ & ", " & CODI.T_ADR );						-- @donnees du composant
	ADR_COMPOSANT( COMP_STR );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	INIT_RECORD_A( C_TYPE, C_OBJ, COMP_ID, RACINE_DISPOSITION( REC_BASE ) );
        end;

      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY							--| lot Booch A19 (LRM 3.2.1) : composant
        and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| tableau dont une borne depend d'un
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )				--| discriminant (descripteur, option B),
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )							--| elements a valeurs implicites.  Rien
      then											--| n'etait produit : les elements gardaient
        declare											--| ce que la memoire contenait.
	C_DSC	:constant STRING	:= "__INI" & NEW_LABEL;						--| Adresse et longueur sont lues au
	C_OBJ	:constant STRING	:= C_DSC & "_D";							--| descripteur, deja pose ; la boucle est
	C_LEN	:constant STRING	:= C_DSC & "_L";							--| celle du lot 26
        begin
	PUT_LINE( "VAR " & C_DSC & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & C_OBJ & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & C_LEN & ", " & CODI.T_ADR );
	ADR_COMPOSANT( COMP_STR );								-- @descripteur dans l'objet
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_DSC );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & C_DSC );
	CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	PUT_LINE( tab & "LID" & tab & LVL_STR & ", " & C_DSC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );	-- longueur, en bits au descripteur
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- octets
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_LEN );
	CODE_INIT_IMPLICITE_TABLEAU( C_TYPE, C_OBJ, C_LEN );
        end;

      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
        and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )
        and then  TAILLE_STATIQUE( C_TYPE ) > 0
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )
      then
			-- Lot 26 : composant tableau (de taille statique) de records.
        declare
	C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	C_LEN	:constant STRING	:= C_OBJ & "_L";
        begin
	PUT_LINE( "VAR " & C_OBJ & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & C_LEN & ", " & CODI.T_ADR );
	ADR_COMPOSANT( COMP_STR );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( C_TYPE ) ) );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_LEN );
	CODE_INIT_IMPLICITE_TABLEAU( C_TYPE, C_OBJ, C_LEN );
        end;
      end if;
    end	INIT_UN;
	-------

		----------
    procedure	INIT_LISTE	( CL :TREE )
    is		----------
      L_S	: SEQ_TYPE;
      L_D	: TREE;
      VP	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	declare
	  I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	  I	: TREE;
	begin
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    INIT_UN( I );
	  end loop;
	end;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return;
      end if;
      declare
        GOV_ID	: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
        GOV_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GOV_ID ) );
        LBL_DONE	:constant STRING	:= NEW_LABEL;
        VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
        VAR_E	: TREE;

		-----
        procedure	DISCR								--| discriminant gouvernant de l'objet
        is		-----
        begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, GOV_ID ) ) & tab & LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, REC_BASE ) );
	PUT_LINE( TYPE_INFO_STR( REC_BASE ) & "." & GOV_STR );
        end	DISCR;
	-----

      begin
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  then
	  declare
	    LBL_NEXT	:constant STRING	:= NEW_LABEL;
	    CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, VAR_E ) );
	    CH		: TREE;
	    IS_OTHERS	: BOOLEAN		:= FALSE;
	    N_TESTS	: NATURAL		:= 0;
	    LO, HI_B	: INTEGER;
	    OK		: BOOLEAN;
	  begin
	    while  not IS_EMPTY( CHOICES )  loop
	      POP( CHOICES, CH );
	      if  CH.TY = DN_CHOICE_OTHERS  then
	        IS_OTHERS := TRUE;
	      else
	        EXPRESSIONS.BORNES_CHOIX( CH, LO, HI_B, OK );
	        if  not OK  then
		TROU( "CODE_INIT_IMPLICITE choix de variante non statique", CH );
	        end if;
	        if  LO = HI_B  then
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
		PUT_LINE( tab & "CEQ" );
	        else
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
		PUT_LINE( tab & "CLT" );							-- d < lo
		DISCR;
		PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( HI_B ) );
		PUT_LINE( tab & "CGT" );							-- d > hi
		PUT_LINE( tab & "OU" );
		PUT_LINE( tab & "LI" & tab & "1" );
		PUT_LINE( tab & "OUX" );							-- dans l'intervalle
	        end if;
	        N_TESTS := N_TESTS + 1;
	        if  N_TESTS >= 2  then
		PUT_LINE( tab & "OU" );							-- choix multiples : A | B
	        end if;
	      end if;
	    end loop;
	    if  not IS_OTHERS  then
	      PUT_LINE( tab & "BF" & tab & LBL_NEXT );
	    end if;
	    INIT_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    PUT_LINE( tab & "BRA" & tab & LBL_DONE );
	    if  not IS_OTHERS  then
	      PUT_LINE( LBL_NEXT & ':' );
	    end if;
	  end;
	end if;
        end loop;
        PUT_LINE( LBL_DONE & ':' );
      end;
    end	INIT_LISTE;
	----------

  begin
    if  REC_BASE.TY = DN_CONSTRAINED_RECORD  then						-- base PRIVEE possible (derive d'un prive)
      REC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, REC_BASE ) );
    end if;
    if  REC_BASE.TY /= DN_RECORD  then
      return;
    end if;
    if  CONTROLES_SEULS  then
      if  not A_CONTRAINTE_DEPENDANTE( REC_BASE )  then
        return;
      end if;
    elsif  not A_INIT_IMPLICITE( REC_BASE )  then
      return;
    end if;
    POSER_REC_COURANT( LVL, OBJ_VAR );
    INIT_LISTE( D( SM_COMP_LIST, REC_BASE ) );
    if  SAUVE_NOM'LENGTH > 0  then
      POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );
    else
      OTER_REC_COURANT;
    end if;
  end	CODE_INIT_IMPLICITE;
	------------------


			----------------------------
  procedure		CONTROLER_INTERVALLE_DISCRET	( DISCRETE_RANGE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING;  SAUF :TREE := TREE_VOID )
  is			----------------------------
	-- Lot 87 (LRM 3.3.2, 3.6.1, 5.5) : intervalle discret ecrit MARQUE range L .. R
	-- (indice d'un tableau contraint, boucle for) : ses bornes, deja evaluees une
	-- fois et rangees en FST_ADR, LST_ADR, doivent appartenir a la marque si
	-- l'intervalle n'est pas nul (c36104a).  Autres formes : rien a controler.
	-- SAUF : marque deja controlee par l'appelant (sous-type d'indice de la base).
    SUB_IND	: TREE;
    MARQUE	: TREE;
  begin
    if  DISCRETE_RANGE = TREE_VOID  or else  DISCRETE_RANGE.TY /= DN_DISCRETE_SUBTYPE  then
      return;
    end if;
    SUB_IND := D( AS_SUBTYPE_INDICATION, DISCRETE_RANGE );
    if  D( AS_CONSTRAINT, SUB_IND ) = TREE_VOID
      or else  ( D( AS_CONSTRAINT, SUB_IND ).TY /= DN_RANGE
	       and then  D( AS_CONSTRAINT, SUB_IND ).TY /= DN_RANGE_ATTRIBUTE )
    then
      return;
    end if;
    MARQUE := D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) ) );
    if  MARQUE.TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    MARQUE := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, MARQUE ) );
    if  MARQUE /= SAUF  then
      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( MARQUE, MARQUE, CHARGE, FST_ADR, LST_ADR );
    end if;
  end	CONTROLER_INTERVALLE_DISCRET;
	----------------------------


			--------------------------
  procedure		CONTROLER_DISCRET_IMMEDIAT	( DISCRETE_RANGE :TREE )
  is			--------------------------
	-- Lot 87 (LRM 3.3.2, 4.1.2, 4.3.2) : MARQUE range L .. R en choix d'agregat
	-- ou en tranche (c36104a/b) : ces chemins relisent l'intervalle par
	-- CODE_DISCRETE_RANGE_BOUND ; le controle de compatibilite est fait a part,
	-- en tete.  Bornes et marque statiques : decide ici ; sinon bornes evaluees
	-- dans deux temporaires (expressions en principe sans effet de bord).
    SUB_IND	: TREE;
    RNG		: TREE;
    MARQUE	: TREE;
    V_L, V_R	: INTEGER;
    M_L, M_R	: INTEGER;
    OK_L, OK_R	: BOOLEAN;
    OK_ML, OK_MR	: BOOLEAN;
  begin
    if  not CODI.CHECKS_ENABLED
      or else  DISCRETE_RANGE = TREE_VOID  or else  DISCRETE_RANGE.TY /= DN_DISCRETE_SUBTYPE
    then
      return;
    end if;
    SUB_IND := D( AS_SUBTYPE_INDICATION, DISCRETE_RANGE );
    RNG     := D( AS_CONSTRAINT, SUB_IND );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return;
    end if;
    MARQUE := D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) ) );
    if  MARQUE.TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    MARQUE := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, MARQUE ) );
    if  MARQUE = D( SM_BASE_TYPE, MARQUE )
      or else  ( MARQUE.TY /= DN_INTEGER  and then  MARQUE.TY /= DN_ENUMERATION )
    then
      return;
    end if;

    TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, RNG ), V_L, OK_L );
    TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, RNG ), V_R, OK_R );
    OK_ML := FALSE;
    OK_MR := FALSE;
    if  D( SM_RANGE, MARQUE ) /= TREE_VOID  and then  D( SM_RANGE, MARQUE ).TY = DN_RANGE  then
      TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, D( SM_RANGE, MARQUE ) ), M_L, OK_ML );
      TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, D( SM_RANGE, MARQUE ) ), M_R, OK_MR );
    end if;
    if  OK_L  and then  OK_R  and then  OK_ML  and then  OK_MR  then
      if  V_L <= V_R  and then  ( V_L < M_L  or else  V_R > M_R )  then
        PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
      end if;
      return;
    end if;

    declare
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      TMP	:constant STRING	:= "CDI" & LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR" & tab & TMP & "_F, " & CODI.T_MOT );
      PUT_LINE( "VAR" & tab & TMP & "_L, " & CODI.T_MOT );
      EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", " & TMP & "_F" );
      EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", " & TMP & "_L" );
      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( MARQUE, MARQUE, "L" & CODI.T_MOT,
				LVL_STR & ", " & TMP & "_F", LVL_STR & ", " & TMP & "_L" );
    end;
  end	CONTROLER_DISCRET_IMMEDIAT;
	--------------------------


			------------------------
  procedure		CONTROLER_INDICES_TABLEAU	( CA :TREE )
  is			------------------------
	-- Lot 88 (LRM 3.6.1, 4.8) : contrainte d'indice d'un designe tableau ecrite
	-- dans une indication d'acces (ACC (L .. R), NEW ACC (L .. R)) : chaque
	-- intervalle non nul dans le sous-type d'indice de la base (c48008d).
	-- Statique : decide ici ; sinon bornes evaluees dans deux temporaires.
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CA ) );
    BASE_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CA ) ) ) );
    IDX		: TREE;
    BI		: TREE;
    RNG		: TREE;
    BRNG	: TREE;
    V_L, V_R, B_L, B_R	: INTEGER;
    OK_L, OK_R, OK_BL, OK_BR	: BOOLEAN;
  begin
    while  not IS_EMPTY( IDX_S )  and then  not IS_EMPTY( BASE_S )  loop
      POP( IDX_S, IDX );
      POP( BASE_S, BI );
      RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
      BI  := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BI ) );
      BRNG := D( SM_RANGE, BI );
      if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
        and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, BI ) ) ) <= 32
      then
        TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, RNG ), V_L, OK_L );
        TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, RNG ), V_R, OK_R );
        OK_BL := FALSE;
        OK_BR := FALSE;
        if  BRNG /= TREE_VOID  and then  BRNG.TY = DN_RANGE  then
	TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, BRNG ), B_L, OK_BL );
	TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, BRNG ), B_R, OK_BR );
        end if;
        if  OK_L  and then  OK_R  and then  OK_BL  and then  OK_BR  then
	if  V_L <= V_R  and then  ( V_L < B_L  or else  V_R > B_R )  then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	end if;
        else
	declare
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  TMP	:constant STRING	:= "CIT" & LABEL_STR( NEW_LABEL );
	begin
	  PUT_LINE( "VAR" & tab & TMP & "_F, " & CODI.T_MOT );
	  PUT_LINE( "VAR" & tab & TMP & "_L, " & CODI.T_MOT );
	  EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & TMP & "_F" );
	  EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & TMP & "_L" );
	  TYPES_DECLS.CODE_COMPATIBILITE_BORNES( BI, BI, "L" & CODI.T_MOT, LVL & ", " & TMP & "_F", LVL & ", " & TMP & "_L" );
	end;
        end if;
      end if;
    end loop;
  end	CONTROLER_INDICES_TABLEAU;
	------------------------


			-----------------------
  procedure		CONTROLER_COMPATIBILITE	( T :TREE;  ACCES, COMP_ID, OWNER :TREE := TREE_VOID;
						  ANONYME_SEUL :BOOLEAN := FALSE )
  is			-----------------------
	--| Lot 49 (LRM 3.7.2) : une contrainte de discriminants est compatible si chaque
	--| valeur appartient au sous-type de son discriminant ET si chaque sous-type de
	--| composant qui depend d'un discriminant est compatible, valeurs substituees.  Le
	--| controle se fait a l'ELABORATION de l'indication de sous-type T (record contraint
	--| de base STATIQUE ; les records dynamiques ont l'objet d'essai du lot 34) : objet
	--| d'essai de cadre, discriminants poses depuis la contrainte (valeurs elaborees du
	--| proprietaire, d'ACCES, ou du composant COMP_ID de OWNER), puis CODE_INIT_IMPLICITE
	--| en mode CONTROLES_SEULS (aucune valeur par defaut evaluee ; variante choisie).
	--| Rien n'est emis si aucun composant n'a de contrainte dependante.  ANONYME_SEUL :
	--| sous-type nomme deja controle a sa propre elaboration.
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_TYPE		: TREE		:= FULL_TYPE_VIEW( T );
    C_BASE		: TREE;
    NOM			: TREE;
    EXP_S		: SEQ_TYPE;
    EXP			: TREE;
    DECL_S		: SEQ_TYPE;
    DECL		: TREE;

		--------------
    procedure	VALEURS_SEULES
    is		--------------
	--| Lot 87 (LRM 3.7.2) : sans objet d'essai (pas de contrainte dependante,
	--| record dynamique ou represente, taille encore inconnue), chaque valeur
	--| est au moins controlee contre le sous-type de son discriminant
	--| (c37211a, c37214a).  Valeur et sous-type statiques : decide ici.
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      D_TYPE	: TREE;
      V, LO, HI	: INTEGER;
      OK, OK_LO, OK_HI	: BOOLEAN;
    begin
      EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
      DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	D_TYPE := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
	TYPES_DECLS.STATIC_BOUND_VALUE( EXP, V, OK );
	OK_LO := FALSE;
	OK_HI := FALSE;
	if  D( SM_RANGE, D_TYPE ) /= TREE_VOID  and then  D( SM_RANGE, D_TYPE ).TY = DN_RANGE  then
	  TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, D( SM_RANGE, D_TYPE ) ), LO, OK_LO );
	  TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, D( SM_RANGE, D_TYPE ) ), HI, OK_HI );
	end if;
	if  OK  and then  OK_LO  and then  OK_HI  then
	  if  V < LO  or else  V > HI  then
	    PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	  end if;
	else
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
	    PUT( tab & CODI.OPER_LOAD_STR( D_TYPE ) & tab & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, ACCES, ID, EXP );
	  end if;
	  EXPRESSIONS.CODE_RANGE_CHECK( D_TYPE );
	  PUT_LINE( tab & "DROP" );
	end if;
        end loop;
      end loop;
    end	VALEURS_SEULES;
	--------------

  begin
    if  T.TY = DN_CONSTRAINED_ACCESS  and then  ACCES = TREE_VOID  then				--| lot 87 : ACC (E) anonyme (composant
      NOM := D( XD_SOURCE_NAME, T );								--| de tableau, c37211e) : sa contrainte
      if  ANONYME_SEUL  and then  NOM /= TREE_VOID						--| de designe ; lot 88 : T BRUT
        and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )			--| (FULL_TYPE_VIEW suit l'acces
        and then  D( SM_TYPE_SPEC, NOM ) = T								--| contraint vers sa base)
      then
        return;
      end if;
      if  FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 88 : ACC (L .. R)
        CONTROLER_INDICES_TABLEAU( FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) ) );
        return;
      end if;
      CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, T ), ACCES => T, COMP_ID => COMP_ID,
			   OWNER => OWNER, ANONYME_SEUL => TRUE );
      return;
    end if;
    if  C_TYPE.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    C_BASE := BASE_RECORD( C_TYPE );
    if  C_BASE.TY /= DN_RECORD  then
      return;
    end if;
    if  ANONYME_SEUL  then
      NOM := D( XD_SOURCE_NAME, C_TYPE );
      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
    end if;
    if  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  EST_RECORD_DYNAMIQUE( C_BASE )  or else  not A_CONTRAINTE_DEPENDANTE( C_BASE )
    then
      VALEURS_SEULES;										--| lot 87
      return;
    end if;
    NOM := RACINE_DISPOSITION( C_BASE );							--| taille encore inconnue (composant de
    if  D( CD_IMPL_SIZE, NOM ) = TREE_VOID  or else  DI( CD_IMPL_SIZE, NOM ) <= 0  then		--| type prive non complete) : valeurs
      VALEURS_SEULES;										--| seules (lot 87 ; c37214a, c37216a)
      if  ACCES /= TREE_VOID  and then  COMP_ID = TREE_VOID  and then  NB_DIFFEREES < MAX_DIFFEREES  then	--| lot 91 (LRM 3.7.2, 3.8.1) : designe
        NB_DIFFEREES := NB_DIFFEREES + 1;							--| encore incomplet -- controle complet
        DIFFEREES_T( NB_DIFFEREES ) := T;							--| repris a la declaration complete
        DIFFEREES_ACCES( NB_DIFFEREES ) := ACCES;						--| (COMPATIBILITES_DIFFEREES, c37216a)
        DIFFEREES_BASE( NB_DIFFEREES ) := C_BASE;
      end if;
      return;
    end if;

    declare
      ESSAI		:constant STRING	:= "__ESSAI" & NEW_LABEL;
    begin
      PUT( "VAR " & ESSAI & "__dat, " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".size" );
      PUT_LINE( "VAR " & ESSAI & ", " & CODI.T_ADR );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & ESSAI & "__dat" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ESSAI );

      EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
      DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        declare
	ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	ID	: TREE;
        begin
	while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	  POP( ID_S, ID );
	  POP( EXP_S, EXP );
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & ESSAI );					-- @essai.discriminant
	  PUT( tab & "LI" & tab );
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
	  PUT_LINE( TYPE_INFO_STR( C_BASE ) & "." & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  PUT_LINE( tab & "ADD" );
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then		--| valeur elaboree au type englobant
	    PUT( tab & CODI.OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab
	         & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, ACCES, ID, EXP );			--| valeur elaboree du proprietaire
	  end if;
	  EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
	end loop;
        end;
      end loop;

      CODE_INIT_IMPLICITE( C_TYPE, ESSAI, CONTROLES_SEULS => TRUE );
    end;
  end	CONTROLER_COMPATIBILITE;
	-----------------------


			-------------------------
  procedure		COMPATIBILITES_DIFFEREES	( BASE :TREE )
  is			-------------------------
	--| Lot 91 (LRM 3.7.2, 3.8.1) : ACCESS T (E), T encore incomplet a la declaration du
	--| type d'acces -- valeurs seules alors (CONTROLER_COMPATIBILITE) ; la compatibilite
	--| avec les composants dependants est controlee a la declaration complete de T
	--| (fin de CODE_RECORD_DECL), ou sa disposition est connue (c37216a).
    K		: NATURAL	:= 1;
  begin
    while  K <= NB_DIFFEREES  loop
      if  DIFFEREES_BASE( K ) = BASE  then
        declare
	T	: constant TREE	:= DIFFEREES_T( K );
	A	: constant TREE	:= DIFFEREES_ACCES( K );
        begin
	DIFFEREES_T( K ) := DIFFEREES_T( NB_DIFFEREES );
	DIFFEREES_ACCES( K ) := DIFFEREES_ACCES( NB_DIFFEREES );
	DIFFEREES_BASE( K ) := DIFFEREES_BASE( NB_DIFFEREES );
	NB_DIFFEREES := NB_DIFFEREES - 1;
	CONTROLER_COMPATIBILITE( T, ACCES => A );
        end;
      else
        K := K + 1;
      end if;
    end loop;
  end	COMPATIBILITES_DIFFEREES;
	-------------------------


			--------------------------
  function		SOUS_TYPE_RECORD_CONTRAINT	( T :TREE )	return BOOLEAN
  is			--------------------------
	--| Lot 91 : sous-type record contraint (vue complete) -- seul cas ou le controle
	--| des discriminants d'une valeur initiale emet du code.
  begin
    return  T /= TREE_VOID
      and then  ( T.TY = DN_CONSTRAINED_RECORD  or else  FULL_TYPE_VIEW( T ).TY = DN_CONSTRAINED_RECORD );
  end	SOUS_TYPE_RECORD_CONTRAINT;
	--------------------------

	------------
end	DECLARATIONS;
	------------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
