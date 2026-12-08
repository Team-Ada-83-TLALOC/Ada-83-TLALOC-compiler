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

			-- LOT E3 : SELECT

  INDICE_D_APPEL	: TREE		:= TREE_VOID;							--| appel d'entree en cours : indice de famille
  APPEL_BORNE	: BOOLEAN		:= FALSE;							--| appel conditionnel ou temporise en cours
  DELAI_D_APPEL	: TREE		:= TREE_VOID;							--| son DELAY ; vide : appel conditionnel
  SAUT_D_APPEL	: LABEL_TYPE	:= 0;								--| ou aller si l'appel n'est pas accepte
  ACCEPT_PRIS	: TREE		:= TREE_VOID;							--| accept d'une alternative : appel deja pris
  CELLULE_PRISE	: LABEL_TYPE	:= 0;								--| par SELECTIONNER, parametres dans sla__<n>
  DELAI_COMPTE	: TREE		:= TREE_VOID;							--| DELAY d'une alternative : deja attendu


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


			--------
  function		EST_FAMILLE	( DECL :TREE )				return BOOLEAN		--| DECL : declaration d'entree
  is			-----------
  begin
    return  D( AS_DISCRETE_RANGE, D( AS_HEADER, DECL ) ) /= TREE_VOID
	    and then  D( AS_DISCRETE_RANGE, D( AS_HEADER, DECL ) ) /= TREE_NIL;
  end	EST_FAMILLE;
	-----------


		--| Numerotation des entrees d'une tache : les entrees simples d'abord, de 1 a S, dans l'ordre de
		--| la specification (numeros statiques) ; puis les familles, dont les bornes peuvent ne pas etre
		--| statiques : la famille de rang K occupe les numeros BASE_K + 1 .. BASE_K + longueur.


			---------------
  procedure		RANG_D_ENTREE	( ENTRY_ID :TREE; SIMPLE, FAMILLE :out NATURAL )		--| rang parmi les simples, ou parmi les
  is			-------------								--| familles ; l'autre est nul
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, SPEC_DE( D( XD_REGION, ENTRY_ID ) ) ) );
    DECL		: TREE;
    NS, NF	: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_HEADER, DECL ).TY = DN_ENTRY  then
        if  EST_FAMILLE( DECL )  then
	NF := NF + 1;
        else
	NS := NS + 1;
        end if;
        if  D( AS_SOURCE_NAME, DECL ) = ENTRY_ID  then
	if  EST_FAMILLE( DECL )  then
	  SIMPLE := 0;  FAMILLE := NF;
	else
	  SIMPLE := NS;  FAMILLE := 0;
	end if;
	return;
        end if;
      end if;
    end loop;
    CODI.TROU( "RANG_D_ENTREE : entree introuvable", ENTRY_ID );
    SIMPLE := 0;  FAMILLE := 0;

  end	RANG_D_ENTREE;
	-------------


			----------------
  function		NOMBRE_D_ENTREES	( TASK_SPEC :TREE; FAMILLES :BOOLEAN )	return NATURAL		--| simples, ou familles
  is			----------------
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, TASK_SPEC ) );
    DECL		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_HEADER, DECL ).TY = DN_ENTRY
	and then  EST_FAMILLE( DECL ) = FAMILLES
      then
        N := N + 1;
      end if;
    end loop;
    return  N;

  end	NOMBRE_D_ENTREES;
	----------------


			---------------
  procedure		CELLULE_FAMILLE	( ID :TREE; K :NATURAL; QUOI :STRING )				--| "niveau, chemin" d'une cellule de la
  is			---------------								--| famille K de la tache ou du type ID
  begin
    PUT( IMAGE( DI( CD_LEVEL, SPEC_DE( ID ) ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, ID ) ) ) & "__f" & IMAGE( K ) & '_' & QUOI );

  end	CELLULE_FAMILLE;
	---------------


			---------------
  procedure		NOMMER_L_ENTREE	( NOM :TREE; ENTRY_ID, INDICE :out TREE )			--| NOM : E, T.E, E (I), T.E (I)
  is			---------------
    N		: TREE	:= NOM;
    L		: SEQ_TYPE;
    I		: TREE	:= TREE_VOID;
  begin
    if  N.TY = DN_INDEXED  then
      L := LIST( D( AS_EXP_S, N ) );
      POP( L, I );
      N := D( AS_NAME, N );
    elsif  N.TY = DN_FUNCTION_CALL  then								--| prefixe d'attribut : E (I)'COUNT
      L := LIST( D( AS_GENERAL_ASSOC_S, N ) );
      POP( L, I );
      N := D( AS_NAME, N );
    end if;
    while  N.TY = DN_SELECTED  loop
      N := D( AS_DESIGNATOR, N );
    end loop;
    ENTRY_ID := D( SM_DEFN, N );
    INDICE   := I;

  end	NOMMER_L_ENTREE;
	---------------


			--------------
  procedure		EMPILER_NUMERO	( ENTRY_ID, INDICE :TREE )					--| le numero de l'entree, sur la pile
  is			--------------
    TACHE_ID	: TREE	:= D( XD_REGION, ENTRY_ID );
    NS, NF	: NATURAL;
  begin
    RANG_D_ENTREE( ENTRY_ID, NS, NF );
    if  NF = 0  then
      PUT_LINE( tab & "LI" & tab & IMAGE( NS ) );
      return;
    end if;
    EXPRESSIONS.CODE_EXP( INDICE );									--| LRM 9.5(13) : indice hors de la famille,
    PUT_LINE( tab & "DUP" );										--| CONSTRAINT_ERROR
    PUT( tab & "LD" & tab );  CELLULE_FAMILLE( TACHE_ID, NF, "first" );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    PUT_LINE( tab & "DUP" );
    PUT( tab & "LD" & tab );  CELLULE_FAMILLE( TACHE_ID, NF, "last" );
    PUT_LINE( tab & "CGT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    PUT( tab & "LD" & tab );  CELLULE_FAMILLE( TACHE_ID, NF, "first" );
    PUT_LINE( tab & "SUB" );
    PUT( tab & "LD" & tab );  CELLULE_FAMILLE( TACHE_ID, NF, "base" );
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "LI" & tab & "1" );
    PUT_LINE( tab & "ADD" );

  end	EMPILER_NUMERO;
	--------------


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
    if  NOMBRE_D_ENTREES( TASK_SPEC, FAMILLES => TRUE ) = 0  then
      PUT_LINE( tab & "LI" & tab & IMAGE( NOMBRE_D_ENTREES( TASK_SPEC, FAMILLES => FALSE ) ) );
    else												--| familles : bornes evaluees ici (LRM 9.5(5))
      declare
        DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, TASK_SPEC ) );
        DECL	: TREE;
        K	: NATURAL		:= 0;
        NB	:constant STRING	:= LVL_STR & ", " & NOM & "__nb";
      begin
        PUT_LINE( "VAR " & NOM & "__nb, D" );
        PUT_LINE( tab & "LI" & tab & IMAGE( NOMBRE_D_ENTREES( TASK_SPEC, FAMILLES => FALSE ) ) );
        PUT_LINE( tab & "SD" & tab & NB );
        while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_HEADER, DECL ).TY = DN_ENTRY
	    and then  EST_FAMILLE( DECL )
	then
	  K := K + 1;
	  declare
	    F	:constant STRING	:= NOM & "__f" & IMAGE( K ) & '_';
	    R	: TREE		:= D( AS_DISCRETE_RANGE, D( AS_HEADER, DECL ) );
	  begin
	    PUT_LINE( "VAR " & F & "first, D" );
	    PUT_LINE( "VAR " & F & "last, D" );
	    PUT_LINE( "VAR " & F & "base, D" );
	    EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => FALSE );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & F & "first" );
	    EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & F & "last" );
	    PUT_LINE( tab & "LD" & tab & NB );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & F & "base" );
	    PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & F & "last" );
	    PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & F & "first" );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "LI" & tab & "1" );
	    PUT_LINE( tab & "ADD" );
	    PUT_LINE( tab & "CLAMP0" );								--| famille vide
	    PUT_LINE( tab & "LD" & tab & NB );
	    PUT_LINE( tab & "ADD" );
	    PUT_LINE( tab & "SD" & tab & NB );
	  end;
	end if;
        end loop;
        PUT_LINE( tab & "LD" & tab & NB );
      end;
    end if;
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "ENTREES" );

    declare												--| pragma PRIORITY (LRM 9.8)
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, TASK_SPEC ) );
      DECL	: TREE;
      ARG_S	: SEQ_TYPE;
      ARG		: TREE		:= TREE_VOID;
    begin
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY = DN_PRAGMA
	  and then  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, DECL ) ) ) = "PRIORITY"
        then
	ARG_S := LIST( D( AS_GENERAL_ASSOC_S, DECL ) );
	if  not IS_EMPTY( ARG_S )  then
	  POP( ARG_S, ARG );
	end if;
        end if;
      end loop;
      if  ARG = TREE_VOID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_PAR_DEFAUT ) );
      else
        EXPRESSIONS.CODE_EXP( ARG );
      end if;
    end;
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
    INDICE_D_APPEL := TREE_VOID;
    if  NOM.TY = DN_INDEXED  then									--| T.E (I)
      declare
        L	: SEQ_TYPE	:= LIST( D( AS_EXP_S, NOM ) );
      begin
        POP( L, INDICE_D_APPEL );
      end;
      NOM := D( AS_NAME, NOM );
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
    NUM		:constant STRING	:= NEW_LABEL;
    BORNE		:constant BOOLEAN	:= APPEL_BORNE;
    DELAI		: TREE		:= DELAI_D_APPEL;
    INDICE	: TREE		:= INDICE_D_APPEL;
    HORS		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );						--| niveau de l'instruction
  begin
    APPEL_BORNE := FALSE;										--| ne vaut que pour cet appel
    if  BORNE  then
      PUT_LINE( "VAR rdv__" & NUM & ", Q" );								--| l'appel a-t-il ete accepte
    end if;
    PUT_LINE( "namespace" & tab & "APPEL__" & NUM );
    INC_LEVEL;
    PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );						--| cadre vide : sa base est le sommet de la
    if  BORNE  then											--| zone des parametres
      PUT_LINE( tab & "LVA" & tab & HORS & ", rdv__" & NUM );						--| ACCEPTEE
      if  DELAI = TREE_VOID  then
        PUT_LINE( tab & "LI" & tab & "0" );								--| DELAI : conditionnel
      else
        EXPRESSIONS.CODE_EXP( D( AS_EXP, DELAI ) );							--| temporise
      end if;
    end if;
    PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", 0" );					--| PARAMETRES
    EMPILER_NUMERO( ENTRY_ID, INDICE );									--| ENTREE
    PUT_LINE( tab & "LQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & IMAGE( 8 * ( N + 1 ) ) );		--| la tache, sous les parametres
    if  BORNE  then
      CODI.APPEL_NOYAU( "APPELER_AVANT" );
    else
      CODI.APPEL_NOYAU( "APPELER" );
    end if;
    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
    DEC_LEVEL;
    PUT_LINE( "endPRO" );
    for  I in 1 .. N + 1  loop										--| ce qu'un appele rend par RTD
      PUT_LINE( tab & "DROP" );
    end loop;
    if  BORNE  then											--| pas de rendez-vous : ni recopies au retour,
      PUT_LINE( tab & "LB" & tab & HORS & ", rdv__" & NUM );						--| ni suite
      PUT_LINE( tab & "BF" & tab & LABEL_STR( SAUT_D_APPEL ) );
    end if;

  end	APPELER_ENTREE;
	--------------


			---------------
  procedure		CODE_APPEL_BORNE	( STM :TREE )							--| appel conditionnel (LRM 9.7.2) ou
  is			----------------							--| temporise (9.7.3)
    SAUT		:constant LABEL_TYPE	:= NEW_LABEL;
    FIN		:constant STRING	:= NEW_LABEL;
    AUTRE_S	: SEQ_TYPE	:= LIST( D( AS_STM_S2, STM ) );
    PREMIER	: TREE;
  begin
    APPEL_BORNE   := TRUE;
    SAUT_D_APPEL  := SAUT;
    DELAI_D_APPEL := TREE_VOID;
    if  STM.TY = DN_TIMED_ENTRY  then									--| or delay D; ...
      POP( AUTRE_S, PREMIER );
      DELAI_D_APPEL := PREMIER;
      DELAI_COMPTE  := PREMIER;										--| ce DELAY n'est pas une instruction
    end if;
    INSTRUCTIONS.CODE_STM_S( D( AS_STM_S1, STM ) );							--| l'appel, puis sa suite
    PUT_LINE( tab & "BRA" & tab & FIN );
    PUT_LINE( LABEL_STR( SAUT ) & ':' );
    INSTRUCTIONS.CODE_STM_S( D( AS_STM_S2, STM ) );							--| else, ou la suite du delay
    PUT_LINE( FIN & ':' );

  end	CODE_APPEL_BORNE;
	----------------


			----------
  function		DELAI_DEJA_COMPTE	( ADA_DELAY :TREE )			return BOOLEAN		--| DELAY d'un select : pas d'attente ici
  is			-----------------
  begin
    return  ADA_DELAY = DELAI_COMPTE;
  end	DELAI_DEJA_COMPTE;
	-----------------


			-------------------
  procedure		CODE_SELECTIVE_WAIT	( SELECTIVE_WAIT :TREE )					--| LRM 9.7.1
  is			-------------------
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    NUM		:constant LABEL_TYPE	:= NEW_LABEL;
    N_STR		:constant STRING	:= LABEL_STR( NUM );
    CHOISIE	:constant STRING	:= LVL_STR & ", slc__" & N_STR;						--| rang de l'accept choisi, ou 0
    ADRESSE	:constant STRING	:= LVL_STR & ", sla__" & N_STR;						--| parametres de l'appelant
    DELAI		:constant STRING	:= LVL_STR & ", sld__" & N_STR;						--| le plus court DELAY ouvert
    RANG_DELAI	:constant STRING	:= LVL_STR & ", slr__" & N_STR;						--| et son rang
    TERMINAISON	:constant STRING	:= LVL_STR & ", slt__" & N_STR;						--| un TERMINATE est ouvert
    FIN		:constant STRING	:= "slf_" & N_STR;
    A_ELSE	:constant BOOLEAN	:= not IS_EMPTY( LIST( D( AS_STM_S, SELECTIVE_WAIT ) ) );
    ALT_S		: SEQ_TYPE;
    ALT		: TREE;
    STM_S		: SEQ_TYPE;
    PREMIER	: TREE;
    RANG		: NATURAL;
    ENTRY_ID	: TREE;
    INDICE	: TREE;
  begin
    PUT_LINE( "VAR slc__" & N_STR & ", Q" );
    PUT_LINE( "VAR sla__" & N_STR & ", Q" );
    PUT_LINE( "VAR sld__" & N_STR & ", Q" );
    PUT_LINE( "VAR slr__" & N_STR & ", Q" );
    PUT_LINE( "VAR slt__" & N_STR & ", Q" );
    PUT_LINE( tab & "LI" & tab & "0" );									--| pas de DELAY ouvert pour l'instant
    CODI.APPEL_NOYAU( "SANS_DELAI" );
    PUT_LINE( tab & "SQ" & tab & DELAI );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SQ" & tab & RANG_DELAI );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SQ" & tab & TERMINAISON );

				--| 1. les gardes ; pour chaque alternative ouverte, son entree ou son delai
    ALT_S := LIST( D( AS_TEST_CLAUSE_ELEM_S, SELECTIVE_WAIT ) );
    RANG  := 0;
    while  not IS_EMPTY( ALT_S )  loop
      POP( ALT_S, ALT );
      if  ALT.TY = DN_SELECT_ALTERNATIVE  then
        RANG  := RANG + 1;
        STM_S := LIST( D( AS_STM_S, ALT ) );
        POP( STM_S, PREMIER );
        declare
	SUIVANTE	:constant STRING	:= "sls_" & N_STR & '_' & IMAGE( RANG );
        begin
	if  D( AS_EXP, ALT ) /= TREE_VOID  and then  D( AS_EXP, ALT ) /= TREE_NIL  then		--| when G =>
	  EXPRESSIONS.CODE_EXP( D( AS_EXP, ALT ) );
	  PUT_LINE( tab & "BF" & tab & SUIVANTE );
	end if;
	if  PREMIER.TY = DN_ACCEPT  then
	  NOMMER_L_ENTREE( D( AS_NAME, PREMIER ), ENTRY_ID, INDICE );
	  EMPILER_NUMERO( ENTRY_ID, INDICE );								--| ENTREE
	  PUT_LINE( tab & "LI" & tab & IMAGE( RANG ) );							--| RANG
	  CODI.APPEL_NOYAU( "OUVRIR" );
	elsif  PREMIER.TY = DN_DELAY  then
	  EXPRESSIONS.CODE_EXP( D( AS_EXP, PREMIER ) );							--| le plus court l'emporte
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LQ" & tab & DELAI );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BF" & tab & SUIVANTE & 'd' );
	  PUT_LINE( tab & "SQ" & tab & DELAI );
	  PUT_LINE( tab & "LI" & tab & IMAGE( RANG ) );
	  PUT_LINE( tab & "SQ" & tab & RANG_DELAI );
	  PUT_LINE( tab & "BRA" & tab & SUIVANTE );
	  PUT_LINE( SUIVANTE & "d:" );
	  PUT_LINE( tab & "DROP" );
	else												--| terminate
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( tab & "SQ" & tab & TERMINAISON );
	end if;
	PUT_LINE( SUIVANTE & ':' );
        end;
      end if;
    end loop;

				--| 2. TASKING.SELECTIONNER( DELAI, TERMINAISON, CHOISIE, PARAMETRES )
    PUT_LINE( tab & "LVA" & tab & ADRESSE );
    PUT_LINE( tab & "LVA" & tab & CHOISIE );
    PUT_LINE( tab & "LQ" & tab & TERMINAISON );
    if  A_ELSE  then
      PUT_LINE( tab & "LI" & tab & "0" );								--| else : ne pas attendre
    else
      PUT_LINE( tab & "LQ" & tab & DELAI );
    end if;
    CODI.APPEL_NOYAU( "SELECTIONNER" );

				--| 3. l'alternative choisie
    ALT_S := LIST( D( AS_TEST_CLAUSE_ELEM_S, SELECTIVE_WAIT ) );
    RANG  := 0;
    while  not IS_EMPTY( ALT_S )  loop									--| un accept, par son rang
      POP( ALT_S, ALT );
      if  ALT.TY = DN_SELECT_ALTERNATIVE  then
        RANG  := RANG + 1;
        STM_S := LIST( D( AS_STM_S, ALT ) );
        POP( STM_S, PREMIER );
        if  PREMIER.TY = DN_ACCEPT  then
	PUT_LINE( tab & "LD" & tab & CHOISIE );
	PUT_LINE( tab & "LI" & tab & IMAGE( RANG ) );
	PUT_LINE( tab & "CEQ" );
	PUT_LINE( tab & "BT" & tab & "sla_" & N_STR & '_' & IMAGE( RANG ) );
        end if;
      end if;
    end loop;
    if  not A_ELSE  then										--| sinon le delay echu, par son rang
      ALT_S := LIST( D( AS_TEST_CLAUSE_ELEM_S, SELECTIVE_WAIT ) );
      RANG  := 0;
      while  not IS_EMPTY( ALT_S )  loop
        POP( ALT_S, ALT );
        if  ALT.TY = DN_SELECT_ALTERNATIVE  then
	RANG  := RANG + 1;
	STM_S := LIST( D( AS_STM_S, ALT ) );
	POP( STM_S, PREMIER );
	if  PREMIER.TY = DN_DELAY  then
	  PUT_LINE( tab & "LQ" & tab & RANG_DELAI );
	  PUT_LINE( tab & "LI" & tab & IMAGE( RANG ) );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "sla_" & N_STR & '_' & IMAGE( RANG ) );
	end if;
        end if;
      end loop;
    end if;
    INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, SELECTIVE_WAIT ) );						--| sinon la partie else
    PUT_LINE( tab & "BRA" & tab & FIN );

    ALT_S := LIST( D( AS_TEST_CLAUSE_ELEM_S, SELECTIVE_WAIT ) );
    RANG  := 0;
    while  not IS_EMPTY( ALT_S )  loop
      POP( ALT_S, ALT );
      if  ALT.TY = DN_SELECT_ALTERNATIVE  then
        RANG  := RANG + 1;
        STM_S := LIST( D( AS_STM_S, ALT ) );
        POP( STM_S, PREMIER );
        if  PREMIER.TY /= DN_TERMINATE  then
	PUT_LINE( "sla_" & N_STR & '_' & IMAGE( RANG ) & ':' );
	if  PREMIER.TY = DN_ACCEPT  then								--| l'appel est deja pris
	  ACCEPT_PRIS   := PREMIER;
	  CELLULE_PRISE := NUM;
	else
	  DELAI_COMPTE  := PREMIER;									--| le delai est deja ecoule
	end if;
	INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, ALT ) );
	PUT_LINE( tab & "BRA" & tab & FIN );
        end if;
      end if;
    end loop;
    PUT_LINE( FIN & ':' );

  end	CODE_SELECTIVE_WAIT;
	-------------------


			----------
  procedure		CODE_ABORT	( ADA_ABORT :TREE )						--| LRM 9.10
  is			----------
    NOM_S		: SEQ_TYPE	:= LIST( D( AS_NAME_S, ADA_ABORT ) );
    NOM		: TREE;
  begin
    while  not IS_EMPTY( NOM_S )  loop
      POP( NOM_S, NOM );
      EXPRESSIONS.CODE_EXP( NOM );
      CODI.APPEL_NOYAU( "DESIGNER" );
    end loop;
    CODI.APPEL_NOYAU( "AVORTER" );

  end	CODE_ABORT;
	----------


			-----------
  procedure		CODE_ACCEPT	( ADA_ACCEPT :TREE )
  is			-----------
    NOM		: TREE		:= D( AS_NAME, ADA_ACCEPT );
    ENTRY_ID	: TREE;
    INDICE	: TREE;
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    NUM		:constant LABEL_TYPE	:= NEW_LABEL;
    N_STR		:constant STRING	:= LABEL_STR( NUM );
    ADR		:constant STRING	:= "acc__" & N_STR;						--| adresse des parametres de l'appelant
    CTX		:constant STRING	:= "exc_ctx_" & N_STR;
    N		: NATURAL;
    SAVE_NO_PRM	: BOOLEAN		:= CODI.NO_SUBP_PARAMS;
  begin
    NOMMER_L_ENTREE( NOM, ENTRY_ID, INDICE );
    N := NOMBRE_DE_FORMELS( ENTRY_ID );

    PUT_LINE( "VAR " & ADR & ", Q" );
    if  ADA_ACCEPT = ACCEPT_PRIS  then									--| alternative d'un select : l'appel est pris
      ACCEPT_PRIS := TREE_VOID;
      PUT_LINE( tab & "LQ" & tab & LVL_STR & ", sla__" & LABEL_STR( CELLULE_PRISE ) );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", " & ADR );
    else
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & ADR );						--| PARAMETRES
      EMPILER_NUMERO( ENTRY_ID, INDICE );								--| ENTREE
      CODI.APPEL_NOYAU( "ACCEPTER" );
    end if;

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
  function		TYPE_TACHE_DE	( NOM :TREE )				return TREE		--| DN_TASK_SPEC d'un nom de type tache ou
  is			-------------								--| d'objet tache ; TREE_VOID sinon
    TS	: TREE	:= TREE_VOID;
  begin
    if  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY = DN_TYPE_ID  then
      TS := D( SM_TYPE_SPEC, D( SM_DEFN, NOM ) );
    elsif  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY in CLASS_OBJECT_NAME  then
      TS := D( SM_OBJ_TYPE, D( SM_DEFN, NOM ) );
    elsif  NOM.TY in CLASS_NAME_EXP  then
      TS := D( SM_EXP_TYPE, NOM );
    end if;
    if  TS = TREE_VOID  or else  TS = TREE_NIL  then
      return  TREE_VOID;
    end if;
    TS := CODI.FULL_TYPE_VIEW( TS );
    if  TS.TY /= DN_TASK_SPEC  then
      return  TREE_VOID;
    end if;
    return  TS;

  end	TYPE_TACHE_DE;
	-------------


			-----------------
  function		EST_ATTRIBUT_TACHE	( ATTRIBUTE :TREE )			return BOOLEAN
  is			------------------
    NOM_ATTR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ATTRIBUTE ) ) );
  begin
    if  NOM_ATTR = "CALLABLE"  or else  NOM_ATTR = "TERMINATED"  or else  NOM_ATTR = "COUNT"  then
      return  TRUE;
    end if;
    return  NOM_ATTR = "STORAGE_SIZE"  and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;

  end	EST_ATTRIBUT_TACHE;
	------------------


			------------------------
  procedure		CODE_CLAUSE_DE_LONGUEUR	( NAMED_REP :TREE )					--| for T'STORAGE_SIZE use E; (LRM 13.2)
  is			-----------------------
    ATTR		: TREE	:= D( AS_NAME, NAMED_REP );
    TS		: TREE;
    ID		: TREE;
  begin
    if  ATTR.TY /= DN_ATTRIBUTE
        or else  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ATTR ) ) ) /= "STORAGE_SIZE"
    then
      return;
    end if;
    TS := TYPE_TACHE_DE( D( AS_NAME, ATTR ) );
    if  TS = TREE_VOID  then
      return;
    end if;
    ID := D( XD_SOURCE_NAME, TS );
    EXPRESSIONS.CODE_EXP( D( AS_EXP, NAMED_REP ) );							--| evaluee ici, rangee dans le patron
    PUT_LINE( tab & "CLAMP0" );
    PUT( tab & "SID" & tab & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( NOM_TACHE( ID ) & "__patron_disp, " & PATRON & "TAILLE" );

  end	CODE_CLAUSE_DE_LONGUEUR;
	-----------------------


			-----------
  procedure		CODE_PRAGMA	( ADA_PRAGMA :TREE )						--| pragma PRIORITY du programme principal
  is			-----------								--| (LRM 9.8) ; sans effet sans le noyau
    ARG_S		: SEQ_TYPE;
    ARG		: TREE;
  begin
    if  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ADA_PRAGMA ) ) ) /= "PRIORITY"
        or else  CODI.ENCLOSING_BODY = TREE_VOID
        or else  CODI.ENCLOSING_BODY.TY /= DN_SUBPROGRAM_BODY
        or else  CODI.CUR_LEVEL /= 1
        or else  not CODI.NOYAU_PRESENT
    then
      return;
    end if;
    ARG_S := LIST( D( AS_GENERAL_ASSOC_S, ADA_PRAGMA ) );
    if  not IS_EMPTY( ARG_S )  then
      POP( ARG_S, ARG );
      EXPRESSIONS.CODE_EXP( ARG );
      CODI.APPEL_NOYAU( "FIXER_PRIORITE" );
    end if;

  end	CODE_PRAGMA;
	-----------


			-------------
  procedure		CODE_ATTRIBUT	( ATTRIBUTE :TREE )
  is			-------------
    NOM_ATTR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, ATTRIBUTE ) ) );
    PREFIXE	: TREE		:= D( AS_NAME, ATTRIBUTE );
  begin
    if  NOM_ATTR = "STORAGE_SIZE"  then									--| LRM 13.7.2 : la taille du patron
      declare
        TS	: TREE	:= TYPE_TACHE_DE( PREFIXE );
        ID	: TREE	:= D( XD_SOURCE_NAME, TS );
        OK	:constant STRING	:= NEW_LABEL;
      begin
        PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
        REGIONS_PATH( ID );
        PUT_LINE( NOM_TACHE( ID ) & "__patron_disp, " & PATRON & "TAILLE" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "BT" & tab & OK );
        PUT_LINE( tab & "DROP" );
        PUT_LINE( tab & "LI" & tab & "131072" );								--| TASKING.TAILLE_PAR_DEFAUT
        PUT_LINE( OK & ':' );
      end;
      return;
    end if;

    PUT_LINE( tab & "LI" & tab & "0" );									--| place du resultat
    if  NOM_ATTR = "COUNT"  then
      declare
        ENTRY_ID, INDICE	: TREE;
      begin
        NOMMER_L_ENTREE( PREFIXE, ENTRY_ID, INDICE );
        EMPILER_NUMERO( ENTRY_ID, INDICE );
      end;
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
