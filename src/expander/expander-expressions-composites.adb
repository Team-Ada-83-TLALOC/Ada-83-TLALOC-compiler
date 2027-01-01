------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				----------
	package body		COMPOSITES
				----------
is

	-- Operandes composites : doublets {donnees, info} des operandes tableaux, operateurs
	-- composites (egalite, comparaison, concatenation, logiques), copies de tableaux et
	-- de records dynamiques, affectation par en-tete (Q1b).

  package CODI	renames EXPANDER.UTILS;
  use CODI;

  type	SORTE_INFO	is ( PATRON_NOMME, BLOC_COMPOSANT, BORNES_REEMISES, LONGUEUR_ELABOREE, INDISPONIBLE );	--| lot 58 : CODE_INFO_COMPOSANT


  procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
				  A_CELL, B_CELL :STRING := "" )  is separate;



			----------------------
	  procedure	CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING )
	  is		----------------------
	    -- Option B : R.A, A composant dynamique.  Le DESCRIPTEUR commence par le
	    -- bloc info 1-dim (SIZ, COMP_SIZ, FST_1, LST_1) : il sert tel quel
	    -- d'info_ptr ; data_ptr = objet + OFS.  Laisse l'@doublet.
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	    CODE_SELECTED( SELECTED, IS_SOURCE => FALSE );						-- @descripteur
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	    CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, SELECTED ) ) );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	  end	CODE_DOUBLET_DYNAMIQUE;
		----------------------


			---------------------------
	  procedure	CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE )
	  is		---------------------------
	    -- Option B : pile = @DST.  Copie integrale de la source (descripteurs a
	    -- OFS relatifs : la copie est coherente) ; LEN = __TAILLE de la SOURCE.
	    -- Destination CONTRAINTE : discriminants egaux, sinon CONSTRAINT_ERROR
	    -- (LRM 5.2) -- controle avant toute ecriture.
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    DST		:constant STRING	:= "__DST" & NEW_LABEL;
	    MUT		:constant STRING	:= "__MUT" & NEW_LABEL;
	    LIBRE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    BASE_REC	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
	    DECL_S	: SEQ_TYPE;
	    DECL	: TREE;
	    ID_S	: SEQ_TYPE;
	    ID		: TREE;
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	    PUT_LINE( "VAR " & SRC & ", " & CODI.T_ADR );
	    CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );							-- @data source (regle n 112)
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );

	    -- etape 3 : destination MUTABLE -> pas de controle ; son drapeau est
	    -- garde (la copie apporte celui de la source)
	    PUT_LINE( "VAR " & MUT & ", D" );
	    PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
	    PUT_LINE( tab & "SD" & tab & LVL & ", " & MUT );

	    if  CODI.CHECKS_ENABLED  then
	      PUT_LINE( tab & "LD" & tab & LVL & ", " & MUT );
	      PUT_LINE( tab & "BT" & tab & LIBRE );
	      DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
	      while  not IS_EMPTY( DECL_S )  loop
	        POP( DECL_S, DECL );
	        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        while  not IS_EMPTY( ID_S )  loop
		POP( ID_S, ID );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & DST & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & SRC & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end loop;
	      PUT_LINE( LIBRE & ':' );
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );						-- @DST
	    PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );						-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "LD" & tab & LVL & ", " & MUT );						-- drapeau de la DESTINATION
	    PUT( tab & "SID" & tab & LVL & ", " & DST & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );

	  end	CODE_COPIE_RECORD_DYNAMIQUE;
		---------------------------


			------------------------
	  procedure	CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE )
	  is		------------------------
	-- Q1b : X.all := V.  Longueur de chaque dimension de V egale a celle de
	-- l'en-tete (LRM 5.2.1, glissement), sinon CONSTRAINT_ERROR ; puis copie
	-- de SIZ(en-tete) / 8 octets.
	    ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( DST_ALL, IMPLICITE => FALSE );
	    ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	    N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    DST	:constant STRING	:= "__AFD" & N;
	    SRC_D	:constant STRING	:= "__AFS" & N;
	    SRC_I	:constant STRING	:= "__AFI" & N;
	    INF	: LABEL_TYPE;
	    NB	: NATURAL		:= ( TAILLE_INFO_TABLEAU( ARR ) - 4 ) / 12;

	    procedure	CHAMP_SOURCE	( CHAMP :STRING )
	    is
	    begin
	      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
	    end	CHAMP_SOURCE;

	  begin
	    PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
	    PUT_LINE( "VAR " & SRC_D & ", " & CODI.T_ADR );
	    PUT_LINE( "VAR " & SRC_I & ", " & CODI.T_ADR );
	    INF := CODE_INFO_ACCES( ACC_EXP );							-- @donnees destination
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	    CODE_ARRAY_OPERAND( SRC_EXP, "AFF_" & N, ARR );						-- @doublet source
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

	    if  CODI.CHECKS_ENABLED  then
	      for  K in 1 .. NB  loop
	        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	        CHAMP_SOURCE( "FST_" & IMAGE( K ) );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( K ) );
	        CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	    CHAMP_EN_TETE( INF, ARR, "SIZ" );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_AFFECTATION_EN_TETE;
		------------------------


			-------------------
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE )
	  is		-------------------
	--| LRM 3.2.1, 5.2.1 : valeur affectee a un objet tableau (valeur initiale ou affectation),
	--| convertie implicitement au sous-type de l'objet (4.6) : longueurs egales dimension par
	--| dimension, sauf source et destination toutes deux sans composant ; glissement (les bornes
	--| restent celles de l'objet).  DST_D, DST_I : cellules du cadre courant contenant @donnees
	--| et @info de la destination.  Copie de SIZ (destination) / 8 octets.
	    N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SRC_D	:constant STRING	:= "__CTS" & N;
	    SRC_I	:constant STRING	:= "__CTI" & N;
	    SAUT	:constant STRING	:= "__CTV" & N;
	    NDIM	: INTEGER		:= 0;
	    IDX_S	: SEQ_TYPE		:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
	    IDX	: TREE;

			---------
	    function	OFS_BORNE	( K :INTEGER;  IS_LAST :BOOLEAN )	return INTEGER		--| comme dans CONTROLE_CONVERSION_TABLEAU
	    is		---------
	      OFS	: INTEGER;
	    begin
	      if  K = NDIM  then  OFS := 8;  else  OFS := 20 + 12 * ( NDIM - 1 - K );  end if;
	      if  IS_LAST  then  OFS := OFS + 4;  end if;
	      return  OFS;
	    end	OFS_BORNE;
		---------

			-------
	    procedure	LONGUEUR	( CELLULE :STRING;  K :INTEGER )				--| longueur de la dimension K
	    is		-------
	    begin
	      PUT_LINE( tab & "LA  " & LVL & ", " & CELLULE );
	      PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => TRUE ) ) );
	      PUT_LINE( tab & "LA  " & LVL & ", " & CELLULE );
	      PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	    end	LONGUEUR;
		-------

	  begin
	    while  not IS_EMPTY( IDX_S )  loop
	      POP( IDX_S, IDX );
	      NDIM := NDIM + 1;
	    end loop;

	    PUT_LINE( "VAR " & SRC_D & ", " & CODI.T_ADR );
	    PUT_LINE( "VAR " & SRC_I & ", " & CODI.T_ADR );
	    CODE_ARRAY_OPERAND( SRC_EXP, "CTA_" & N, ARR );						-- @doublet source
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

	    if  CODI.CHECKS_ENABLED  then
	      for  K in 1 .. NDIM  loop								--| source sans composant ?
		LONGUEUR( SRC_I, K );
		if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
	      end loop;
	      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
	      for  K in 1 .. NDIM  loop								--| destination sans composant ?
		LONGUEUR( DST_I, K );
		if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
	      end loop;
	      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "ET" );
	      PUT_LINE( tab & "BT" & tab & SAUT );						--| les deux : appariement vide
	      for  K in 1 .. NDIM  loop								--| longueurs egales
		LONGUEUR( SRC_I, K );  LONGUEUR( DST_I, K );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	      if  SANS_GLISSEMENT  then								--| lot 91 (LRM 3.7, 3.6.1) : valeur par
		for  K in 1 .. NDIM  loop							--| defaut d'un composant -- pas de
		  PUT_LINE( tab & "LA  " & LVL & ", " & SRC_I );					--| glissement : bornes egales a celles
		  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );	--| du sous-type (c37008c)
		  PUT_LINE( tab & "LA  " & LVL & ", " & DST_I );
		  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end loop;
	      end if;
	      PUT_LINE( SAUT & ":" );
	    end if;

	    if  RECOUVREMENT  then									--| lot 88 (LRM 5.2.1) : source et cible
	      declare											--| peuvent se recouvrir (tranches d'un
		TMP	:constant STRING	:= "__CTT" & N;						--| meme objet) : @DST > @SRC -- copie par
		AVANT	:constant STRING	:= "__CTF" & N;						--| un temporaire de la co-pile (BLKMOV
												--| copie en montant, c52102a)
	      begin
		PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_D );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
		PUT_LINE( tab & "CGT" );
		PUT_LINE( tab & "BF" & tab & AVANT );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
		PUT_LINE( tab & "LD" & tab & ", 0" );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "CO_VAR" );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );					-- @T
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
		PUT_LINE( tab & "LD" & tab & ", 0" );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
		PUT_LINE( tab & "BLKMOV" );								-- T := SRC
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );					-- la source devient T
		PUT_LINE( AVANT & ':' );
	      end;
	    end if;
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_D );						-- @DST
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
	    PUT_LINE( tab & "LD" & tab & ", 0" );							-- LEN : SIZ (destination) / 8
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_COPIE_TABLEAU;
		------------------


	--| Lot 58 (LRM 5.2.1) : info ELABOREE du sous-type tableau contraint d'un composant designe
	--| par E (R.C, A (I), P.C).  Un tableau n'a pas de .size : une copie lit SIZ et les bornes
	--| dans cette info.  Sortes, dans l'ordre :
	--|   PATRON_NOMME	sous-type NOMME -> patron _<nom>.use__info (idiome lot 53) ;
	--|   BLOC_COMPOSANT	composant de record anonyme -> bloc _<comp>__type elabore avec le record ;
	--|   BORNES_REEMISES	1 dimension, bornes re-emissibles -> info locale <ANON>_info ;
	--|   LONGUEUR_ELABOREE	X (I), X nom simple, 1 dimension, bornes elaborees une fois (c36204a)
	--|			-> info locale, longueur = COMP_SIZ de l'info de X / taille d'un element ;
	--|   INDISPONIBLE	sous-type composant anonyme non elabore (refus bruyant).

	--|   (type SORTE_INFO en tete du corps : Ada 83, pas de declaration apres un corps)

			------------
	  function	RE_EMISSIBLE	( B :TREE )	return BOOLEAN
	  is		------------
	  begin
	    if  B = TREE_VOID  then
	      return  FALSE;
	    elsif  B.TY = DN_NUMERIC_LITERAL  or else  B.TY = DN_USED_CHAR  then
	      return  TRUE;
	    elsif  B.TY = DN_USED_OBJECT_ID  or else  B.TY = DN_USED_NAME_ID  then
	      return  D( SM_DEFN, B ).TY = DN_CONSTANT_ID  or else  D( SM_DEFN, B ).TY = DN_NUMBER_ID
		or else  D( SM_DEFN, B ).TY = DN_ENUMERATION_ID  or else  D( SM_DEFN, B ).TY = DN_CHARACTER_ID;
	    end if;
	    return  FALSE;
	  end	RE_EMISSIBLE;
		------------

			-------------------
	  function	SORTE_INFO_COMPOSANT	( E :TREE )	return SORTE_INFO
	  is		-------------------
	    T		: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	    TYPE_NAME	: TREE	:= D( XD_SOURCE_NAME, T );
	    IDX_S	: SEQ_TYPE;
	    IDX		: TREE;
	    RNG		: TREE	:= TREE_VOID;
	  begin
	    if  T.TY /= DN_CONSTRAINED_ARRAY  then
	      return  INDISPONIBLE;

	    elsif  TYPE_NAME /= TREE_VOID
	      and then  ( TYPE_NAME.TY = DN_TYPE_ID  or else  TYPE_NAME.TY = DN_SUBTYPE_ID )
	      and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_NAME ) ) = T
	    then
	      return  PATRON_NOMME;

	    elsif  SUFFIXE_PORTEUR( T )'LENGTH > 0							--| lot 82 : sous-type composant anonyme
	      and then  not ( D( CD_LEVEL, T ).PT = P  and then  D( CD_LEVEL, T ).TY = DN_VIRGIN )	--| porte (_T__comp, _A__desig) : son
	    then											--| patron, elabore une fois avec le type
	      return  PATRON_NOMME;

	    elsif  E.TY = DN_SELECTED  and then  D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_COMPONENT_ID  then
	      return  BLOC_COMPOSANT;
	    end if;

	    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	    if  not IS_EMPTY( IDX_S )  then
	      POP( IDX_S, IDX );
	      RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	    end if;

	    if  not IS_EMPTY( IDX_S )  or else  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
	      return  INDISPONIBLE;
	    elsif  RE_EMISSIBLE( D( AS_EXP1, RNG ) )  and then  RE_EMISSIBLE( D( AS_EXP2, RNG ) )  then
	      return  BORNES_REEMISES;
	    elsif  E.TY = DN_INDEXED  and then  D( AS_NAME, E ).TY = DN_USED_OBJECT_ID  then
	      return  LONGUEUR_ELABOREE;
	    end if;
	    return  INDISPONIBLE;
	  end	SORTE_INFO_COMPOSANT;
		--------------------

			-------------------------
	  function	INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN
	  is		-------------------------
	  begin
	    return  SORTE_INFO_COMPOSANT( E ) /= INDISPONIBLE;
	  end	INFO_COMPOSANT_DISPONIBLE;
		-------------------------

			-------------------
	  procedure	CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING )
	  is		-------------------
	--| Pile -> @info elaboree du sous-type du composant E, selon sa sorte.
	    T		: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SORTE	:constant SORTE_INFO	:= SORTE_INFO_COMPOSANT( E );

			---------
	    procedure	INFO_LOCALE						-- namespace <ANON>_info, 1 dimension
	    is		---------
	    begin
	      PUT_LINE( "namespace " & ANON & "_info" );
	      PUT_LINE( "  VAR SIZ__, D" );
	      PUT_LINE( "  VAR _COMP_SIZ, D" );
	      PUT_LINE( "  VAR _FST_1, D" );
	      PUT_LINE( "  VAR _LST_1, D" );
	      PUT_LINE( "end namespace" );
	    end	INFO_LOCALE;
		---------

	  begin
	    case  SORTE  is

	    when  PATRON_NOMME  =>
	      PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, T ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, T ) );
	      PUT_LINE( TYPE_INFO_STR( T ) & ".use__info" );						--| lot 82 : regle unique

	    when  BLOC_COMPOSANT  =>
	      PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, T ) ) & ", " );
	      REGIONS_PATH( D( SM_DEFN, D( AS_DESIGNATOR, E ) ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, D( AS_DESIGNATOR, E ) ) ) ) & "__type.use__info" );

	    when  BORNES_REEMISES  |  LONGUEUR_ELABOREE  =>
	      declare
	        COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, T ) ) ) );
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	        IDX	: TREE;
	        RNG	: TREE;
	      begin
	        POP( IDX_S, IDX );
	        RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	        INFO_LOCALE;
	        if  SORTE = LONGUEUR_ELABOREE  then
			--| La copie ne lit que les longueurs (glissement) : SIZ du composant = COMP_SIZ de
			--| l'info de X (nom simple, sans effet de bord a re-evaluer), bornes 1 .. longueur.
		CODE_ARRAY_OPERAND( D( AS_NAME, E ), ANON & "p", FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_NAME, E ) ) ) );
		PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );				-- @info de X
		PUT_LINE( tab & "LD" & tab & ", 4" );							-- COMP_SIZ (bits)
		PUT_LINE( tab & "DUP" );
		CODI.CONTROLE_TAILLE;										--| lot Booch A22
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
		PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
		PUT_LINE( tab & "DIV" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		PUT_LINE( tab & "LI" & tab & "1" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        else
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );						-- SIZ = longueur x COMP_SIZ
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
		PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
		PUT_LINE( tab & "MUL" );
		CODI.CONTROLE_TAILLE;										--| lot Booch A22
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	        end if;
	        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );			-- @info locale
	      end;

	    when  INDISPONIBLE  =>
	      TROU( "CODE_INFO_COMPOSANT : sous-type composant anonyme non elabore", E );

	    end case;
	  end	CODE_INFO_COMPOSANT;
		-------------------


			------------------
	  procedure	CODE_ARRAY_OPERAND ( E_BRUT : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
	    E	: constant TREE	:= CODI.AGREGAT_NU( E_BRUT );					--| lot 80 : ((agregat)) = agregat
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

		-------------------
	    function	COMPOSANT_MULTIDIM	return BOOLEAN
	    is	-------------------
	    -- Lot 53 (dette D6, c64109b) : composant tableau inline (R.C, T (I), P.ALL) d'un
	    -- sous-type contraint a plusieurs dimensions.
	      T	: TREE;
	      IDX_S	: SEQ_TYPE;
	      IDX	: TREE;
	    begin
	      if  ( E.TY /= DN_SELECTED  and then  E.TY /= DN_INDEXED  and then  E.TY /= DN_ALL )
		or else  D( SM_EXP_TYPE, E ) = TREE_VOID
	      then
	        return  FALSE;
	      end if;
	      T := FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	      if  T.TY /= DN_CONSTRAINED_ARRAY  then
	        return  FALSE;
	      end if;
	      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	      if  IS_EMPTY( IDX_S )  then
	        return  FALSE;
	      end if;
	      POP( IDX_S, IDX );
	      if  not IS_EMPTY( IDX_S )  then
	        return  TRUE;
	      end if;
	      declare										--| lot 55 : une dimension, bornes non
	        RNG	: TREE	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );						--| re-emissibles (-3, variable : c43204e)
		function  RE_EMISSIBLE	( B :TREE )	return BOOLEAN	is
		begin
		  return  B /= TREE_VOID
		    and then  ( B.TY = DN_NUMERIC_LITERAL
			      or else  ( ( B.TY = DN_USED_OBJECT_ID  or else  B.TY = DN_USED_NAME_ID )
				       and then  ( D( SM_DEFN, B ).TY = DN_CONSTANT_ID
						 or else  D( SM_DEFN, B ).TY = DN_NUMBER_ID ) ) );
		end	RE_EMISSIBLE;
	      begin
	        return  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
		and then  not ( RE_EMISSIBLE( D( AS_EXP1, RNG ) )  and then  RE_EMISSIBLE( D( AS_EXP2, RNG ) ) );
	      end;
	    end	COMPOSANT_MULTIDIM;
		------------------

	  begin
	    if  E.TY = DN_SELECTED									--| lot 78 : P.S, objet S d'un paquetage par nom
	      and then  ( D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_VARIABLE_ID				--| developpe : le prefixe ne designe qu'une
		      or else  D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_CONSTANT_ID )			--| unite ; operande comme S seul (@doublet)
	      and then  D( SM_EXP_TYPE, E ) /= TREE_VOID							--| (cc1307a) ; tableau seulement
	      and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ).TY not in CLASS_SCALAR
	    then
	      CODE_ARRAY_OPERAND( D( AS_DESIGNATOR, E ), ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );

	    elsif  PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) /= TREE_VOID  then
	    -- Q1b : X.all, X acces a tableau non contraint -> doublet ( @donnees,
	    -- @donnees - H ) : l'en-tete EST un bloc info ordinaire.
	      declare
	        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) );
	      begin
	        PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	        PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	        PUT_LINE( tab & "LA  " & LVL & ", __INF" & LABEL_STR( INF ) );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );
	      end;

	    elsif  E.TY = DN_STRING_LITERAL  then
	      CODE_DOUBLET_LITTERAL( E, ANON, TYPE_CTX => CONTEXT_TYPE );					--| lot 88 : bornes S'FIRST .. (LRM 4.2)

	    elsif E.TY = DN_SLICE then
	    -- CODE_EXP(slice) laisse : @data_slice, len_slice.
	      CODE_EXP( E );

	    elsif E.TY = DN_AGGREGATE then
	      AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND( E, ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );

	    elsif  D( SM_EXP_TYPE, E ) /= TREE_VOID
	      and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ).TY in CLASS_SCALAR  then			--| lot 89 : vue complete (prive, c45347c)
	    -- OPERANDE COMPOSANT (4.5.3) : composant & tableau, tableau & composant,
	    -- composant & composant.  Normalisation : tableau temporaire d'UN element
	    -- sur la co-pile, presente comme tout autre operande par son @doublet.
	      declare
	        COMP_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, CONTEXT_TYPE ) ) );
	        COMP_BITS	: INTEGER := COMP_SIZE_BITS( COMP_TYPE );
	        COMP_BYTES  : INTEGER := COMP_BITS / CODI.STORAGE_UNIT;
	      begin
	        PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	        PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	        PUT_LINE( "namespace " & ANON & "_info" );
	        PUT_LINE( "  VAR SIZ__, D" );
	        PUT_LINE( "  VAR _COMP_SIZ, D" );
	        PUT_LINE( "  VAR _FST_1, D" );
	        PUT_LINE( "  VAR _LST_1, D" );
	        PUT_LINE( "end namespace" );

	        CODE_EXP( E );									-- valeur scalaire du composant

	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	        PUT_LINE( tab & "CO_VAR" );								-- @data (1 composant)
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );

	        PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( COMP_TYPE )
			& "  " & LVL & ", " & ANON & "_disp, 0" );					-- [data] := valeur

	        -- Info : bornes 1 .. 1
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        CODI.CONTROLE_TAILLE;										--| lot Booch A22
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );

	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );		-- @doublet, comme les autres branches
	      end;

	    elsif  D( SM_EXP_TYPE, E ) /= TREE_VOID  and then  CONTEXT_TYPE /= TREE_VOID			--| lot 89 (LRM 4.5.3) : COMPOSANT non
	      and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ) ) )		--| scalaire d'un "&" (record, acces,
		      = FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_COMP_TYPE,			--| tableau) : tableau d'un element sur
				D( SM_BASE_TYPE, FULL_TYPE_VIEW( CONTEXT_TYPE ) ) ) ) ) )		--| la co-pile, valeur copiee
	      and then  not CODI.EST_RECORD_DYNAMIQUE( FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ) )		--| (c45347a/b/c/d)
	    then
	      declare
	        COMP_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, CONTEXT_TYPE ) ) );
	        COMP_BITS	: INTEGER := COMP_SIZE_BITS( COMP_TYPE );
	        COMP_BYTES  : INTEGER := COMP_BITS / CODI.STORAGE_UNIT;
	      begin
	        PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	        PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	        PUT_LINE( "namespace " & ANON & "_info" );
	        PUT_LINE( "  VAR SIZ__, D" );
	        PUT_LINE( "  VAR _COMP_SIZ, D" );
	        PUT_LINE( "  VAR _FST_1, D" );
	        PUT_LINE( "  VAR _LST_1, D" );
	        PUT_LINE( "end namespace" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	        PUT_LINE( tab & "CO_VAR" );								-- @data (1 composant)
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	        if  CODI.EST_ACCES( COMP_TYPE )  then
		CODE_EXP( E );
		PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( COMP_TYPE ) & "  " & LVL & ", " & ANON & "_disp, 0" );
	        else
		PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );					-- @DST
		PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );					-- LEN
		CODE_COMPOSITE_DATA_ADDRESS( E );							-- @SRC
		PUT_LINE( tab & "BLKMOV" );
	        end if;
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        CODI.CONTROLE_TAILLE;										--| lot Booch A22
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );
	      end;

	    elsif  CODI.EST_SELECTION_DYNAMIQUE( E )  then						-- option B : bornes dans l'objet
	      CODE_DOUBLET_DYNAMIQUE( E, ANON );

	    elsif  COMPOSANT_MULTIDIM  then
	    -- Lot 53 (dette D6, c64109b) : composant tableau inline multidimensionnel.  Pas
	    -- de bornes re-emises : le doublet temporaire pointe l'info ELABOREE de son
	    -- sous-type, a la disposition des types (toutes les dimensions), comme SELARG_
	    -- dans CODE_PROCEDURE_CALL : patron d'un sous-type NOMME, ou bloc _<comp>__type
	    -- d'un composant de record de sous-type anonyme.  Lot 58 : regle unique
	    -- CODE_INFO_COMPOSANT (et info locale pour X (I) a bornes elaborees).
	      PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	      PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	      CODE_OBJECT_ADDRESS( E );								-- @donnees dans la zone du parent
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	      CODE_INFO_COMPOSANT( E, ANON );							-- @info elaboree
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );				-- @doublet, comme les autres branches

	    elsif  ( E.TY = DN_SELECTED  or else  E.TY = DN_INDEXED  or else  E.TY = DN_ALL )
	      and then  D( SM_EXP_TYPE, E ) /= TREE_VOID
	      and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ).TY = DN_CONSTRAINED_ARRAY
	    then
	    -- OPERANDE COMPOSANT TABLEAU INLINE (H.V, HTABLE(I).HN) : un composant
	    -- tableau d'un record -- ou l'element tableau d'un tableau de tableaux --
	    -- ne possede PAS de doublet {_disp,__u} propre : seules ses donnees
	    -- vivent dans la zone du parent.  CODE_EXP laisserait l'@data seule,
	    -- et l'extraction [@+8] de SETUP_OPERAND lirait les DONNEES du composant
	    -- comme un pointeur d'info : segfault du bootstrap (GRMR_OPS.HASH_SEARCH,
	    -- A_17 /= HTABLE(HCODE).HN).  Meme remede que SELARG_ dans
	    -- CODE_PROCEDURE_CALL et que la branche DN_SLICE ci-dessus : fabriquer
	    -- un doublet temporaire adosse a une info locale aux bornes du sous-type
	    -- contraint du composant.
	      declare
	        SEL_TYPE		: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	        IDX_LIST		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, SEL_TYPE ) );
	        IDX_TYPE		: TREE;
	        RANGE_FIRST		: TREE		:= TREE_VOID;
	        RANGE_LAST		: TREE		:= TREE_VOID;
	      begin
	        POP( IDX_LIST, IDX_TYPE );

	        if  not IS_EMPTY( IDX_LIST )  then							-- style BRUYANT (piege n 53)
		PUT_LINE( "; CODE_ARRAY_OPERAND : composant tableau inline multi-dimensions non gere" );
		raise PROGRAM_ERROR;
	        end if;

	        declare
		IDX_RANGE : TREE	:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
	        begin
		if  IDX_RANGE /= TREE_VOID  then
		  RANGE_FIRST := D( AS_EXP1, IDX_RANGE );
		  RANGE_LAST  := D( AS_EXP2, IDX_RANGE );
		end if;
	        end;

					------------------
					VALIDER_LES_BORNES:
	        declare
		-- Perimetre elargi (temoin REC_ARR_TEST test 30, aout 2026) : la branche
		-- RE-EMET la borne au site d'emploi (CODE_EXP ci-dessous) -- sur ssi la
		-- valeur n'a pas pu changer depuis l'elaboration du type : litteral,
		-- CONSTANTE (immuable, LI plie ou Ld de sa cellule _disp -- la forme
		-- STRING(1..MAX_STRING) de LEX.LINE_OF_SOURCE), NOMBRE NOMME (statique).
		-- Discriminant (valeur dans l'objet parent) et variable (bornes de
		-- composant elaborees UNE fois au type, LRM 3.7) : re-evaluer mentirait
		-- -> refus bruyant conserve (piege n 53).  Remede DURABLE en vigilance :
		-- pointer __u sur le bloc _<comp>__type elabore au lieu de re-evaluer.
			--------------------
	          function	BORNE_RE_EMISSIBLE	( B : TREE )	return BOOLEAN
	          is	--------------------
	          begin
		  if  B = TREE_VOID  then
		    return FALSE;
		  elsif  B.TY = DN_NUMERIC_LITERAL  then
		    return TRUE;
		  elsif  B.TY = DN_USED_OBJECT_ID  or else  B.TY = DN_USED_NAME_ID  then
		    declare
		      DEFN	: TREE	:= D( SM_DEFN, B );
		    begin
		      return  DEFN.TY = DN_CONSTANT_ID  or else  DEFN.TY = DN_NUMBER_ID;
		    end;
		  else
		    return FALSE;
		  end if;
	          end	BORNE_RE_EMISSIBLE;
			------------------
	        begin
	          if  not BORNE_RE_EMISSIBLE( RANGE_FIRST )
		or else  not BORNE_RE_EMISSIBLE( RANGE_LAST )
	          then
		  PUT_LINE( "; CODE_ARRAY_OPERAND : composant tableau inline a bornes non re-emissibles (discriminant/variable) non gere" );
		  raise PROGRAM_ERROR;
	          end if;
	        end		VALIDER_LES_BORNES;
				------------------

	        PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	        PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	        PUT_LINE( "namespace " & ANON & "_info" );
	        PUT_LINE( "  VAR SIZ__, D" );
	        PUT_LINE( "  VAR _COMP_SIZ, D" );
	        PUT_LINE( "  VAR _FST_1, D" );
	        PUT_LINE( "  VAR _LST_1, D" );
	        PUT_LINE( "end namespace" );

	      -- @data du composant dans la zone du parent (DN_SELECTED ->
	      -- CODE_SELECTED(IS_SOURCE=>FALSE), DN_INDEXED -> CODE_INDEXED).
	        CODE_OBJECT_ADDRESS( E );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );

	      -- Info locale : bornes statiques du sous-type contraint du composant.
	        CODE_EXP( RANGE_FIRST );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        CODE_EXP( RANGE_LAST );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );

	        declare
		SEL_COMP_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, SEL_TYPE ) ) );
		SEL_COMP_BITS	: INTEGER := COMP_SIZE_BITS( SEL_COMP_TYPE );
	        begin
		PUT_LINE( tab & "LI"  & tab & IMAGE( SEL_COMP_BITS ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );

		PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
		PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );
		PUT_LINE( tab & "SUB" );
		PUT_LINE( tab & "INC" );
		PUT_LINE( tab & "CLAMP0" );
		PUT_LINE( tab & "LI"  & tab & IMAGE( SEL_COMP_BITS ) );
		PUT_LINE( tab & "MUL" );
		CODI.CONTROLE_TAILLE;										--| lot Booch A22
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	        end;

	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );		-- @doublet, comme les autres branches
	      end;

	    else
	      CODE_EXP( E );
	    end if;

	  end	CODE_ARRAY_OPERAND;
		------------------


			-----------------------
  procedure		CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE )
  is			-----------------------

