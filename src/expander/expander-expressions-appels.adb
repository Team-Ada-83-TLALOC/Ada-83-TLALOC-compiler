------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				------
	package body		APPELS
				------
is

	-- Appels de fonctions : lieu-resultat, operateurs predefinis, appels de
	-- sous-programmes utilisateur.

  package CODI	renames EXPANDER.UTILS;
  use CODI;



			--------------------------
  procedure		PREPARE_ARRAY_RESULT_PLACE	( CALL_NODE :TREE )
  is			--------------------------
			--| Ex-PREPARE_ARRAY_RETURN, locale de CODE_FUNCTION_CALL, HISSEE
			--| au body (segfault RETPKG1 / troncature NULL_PR, 04/08) : la
			--| preparation du lieu-resultat doit etre la MEME pour un appel
			--| PREFIXE (fonction de paquetage, CODE_SELECTED) et un appel
			--| simple (CODE_FUNCTION_CALL).  Texte transplante tel quel,
			--| FUNCTION_CALL parametre en CALL_NODE.
    ANON	:constant STRING	:= ANONYMOUS_NAME_AT( CALL_NODE );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    RES_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, CALL_NODE ) );
    N		: NATURAL		:= 0;						--| lot 35 (dette D6) : dimensions
  begin
      if  RES_TYPE.TY = DN_ARRAY  or else  RES_TYPE.TY = DN_CONSTRAINED_ARRAY  then	--| du resultat ; bloc info a la
        declare									--| disposition des types (dimension
	IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| interieure d'abord)
	IDX	: TREE;
        begin
	while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  N := N + 1;
	end loop;
        end;
      end if;
      if  N = 0  then
        N := 1;
      end if;
      PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
      PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
      PUT_LINE( "namespace " & ANON & "_info" );
      PUT_LINE( "  VAR SIZ__, D" );
      PUT_LINE( "  VAR _COMP_SIZ, D" );
      PUT_LINE( "  VAR _FST_" & IMAGE( N ) & ", D" );
      PUT_LINE( "  VAR _LST_" & IMAGE( N ) & ", D" );
      for  K  in reverse  1 .. N - 1  loop
        PUT_LINE( "  VAR _SIZ_" & IMAGE( K ) & ", D" );
        PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
        PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
      end loop;
      PUT_LINE( "end namespace" );

      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_info.SIZ__" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );
    -- Empiler l'adresse du doublet comme result__ofs (dernier PRM)
      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );

  end	PREPARE_ARRAY_RESULT_PLACE;
	--------------------------


			-----------------
  function		ORIGINE_SI_DERIVE		( FUNC_DEF :TREE )	return TREE
  is			-----------------
			--| Lot 59 : l'appel d'une fonction DERIVEE execute le corps du PARENT
			--| (SUBPROGRAM_ORIGIN, lot 11) : le lieu-resultat suit le protocole du
			--| parent.  TYPE T IS NEW PARENT (5 .. 7), PARENT non contraint : le
			--| derive rend T (contraint), mais le corps du parent ecrit ses bornes
			--| dans l'info du doublet-resultat -- qui etait le PATRON de T, ecrase
			--| (T'FIRST = 2 apres l'appel, c34005a).  Autres fonctions : inchange.
  begin
    if  FUNC_DEF /= TREE_VOID
      and then  D( SM_UNIT_DESC, FUNC_DEF ) /= TREE_VOID
      and then  D( SM_UNIT_DESC, FUNC_DEF ).TY = DN_DERIVED_SUBPROG
    then
      return  CODI.SUBPROGRAM_ORIGIN( FUNC_DEF );
    end if;
    return  FUNC_DEF;
  end	ORIGINE_SI_DERIVE;
	-----------------

			-----------------------------
  procedure		PREPARE_FUNCTION_RESULT_PLACE	( FUNC_DEF, CALL_NODE :TREE )
  is			-----------------------------
			--| Regle unique du lieu-resultat (segfault RETPKG1 + troncature
			--| NULL_PR du bootstrappe, 04/08) : la branche DN_FUNCTION_ID de
			--| CODE_SELECTED empilait LI 0 INCONDITIONNELLEMENT -- protocole
			--| scalaire -- quel que soit le resultat ; pour un COMPOSITE, le
			--| SIq du callee ecrivait A TRAVERS ce zero (crash net) ou a
			--| travers un residu de pile (corruption SILENCIEUSE :
			--| LEX.TOKEN_STRING prefixe depuis PAR_PHASE -> NULL_PR).
			--| Quatrieme occurrence du motif "preparation dupliquee ici,
			--| absente la" : le dispatch de CODE_FUNCTION_CALL
			--| (DN_USED_NAME_ID) est transplante tel quel et PARTAGE par les
			--| deux sites.  CONTEXT=TREE_VOID + resultat composite : ne peut
			--| plus passer silencieusement (ANONYMOUS_NAME_AT aboiera).
    FUNC_SPEC	: TREE	:= D( SM_SPEC, ORIGINE_SI_DERIVE( FUNC_DEF ) );
    RET_NAME	: TREE	:= D( AS_NAME, FUNC_SPEC );	 -- nom du type de retour (DN_FUNCTION_SPEC)
    RET_TS	: TREE	:= TREE_VOID;

		----------------
    function	RESULT_ANON_NAME	return STRING
    is		----------------
			--| OPDEF_TEST 7-8 / segfaults 0x45825b puis temoin : la position
			--| d'une expression INFIXE = celle de son operande GAUCHE (meme
			--| LX_SRCPOS sur le DN_USED_OP -- verifie au FINC du temoin :
			--| doublet-resultat ANON_57_8 = agregat gauche ANON_57_8). Aucun
			--| nommage positionnel ne peut les separer : suffixe par le
			--| generateur d'etiquettes (deterministe) pour les SEULS
			--| lieux-resultat d'appels d'operateurs -- ANON_l_c_L<n>. Les
			--| appels non-operateurs gardent leur nom a l'octet pres.
    begin
      if  D( AS_NAME, CALL_NODE ).TY = DN_USED_OP  then
	return ANONYMOUS_NAME_AT( CALL_NODE ) & '_' & NEW_LABEL;
      else
	return ANONYMOUS_NAME_AT( CALL_NODE );
      end if;

    end	RESULT_ANON_NAME;
	----------------

  begin
        -- Resoudre le type de retour jusqu'au TYPE_SPEC effectif
        if  RET_NAME /= TREE_VOID  then
	RET_TS := D( SM_TYPE_SPEC, D( SM_DEFN, CODI.LAST_OF_SELECTED( RET_NAME ) ) );
	RET_TS := CODI.VUE_COMPLETE( RET_TS );

	if  RET_TS.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	  RET_TS := D( SM_BASE_TYPE, RET_TS );							-- (meme taille : layout additif ;
	end if;										--  symboles .size/.use__info de la base)
        end if;

        if  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( RET_TS )  then
	-- Option B, etape 3 : resultat record DYNAMIQUE -- l'appele alloue l'objet
	-- sur sa co-pile (gardee : UNLINK) et range son adresse dans data_ptr.
	declare
	  ANON_STR	: constant STRING	:= RESULT_ANON_NAME;
	  LVL_STR		: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	begin
	  PUT_LINE( "VAR" & tab & ANON_STR & "_disp, " & CODI.T_ADR );
	  PUT_LINE( "VAR" & tab & ANON_STR & "__u, " & CODI.T_ADR );
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON_STR & "_disp" );
	end;

        elsif  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_RECORD  then
	-- Allouer un doublet anonyme avec son espace donnees, empiler son adresse comme result__ofs
	declare
	  ANON_STR	: constant STRING	:= RESULT_ANON_NAME;
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, RET_TS );
	  TN_STR		: constant STRING	:= TYPE_INFO_STR( RET_TS );
	  LVL_STR		: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	begin
	  PUT_LINE( "VAR" & tab & ANON_STR & "_disp, " & CODI.T_ADR );
	  PUT_LINE( "VAR" & tab & ANON_STR & "__u, " & CODI.T_ADR );
	  PUT( "VAR" & tab & ANON_STR & "__dat, " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TN_STR & ".size" );

	  -- Initialiser data_ptr -> adresse des donnees brutes
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON_STR & "__dat" );
	  PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON_STR & "_disp" );

	  -- Initialiser use_info_ptr
	  PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, RET_TS ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TN_STR & ".use__info" );
	  PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON_STR & "__u" );

	  -- Empiler l'adresse du doublet comme result__ofs pour la fonction
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON_STR & "_disp" );
	  if  CODI.DEBUG  then PUT( tab50 & "; doublet resultat record anonyme" ); end if;
	  NEW_LINE;
	end;

        elsif  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_ARRAY  then
	PREPARE_ARRAY_RESULT_PLACE( CALL_NODE );

        elsif  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_CONSTRAINED_ARRAY  then
	  declare
	    ANON_STR	: constant STRING	:= RESULT_ANON_NAME;
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, RET_TS );
	    TN_STR	: constant STRING	:= TYPE_INFO_STR( RET_TS );
	    TYPE_LVL	: constant STRING	:= IMAGE( DI( CD_LEVEL, RET_TS ) );
	    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );

	  begin
	    PUT_LINE( "VAR" & tab & ANON_STR & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_STR & "__u, " & CODI.T_ADR );

	    -- info du doublet := info du TYPE (bornes deja elaborees)
	    PUT( tab & "LA  " & TYPE_LVL & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TN_STR & ".use__info" );
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON_STR & "__u" );

	    -- data := CO_VAR( SIZ/8 ) -- taille runtime du type
	    PUT( tab & "LD  " & TYPE_LVL & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TN_STR & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON_STR & "_disp" );

	    -- empiler l'adresse du doublet comme result__ofs
	    PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON_STR & "_disp" );
	  end;

        else
	-- Cas scalaire, array, etc. : placeholder qword nul
	PUT( tab & "LI" & tab & "0" );
	if  CODI.DEBUG  then PUT( tab50 & "; lieu resultat sur pile" ); end if;
	NEW_LINE;
        end if;

  end	PREPARE_FUNCTION_RESULT_PLACE;
	-----------------------------


				------------------
			----------------
  function		ATTRIBUT_RENOMME	( DEFN :TREE )		return TREE
  is			----------------
	--| Lot 67 : l'attribut que renomme DEFN, a travers une chaine de renames
	--| (sous-programme formel remplace, 12.3.6) ; TREE_VOID sinon.
    R	: TREE	:= DEFN;
    UD	: TREE;
    NOM	: TREE;
  begin
    loop
      if  R.TY not in CLASS_SUBPROG_NAME  then
        return TREE_VOID;
      end if;
      UD := D( SM_UNIT_DESC, R );
      if  UD = TREE_VOID  or else  UD = TREE_NIL  or else  UD.TY /= DN_RENAMES_UNIT  then
        return TREE_VOID;
      end if;
      NOM := D( AS_NAME, UD );
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_DESIGNATOR, NOM );
      end loop;
      if  NOM.TY = DN_ATTRIBUTE  then
        return NOM;
      end if;
      R := D( SM_DEFN, NOM );
    end loop;
  end	ATTRIBUT_RENOMME;
	----------------


  procedure			CODE_FUNCTION_CALL		( FUNCTION_CALL :TREE )
  is				------------------
    NAME		: TREE		:= D( AS_NAME,		FUNCTION_CALL );
    PARAMS	: TREE		:= D( SM_NORMALIZED_PARAM_S,  FUNCTION_CALL );

		------------------------
    procedure	CODE_DN_BLTN_OPERATOR_ID
    is
      DEFN		: TREE		:= D( SM_DEFN,		NAME );
    begin
      if  DEFN.TY in CLASS_SUBPROG_NAME  and then  SUBPROGRAM_ORIGIN( DEFN ).TY = DN_BLTN_OPERATOR_ID  then	--| lot 64 : renommage d'un predefini (sous-programme
        DEFN := SUBPROGRAM_ORIGIN( DEFN );								--| formel d'une instance) : l'operateur de l'origine
      end if;
      if  DEFN.TY = DN_BLTN_OPERATOR_ID  or  DEFN.TY = DN_OPERATOR_ID  then
      declare
        OP_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
        PRM_S		: SEQ_TYPE	:= LIST( PARAMS );
        PRM_1, PRM_2	: TREE;
        RES_TYPE		: TREE		:= D( SM_EXP_TYPE, FUNCTION_CALL );
        IS_FLOAT		: BOOLEAN		:= RES_TYPE.TY = DN_FLOAT  or  RES_TYPE.TY = DN_UNIVERSAL_REAL;


		---------------------------
        function	OPERANDE_ENTIER_UNIVERSEL	( PRM :TREE )	return BOOLEAN
        is		---------------------------
	--| Lot 47 : operande entier d'un "*" ou d'un "/" universal_real (LRM 4.10) ; son type
	--| est universal_integer (ou un entier, si le frontal l'a resolu ainsi).
	  T	: TREE	:= D( SM_EXP_TYPE, PRM );
        begin
	return ( OP_STR = """*"""  or else  OP_STR = """/""" )
	  and then  RES_TYPE /= TREE_VOID  and then  RES_TYPE.TY = DN_UNIVERSAL_REAL
	  and then  T /= TREE_VOID
	  and then  ( T.TY = DN_UNIVERSAL_INTEGER  or else  T.TY = DN_INTEGER );
        end	OPERANDE_ENTIER_UNIVERSEL;
		---------------------------


		---------------------------
        function	RESULTAT_SEUL_REPRESENTABLE	return BOOLEAN
        is		---------------------------
	--| Lot 2 bis : expression entiere STATIQUE dont le resultat tient dans le type de base, mais dont un
	--| operande n'y tient pas : -32768 (operande 32768) pour type T is range -32768 .. 32767.  Converti
	--| avant l'operation (LRM 4.6(15)), l'operande levait CONSTRAINT_ERROR ; LRM 11.6(6) admet de rendre
	--| le resultat mathematique exact, c'est ce que l'on fait, comme les autres compilateurs.
	  PRMS	: SEQ_TYPE	:= PRM_S;
	  PRM	: TREE;
	  V	: TREE		:= VALEUR_OU_VIDE( FUNCTION_CALL );
	  DEHORS	: BOOLEAN		:= FALSE;

	  function  ENTIERE  ( V :TREE )  return BOOLEAN  is						--| valeur entiere courte ou longue
	  begin
	    if  V.PT = HI  then  return  V.NOTY = DN_NUM_VAL;  end if;
	    return  V /= TREE_VOID  and then  V.TY = DN_NUM_VAL;
	  end  ENTIERE;

        begin
	if  RES_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( RES_TYPE ).TY /= DN_INTEGER  or else  not ENTIERE( V )  then
	  return  FALSE;
	end if;
	while  not IS_EMPTY( PRMS )  loop
	  POP( PRMS, PRM );
	  if  not ENTIERE( VALEUR_OU_VIDE( PRM ) )  then
	    return  FALSE;
	  end if;
	  DEHORS := DEHORS  or else  not FIXES.DANS_LE_TYPE_DE_BASE( D( SM_VALUE, PRM ), RES_TYPE );
	end loop;
	return  DEHORS  and then  FIXES.DANS_LE_TYPE_DE_BASE( V, RES_TYPE );

        exception
	when ENTIERS_EXACTS.TROP_GRAND =>  return  FALSE;							--| voie ordinaire
        end	RESULTAT_SEUL_REPRESENTABLE;
		---------------------------

      begin
        if  VALEUR_FIXE_STATIQUE( FUNCTION_CALL, RES_TYPE ) /= TREE_VOID  then				--| lot 42 : tout operateur predefini type
	CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( FUNCTION_CALL, RES_TYPE ),			--| fixe a valeur statique (le "-" unaire
			   FULL_TYPE_VIEW( RES_TYPE ) );					--| seul auparavant)
	return;
        end if;

        if  RESULTAT_SEUL_REPRESENTABLE  then								--| lot 2 bis : -32768, la valeur du frontal
	FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, FUNCTION_CALL ), RES_TYPE );
	return;
        end if;

        POP( PRM_S, PRM_1 );
        if  IS_EMPTY( PRM_S )  then

	-- NOT composite (lot D3) : router vers CODE_COMPOSITE_OPERATOR
	-- AVANT CODE_EXP (PRM_2 := PRM_1, ignore par la branche NOT).
	if  OP_STR = """NOT"""  then
	  declare
	    PRM1_TYPE : TREE := D( SM_EXP_TYPE, PRM_1 );
	  begin
	    if  PRM1_TYPE /= TREE_VOID
	      and then ( PRM1_TYPE.TY = DN_ARRAY  or  PRM1_TYPE.TY = DN_CONSTRAINED_ARRAY )
	    then
	      COMPOSITES.CODE_COMPOSITE_OPERATOR( OP_STR, PRM_1, PRM_1, PRM1_TYPE );
	      return;
	    end if;
	  end;
	end if;

	CODE_EXP( PRM_1 );
	goto UNARY;
        end if;

        POP( PRM_S, PRM_2 );


       ------------------------------------------------------------
        -- F-A : garde anti-trou-silencieux FIXED * FIXED, FIXED / FIXED
        --
        -- LRM 4.5.5 : FIX*FIX et FIX/FIX rendent universal_fixed, qui ne
        -- peut etre consomme que sous CONVERSION EXPLICITE ( T(X*Y) ).
        -- Le pilotage de ces deux operateurs appartient donc a
        -- CODE_CONVERSION (cible DN_FIXED), seul detenteur du SMALL cible
        -- (dump F-0, Q1 : le DN_FUNCTION_CALL ne porte PAS de SM_EXP_TYPE,
        -- sem ne materialise pas universal_fixed -- RES_TYPE = TREE_VOID).
        --
        -- Atteindre ce point signifie donc l'un des deux cas :
        --   (a) F-D pas encore livree : la conversion n'intercepte pas
        --       encore, et la branche entiere en aval emettrait un MUL/DIV
        --       CRU sur les representations -- FAUX d'un facteur SMALL,
        --       et SILENCIEUSEMENT (piege n 53).
        --   (b) F-D livree : un X*Y fixed apparait HORS conversion, ce que
        --       le LRM interdit -- sem aurait du le rejeter.
        -- Dans les deux cas : se signaler, ne jamais corrompre en silence.
        --
        -- PORTEE (dump F-0, 9.6) : FIX*INTEGER TOMBE AUSSI ICI. Sem insere
        -- une CONVERSION IMPLICITE de l'entier vers le type fixed, donc les
        -- DEUX operandes du "*" sont DN_FIXED dans l'arbre :
        --     "*" { A : DN_FIXED(T8) ; DN_CONVERSION -> DN_FIXED(T8)
        --			  | AS_EXP: N : DN_INTEGER }
        -- C'est VOULU : si cette conversion emet son CVTIX, elle SCALE N
        -- (3 -> 48 avec SMALL 1/16) et A*N calcule rA*48 au lieu de rA*3 --
        -- FAUX d'un facteur SMALL. Le FIX*INTEGER n'est donc PAS acquis,
        -- contrairement a ce qu'on supposait avant le dump. La garde le
        -- REVELE au lieu de le laisser passer : c'est sa raison d'etre.
        -- (F-B tranchera : le cas FIX*INT doit-il elider la conversion de
        --  l'entier, ou la conserver et diviser par le SMALL ensuite ?)
        declare
	PRM1_TYPE : TREE	:= D( SM_EXP_TYPE, PRM_1 );
	PRM2_TYPE : TREE	:= D( SM_EXP_TYPE, PRM_2 );
        begin
	if  ( OP_STR = """*"""  or else  OP_STR = """/""" )
	  and then  PRM1_TYPE /= TREE_VOID
	  and then  PRM2_TYPE /= TREE_VOID
	  and then  PRM1_TYPE.TY = DN_FIXED
	  and then  PRM2_TYPE.TY = DN_FIXED
	then
	  PUT_LINE( "; CODE_DN_BLTN_OPERATOR_ID : " & OP_STR
		& " FIXED*FIXED HORS CONVERSION -- A FAIRE (pilier fixed, F-D)" );
	  raise PROGRAM_ERROR;
	end if;
        end;

        if  OP_STR = """&"""  then
				----------------------
				CONCATENATION_OPERATOR:
	declare
	  COMP_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, RES_TYPE ) ) );
	  COMP_BITS	: INTEGER		:= COMP_SIZE_BITS( COMP_TYPE );
	  COMP_BYTES	: INTEGER		:= COMP_BITS / CODI.STORAGE_UNIT;
	  LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

	  CONCAT_UID	:constant STRING	:= NEW_LABEL;
	  ANON_G		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CONCAT_UID & "_G";
	  ANON_D		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_2 ) & "_" & CONCAT_UID & "_D";
	  ANON_R		:constant STRING	:= ANONYMOUS_NAME_AT( FUNCTION_CALL ) & "_" & CONCAT_UID & "_R";

	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( RES_TYPE );

	  function  GAUCHE_EN_UN  return BOOLEAN  is						--| lot 88 : borne inferieure du resultat
	    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| sans correction : indice d'origine
	    IDX	: TREE;										--| statiquement 1, operande gauche
	    RNG	: TREE;										--| litteral chaine non vide ou
	    V	: TREE;										--| composant isole (S'FIRST)
	  begin
	    if  IS_EMPTY( IDX_S )  then  return  FALSE;  end if;
	    POP( IDX_S, IDX );
	    RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then  return  FALSE;  end if;
	    V := D( SM_VALUE, D( AS_EXP1, RNG ) );
	    if  V = TREE_VOID  or else  V.PT /= HI  or else  V.NOTY /= DN_NUM_VAL
	      or else  DI( SM_VALUE, D( AS_EXP1, RNG ) ) /= 1
	    then
	      return  FALSE;
	    end if;
	    if  PRM_1.TY = DN_STRING_LITERAL  then
	      return  PRINT_NAME( D( LX_SYMREP, PRM_1 ) )'LENGTH > 2;
	    end if;
	    return  PRM_1.TY = DN_USED_CHAR
	      or else  ( D( SM_EXP_TYPE, PRM_1 ) /= TREE_VOID
		       and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM_1 ) ).TY not in CLASS_UNCONSTRAINED_COMPOSITE
		       and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM_1 ) ).TY /= DN_CONSTRAINED_ARRAY );
	  end  GAUCHE_EN_UN;

	  procedure  CHAMP_TYPE  ( ANON, CHAMP :STRING )  is				--| lot 77 : champ de l'info de l'operande, au
	  begin									--| deplacement du type nomme par son chemin
	    PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );				--| complet (P."&" ( X, Y ) hors du paquetage
	    REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );				--| du type : c41325a)
	    PUT_LINE( TYPE_STR & CHAMP );
	  end  CHAMP_TYPE;

	begin
	  if  CODI.DEBUG  then PUT_LINE( "; CODE & concat " & TYPE_STR ); end if;

	  if  COMP_BITS = CODI.STORAGE_UNIT  then
			--| Composants d'un octet (STRING surtout) : appel HORS LIGNE de
			--| STANDARD.CONCAT_STRING (_standrd.adb), meme resultat que le
			--| developpement en ligne ci-dessous.  Environ 74 lignes de LLIR
			--| par "&" en moins : 9 365 concatenations dans TLALOC (26 novembre).
			--| Operandes evalues dans l'ordre source (gauche puis droit),
			--| empiles selon la convention fonction-tableau : descripteur
			--| resultat, puis R, puis L.
			--| Memes cellules de cadre que le developpement en ligne (meme
			--| disposition du cadre : ce3905c revele sinon un defaut latent des
			--| generiques, sensible aux deplacements dans le cadre -- voir la
			--| passation) ; _data recoit ici l'@doublet de l'operande.
	    PUT_LINE( "VAR" & tab & ANON_G & "_data, " & CODI.T_ADR );				-- @doublet gauche
	    PUT_LINE( "VAR" & tab & ANON_G & "_info, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_D & "_data, " & CODI.T_ADR );				-- @doublet droit
	    PUT_LINE( "VAR" & tab & ANON_D & "_info, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_G & "_len, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_D & "_len, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_R & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON_R & "__u, " & CODI.T_ADR );
	    PUT_LINE( "namespace " & ANON_R & "_info" );
	    PUT_LINE( "  VAR SIZ__, D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    PUT_LINE( "  VAR _FST_1, D" );
	    PUT_LINE( "  VAR _LST_1, D" );
	    PUT_LINE( "end namespace" );
	    CODE_ARRAY_OPERAND( PRM_1, ANON_G, RES_TYPE );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_data" );
	    CODE_ARRAY_OPERAND( PRM_2, ANON_D, RES_TYPE );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_data" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "__u" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );			-- descripteur resultat
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );			-- R
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );			-- L
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,CONCAT_STRING_L8" );		-- ATTENTION a ceci : changer synchro avec STANDARD
	  else
	  -- ---- Variables de travail dans la VARzone ----
	  PUT_LINE( "VAR" & tab & ANON_G & "_data, " & CODI.T_ADR );	-- data_ptr gauche
	  PUT_LINE( "VAR" & tab & ANON_G & "_info, " & CODI.T_ADR );	-- info_ptr gauche
	  PUT_LINE( "VAR" & tab & ANON_D & "_data, " & CODI.T_ADR );	-- data_ptr droit
	  PUT_LINE( "VAR" & tab & ANON_D & "_info, " & CODI.T_ADR );	-- info_ptr droit
	  PUT_LINE( "VAR" & tab & ANON_G & "_len, " & CODI.T_ADR );	-- longueur g en octets
	  PUT_LINE( "VAR" & tab & ANON_D & "_len, " & CODI.T_ADR );	-- longueur d en octets
	  -- Descripteur resultat
	  PUT_LINE( "VAR" & tab & ANON_R & "_disp, " & CODI.T_ADR );
	  PUT_LINE( "VAR" & tab & ANON_R & "__u, " & CODI.T_ADR );
	  -- Bloc info inline pour le resultat
	  PUT_LINE( "namespace " & ANON_R & "_info" );
	  PUT_LINE( "  VAR SIZ__, D" );
	  PUT_LINE( "  VAR _COMP_SIZ, D" );
	  PUT_LINE( "  VAR _FST_1, D" );
	  PUT_LINE( "  VAR _LST_1, D" );
	  PUT_LINE( "end namespace" );

	  -- ---- Operande gauche ----
	  CODE_ARRAY_OPERAND( PRM_1, ANON_G, RES_TYPE );
	  -- @doublet_g sur pile
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA  ,  0" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_data" );
	  PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_info" );

	  -- LEN_G = (LST_1 - FST_1 + 1) * COMP_BYTES
	  CHAMP_TYPE( ANON_G, ".LST_1" );
	  CHAMP_TYPE( ANON_G, ".FST_1" );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "CLAMP0" );
	  if COMP_BYTES /= 1 then
	    PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	    PUT_LINE( tab & "MUL" );
	  end if;
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_len" );

	  -- ---- Operande droit ----
	  CODE_ARRAY_OPERAND( PRM_2, ANON_D, RES_TYPE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA  ,  0" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_data" );
	  PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_info" );

	  CHAMP_TYPE( ANON_D, ".LST_1" );
	  CHAMP_TYPE( ANON_D, ".FST_1" );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "CLAMP0" );
	  if COMP_BYTES /= 1 then
	    PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	    PUT_LINE( tab & "MUL" );
	  end if;
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_len" );

	  -- ---- Allouer LEN_G + LEN_D octets sur la co-pile ----
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
	  PUT_LINE( tab & "ADD" );
	  PUT_LINE( tab & "CO_VAR" );		    -- depile taille, empile @data_res
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "_disp" );

	  -- ---- Remplir le bloc info du resultat ----
	  -- FST_1 = 1
	  PUT_LINE( tab & "LI"  & tab & "1" );
	  PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	  -- LST_1 = (LEN_G + LEN_D) / COMP_BYTES
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
	  PUT_LINE( tab & "ADD" );
	  if COMP_BYTES /= 1 then
	    PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	    PUT_LINE( tab & "DIV" );
	  end if;
	  PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	  -- COMP_SIZ en bits
	  PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	  PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._COMP_SIZ" );

