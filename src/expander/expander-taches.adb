------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER )
				------
	package body		TACHES
				------
  is

		--| Tasking, lot E2. Expansion des taches Ada 83 (LRM 9) en appels du paquetage TASKING.
		--|
		--| Un objet tache est une TASKING.TACHE : un mot, represente comme un acces (CODI.EST_ACCES).
		--|
		--| Type tache ou tache simple N, declare au niveau L :
		--|   N__patron		un TASKING.PATRON_DE_TACHE dans le cadre de la declaration ; son champ CORPS
		--|			est rempli a l'elaboration du CORPS de tache (nul avant : LRM 3.9)
		--|   PRO _N (ou N)	le corps, comme une procedure sans parametre de niveau L+1 ; son nom est celui
		--|			que REGIONS_PATH donne a la region des declarations du corps
		--|   PRO _N__tache	l'enveloppe, de niveau L+1 elle aussi : appelle le corps sous un contexte de
		--|			reprise (EXCEPTION_NON_TRAITEE), puis ACHEVER ; c'est elle le point d'entree
		--|
		--| Appel d'entree : les parametres sont empiles comme pour une procedure, sous la valeur de la
		--| tache ; un cadre vide (LINK) donne l'adresse du sommet de cette zone, passee a TASKING.APPELER.
		--|
		--| Accept : les cellules de parametres de l'appelant sont recopiees sur la pile du serveur, sous un
		--| cadre de niveau L+1 dont les PRM sont ceux de l'entree : tout le code d'acces aux parametres
		--| formels sert tel quel.

  package CODI	renames EXPANDER.UTILS;
  use CODI;

  PATRON		:constant STRING	:= "STANDARD.TASKING._PATRON_DE_TACHE.";				--| le type TASKING.PATRON_DE_TACHE
  LISTE		:constant STRING	:= "STANDARD.TASKING._LISTE_D_ACTIVATION.";			--| le type TASKING.LISTE_D_ACTIVATION
  PRIORITE_PAR_DEFAUT	:constant		:= 5;								--| celle du programme principal

			-- LES REGIONS DECLARATIVES

  type REGION		is record
			  CLE	: TREE;								--| le DN_BLOCK_BODY
			  NIVEAU	: LEVEL_NUM;
			  PAQUET	: BOOLEAN;							--| corps de paquetage : lot E4
			  LISTE	: LABEL_TYPE;							--| liste d'activation ; 0 : pas encore creee
			  CTX	: LABEL_TYPE;							--| contexte de reprise du maitre ; 0 : pas un maitre
			end record;

  MAX_REGIONS	:constant		:= 64;
  REGIONS		: array( 1 .. MAX_REGIONS ) of REGION;
  NB_REGIONS	: NATURAL		:= 0;

  CORPS_EN_COURS	: TREE		:= TREE_VOID;							--| DN_BLOCK_BODY du corps de tache en expansion

			-- LES ACCEPT

  NB_ACCEPTS	: NATURAL		:= 0;								--| profondeur des accept en expansion
  NIVEAU_ACCEPT	: array( 1 .. 32 ) of LEVEL_NUM;						--| niveau du cadre de l'accept
  FIN_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| ou saute un RETURN


			--------
  function		NOM_TACHE		( ID :TREE )				return STRING
  is			---------
  begin
    return  LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, ID ) ) );
  end	NOM_TACHE;
	---------


			----------
  function		NOM_REGION	( ID :TREE )				return STRING		--| namespace du corps : comme REGIONS_PATH
  is			----------
  begin
    if  ID.TY = DN_TYPE_ID  then
      return  '_' & NOM_TACHE( ID );
    end if;
    return  NOM_TACHE( ID );

  end	NOM_REGION;
	----------


			----------
  function		SPEC_DE		( ID :TREE )				return TREE		--| le DN_TASK_SPEC d'un type tache ou
  is			-------										--| d'une tache simple
  begin
    if  ID.TY = DN_TYPE_ID  then
      return  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, ID ) );
    end if;
    return  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );

  end	SPEC_DE;
	-------


			------------
  procedure		EMPILER_CTX	( CTX, DISPATCH :STRING )						--| pose un contexte de reprise dans le
  is			-----------								--| cadre courant (PILIER 11)
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( "VAR" & tab & CTX & ", q," & INTEGER'IMAGE( 8 + CODI.CUR_LEVEL ) );
    PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CTX );
    PUT_LINE( tab & "LCA" & tab & DISPATCH );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CTX & " + STANDARD._EXCEPTION_CONTEXT.DISPATCH" );
    PUT_LINE( tab & "EXC_MACH" & tab & LVL_STR & ", " & CTX );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & CTX );
    PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );

  end	EMPILER_CTX;
	-----------


			---------------
  procedure		GARDER_EXCEPTION	( CTX :STRING )							--| entree d'un dispatch : l'identite de
  is			---------------								--| l'exception, dans la cellule PREV_CTX
  begin												--| (morte depuis le depilement)
    PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & CTX );

  end	GARDER_EXCEPTION;
	---------------


			---------
  procedure		RELANCER		( CTX :STRING )							--| RAISE de l'exception gardee
  is			--------
  begin
    PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & CTX );
    PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
    PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );

  end	RELANCER;
	--------


			----------------
  function		NUMERO_D_ENTREE	( ENTRY_ID :TREE )				return NATURAL		--| rang de l'entree dans sa specification
  is			---------------
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, SPEC_DE( D( XD_REGION, ENTRY_ID ) ) ) );
    DECL		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_HEADER, DECL ).TY = DN_ENTRY  then
        if  D( AS_DISCRETE_RANGE, D( AS_HEADER, DECL ) ) /= TREE_VOID  then
	CODI.TROU( "famille d'entrees (tasking : lot E3)", DECL );
        end if;
        N := N + 1;
        if  D( AS_SOURCE_NAME, DECL ) = ENTRY_ID  then
	return  N;
        end if;
      end if;
    end loop;
    CODI.TROU( "NUMERO_D_ENTREE : entree introuvable", ENTRY_ID );
    return  0;

  end	NUMERO_D_ENTREE;
	---------------


			----------------
  function		NOMBRE_D_ENTREES	( TASK_SPEC :TREE )				return NATURAL
  is			----------------
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, TASK_SPEC ) );
    DECL		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_HEADER, DECL ).TY = DN_ENTRY  then
        if  D( AS_DISCRETE_RANGE, D( AS_HEADER, DECL ) ) /= TREE_VOID  then
	CODI.TROU( "famille d'entrees (tasking : lot E3)", DECL );
        end if;
        N := N + 1;
      end if;
    end loop;
    return  N;

  end	NOMBRE_D_ENTREES;
	----------------


			----------------
  function		NOMBRE_DE_FORMELS	( ENTRY_ID :TREE )				return NATURAL		--| une cellule de pile par formel
  is			-----------------
    GRP_S		: SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, ENTRY_ID ) ) );
    GRP		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( GRP_S )  loop
      POP( GRP_S, GRP );
      ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, ID );
        N := N + 1;
      end loop;
    end loop;
    return  N;

  end	NOMBRE_DE_FORMELS;
	-----------------



			-- 1. DECLARATIONS


			-------------------
  function		CONTIENT_DES_TACHES	( T :TREE )				return BOOLEAN
  is			-------------------
    TS		: TREE	:= CODI.FULL_TYPE_VIEW( T );

    function	LISTE_A_TACHES	( CL :TREE )				return BOOLEAN
    is
      L_S		: SEQ_TYPE;
      L_D		: TREE;
      I_S		: SEQ_TYPE;
      I		: TREE;
      VP		: TREE;
      V_S		: SEQ_TYPE;
      V_E		: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return  FALSE;
      end if;
      L_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( L_S )  loop
        POP( L_S, L_D );
        if  L_D.TY /= DN_NULL_COMP_DECL  then
	I_S := LIST( D( AS_SOURCE_NAME_S, L_D ) );
	if  not IS_EMPTY( I_S )  then
	  POP( I_S, I );
	  if  CONTIENT_DES_TACHES( D( SM_OBJ_TYPE, I ) )  then
	    return  TRUE;
	  end if;
	end if;
        end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP = TREE_VOID  or else  VP = TREE_NIL  then
        return  FALSE;
      end if;
      V_S := LIST( D( AS_VARIANT_S, VP ) );
      while  not IS_EMPTY( V_S )  loop
        POP( V_S, V_E );
        if  V_E.TY = DN_VARIANT  and then  LISTE_A_TACHES( D( AS_COMP_LIST, V_E ) )  then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    end	LISTE_A_TACHES;

  begin
    if  TS = TREE_VOID  or else  TS = TREE_NIL  then
      return  FALSE;
    end if;
    if  TS.TY = DN_TASK_SPEC  then
      return  TRUE;
    end if;
    if  TS.TY = DN_CONSTRAINED_RECORD  or else  TS.TY = DN_CONSTRAINED_ARRAY  then
      TS := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end if;
    if  TS.TY = DN_RECORD  then
      return  LISTE_A_TACHES( D( SM_COMP_LIST, TS ) );
    elsif  TS.TY = DN_ARRAY  then
      return  CONTIENT_DES_TACHES( D( SM_COMP_TYPE, TS ) );
    end if;
    return  FALSE;

  end	CONTIENT_DES_TACHES;
	-------------------


			--------------
  procedure		ADRESSE_PATRON	( ID :TREE )							--| empile l'adresse de la cellule du patron
  is			--------------								--| du type tache ou de la tache simple ID
  begin
    PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, SPEC_DE( ID ) ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( NOM_TACHE( ID ) & "__patron_disp" );

  end	ADRESSE_PATRON;
	--------------


			----------
  procedure		CREER		( VAR_ID, TYPE_OU_TACHE_ID :TREE )					--| TASKING.CREER_TACHE( VAR, PATRON, LISTE )
  is			-----
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    if  NB_REGIONS = 0  or else  REGIONS( NB_REGIONS ).PAQUET  or else  CODI.DANS_PAQUETAGE
        or else  REGIONS( NB_REGIONS ).NIVEAU /= CODI.CUR_LEVEL
    then
      CODI.TROU( "objet tache declare dans un paquetage (tasking : lot E4)", VAR_ID );
    end if;

    if  REGIONS( NB_REGIONS ).LISTE = 0  then								--| premiere tache de la region : sa liste
      REGIONS( NB_REGIONS ).LISTE := NEW_LABEL;								--| d'activation, vide
      declare
        L	:constant STRING	:= "act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE );
      begin
        PUT_LINE( "VAR " & L & "_disp, Q" );
        PUT_LINE( "VAR " & L & "__dat, " & LISTE & "size" );
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & L & "__dat" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & L & "_disp" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SIA" & tab & LVL_STR & ", " & L & "_disp, " & LISTE & "PREMIERE" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SIA" & tab & LVL_STR & ", " & L & "_disp, " & LISTE & "DERNIERE" );
      end;
    end if;

    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) & "_disp" );	--| LISTE
    ADRESSE_PATRON( TYPE_OU_TACHE_ID );									--| PATRON
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & PRINT_NAME( D( LX_SYMREP, VAR_ID ) ) & "_disp" );		--| T
    CODI.APPEL_NOYAU( "CREER_TACHE" );

  end	CREER;
	-----


			--------------
  procedure		CODE_TASK_DECL	( TASK_DECL :TREE )
  is			--------------
    ID		: TREE		:= D( AS_SOURCE_NAME, TASK_DECL );				--| DN_TYPE_ID ou DN_VARIABLE_ID
    TASK_SPEC	: TREE		:= SPEC_DE( ID );
    NOM		:constant STRING	:= NOM_TACHE( ID );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    P		:constant STRING	:= NOM & "__patron";
  begin
    if  CODI.DANS_PAQUETAGE  or else  CODI.CUR_LEVEL = 0  then
      CODI.TROU( "tache declaree dans un paquetage (tasking : lot E4)", TASK_DECL );
    end if;

    DI( CD_LEVEL, TASK_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, TASK_SPEC, TRUE );

    PUT_LINE( "VAR " & P & "_disp, Q" );								--| le patron
    PUT_LINE( "VAR " & P & "__dat, " & PATRON & "size" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & P & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & P & "_disp" );
    PUT_LINE( tab & "LI" & tab & "0" );									--| corps pas encore elabore
    PUT_LINE( tab & "SIA" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "CORPS" );
    PUT_LINE( tab & "LI" & tab & IMAGE( NOMBRE_D_ENTREES( TASK_SPEC ) ) );
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "ENTREES" );
    PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_PAR_DEFAUT ) );
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "PRIORITE" );
    PUT_LINE( tab & "LI" & tab & "0" );									--| taille par defaut
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "TAILLE" );

    if  ID.TY = DN_VARIABLE_ID  then									--| tache simple : aussi l'objet
      DI( CD_LEVEL, ID, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, ID, TRUE );
      PUT_LINE( "VAR " & PRINT_NAME( D( LX_SYMREP, ID ) ) & "_disp, Q" );
      CREER( ID, ID );
    end if;

  end	CODE_TASK_DECL;
	--------------


			-------------
  procedure		CODE_TASK_VAR	( VC_NAME, TASK_SPEC :TREE )						--| X : T; T type tache
  is			-------------
  begin
    DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, VC_NAME, TRUE );
    PUT_LINE( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, Q" );
    CREER( VC_NAME, D( XD_SOURCE_NAME, TASK_SPEC ) );

  end	CODE_TASK_VAR;
	-------------


			--------------
  procedure		CODE_TASK_BODY	( TASK_BODY :TREE )
  is			--------------
    BODY_ID		: TREE		:= D( AS_SOURCE_NAME, TASK_BODY );
    ID			: TREE		:= D( SM_FIRST, BODY_ID );				--| le type tache, ou la tache simple
    RGN			:constant STRING	:= NOM_REGION( ID );
    SAVE_ENCLOSING		: TREE		:= CODI.ENCLOSING_BODY;
    SAVE_CORPS		: TREE		:= CORPS_EN_COURS;
    SAVE_NB_ACCEPTS		: NATURAL		:= NB_ACCEPTS;
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;
    CTX			:constant STRING	:= "exc_ctx_" & NEW_LABEL;
    DSP_LBL		:constant STRING	:= NEW_LABEL;
    POST_LBL		:constant STRING	:= NEW_LABEL;
  begin
    if  D( AS_BODY, TASK_BODY ).TY = DN_STUB  then
      CODI.TROU( "corps de tache separe (tasking : lot E4)", TASK_BODY );
    end if;

    INC_LEVEL;

				--| le corps, comme une procedure sans parametre
    CODI.GOTO_BODY_BASE := CODI.GOTO_LBL_TOP;
    CODI.GOTO_PEND_BASE := CODI.GOTO_PEND_TOP;
    NEW_LINE;
    PUT_LINE( "PRO" & tab & RGN );
    CODI.ENCLOSING_BODY := TASK_BODY;
    CORPS_EN_COURS      := D( AS_BODY, TASK_BODY );
    NB_ACCEPTS	    := 0;
    STRUCTURES.CODE_BLOCK_BODY( D( AS_BODY, TASK_BODY ) );
    PUT_LINE( "ret_lbl:" );
    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    PUT_LINE( tab & "RTD" );
    PUT_LINE( "excep:" );
    PUT_LINE( "endPRO" );
    CODI.GOTO_CHECK_BODY_END;
    CODI.GOTO_LBL_TOP    := SAVE_GOTO_TOP;
    CODI.GOTO_BODY_BASE  := SAVE_GOTO_BASE;
    CODI.GOTO_PEND_TOP   := SAVE_GOTO_PEND_TOP;
    CODI.GOTO_PEND_BASE  := SAVE_GOTO_PEND_BASE;
    CODI.ENCLOSING_BODY  := SAVE_ENCLOSING;
    CORPS_EN_COURS       := SAVE_CORPS;
    NB_ACCEPTS	     := SAVE_NB_ACCEPTS;

				--| l'enveloppe : point d'entree de la tache
    NEW_LINE;
    PUT_LINE( "PRO" & tab & RGN & "__tache" );
    PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    PUT_LINE( "begin:" );
    EMPILER_CTX( CTX, DSP_LBL );
    PUT( tab & "CALL" & tab );
    REGIONS_PATH( ID );
    PUT_LINE( " ," & RGN );
    CODI.EXC_POP;
    PUT_LINE( tab & "BRA" & tab & POST_LBL );
    PUT_LINE( DSP_LBL & ':' );										--| exception sortie du corps, ou de sa
    CODI.APPEL_NOYAU( "EXCEPTION_NON_TRAITEE" );								--| partie declarative (LRM 9.3, 11.4.1)
    PUT_LINE( POST_LBL & ':' );
    CODI.APPEL_NOYAU( "ACHEVER" );										--| ne revient pas
    PUT_LINE( "ret_lbl:" );
    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    PUT_LINE( tab & "RTD" );
    PUT_LINE( "excep:" );
    PUT_LINE( "endPRO" );

    DEC_LEVEL;

				--| elaboration du corps : le patron recoit son point d'entree
    PUT( tab & "LSPA" & tab );
    REGIONS_PATH( ID );
    PUT_LINE( " ," & RGN & "__tache" );
    PUT( tab & "SIA" & tab & IMAGE( DI( CD_LEVEL, SPEC_DE( ID ) ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( NOM_TACHE( ID ) & "__patron_disp, " & PATRON & "CORPS" );

  end	CODE_TASK_BODY;
	--------------



			-- 2. REGIONS : MAITRES ET ACTIVATION


			-----------------
  function		DECLARE_DES_TACHES	( ITEM_S :TREE )				return BOOLEAN		--| un objet tache parmi les declarations
  is			------------------
    ITEM_SEQ	: SEQ_TYPE	:= LIST( ITEM_S );
    ITEM		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
  begin
    while  not IS_EMPTY( ITEM_SEQ )  loop
      POP( ITEM_SEQ, ITEM );
      if  ITEM.TY = DN_TASK_DECL  then
        if  D( AS_SOURCE_NAME, ITEM ).TY = DN_VARIABLE_ID  then
	return  TRUE;
        end if;
      elsif  ITEM.TY = DN_VARIABLE_DECL  or else  ITEM.TY = DN_CONSTANT_DECL  then
        ID_S := LIST( D( AS_SOURCE_NAME_S, ITEM ) );
        if  not IS_EMPTY( ID_S )  then
	POP( ID_S, ID );
	if  CONTIENT_DES_TACHES( D( SM_OBJ_TYPE, ID ) )  then
	  return  TRUE;
	end if;
        end if;
      end if;
    end loop;
    return  FALSE;

  end	DECLARE_DES_TACHES;
	------------------


			-------------
  procedure		OUVRIR_REGION	( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN )
  is			-------------
    MAITRE	: BOOLEAN;
  begin
    if  NB_REGIONS = MAX_REGIONS  then
      CODI.TROU( "TACHES.OUVRIR_REGION : trop de regions emboitees", BLOCK_BODY );
    end if;
    NB_REGIONS := NB_REGIONS + 1;
    REGIONS( NB_REGIONS ) := ( CLE => BLOCK_BODY, NIVEAU => CODI.CUR_LEVEL, PAQUET => IS_PACK_BODY, LISTE => 0, CTX => 0 );

    MAITRE := not IS_PACK_BODY										--| LRM 9.4 : bloc ou sous-programme dont
	    and then  BLOCK_BODY /= CORPS_EN_COURS							--| dependent des taches ; le corps d'une
	    and then  CODI.ENCLOSING_BODY /= TREE_VOID							--| tache attend les siennes dans ACHEVER
	    and then  DECLARE_DES_TACHES( D( AS_ITEM_S, BLOCK_BODY ) );
    if  MAITRE  then
      REGIONS( NB_REGIONS ).CTX := NEW_LABEL;
      CODI.APPEL_NOYAU( "ENTRER_MAITRE" );
      EMPILER_CTX( "exc_ctx_" & LABEL_STR( REGIONS( NB_REGIONS ).CTX ),					--| toute exception qui en sort passe par
		   "mtr_" & LABEL_STR( REGIONS( NB_REGIONS ).CTX ) );					--| QUITTER_MAITRE, partie declarative comprise
      CODI.MAITRE_AT( CODI.CUR_LEVEL ) := TRUE;
    end if;

  end	OUVRIR_REGION;
	-------------


			--------------
  procedure		ACTIVER_REGION	( BLOCK_BODY :TREE )						--| apres la partie declarative (LRM 9.3)
  is			--------------
  begin
    if  REGIONS( NB_REGIONS ).LISTE /= 0  then
      PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", act__"
		& LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) & "_disp" );
      CODI.APPEL_NOYAU( "ACTIVER" );
    end if;
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| corps de tache : son activation est finie
      PUT_LINE( tab & "LI" & tab & "1" );
      CODI.APPEL_NOYAU( "FIN_D_ACTIVATION" );
    end if;

  end	ACTIVER_REGION;
	--------------


			-------------
  procedure		FERMER_REGION									--| fin du bloc, traite-exceptions compris
  is			-------------
  begin
    if  REGIONS( NB_REGIONS ).CTX /= 0  then
      declare
        N	:constant STRING	:= LABEL_STR( REGIONS( NB_REGIONS ).CTX );
      begin
        CODI.MAITRE_AT( CODI.CUR_LEVEL ) := FALSE;
        CODI.EXC_POP;											--| sortie normale du maitre
        CODI.APPEL_NOYAU( "QUITTER_MAITRE" );
        PUT_LINE( tab & "BRA" & tab & "mtf_" & N );
        PUT_LINE( "mtr_" & N & ':' );									--| sortie par exception
        GARDER_EXCEPTION( "exc_ctx_" & N );
        CODI.APPEL_NOYAU( "QUITTER_MAITRE" );
        RELANCER( "exc_ctx_" & N );
        PUT_LINE( "mtf_" & N & ':' );
      end;
    end if;
    NB_REGIONS := NB_REGIONS - 1;

  end	FERMER_REGION;
	-------------


			----------------
  procedure		SORTIE_DE_MAITRE									--| RETURN, EXIT ou GOTO qui traverse un maitre
  is			----------------
  begin
    CODI.EXC_POP;
    CODI.APPEL_NOYAU( "QUITTER_MAITRE" );

  end	SORTIE_DE_MAITRE;
	----------------



			-- 3. RENDEZ-VOUS


			---------------------
  procedure		EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE )					--| avant les parametres de l'appel
  is			---------------------
    NOM		: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    if  NOM.TY = DN_INDEXED  then
      CODI.TROU( "appel d'une entree de famille (tasking : lot E3)", ENTRY_CALL );
    end if;
    if  NOM.TY = DN_SELECTED
        and then  not ( D( AS_NAME, NOM ).TY in CLASS_DESIGNATOR
		    and then  D( SM_DEFN, D( AS_NAME, NOM ) ).TY not in CLASS_OBJECT_NAME )
    then
      EXPRESSIONS.CODE_EXP( D( AS_NAME, NOM ) );								--| T.E : la valeur de T
    else
      PUT_LINE( tab & "LI" & tab & "0" );								--| E, ou TYPE.E, dans le corps : elle-meme
      CODI.APPEL_NOYAU( "MOI" );
    end if;

  end	EMPILER_TACHE_APPELEE;
	---------------------


			--------------
  procedure		APPELER_ENTREE	( ENTRY_ID :TREE )						--| a la place du CALL : les parametres sont
  is			--------------								--| empiles, sur la valeur de la tache
    N		:constant NATURAL	:= NOMBRE_DE_FORMELS( ENTRY_ID );
  begin
    PUT_LINE( "namespace" & tab & "APPEL__" & NEW_LABEL );
    INC_LEVEL;
    PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );						--| cadre vide : sa base est le sommet de la
    PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", 0" );					--| zone des parametres
    PUT_LINE( tab & "LI" & tab & IMAGE( NUMERO_D_ENTREE( ENTRY_ID ) ) );
    PUT_LINE( tab & "LQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & IMAGE( 8 * ( N + 1 ) ) );		--| la tache, sous les parametres
    CODI.APPEL_NOYAU( "APPELER" );
    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    DEC_LEVEL;
    PUT_LINE( "endPRO" );
    for  I in 1 .. N + 1  loop										--| ce qu'un appele rend par RTD
      PUT_LINE( tab & "DROP" );
    end loop;

  end	APPELER_ENTREE;
	--------------


			-----------
  procedure		CODE_ACCEPT	( ADA_ACCEPT :TREE )
  is			-----------
    NOM		: TREE		:= D( AS_NAME, ADA_ACCEPT );
    ENTRY_ID	: TREE;
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    NUM		:constant LABEL_TYPE	:= NEW_LABEL;
    N_STR		:constant STRING	:= LABEL_STR( NUM );
    ADR		:constant STRING	:= "acc__" & N_STR;						--| adresse des parametres de l'appelant
    CTX		:constant STRING	:= "exc_ctx_" & N_STR;
    N		: NATURAL;
    SAVE_NO_PRM	: BOOLEAN		:= CODI.NO_SUBP_PARAMS;
  begin
    if  NOM.TY = DN_INDEXED  then
      CODI.TROU( "accept d'une entree de famille (tasking : lot E3)", ADA_ACCEPT );
    end if;
    while  NOM.TY = DN_SELECTED  loop
      NOM := D( AS_DESIGNATOR, NOM );
    end loop;
    ENTRY_ID := D( SM_DEFN, NOM );
    N	     := NOMBRE_DE_FORMELS( ENTRY_ID );

    PUT_LINE( "VAR " & ADR & ", Q" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & ADR );						--| PARAMETRES
    PUT_LINE( tab & "LI" & tab & IMAGE( NUMERO_D_ENTREE( ENTRY_ID ) ) );					--| ENTREE
    CODI.APPEL_NOYAU( "ACCEPTER" );

    if  IS_EMPTY( LIST( D( AS_STM_S, ADA_ACCEPT ) ) )  then						--| accept sans corps
      CODI.APPEL_NOYAU( "FIN_DE_RENDEZ_VOUS" );
      return;
    end if;

    for  K in reverse 1 .. N  loop									--| les cellules de l'appelant, recopiees :
      PUT_LINE( tab & "LIQ" & tab & LVL_STR & ", " & ADR & ", -" & IMAGE( 8 * K ) );			--| valeurs des IN scalaires, adresses sinon
    end loop;

    PUT_LINE( "namespace" & tab & "ACCEPT__" & N_STR );
    INC_LEVEL;
    if  N > 0  then											--| les formels de l'entree : parametres
      PUT_LINE( "PRMS" );										--| de ce cadre
      declare
        GRP_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, ENTRY_ID ) ) );
        GRP	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
      begin
        while  not IS_EMPTY( GRP_S )  loop
	POP( GRP_S, GRP );
	ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  DI( CD_LEVEL, ID, INTEGER( CODI.CUR_LEVEL ) );
	  PUT_LINE( tab & "PRM " & PRINT_NAME( D( LX_SYMREP, ID ) ) & "_ofs" );
	end loop;
        end loop;
      end;
      PUT_LINE( "endPRMS" );
    end if;
    PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );

    NB_ACCEPTS := NB_ACCEPTS + 1;
    NIVEAU_ACCEPT( NB_ACCEPTS ) := CODI.CUR_LEVEL;
    FIN_ACCEPT( NB_ACCEPTS )    := NEW_LABEL;

    EMPILER_CTX( CTX, "acd_" & N_STR );									--| LRM 11.5 : une exception du corps est
    CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := TRUE;							--| aussi levee chez l'appelant
    CODI.NO_SUBP_PARAMS := N = 0;
    INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, ADA_ACCEPT ) );
    CODI.NO_SUBP_PARAMS := SAVE_NO_PRM;
    CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := FALSE;
    CODI.EXC_POP;
    PUT_LINE( LABEL_STR( FIN_ACCEPT( NB_ACCEPTS ) ) & ':' );						--| ici arrive un RETURN, contexte depile
    PUT_LINE( tab & "BRA" & tab & "acf_" & N_STR );
    PUT_LINE( "acd_" & N_STR & ':' );
    GARDER_EXCEPTION( CTX );
    CODI.APPEL_NOYAU( "FIN_DE_RENDEZ_VOUS_EN_EXCEPTION" );
    RELANCER( CTX );
    PUT_LINE( "acf_" & N_STR & ':' );
    NB_ACCEPTS := NB_ACCEPTS - 1;

    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    DEC_LEVEL;
    PUT_LINE( "endPRO" );
    for  K in 1 .. N  loop
      PUT_LINE( tab & "DROP" );
    end loop;
    CODI.APPEL_NOYAU( "FIN_DE_RENDEZ_VOUS" );

  end	CODE_ACCEPT;
	-----------


			--------------
  function		DANS_UN_ACCEPT					return BOOLEAN
  is			--------------
  begin
    return  NB_ACCEPTS > 0										--| pas dans un sous-programme declare par
	    and then  CODI.ENCLOSING_BODY.TY = DN_TASK_BODY;						--| un bloc du corps de l'accept
  end	DANS_UN_ACCEPT;
	--------------


			--------------------
  procedure		CODE_RETURN_D_ACCEPT								--| LRM 5.8 : RETURN termine l'accept
  is			--------------------
  begin
    for  L in reverse NIVEAU_ACCEPT( NB_ACCEPTS ) + 1 .. CODI.CUR_LEVEL  loop				--| les blocs traverses
      if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;
      if  CODI.MAITRE_AT( L )  then  SORTIE_DE_MAITRE;  end if;
      PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( L ) );
    end loop;
    if  CODI.HANDLER_CTX_AT( NIVEAU_ACCEPT( NB_ACCEPTS ) )  then					--| le contexte de l'accept lui-meme
      CODI.EXC_POP;
    end if;
    PUT_LINE( tab & "BRA" & tab & LABEL_STR( FIN_ACCEPT( NB_ACCEPTS ) ) );

  end	CODE_RETURN_D_ACCEPT;
	--------------------



			-- 4. ATTRIBUTS (LRM 9.9)


			-------------
  procedure		CODE_ATTRIBUT	( ATTRIBUTE :TREE )
  is			-------------
    NOM_ATTR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ATTRIBUTE ) ) );
    PREFIXE	: TREE		:= D( AS_NAME, ATTRIBUTE );
  begin
    PUT_LINE( tab & "LI" & tab & "0" );									--| place du resultat
    if  NOM_ATTR = "COUNT"  then
      if  PREFIXE.TY = DN_INDEXED  then
        CODI.TROU( "E (I)'COUNT (tasking : lot E3)", ATTRIBUTE );
      end if;
      while  PREFIXE.TY = DN_SELECTED  loop
        PREFIXE := D( AS_DESIGNATOR, PREFIXE );
      end loop;
      PUT_LINE( tab & "LI" & tab & IMAGE( NUMERO_D_ENTREE( D( SM_DEFN, PREFIXE ) ) ) );
      CODI.APPEL_NOYAU( "NOMBRE_D_APPELANTS" );

    else
      if  PREFIXE.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, PREFIXE ).TY not in CLASS_OBJECT_NAME  then	--| nom du type, dans son corps : elle-meme
        PUT_LINE( tab & "LI" & tab & "0" );
        CODI.APPEL_NOYAU( "MOI" );
      else
        EXPRESSIONS.CODE_EXP( PREFIXE );
      end if;
      if  NOM_ATTR = "CALLABLE"  then
        CODI.APPEL_NOYAU( "APPELABLE" );
      else
        CODI.APPEL_NOYAU( "TERMINEE" );
      end if;
    end if;

  end	CODE_ATTRIBUT;
	-------------


	------
end	TACHES;
	------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
