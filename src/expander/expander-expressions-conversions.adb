------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				-----------
	package body		CONVERSIONS
				-----------
is

	-- Conversions (LRM 4.6), qualifications (LRM 4.7), tests d'appartenance (LRM 4.5.2).

  package CODI	renames EXPANDER.UTILS;
  use CODI;



			---------------------------
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
							  DOUBLET_GARANTI :BOOLEAN := FALSE )
  is			---------------------------
	--| Lot 41 : DOUBLET_GARANTI, l'appelant garantit l'@doublet de l'operande quelle que
	--| soit sa forme (CODE_RETURN : litteral, agregat, tranche, concatenation...).
	--| Conversion vers un type tableau (LRM 4.6 ; AI83-00313) : cible NON contrainte (lot 22),
	--| cible CONTRAINTE (lot 23, plus bas : longueurs et nouveau doublet).
	--| Pile : @doublet de l'operande [ @donnees | @info ], PRESERVE (le resultat est cet @doublet :
	--| memes donnees, memes bornes ; les types d'indice sont convertibles a representation egale).
	--| Controles, CONSTRAINT_ERROR :
	--|   1. la contrainte du sous-type des composants est la meme pour l'operande et pour la cible ;
	--|   2. pour chaque dimension NON NULLE de l'operande, ses bornes appartiennent au sous-type
	--|      d'indice correspondant de la cible (CODE_RANGE_CHECK).
	--| Bornes lues dans l'info de l'operande, aux offsets symboliques FST_k / LST_k du type cible
	--| (disposition ne dependant que du nombre de dimensions : idiome CODE_FIRST_LAST, parametre).

    SRC_BASE	: TREE		:= FULL_TYPE_VIEW( SRC_TYPE );
    TGT		: TREE		:= FULL_TYPE_VIEW( TARGET_TYPE );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    CVI		:constant STRING	:= "CVI_" & NEW_LABEL;						-- cellule : @info de l'operande
    IDX_S		: SEQ_TYPE;
    IDX		: TREE;
    K		: INTEGER		:= 0;

			-------------
    procedure		BORNE_STATIQUE	( EXP :TREE;  OK :out BOOLEAN;  V :out LONG_INTEGER )
    is			-------------
      SV	: TREE;
    begin
      OK := FALSE;  V := 0;
      if  EXP = TREE_VOID  or else  EXP.TY not in CLASS_EXP  then  return;  end if;
      if  EXP.TY = DN_USED_NAME_ID  or else  EXP.TY = DN_USED_OP  then
        return;											--| pas de sm_value (STATIC_BOUND_VALUE)
      end if;
      SV := D( SM_VALUE, EXP );
      if  SV = TREE_VOID  then  return;  end if;
      if  ( SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL )  or else  SV.TY = DN_NUM_VAL  then
        V := LONG_INTEGER'VALUE( PRINT_NUM( SV ) );  OK := TRUE;
      end if;
    end	BORNE_STATIQUE;
	-------------

			-------------
    procedure		CHARGER_BORNE	( S :TREE;  IS_LAST :BOOLEAN )				--| idiome LOAD_BOUND de CODE_RANGE_CHECK
    is			-------------
      NOM	:constant TREE	:= D( XD_SOURCE_NAME, S );
      NIV	:constant INTEGER	:= DI( CD_LEVEL, S );
    begin
      PUT( tab & OPER_LOAD_STR( S ) & tab & IMAGE( NIV ) & ", " );
      if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, NOM ).TY = DN_PACKAGE_ID  then
        REGIONS_PATH( NOM );
      end if;
      PUT( TYPE_INFO_STR( S ) & "." );
      if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;
    end	CHARGER_BORNE;
	-------------

			----------
    function		A_SON_INFO	( S :TREE )	return BOOLEAN				--| bornes elaborees dans _S.FST / _S.LST :
    is			----------								--| ni sous-type anonyme (piege n 80), ni base
    begin
      if  S = D( SM_BASE_TYPE, S )  then  return  FALSE;  end if;
      if  D( CD_LEVEL, S ).PT = P  and then  D( CD_LEVEL, S ).TY = DN_VIRGIN  then  return  FALSE;  end if;	--| lot 83
      return  not ( D( XD_SOURCE_NAME, S ) = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, S ) )
		and then  ( D( XD_SOURCE_NAME, S ).TY not in CLASS_TYPE_NAME
			  or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) /= S ) );
    end	A_SON_INFO;
	----------

			--------------
    function		MEME_PRECISION	( S, T :TREE )	return BOOLEAN				--| lot 83 : DIGITS (flottants) ou DELTA
    is			--------------								--| (fixes) egaux
      use ENTIERS_EXACTS;
      ACC_S	: TREE	:= D( SM_ACCURACY, S );
      ACC_T	: TREE	:= D( SM_ACCURACY, T );
    begin
      if  S.TY = DN_FLOAT  then
        return  MODELE_FLOTTANT( S, 'D' ) = MODELE_FLOTTANT( T, 'D' );
      end if;
      if  ACC_S = ACC_T  then  return  TRUE;  end if;
      if  ACC_S = TREE_VOID  or else  ACC_T = TREE_VOID  then  return  FALSE;  end if;
      return  EGAL( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, ACC_S ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, ACC_T ) ) ) ),
		  PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, ACC_T ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, ACC_S ) ) ) ) );
    end	MEME_PRECISION;
	--------------

			-----------------
    function		MEME_BORNE_REELLE	( E1, E2 :TREE )	return BOOLEAN				--| lot 83 : bornes reelles statiques egales
    is			-----------------
      use ENTIERS_EXACTS;
      V1, V2	: TREE;
    begin
      if  E1 = TREE_VOID  or else  E2 = TREE_VOID
        or else  E1.TY not in CLASS_EXP  or else  E2.TY not in CLASS_EXP
        or else  E1.TY = DN_USED_NAME_ID  or else  E2.TY = DN_USED_NAME_ID
        or else  E1.TY = DN_USED_OP  or else  E2.TY = DN_USED_OP
      then
        return  FALSE;
      end if;
      V1 := D( SM_VALUE, E1 );  V2 := D( SM_VALUE, E2 );
      if  V1 = TREE_VOID  or else  V2 = TREE_VOID  or else  V1.PT = HI  or else  V2.PT = HI
        or else  V1.TY /= DN_REAL_VAL  or else  V2.TY /= DN_REAL_VAL
      then
        return  FALSE;
      end if;
      return  EGAL( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, V1 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, V2 ) ) ) ),
		  PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, V2 ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, V1 ) ) ) ) );
    end	MEME_BORNE_REELLE;
	-----------------

			-------------------
    procedure		CONTROLE_COMPOSANTS	( CS0, CT0 :TREE )
    is			-------------------
      CS	: TREE	:= FULL_TYPE_VIEW( CS0 );
      CT	: TREE	:= FULL_TYPE_VIEW( CT0 );
      OK1, OK2, OK3, OK4	: BOOLEAN;
      F1, L1, F2, L2		: LONG_INTEGER;
    begin
      if  CS0 = CT0  or else  CS = CT  then  return;  end if;						--| meme sous-type : rien a controler

      if  ( CS.TY = DN_INTEGER  or else  CS.TY = DN_ENUMERATION )
        and then  CS.TY = CT.TY
      then
        if  CS = D( SM_BASE_TYPE, CS )  and then  CT = D( SM_BASE_TYPE, CT )  then
	return;											--| ni l'un ni l'autre contraint
        end if;
        BORNE_STATIQUE( D( AS_EXP1, D( SM_RANGE, CS ) ), OK1, F1 );
        BORNE_STATIQUE( D( AS_EXP2, D( SM_RANGE, CS ) ), OK2, L1 );
        BORNE_STATIQUE( D( AS_EXP1, D( SM_RANGE, CT ) ), OK3, F2 );
        BORNE_STATIQUE( D( AS_EXP2, D( SM_RANGE, CT ) ), OK4, L2 );
        if  OK1  and then  OK2  and then  OK3  and then  OK4  then
	if  F1 /= F2  or else  L1 /= L2  then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );						--| contraintes statiques differentes
	end if;
	return;
        end if;
        if  A_SON_INFO( CS )  and then  A_SON_INFO( CT )  then						--| contraintes dynamiques : bornes elaborees
	CHARGER_BORNE( CS, IS_LAST => FALSE );  CHARGER_BORNE( CT, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHARGER_BORNE( CS, IS_LAST => TRUE );   CHARGER_BORNE( CT, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
      end if;

      if  ( CS.TY = DN_FLOAT  or else  CS.TY = DN_FIXED )  and then  CS.TY = CT.TY  then		--| lot 83 : LRM 4.6, reels : meme DIGITS ou
        if  not MEME_PRECISION( CS, CT )  then								--| meme DELTA (statiques, LRM 3.5.7, 3.5.9),
	PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );						--| puis meme intervalle
	return;
        end if;
        if  D( SM_RANGE, CS ) = D( SM_RANGE, CT )
	or else  ( MEME_BORNE_REELLE( D( AS_EXP1, D( SM_RANGE, CS ) ), D( AS_EXP1, D( SM_RANGE, CT ) ) )
		 and then  MEME_BORNE_REELLE( D( AS_EXP2, D( SM_RANGE, CS ) ), D( AS_EXP2, D( SM_RANGE, CT ) ) ) )
        then
	return;
        end if;
        if  A_SON_INFO( CS )  and then  A_SON_INFO( CT )  then
	CHARGER_BORNE( CS, IS_LAST => FALSE );  CHARGER_BORNE( CT, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHARGER_BORNE( CS, IS_LAST => TRUE );   CHARGER_BORNE( CT, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
      end if;

      TROU( "CODE_CONVERSION vers tableau : contrainte des composants non comparable", CT );
    end	CONTROLE_COMPOSANTS;
	-------------------

			----------
    function		OFS_BORNE	( N, K :INTEGER;  IS_LAST :BOOLEAN )	return INTEGER
    is			----------
	--| Offset de FST_k (LST_k : + 4) dans un bloc info a N dimensions (USEINFO_OFFSETS) :
	--| SIZ, COMP_SIZ, FST_N, LST_N, puis SIZ_k, FST_k, LST_k pour k = N-1 .. 1.
      OFS	: INTEGER;
    begin
      if  K = N  then  OFS := 8;  else  OFS := 20 + 12 * ( N - 1 - K );  end if;
      if  IS_LAST  then  OFS := OFS + 4;  end if;
      return  OFS;
    end	OFS_BORNE;
	----------

			----------------
    procedure		CIBLE_CONTRAINTE
    is			----------------
	--| Lot 23 (LRM 4.6) : cible CONTRAINTE T.  Controles : composants (comme ci-dessus), puis
	--| « for each component of the operand there is a matching component of the target subtype,
	--| and vice versa » : longueurs egales dimension par dimension, sauf si l'operande et la cible
	--| sont tous deux sans composant.  Resultat : NOUVEAU doublet { donnees de l'operande,
	--| info de T } dans deux cellules de cadre -- les bornes du resultat sont celles de T
	--| (glissement), pour tout consommateur (meme motif que WRAP_COMPOSITE_ACTUAL_DOUBLET).
      CVD	:constant STRING	:= "CVD_" & NEW_LABEL;
      SAUT	:constant STRING	:= NEW_LABEL;
      NDIM	: INTEGER		:= 0;
      TGT_NIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, TGT ) );

			-------
      procedure		LG_OPER	( K :INTEGER )							--| longueur de la dimension K de l'operande
      is			-------
      begin
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
        PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( NDIM, K, IS_LAST => TRUE ) ) );
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
        PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( NDIM, K, IS_LAST => FALSE ) ) );
        PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
      end	LG_OPER;
	-------

			-------
      procedure		LG_CIBLE	( K :INTEGER )							--| longueur de la dimension K de T (_T._FST_k)
      is			-------
		-----
        procedure	BORNE	( NOM :STRING )
        is		-----
        begin
	PUT( tab & "LD  " & TGT_NIV & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
	PUT_LINE( TYPE_INFO_STR( TGT ) & "." & NOM & IMAGE( K ) );
        end	BORNE;
	-----
      begin
        BORNE( "_LST_" );  BORNE( "_FST_" );
        PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
      end	LG_CIBLE;
	-------

    begin
      if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL
        and then  not DOUBLET_GARANTI
      then
        return;											--| forme non recensee : identite (comportement
      end if;											--| anterieur, sans controle ni glissement)

      CONTROLE_COMPOSANTS( D( SM_COMP_TYPE, SRC_BASE ), D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TGT ) ) ) );

      IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TGT ) ) ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;

      PUT_LINE( "VAR" & tab & CVI & ", " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );					-- @info = [@doublet + 8]
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVI );

      for  K in 1 .. NDIM  loop									-- operande sans composant ?
        LG_OPER( K );
        if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
      for  K in 1 .. NDIM  loop									-- cible sans composant ?
        LG_CIBLE( K );
        if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "BT" & tab & SAUT );								-- les deux : appariement vide
      for  K in 1 .. NDIM  loop									-- longueurs egales
        LG_OPER( K );  LG_CIBLE( K );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
      PUT_LINE( SAUT & ":" );

      PUT_LINE( "VAR" & tab & CVD & "_disp, " & CODI.T_ADR );							-- nouveau doublet, 2 qwords adjacents
      PUT_LINE( "VAR" & tab & CVD & "__u, " & CODI.T_ADR );
      PUT_LINE( tab & "LA" & tab & ", 0" );								-- @donnees de l'operande
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVD & "_disp" );
      PUT( tab & "LA  " & TGT_NIV & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
      PUT_LINE( TYPE_INFO_STR( TGT ) & ".use__info" );							-- info de T
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVD & "__u" );
      PUT_LINE( tab & "LVA " & LVL_STR & ", " & CVD & "_disp" );
    end	CIBLE_CONTRAINTE;
	----------------

  begin
    if  SRC_BASE.TY = DN_CONSTRAINED_ARRAY  then
      SRC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SRC_BASE ) );
    end if;

    if  ( SRC_EXP.TY = DN_SELECTED  or else  SRC_EXP.TY = DN_INDEXED )					--| lot 83 : composant tableau (R.C, A (I)) :
      and then  not DOUBLET_GARANTI									--| CODE_EXP a laisse @donnees ; doublet
      and then  INFO_COMPOSANT_DISPONIBLE( SRC_EXP )							--| { donnees, info du composant } dans le
    then													--| cadre (motif des actuels selectes)
      declare
        ANON	:constant STRING	:= "__CVC" & NEW_LABEL;
      begin
        PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
        PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );
        CODE_INFO_COMPOSANT( SRC_EXP, ANON );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );
        PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );
      end;
    end if;

    if  TGT.TY = DN_CONSTRAINED_ARRAY  then
      CIBLE_CONTRAINTE;
      return;
    end if;

    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL
      and then  not ( ( SRC_EXP.TY = DN_SELECTED  or else  SRC_EXP.TY = DN_INDEXED )			--| lot 83 : doublet fabrique ci-dessus
		  and then  INFO_COMPOSANT_DISPONIBLE( SRC_EXP ) )
    then
      TROU( "CODE_CONVERSION vers tableau non contraint : forme d'operande", SRC_EXP );				--| @doublet non garanti
    end if;

    CONTROLE_COMPOSANTS( D( SM_COMP_TYPE, SRC_BASE ), D( SM_COMP_TYPE, TGT ) );					-- 1. composants

    PUT_LINE( "VAR" & tab & CVI & ", " & CODI.T_ADR );							-- 2. bornes, dimension par dimension
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );					-- @info = [@doublet + 8]
    PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVI );
    IDX_S := LIST( D( SM_INDEX_S, TGT ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      if  IDX.TY = DN_INDEX  then  IDX := D( SM_TYPE_SPEC, IDX );  end if;
      declare
        SAUT	:constant STRING	:= NEW_LABEL;

		-----
        procedure	BORNE	( NOM :STRING )
        is	-----
        begin
	PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
	PUT( tab & "LD" & tab & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
	PUT_LINE( TYPE_INFO_STR( TGT ) & "." & NOM & IMAGE( K ) );

        end	BORNE;
		-----

      begin
        BORNE( "LST_" );  BORNE( "FST_" );
        PUT_LINE( tab & "CLT" );									-- LST < FST : dimension nulle, pas de controle
        PUT_LINE( tab & "BT" & tab & SAUT );
        BORNE( "FST_" );  CODE_RANGE_CHECK( IDX );  PUT_LINE( tab & "DROP" );
        BORNE( "LST_" );  CODE_RANGE_CHECK( IDX );  PUT_LINE( tab & "DROP" );
        PUT_LINE( SAUT & ":" );
      end;
    end loop;

  end	CONTROLE_CONVERSION_TABLEAU;
	---------------------------


			------------------
  procedure		CONVERTIR_SCALAIRE	( SRC_BRUT, TARGET_TYPE :TREE )
  is			------------------
		--| Lot 2 bis (LRM 4.6) : la valeur hors du TYPE DE BASE de la cible leve ici CONSTRAINT_ERROR.
		--| CODE_RANGE_CHECK, chez l'appelant, s'elide quand la cible est son propre type de base
		--| (INTEGER, type NOUVEAU is new INTEGER) : INTEGER( L ) tronquait en silence a 32 bits.
		--| Convertit la valeur scalaire au sommet de la pile, du type SRC_BRUT à la représentation de
		--| TARGET_TYPE (vue complète).  Sans contrôle de gamme : à la charge de l'appelant.
		--| Extrait de CODE_CONVERSION pour la recopie des actuels convertis (LRM 6.4.1).
    SRC_TYPE	: TREE		:= FULL_TYPE_VIEW( SRC_BRUT );

			-------------
    procedure		BORNES_DE_BASE	( T :TREE;  BAS, HAUT :out LONG_INTEGER;  CONNUES :out BOOLEAN )
    is			-------------
		--| Bornes du type de base de T, si T est entier et si elles sont statiques et tiennent dans 64 bits.
      use ENTIERS_EXACTS;
      BASE	: TREE;
      R		: TREE;
      B1, B2	: ENTIER_EXACT;
    begin
      BAS := 0;  HAUT := 0;  CONNUES := FALSE;
      if  T.TY /= DN_INTEGER  then  return;  end if;
      BASE := D( SM_BASE_TYPE, T );
      if  BASE = TREE_VOID  or else  BASE.TY /= DN_INTEGER  then  return;  end if;
      R := D( SM_RANGE, BASE );
      if  R = TREE_VOID  or else  R.TY /= DN_RANGE
        or else  D( SM_VALUE, D( AS_EXP1, R ) ) = TREE_VOID  or else  D( SM_VALUE, D( AS_EXP2, R ) ) = TREE_VOID
      then
        return;
      end if;
      B1 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP1, R ) ) ) );
      B2 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP2, R ) ) ) );
      if  TIENT_64( B1 )  and then  TIENT_64( B2 )  then
        BAS := VALEUR_64( B1 );  HAUT := VALEUR_64( B2 );  CONNUES := TRUE;
      end if;
    end	BORNES_DE_BASE;
	--------------

		------------------
    procedure	CONTROLE_DE_BASE
    is		------------------
		--| Valeur entiere au sommet, preservee.  Rien si la cible est un sous-type (l'appelant controle)
		--| ou si le type de base de la source est inclus dans celui de la cible.
      S_BAS, S_HAUT	: LONG_INTEGER;
      C_BAS, C_HAUT	: LONG_INTEGER;
      S_OK, C_OK	: BOOLEAN;
    begin
      if  TARGET_TYPE.TY /= DN_INTEGER  or else  TARGET_TYPE /= D( SM_BASE_TYPE, TARGET_TYPE )  then
        return;
      end if;
      BORNES_DE_BASE( SRC_TYPE,    S_BAS, S_HAUT, S_OK );
      BORNES_DE_BASE( TARGET_TYPE, C_BAS, C_HAUT, C_OK );
      if  S_OK  and then  C_OK  and then  S_BAS >= C_BAS  and then  S_HAUT <= C_HAUT  then
        return;
      end if;
      CODE_CONTROLE_TYPE_DE_BASE( TARGET_TYPE, "STANDARD.ce_raise_" );
    end	CONTROLE_DE_BASE;
	----------------

		--------------------
    procedure	CONTROLE_AVANT_CVTFIR
    is		--------------------
		--| Flottant au sommet, preserve.  Cible de 64 bits : CVTFIR d'un flottant hors de -2**63 .. 2**63-1
		--| rend un entier de 64 bits quelconque, qu'aucun controle ulterieur ne reconnait.  Le controle
		--| precede donc la conversion.  LONG_INTEGER'LAST devient 2.0**63 exactement en double : FCGE.
      BAS, HAUT	: LONG_INTEGER;
      OK		: BOOLEAN;
    begin
      BORNES_DE_BASE( TARGET_TYPE, BAS, HAUT, OK );
      if  not CODI.CHECKS_ENABLED  or else  not OK  or else  HAUT /= LONG_INTEGER'LAST  then
        return;
      end if;
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( LONG_INTEGER'FIRST ) );
      PUT_LINE( tab & "CVTIF" );
      PUT_LINE( tab & "FCLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( LONG_INTEGER'LAST ) );
      PUT_LINE( tab & "CVTIF" );
      PUT_LINE( tab & "FCGE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end	CONTROLE_AVANT_CVTFIR;
	---------------------

  begin
    case  TARGET_TYPE.TY  is
  when DN_INTEGER | DN_ENUMERATION =>
				--------------
				INTEGER_TARGET:
    begin
      if  SRC_TYPE.TY = DN_FLOAT  or else  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then			-- Verifier si la source est flottante (conversion float -> entier) ;
												--| lot 94 : litteral reel non plie (copie d'instance, cc1227a)
        CONTROLE_AVANT_CVTFIR;									--| lot 2 bis
        PUT_LINE( tab & "CVTFIR" );								-- double -> entier ARRONDI au plus proche (LRM 4.6(7) ; mi-chemin :
												--| pair, admis par 4.6(7)) ; CVTFI tronquait (c46012a..k)

      elsif  SRC_TYPE.TY = DN_FIXED  then

				------------
				FIXED_TO_INT:
        begin
	  declare
		SMALL_VAL : TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		NUMER	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
		DENOM	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	  begin
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUMER ) );
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM ) );
		PUT_LINE( tab & "CVTXI" );
	  end;

        end		FIXED_TO_INT;
			------------
      end if;
      CONTROLE_DE_BASE;									--| lot 2 bis : INTEGER( L )

    end	INTEGER_TARGET;
		--------------

  when DN_FLOAT =>										-- Cible FLOAT
			------------
			FLOAT_TARGET:
    begin
      if  SRC_TYPE.TY /= DN_FLOAT  and  SRC_TYPE.TY /= DN_UNIVERSAL_REAL  then				-- Si la source n'est pas deja flottante, convertir entier -> float

        if  SRC_TYPE.TY = DN_FIXED  then								-- Source FIXED
				--------------
				FIXED_TO_FLOAT:
	begin
					-------------------------
					FIXED_TO_FLOAT_USUAL:
		declare
		  SOURCE_SMALL	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		  NUMER_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		  DENOM_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		begin
		  PUT_LINE( tab & "CVTIF" );								-- La mantisse fixed est deja au sommet de la pile.

		  if  NUMER_SMALL /= 1  then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FMUL" );
		  end if;

		  if DENOM_SMALL /= 1 then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FDIV" );
		  end if;
		end	FIXED_TO_FLOAT_USUAL;
			--------------------
	end FIXED_TO_FLOAT;
		--------------


        else
	PUT( tab &	"CVTIF" );								-- conversion entier signe 64 -> double IEEE 754
	if  CODI.DEBUG  then
	  PUT( TAB50 & "; CODE_CONVERSION FLOAT TARGET FROM " & NODE_NAME'IMAGE( SRC_TYPE.TY ) );
	end if;
	NEW_LINE;
        end if;
      end if;
			-- float->float :	no-op, meme representation IEEE 754 double
    end	FLOAT_TARGET;
		------------

  when DN_FIXED =>										-- Cible FIXED
				------------
				FIXED_TARGET:
    declare
      SRC_TYPE	: TREE	:= SRC_BRUT;									-- la vue non percée, comme avant
      TARGET_SMALL	: TREE	:= D( CD_IMPL_SMALL, TARGET_TYPE );

    begin
        if  SRC_TYPE.TY = DN_INTEGER  or  SRC_TYPE.TY = DN_UNIVERSAL_INTEGER  then			-- INTEGER deja empile (lot 67 : FIX (3),
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );				-- litteral universel ; il restait non converti)
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );				-- NUMER
	PUT_LINE( tab & "CVTIX" );

        elsif  SRC_TYPE.TY = DN_FLOAT  or  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then				-- LONG_FLOAT deja empile
				--------------------
				FLOAT_TO_FIXED_USUAL:
	declare
	  NUMER_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
	  DENOM_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );

	begin
	  if  DENOM_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FMUL" );
	  end if;

	  if  NUMER_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FDIV" );
	  end if;

	  PUT_LINE( tab & "CVTFIR" );

        end	FLOAT_TO_FIXED_USUAL;
		--------------------

        elsif  SRC_TYPE.TY = DN_FIXED  and then  TARGET_TYPE /= SRC_TYPE  then
	declare										-- rX deja empile
	  use ENTIERS_EXACTS;
	  SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	begin										--| lot 43 : termes exacts
	  FIXES.EMIT_FIXED_RESCALE( PRODUIT( FIXES.TERME_SMALL( SS, TRUE ), FIXES.TERME_SMALL( TARGET_SMALL, FALSE ) ),
			    PRODUIT( FIXES.TERME_SMALL( SS, FALSE ), FIXES.TERME_SMALL( TARGET_SMALL, TRUE ) ) );		-- identite si rationnels reduits egaux
	end;
        end if;
												-- A COMPLETER pour FIXED vers FIXED
    end	FIXED_TARGET;
		------------

    when others =>
      null;
    end case;

  end	CONVERTIR_SCALAIRE;
	------------------


			---------------
  procedure		CODE_CONVERSION		( CONVERSION :TREE )
  is			---------------

    SRC_EXP	: TREE		:= D( AS_EXP,      CONVERSION );
    SRC_TYPE	: TREE		:= D( SM_EXP_TYPE, SRC_EXP );
    TARGET_TYPE	: TREE		:= D( SM_EXP_TYPE, CONVERSION );
    STATIC_VAL	: TREE		:= D( SM_VALUE,    CONVERSION );

  begin
    if  STATIC_VAL /= TREE_VOID									-- VOIR STATIC VAL REELLE ?
    and then  ( ( STATIC_VAL.PT = HI  and then  STATIC_VAL.NOTY = DN_NUM_VAL )
	      or else  STATIC_VAL.TY = DN_NUM_VAL )
    then
      if  FULL_TYPE_VIEW( TARGET_TYPE ).TY = DN_FIXED  then					--| lot 67 : FIX (3), entier statique vers un fixe :
        declare										--| representant exact trunc( v . Ds / Ns ) (LRM 4.6)
	use ENTIERS_EXACTS;
	SMALL	: TREE		:= D( CD_IMPL_SMALL, FULL_TYPE_VIEW( TARGET_TYPE ) );
	V	: ENTIER_EXACT;
	REP	: ENTIER_EXACT;
        begin
	if  STATIC_VAL.PT = HI  then
	  V := EXACT( LONG_INTEGER( DI( SM_VALUE, CONVERSION ) ) );
	else
	  V := LIRE( PRINT_NUM( STATIC_VAL ) );
	end if;
	REP := QUOTIENT( PRODUIT( V, LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		       LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) );
	if  TIENT_64( REP )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( REP ) );
	else
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| hors du type de base
	  PUT_LINE( tab & "LI" & tab & "0" );
	end if;
        end;

      elsif  STATIC_VAL.PT = HI  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, CONVERSION ) ) );
      else
        FIXES.CODE_VALEUR_STATIQUE( STATIC_VAL, TARGET_TYPE );						--| lot 2 bis : INTEGER( 2_147_483_648 ), hors
      end if;											--| du type de base : CONSTRAINT_ERROR

      if  TARGET_TYPE.TY = DN_FLOAT  then
        PUT_LINE( tab & "CVTIF" );
      end if;

    elsif  VALEUR_FIXE_STATIQUE( CONVERSION, TARGET_TYPE ) /= TREE_VOID  then					--| lot 67 : conversion pliee par le frontal
      CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( CONVERSION, TARGET_TYPE ),					--| (FIX (3), valeur reelle 3) : representant exact
			 FULL_TYPE_VIEW( TARGET_TYPE ) );

    elsif  VALEUR_FIXE_STATIQUE( SRC_EXP, TARGET_TYPE ) /= TREE_VOID  then					--| lot 42 : operande reel statique vers un
      CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( SRC_EXP, TARGET_TYPE ),					--| fixe : valeur exacte du frontal (LRM 4.9),
			 FULL_TYPE_VIEW( TARGET_TYPE ) );						--| pas le calcul flottant de l'expression

    else
	-- F-D : le multiplicatif fixed n'a QUE la conversion comme
	-- consommateur (universal_fixed jamais materialise). Intercepter
	-- AVANT de coder la source, sinon garde F-A. Critere IDENTIQUE a
	-- celui de la garde (operandes DN_FIXED) : interception >= garde
	-- par construction. NB : SM_EXP_TYPE ABSENT sur le FUNCTION_CALL
	-- ne se teste PAS (sentinelle VOID/NIL incertaine -- lecon F-3).
      if  FULL_TYPE_VIEW( TARGET_TYPE ).TY = DN_FIXED
      and then  SRC_EXP.TY = DN_FUNCTION_CALL
      and then  FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ).TY in CLASS_DESIGNATOR		--| lot 81 : pas T'SUCC (X) (c34002a)
      and then  D( SM_DEFN, FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ) ).TY = DN_BLTN_OPERATOR_ID	-- pas un "*" utilisateur
      then											--| lot 105 : STANDARD."*" (X, Y) (c35a08b)
        declare
	OP	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, FIXES.NOM_OPERATEUR( D( AS_NAME, SRC_EXP ) ) ) );
	PRM_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, SRC_EXP ) );
	PRM_1, PRM_2	: TREE;
	T1, T2	: TREE;
        begin
	if  OP = """*"""  or else  OP = """/"""  then
	  POP( PRM_S, PRM_1 );
	  POP( PRM_S, PRM_2 );
	  T1 := D( SM_EXP_TYPE, PRM_1 );
	  T2 := D( SM_EXP_TYPE, PRM_2 );
	  if  T1 /= TREE_VOID  and then  T2 /= TREE_VOID
	  and then  FULL_TYPE_VIEW( T1 ).TY = DN_FIXED
	  and then  FULL_TYPE_VIEW( T2 ).TY = DN_FIXED
	  then
	    FIXES.CODE_FIXED_MUL_DIV_CONVERSION( CONVERSION );
	    return;
	  end if;
	end if;
        end;
      end if;

      CODE_EXP( SRC_EXP );

      TARGET_TYPE := FULL_TYPE_VIEW( TARGET_TYPE );							--| C1-bis (temoin CONV_DER1 30/07) : regle unique de percage --
      SRC_TYPE    := FULL_TYPE_VIEW( SRC_TYPE );							--| suit SM_DERIVED ; couvre DN_L_PRIVATE (avant : DN_PRIVATE, un pas)

      if  CODI.DEBUG  then  PUT_LINE( "; CODE CONVERSION SOURCE " & NODE_NAME'IMAGE( SRC_TYPE.TY )
				& " TARGET " & NODE_NAME'IMAGE( TARGET_TYPE.TY ) );
      end if;

      if  TARGET_TYPE.TY in CLASS_TYPE_SPEC  then
        case  TARGET_TYPE.TY  is
        when DN_INTEGER | DN_ENUMERATION | DN_FLOAT | DN_FIXED =>						--| sorti en procédure : sert aussi à la recopie
	  CONVERTIR_SCALAIRE( D( SM_EXP_TYPE, SRC_EXP ), TARGET_TYPE );					--| des actuels convertis (LRM 6.4.1)

        when DN_RECORD | DN_CONSTRAINED_RECORD =>
			--| INTENTIONNEL (chantier C1, recensement auto-compilation du
			--| 28/07 -- 59 traversees ; set_util, sets prives derives) :
			--| conversion entre type DERIVE et parent, LRM 4.6 -- MEME
			--| representation, identite sur l'@doublet deja empile par
			--| CODE_EXP.  CODE_RANGE_CHECK aval : no-op (garde scalaire).
	declare											--| lot 90 (LRM 13.6) : changement de
	  function  REP_DE ( T :TREE )  return TREE  is						--| representation EFFECTIVE : la clause
	    B	: TREE	:= FULL_TYPE_VIEW( T );						--| du type, sinon celle heritee du parent
	  begin											--| (DEFINTERP_TYPE is new TREE)
	    loop
	      if  B.TY = DN_CONSTRAINED_RECORD  then
	        B := FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
	      end if;
	      if  B.TY /= DN_RECORD  then
	        return  TREE_VOID;
	      end if;
	      if  D( SM_REPRESENTATION, B ) /= TREE_VOID
	        and then  D( SM_REPRESENTATION, B ).TY = DN_RECORD_REP
	      then
	        return  D( SM_REPRESENTATION, B );
	      end if;
	      if  D( SM_DERIVED, B ) = TREE_VOID  or else  D( SM_DERIVED, B ) = B  then
	        return  TREE_VOID;
	      end if;
	      B := FULL_TYPE_VIEW( D( SM_DERIVED, B ) );
	    end loop;
	  end  REP_DE;
	  function  MEMES ( RA, RB :TREE )  return BOOLEAN  is					--| meme disposition : la derivation COPIE
	    LA	: SEQ_TYPE;									--| la clause du parent (noeuds distincts)
	    LB	: SEQ_TYPE;
	    EA, EB	: TREE;
	    function  V ( E :TREE )  return INTEGER  is
	    begin
	      return  DI( SM_VALUE, E );
	    end  V;
	  begin
	    if  RA = RB  then
	      return  TRUE;
	    end if;
	    if  RA = TREE_VOID  or else  RB = TREE_VOID  then
	      return  FALSE;
	    end if;
	    LA := LIST( D( AS_COMP_REP_S, RA ) );
	    LB := LIST( D( AS_COMP_REP_S, RB ) );
	    while  not IS_EMPTY( LA )  and then  not IS_EMPTY( LB )  loop
	      POP( LA, EA );
	      POP( LB, EB );
	      if  EA.TY /= EB.TY  then
	        return  FALSE;
	      end if;
	      if  EA.TY = DN_COMP_REP
	        and then  ( PRINT_NAME( D( LX_SYMREP, D( AS_NAME, EA ) ) ) /= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, EB ) ) )
		    or else  V( D( AS_EXP, EA ) ) /= V( D( AS_EXP, EB ) )
		    or else  V( D( AS_EXP1, D( AS_RANGE, EA ) ) ) /= V( D( AS_EXP1, D( AS_RANGE, EB ) ) )
		    or else  V( D( AS_EXP2, D( AS_RANGE, EA ) ) ) /= V( D( AS_EXP2, D( AS_RANGE, EB ) ) ) )
	      then
	        return  FALSE;
	      end if;
	    end loop;
	    return  IS_EMPTY( LA )  and then  IS_EMPTY( LB );
	  end  MEMES;
	  function  BASE_REC ( T :TREE )  return TREE  is
	    B	: TREE	:= FULL_TYPE_VIEW( T );
	  begin
	    if  B.TY = DN_CONSTRAINED_RECORD  then
	      B := FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
	    end if;
	    return  B;
	  end  BASE_REC;

	  procedure  RECOPIER_COMPOSANTS ( SRC_REC, TGT_REC :TREE )  is				--| copie composant par composant, des
	    TGT_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TGT_REC ) ) );	--| deplacements de la source a ceux
	    SRC_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, SRC_REC ) ) );	--| de la cible, dans un objet du cadre
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    TMP	:constant STRING	:= "CHG_" & LABEL_STR( NEW_LABEL );
	    L	: SEQ_TYPE;
	    DECL	: TREE;
	    IDL	: SEQ_TYPE;
	    ID	: TREE;
	    procedure  UN ( ID :TREE )  is
	      NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ID ) );
	      C	:constant CHARACTER	:= OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) );
	    begin
	      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_dat" );
	      PUT( tab & "LVA" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	      PUT_LINE( TGT_STR & '.' & NOM );
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP & "_src" );			-- @doublet source
	      PUT_LINE( tab & "LA" );								-- donnees
	      PUT( tab & "LVA" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, SRC_REC ) );
	      PUT_LINE( SRC_STR & '.' & NOM );
	      PUT_LINE( tab & 'L' & C );
	      PUT_LINE( tab & 'S' & C );
	    end  UN;
	  begin
	    PUT_LINE( "VAR " & TMP & "_src, " & CODI.T_ADR );
	    PUT_LINE( "VAR " & TMP & "_disp, " & CODI.T_ADR );					-- doublet du resultat :
	    PUT_LINE( "VAR " & TMP & "__u, " & CODI.T_ADR );						-- donnees, patron de la cible
	    PUT( "VAR " & TMP & "_dat, " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	    PUT_LINE( TGT_STR & ".size" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "_src" );				-- @doublet source
	    PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_dat" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "_disp" );
	    PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, TGT_REC ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	    PUT_LINE( TGT_STR & ".SIZ__" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "__u" );
	    L := LIST( D( SM_DISCRIMINANT_S, TGT_REC ) );
	    while  not IS_EMPTY( L )  loop
	      POP( L, DECL );
	      IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	      while  not IS_EMPTY( IDL )  loop
	        POP( IDL, ID );
	        UN( ID );
	      end loop;
	    end loop;
	    L := LIST( D( AS_DECL_S, D( SM_COMP_LIST, TGT_REC ) ) );
	    while  not IS_EMPTY( L )  loop
	      POP( L, DECL );
	      if  DECL.TY /= DN_NULL_COMP_DECL  then
	        IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        while  not IS_EMPTY( IDL )  loop
		POP( IDL, ID );
		UN( ID );
	        end loop;
	      end if;
	    end loop;
	    PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_disp" );				-- @doublet converti
	  end  RECOPIER_COMPOSANTS;

	begin
	  if  not MEMES( REP_DE( SRC_TYPE ), REP_DE( TARGET_TYPE ) )  then
	    if  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC( SRC_TYPE ) )				--| modele compact, ou record non
	      or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC( TARGET_TYPE ) )			--| elementaire : non pris en charge
	      or else  not ( REPRESENTED_ITEMS.EST_REP_ALIGNEE( BASE_REC( SRC_TYPE ) )
		         or else  REP_DE( SRC_TYPE ) = TREE_VOID )
	      or else  not ( REPRESENTED_ITEMS.EST_REP_ALIGNEE( BASE_REC( TARGET_TYPE ) )
		         or else  REP_DE( TARGET_TYPE ) = TREE_VOID )
	      or else  not REPRESENTED_ITEMS.EST_ELEMENTAIRE( BASE_REC( SRC_TYPE ) )
	    then
	      TROU( "conversion de record avec changement de representation (LRM 13.6)", CONVERSION );
	    else
	      RECOPIER_COMPOSANTS( BASE_REC( SRC_TYPE ), BASE_REC( TARGET_TYPE ) );
	    end if;
	  end if;
	end;
	CODE_RECORD_CONSTRAINT_CHECK( D( SM_EXP_TYPE, CONVERSION ) );				--| lot 86 : cible contrainte (LRM 4.6)

        when DN_CONSTRAINED_ARRAY =>
			--| Lot 23 : cible CONTRAINTE (LRM 4.6) -- controles des composants et des
			--| longueurs, puis nouveau doublet { donnees, info de la cible } (glissement).
			--| Remplace l'identite du chantier C1 (bornes de l'operande gardees : faux
			--| des que les bornes different a longueur egale).
	CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE );

        when DN_ARRAY =>
			--| Lot 22 : cible NON contrainte (LRM 4.6 ; AI83-00313) -- identite sur
			--| l'@doublet de l'operande, controles des composants et des bornes.
	CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE );

        when DN_ACCESS | DN_CONSTRAINED_ACCESS =>
			--| LRM 4.6(13) : conversion entre types d'acces de MEME designe
			--| (derivation), identite sur la valeur.  La contrainte d'un
			--| sous-type d'acces cible est controlee par CODE_RANGE_CHECK aval.
	if  D( SM_EXP_TYPE, CONVERSION ).TY = DN_CONSTRAINED_ACCESS  then				--| lot 89 : sur le type BRUT (TARGET_TYPE,
	  CODE_RANGE_CHECK( D( SM_EXP_TYPE, CONVERSION ) );						--| vue complete, est la base ; c46054a)
	end if;

        when DN_TASK_SPEC =>										--| tasking E5 : entre un type tache et son derive,
	null;											--| identite sur la valeur (LRM 4.6)

        when others =>
	TROU( "CODE_CONVERSION cible non faite", TARGET_TYPE );						--| vague 5 : l'exemple du briefing, valeur laissee
        end case;
      end if;

    end if;

    CODE_RANGE_CHECK( TARGET_TYPE );									-- E-D4 : gamme du sous-type CIBLE (4.6)

  end	CODE_CONVERSION;
	---------------


				--------------
  procedure			CODE_QUALIFIED		( QUALIFIED :TREE )
  is				--------------

    SRC_EXP	: TREE		:= D( AS_EXP,      QUALIFIED );
    VAL		: TREE		:= D( SM_VALUE,    QUALIFIED );

		------------------
    function	UN_SEUL_INTERVALLE	( AGG :TREE )		return BOOLEAN
    is		------------------
	-- Lot 50 : agregat de la seule forme T'(L .. H => X), que la voie historique
	-- ci-dessous sait traiter (premier choix lu comme DN_RANGE) ; toute autre forme
	-- (positionnelle, choix multiples, valeur) faisait planter l'expanseur.
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CHOICES	: SEQ_TYPE;
      CH	: TREE;
    begin
      if  IS_EMPTY( SEQ )  then
        return  FALSE;
      end if;
      POP( SEQ, ASSOC );
      if  not IS_EMPTY( SEQ )  or else  ASSOC.TY /= DN_NAMED  then
        return  FALSE;
      end if;
      CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
      if  IS_EMPTY( CHOICES )  then
        return  FALSE;
      end if;
      POP( CHOICES, CH );
      return  IS_EMPTY( CHOICES )  and then  CH.TY = DN_CHOICE_RANGE
        and then  D( AS_DISCRETE_RANGE, CH ).TY = DN_RANGE;
    end	UN_SEUL_INTERVALLE;
	------------------

  begin
    -- Si la valeur est connue statiquement, emettre un LI direct
    if  VAL /= TREE_VOID
    and then  ( ( VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL )
	      or else  VAL.TY = DN_NUM_VAL )
    then
      if  VAL.PT = HI  and then  DI( SM_VALUE, QUALIFIED ) < 0  then					--| lot 58 : NI'(-3) (c36204a) --
        PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, QUALIFIED ) ) );			--| IMAGE ne prend qu'un NATURAL
      elsif  VAL.PT = HI  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, QUALIFIED ) ) );
      else
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( VAL ) );
      end if;

      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );							-- E-D5 : gamme du sous-type qualifie (4.7)

    else
      CONTROLE_QUALIFICATION_AGREGAT( QUALIFIED );							--| lot 89 (LRM 4.7)
      if  SRC_EXP.TY = DN_AGGREGATE  then
        declare
	AGG_TYPE : TREE := CODI.VUE_COMPLETE( D( SM_EXP_TYPE, QUALIFIED ) );				--| lot 80 : T'(...), T prive (c47002d)
        begin
	if  AGG_TYPE.TY = DN_ARRAY
	  and then  ( AGREGATS.NB_DIMENSIONS_DE( AGG_TYPE ) > 1  or else  not UN_SEUL_INTERVALLE( SRC_EXP ) )		--| lot 35 (dette D6) : bornes de
	then											--| l'agregat ; laisse @doublet.  Lot 50 :
	  AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND( SRC_EXP, ANONYMOUS_NAME_AT( SRC_EXP ), AGG_TYPE );			--| aussi T'(5 => A, 3 | 4 => B), T'(A, B)

	elsif  AGG_TYPE.TY = DN_ARRAY  then
	  -- =========================================================
	  -- Agrégat qualifié de tableau non contraint :
	  -- STRING'(1..COMPL=>'0')
	  -- Il faut allouer les données sur la co-pile, construire
	  -- le descripteur, PUIS appeler CODE_AGGREGATE.
	  -- =========================================================
	  declare
	    BASE_TYPE  : TREE    := D( SM_BASE_TYPE, AGG_TYPE );
	    COMP_TYPE  : TREE    := D( SM_COMP_TYPE, BASE_TYPE );
	    COMP_BITS  : INTEGER := DI( CD_IMPL_SIZE, COMP_TYPE );
	    COMP_BYTES : INTEGER := COMP_BITS / CODI.STORAGE_UNIT;
	    LVL_STR    : constant STRING := IMAGE( CODI.CUR_LEVEL );
	    ANON	     : constant STRING := ANONYMOUS_NAME_AT( SRC_EXP );
	    TYPE_STR   : constant STRING
		     := PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, AGG_TYPE ) ) );

	    -- Extraire les bornes depuis le DN_CHOICE_RANGE du DN_NAMED
	    NORM_SEQ   : SEQ_TYPE := LIST( D( SM_NORMALIZED_COMP_S, SRC_EXP ) );
	    ASSOC	     : TREE;
	    CH	     : TREE;
	    RNG	     : TREE;
	  begin
	    POP( NORM_SEQ, ASSOC );
	    declare
	      CHOICES : SEQ_TYPE := LIST( D( AS_CHOICE_S, ASSOC ) );
	    begin
	      POP( CHOICES, CH );
	      RNG := D( AS_DISCRETE_RANGE, CH );   -- DN_RANGE(EXP1=1, EXP2=COMPL)
	    end;

	    -- ---- Déclarations dans la VARzone ----
	    PUT_LINE( "namespace " & ANON & "_info" );
	    PUT_LINE( "  VAR SIZ__, D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    PUT_LINE( "  VAR _FST_1, D" );
	    PUT_LINE( "  VAR _LST_1, D" );
	    PUT_LINE( "end namespace" );
	    PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	    -- ---- Calculer et stocker FST_1 ----
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );	         -- 1 (statique mais on le génère)
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._FST_1" );

	    -- ---- Calculer et stocker LST_1 = COMPL ----
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );	         -- COMPL (dynamique)
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._LST_1" );

	    -- ---- COUNT = LST_1 - FST_1 + 1 (LST encore en pile) ----
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );	         -- FST_1
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "INC" );
	    PUT_LINE( tab & "CLAMP0" );
	    -- ---- Stocker COMP_SIZ en bits ----
	    PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info._COMP_SIZ" );

	    -- ---- Stocker SIZ = COUNT * COMP_BITS ----
	    -- COUNT encore en pile
	    PUT_LINE( tab & "DUP" );
	    if COMP_BITS /= 1 then
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
	    CODI.CONTROLE_TAILLE;										--| lot Booch A22
	    PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info.SIZ__" );

	    -- ---- Allouer COUNT * COMP_BYTES octets sur la co-pile ----
	    -- COUNT encore en pile
	    if COMP_BYTES /= 1 then
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
	    PUT_LINE( tab & "CO_VAR" );	 -- depile taille, empile @data
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );

	    -- ---- Initialiser info_ptr ----
	    PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );

	    -- ---- Appeler CODE_AGGREGATE avec @data en tête de pile ----
	    -- CODE_AGGREGATE(DN_ARRAY) attend @data en sommet de pile
	    PUT_LINE( tab & "LA  " & LVL_STR & ", " & ANON & "_disp" );
	    CODE_AGGREGATE( SRC_EXP, AGG_TYPE );

	    -- ---- Laisser @doublet sur la pile ----
	    PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );
	  end;

	elsif  AGG_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	  -- Agrégat qualifié d'un sous-type CONTRAINT : VEC3'(1 => 5, others => 8).
	  -- Bornes et SIZ viennent du descripteur du sous-type : __u pointe sur le
	  -- bloc info du TYPE, aucune copie d'info ; data alloué sur la co-pile.
	  declare
	    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    ANON		:constant STRING	:= ANONYMOUS_NAME_AT( SRC_EXP );
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, AGG_TYPE );
	    TYPE_LVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, AGG_TYPE ) );
	    TN_STR	:constant STRING	:= TYPE_INFO_STR( AGG_TYPE );

	  begin
	    PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	    PUT( tab & "LA  " & TYPE_LVL & ", " );							-- __u := use__info du type
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TN_STR & ".use__info" );
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );

	    PUT( tab & "LD  " & TYPE_LVL & ", " );							-- data := CO_VAR( SIZ/8 )
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TN_STR & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );

	    PUT_LINE( tab & "LA  " & LVL_STR & ", " & ANON & "_disp" );					-- @data pour CODE_AGGREGATE
	    CODE_AGGREGATE( SRC_EXP, AGG_TYPE );

	    PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );					-- @doublet
	  end;

	elsif  AGG_TYPE.TY = DN_RECORD  or else  AGG_TYPE.TY = DN_CONSTRAINED_RECORD  then
	  -- Pilier 3.7 lot R-B : agregat qualifie de record -- MUT'(LEAF, 3, 9).
	  -- Meme mecanique que le sous-type contraint de tableau ci-dessus :
	  -- doublet anonyme (data en VAR de taille statique du record de BASE),
	  -- __u := use__info du type, @data pour CODE_AGGREGATE, et @doublet
	  -- laisse sur la pile (convention des expressions record).
	  declare
	    REC_TS	: TREE	:= AGG_TYPE;
	  begin
	    if  REC_TS.TY = DN_CONSTRAINED_RECORD  then							-- vue contrainte -> base
	      REC_TS := D( SM_BASE_TYPE, REC_TS );
	    end if;

	    declare
	      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      ANON	:constant STRING	:= ANONYMOUS_NAME_AT( SRC_EXP );
	      TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, REC_TS );
	      TYPE_LVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, REC_TS ) );
	      TN_STR	:constant STRING	:= TYPE_INFO_STR( REC_TS );

	    begin
	      PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	      PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	      PUT( "VAR" & tab & ANON & "__dat, " );
	      CODI.REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TN_STR & ".size" );

	      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "__dat" );
	      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );

	      PUT( tab & "LA  " & TYPE_LVL & ", " );							-- __u := use__info du type
	      CODI.REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TN_STR & ".use__info" );
	      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );

	      PUT_LINE( tab & "LA  " & LVL_STR & ", " & ANON & "_disp" );					-- @data pour CODE_AGGREGATE
	      CODE_AGGREGATE( SRC_EXP, AGG_TYPE );

	      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );					-- @doublet
	    end;
	  end;

	else
	  PUT_LINE( "; CODE_QUALIFIED : agregat qualifie de type non gere "
		& NODE_NAME'IMAGE( AGG_TYPE.TY ) );
	  raise PROGRAM_ERROR;
	end if;

        end;

      -- Expression qualifiee dynamique : generer le code de l'expression
      else
        CODE_EXP( SRC_EXP );
        CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );							-- E-D5 : gamme du sous-type qualifie (4.7)
        if  CODI.VUE_COMPLETE( D( SM_EXP_TYPE, SRC_EXP ) ).TY = DN_RECORD					--| lot 86 : T'(X), T record contraint
	or else  CODI.VUE_COMPLETE( D( SM_EXP_TYPE, SRC_EXP ) ).TY = DN_CONSTRAINED_RECORD
        then
	CODE_RECORD_CONSTRAINT_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
        end if;
      end if;

    end if;

  end	CODE_QUALIFIED;
	--------------


			--------------
  function		COMPARAISON_GE	( EXP :TREE )	return STRING
  is			--------------
			--| Lot 60 : appartenance d'un reel FLOTTANT -> FCGE (CGE comparait les bits) ;
			--| fixes (entiers mis a l'echelle), entiers, enumerations -> CGE.
    T	: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, EXP ) );
  begin
    if  T /= TREE_VOID  and then  ( T.TY = DN_FLOAT  or else  T.TY = DN_UNIVERSAL_REAL )  then
      return  "FCGE";
    end if;
    return  "CGE";
  end	COMPARAISON_GE;
	--------------

			---------------------
  procedure		CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP :TREE )
  is			---------------------
    EXP  : TREE := D( AS_EXP, RANGE_MEMBERSHIP );
    RNG  : TREE := D( AS_RANGE, RANGE_MEMBERSHIP );
    OP   : TREE := D( AS_MEMBERSHIP_OP, RANGE_MEMBERSHIP );
    V    :constant STRING	:= "__MBS" & LABEL_STR( NEW_LABEL );			--| lot 60 (LRM 4.5.2) : EXP evaluee UNE
    LVL  :constant STRING	:= IMAGE( CODI.CUR_LEVEL );				--| fois (elle l'etait deux fois)
  begin
    PUT_LINE( "VAR " & V & ", " & CODI.T_MOT );
    CODE_EXP( EXP );
    PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL & ", " & V );

  -- EXP >= FIRST
    PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL & ", " & V );
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
    PUT_LINE( tab & COMPARAISON_GE( EXP ) );

  -- LAST >= EXP, équivalent EXP <= LAST
    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
    PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL & ", " & V );
    PUT_LINE( tab & COMPARAISON_GE( EXP ) );

    PUT_LINE( tab & "ET" );

    if  OP.TY = DN_NOT_IN  then
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "OUX" );
    end if;

  end	CODE_RANGE_MEMBERSHIP;
	---------------------


			-------------------------
  procedure		CODE_SCALAR_SUBTYPE_BOUND	( TYPE_SPEC :TREE; IS_LAST :BOOLEAN )
  is			-------------------------

	-- idiome CODE_SCALAR_SUBTYPE_FIRST_LAST (ex-LOAD_BOUND de CODE_RANGE_CHECK, factorise)
    SUBTYPE_NAME	:constant TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
    SUBTYPE_STR	:constant STRING	:= TYPE_INFO_STR( TYPE_SPEC );
    TYPE_LVL	:constant INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );

  begin
    PUT( tab & OPER_LOAD_STR( TYPE_SPEC ) & tab & IMAGE( TYPE_LVL ) & ", " );
    if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )
     or else  D( XD_REGION, SUBTYPE_NAME ).TY = DN_PACKAGE_ID  then
      REGIONS_PATH( SUBTYPE_NAME );
    end if;
    PUT( SUBTYPE_STR & "." );
    if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;

  end	CODE_SCALAR_SUBTYPE_BOUND;
	-------------------------


			-------------------
  procedure		TEST_DISCRIMINANTS	( OBJ :STRING; CONTRAINT :TREE; ACCES :TREE := TREE_VOID )
  is			-------------------
	-- Empile VRAI ssi les discriminants de l'objet dont l'@donnees est dans
	-- la variable OBJ egalent ceux du sous-type record CONTRAINT (4.5.2).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE_REC	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTRAINT ) );
    EXP_S		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, CONTRAINT ) );
    EXP		: TREE;
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
  begin
    PUT_LINE( tab & "LI" & tab & "1" );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, EXP );
        PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
        REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
        CODE_VALEUR_DISCRIMINANT( CONTRAINT, ACCES, ID, EXP );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "ET" );
      end loop;
    end loop;

  end	TEST_DISCRIMINANTS;
	------------------


			------------
  procedure		TEST_BORNES	( INFO :STRING; CONTRAINT :TREE; ARR :TREE )
  is			------------
	-- Empile VRAI ssi les bornes du bloc info pointe par la variable INFO
	-- egalent celles du sous-type tableau CONTRAINT (deplacements de ARR).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CONTRAINT ) );
    IDX		: TREE;
    K		: NATURAL		:= 0;

    procedure	BORNE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & INFO & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
    end	BORNE;

  begin
    PUT_LINE( tab & "LI" & tab & "1" );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      BORNE( "FST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      BORNE( "LST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
    end loop;
  end	TEST_BORNES;
	-----------


			--------------------
  procedure		CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP :TREE )
  is			--------------------

	-- LRM 4.5.2, forme X in MARQUE : pour un scalaire, FST <= X <= LST du sous-type designe.
	-- MIROIR de CODE_RANGE_MEMBERSHIP. SEMANTIQUE, pas un check : PAS de garde CHECKS_ENABLED.
	-- Piege n 80 sans objet : la marque est un NOM, jamais un sous-type anonyme.
    EXP	: TREE	:= D( AS_EXP,  TYPE_MEMBERSHIP );
    OP	: TREE	:= D( AS_MEMBERSHIP_OP, TYPE_MEMBERSHIP );
    TS	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, CODI.LAST_OF_SELECTED( D( AS_NAME, TYPE_MEMBERSHIP ) ) ) );	--| lot 81 : X IN P.T (cd7202a)

  begin
    if  TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE  or else  TS.TY = DN_INCOMPLETE  then
      TS := FULL_TYPE_VIEW( TS );									--| vue complete (pas un sous-type d'acces)
    end if;

    if  TS.TY = DN_TASK_SPEC  then									--| tasking E5 : marque d'un type tache, toujours
      CODE_EXP( EXP );											--| vrai ; l'operande est evalue
      PUT_LINE( tab & "DROP" );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( BOOLEAN'POS( OP.TY /= DN_NOT_IN ) ) );
      return;
    end if;

    if  TS.TY = DN_CONSTRAINED_ACCESS  or else  TS.TY = DN_CONSTRAINED_RECORD
      or else  TS.TY = DN_CONSTRAINED_ARRAY
      or else  TS.TY = DN_RECORD  or else  TS.TY = DN_ARRAY  or else  TS.TY = DN_ACCESS
    then
			--| LRM 4.5.2 : marque non scalaire.  Sans contrainte : VRAI.
			--| Record contraint : discriminants egaux ; tableau contraint :
			--| bornes egales ; acces contraint : null, ou objet designe qui
			--| satisfait la contrainte (memes tests que les CHECKS, en booleen).
      declare
        N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        V	:constant STRING	:= "__MBR" & N;
      begin
        case  TS.TY  is
        when DN_CONSTRAINED_RECORD =>
	PUT_LINE( "VAR " & V & ", " & CODI.T_ADR );
	CODE_COMPOSITE_DATA_ADDRESS( EXP );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	TEST_DISCRIMINANTS( V, TS );

        when DN_CONSTRAINED_ARRAY =>
	PUT_LINE( "VAR " & V & ", " & CODI.T_ADR );
	CODE_ARRAY_OPERAND( EXP, "MBA_" & N, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) );
	PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );					-- @info
	PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	TEST_BORNES( V, TS, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) );

        when DN_CONSTRAINED_ACCESS =>
	declare
	  DESIG	: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, TS ) );
	  VRAI	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
	begin
	  PUT_LINE( "VAR " & V & ", " & CODI.T_ADR );
	  CODE_EXP( EXP );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & V );
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & VRAI );							-- null appartient
	  if  DESIG.TY = DN_CONSTRAINED_RECORD
	    and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG ) ).TY = DN_RECORD
	  then
	    TEST_DISCRIMINANTS( V, DESIG, TS );
	  elsif  DESIG.TY = DN_CONSTRAINED_ARRAY  and then  EST_ACCES_TABLEAU_NC( TS )  then
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & V );
	    PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( TABLEAU_DESIGNE( TS ) ) ) );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	    TEST_BORNES( V, DESIG, TABLEAU_DESIGNE( TS ) );
	  else
	    PUT_LINE( tab & "LI" & tab & "1" );							-- rien a controler
	  end if;
	  PUT_LINE( tab & "BRA" & tab & FIN );
	  PUT_LINE( VRAI & ':' );
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( FIN & ':' );
	end;

        when others =>
	PUT_LINE( tab & "LI" & tab & "1" );							-- marque sans contrainte
        end case;
      end;

      if  OP.TY = DN_NOT_IN  then
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "OUX" );
      end if;
      return;
    end if;

    if  TS.TY /= DN_INTEGER  and  TS.TY /= DN_ENUMERATION
      and  TS.TY /= DN_FLOAT  and  TS.TY /= DN_FIXED							--| lot 60 : marques reelles (FCGE / CGE)
    then
      PUT_LINE( "; !! CODE_TYPE_MEMBERSHIP : MARQUE NON SCALAIRE " & NODE_NAME'IMAGE( TS.TY ) );
      raise PROGRAM_ERROR;										-- A FAIRE BRUYANT : lecon du stub
    end if;

    if  TS = D( SM_BASE_TYPE, TS )  then								-- marque = type de base, sans contrainte
      CODE_EXP( EXP );										--| lot 60 (LRM 4.5.2) : EXP evaluee quand
      PUT_LINE( tab & "DROP" );									--| meme (T'SUCC (X) IN T leve, c35507i)
      PUT_LINE( tab & "LI" & tab & "1" );								-- statiquement VRAI, mais il faut EMPILER
    else
      declare
        V	:constant STRING	:= "__MBS" & LABEL_STR( NEW_LABEL );			--| lot 60 : EXP evaluee UNE fois
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      begin
        PUT_LINE( "VAR " & V & ", " & CODI.T_MOT );
        CODE_EXP( EXP );
        PUT_LINE( tab & "S" & CODI.T_MOT & "  " & LVL & ", " & V );
        PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL & ", " & V );				-- EXP >= FST
        CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => FALSE );
        PUT_LINE( tab & COMPARAISON_GE( EXP ) );
        CODE_SCALAR_SUBTYPE_BOUND( TS, IS_LAST => TRUE );						-- LST >= EXP
        PUT_LINE( tab & "L" & CODI.T_MOT & "  " & LVL & ", " & V );
        PUT_LINE( tab & COMPARAISON_GE( EXP ) );
        PUT_LINE( tab & "ET" );
      end;
    end if;

    if  OP.TY = DN_NOT_IN  then
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "OUX" );
    end if;

  end	CODE_TYPE_MEMBERSHIP;
	--------------------


	-----------
end	CONVERSIONS;
	-----------