-- SIZ est en bits.  Les longueurs ANON_*_len sont en octets,
-- car elles sont aussi les compteurs de BLKMOV.
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
	  PUT_LINE( tab & "ADD" );
	  if CODI.STORAGE_UNIT /= 1 then
	    PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    CODI.PRODUIT_DE_TAILLE;
	  end if;
	  CODI.CONTROLE_TAILLE;										--| lot Booch A22
	  PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info.SIZ__" );

	  -- ---- Initialiser info_ptr du descripteur resultat ----
	  PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_info.SIZ__" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "__u" );

	  -- ---- BLKMOV operande gauche -> @data_res ----
	  -- Convention BLKMOV : pile = ... @DST, LEN, @SRC  puis POP RSI, POP RCX, POP RDI
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_R & "_disp" );  -- @DST
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );  -- LEN
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );  -- @SRC
	  PUT_LINE( tab & "BLKMOV" );

	  -- ---- BLKMOV operande droit -> @data_res + LEN_G ----
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_R & "_disp" );
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );
	  PUT_LINE( tab & "ADD" );				  -- @DST + LEN_G
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len"  );  -- LEN
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );  -- @SRC
	  PUT_LINE( tab & "BLKMOV" );

	  -- ---- Laisser @doublet_r sur la pile ----
	  PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );
	  end if;

	  if  COMP_BITS /= CODI.STORAGE_UNIT  and then  not GAUCHE_EN_UN  then		--| lot 88 (LRM 4.5.3) : bornes du resultat
	    declare											--| L'FIRST .. ; R si L est nul.  Le
												--| developpement en ligne pose 1 .. N :
												--| corrige ici (le hors-ligne, octets,
												--| les pose lui-meme : CONCAT_STRING)
	      NUL	:constant STRING	:= NEW_LABEL;
	      FIN	:constant STRING	:= NEW_LABEL;
	    begin
	      CHAMP_TYPE( ANON_G, ".LST_1" );
	      CHAMP_TYPE( ANON_G, ".FST_1" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT  " & NUL );
	      CHAMP_TYPE( ANON_G, ".FST_1" );								-- L non nul : L'FIRST ..
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "DEC" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "BRA " & FIN );
	      PUT_LINE( NUL & ':' );									-- L nul : les bornes de R
	      CHAMP_TYPE( ANON_D, ".FST_1" );								-- (lot 89 : R nul compris, c45343a)
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      CHAMP_TYPE( ANON_D, ".LST_1" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( FIN & ':' );
	    end;
	  end if;

	  if  CODI.CHECKS_ENABLED  then								--| lot 89 (LRM 4.5.3) : borne superieure
	    declare											--| du resultat dans le sous-type d'indice
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| (c45345a/c/d) ; omis si ce sous-type
	      IDX	: TREE;										--| finit a la borne de sa base (STRING)
	      S_RNG	: TREE;
	      B_RNG	: TREE;
	      OMIS	: BOOLEAN		:= FALSE;

	      function  MEME_VALEUR ( E1, E2 :TREE )  return BOOLEAN  is				-- valeurs statiques egales (petites
		V1, V2	: TREE;									-- ou longues : INTEGER'LAST)
	      begin
	        if  E1 = TREE_VOID  or else  E2 = TREE_VOID  then  return  FALSE;  end if;
	        V1 := CODI.VALEUR_OU_VIDE( E1 );
	        V2 := CODI.VALEUR_OU_VIDE( E2 );
	        if  V1 = TREE_VOID  or else  V2 = TREE_VOID  then  return  FALSE;  end if;
	        if  V1.PT = HI  and then  V1.NOTY = DN_NUM_VAL  and then  V2.PT = HI  and then  V2.NOTY = DN_NUM_VAL  then
		return  DI( SM_VALUE, E1 ) = DI( SM_VALUE, E2 );
	        elsif  V1.PT /= HI  and then  V1.TY = DN_NUM_VAL  and then  V2.PT /= HI  and then  V2.TY = DN_NUM_VAL  then
		return  PRINT_NUM( V1 ) = PRINT_NUM( V2 );
	        end if;
	        return  FALSE;
	      end  MEME_VALEUR;

	    begin
	      if  not IS_EMPTY( IDX_S )  then
	        POP( IDX_S, IDX );
	        S_RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	        B_RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) ) ) );
	        if  S_RNG /= TREE_VOID  and then  S_RNG.TY = DN_RANGE
		and then  B_RNG /= TREE_VOID  and then  B_RNG.TY = DN_RANGE
		and then  MEME_VALEUR( D( AS_EXP2, S_RNG ), D( AS_EXP2, B_RNG ) )
	        then
		OMIS := TRUE;
	        end if;
	        if  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) = FULL_TYPE_VIEW( D( SM_BASE_TYPE,
				FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) ) )
	        then
		OMIS := TRUE;										-- indice = sa base
	        end if;
	        if  not OMIS  then
		PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
		DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => TRUE );
		PUT_LINE( tab & "CGT" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end if;
	      end if;
	    end;
	  end if;

	end		CONCATENATION_OPERATOR;
			----------------------
	return;
        end if;
				-------------------
				COMPOSITE_OPERATORS:
        declare
	PRM1_TYPE : TREE := D( SM_EXP_TYPE, PRM_1 );
        begin
	if  PRM1_TYPE = TREE_VOID  or else  PRM1_TYPE.TY = DN_VOID  then					-- litteral/agregat : regarder l'autre operande
	  PRM1_TYPE := D( SM_EXP_TYPE, PRM_2 );
	end if;
	if  ( PRM1_TYPE = TREE_VOID  or else  PRM1_TYPE.TY = DN_VOID )
	  and then  PRM_1.TY = DN_STRING_LITERAL  and then  PRM_2.TY = DN_STRING_LITERAL
	then
			--| Lot 73 : deux litteraux chaine ( "ABC" = "ABC", ce2203a ) -- le
			--| frontal ne leur donne pas de type ; la comparaison, sur des valeurs
			--| connues, est faite a la compilation (ordre des positions des
			--| caracteres, LRM 4.5.2).  Avant : comparaison de deux ADRESSES.
	  declare
		----------
	    function	TEXTE	( LIT :TREE )	return STRING
	    is		----------
	      CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LIT ) );
	      RES	: STRING( 1 .. CHN'LENGTH );
	      N	: NATURAL		:= 0;
	      K	: POSITIVE	:= CHN'FIRST + 1;
	    begin
	      while  K <= CHN'LAST - 1  loop
	        N := N + 1;
	        RES( N ) := CHN( K );
	        if  CHN( K ) = '"'  then  K := K + 1;  end if;					--| guillemet double
	        K := K + 1;
	      end loop;
	      return  RES( 1 .. N );
	    end	TEXTE;
		-----
	  begin
	   declare
	    G		:constant STRING	:= TEXTE( PRM_1 );
	    DR		:constant STRING	:= TEXTE( PRM_2 );
	    VRAI		: BOOLEAN;
	   begin
	    if     OP_STR = """="""   then  VRAI := G = DR;
	    elsif  OP_STR = """/="""  then  VRAI := G /= DR;
	    elsif  OP_STR = """<"""   then  VRAI := G < DR;
	    elsif  OP_STR = """<="""  then  VRAI := G <= DR;
	    elsif  OP_STR = """>"""   then  VRAI := G > DR;
	    elsif  OP_STR = """>="""  then  VRAI := G >= DR;
	    else
	      TROU( "COMPOSITE_OPERATORS : operateur sur deux litteraux chaine", PRM_1 );
	      VRAI := FALSE;
	    end if;
	    if  VRAI  then  PUT_LINE( tab & "LI" & tab & "1" );
	    else  PUT_LINE( tab & "LI" & tab & "0" );
	    end if;
	   end;
	  end;
	  return;
	end if;
----
	if  PRM1_TYPE /= TREE_VOID
	  and then ( PRM1_TYPE.TY = DN_PRIVATE  or else  PRM1_TYPE.TY = DN_L_PRIVATE
			or else  PRM1_TYPE.TY = DN_INCOMPLETE )
	then
	  if CODI.DEBUG then PUT_LINE( "; F1 AVANT " & NODE_NAME'IMAGE( PRM1_TYPE.TY ) & ' ' & OP_STR ); end if;
	  PRM1_TYPE := FULL_TYPE_VIEW( PRM1_TYPE );							--| F1 (temoin RECEQ2 11/08) : regle unique de percage --
	  if CODI.DEBUG then PUT_LINE( "; F1 APRES " & NODE_NAME'IMAGE( PRM1_TYPE.TY ) ); end if;
	end if;											--| suit SM_DERIVED, couvre DN_L_PRIVATE (meme garde que
----
	if  PRM1_TYPE /= TREE_VOID
	  and then ( PRM1_TYPE.TY = DN_ARRAY  or  PRM1_TYPE.TY = DN_CONSTRAINED_ARRAY )
	then
	  COMPOSITES.CODE_COMPOSITE_OPERATOR( OP_STR, PRM_1, PRM_2, PRM1_TYPE );
	  return;
	end if;

	if  PRM1_TYPE /= TREE_VOID							-- pilier 3.7 : egalite de records
	  and then ( PRM1_TYPE.TY = DN_RECORD  or  PRM1_TYPE.TY = DN_CONSTRAINED_RECORD )
	  and then ( OP_STR = """="""  or  OP_STR = """/=""" )
	then
	  CODE_RECORD_EQUALITY( OP_STR, PRM_1, PRM_2, PRM1_TYPE );
	  return;
	end if;
        end		COMPOSITE_OPERATORS;
			-------------------

        if  ( OP_STR = """="""  or else  OP_STR = """/="""  or else  OP_STR = """<"""			--| lot 108 (LRM 4.10 ; c4a010a) : comparaison
	    or else  OP_STR = """<="""  or else  OP_STR = """>"""  or else  OP_STR = """>=""" )		--| STATIQUE de reels universels, pliee
          and then  D( SM_EXP_TYPE, PRM_1 ).TY = DN_UNIVERSAL_REAL					--| exactement par le frontal (rationnels) :
          and then  D( SM_EXP_TYPE, PRM_2 ).TY = DN_UNIVERSAL_REAL					--| sa valeur, pas un calcul en double
          and then  VALEUR_OU_VIDE( FUNCTION_CALL ) /= TREE_VOID
          and then  VALEUR_OU_VIDE( FUNCTION_CALL ).PT = HI
        then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, FUNCTION_CALL ) ) );
	return;
        end if;

        CODE_EXP( PRM_1 );
        if  IS_FLOAT  and then  OPERANDE_ENTIER_UNIVERSEL( PRM_1 )  then				--| lot 47 : universal_integer * universal_real
	PUT_LINE( tab & "CVTIF" );								--| (LRM 4.10) : l'entier passe en flottant
        end if;
        if  PRM_2.TY = DN_AGGREGATE  then
	CODE_AGGREGATE( PRM_2, D( SM_EXP_TYPE, PRM_1 ) );
        else
	CODE_EXP( PRM_2 );
        end if;
        if  IS_FLOAT  and then  OPERANDE_ENTIER_UNIVERSEL( PRM_2 )  then				--| lot 47 : universal_real * / universal_integer
	PUT_LINE( tab & "CVTIF" );
        end if;
        -- Pour les comparaisons le type resultat est BOOLEAN,
        -- il faut tester le type du premier operande
        if  not IS_FLOAT  then
	if  PRM_1.TY = DN_NUMERIC_LITERAL  and then
		D( SM_VALUE, PRM_1 ).PT /= HI  and then  D( SM_VALUE, PRM_1 ).TY = DN_REAL_VAL  then
	  IS_FLOAT := TRUE;
	else
	  declare
	    PRM_TYPE	: TREE	:= D( SM_EXP_TYPE, PRM_1 );
	  begin
	    IS_FLOAT := PRM_TYPE.TY = DN_FLOAT  or else  PRM_TYPE.TY = DN_UNIVERSAL_REAL;		--| lot 47 : comparaison universal_real
	  end;
	end if;
        end if;

        if    OP_STR = """+"""   then
	if IS_FLOAT then PUT_LINE( tab & "FADD" ); else PUT_LINE( tab & "ADD" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """-"""   then
	if IS_FLOAT then PUT_LINE( tab & "FSUB" ); else PUT_LINE( tab & "SUB" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """*"""   then
	if IS_FLOAT then PUT_LINE( tab & "FMUL" ); else PUT_LINE( tab & "MUL" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """/"""   then
	if IS_FLOAT then
	  CONTROLES.CODE_FLOAT_ZERO_DIVIDE_CHECK;							--| lot 108 (c4a013a)
	  PUT_LINE( tab & "FDIV" );
	else
	  CODE_ZERO_DIVIDE_CHECK;								-- E-E
	  PUT_LINE( tab & "DIV"	);
	  CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48 : FIRST / -1
	end if;
        elsif OP_STR = """MOD""" then
	CODE_ZERO_DIVIDE_CHECK;
	PUT_LINE( tab & "MODI" );
        elsif OP_STR = """REM""" then
	CODE_ZERO_DIVIDE_CHECK;
	PUT_LINE( tab & "REMI" );
        elsif OP_STR = """="""   then
	if IS_FLOAT then PUT_LINE( tab & "FCEQ" ); else PUT_LINE( tab & "CEQ" ); end if;
        elsif OP_STR = """>"""   then
	if IS_FLOAT then PUT_LINE( tab & "FCGT" ); else PUT_LINE( tab & "CGT" ); end if;
        elsif OP_STR = """<"""   then
	if IS_FLOAT then PUT_LINE( tab & "FCLT" ); else PUT_LINE( tab & "CLT" ); end if;
        elsif OP_STR = """/="""  then
	if IS_FLOAT then PUT_LINE( tab & "FCNE" ); else PUT_LINE( tab & "CNE" ); end if;
        elsif OP_STR = """>=""" then
	if IS_FLOAT then PUT_LINE( tab & "FCGE" ); else PUT_LINE( tab & "CGE" ); end if;
        elsif OP_STR = """<=""" then
	if IS_FLOAT then PUT_LINE( tab & "FCLE" ); else PUT_LINE( tab & "CLE" ); end if;

	elsif OP_STR = """**""" then
	  if  IS_FLOAT  then
			--| LRM 4.5.6 : A ** N, N < 0  =  1.0 / (A ** (-N)).  FEXP (les trois
			--| emetteurs et les macros fasmg) suppose N >= 0 : boucle de 2**64 tours
			--| sinon (F ** (-3) : delai depasse).  Pile [A, N].
	    declare
	      FN	:constant STRING	:= "FEXPN_" & NEW_LABEL;
	      FX	:constant STRING	:= "FEXPX_" & NEW_LABEL;
	      POSITIF	:constant STRING	:= NEW_LABEL;
	      FIN	:constant STRING	:= NEW_LABEL;
	      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    begin
	      PUT_LINE( "VAR" & tab & FN & ", " & CODI.T_MOT );
	      PUT_LINE( "VAR" & tab & FX & ", " & CODI.T_MOT );
	      PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL_STR & ", " & FN );			-- depiler N ; reste [A]
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & FN );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BF" & tab & POSITIF );
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & FN );			-- N < 0 : [A, -N]
	      PUT_LINE( tab & "NEG" );
	      PUT_LINE( tab & "FEXP" );								-- [A ** (-N)]
	      PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL_STR & ", " & FX );
	      PUT_LINE( tab & "LIF" & tab & "1.0" );
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & FX );
	      CONTROLES.CODE_FLOAT_ZERO_DIVIDE_CHECK;						--| lot 108 : 0.0 ** (-N) (c4a012b)
	      PUT_LINE( tab & "FDIV" );								-- [1.0 / (A ** (-N))]
	      PUT_LINE( tab & "BRA" & tab & FIN );
	      PUT_LINE( POSITIF & ':' );
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & FN );			-- N >= 0 : [A, N]
	      PUT_LINE( tab & "FEXP" );
	      PUT_LINE( FIN & ':' );
	    end;

	elsif  not IDL.PROFIL_32  and then  PRM_1.TY = DN_NUMERIC_LITERAL  and then  DI( SM_VALUE, PRM_1 ) = 2  then
	  PUT_LINE( tab & "SHL" );								--| lot 105 : 2 ** N = ( 2 SHL N ) SHR 1 ;
	  PUT_LINE( tab & "LI" & tab & "1" );							--| l'ancien 2 SHL ( N - 1 ) rendait 0
	  PUT_LINE( tab & "SHR" );								--| pour N = 0 (decalage de -1)
	  CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48
	else
			--| Chantier C5 (recensement 28/07, 21 traversees ; temoin POW1) :
			--| X**N general -> primitive Ada cachee STANDARD.INTEGER_POW
			--| (_standrd.adb, meme famille qu'INTEGER_IMAGE / INTEGER_VALUE :
			--| le runtime reste en Ada 83, et sa compilation par TLALOC ajoute
			--| a la verification).  Operandes DEJA empiles [X, N] ; le lieu
			--| resultat scalaire doit passer DESSOUS (protocole n 91/94) :
			--| detour par temporaires, idiome de CODE_VALUE (machine a pile,
			--| pas d'echange de sommet).  Exposant negatif : CONSTRAINT_ERROR
			--| levee DANS la primitive (raise Ada, pilier 11).
	    declare
	      POW_N	:constant STRING	:= "POWN_" & NEW_LABEL;
	      POW_X	:constant STRING	:= "POWX_" & NEW_LABEL;
	      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    begin
	      PUT_LINE( "VAR" & tab & POW_N & ", " & CODI.T_MOT );
	      PUT_LINE( "VAR" & tab & POW_X & ", " & CODI.T_MOT );
	      PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL_STR & ", " & POW_N );			-- depiler N
	      PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL_STR & ", " & POW_X );			-- depiler X
	      PUT( tab & "LI" & tab & '0' );
	      if  CODI.DEBUG  then  PUT( tab50 & "; lieu resultat sur pile" );  end if;
	      NEW_LINE;
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & POW_N );			-- re-empiler X (ordre source)
	      PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL_STR & ", " & POW_X );			-- puis N (sommet)
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_POW_L7" );				-- ATTENTION a ceci : changer synchro avec STANDARD
	    end;
	    CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48
	  end if;

	elsif OP_STR = """AND""" then  PUT_LINE( tab & "ET"  );
	elsif OP_STR = """OR"""  then  PUT_LINE( tab & "OU"  );
	elsif OP_STR = """XOR""" then  PUT_LINE( tab & "OUX" );

	end if;
	return;
