------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER )
				----------
	package body		STRUCTURES
				----------
is

  THE_COMPILATION_UNIT	: TREE;
  DECL_A_VERIFIER		: TREE		:= TREE_VOID;					--| lot 85 : declaration dont le corps propre teste le
											--| drapeau d'elaboration (pose par CODE_SUBPROGRAM_BODY,
											--| lu et efface en tete de CODE_BLOCK_BODY)

  package CODI	renames EXPANDER.UTILS;
  use CODI;

  procedure CODE_TRANS_WITH_INCLUDES ( COMPILATION_UNIT :TREE );
  procedure INCLURE_ANNEXES_DES_SOUCHES ( UNIT_BODY :TREE );							--| lot 73

			--^^^^^^^^^^^^^^^^^^^^^--
  procedure		  CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE )
  is			-------------------------

    UNIT_ALL_DECL		: TREE	:= D( AS_ALL_DECL, COMPILATION_UNIT );
  begin
    CODI.CUR_LEVEL	    := 0;
    CODI.ENCLOSING_BODY := TREE_VOID;
    THE_COMPILATION_UNIT := COMPILATION_UNIT;
    CODI.UNITE_COURANTE  := COMPILATION_UNIT;								--| tasking E1
    TACHES.NOUVELLE_UNITE;										--| tasking E4

    if  UNIT_ALL_DECL.TY = DN_SUBUNIT  then
			--| Lot 73 : le FINC d'une sous-unite est inclus DANS le corps de son parent
			--| (namespace imbrique) : les inclusions de ses with n'y ont pas leur place.
			--| Elles vont dans l'annexe <unite>.WFINC, que l'unite parente inclut a son
			--| niveau bibliotheque (INCLURE_ANNEXES_DES_SOUCHES), avec celles des souches
			--| de la sous-unite elle-meme.
      CODI.OUVRIR_ANNEXE( ".WFINC" );
      CODE_WITH_CONTEXT( D( AS_CONTEXT_ELEM_S, COMPILATION_UNIT ), EMIT_INCLUDES => TRUE );
      INCLURE_ANNEXES_DES_SOUCHES( D( AS_SUBUNIT_BODY, UNIT_ALL_DECL ) );
      CODI.FERMER_ANNEXE;
    else
      CODE_WITH_CONTEXT( D( AS_CONTEXT_ELEM_S, COMPILATION_UNIT ), EMIT_INCLUDES => TRUE );
      CODE_TRANS_WITH_INCLUDES( COMPILATION_UNIT );
      INCLURE_ANNEXES_DES_SOUCHES( UNIT_ALL_DECL );
    end if;

    case  UNIT_ALL_DECL.TY  is

    when  DN_SUBPROG_ENTRY_DECL	=>
      CODI.IN_SPEC_UNIT := TRUE;
      DECLARATIONS.CODE_SUBPROG_ENTRY_DECL( UNIT_ALL_DECL );						-- les instanciations génériques sont comprises  (unit_kind instantiation)

    when  DN_PACKAGE_DECL		=>
      CODI.IN_SPEC_UNIT := TRUE;
      DECLARATIONS.CODE_PACKAGE_DECL( UNIT_ALL_DECL );							-- les instanciations génériques sont comprises  (unit_kind instantiation)

    when  DN_GENERIC_DECL		=>
      CODI.IN_SPEC_UNIT := TRUE;
      DECLARATIONS.CODE_GENERIC_DECL( UNIT_ALL_DECL );

    when  DN_SUBPROGRAM_BODY		=>
      CODI.IN_SPEC_UNIT := FALSE;
      CODI.MARQUER( UNIT_ALL_DECL );									--| lot 7 bis : la ligne de PROCEDURE, avant PRO
      CODE_SUBPROGRAM_BODY( UNIT_ALL_DECL );

    when  DN_PACKAGE_BODY		=>
      CODI.IN_SPEC_UNIT := FALSE;
      CODE_PACKAGE_BODY( UNIT_ALL_DECL );

    when  DN_SUBUNIT		=>
			--| Niveau de depart du subunit : reprendre le niveau enregistre par
			--| l'unite PARENTE sur la premiere declaration (stub ou spec), meme
			--| canal bibliotheque que CD_LABEL.  Invariant : CD_LEVEL d'un id de
			--| sous-programme = niveau d'EXECUTION de son corps (pose apres
			--| INC_LEVEL).  Un package separe n'a PAS de cd_level (schema DIANA :
			--| dn_package_id n'en porte aucun) ; sans frame, son niveau = celui du
			--| sous-programme englobant le plus proche (remontee XD_REGION, les
			--| packages sont transparents ; TREE_VOID = bibliotheque).  Demarrer a 0
			--| n'etait juste que pour les subunits de bibliotheque (parent sans
			--| frame) : un subunit de SOUS-PROGRAMME (idl-sem_phase-*.adb) se
			--| compilait un cran trop haut et son LINK ecrasait le display du
			--| parent -- segfault ENUM_IMAGE de FIX_PRE (La 1, use__info -> 0).
      declare
        SUB_BODY		: TREE	:= D( AS_SUBUNIT_BODY, UNIT_ALL_DECL );
        FIRST_DECL_ID	: TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, SUB_BODY ) );
      begin
        declare										--| lot 77 : sous-unite corps d'un generique :
	R	: TREE	:= FIRST_DECL_ID;						--| jamais codee, comme tout corps generique ;
        begin										--| les instances en sont des copies (cd5003i).
	while  R /= TREE_VOID  and then  R.TY in CLASS_DEF_NAME  loop				--| lot 78 : ni une sous-unite contenue dans
	  if  R.TY = DN_GENERIC_ID								--| un corps generique : elle y est greffee
	    or else  ( ( R.TY = DN_PROCEDURE_ID  or else  R.TY = DN_FUNCTION_ID  or else  R.TY = DN_PACKAGE_ID )
		       and then  D( SM_FIRST, R ).TY = DN_GENERIC_ID )				--| (ca3011a)
	  then
	    return;
	  end if;
	  R := D( XD_REGION, R );
	end loop;
        end;
        declare										--| lot 93 (c64005d) : parametres des sous-
	R	: TREE	:= D( XD_REGION, FIRST_DECL_ID );					--| programmes englobants (P.L dans une
	G, N	: SEQ_TYPE;									--| sous-unite de P) : leur niveau est
	SEC, ID	: TREE;									--| celui du corps de P, non relu de la
        begin										--| bibliotheque pour les ids de la souche
	while  R /= TREE_VOID  and then  R.TY in CLASS_DEF_NAME  loop
	  if  ( R.TY = DN_PROCEDURE_ID  or else  R.TY = DN_FUNCTION_ID )
	    and then  not ( D( CD_LEVEL, R ).PT = P  and then  D( CD_LEVEL, R ).TY = DN_VIRGIN )
	    and then  D( SM_SPEC, R ) /= TREE_VOID
	  then
	    G := LIST( D( AS_PARAM_S, D( SM_SPEC, R ) ) );
	    while  not IS_EMPTY( G )  loop
	      POP( G, SEC );
	      N := LIST( D( AS_SOURCE_NAME_S, SEC ) );
	      while  not IS_EMPTY( N )  loop
	        POP( N, ID );
	        if  D( CD_LEVEL, ID ).PT = P  and then  D( CD_LEVEL, ID ).TY = DN_VIRGIN  then
		DI( CD_LEVEL, ID, DI( CD_LEVEL, R ) );
	        end if;
	      end loop;
	    end loop;
	  end if;
	  R := D( XD_REGION, R );
	end loop;
        end;
        CODI.MARQUER( SUB_BODY );									--| lot 7 bis
        if  SUB_BODY.TY = DN_SUBPROGRAM_BODY  then
	CODI.CUR_LEVEL := DI( CD_LEVEL, FIRST_DECL_ID ) - 1;					-- l'INC_LEVEL du corps retablira CD_LEVEL ; -1 sur une valeur non posee (0) => CONSTRAINT_ERROR : bruyant

        elsif  SUB_BODY.TY = DN_PACKAGE_BODY  then
	declare
	  REGION : TREE := D( XD_REGION, FIRST_DECL_ID );
	begin
	  while  REGION /= TREE_VOID  and then  REGION.TY = DN_PACKAGE_ID  loop		-- packages transparents (y compris STANDARD -> TREE_VOID ensuite)
	    REGION := D( XD_REGION, REGION );
	  end loop;
	  if  REGION = TREE_VOID  then
	    CODI.CUR_LEVEL := 0;								-- chaine de packages jusqu'a la bibliotheque : cas test_subunit, inchange
	  elsif  REGION.TY = DN_PROCEDURE_ID  or  REGION.TY = DN_FUNCTION_ID
	     or  REGION.TY = DN_OPERATOR_ID  then
	    CODI.CUR_LEVEL := DI( CD_LEVEL, REGION );						-- niveau d'execution du frame du sous-programme = niveau de ses declarations
	  else
	    CODI.TROU( "CODE_COMPILATION_UNIT region de subunit package", REGION );		-- generique / task : hors corpus, refus bruyant
	  end if;
	end;

        elsif  SUB_BODY.TY = DN_TASK_BODY  then							--| tasking E4 : corps de tache separe ; le niveau
	if  FIRST_DECL_ID.TY = DN_TYPE_ID  then								--| de sa declaration est sur sa specification
	  CODI.CUR_LEVEL := DI( CD_LEVEL, CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FIRST_DECL_ID ) ) );
	else
	  CODI.CUR_LEVEL := DI( CD_LEVEL, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FIRST_DECL_ID ) ) );
	end if;

       else
	CODI.TROU( "CODE_COMPILATION_UNIT subunit non couvert", SUB_BODY );			-- refus bruyant
        end if;
        CODE_SUBUNIT_BODY( SUB_BODY );
      end;

    when others			=> CODI.TROU( "CODE_COMPILATION_UNIT", UNIT_ALL_DECL );			--| vague 4 : levait deja, enrichi du message TROU

    end case;

  end	CODE_COMPILATION_UNIT;
	---------------------



			-----------------
  procedure		CODE_WITH_CONTEXT		( CONTEXT_ELEM_S :TREE; EMIT_INCLUDES :BOOLEAN := TRUE )
  is			-----------------

    CONTEXT_ELEM_SEQ	: SEQ_TYPE	:= LIST( CONTEXT_ELEM_S );
    CONTEXT_ELEM		: TREE;

    function	NOM_ANCETRE					return STRING				--| lot 111 : unite de bibliotheque d'ou descend la sous-unite
    is
      NOM	: TREE;
    begin
      if  D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY /= DN_SUBUNIT  then
        return "";
      end if;
      NOM := D( AS_NAME, D( AS_ALL_DECL, THE_COMPILATION_UNIT ) );
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_NAME, NOM );
      end loop;
      if  not A_ATTRIBUT( LX_SYMREP, NOM )  then
        return "";
      end if;
      return PRINT_NAME( D( LX_SYMREP, NOM ) );
    end	NOM_ANCETRE;

		------------------
    procedure	INSERT_WITHED_UNIT  ( DEFN :TREE )
    is
    begin
      if  D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY = DN_SUBUNIT						--| lot 111 : une sous-unite qui nomme son ancetre par with
        and then  PRINT_NAME( D( LX_SYMREP, DEFN ) ) = NOM_ANCETRE					--| (ca1105b) : l'annexe n'inclut pas l'unite qui l'inclut
      then
        return;
      end if;
      if  EMIT_INCLUDES
        and then  ( D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY = DN_SUBUNIT					--| lot 73 : annexe d'une sous-unite
	        or else  D( SM_FIRST, D( AS_SOURCE_NAME, D( AS_ALL_DECL, THE_COMPILATION_UNIT ) ) ) /= DEFN )	--| lot 68 : corps qui withe sa
      then											--| propre specification (ca1106a)
        declare
	UNIT_NAME :constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
        begin
	PUT_LINE( "if ~ definite " & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
	PUT_LINE( "include '" & NOM_DE_FICHIER( UNIT_NAME ) & ".FINC'" );					--| lot 76 : nom de fichier reduit
	if  CODI.GENERATE_BINARY_MAP  then
	  PUT_LINE( "display 'including withed unit " & UNIT_NAME & ".FINC'" & ", 10"  );
	end if;
	PUT_LINE( "end if" );
        end;
      end if;

    end	INSERT_WITHED_UNIT;
	------------------
  begin

    while  not IS_EMPTY( CONTEXT_ELEM_SEQ )  loop
      POP( CONTEXT_ELEM_SEQ, CONTEXT_ELEM );

      if  CONTEXT_ELEM.TY = DN_WITH  then
        declare
	NAME_S		:constant TREE	:= D( AS_NAME_S, CONTEXT_ELEM );
	NAME_SEQ		: SEQ_TYPE	:= LIST( NAME_S );
	NAME		: TREE;
        begin
	while  not IS_EMPTY( NAME_SEQ )  loop
	  POP( NAME_SEQ, NAME );

	  declare
	    DEFN  : TREE	:= D( SM_DEFN, NAME );
	  begin
	    if  DEFN.TY = DN_PACKAGE_ID  then
	      INSERT_WITHED_UNIT( DEFN );
	      DB( CD_COMPILED, DEFN, TRUE );

	    elsif  DEFN.TY = DN_GENERIC_ID  then
	      INSERT_WITHED_UNIT( DEFN );

	    elsif  DEFN.TY = DN_PROCEDURE_ID  or  DEFN.TY = DN_FUNCTION_ID  then
	      INSERT_WITHED_UNIT( DEFN );

	      if  not DB( CD_COMPILED, DEFN )  then
	        DI( CD_LEVEL,      DEFN,  1 );
	        DI( CD_PARAM_SIZE, DEFN,  0 );
	        DB( CD_COMPILED,   DEFN,  TRUE );
	      end if;
	    end if;
	  end;

	end loop;
        end;
      end if;
    end loop;

  end	CODE_WITH_CONTEXT;
	-----------------


			---------------------------
  procedure		INCLURE_ANNEXES_DES_SOUCHES	( UNIT_BODY :TREE )
  is			---------------------------
		--| Lot 73 (LRM 10.2) : pour chaque souche ( is separate ) de la partie declarative
		--| de l'unite, inclure l'annexe <unite>-<souche>.WFINC ecrite a la compilation de
		--| la sous-unite : ses with sont inclus au niveau bibliotheque, AVANT
		--| l'elaboration de l'unite (un corps de paquetage separe s'elabore avec elle).
    BODY_PART	: TREE;
    ITEM_SEQ	: SEQ_TYPE;
    ITEM		: TREE;
    UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
    PREFIXE		:constant STRING	:= UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 );
  begin
    if  UNIT_BODY.TY /= DN_SUBPROGRAM_BODY  and then  UNIT_BODY.TY /= DN_PACKAGE_BODY  then
      return;
    end if;
    BODY_PART := D( AS_BODY, UNIT_BODY );
    if  BODY_PART.TY /= DN_BLOCK_BODY  then
      return;
    end if;
    ITEM_SEQ := LIST( D( AS_ITEM_S, BODY_PART ) );
    while  not IS_EMPTY( ITEM_SEQ )  loop
      POP( ITEM_SEQ, ITEM );
      if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
        and then  D( AS_BODY, ITEM ).TY = DN_STUB
      then
        declare
	NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) );
        begin
	if  ITEM.TY = DN_SUBPROGRAM_BODY  then
	  PUT_LINE( "include '" & NOM_DE_FICHIER( PREFIXE & '-' & LETTERED_SUBNAME( NOM ) ) & ".WFINC'" );	--| lot 76
	else
	  PUT_LINE( "include '" & NOM_DE_FICHIER( PREFIXE & '-' & NOM ) & ".WFINC'" );
	end if;
        end;
      end if;
    end loop;
  end	INCLURE_ANNEXES_DES_SOUCHES;
	---------------------------


			------------------------
  procedure		CODE_TRANS_WITH_INCLUDES	( COMPILATION_UNIT :TREE )
  is			------------------------
		-- Le FINC d'un CORPS re-elabore son spec inline (elab_spec:) mais
		-- son texte ne porte pas les with du spec : les includes
		-- correspondants manquaient (constate sur text_io : IO_EXCEPTIONS
		-- absent, symboles __exc indefinis a l'assemblage).  XD_WITH_LIST
		-- est la fermeture transitive (dump du 7/7) : une garde d'include
		-- par unite package/generique, en sautant :
		--   . _STANDRD -- inclus par le wrapper ;
		--   . le spec de l'unite compilee -- son FINC n'existe pas quand on
		--     compile le corps, et son contenu est re-elabore inline.
		--     Identification par NOEUD (TW_COMP_UNIT = XD_PARENT), doublee
		--     d'un test de nom (cas spec-seule : XD_PARENT est vierge).
		-- Pas d'effet de bord CD_* ici : c'est le role de la passe
		-- textuelle CODE_WITH_CONTEXT, inchangee.
    TW_SEQ	: SEQ_TYPE	:= LIST( COMPILATION_UNIT );
    TW		: TREE;
    OWN_SPEC	:constant TREE	:= D( XD_PARENT, COMPILATION_UNIT );
    OWN_NAME	:constant STRING
		:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, D( AS_ALL_DECL, COMPILATION_UNIT ) ) ) );

  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );

      if  D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) ).TY /= DN_SUBUNIT  then				--| lot 77 : sous-unite corps d'un generique,
      declare										--| chargee pour etre copiee : rien a inclure
        TW_UNIT		: TREE	:= D( TW_COMP_UNIT, TW );
        DEFN		: TREE	:= D( AS_SOURCE_NAME, D( AS_ALL_DECL, TW_UNIT ) );
        UNIT_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
      begin
        if  ( DEFN.TY = DN_PACKAGE_ID  or  DEFN.TY = DN_GENERIC_ID
	or  DEFN.TY = DN_PROCEDURE_ID  or  DEFN.TY = DN_FUNCTION_ID)
	  and then  UNIT_NAME /= "_STANDRD"  and then  UNIT_NAME /= "STANDARD"
	  and then  UNIT_NAME /= OWN_NAME
	  and then  TW_UNIT /= OWN_SPEC
        then
	  PUT_LINE( "if ~ definite " & UNIT_NAME );
	  PUT_LINE( "include '" & NOM_DE_FICHIER( UNIT_NAME ) & ".FINC'" );				--| lot 76 : nom de fichier reduit
	  if  CODI.GENERATE_BINARY_MAP  then
	    PUT_LINE( "display 'including trans withed unit " & UNIT_NAME & ".FINC'" & ", 10" );
	  end if;
	  PUT_LINE( "end if" );
        end if;
      end;
      end if;
    end loop;

  end	CODE_TRANS_WITH_INCLUDES;
	------------------------


			-----------------------
  procedure		DEFINIR_UNITE_SANS_CODE	( GENERIC_ID :TREE )
  is			-----------------------
		--| Lot 68 : le corps d'une unite generique de bibliotheque n'est plus code (ses
		--| instances copient le .BDY) ; son .FINC definit tout de meme le nom de l'unite,
		--| que la garde "if ~ definite <unite>" des inclusions attend (le corps qui withe
		--| sa propre specification, ca1106a, s'inclurait sinon lui-meme).
		--| Lot 69 : seulement pour une unite de bibliotheque, pas pour un generique d'un paquetage.
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
    if  EST_STANDARD_PREDEFINI( D( XD_REGION, GENERIC_ID ) )  then					--| lot 86
      PUT_LINE( NOM & " = '" & NOM & "'" );
    end if;

  end	DEFINIR_UNITE_SANS_CODE;
	-----------------------


			--------------------
  procedure		CODE_SUBPROGRAM_BODY	( SUBPROGRAM_BODY :TREE )
  is			--------------------

    LBL			: LABEL_TYPE;
    SOURCE_NAME		: TREE		:= D( AS_SOURCE_NAME, SUBPROGRAM_BODY );
    SUB_NAME		:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
    DECL_ID		: TREE		:= D( SM_FIRST, SOURCE_NAME );
    SAVE_ENCLOSING		: TREE		:= ENCLOSING_BODY;
    SAVE_NO_SUB_PARAM	: BOOLEAN		:= CODI.NO_SUBP_PARAMS;
    SUB_BODY		: TREE		:= D( AS_BODY, SUBPROGRAM_BODY );

    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;

  begin
    if  DECL_ID.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( DECL_ID );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
      DEFINIR_UNITE_SANS_CODE( DECL_ID );								--| lot 70 : un corps generique n'est jamais
      return;											--| code, seules ses instances (copies)
    end if;

    if  DECL_ID /= SOURCE_NAME  and then  ENCLOSING_BODY /= TREE_VOID					--| hors corps propre d'une sous-unite
      and then  DRAPEAU_ELABORATION( DECL_ID )'LENGTH > 0						--| (la souche a pose le drapeau)
    then												--| lot 85 (LRM 3.9) : le corps est elabore
      declare											--| ici : drapeau de la declaration a 1
        NIV	:constant INTEGER	:= INTEGER( CODI.CUR_LEVEL );				--| niveau de la region : celui de la
											--| declaration (meme region ou corps de
											--| paquetage au meme niveau)
      begin
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT( tab & "SD" & tab & IMAGE( NIV ) & ", " );
        if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, DECL_ID ).TY = DN_PACKAGE_ID  then
	REGIONS_PATH( DECL_ID );
        end if;
        PUT_LINE( DRAPEAU_ELABORATION( DECL_ID ) );
      end;
    end if;

    INC_LEVEL;
    CODI.GOTO_BODY_BASE := CODI.GOTO_LBL_TOP;								-- ouvrir le perimetre goto de CE corps
    CODI.GOTO_PEND_BASE := CODI.GOTO_PEND_TOP;
    if  DECL_ID = SOURCE_NAME  then									-- PREMIERE DEFINITION PAS DE SPEC DEJA ETIQUETEE
      LBL := NEW_LABEL;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );

    else
      LBL := LABEL_TYPE( DI( CD_LABEL, DECL_ID ) );
      DI( CD_LEVEL, SOURCE_NAME, DI( CD_LEVEL, DECL_ID ) );
      DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );

    end if;

    if  ENCLOSING_BODY /= TREE_VOID  then
      NEW_LINE;
      PUT_LINE( "if defined " & SUB_NAME & '_' & LABEL_STR( LBL ) & '_' );
    end if;

    if  SUB_BODY.TY = DN_STUB  then
      declare
        UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
        FULL_NAME		:constant STRING	:= NOM_DE_FICHIER( UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 )
						& '-' & SUB_NAME ) & ".FINC";					--| lot 76
      begin
        PUT_LINE( "include '" & FULL_NAME & ''' );
        if  CODI.GENERATE_BINARY_MAP  then
	PUT_LINE( "display 'including sub body " & FULL_NAME & ''' & ", 10" );
        end if;
      end;

    else
      if  ENCLOSING_BODY = TREE_VOID  then								-- unite de bibliotheque : garde n 97
        PUT_LINE( SUB_NAME & " = '" & SUB_NAME & "'" );
      end if;

      PUT( "PRO" & tab & SUB_NAME & '_' & LABEL_STR( LBL ) );

      if  CODI.DEBUG  then PUT( tab50 & ";---------- PRO " & SUB_NAME ); end if;
      NEW_LINE;
      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
      end if;


      DECLARATIONS.CODE_HEADER( D( SM_SPEC, SOURCE_NAME ) );

      if  CODI.CHECKS_ENABLED
        and then  DECL_ID /= SOURCE_NAME  and then  SAVE_ENCLOSING /= TREE_VOID			--| lot 85 : test d'entree, meme regle
        and then  DRAPEAU_ELABORATION( DECL_ID )'LENGTH > 0						--| que la pose du drapeau
      then
        DECL_A_VERIFIER := DECL_ID;
      end if;
      ENCLOSING_BODY := SUBPROGRAM_BODY;

      CODE_BLOCK_BODY( SUB_BODY );

      PUT_LINE( "ret_lbl:" );
      PUT_LINE( tab & CODI.EXIT_UNLINK_MNEMONIC( D( AS_HEADER, SUBPROGRAM_BODY ) )		-- chantier co-pile (n 163) : UNLINKR rend la
		& LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );					-- co-pile, sauf resultat TABLEAU (n 147)

      PUT( tab & "RTD" );
      if  CODI.NO_SUBP_PARAMS = FALSE  then  PUT( tab & "prm_siz" );