-- Operateurs predefinis dont les operandes sont des TABLEAUX (LRM 3.6.2) :
--   "="  "/="	      : implantes par BLKCMP (lot D1)
--   "<"  "<="  ">"  ">=" : implantes par LEXCMP (lot D2)
--   "AND"  "OR"  "XOR"  "NOT" : implantes par BLKAND/BLKOU/BLKOUX/BLKNOT (lot D3)
-- Les deux operandes sont du meme type tableau (4.5.2) : CONTEXT_TYPE, qui fournit
-- la taille de composant et sert de repli aux agregats/litteraux sans SM_EXP_TYPE.
-- Convention : le resultat (BOOLEAN 0/1) est laisse seul sur la pile.

    COMP_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, CONTEXT_TYPE ) ) );
    COMP_BITS	: INTEGER		:= COMP_SIZE_BITS( COMP_TYPE );
    COMP_BYTES	: INTEGER		:= COMP_BITS / CODI.STORAGE_UNIT;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

    CMP_UID	:constant STRING	:= NEW_LABEL;
    ANON_G	:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CMP_UID & "_G";
    ANON_D	:constant STRING	:= ANONYMOUS_NAME_AT( PRM_2 ) & "_" & CMP_UID & "_D";
    ANON_R	:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CMP_UID & "_R";
    LBL_END	:constant STRING	:= NEW_LABEL;

    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, CONTEXT_TYPE );
    TYPE_STR	:constant STRING	:= TYPE_INFO_STR( CONTEXT_TYPE );
    DYN		: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )		--| lot 28
					   or else  DECLARATIONS.RECORD_A_VARIANTES( COMP_TYPE );			--| lot 34 : zones mortes
    NB_DIM	: NATURAL		:= 0;								--| lot 35 : dimensions du type

		-------------
    procedure	LONGUEUR_DIM	( ANON :STRING;  K :NATURAL )
    is		-------------
    -- Lot 35 : empile LST_K - FST_K + 1 (borne a 0), lus dans l'info de l'operande.
    begin
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".LST_" & IMAGE( K ) );
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".FST_" & IMAGE( K ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
    end	LONGUEUR_DIM;
	------------

		-------------
    procedure	SETUP_OPERAND	( E : TREE;  ANON : STRING )
    is		-------------
    -- Normalise l'operande en @doublet (litteral, tranche, agregat, expression)
    -- puis en extrait data_ptr, info_ptr et la longueur en OCTETS (bornee a 0).
    begin
      PUT_LINE( "VAR" & tab & ANON & "_data, " & CODI.T_ADR );
      PUT_LINE( "VAR" & tab & ANON & "_info, " & CODI.T_ADR );
      PUT_LINE( "VAR" & tab & ANON & "_len, " & CODI.T_ADR );

      CODE_ARRAY_OPERAND( E, ANON, CONTEXT_TYPE );				-- @doublet
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LA  ,  0" );
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_data" );
      PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_info" );

      -- LEN = (LST_1 - FST_1 + 1) * COMP_BYTES ; lot 35 : produit des longueurs
      -- de TOUTES les dimensions (offsets d'info : namespace du TYPE, n 99/100)
      LONGUEUR_DIM( ANON, 1 );							-- piege n 52 : CLAMP0
      for  K  in  2 .. NB_DIM  loop
        LONGUEUR_DIM( ANON, K );
        PUT_LINE( tab & "MUL" );
      end loop;
      if  COMP_BYTES /= 1  and then  not DYN  then					--| lot 28 : dynamique -> nombre de composants
        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
        PUT_LINE( tab & "MUL" );
      end if;
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_len" );

    end	SETUP_OPERAND;
	-------------
  begin
    declare											--| lot 35 : nombre de dimensions
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) ) ) );
      IDX	: TREE;
    begin
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NB_DIM := NB_DIM + 1;
      end loop;
    end;
    if  DYN  and then  ( OP_STR = """="""  or  OP_STR = """/=""" )  then
			--| Lot 28 : composants records DYNAMIQUES -- longueurs (nombres de
			--| composants) egales, puis egalite de records (lot 24) composant par
			--| composant, au pas lu dans l'info de l'operande gauche ; arret au
			--| premier composant different.  Un BLKCMP global serait faux : octets
			--| au-dela de __TAILLE d'un composant mutable, remplissage.
      SETUP_OPERAND( PRM_1, ANON_G );
      SETUP_OPERAND( PRM_2, ANON_D );
      declare
        ELEM	: TREE		:= DECLARATIONS.ELEMENT_TABLEAU( CONTEXT_TYPE );
        CA	:constant STRING	:= ANON_G & "_ca";
        CB	:constant STRING	:= ANON_D & "_cb";
        N	:constant STRING	:= ANON_G & "_n";
        PAS	:constant STRING	:= ANON_G & "_pas";
        BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
        VRAI	:constant STRING	:= LABEL_STR( NEW_LABEL );
        FAUX	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        PUT_LINE( "VAR " & CA & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & CB & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & N & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & PAS & ", " & CODI.T_ADR );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );				-- nombres de composants
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "BF" & tab & LBL_END );						-- le 0 restant EST le resultat
        PUT_LINE( tab & "DROP" );
        PUT( tab & "LID " & LVL & ", " & ANON_G & "_info, " );
        CODI.REGIONS_PATH( TYPE_NAME );
        PUT_LINE( TYPE_STR & ".COMP_SIZ" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
        PUT_LINE( tab & "SA  " & LVL & ", " & N );
        PUT_LINE( BOUCLE & ':' );
        PUT_LINE( tab & "LA  " & LVL & ", " & N );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & VRAI );
        CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, ELEM, CA, CB );		-- 0/1
        PUT_LINE( tab & "BF" & tab & FAUX );
        PUT_LINE( tab & "LA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & N );
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SA  " & LVL & ", " & N );
        PUT_LINE( tab & "BRA" & tab & BOUCLE );
        PUT_LINE( VRAI & ':' );
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "BRA" & tab & LBL_END );
        PUT_LINE( FAUX & ':' );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( LBL_END & ':' );
      end;
      if  OP_STR = """/="""  then
        PUT_LINE( tab & "LI"  & tab & "1" );
        PUT_LINE( tab & "OUX" );
      end if;

    elsif  DYN  then
      TROU( "CODE_COMPOSITE_OPERATOR tableau de records dynamiques : operateur non gere", CONTEXT_TYPE );

    elsif  OP_STR = """="""  or  OP_STR = """/="""  then

      if CODI.DEBUG then PUT_LINE( "; CODE composite " & OP_STR & ' ' & TYPE_STR ); end if;

      SETUP_OPERAND( PRM_1, ANON_G );
      SETUP_OPERAND( PRM_2, ANON_D );

      -- Longueurs egales ?  Longueurs differentes => FALSE (4.5.2) : c'est un
      -- resultat, pas une erreur.  Idiome DUP/BF/DROP du court-circuit.
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
      PUT_LINE( tab & "CEQ" );
      if  NB_DIM > 1  then								--| lot 35 (LRM 4.5.2) : meme nombre de
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );				--| composants dans CHAQUE dimension,
        PUT_LINE( tab & "LI" & tab & "0" );						--| sauf deux tableaux nuls (toujours
        PUT_LINE( tab & "CEQ" );								--| egaux)
        for  K  in  2 .. NB_DIM  loop
	LONGUEUR_DIM( ANON_G, K );
	LONGUEUR_DIM( ANON_D, K );
	PUT_LINE( tab & "CEQ" );
	if  K > 2  then
	  PUT_LINE( tab & "ET" );
	end if;
        end loop;
        PUT_LINE( tab & "OU" );
        PUT_LINE( tab & "ET" );
      end if;
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "BF" & tab & LBL_END );					-- le 0 restant EST le resultat
      PUT_LINE( tab & "DROP" );

      -- Contenus egaux ?  Convention BLKCMP (miroir BLKMOV) : pile = @A, LEN, @B.
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );
      PUT_LINE( tab & "BLKCMP" );									-- empile 0/1

      PUT_LINE( LBL_END & ':' );

      if  OP_STR = """/="""  then
        PUT_LINE( tab & "LI"  & tab & "1" );
        PUT_LINE( tab & "OUX" );									-- NOT booleen (piege n 5)
      end if;

    elsif  OP_STR = """<"""  or  OP_STR = """<="""  or  OP_STR = """>"""  or  OP_STR = """>="""  then

      -- Relationnels composites (lot D2, LRM 4.5.2) : ordre lexicographique,
      -- regle du prefixe.  LEXCMP normalise chaque composant a 64 bits (signe
      -- selon SGN), itere par composant (repe cmpsb inutilisable : little-endian
      -- multi-octets, signes) et empile -1/0/+1.  La confrontation a 0 par
      -- CLT/CLE/CGT/CGE rend le BOOLEAN -- contrat de nature scalaire respecte
      -- (piege n 55).  Les longueurs viennent de SETUP_OPERAND, en octets,
      -- bornees a 0 par CLAMP0 (piege n 52) : tableaux nuls couverts.
      -- LRM 4.5.2 : composants necessairement DISCRETS (le front-end rejette
      -- le reste) -- signe ssi INTEGER, non signe pour enumeres/CHARACTER/BOOLEAN.

      if CODI.DEBUG then PUT_LINE( "; CODE composite " & OP_STR & ' ' & TYPE_STR ); end if;

      SETUP_OPERAND( PRM_1, ANON_G );
      SETUP_OPERAND( PRM_2, ANON_D );

      declare
        SGN : STRING( 1 .. 1 ) := "0";									-- enumeres, CHARACTER, BOOLEAN
      begin
        if  COMP_TYPE.TY = DN_INTEGER
        or  COMP_TYPE.TY = DN_UNIVERSAL_INTEGER  then
	SGN := "1";										-- composants signes
        end if;

        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len"  );
        PUT_LINE( tab & "LEXCMP" & tab & IMAGE( COMP_BYTES ) & ", " & SGN );
      end;

      PUT_LINE( tab & "LI"  & tab & "0" );								-- lexcmp ? 0
      if	  OP_STR = """<"""	 then  PUT_LINE( tab & "CLT" );
      elsif OP_STR = """<="""  then  PUT_LINE( tab & "CLE" );
      elsif OP_STR = """>"""	 then  PUT_LINE( tab & "CGT" );
      else		       PUT_LINE( tab & "CGE" );
      end if;

    elsif  OP_STR = """AND"""  or  OP_STR = """OR"""  or  OP_STR = """XOR"""  or  OP_STR = """NOT"""  then

      -- Logiques composites (lot D3, LRM 4.5.1) : composants BOOLEAN, un octet
      -- par composant (piege n 56), valeurs 0/1 -> operations octet a octet.
      -- Bornes du resultat = celles de l'operande GAUCHE (4.5.1) : le __u du
      -- resultat REUTILISE l'info de G ; seule la data est allouee (co-pile,
      -- meme idiome que la concat).  NOT est unaire : PRM_2 = PRM_1, ignore.
      -- PILIER CHECKS (E-B) : l'egalite des longueurs est CONTROLEE (4.5.1),
      -- CONSTRAINT_ERROR par STANDARD.ce_raise_ -- la RESTRICTION D3 est soldee.
      -- L'operation itere LEN_G octets, garanti = LEN_D (checks ON).

      if CODI.DEBUG then PUT_LINE( "; CODE composite " & OP_STR & ' ' & TYPE_STR ); end if;

      -- Doublet resultat : les deux VAR doivent rester ADJACENTES
      -- ([@] = data_ptr, [@+8] = info_ptr).
      PUT_LINE( "VAR" & tab & ANON_R & "_disp, " & CODI.T_ADR );
      PUT_LINE( "VAR" & tab & ANON_R & "__u, " & CODI.T_ADR );

      SETUP_OPERAND( PRM_1, ANON_G );
      if  OP_STR /= """NOT"""  then
        SETUP_OPERAND( PRM_2, ANON_D );

        -- ---- PILIER CHECKS (E-B) : LEN_G = LEN_D (LRM 4.5.1) ----
        -- Longueurs en OCTETS = nombre de composants (BOOLEAN, 1 octet --
        -- piege n 56), deja bornees a 0 par CLAMP0 dans SETUP_OPERAND :
        -- deux tableaux nuls sont EGAUX, aucune levee (piege n 52).
        -- Effet de pile net NUL : s'insere sans toucher la suite.
        if  CODI.CHECKS_ENABLED  then
	PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
	PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
      end if;

      -- ---- data resultat : LEN_G octets sur la co-pile ----
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
      PUT_LINE( tab & "CO_VAR" );					-- depile taille, empile @data_res
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "_disp" );

      -- ---- descripteur : bornes de l'operande gauche (4.5.1) ----
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_info" );
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "__u" );

      -- ---- copie G -> R (convention BLKMOV : @DST, LEN, @SRC) ----
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_R & "_disp" );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );
      PUT_LINE( tab & "BLKMOV" );

      -- ---- application de l'operateur sur place ----
      if  OP_STR = """NOT"""  then
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_R & "_disp" );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );
        PUT_LINE( tab & "BLKNOT" );
      else
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_R & "_disp" );	-- @DST
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len"  );	-- LEN
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );	-- @SRC
        if    OP_STR = """AND"""  then  PUT_LINE( tab & "BLKAND" );
        elsif OP_STR = """OR"""   then  PUT_LINE( tab & "BLKOU"  );
        else			PUT_LINE( tab & "BLKOUX" );
        end if;
      end if;

      -- ---- @doublet resultat sur la pile ----
      PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );

    else
      -- DEFAUT DOCUMENTE (vague 5) : stub BRUYANT equilibre (pieges n 53
      -- et 55) -- nature @doublet, operande gauche normalise, traceable.
      -- Volontairement NON fatal : garder tant que les pieges le couvrent.
      PUT_LINE( "; CODE_COMPOSITE_OPERATOR : " & OP_STR & " NON TRAITE -- resultat force = operande gauche" );
      CODE_ARRAY_OPERAND( PRM_1, ANON_G, CONTEXT_TYPE );		-- @doublet
    end if;

  end	CODE_COMPOSITE_OPERATOR;
	-----------------------


	----------
end	COMPOSITES;
	----------