<<UNARY>>
	if  OP_STR = """-"""   then
	  if IS_FLOAT then PUT_LINE( tab & "FNEG" ); else PUT_LINE( tab & "NEG" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
	end if;
	if  OP_STR = """ABS"""  then
	if  IS_FLOAT  then PUT_LINE( tab & "FABS" ); else PUT_LINE( tab & "ABS" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
	end if;

	if  OP_STR = """NOT"""  then
		-- NOT scalaire (booleen 0/1) : le NOT COMPOSITE (tableaux de
		-- booleens) est route en amont par COMPOSITE_OPERATORS (lot D3)
		-- et n'atteint jamais ce point.
		-- Restaure apres regression : ce bloc, commente au lot D3, avait
		-- ete perdu par ecrasement lors d'une integration de fichier
		-- complet (voir journal, regression enum_test).
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( tab & "OUX" );							-- NOT booleen 0/1 (piege n 5)
	end if;

		-- Garde anti-trou-silencieux (piege n 53, meme anti-motif que
		-- CODE_RETURN / C7-C8) : un operateur unaire non reconnu doit se
		-- signaler a l'expansion, pas corrompre la pile en silence.
		-- "+" unaire = identite, legitimement sans emission.
	if  OP_STR /= """-"""  and then  OP_STR /= """ABS"""
	  and then  OP_STR /= """NOT"""  and then  OP_STR /= """+"""
	then
	  PUT_LINE( "; CODE_DN_BLTN_OPERATOR_ID : operateur unaire non gere " & OP_STR );
	  raise PROGRAM_ERROR;
	end if;

        end;

      else
        PUT_LINE( "; CODE_DN_BLTN_OPERATOR_ID : DEFN.TY="
	      & NODE_NAME'IMAGE( DEFN.TY )
	      & " NON TRAITE POUR "
	      & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
      end if;
    end	CODE_DN_BLTN_OPERATOR_ID;
	------------------------

  begin
    if  NAME.TY = DN_SELECTED  and then  D( AS_DESIGNATOR, NAME ).TY = DN_USED_OP  then			--| lot 77 : P.">"( X, Y ) (operateur par nom
      NAME := D( AS_DESIGNATOR, NAME );								--| developpe) : le prefixe ne designe qu'une
    end if;										--| unite, rien a evaluer (c41324a, c83051a)
    if  NAME.TY = DN_USED_NAME_ID  then								--| lot 67 (12.3.6) : sous-programme formel dont
      declare											--| l'actuel est un attribut fonction
        ATTR	: TREE	:= ATTRIBUT_RENOMME( D( SM_DEFN, NAME ) );				--| (WEEKDAY'SUCC, cc3601a) : appel de l'attribut
      begin
        if  ATTR /= TREE_VOID  then
	NAME := ATTR;
        end if;
      end;
    end if;

    if  NAME.TY = DN_ATTRIBUTE  then									-- Appel de fonction sous forme d'attribut

      if  D( SM_EXP_TYPE, FUNCTION_CALL ).TY = DN_ARRAY  then						-- Le cas de 'IMAGE
        PREPARE_ARRAY_RESULT_PLACE( FUNCTION_CALL );
      end if;

      declare
        PRM_S	: SEQ_TYPE	:= LIST( PARAMS );
        PRM	: TREE;
      begin
        POP( PRM_S, PRM );
        CODE_EXP( PRM );										-- Un seul paramètre pour les attributs fonctions
      end;
      ATTRIBUTS.CODE_ATTRIBUTE( NAME );									-- Gerer l'appel de fonction au besoin
      return;											-- On a fini pour ce cas

    elsif  NAME.TY = DN_USED_NAME_ID  then
      declare
        ORIGINE	: TREE	:= SUBPROGRAM_ORIGIN( D( SM_DEFN, NAME ) );
      begin
        if  ORIGINE.TY = DN_BLTN_OPERATOR_ID  then							--| lot 64 : sous-programme formel dont l'actuel
	CODE_DN_BLTN_OPERATOR_ID;								--| est un operateur predefini
        elsif  ORIGINE.TY = DN_ENUMERATION_ID  or else  ORIGINE.TY = DN_CHARACTER_ID  then		--| ou un litteral (fonction sans parametre)
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, ORIGINE ) ) );
        else
	PREPARE_FUNCTION_RESULT_PLACE( D( SM_DEFN, NAME ), FUNCTION_CALL );
	INSTRUCTIONS.CODE_PROCEDURE_CALL( FUNCTION_CALL, NAME );
        end if;
      end;

    elsif  NAME.TY = DN_USED_OP  then
      declare
        OP_DEFN	: TREE	:= D( SM_DEFN, NAME );
      begin
        if  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| lot 64 : un "=" formel est copie en fonction
	OP_DEFN := SUBPROGRAM_ORIGIN( OP_DEFN );						-- renames d'un predefini : viser l'origine (LRM 8.5)
        end if;
        if  OP_DEFN.TY = DN_OPERATOR_ID  and then  ORIGINE_EGALITE( OP_DEFN ).TY = DN_BLTN_OPERATOR_ID  then	--| lot 64 : "/=" implicite d'un "=" formel dont
	CODE_DN_BLTN_OPERATOR_ID;								--| l'actuel est predefini : "/=" predefini
        elsif  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| FUNCTION "+" ( .. ) RENAMES G : l'origine
			--| OPDEF_TEST (8/08, bootstrap _standrd, spin INTEGER_POW sur le
			--| 2**15 de SHORT_INTEGER) : un operateur DEFINI PAR L'UTILISATEUR
			--| (DN_OPERATOR_ID a vrai corps -- "**" d'UARITH sur TREE) etait
			--| emis comme le PREDEFINI homonyme : CALL STANDARD.INTEGER_POW
			--| recevait des @doublets (N = adresse de pile -> E astronomique),
			--| et +,-,*,comparaisons d'UARITH devenaient ADD/SUB/MUL/CEQ sur
			--| adresses -- poison silencieux de toute la semantique. Voie
			--| normale d'appel : meme protocole (resultat record en doublet
			--| anonyme) que les appels nommes comme D(...) ;
			--| CODE_PROCEDURE_CALL ne lit que SM_DEFN et refait l'origine.
			--| Les operateurs IMPLICITES des types derives restent en
			--| emission par nom (branche else), gardes par OPDEF_TEST 5-6.
	PREPARE_FUNCTION_RESULT_PLACE( OP_DEFN, FUNCTION_CALL );
	INSTRUCTIONS.CODE_PROCEDURE_CALL( FUNCTION_CALL, NAME );
        else
	CODE_DN_BLTN_OPERATOR_ID;								-- predefini, ou renommage d'un predefini
        end if;
      end;

    elsif  NAME.TY = DN_SELECTED  then
      CODE_SELECTED( NAME, CONTEXT=> FUNCTION_CALL );

    else
      TROU( "CODE_FUNCTION_CALL forme de nom pas gere", NAME );						--| vague 5 : rien empile (contexte expression)
    end if;

  end	CODE_FUNCTION_CALL;
	------------------


	------
end	APPELS;
	------