--        if  SOURCE_NAME.TY = DN_FUNCTION_ID  then
        if  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then
	PUT( INTEGER'IMAGE( - STACK_ELEMENT_SIZE ) );							-- POUR UNE FONCTION NE PAS LIBERER LE RESULTAT
        end if;
      end if;
      CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
      NEW_LINE;
      PUT_LINE( "excep:" );

      PUT( "endPRO" );
      if  CODI.DEBUG  then PUT( tab50 & ";---------- end PRO " & SUB_NAME); end if;
      NEW_LINE;
    end if;

    DEC_LEVEL;
    ENCLOSING_BODY := SAVE_ENCLOSING;
    if  ENCLOSING_BODY /= TREE_VOID  then
      PUT_LINE( "end if" );
    end if;

    CODI.GOTO_CHECK_BODY_END;										-- ceinture : raccord jamais resolu
    CODI.GOTO_LBL_TOP    := SAVE_GOTO_TOP;								-- refermer le perimetre goto de ce corps
    CODI.GOTO_BODY_BASE  := SAVE_GOTO_BASE;
    CODI.GOTO_PEND_TOP   := SAVE_GOTO_PEND_TOP;
    CODI.GOTO_PEND_BASE  := SAVE_GOTO_PEND_BASE;

  end	CODE_SUBPROGRAM_BODY;
	--------------------



			-----------------
  procedure		CODE_PACKAGE_BODY		( PACKAGE_BODY :TREE )
  is			-----------------

    PACK_ID	: TREE		:= D( AS_SOURCE_NAME, PACKAGE_BODY );
    PACK_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    PACK_DEF	: TREE		:= D( SM_FIRST, PACK_ID );
    PACK_BODY	: TREE		:= D( AS_BODY, PACKAGE_BODY );
    CAS_NORMAL	: BOOLEAN		:= not EST_STANDARD_PREDEFINI( PACK_ID );			--| lot 86
  begin
    if  PACK_DEF.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( PACK_DEF );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
      DEFINIR_UNITE_SANS_CODE( PACK_DEF );								--| lot 70 : un corps generique n'est jamais
      return;											--| code, seules ses instances (copies)
    end if;

    if  PACK_BODY.TY = DN_STUB  then
      declare
	UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
	FULL_UNIT_NAME	:constant STRING	:= NOM_DE_FICHIER( UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 )
						& '-' & PACK_NAME ) & ".FINC";					--| lot 76
      begin
	PUT_LINE( "include '" & FULL_UNIT_NAME & ''' );
	if  CODI.GENERATE_BINARY_MAP  then
	  PUT_LINE( "display 'including sub unit " & FULL_UNIT_NAME & ''' & ", 10" );
	end if;
      end;

    else
      if  CAS_NORMAL  then
	if  not ( CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0 )  then					--| lot 111 : le nom est defini par le .FINC de la specification
	  PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
	end if;
	PUT( "namespace " & PACK_NAME );
	CODI.OUVRIR_PAQUETAGE;									--| lot 94
	if  CODI.DEBUG  then PUT( tab50 & ";---------- PACKAGE (BDY)" ); end if;
	NEW_LINE;
      end if;

