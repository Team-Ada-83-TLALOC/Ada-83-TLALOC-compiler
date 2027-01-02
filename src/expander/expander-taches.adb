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
  PRIORITE_PAR_DEFAUT	:constant		:= 5;								--| celle du programme principal

			-- LES REGIONS DECLARATIVES

  type REGION		is record
			  CLE	: TREE;								--| le DN_BLOCK_BODY
			  NIVEAU	: LEVEL_NUM;
			  PAQUET	: BOOLEAN;							--| corps de paquetage
			  PACK_ID	: TREE;								--| son paquetage
			  LISTE	: LABEL_TYPE;							--| liste d'activation ; 0 : pas encore creee
			  CTX	: LABEL_TYPE;							--| contexte de reprise du maitre ; 0 : pas un maitre
			end record;

  MAX_REGIONS	:constant		:= 64;
  REGIONS		: array( 1 .. MAX_REGIONS ) of REGION;
  NB_REGIONS	: NATURAL		:= 0;

  CORPS_EN_COURS	: TREE		:= TREE_VOID;							--| DN_BLOCK_BODY du corps de tache en expansion

			-- LOT E4 : PAQUETAGES, COMPOSANTS, ALLOCATEURS

		--| Une liste d'activation est une cellule d'un mot (TASKING.LISTE_D_ACTIVATION : la derniere
		--| tache creee). Bloc, sous-programme, corps de tache : act__<n>, dans le cadre. Paquetage :
		--| act__liste, dans son namespace, commune a sa specification et a son corps. Allocateur :
		--| alc__<n>, activee aussitot.

  type LISTE_DE_PAQUETAGE	is record
			  PACK_ID	: TREE;								--| DN_PACKAGE_ID de la specification
			  TEMOIN	: TREE;								--| une entite du paquetage : son chemin
			  NIVEAU	: LEVEL_NUM;
			end record;
  MAX_PAQUETAGES	:constant		:= 256;
  PAQUETAGES	: array( 1 .. MAX_PAQUETAGES ) of LISTE_DE_PAQUETAGE;
  NB_PAQUETAGES	: NATURAL		:= 0;

			--| Lot E5. LRM 9.3(2) : le corps implicite d'un paquetage sans corps, declare dans une
			--| partie declarative, est a la fin de cette partie : ses taches y sont activees.
  MAX_DIFFERES	:constant		:= 64;
  DIFFERE_REGION	: array( 1 .. MAX_DIFFERES ) of NATURAL;					--| rang de la region ou il est declare
  DIFFERE_PAQUET	: array( 1 .. MAX_DIFFERES ) of NATURAL;					--| son rang dans PAQUETAGES
  NB_DIFFERES	: NATURAL		:= 0;

  OBJET_EN_COURS	: TREE		:= TREE_VOID;							--| l'objet en cours de declaration
  ALLOCATEUR	: LABEL_TYPE	:= 0;								--| liste de l'allocateur en cours ; 0 : aucun
  NIVEAU_ALLOC	: LEVEL_NUM	:= 0;
  TYPE_ALLOC	: TREE		:= TREE_VOID;							--| son type acces (DN_ACCESS)

			-- LES ACCEPT

  NB_ACCEPTS	: NATURAL		:= 0;								--| profondeur des accept en expansion
  BASE_ACCEPTS	: NATURAL		:= 0;								--| lot E5 : ceux des corps de taches englobants
  NIVEAU_ACCEPT	: array( 1 .. 32 ) of LEVEL_NUM;						--| niveau du cadre de l'accept
  FIN_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| ou saute un RETURN
  NUM_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| lot E5 : numero du namespace ACCEPT__<n>
  BLOCS_OUVERTS	: array( 1 .. 32 ) of NATURAL;							--| blocs en expansion dans le corps de l'accept

			-- LOT E3 : SELECT

  INDICE_D_APPEL	: TREE		:= TREE_VOID;							--| appel d'entree en cours : indice de famille
  RENOMMAGE_D_APPEL	: TREE		:= TREE_VOID;						--| lot E5 : appel par une procedure qui renomme
											--| l'entree : son numero est dans ren__<n>_num
  NUMERO_D_APPEL	: LABEL_TYPE	:= 0;								--| lot E5 : cellule nmr__<n> ou son numero est
											--| deja calcule ; 0 : entree simple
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
    if  ID.TY in CLASS_TYPE_NAME  then
      return  '_' & NOM_TACHE( ID );
    end if;
    return  NOM_TACHE( ID );

  end	NOM_REGION;
	----------


			-----------
  function		SPEC_PROPRE	( ID :TREE )				return TREE		--| le DN_TASK_SPEC d'un type tache (declare,
  is			-----------								--| prive ou derive) ou d'une tache simple
  begin
    if  ID.TY in CLASS_TYPE_NAME  then									--| lot E5 : aussi le type prive que complete
      return  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, ID ) );						--| un type tache
    end if;
    return  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );

  end	SPEC_PROPRE;
	-----------


			-------
  function		RACINE		( TASK_SPEC :TREE )			return TREE		--| lot E5 : le type tache declare dont derive
  is			------										--| TASK_SPEC ; lui seul a un patron et un corps
    R	: TREE	:= TASK_SPEC;
  begin
    while  R.TY = DN_TASK_SPEC  and then  D( SM_DERIVED, R ) /= TREE_VOID  and then  D( SM_DERIVED, R ) /= TREE_NIL  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_DERIVED, R ) );
    end loop;
    return  R;

  end	RACINE;
	------


			-------
  function		SPEC_DE		( ID :TREE )				return TREE		--| celui qui porte le patron
  is			-------
  begin
    return  RACINE( SPEC_PROPRE( ID ) );

  end	SPEC_DE;
	-------


			-----------
  function		ID_PORTEUR	( ID :TREE )				return TREE		--| lot E5 : le type declare, ou la tache simple,
  is			----------								--| dont le nom prefixe le patron et les cellules
  begin
    return  D( XD_SOURCE_NAME, SPEC_DE( ID ) );

  end	ID_PORTEUR;
	----------


			------------
  procedure		EMPILER_CTX	( CTX, DISPATCH :STRING )						--| pose un contexte de reprise dans le
  is			-----------								--| cadre courant (PILIER 11)
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( "VAR" & tab & CTX & ", " & CODI.T_ADR & "," & INTEGER'IMAGE( 8 + CODI.CUR_LEVEL ) );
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
    CODI.MARQUER_RELANCE;										--| lot 7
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
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, SPEC_PROPRE( D( XD_REGION, ENTRY_ID ) ) ) );		--| un type derive a ses copies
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
    TACHE_ID	: TREE	:= ID_PORTEUR( D( XD_REGION, ENTRY_ID ) );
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


			------------
  function		PAQUETAGE_DE	( ID :TREE )				return TREE		--| le paquetage qui declare ID, ou TREE_VOID
  is			------------
    R	: TREE;
  begin
    if  ID = TREE_VOID  then
      return  TREE_VOID;
    end if;
    R := D( XD_REGION, ID );
    if  R = TREE_VOID  or else  R.TY /= DN_PACKAGE_ID  then
      return  TREE_VOID;
    end if;
    if  D( SM_FIRST, R ) /= TREE_VOID  and then  D( SM_FIRST, R ) /= TREE_NIL  then
      R := D( SM_FIRST, R );
    end if;
    return  R;

  end	PAQUETAGE_DE;
	------------


			-----------------
  function		RANG_DU_PAQUETAGE	( PACK_ID :TREE )				return NATURAL		--| dans PAQUETAGES ; 0 : pas de liste
  is			-----------------
  begin
    for  I in 1 .. NB_PAQUETAGES  loop
      if  PAQUETAGES( I ).PACK_ID = PACK_ID  then
        return  I;
      end if;
    end loop;
    return  0;

  end	RANG_DU_PAQUETAGE;
	-----------------


			--------------------
  procedure		CELLULE_DE_PAQUETAGE	( I :NATURAL )							--| "niveau, chemin.act__liste"
  is			--------------------
  begin
    PUT( IMAGE( PAQUETAGES( I ).NIVEAU ) & ", " );
    REGIONS_PATH( PAQUETAGES( I ).TEMOIN );
    PUT_LINE( "act__liste" );

  end	CELLULE_DE_PAQUETAGE;
	--------------------


			----------------
  procedure		ASSURER_LA_LISTE								--| lot E5 : cree au besoin la liste d'activation
  is			----------------							--| ou ira une tache de l'objet en cours. Appelee
    PACK_ID	: TREE	:= PAQUETAGE_DE( OBJET_EN_COURS );						--| AVANT le code de l'objet : pas dans la boucle
    I		: NATURAL;										--| qui initialise un tableau de taches
  begin
    if  ALLOCATEUR /= 0  then										--| 1. allocateur : DEBUT_D_ALLOCATEUR l'a creee
      null;

    elsif  PACK_ID /= TREE_VOID  then									--| 2. objet d'un paquetage
      if  RANG_DU_PAQUETAGE( PACK_ID ) = 0  then
        if  NB_PAQUETAGES = MAX_PAQUETAGES  then
	CODI.TROU( "TACHES : trop de paquetages a taches dans l'unite", PACK_ID );
        end if;
        NB_PAQUETAGES := NB_PAQUETAGES + 1;
        I := NB_PAQUETAGES;
        PAQUETAGES( I ) := ( PACK_ID => PACK_ID, TEMOIN => OBJET_EN_COURS, NIVEAU => CODI.CUR_LEVEL );
        PUT_LINE( "VAR act__liste, " & CODI.T_ADR );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", act__liste" );
      end if;

    else												--| 3. bloc, sous-programme, corps de tache
      if  NB_REGIONS = 0  then
        CODI.TROU( "TACHES : tache creee hors de toute region", OBJET_EN_COURS );
      end if;
      if  REGIONS( NB_REGIONS ).LISTE = 0  then
        REGIONS( NB_REGIONS ).LISTE := NEW_LABEL;
        PUT_LINE( "VAR act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) & ", " & CODI.T_ADR );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( REGIONS( NB_REGIONS ).NIVEAU )
		  & ", act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) );
      end if;
    end if;

  end	ASSURER_LA_LISTE;
	----------------


			----------------
  procedure		CELLULE_DE_LISTE	( OP :STRING )							--| emet OP sur la liste d'activation ou va
  is			----------------							--| la tache qui se cree
    PACK_ID	: TREE	:= PAQUETAGE_DE( OBJET_EN_COURS );
  begin
    ASSURER_LA_LISTE;
    if  ALLOCATEUR /= 0  then
      PUT_LINE( tab & OP & tab & IMAGE( NIVEAU_ALLOC ) & ", alc__" & LABEL_STR( ALLOCATEUR ) );

    elsif  PACK_ID /= TREE_VOID  then
      PUT( tab & OP & tab );
      CELLULE_DE_PAQUETAGE( RANG_DU_PAQUETAGE( PACK_ID ) );

    else
      PUT_LINE( tab & OP & tab & IMAGE( REGIONS( NB_REGIONS ).NIVEAU )
		& ", act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) );
    end if;

  end	CELLULE_DE_LISTE;
	----------------


			----------------------
  procedure		EMPILER_NOUVELLE_TACHE	( TASK_SPEC :TREE )					--| cree une tache du type ; sa valeur reste
  is			----------------------							--| sur la pile
    TACHE_ID	: TREE	:= D( XD_SOURCE_NAME, RACINE( TASK_SPEC ) );
  begin
    PUT_LINE( tab & "LI" & tab & "0" );									--| place du resultat
    if  ALLOCATEUR /= 0  then										--| LRM 9.4 : le maitre est celui du type acces
      declare
        A_ID	: TREE		:= D( XD_SOURCE_NAME, TYPE_ALLOC );
        NOM	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, A_ID ) ) );
      begin
        PUT( tab & "L" & CODI.T_MOT & tab & IMAGE( DI( CD_LEVEL, TYPE_ALLOC ) ) & ", " );		--| NIVEAU
        REGIONS_PATH( A_ID );
        PUT_LINE( NOM & "__niv" );
        PUT( tab & "L" & CODI.T_ADR & tab & IMAGE( DI( CD_LEVEL, TYPE_ALLOC ) ) & ", " );		--| MAITRE
        REGIONS_PATH( A_ID );
        PUT_LINE( NOM & "__mtr" );
      end;
    end if;
    CELLULE_DE_LISTE( "L" & CODI.T_ADR );								--| LISTE
    ADRESSE_PATRON( TACHE_ID );										--| PATRON
    if  ALLOCATEUR /= 0  then
      CODI.APPEL_NOYAU( "NOUVELLE_TACHE_DE" );
    else
      CODI.APPEL_NOYAU( "NOUVELLE_TACHE" );
    end if;
    PUT_LINE( tab & "DUP" );										--| elle est la nouvelle tete de la liste
    CELLULE_DE_LISTE( "S" & CODI.T_ADR );

  end	EMPILER_NOUVELLE_TACHE;
	----------------------


			---------------
  procedure		VALEUR_INITIALE	( T :TREE )							--| valeur implicite d'un composant de type
  is			---------------								--| acces (null) ou tache (une tache neuve)
    TS	: TREE	:= CODI.FULL_TYPE_VIEW( T );
  begin
    if  TS.TY = DN_TASK_SPEC  then
      EMPILER_NOUVELLE_TACHE( TS );
    else
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  end	VALEUR_INITIALE;
	---------------


			-----------------
  procedure		DECLARER_UN_OBJET	( VC_NAME :TREE )							--| CODE_VC_NAME : l'objet qui se declare
  is			-----------------
  begin
    OBJET_EN_COURS := VC_NAME;
    if  ALLOCATEUR = 0  and then  CODI.NOYAU_PRESENT							--| lot E5 : la liste d'activation existe avant
        and then  CONTIENT_DES_TACHES( D( SM_OBJ_TYPE, VC_NAME ) )					--| le code de l'objet (tableau de taches : la
    then												--| creation est dans une boucle)
      ASSURER_LA_LISTE;
    end if;

  end	DECLARER_UN_OBJET;
	-----------------


			-----
  procedure		CREER		( VAR_ID, TYPE_OU_TACHE_ID :TREE )					--| VAR := une tache neuve
  is			-----
  begin
    OBJET_EN_COURS := VAR_ID;
    EMPILER_NOUVELLE_TACHE( SPEC_DE( TYPE_OU_TACHE_ID ) );
    PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & PRINT_NAME( D( LX_SYMREP, VAR_ID ) ) & "_disp" );

  end	CREER;
	-----


			-----------------
  function		PRIORITE_STATIQUE	( ARG :TREE )				return INTEGER		--| lot E5. LRM 9.8(1), 2.8(9) : l'argument de
  is			-----------------							--| PRIORITY est statique et dans SYSTEM.PRIORITY,
    V	: TREE	:= CODI.VALEUR_OU_VIDE( ARG );								--| sinon le pragma est ignore, sans evaluation :
    N	: INTEGER;											--| -1
  begin
    if  V = TREE_VOID  or else  V.PT /= HI  or else  V.NOTY /= DN_NUM_VAL  then
      return  -1;
    end if;
    N := DI( SM_VALUE, ARG );
    if  N not in 0 .. 10  then										--| SYSTEM.PRIORITY
      return  -1;
    end if;
    return  N;

  end	PRIORITE_STATIQUE;
	-----------------


			-------------------
  procedure		DESCRIPTEUR_DE_TYPE	( NOM :STRING )							--| comme pour un type acces : lu par les
  is			-------------------							--| composites et les acces qui nomment ce type
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( '_' & NOM & " = '_" & NOM & "'" );
    PUT_LINE( "namespace _" & NOM );
    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( "end namespace" );

  end	DESCRIPTEUR_DE_TYPE;
	-------------------


			----------------
  procedure		CODE_TYPE_DERIVE	( TYPE_ID :TREE )							--| lot E5 : type NT is new T; T type tache.
  is			----------------							--| Le patron et le corps sont ceux de T
  begin
    DI( CD_LEVEL, D( SM_TYPE_SPEC, TYPE_ID ), INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, D( SM_TYPE_SPEC, TYPE_ID ), TRUE );
    DESCRIPTEUR_DE_TYPE( NOM_TACHE( TYPE_ID ) );

  end	CODE_TYPE_DERIVE;
	----------------


			--------------
  procedure		CODE_TASK_DECL	( TASK_DECL :TREE )
  is			--------------
    ID		: TREE		:= D( AS_SOURCE_NAME, TASK_DECL );				--| DN_TYPE_ID ou DN_VARIABLE_ID
    TASK_SPEC	: TREE		:= SPEC_DE( ID );
    NOM		:constant STRING	:= NOM_TACHE( ID );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    P		:constant STRING	:= NOM & "__patron";
  begin
    DI( CD_LEVEL, TASK_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, TASK_SPEC, TRUE );

    if  ID.TY = DN_TYPE_ID  then										--| le descripteur de type : meme namespace que le
      DESCRIPTEUR_DE_TYPE( NOM );									--| corps de la tache
    end if;

    PUT_LINE( "VAR " & P & "_disp, " & CODI.T_ADR );							--| le patron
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
	    DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( R, "LD", LVL_STR & ", " & F & "first",		--| lot E5 : MARQUE range L .. R, bornes dans
						   LVL_STR & ", " & F & "last" );		--| la marque (LRM 3.3.2, 9.5(5))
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
      if  ARG = TREE_VOID  or else  PRIORITE_STATIQUE( ARG ) < 0  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_PAR_DEFAUT ) );
      else
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_STATIQUE( ARG ) ) );
      end if;
    end;
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "PRIORITE" );
    PUT_LINE( tab & "LI" & tab & "0" );									--| taille par defaut
    PUT_LINE( tab & "SID" & tab & LVL_STR & ", " & P & "_disp, " & PATRON & "TAILLE" );

    if  ID.TY = DN_VARIABLE_ID  then									--| tache simple : aussi l'objet
      DI( CD_LEVEL, ID, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, ID, TRUE );
      PUT_LINE( "VAR " & PRINT_NAME( D( LX_SYMREP, ID ) ) & "_disp, " & CODI.T_ADR );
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
    PUT_LINE( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & CODI.T_ADR );
    CREER( VC_NAME, D( XD_SOURCE_NAME, TASK_SPEC ) );

  end	CODE_TASK_VAR;
	-------------


			-----------------
  procedure		ELABORER_LE_CORPS	( ID :TREE; RGN :STRING )					--| le patron recoit le point d'entree
  is			-----------------
  begin
    PUT( tab & "LSPA" & tab );
    REGIONS_PATH( ID );
    PUT_LINE( " ," & RGN & "__tache" );
    PUT( tab & "SIA" & tab & IMAGE( DI( CD_LEVEL, SPEC_DE( ID ) ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( NOM_TACHE( ID ) & "__patron_disp, " & PATRON & "CORPS" );

  end	ELABORER_LE_CORPS;
	-----------------


			--------------
  procedure		CODE_TASK_BODY	( TASK_BODY :TREE )
  is			--------------
    BODY_ID		: TREE		:= D( AS_SOURCE_NAME, TASK_BODY );
    ID			: TREE		:= D( SM_FIRST, BODY_ID );				--| le type tache, ou la tache simple
    RGN			:constant STRING	:= NOM_REGION( ID );
    SAVE_ENCLOSING		: TREE		:= CODI.ENCLOSING_BODY;
    SAVE_CORPS		: TREE		:= CORPS_EN_COURS;
    SAVE_BASE_ACCEPTS	: NATURAL		:= BASE_ACCEPTS;
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;
    CTX			:constant STRING	:= "exc_ctx_" & NEW_LABEL;
    DSP_LBL		:constant STRING	:= NEW_LABEL;
    POST_LBL		:constant STRING	:= NEW_LABEL;
  begin
    if  D( AS_BODY, TASK_BODY ).TY = DN_STUB  then							--| task body N is separate;
      declare
        UNITE	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, CODI.UNITE_COURANTE ) );
        FICHIER	:constant STRING	:= NOM_DE_FICHIER( UNITE( UNITE'FIRST .. UNITE'LAST - 4 ) & '-'
							& PRINT_NAME( D( LX_SYMREP, ID ) ) ) & ".FINC";
      begin
        PUT_LINE( "include '" & FICHIER & ''' );
      end;
      ELABORER_LE_CORPS( ID, RGN );
      return;
    end if;

    INC_LEVEL;

				--| le corps, comme une procedure sans parametre
    CODI.GOTO_BODY_BASE := CODI.GOTO_LBL_TOP;
    CODI.GOTO_PEND_BASE := CODI.GOTO_PEND_TOP;
    NEW_LINE;
    PUT_LINE( "PRO" & tab & RGN );
    CODI.ENCLOSING_BODY := TASK_BODY;
    CORPS_EN_COURS      := D( AS_BODY, TASK_BODY );
    BASE_ACCEPTS	    := NB_ACCEPTS;									--| lot E5 : les accept ouverts sont a d'autres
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
    BASE_ACCEPTS	     := SAVE_BASE_ACCEPTS;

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

    if  D( AS_ALL_DECL, CODI.UNITE_COURANTE ).TY /= DN_SUBUNIT						--| une sous-unite n'est que le corps : c'est
        or else  D( AS_SUBUNIT_BODY, D( AS_ALL_DECL, CODI.UNITE_COURANTE ) ) /= TASK_BODY		--| la souche qui l'elabore
    then
      ELABORER_LE_CORPS( ID, RGN );
    end if;

  end	CODE_TASK_BODY;
	--------------



			----------------
  procedure		CODE_NOM_D_UNITE	( DEFN :TREE )							--| lot E5. LRM 9.1(4) : dans le corps d'une unite
  is			----------------							--| tache, son nom designe la tache qui execute
    TS	: TREE	:= TREE_VOID;										--| ce corps
  begin
    if  DEFN.TY in CLASS_TYPE_NAME  then
      TS := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DEFN ) );
    end if;
    if  TS = TREE_VOID  or else  TS.TY /= DN_TASK_SPEC  then
      CODI.TROU( "CODE_NOM_D_UNITE : nom de type en position d'objet", DEFN );
    end if;
    declare												--| la cellule moi__ du cadre de ce corps : le
      ID	: TREE	:= D( XD_SOURCE_NAME, RACINE( TS ) );							--| nom peut venir d'une tache interieure, qui
    begin												--| n'est pas celle-la
      PUT( tab & "L" & CODI.T_ADR & tab & IMAGE( DI( CD_LEVEL, RACINE( TS ) ) + 1 ) & ", " );
      REGIONS_PATH( ID );
      PUT_LINE( NOM_REGION( ID ) & ".moi__" );
    end;

  end	CODE_NOM_D_UNITE;
	----------------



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
      elsif  ITEM.TY = DN_TYPE_DECL  then								--| type acces a des taches (LRM 9.4)
        ID := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, ITEM ) ) );
        if  ID /= TREE_VOID  and then  ID.TY = DN_ACCESS
	  and then  CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, ID ) )
        then
	return  TRUE;
        end if;
      elsif  ITEM.TY = DN_PACKAGE_DECL  then								--| un paquetage n'est pas un maitre : ses
        if  D( AS_HEADER, ITEM ) /= TREE_VOID  and then  D( AS_HEADER, ITEM ).TY = DN_PACKAGE_SPEC		--| taches dependent de la region
	  and then  ( DECLARE_DES_TACHES( D( AS_DECL_S1, D( AS_HEADER, ITEM ) ) )
		    or else  DECLARE_DES_TACHES( D( AS_DECL_S2, D( AS_HEADER, ITEM ) ) ) )
        then
	return  TRUE;
        end if;
      elsif  ITEM.TY = DN_PACKAGE_BODY  then
        if  D( AS_BODY, ITEM ).TY = DN_BLOCK_BODY
	  and then  DECLARE_DES_TACHES( D( AS_ITEM_S, D( AS_BODY, ITEM ) ) )
        then
	return  TRUE;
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
    REGIONS( NB_REGIONS ) := ( CLE => BLOCK_BODY, NIVEAU => CODI.CUR_LEVEL, PAQUET => IS_PACK_BODY,
			       PACK_ID => TREE_VOID, LISTE => 0, CTX => 0 );
    if  IS_PACK_BODY  and then  CODI.ENCLOSING_BODY /= TREE_VOID  and then  CODI.ENCLOSING_BODY.TY = DN_PACKAGE_BODY  then
      REGIONS( NB_REGIONS ).PACK_ID := D( SM_FIRST, D( AS_SOURCE_NAME, CODI.ENCLOSING_BODY ) );
    end if;

    MAITRE := not IS_PACK_BODY										--| LRM 9.4 : bloc ou sous-programme dont
	    and then  BLOCK_BODY /= CORPS_EN_COURS							--| dependent des taches ; le corps d'une
	    and then  CODI.ENCLOSING_BODY /= TREE_VOID							--| tache attend les siennes dans ACHEVER
	    and then  DECLARE_DES_TACHES( D( AS_ITEM_S, BLOCK_BODY ) );
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| lot E5 : corps de tache : la tache qui
      PUT_LINE( "VAR moi__, " & CODI.T_ADR );								--| l'execute, pour CODE_NOM_D_UNITE
      PUT_LINE( tab & "LI" & tab & "0" );
      CODI.APPEL_NOYAU( "MOI" );
      PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", moi__" );
    end if;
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
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| corps de tache : son activation est finie
      PUT_LINE( tab & "LI" & tab & "1" );								--| (LRM 9.3(2)), avant celle des taches qu'il
      CODI.APPEL_NOYAU( "FIN_D_ACTIVATION" );								--| declare : lot E5
    end if;
    for  K in 1 .. NB_DIFFERES  loop									--| les paquetages sans corps de cette partie
      if  DIFFERE_REGION( K ) = NB_REGIONS  then							--| declarative, dans l'ordre
        PUT( tab & "LVA" & tab );
        CELLULE_DE_PAQUETAGE( DIFFERE_PAQUET( K ) );
        CODI.APPEL_NOYAU( "ACTIVER" );
      end if;
    end loop;
    while  NB_DIFFERES > 0  and then  DIFFERE_REGION( NB_DIFFERES ) >= NB_REGIONS  loop
      NB_DIFFERES := NB_DIFFERES - 1;
    end loop;
    if  REGIONS( NB_REGIONS ).PAQUET  then								--| corps de paquetage : les taches de sa
      declare											--| specification et les siennes
        I	: NATURAL	:= RANG_DU_PAQUETAGE( REGIONS( NB_REGIONS ).PACK_ID );
      begin
        if  I /= 0  then
	PUT( tab & "LVA" & tab );
	CELLULE_DE_PAQUETAGE( I );
	CODI.APPEL_NOYAU( "ACTIVER" );
        end if;
      end;
    elsif  REGIONS( NB_REGIONS ).LISTE /= 0  then
      PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", act__"
		& LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) );
      CODI.APPEL_NOYAU( "ACTIVER" );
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



			-----------
  procedure		FIN_DE_SPEC	( PACK_ID, PACKAGE_SPEC :TREE )					--| fin de la specification d'un paquetage :
  is			-----------								--| sans corps exige, ses taches sont activees
    I	: NATURAL	:= RANG_DU_PAQUETAGE( PACK_ID );							--| ici (LRM 9.3(2))

    function	CORPS_DANS_LA_REGION				return BOOLEAN			--| lot E5 : un corps, meme facultatif, suit dans
    is											--| la meme partie declarative : c'est a son
      ITEM_S	: SEQ_TYPE;									--| BEGIN que les taches sont activees
      ITEM	: TREE;
    begin
      if  NB_REGIONS = 0  or else  D( XD_REGION, PACK_ID ).TY = DN_PACKAGE_ID  then			--| paquetage de bibliotheque, ou emboite dans
        return  FALSE;										--| une specification
      end if;
      ITEM_S := LIST( D( AS_ITEM_S, REGIONS( NB_REGIONS ).CLE ) );
      while  not IS_EMPTY( ITEM_S )  loop
        POP( ITEM_S, ITEM );
        if  ITEM.TY = DN_PACKAGE_BODY  and then  D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ) = PACK_ID
	  and then  D( AS_BODY, ITEM ).TY = DN_BLOCK_BODY
        then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    end	CORPS_DANS_LA_REGION;

  begin
    if  I /= 0  and then  PACKAGE_SPEC /= TREE_VOID  and then  PACKAGE_SPEC.TY = DN_PACKAGE_SPEC
        and then  not CORPS_DANS_LA_REGION
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, PACKAGE_SPEC ) )				--| la regle du lot 111 (LRM 7.1)
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, PACKAGE_SPEC ) )
    then
      if  NB_REGIONS > 0  and then  D( XD_REGION, PACK_ID ).TY /= DN_PACKAGE_ID  then			--| lot E5 : dans une partie declarative, a la
        if  NB_DIFFERES = MAX_DIFFERES  then								--| fin de celle-ci (LRM 9.3(2))
	CODI.TROU( "TACHES.FIN_DE_SPEC : trop de paquetages sans corps", PACK_ID );
        end if;
        NB_DIFFERES := NB_DIFFERES + 1;
        DIFFERE_REGION( NB_DIFFERES ) := NB_REGIONS;
        DIFFERE_PAQUET( NB_DIFFERES ) := I;
      else
        PUT( tab & "LVA" & tab );
        CELLULE_DE_PAQUETAGE( I );
        CODI.APPEL_NOYAU( "ACTIVER" );
      end if;
    end if;

  end	FIN_DE_SPEC;
	-----------


			--------------
  procedure		NOUVELLE_UNITE									--| debut d'une unite de compilation
  is			--------------
  begin
    NB_PAQUETAGES  := 0;
    NB_REGIONS     := 0;
    NB_ACCEPTS     := 0;
    BASE_ACCEPTS   := 0;
    NB_DIFFERES    := 0;
    CODI.OUBLIER_BLOCS_D_ACCEPT;
    OBJET_EN_COURS := TREE_VOID;
    ALLOCATEUR     := 0;
    CORPS_EN_COURS := TREE_VOID;

  end	NOUVELLE_UNITE;
	--------------


			---------------
  procedure		CODE_TYPE_ACCES	( TYPE_ID :TREE )							--| type acces dont le designe contient des
  is			---------------								--| taches : son maitre est releve ici
    TS	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_ID ) );
    NOM	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, TYPE_ID ) ) );
    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    if  TS = TREE_VOID  or else  TS.TY /= DN_ACCESS  or else  D( XD_SOURCE_NAME, TS ) /= TYPE_ID
        or else  not CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, TS ) )
        or else  not CODI.NOYAU_PRESENT
    then
      return;
    end if;
    DI( CD_LEVEL, TS, INTEGER( CODI.CUR_LEVEL ) );
    PUT_LINE( "VAR " & NOM & "__mtr, " & CODI.T_ADR );
    PUT_LINE( "VAR " & NOM & "__niv, " & CODI.T_MOT );
    PUT_LINE( tab & "LI" & tab & "0" );
    CODI.APPEL_NOYAU( "MOI" );
    PUT_LINE( tab & "S" & CODI.T_ADR & tab & LVL & ", " & NOM & "__mtr" );
    PUT_LINE( tab & "LI" & tab & "0" );
    CODI.APPEL_NOYAU( "NIVEAU_DE_MAITRE" );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & NOM & "__niv" );

  end	CODE_TYPE_ACCES;
	---------------


			------------------
  procedure		DEBUT_D_ALLOCATEUR	( ALLOCATOR :TREE )						--| allocateur d'un objet a taches
  is			------------------
    TA	: TREE	:= CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ALLOCATOR ) );
  begin
    while  TA.TY = DN_CONSTRAINED_ACCESS  loop
      TA := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TA ) );
    end loop;
    while  D( SM_DERIVED, TA ) /= TREE_VOID  and then  D( SM_DERIVED, TA ) /= TREE_NIL			--| type derive : le maitre est celui du
	   and then  CODI.FULL_TYPE_VIEW( D( SM_DERIVED, TA ) ).TY = DN_ACCESS				--| type parent (LRM 9.4)
    loop
      TA := CODI.FULL_TYPE_VIEW( D( SM_DERIVED, TA ) );
    end loop;
    if  ALLOCATEUR /= 0  then
      CODI.TROU( "allocateurs de taches emboites", ALLOCATOR );
    end if;
    ALLOCATEUR   := NEW_LABEL;
    NIVEAU_ALLOC := CODI.CUR_LEVEL;
    TYPE_ALLOC   := TA;
    PUT_LINE( "VAR alc__" & LABEL_STR( ALLOCATEUR ) & ", " & CODI.T_ADR );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( NIVEAU_ALLOC ) & ", alc__" & LABEL_STR( ALLOCATEUR ) );

  end	DEBUT_D_ALLOCATEUR;
	------------------


			----------------
  procedure		FIN_D_ALLOCATEUR	( ALLOCATOR :TREE )						--| l'acces est sur la pile
  is			----------------
    TD	: TREE	:= CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, ALLOCATOR ) );
  begin
    if  TD.TY = DN_TASK_SPEC  then									--| new T, T type tache : la cellule designee
      declare											--| recoit la tache
        TMP	:constant STRING	:= "alt__" & NEW_LABEL;
      begin
        PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "S" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & TMP );
        EMPILER_NOUVELLE_TACHE( TD );
        PUT_LINE( tab & "SI" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & TMP & ", 0" );
      end;
    end if;
    PUT_LINE( tab & "LVA" & tab & IMAGE( NIVEAU_ALLOC ) & ", alc__" & LABEL_STR( ALLOCATEUR ) );		--| LRM 9.3(6) : activees aussitot
    CODI.APPEL_NOYAU( "ACTIVER" );
    ALLOCATEUR := 0;

  end	FIN_D_ALLOCATEUR;
	----------------



			-- 3. RENDEZ-VOUS


			-------------
  procedure		EMPILER_TACHE	( NOM :TREE )							--| la valeur de la tache que nomme NOM ; un
  is			-------------								--| acces a une tache est suivi (LRM 4.1(10))
    T	: TREE;
  begin
    EXPRESSIONS.CODE_EXP( NOM );
    if  NOM.TY in CLASS_NAME_EXP  or else  NOM.TY = DN_USED_OBJECT_ID  then				--| lot E5 : un DN_USED_NAME_ID (le nom de l'unite
												--| dans son corps) n'a pas de SM_EXP_TYPE
      T := D( SM_EXP_TYPE, NOM );
      if  T /= TREE_VOID  and then  T /= TREE_NIL  then
        T := CODI.FULL_TYPE_VIEW( T );
        if  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS  then
	PUT_LINE( tab & "DUP" );									--| acces nul : CONSTRAINT_ERROR
	PUT_LINE( tab & "LI" & tab & "0" );
	PUT_LINE( tab & "CEQ" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "LA" & tab & "-1, 0" );
        end if;
      end if;
    end if;

  end	EMPILER_TACHE;
	-------------


			---------------------
  procedure		EMPILER_TACHE_DU_NOM	( NOM_D_ENTREE :TREE )					--| la tache que designe un nom d'entree :
  is			--------------------							--| E, T.E, E (I), T.E (I)
    NOM		: TREE	:= NOM_D_ENTREE;
  begin
    if  NOM.TY = DN_INDEXED  then
      NOM := D( AS_NAME, NOM );
    end if;
    if  NOM.TY = DN_SELECTED
        and then  not ( D( AS_NAME, NOM ).TY in CLASS_DESIGNATOR
		    and then  D( SM_DEFN, D( AS_NAME, NOM ) ).TY not in CLASS_OBJECT_NAME )
    then
      EMPILER_TACHE( D( AS_NAME, NOM ) );								--| T.E : la valeur de T
    else												--| E, ou TYPE.E : la tache dont le corps englobe
      declare											--| le nom, qui n'est pas toujours l'appelante
        ENTRY_ID, INDICE	: TREE;									--| (lot E5 : appel depuis une tache interieure)
        PORTEUR		: TREE;
      begin
        NOMMER_L_ENTREE( NOM_D_ENTREE, ENTRY_ID, INDICE );
        PORTEUR := D( XD_REGION, ENTRY_ID );
        if  PORTEUR.TY in CLASS_TYPE_NAME  then
	CODE_NOM_D_UNITE( PORTEUR );
        else												--| tache simple : sa variable
	PUT( tab & "L" & CODI.T_ADR & tab & IMAGE( DI( CD_LEVEL, PORTEUR ) ) & ", " );
	REGIONS_PATH( PORTEUR );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, PORTEUR ) ) & "_disp" );
        end if;
      end;
    end if;

  end	EMPILER_TACHE_DU_NOM;
	--------------------


			---------------------
  procedure		EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE )					--| avant les parametres de l'appel
  is			---------------------
    NOM		: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    INDICE_D_APPEL    := TREE_VOID;
    RENOMMAGE_D_APPEL := TREE_VOID;
    if  NOM.TY = DN_INDEXED  then									--| T.E (I)
      declare
        L	: SEQ_TYPE	:= LIST( D( AS_EXP_S, NOM ) );
      begin
        POP( L, INDICE_D_APPEL );
      end;
    end if;
    EMPILER_TACHE_DU_NOM( NOM );

    NUMERO_D_APPEL := 0;
    if  INDICE_D_APPEL /= TREE_VOID  then								--| lot E5. LRM 9.5(10) : l'indice de la famille
      declare											--| est evalue avant les parametres
        ENTRY_ID, INDICE	: TREE;
      begin
        NOMMER_L_ENTREE( D( AS_NAME, ENTRY_CALL ), ENTRY_ID, INDICE );
        NUMERO_D_APPEL := NEW_LABEL;
        PUT_LINE( "VAR nmr__" & LABEL_STR( NUMERO_D_APPEL ) & ", " & CODI.T_MOT );
        EMPILER_NUMERO( ENTRY_ID, INDICE );
        PUT_LINE( tab & "S" & CODI.T_MOT & tab & IMAGE( CODI.CUR_LEVEL ) & ", nmr__" & LABEL_STR( NUMERO_D_APPEL ) );
      end;
    end if;

  end	EMPILER_TACHE_APPELEE;
	---------------------


			--| Lot E5. Procedure qui renomme une entree (LRM 8.5) : procedure P renames T.E (I);
			--| La tache et l'indice sont evalues a l'elaboration du renommage, et ranges dans deux
			--| cellules du cadre : ren__<n>_tsk, ren__<n>_num, <n> etant l'etiquette de P.


			------------------
  function		RENOMMAGE_D_ENTREE	( DEFN :TREE )				return TREE		--| la procedure qui renomme directement une
  is			------------------							--| entree, en suivant les renommages depuis
    R		: TREE	:= DEFN;									--| DEFN ; TREE_VOID sinon
    UD, NOM	: TREE;
  begin
    loop
      if  R.TY not in CLASS_SUBPROG_NAME  then
        return  TREE_VOID;
      end if;
      UD := D( SM_UNIT_DESC, R );
      if  UD = TREE_VOID  or else  UD = TREE_NIL  or else  UD.TY /= DN_RENAMES_UNIT  then
        return  TREE_VOID;
      end if;
      NOM := D( AS_NAME, UD );
      if  NOM.TY = DN_INDEXED  then
        NOM := D( AS_NAME, NOM );
      end if;
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_DESIGNATOR, NOM );
      end loop;
      if  NOM.TY not in CLASS_DESIGNATOR  then
        return  TREE_VOID;
      end if;
      if  D( SM_DEFN, NOM ).TY = DN_ENTRY_ID  then
        return  R;
      end if;
      R := D( SM_DEFN, NOM );
    end loop;

  end	RENOMMAGE_D_ENTREE;
	------------------


			--------------------
  procedure		CELLULE_DE_RENOMMAGE	( PROC_ID :TREE; QUOI :STRING )				--| LQ de la cellule tsk ou num de PROC_ID
  is			--------------------
    T	: CHARACTER	:= CODI.T_MOT;								--| num : un numero
  begin
    if  QUOI = "tsk"  then
      T := CODI.T_ADR;										--| tsk : la tache, un acces
    end if;
    PUT( tab & "L" & T & tab & IMAGE( DI( CD_LEVEL, PROC_ID ) - 1 ) & ", " );
    REGIONS_PATH( PROC_ID );
    PUT_LINE( "ren__" & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, PROC_ID ) ) ) & '_' & QUOI );

  end	CELLULE_DE_RENOMMAGE;
	--------------------


			-----------------------
  procedure		CODE_RENOMMAGE_D_ENTREE	( SUBPROG_ENTRY_DECL :TREE )
  is			-----------------------
    PROC_ID	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    NOM		: TREE		:= D( AS_NAME, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ENTRY_ID	: TREE;
    INDICE	: TREE;
  begin
    if  RENOMMAGE_D_ENTREE( PROC_ID ) /= PROC_ID  then							--| pas une entree, ou le renommage d'un renommage
      return;
    end if;
    declare
      CELLULE	:constant STRING	:= "ren__" & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, PROC_ID ) ) ) & '_';
    begin
      NOMMER_L_ENTREE( NOM, ENTRY_ID, INDICE );
      PUT_LINE( "VAR " & CELLULE & "tsk, " & CODI.T_ADR );
      PUT_LINE( "VAR " & CELLULE & "num, " & CODI.T_MOT );
      EMPILER_TACHE_DU_NOM( NOM );
      PUT_LINE( tab & "S" & CODI.T_ADR & tab & LVL_STR & ", " & CELLULE & "tsk" );
      EMPILER_NUMERO( ENTRY_ID, INDICE );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", " & CELLULE & "num" );
    end;

  end	CODE_RENOMMAGE_D_ENTREE;
	-----------------------


			----------------------
  procedure		EMPILER_TACHE_RENOMMEE	( PROC_ID :TREE )					--| avant les parametres de l'appel de PROC_ID
  is			----------------------
    P	: TREE	:= RENOMMAGE_D_ENTREE( PROC_ID );
  begin
    if  P = TREE_VOID  then
      CODI.TROU( "EMPILER_TACHE_RENOMMEE : entree renommee introuvable", PROC_ID );
    end if;
    INDICE_D_APPEL    := TREE_VOID;
    NUMERO_D_APPEL    := 0;
    RENOMMAGE_D_APPEL := P;
    CELLULE_DE_RENOMMAGE( P, "tsk" );

  end	EMPILER_TACHE_RENOMMEE;
	----------------------


			--------------
  procedure		APPELER_ENTREE	( ENTRY_ID :TREE )						--| a la place du CALL : les parametres sont
  is			--------------								--| empiles, sur la valeur de la tache
    N		:constant NATURAL	:= NOMBRE_DE_FORMELS( ENTRY_ID );
    NUM		:constant STRING	:= NEW_LABEL;
    BORNE		:constant BOOLEAN	:= APPEL_BORNE;
    DELAI		: TREE		:= DELAI_D_APPEL;
    INDICE	: TREE		:= INDICE_D_APPEL;
    NUMERO	:constant LABEL_TYPE	:= NUMERO_D_APPEL;
    RENOMMAGE	: TREE		:= RENOMMAGE_D_APPEL;
    HORS		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );						--| niveau de l'instruction
  begin
    APPEL_BORNE       := FALSE;									--| ne valent que pour cet appel
    NUMERO_D_APPEL    := 0;
    RENOMMAGE_D_APPEL := TREE_VOID;
    if  BORNE  then
      PUT_LINE( "VAR rdv__" & NUM & ", " & CODI.T_MOT );						--| l'appel a-t-il ete accepte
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
    if  RENOMMAGE /= TREE_VOID  then									--| ENTREE
      CELLULE_DE_RENOMMAGE( RENOMMAGE, "num" );
    elsif  NUMERO /= 0  then
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & HORS & ", nmr__" & LABEL_STR( NUMERO ) );
    else
      EMPILER_NUMERO( ENTRY_ID, INDICE );
    end if;
    PUT_LINE( tab & "L" & CODI.T_ADR & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & IMAGE( CODI.STACK_ELEMENT_SIZE * ( N + 1 ) ) );	--| la tache, sous les parametres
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
    PUT_LINE( "VAR slc__" & N_STR & ", " & CODI.T_MOT );
    PUT_LINE( "VAR sla__" & N_STR & ", " & CODI.T_ADR );
    PUT_LINE( "VAR sld__" & N_STR & ", " & CODI.T_MOT );
    PUT_LINE( "VAR slr__" & N_STR & ", " & CODI.T_MOT );
    PUT_LINE( "VAR slt__" & N_STR & ", " & CODI.T_MOT );
    PUT_LINE( tab & "LI" & tab & "0" );									--| pas de DELAY ouvert pour l'instant
    CODI.APPEL_NOYAU( "SANS_DELAI" );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & DELAI );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & RANG_DELAI );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & TERMINAISON );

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
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & DELAI );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BF" & tab & SUIVANTE & 'd' );
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & DELAI );
	  PUT_LINE( tab & "LI" & tab & IMAGE( RANG ) );
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & RANG_DELAI );
	  PUT_LINE( tab & "BRA" & tab & SUIVANTE );
	  PUT_LINE( SUIVANTE & "d:" );
	  PUT_LINE( tab & "DROP" );
	else												--| terminate
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( tab & "S" & CODI.T_MOT & tab & TERMINAISON );
	end if;
	PUT_LINE( SUIVANTE & ':' );
        end;
      end if;
    end loop;

				--| 2. TASKING.SELECTIONNER( DELAI, TERMINAISON, CHOISIE, PARAMETRES )
    PUT_LINE( tab & "LVA" & tab & ADRESSE );
    PUT_LINE( tab & "LVA" & tab & CHOISIE );
    PUT_LINE( tab & "L" & CODI.T_MOT & tab & TERMINAISON );
    if  A_ELSE  then
      PUT_LINE( tab & "LI" & tab & "0" );								--| else : ne pas attendre
    else
      PUT_LINE( tab & "L" & CODI.T_MOT & tab & DELAI );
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
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & RANG_DELAI );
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
      EMPILER_TACHE( NOM );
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

    PUT_LINE( "VAR " & ADR & ", " & CODI.T_ADR );
    if  ADA_ACCEPT = ACCEPT_PRIS  then									--| alternative d'un select : l'appel est pris
      ACCEPT_PRIS := TREE_VOID;
      PUT_LINE( tab & "L" & CODI.T_ADR & tab & LVL_STR & ", sla__" & LABEL_STR( CELLULE_PRISE ) );
      PUT_LINE( tab & "S" & CODI.T_ADR & tab & LVL_STR & ", " & ADR );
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
      PUT_LINE( tab & "LI" & CODI.T_MOT & tab & LVL_STR & ", " & ADR & ", -" & IMAGE( CODI.STACK_ELEMENT_SIZE * K ) );	--| valeurs des IN scalaires, adresses sinon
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
      SYMBOLIQUE.PARAMETRES( D( AS_PARAM_S, D( SM_SPEC, ENTRY_ID ) ) );						--| lot 7 bis
    end if;
    PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );

    NB_ACCEPTS := NB_ACCEPTS + 1;
    NIVEAU_ACCEPT( NB_ACCEPTS ) := CODI.CUR_LEVEL;
    FIN_ACCEPT( NB_ACCEPTS )    := NEW_LABEL;
    NUM_ACCEPT( NB_ACCEPTS )    := NUM;
    BLOCS_OUVERTS( NB_ACCEPTS ) := 0;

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
    return  NB_ACCEPTS > BASE_ACCEPTS									--| pas dans un sous-programme declare par
	    and then  CODI.ENCLOSING_BODY.TY = DN_TASK_BODY;						--| un bloc du corps de l'accept
  end	DANS_UN_ACCEPT;
	--------------


			-------------
  procedure		DEBUT_DE_BLOC	( BLOCK_ID :TREE )						--| lot E5
  is			-------------
    P	: STRING( 1 .. 96 );
    L	: NATURAL	:= 0;
  begin
    if  NB_ACCEPTS = BASE_ACCEPTS  then
      return;
    end if;
    if  BLOCS_OUVERTS( NB_ACCEPTS ) = 0  then								--| directement dans le corps de l'accept
      for  K in reverse BASE_ACCEPTS + 1 .. NB_ACCEPTS  loop						--| et de ceux qui l'emboitent sans bloc
        exit when  BLOCS_OUVERTS( K ) /= 0;
        declare
	NOM	:constant STRING	:= "ACCEPT__" & LABEL_STR( NUM_ACCEPT( K ) ) & '.';
        begin
	if  NOM'LENGTH + L > P'LENGTH  then
	  CODI.TROU( "TACHES.DEBUT_DE_BLOC : trop d'accept emboites", BLOCK_ID );
	end if;
	P( NOM'LENGTH + 1 .. NOM'LENGTH + L ) := P( 1 .. L );
	P( 1 .. NOM'LENGTH ) := NOM;
	L := L + NOM'LENGTH;
        end;
      end loop;
      CODI.NOTER_BLOC_D_ACCEPT( BLOCK_ID, P( 1 .. L ) );
    end if;
    BLOCS_OUVERTS( NB_ACCEPTS ) := BLOCS_OUVERTS( NB_ACCEPTS ) + 1;

  end	DEBUT_DE_BLOC;
	-------------


			-----------
  procedure		FIN_DE_BLOC
  is			-----------
  begin
    if  NB_ACCEPTS > BASE_ACCEPTS  then
      BLOCS_OUVERTS( NB_ACCEPTS ) := BLOCS_OUVERTS( NB_ACCEPTS ) - 1;
    end if;

  end	FIN_DE_BLOC;
	-----------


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
    if  NOM.TY = DN_ATTRIBUTE  then									--| lot E5 : T'BASE
      if  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, NOM ) ) ) = "BASE"  then
        return  TYPE_TACHE_DE( D( AS_NAME, NOM ) );
      end if;
      return  TREE_VOID;
    end if;
    if  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY in CLASS_TYPE_NAME  then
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
    return  RACINE( TS );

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
    if  NOM_ATTR = "ADDRESS"  then									--| lot E5 : T'ADDRESS, T unite tache (LRM 13.7.2)
      return  D( AS_NAME, ATTRIBUTE ).TY in CLASS_DESIGNATOR
	      and then  D( SM_DEFN, D( AS_NAME, ATTRIBUTE ) ).TY in CLASS_TYPE_NAME
	      and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;
    end if;
    return  ( NOM_ATTR = "STORAGE_SIZE"  or else  NOM_ATTR = "SIZE" )					--| T'SIZE, X'SIZE : un mot
	    and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;

  end	EST_ATTRIBUT_TACHE;
	------------------


			--------------
  procedure		EMPILER_TAILLE	( TS :TREE )							--| 'STORAGE_SIZE du type tache TS : la taille
  is			--------------								--| rangee dans le patron, ou celle par defaut
    ID		: TREE		:= D( XD_SOURCE_NAME, TS );
    OK		:constant STRING	:= NEW_LABEL;
  begin
    PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
    REGIONS_PATH( ID );
    PUT_LINE( NOM_TACHE( ID ) & "__patron_disp, " & PATRON & "TAILLE" );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LI" & tab & "0" );									--| lot 5 : BT attend un booleen ; l'octet bas de
    PUT_LINE( tab & "CNE" );										--| la taille (0 pour 4096) decidait en x86-64
    PUT_LINE( tab & "BT" & tab & OK );
    PUT_LINE( tab & "DROP" );
    PUT_LINE( tab & "LI" & tab & "131072" );								--| TASKING.TAILLE_PAR_DEFAUT
    PUT_LINE( OK & ':' );

  end	EMPILER_TAILLE;
	--------------


			-----------------------
  procedure		CODE_CLAUSE_DE_LONGUEUR	( NAMED_REP :TREE )					--| for T'STORAGE_SIZE use E; (LRM 13.2)
  is			-----------------------
    ATTR		: TREE	:= D( AS_NAME, NAMED_REP );
    TS		: TREE;
    ID		: TREE;
    NOM		: TREE;
    DERIVE	: BOOLEAN	:= FALSE;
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

				--| lot 5 : un type derive partage le patron de son ancetre. Sa clause
				--| ne peut qu'agrandir la taille commune, jamais reduire celle de l'ancetre.
    NOM := D( AS_NAME, ATTR );
    if  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY in CLASS_TYPE_NAME  then
      NOM    := SPEC_PROPRE( D( SM_DEFN, NOM ) );
      DERIVE := D( SM_DERIVED, NOM ) /= TREE_VOID  and then  D( SM_DERIVED, NOM ) /= TREE_NIL;
    end if;
    if  DERIVE  then
      declare
        ASSEZ	:constant STRING	:= NEW_LABEL;
      begin
        PUT_LINE( tab & "DUP" );
        EMPILER_TAILLE( TS );
        PUT_LINE( tab & "CGE" );
        PUT_LINE( tab & "BT" & tab & ASSEZ );
        PUT_LINE( tab & "DROP" );
        EMPILER_TAILLE( TS );
        PUT_LINE( ASSEZ & ':' );
      end;
    end if;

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
      if  PRIORITE_STATIQUE( ARG ) >= 0  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_STATIQUE( ARG ) ) );
        CODI.APPEL_NOYAU( "FIXER_PRIORITE" );
      end if;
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
      EMPILER_TAILLE( TYPE_TACHE_DE( PREFIXE ) );
      return;
    end if;

    if  NOM_ATTR = "SIZE"  then										--| lot E5 : la valeur d'une tache est un mot
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
      return;
    end if;

    if  NOM_ATTR = "ADDRESS"  then									--| l'adresse d'une unite tache : celle du patron
      ADRESSE_PATRON( D( XD_SOURCE_NAME, TYPE_TACHE_DE( PREFIXE ) ) );					--| de son type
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
      if  PREFIXE.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, PREFIXE ).TY not in CLASS_OBJECT_NAME  then	--| nom du type, dans son corps
        CODE_NOM_D_UNITE( D( SM_DEFN, PREFIXE ) );
      else
        EMPILER_TACHE( PREFIXE );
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