--  Si la spec du package a déjà été émise par CODE_PACKAGE_DECL
--  dans la même unité / le même bloc, ne pas la réémettre dans le body.
--  Le body ne doit coder ici que ses déclarations propres.
      if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  EST_STANDARD_PREDEFINI( D( XD_REGION, PACK_ID ) ) )					-- Package librairie (lot 86)
      then
	if  CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0  then						--| lot 111 : la specification est recodee (etiquettes, CD_*),
	  CODI.COUPER_SORTIE;										--| pas reecrite : elle est dans <unite>.FINC
	end if;
	if  IDL.PROFIL_32  and then  PACK_NAME = "_STANDRD"  then						--| lot 8 : marque lue par CODE
	  PUT_LINE( "PROFIL_P32 = 'PROFIL_P32'" );
	end if;
	PUT( "elab_spec:" );
	if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
	NEW_LINE;

	DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );
	if  CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0  then
	  CODI.RETABLIR_SORTIE;
	end if;
	DB( CD_COMPILED, PACK_ID, TRUE );
      end if;
      ENCLOSING_BODY := PACKAGE_BODY;
      CODE_BLOCK_BODY( PACK_BODY, IS_PACK_BODY=> TRUE );

      if  CAS_NORMAL  then
	PUT( "end namespace " );
	CODI.FERMER_PAQUETAGE;
	if  CODI.DEBUG
	then  PUT_LINE( tab50 & ";---------- end package BDY " & PACK_NAME );
	end if;
      end if;
      NEW_LINE;
    end if;

  end	CODE_PACKAGE_BODY;
	-----------------



			--===============--
  procedure		  CODE_BLOCK_BODY	( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN := FALSE )
  is			--===============--


			-----------
  procedure		CODE_ITEM_S		( ITEM_S :TREE )
  is
    ITEM_SEQ	: SEQ_TYPE	:= LIST ( ITEM_S );
    ITEM		: TREE;
  begin
    ELABORATION_SANS_TEST( ITEM_S );									--| lot 87
    while  not IS_EMPTY( ITEM_SEQ )  loop
      POP( ITEM_SEQ, ITEM );
      if  ITEM.TY in CLASS_SUBUNIT_BODY  then								--| lot 7 (une declaration se marque dans CODE_DECL)
        CODI.MARQUER( ITEM );
      end if;

      if  ITEM.TY in CLASS_DECL
      then  DECLARATIONS.CODE_DECL( ITEM );

      elsif  ITEM.TY in CLASS_SUBUNIT_BODY
      then  CODE_SUBUNIT_BODY( ITEM );

      else
        CODI.TROU( "CODE_ITEM_S", ITEM );							--| vague 4 : dispatch muet (fossile n 115)
      end if;

    end loop;

  end	CODE_ITEM_S;
	-----------

		---------------------
    function	CORPS_EN_CODE_MACHINE	return BOOLEAN					--| lot 84 : instructions-code (LRM 13.8),
    is		---------------------							--| ASM_OP_n'( ... ) : le corps ne contient
      STM_S	: SEQ_TYPE	:= LIST( D( AS_STM_S, BLOCK_BODY ) );				--| que cela
      STM	: TREE;
    begin
      if  IS_EMPTY( STM_S )  then
        return  FALSE;
      end if;
      POP( STM_S, STM );
      return  STM.TY = DN_CODE;
    end	CORPS_EN_CODE_MACHINE;
	---------------------

		-------------------
    procedure	LEVER_PROGRAM_ERROR
    is		-------------------
    begin
      PUT_LINE( tab & "BRA" & tab & "STANDARD.pe_raise_" );						--| lot 85 : trampoline unique
    end	LEVER_PROGRAM_ERROR;
	-------------------

  begin
    DI( CD_LEVEL, BLOCK_BODY, INTEGER( CODI.CUR_LEVEL ) );

    if  CODI.CUR_LEVEL /= 0  and then  not IS_PACK_BODY
    then  PUT( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    end if;

    if  CODI.DEBUG  then PUT( tab50 & ";    BODY ELAB" ); end if;
    NEW_LINE;

    if  DECL_A_VERIFIER /= TREE_VOID  then								--| lot 85 (LRM 3.9) : appel avant l'elaboration
      declare											--| du corps : PROGRAM_ERROR, levee a l'entree,
        DECL	:constant TREE	:= DECL_A_VERIFIER;						--| avant tout handler du corps
        NIV	:constant INTEGER	:= INTEGER( CODI.CUR_LEVEL ) - 1;			--| region englobante du corps (CD_LEVEL
											--| d'une copie d'instance peut etre celui
											--| du generique de bibliotheque)
      begin
        PUT( tab & "LD" & tab & IMAGE( NIV ) & ", " );
        if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, DECL ).TY = DN_PACKAGE_ID  then
	REGIONS_PATH( DECL );
        end if;
        PUT_LINE( DRAPEAU_ELABORATION( DECL ) );
        PUT_LINE( tab & "BF" & tab & "STANDARD.pe_raise_" );
      end;
      DECL_A_VERIFIER := TREE_VOID;
    end if;

    TACHES.OUVRIR_REGION( BLOCK_BODY, IS_PACK_BODY );							--| tasking E2 : maitre (LRM 9.4)

    declare
      SAVE_ENCLOSING	: TREE	:= ENCLOSING_BODY;
    begin
      CODE_ITEM_S( D( AS_ITEM_S, BLOCK_BODY ) );
      ENCLOSING_BODY := SAVE_ENCLOSING;
    end;

    if  ENCLOSING_BODY.TY = DN_SUBPROGRAM_BODY  then

      if  CODI.DEBUG  then PUT( tab50 & ";    end elab" ); end if;
      NEW_LINE;

    end if;

    PUT( "begin:" );
    if  CODI.DEBUG  then
      PUT( tab50 & ";---------- " );
      if  ENCLOSING_BODY.TY = DN_SUBPROGRAM_BODY  then PUT( "BDY INSTRUCTIONS" );
      elsif  ENCLOSING_BODY.TY = DN_PACKAGE_BODY  then PUT( "package BDY INSTRUCTIONS" );
      end if;
    end if;
    NEW_LINE;

    declare
      EST_CORPS_DE_FONCTION	:constant BOOLEAN	:= ENCLOSING_BODY.TY = DN_SUBPROGRAM_BODY		--| lot 84 : le corps propre d'une fonction
				  and then  D( AS_BODY, ENCLOSING_BODY ) = BLOCK_BODY
				  and then  ( D( AS_SOURCE_NAME, ENCLOSING_BODY ).TY = DN_FUNCTION_ID
					    or else  D( AS_SOURCE_NAME, ENCLOSING_BODY ).TY = DN_OPERATOR_ID )
				  and then  not CORPS_EN_CODE_MACHINE;						--| LRM 13.8 : le resultat est pose par le code

      HAS_HANDLERS		:constant BOOLEAN	:= not IS_EMPTY( LIST( D( AS_ALTERNATIVE_S, BLOCK_BODY ) ) );
      LVL_STR		:constant STRING	:= INTEGER'IMAGE( CODI.CUR_LEVEL );
      DSP_NUM		:constant LABEL_TYPE	:= NEW_LABEL;					-- la surcharge NUMERIQUE
      DSP_LBL		:constant STRING	:= LABEL_STR( DSP_NUM );
      POST_LBL		:constant STRING	:= NEW_LABEL;
      CTX_NAME		:constant STRING	:= "exc_ctx_" & LABEL_STR( DSP_NUM );
      CTX_ENGLOBANT		:constant BOOLEAN	:= CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL );	--| lot 65 : un corps de paquetage partage le niveau

    begin
      if  HAS_HANDLERS  then
        begin											--| lot 65 : corps de paquetage (instance comprise) :
			-- PILIER 11 : frame porteur -> contexte de reprise (push a begin:, apres		--| meme contexte de reprise, dans le cadre englobant
			-- l'elaboration : LRM 11.4.2 gratuit).  Publication d'EXC_TOP en DERNIER.		--| ou il s'elabore (LRM 11.4.1)
	PUT_LINE( "VAR" & tab & CTX_NAME & ", " & CODI.T_ADR & "," & INTEGER'IMAGE( 8 + CODI.CUR_LEVEL ) );			-- 7 en-tete + (lvl+1) display
	PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME );						-- PREV_CTX
	PUT_LINE( tab & "LCA" & tab & DSP_LBL );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME & " + STANDARD._EXCEPTION_CONTEXT.DISPATCH" );	-- offset symbolique : suit le record Ada
	PUT_LINE( tab & "EXC_MACH " & LVL_STR & ',' & tab & CTX_NAME );					-- RBP RSP R13 R14 NXT_LVL FP(0..lvl)
	PUT_LINE( tab & "LVA " & LVL_STR & ',' & tab & CTX_NAME );
	PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := TRUE;							-- pour les pops de CODE_RETURN / CODE_EXIT
        end;
      end if;

      TACHES.ACTIVER_REGION( BLOCK_BODY );								--| tasking E2 : activation (LRM 9.3). Lot E5 : apres
												--| le BEGIN, sous les traite-exceptions du bloc, qui
												--| recoivent TASKING_ERROR (LRM 9.3(3))
      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, BLOCK_BODY ) );
      if  EST_CORPS_DE_FONCTION  then								--| lot 84 (LRM 6.5) : fin du corps d'une
        LEVER_PROGRAM_ERROR;									--| fonction atteinte sans RETURN
      end if;

      if  HAS_HANDLERS  then
        CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := IS_PACK_BODY  and then  CTX_ENGLOBANT;							-- AVANT les handlers : leur contexte est
												-- deja depile a l'entree du dispatch
        CODI.EXC_POP;										-- sortie normale du corps protege
        PUT_LINE( tab & "BRA" & tab & POST_LBL );								-- sauter la section dispatch+handlers

        PUT_LINE( DSP_LBL & ':' );									-- LRM 11.3 : memoriser l'exception qui a cause le transfert, par ACTIVATION -- dans PREV_CTX (+0), mort depuis le pop.
        PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME );

        declare
	OLD_LVL	:constant INTEGER		:= CODI.HANDLER_LVL;
	OLD_SUF	:constant LABEL_TYPE	:= CODI.HANDLER_CTX_SUF;
        begin
	CODI.HANDLER_LVL := CODI.CUR_LEVEL;
	CODI.HANDLER_CTX_SUF := DSP_NUM;
	CODE_EXCEPTIONS_ALTERNATIVE_S( D( AS_ALTERNATIVE_S, BLOCK_BODY ) );
	CODI.HANDLER_LVL := OLD_LVL;
	CODI.HANDLER_CTX_SUF := OLD_SUF;
        end;
        PUT_LINE( POST_LBL & ':' );									-- chute des handlers et du flux normal :
												-- epilogue de l'appelant (ret_lbl / UNLINK)
        if  EST_CORPS_DE_FONCTION  then								--| lot 84 : fonction, seuls les handlers
	LEVER_PROGRAM_ERROR;									--| chutent ici (le flux normal leve
        end if;											--| ci-dessus) : propagee a l'appelant
      end if;
    end;

    TACHES.FERMER_REGION;										--| tasking E2 : sortie du maitre

  end	CODE_BLOCK_BODY;
	---------------



			-----------------
  procedure		CODE_SUBUNIT_BODY		( SUBUNIT_BODY :TREE )
  is			-----------------
  begin

    if  SUBUNIT_BODY.TY = DN_SUBPROGRAM_BODY
    then  CODE_SUBPROGRAM_BODY( SUBUNIT_BODY );

    elsif  SUBUNIT_BODY.TY = DN_PACKAGE_BODY
    then  CODE_PACKAGE_BODY( SUBUNIT_BODY );

    elsif  SUBUNIT_BODY.TY = DN_TASK_BODY
    then  CODE_TASK_BODY( SUBUNIT_BODY );

    end if;

  end	CODE_SUBUNIT_BODY;
	-----------------



			--------------
  procedure		CODE_TASK_BODY ( TASK_BODY :TREE )
  is
  begin
    TACHES.CODE_TASK_BODY( TASK_BODY );									--| tasking E2

  end	CODE_TASK_BODY;
	--------------



		----------------------------------------------------
		--	E X C E P T I O N S	  H A N D L E R S	--


			-----------------------------
  procedure		CODE_EXCEPTIONS_ALTERNATIVE_S		( ALTERNATIVE_S :TREE )
  is			-----------------------------
		-- PILIER 11 : dispatch des handlers.  On arrive sur le label pose par
		-- CODE_BLOCK_BODY avec le contexte DEJA depile par exc_raise_ et l'etat
		-- machine restaure a l'etat begin: du frame porteur ;
		-- EXCEPTIONS_CURRENT porte l'identite (@doublet STR).
		-- Chute en fond de section sans appariement : re-raise (LRM 11.4.1).

    ALTERNATIVE_SEQ		: SEQ_TYPE		:= LIST ( ALTERNATIVE_S );
    ALTERNATIVE_ELEM	: TREE;
    END_LBL		:constant STRING		:= NEW_LABEL;
    SEEN_OTHERS		: BOOLEAN			:= FALSE;

		----------------
    procedure	CODE_ALTERNATIVE	( ALTERNATIVE :TREE )
    is		----------------
      HANDLER_LBL		:constant STRING		:= NEW_LABEL;
      SKIP_LBL		:constant STRING		:= NEW_LABEL;
      CHOICE_SEQ		: SEQ_TYPE		:= LIST( D( AS_CHOICE_S, ALTERNATIVE ) );
      CHOICE		: TREE;
      IS_OTHERS		: BOOLEAN			:= FALSE;

    begin
      CODI.MARQUER( ALTERNATIVE );									--| lot 7
      while  not IS_EMPTY( CHOICE_SEQ )  loop
        POP( CHOICE_SEQ, CHOICE );

        if  CHOICE.TY = DN_CHOICE_EXP  then
	declare
	  EXCEPTION_ID	: TREE	:= CODI.EXCEPTION_ID_OF( D( AS_EXP, CHOICE ) );				-- resout selected + renames (LRM 8.5);
	begin											-- when X =>  (choix multiple : une paire par choix)
	  PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
	  PUT( tab & "LCA" & tab );
	  CODI.REGIONS_PATH( EXCEPTION_ID );
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, EXCEPTION_ID ) ) & "__exc.data_ptr" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & HANDLER_LBL );
	end;

        elsif  CHOICE.TY = DN_CHOICE_OTHERS  then
	IS_OTHERS := TRUE;  SEEN_OTHERS := TRUE;							-- sem : others seul dans son choix, et dernier

        elsif  CHOICE.TY = DN_CHOICE_RANGE  then
	PUT_LINE( "CODE_ALTERNATIVE ANOMALIE : CHOICE_RANGE in EXCEPTIONS" );					--| DEFAUT DOCUMENTE (vague 5) : ceinture
												--| d'impossible (sem : choix = noms ou others)
        end if;
      end loop;

      if  not IS_OTHERS  then
        PUT_LINE( tab & "BRA" & tab & SKIP_LBL );								-- aucun choix apparie : alternative suivante
        PUT_LINE( HANDLER_LBL & ':' );
      end if;
      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, ALTERNATIVE ) );
      PUT_LINE( tab & "BRA" & tab & END_LBL );								-- fin de handler : reprendre apres le corps protege
      if  not IS_OTHERS  then
        PUT_LINE( SKIP_LBL & ':' );
      end if;
    end	CODE_ALTERNATIVE;
	----------------

  begin
    while  not IS_EMPTY( ALTERNATIVE_SEQ )  loop
      POP( ALTERNATIVE_SEQ, ALTERNATIVE_ELEM );

      if  ALTERNATIVE_ELEM.TY = DN_ALTERNATIVE  then
        CODE_ALTERNATIVE( ALTERNATIVE_ELEM );

      elsif  ALTERNATIVE_ELEM.TY = DN_ALTERNATIVE_PRAGMA  then
        PUT_LINE( "CODE_EXCEPTIONS_ALTERNATIVE_S ANOMALIE : DN_ALTERNATIVE_PRAGMA in EXCEPTIONS" );			--| DEFAUT DOCUMENTE (vague 5) : ceinture bruyante
      end if;
    end loop;

    if  not SEEN_OTHERS  then
      CODI.MARQUER_RELANCE;										--| lot 7
      PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );						-- non-appariement : propager (contexte deja depile)
    end if;
    PUT_LINE( END_LBL & ':' );

  end	CODE_EXCEPTIONS_ALTERNATIVE_S;
	-----------------------------


	----------
end	STRUCTURES;
	----------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
