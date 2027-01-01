------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				--------
	package body		AGREGATS
				--------
is

	-- Agregats : tableaux (operande, remplissage a N dimensions, tableaux de records
	-- dynamiques), records (statiques et dynamiques), choix et bornes des choix.

  package CODI	renames EXPANDER.UTILS;
  use CODI;

	--=====================================================================--
	--  CONTEXTE d'un agregat tableau (remaniement, 29 novembre 2026) :    --
	--  ce que l'appelant sait de la destination ou des bornes, transmis   --
	--  par parametre a CODE_ARRAY_AGGREGATE (il etait pose avant l'appel  --
	--  dans des variables du corps, puis consomme et efface a l'entree).  --
	--                                                                     --
	--  DESC : agregat vers un composant DYNAMIQUE (option B) -- bornes    --
	--    lues dans le DESCRIPTEUR de la destination (cellule de cadre au  --
	--    niveau courant qui contient son adresse) au lieu de reevaluer    --
	--    SM_RANGE : evaluation unique (LRM 3.7, 3.3.2).  Pose par         --
	--    EMIT_ONE_COMPONENT et CODE_VALEUR_COMPOSANT_DYNAMIQUE.           --
	--  APPARTENANCE (lot 55) : composant d'un agregat de RECORD           --
	--    (LRM 4.3.1) -- bornes = celles du descripteur, sans glissement.  --
	--  INFO (lot 35, dette D6) : agregat MULTIDIMENSIONNEL en operande -- --
	--    bornes de TOUTES les dimensions lues dans le bloc info anonyme   --
	--    calcule par CODE_ARRAY_AGGREGATE_OPERAND d'apres l'agregat ;     --
	--    INFO_CTX (lot 36) : une contrainte applicable fournit les bornes.--
	--  CHOIX (lot 36) : choix intervalle deja evalue pour les bornes de   --
	--    la dimension K, a ne pas reevaluer au remplissage.               --
	--=====================================================================--

  type TABLE_CHOIX	is array( 1 .. 8 ) of TREE;

  type CONTEXTE_AGREGAT	is record
    DESC_VAR		: STRING( 1 .. 32 );
    DESC_LEN		: NATURAL;
    APPARTENANCE		: BOOLEAN;
    INFO_VAR		: STRING( 1 .. 64 );
    INFO_LEN		: NATURAL;
    INFO_CTX		: BOOLEAN;
    CHOIX		: TABLE_CHOIX;
    PARENTHESE		: BOOLEAN;								--| lot 92 : ((agregat)) (LRM 4.3.2)
    INFO_PATRON		: BOOLEAN;								--| lot 93 : INFO = patron du sous-type
  end record;

			-------------
  function		SANS_CONTEXTE		return CONTEXTE_AGREGAT
  is			-------------
    C		: CONTEXTE_AGREGAT;
  begin
    C.DESC_LEN := 0;
    C.APPARTENANCE := FALSE;
    C.INFO_LEN := 0;
    C.INFO_CTX := FALSE;
    C.PARENTHESE := FALSE;
    C.INFO_PATRON := FALSE;
    for  K  in  C.CHOIX'RANGE  loop
      C.CHOIX( K ) := TREE_VOID;
    end loop;
    return  C;
  end	SANS_CONTEXTE;
	-------------

	-- CODE_AGGREGATE avec un contexte (CODE_AGGREGATE : sans contexte).
  procedure CODE_AGGREGATE_CTX	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
				  CONTEXTE :CONTEXTE_AGREGAT );

			------------------------
  procedure		CONTROLER_CHOIX_DISCRETS	( AGG :TREE )
  is			------------------------
	-- Lot 87 (LRM 4.3.2, 3.3.2) : choix MARQUE range L .. R d'un agregat de
	-- tableau -- compatibilite avec la marque controlee en tete (c36104a).
	-- Liste SOURCE : la liste normalisee remplace un choix statique par
	-- son intervalle (AGGRESO), la marque n'y est plus.
    SEQ		: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
    ASSOC	: TREE;
    CHOICES	: SEQ_TYPE;
    CH		: TREE;
  begin
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
        while  not IS_EMPTY( CHOICES )  loop
	POP( CHOICES, CH );
	if  CH.TY = DN_CHOICE_RANGE  then
	  DECLARATIONS.CONTROLER_DISCRET_IMMEDIAT( D( AS_DISCRETE_RANGE, CH ) );
	end if;
        end loop;
      end if;
    end loop;
  end	CONTROLER_CHOIX_DISCRETS;
	------------------------

	-- Les deux plus grosses procedures des agregats, en sous-unites ; elles voient le
	-- contexte ci-dessus.
  procedure CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
				  CONTEXTE :CONTEXTE_AGREGAT )  is separate;
  procedure CODE_ARRAY_AGGREGATE_OPERAND	( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )  is separate;



			------------
  procedure		BORNES_CHOIX		( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN )
  is			------------
	-- Bornes STATIQUES d'un choix de variante (RM83 3.7.3, choix statiques), lot 24 :
	--   choice_exp  valeur      -> bas = haut = valeur ;
	--   choice_exp  nom de sous-type (used_name_id, sans sm_value) -> intervalle du sous-type ;
	--   choice_range  range     -> as_exp1 .. as_exp2 ;
	--   choice_range  discrete_subtype -> contrainte de l'indication, sinon intervalle de la marque.
	-- OK = FALSE si une borne n'est pas lisible (le site appelant leve un TROU).
    RNG		: TREE;
    L, H		: INTEGER		:= 0;
    TROUVE	: BOOLEAN		:= FALSE;

		------
    procedure	VALEUR	( E :TREE;  V :out INTEGER;  LU :out BOOLEAN )
    is		------
      SV	: TREE;
    begin
      V := 0;  LU := FALSE;
      if  E = TREE_VOID  or else  E.TY = DN_USED_NAME_ID  or else  E.TY = DN_USED_OP  then
        return;										-- pas de sm_value (STATIC_BOUND_VALUE)
      end if;
      SV := D( SM_VALUE, E );
      if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
        V := DI( SM_VALUE, E );  LU := TRUE;
      elsif  SV.TY = DN_NUM_VAL  then
        V := INTEGER'VALUE( PRINT_NUM( SV ) );  LU := TRUE;
      end if;
    exception
      when  CONSTRAINT_ERROR =>								--| lot 93 : valeur au-dela de 32 bits
        V := 0;  LU := FALSE;									--| (c64103c) : non statique ici
    end	VALEUR;
	------

		----------
    procedure	INTERVALLE	( R :TREE )						-- -> L, H, TROUVE
    is		----------
      OK1, OK2	: BOOLEAN;
    begin
      TROUVE := FALSE;
      if  R = TREE_VOID  or else  R.TY /= DN_RANGE  then
        return;
      end if;
      VALEUR( D( AS_EXP1, R ), L, OK1 );
      VALEUR( D( AS_EXP2, R ), H, OK2 );
      TROUVE := OK1  and then  OK2;
    end	INTERVALLE;
	----------

		------------
    procedure	DE_LA_MARQUE	( NOM :TREE )
    is		------------
      DEFN	: TREE	:= D( SM_DEFN, NOM );
    begin
      TROUVE := FALSE;
      if  DEFN.TY in CLASS_TYPE_NAME  then
        INTERVALLE( D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DEFN ) ) ) );
      end if;
    end	DE_LA_MARQUE;
	------------

  begin
    if  CH.TY = DN_CHOICE_EXP  then
      if  D( AS_EXP, CH ).TY = DN_USED_NAME_ID  then
        DE_LA_MARQUE( D( AS_EXP, CH ) );
      else
        VALEUR( D( AS_EXP, CH ), L, TROUVE );
        H := L;
      end if;
    elsif  CH.TY = DN_CHOICE_RANGE  then
      RNG := D( AS_DISCRETE_RANGE, CH );
      if  RNG.TY = DN_RANGE  then
        INTERVALLE( RNG );
      elsif  RNG.TY = DN_DISCRETE_SUBTYPE  then
        declare
	SI	: TREE	:= D( AS_SUBTYPE_INDICATION, RNG );
	C	: TREE	:= D( AS_CONSTRAINT, SI );
        begin
	if  C /= TREE_VOID  and then  C /= TREE_NIL  then
	  INTERVALLE( C );
	else
	  DE_LA_MARQUE( D( AS_NAME, SI ) );
	end if;
        end;
      end if;
    end if;
    BAS := L;  HAUT := H;  OK := TROUVE;
  end	BORNES_CHOIX;
	------------


-- Replacement proposal for EXPANDER.EXPRESSIONS.CODE_ARRAY_AGGREGATE.
-- The procedure is still an assigning aggregate: the destination data address
-- is expected on top of the LLIR stack and is consumed by the generated code.
			----------------
  function		NB_DIMENSIONS_DE	( T :TREE )		return NATURAL
  is			----------------
	-- Lot 28 : nombre de dimensions d'un type tableau.
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( T ) ) ) ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return  N;
  end	NB_DIMENSIONS_DE;
	----------------


			-------------------------------
  procedure		CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING )
  is			-------------------------------
	-- Lot 28 : agregat (une dimension) d'un tableau de records DYNAMIQUES, ecrit
	-- dans des donnees dont l'adresse est dans DATA_VAR (Q), les bornes de la
	-- destination dans FST_VAR, LST_VAR (D) et le pas en octets dans PAS_VAR (Q),
	-- cellules du niveau courant.
	--   1. chaque composant devient un objet valide AVANT toute ecriture :
	--      contraint -> copie d'un gabarit (discriminants de la contrainte, pour le
	--      controle de l'affectation) ; non contraint -> __MUTABLE := 1 ;
	--   2. associations : others d'abord (tous les composants), puis positionnelles
	--      (FST + k - 1) et choix nommes (valeur, intervalle) ; agregat nomme SANS
	--      others : bornes propres (min .. max des choix), glissement vers la
	--      destination, longueurs egales sinon CONSTRAINT_ERROR (LRM 4.3.2, 5.2.1) ;
	--      positionnel sans others : longueur egale a celle de la destination ;
	--   3. chaque composant recoit sa valeur comme par affectation : agregat de
	--      record (CODE_AGGREGATE) ou copie (CODE_COPIE_RECORD_DYNAMIQUE), avec le
	--      controle des discriminants d'un composant contraint ; l'expression est
	--      evaluee pour chaque composant associe (LRM 4.3).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ELEM		: TREE		:= DECLARATIONS.ELEMENT_TABLEAU( ARR_TYPE );
    E_BASE	: TREE		:= ELEM;
    U		:constant STRING	:= "__AGT" & NEW_LABEL;
    CUR		:constant STRING	:= U & "_C";							-- @composant courant (Q)
    IDX		:constant STRING	:= U & "_I";							-- indice courant (D)
    HAUT		:constant STRING	:= U & "_H";							-- borne haute d'un intervalle (D)
    DECAL		:constant STRING	:= U & "_G";							-- glissement (D)
    GAB		:constant STRING	:= U & "_B";							-- gabarit (Q)
    SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    ASSOC		: TREE;
    NB_POS	: NATURAL		:= 0;
    AVEC_OTHERS	: BOOLEAN		:= FALSE;
    AVEC_NOMME	: BOOLEAN		:= FALSE;

		-----------
    procedure	ADR_INDICE								--| CUR := DATA + (IDX + DECAL - FST) * PAS,
    is		-----------								--| IDX + DECAL controle dans FST .. LST
    begin
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "LA  " & LVL & ", " & PAS_VAR );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "LA  " & LVL & ", " & DATA_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL & ", " & CUR );
    end	ADR_INDICE;
	----------

		------
    procedure	VALEUR	( V :TREE )							--| composant courant := V
    is		------
    begin
      PUT_LINE( tab & "LA  " & LVL & ", " & CUR );
      if  V.TY = DN_AGGREGATE  then
        CODE_AGGREGATE( V, ELEM );
      else
        CODE_COPIE_RECORD_DYNAMIQUE( V, ELEM );
      end if;
    end	VALEUR;
	------

		---------
    procedure	INTERVALLE	( BAS, HT :TREE;  V :TREE;  A_LA_DESTINATION :BOOLEAN )
    is		---------
	-- composants d'indices BAS .. HT (expressions ; A_LA_DESTINATION : bornes de
	-- la destination, deja dans FST_VAR / LST_VAR) := V, un par un
      BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      SORTIE	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      if  A_LA_DESTINATION  then
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
        PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & HAUT );
      else
        CODE_EXP( BAS );
        PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
        CODE_EXP( HT );
        PUT_LINE( tab & "SD  " & LVL & ", " & HAUT );
      end if;
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & HAUT );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & SORTIE );
      ADR_INDICE;
      VALEUR( V );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "BRA" & tab & BOUCLE );
      PUT_LINE( SORTIE & ':' );
    end	INTERVALLE;
	----------

		------
    procedure	BORNES_CHOIX_AGT	( CH :TREE;  BAS, HT :out TREE )
    is		------
	-- expressions des bornes d'un choix nomme (valeur, intervalle, sous-type)
      R		: TREE;
    begin
      if  CH.TY = DN_CHOICE_EXP  then
        BAS := D( AS_EXP, CH );  HT := D( AS_EXP, CH );
      else
        R := D( AS_DISCRETE_RANGE, CH );
        if  R.TY = DN_DISCRETE_SUBTYPE  then
	R := D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, R ) );
        end if;
        if  R = TREE_VOID  or else  R = TREE_NIL  or else  R.TY /= DN_RANGE  then
	TROU( "CODE_AGREGAT_TABLEAU_DYNAMIQUE choix non gere", CH );
        end if;
        BAS := D( AS_EXP1, R );  HT := D( AS_EXP2, R );
      end if;
    end	BORNES_CHOIX_AGT;
	------

  begin
    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
      E_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
    end if;
    while  not IS_EMPTY( SEQ )  loop							-- sortes d'associations
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        declare
	CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	CH	: TREE;
        begin
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  if  CH.TY = DN_CHOICE_OTHERS  then
	    AVEC_OTHERS := TRUE;
	  else
	    AVEC_NOMME := TRUE;
	  end if;
	end loop;
        end;
      else
        NB_POS := NB_POS + 1;
      end if;
    end loop;

    PUT_LINE( "VAR " & CUR & ", " & CODI.T_ADR );
    PUT_LINE( "VAR " & IDX & ", D" );
    PUT_LINE( "VAR " & HAUT & ", D" );
    PUT_LINE( "VAR " & DECAL & ", D" );
    PUT_LINE( "VAR " & GAB & ", " & CODI.T_ADR );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SD  " & LVL & ", " & DECAL );

    -- 1. composants valides avant toute ecriture
    if  ELEM.TY = DN_CONSTRAINED_RECORD  then
      DECLARATIONS.CODE_OBJET_DYNAMIQUE( ELEM, LIST( D( SM_NORMALIZED_DSCRMT_S, ELEM ) ), SUR_LE_TAS => FALSE );
      PUT_LINE( tab & "SA  " & LVL & ", " & GAB );
    end if;
    declare
      BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      SORTIE	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & SORTIE );
      ADR_INDICE;
      if  ELEM.TY = DN_CONSTRAINED_RECORD  then
        PUT_LINE( tab & "LA  " & LVL & ", " & CUR );					-- @DST
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS_VAR );					-- LEN
        PUT_LINE( tab & "LA  " & LVL & ", " & GAB );					-- @SRC
        PUT_LINE( tab & "BLKMOV" );
      else
        PUT_LINE( tab & "LI" & tab & "1" );						-- composant mutable
        PUT( tab & "SID" & tab & LVL & ", " & CUR & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
        PUT_LINE( TYPE_INFO_STR( E_BASE ) & ".__MUTABLE" );
      end if;
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "BRA" & tab & BOUCLE );
      PUT_LINE( SORTIE & ':' );
    end;

    -- 2. glissement et longueurs
    if  AVEC_NOMME  and then  not AVEC_OTHERS  then						-- bornes propres : min / max des choix
      declare
        AF	:constant STRING	:= U & "_AF";
        AL	:constant STRING	:= U & "_AL";
        PREMIER	: BOOLEAN		:= TRUE;
        S2	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A2	: TREE;
        CH_S	: SEQ_TYPE;
        CH	: TREE;
        BAS, HT	: TREE;
      begin
        PUT_LINE( "VAR " & AF & ", D" );
        PUT_LINE( "VAR " & AL & ", D" );
        while  not IS_EMPTY( S2 )  loop
	POP( S2, A2 );
	CH_S := LIST( D( AS_CHOICE_S, A2 ) );
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  BORNES_CHOIX_AGT( CH, BAS, HT );
	  if  PREMIER  then
	    CODE_EXP( BAS );
	    PUT_LINE( tab & "SD  " & LVL & ", " & AF );
	    CODE_EXP( HT );
	    PUT_LINE( tab & "SD  " & LVL & ", " & AL );
	    PREMIER := FALSE;
	  else
	    declare
	      L1	:constant STRING	:= LABEL_STR( NEW_LABEL );
	      L2	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      CODE_EXP( BAS );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & AF );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BF" & tab & L1 );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & AF );
	      PUT_LINE( L1 & ':' );
	      PUT_LINE( tab & "DROP" );
	      CODE_EXP( HT );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & AL );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BF" & tab & L2 );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & AL );
	      PUT_LINE( L2 & ':' );
	      PUT_LINE( tab & "DROP" );
	    end;
	  end if;
	end loop;
        end loop;
        PUT_LINE( tab & "LD  " & LVL & ", " & AL );					-- AL - AF = LST - FST
        PUT_LINE( tab & "LD  " & LVL & ", " & AF );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );				-- DECAL = FST - AF
        PUT_LINE( tab & "LD  " & LVL & ", " & AF );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & DECAL );
      end;
    elsif  NB_POS > 0  and then  not AVEC_OTHERS  then						-- positionnel : longueur egale
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS ) );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end if;

    -- 3. valeurs : others d'abord, puis le reste
    SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        declare
	CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	CH	: TREE;
        begin
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  if  CH.TY = DN_CHOICE_OTHERS  then
	    INTERVALLE( TREE_VOID, TREE_VOID, D( AS_EXP, ASSOC ), A_LA_DESTINATION => TRUE );
	  end if;
	end loop;
        end;
      end if;
    end loop;
    SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    declare
      K		: NATURAL		:= 0;
      BAS, HT	: TREE;
    begin
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	declare
	  CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	  CH	: TREE;
	begin
	  while  not IS_EMPTY( CH_S )  loop
	    POP( CH_S, CH );
	    if  CH.TY /= DN_CHOICE_OTHERS  then
	      BORNES_CHOIX_AGT( CH, BAS, HT );
	      INTERVALLE( BAS, HT, D( AS_EXP, ASSOC ), A_LA_DESTINATION => FALSE );
	    end if;
	  end loop;
	end;
        else
	PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );					-- IDX := FST + K
	PUT_LINE( tab & "LI" & tab & IMAGE( K ) );
	PUT_LINE( tab & "ADD" );
	PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
	ADR_INDICE;
	VALEUR( ASSOC );
	K := K + 1;
        end if;
      end loop;
    end;
  end	CODE_AGREGAT_TABLEAU_DYNAMIQUE;
	-------------------------------


				--------------
  procedure			CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
							  DST_SLICE_RANGE :TREE := TREE_VOID )
  is				--------------
  begin
    CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE, SANS_CONTEXTE );
  end	CODE_AGGREGATE;
	--------------


				-------------------
  procedure			CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING;
							  PATRON :BOOLEAN := TRUE )
  is				-------------------
	--| Tasking E5 (c85006a) : PATRON faux, INFO porte les bornes d'un OBJET d'un type non contraint
	--| (formel, renommage), cible de l'affectation de l'agregat.
	--| Lot 93 (LRM 3.2.1, c32107a) : agregat valeur initiale d'un objet de sous-type
	--| anonyme (A : ARRAY (1 .. H) OF T := (...)) -- bornes lues dans le patron local
	--| INFO deja elabore (contrainte applicable), pas reevaluees (H une seule fois).
    C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
  begin
    if  INFO'LENGTH = 0  or else  INFO'LENGTH > C.INFO_VAR'LENGTH  then
      CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, TREE_VOID, C );
      return;
    end if;
    C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
    C.INFO_LEN := INFO'LENGTH;
    C.INFO_CTX := TRUE;
    C.INFO_PATRON := PATRON;
    CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, TREE_VOID, C );
  end	CODE_AGGREGATE_INFO;
	-------------------


				------------------
  procedure			CODE_AGGREGATE_CTX	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
							  CONTEXTE :CONTEXTE_AGREGAT )
  is				------------------

    EFFECTIVE_TYPE		: TREE			:= TYPE_SPEC;
    LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
    NORM_SEQ		: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGGREGATE ) );

  begin
    EFFECTIVE_TYPE := CODI.VUE_COMPLETE( EFFECTIVE_TYPE );

    if  EFFECTIVE_TYPE.TY = DN_CONSTRAINED_RECORD  then
      EFFECTIVE_TYPE := CODI.VUE_COMPLETE( D( SM_BASE_TYPE, EFFECTIVE_TYPE ) );			--| lot 91 : base privee (sous-type
    end if;											--| contraint d'un prive, c32113a)

    if  EFFECTIVE_TYPE = TREE_VOID  then
      PUT_LINE( "; CODE_AGGREGATE : type contexte absent pour l'agregat" );
      raise PROGRAM_ERROR;
    end if;

    if  EFFECTIVE_TYPE.TY = DN_CONSTRAINED_ARRAY  or  TYPE_SPEC.TY = DN_ARRAY  then				-- L'adresse de debut data est deja empilee
      CODE_ARRAY_AGGREGATE( AGGREGATE, EFFECTIVE_TYPE, DST_SLICE_RANGE, CONTEXTE );

    elsif  EFFECTIVE_TYPE.TY = DN_RECORD  then								-- L'adresse du doublet est deja empilee
      declare
        TYPE_NAME		: TREE			:= D( XD_SOURCE_NAME, EFFECTIVE_TYPE );
        TYPE_NAME_STR	:constant STRING		:= TYPE_INFO_STR( EFFECTIVE_TYPE );

      begin
        if REPRESENTED_ITEMS.HAS_RECORD_REP( EFFECTIVE_TYPE ) then						-- Intercepter les records representes
	REPRESENTED_ITEMS.CODE_REPRESENTED_RECORD_AGGREGATE( AGGREGATE, EFFECTIVE_TYPE );
	return;
        end if;

        if  CODI.DEBUG  then PUT_LINE( tab50 & "; Assign_record_aggregate type " & NODE_NAME'IMAGE( EFFECTIVE_TYPE.TY ) );
        end if;

        if  CODI.CHECKS_ENABLED  then							--| lot 89 (LRM 5.2, 4.3.1) : valeur
	declare										--| STATIQUE hors du sous-type de son
	  SEQ	: SEQ_TYPE	:= NORM_SEQ;							--| composant -- CONSTRAINT_ERROR AVANT
	  FINI	: BOOLEAN		:= FALSE;							--| toute ecriture : la cible reste
											--| intacte (c52012a/b)
	  function  PETIT ( E :TREE )  return BOOLEAN  is
	    V	: TREE	:= CODI.VALEUR_OU_VIDE( E );
	  begin
	    return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
	  end  PETIT;

	  procedure  PAIRE ( ID, EXP :TREE )  is
	    T	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
	    R	: TREE;
	  begin
	    if  FINI  or else  T = TREE_VOID  or else  T.TY not in CLASS_SCALAR  then  return;  end if;
	    R := D( SM_RANGE, T );
	    if  R = TREE_VOID  or else  R.TY /= DN_RANGE  then  return;  end if;
	    if  PETIT( EXP )  and then  not ( PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) ) )
	      and then  T /= FULL_TYPE_VIEW( D( SM_BASE_TYPE, T ) )
	    then											-- valeur statique, bornes dynamiques
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, EXP ) ) );			-- (c52012b) : controle a part
	      EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, ID ) );
	      PUT_LINE( tab & "DROP" );
	      return;
	    end if;
	    if  PETIT( EXP )  and then  PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) )
	      and then  ( DI( SM_VALUE, EXP ) < DI( SM_VALUE, D( AS_EXP1, R ) )
			or else  DI( SM_VALUE, EXP ) > DI( SM_VALUE, D( AS_EXP2, R ) ) )
	    then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      FINI := TRUE;
	    end if;
	  end  PAIRE;

	  procedure  LISTE ( DECLS :TREE )  is
	    DS	: SEQ_TYPE;
	    DC	: TREE;
	    IDS	: SEQ_TYPE;
	    ID	: TREE;
	    EXP	: TREE;
	  begin
	    if  DECLS = TREE_VOID  or else  DECLS = TREE_NIL  then  return;  end if;
	    DS := LIST( DECLS );
	    while  not IS_EMPTY( DS )  and then  not FINI  loop
	      POP( DS, DC );
	      if  DC.TY /= DN_NULL_COMP_DECL  and then  DC.TY /= DN_PRAGMA  then
	        IDS := LIST( D( AS_SOURCE_NAME_S, DC ) );
	        while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( SEQ )  loop
		POP( IDS, ID );
		POP( SEQ, EXP );
		PAIRE( ID, EXP );
	        end loop;
	      end if;
	    end loop;
	  end  LISTE;

	begin
	  LISTE( D( SM_DISCRIMINANT_S, EFFECTIVE_TYPE ) );
	  if  D( SM_COMP_LIST, EFFECTIVE_TYPE ) /= TREE_VOID  and then  D( SM_COMP_LIST, EFFECTIVE_TYPE ) /= TREE_NIL  then
	    LISTE( D( AS_DECL_S, D( SM_COMP_LIST, EFFECTIVE_TYPE ) ) );
	  end if;
	end;
        end if;

			-- Pilier 3.7 : chemin canonique.  SM_NORMALIZED_COMP_S est la liste
			-- PLATE des valeurs dans l'ordre [discriminants] ++ [comp_list racine]
			-- ++ [variante active, recursivement] -- le front-end a deja normalise
			-- les formes positionnelle, nommee et mixte.  La variante active est
			-- choisie par la valeur STATIQUE du discriminant gouvernant (garantie
			-- RM83 4.3.1 des qu'une partie variante existe).
				---------------------------
				CANONICAL_RECORD_AGGREGATE:
        declare
	MAX_DISCR		:constant		:= 15;
	DISCR_IDS		: array ( 1 .. MAX_DISCR ) of TREE;
	DISCR_VALS	: array ( 1 .. MAX_DISCR ) of INTEGER;
	DISCR_CNT		: NATURAL		:= 0;
	COMP_EXP		: TREE;
	EST_DYN		: BOOLEAN		:= CODI.EST_RECORD_DYNAMIQUE( EFFECTIVE_TYPE );			--| option B : destination a descripteurs
	REC_VAR		:constant STRING	:= "__RECAGG" & NEW_LABEL;					--| @record de destination (si EST_DYN)

			------------------
	procedure		EMIT_ONE_COMPONENT_NU  ( COMP_ID : TREE; COMP_EXP : TREE;  PARENTH :BOOLEAN := FALSE )	--| lot 92 : PARENTH
	is		------------------
	  COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
	  COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );

			-------------------------
	  procedure	CONTROLER_CONTRAINTE_COMPOSANT
	  is		-------------------------
		--| Lot 50 (LRM 4.3, 4.3.1) : valeur d'un composant de sous-type record CONTRAINT
		--| (D : REC (C)) -- ses discriminants, ecrits dans la destination, egaux a ceux
		--| de la contrainte, sinon CONSTRAINT_ERROR.  Une expression de la contrainte qui
		--| nomme un discriminant de l'englobant le lit dans l'agregat en construction
		--| (discriminants ecrits les premiers) : objet record courant.  Expression sans
		--| discriminant : valeur elaboree au type (__DC_, lot 34).  Pile : @record, rendue.
	    CT		: TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	    CB		: TREE;
	    PROPRIO	: TREE		:= EFFECTIVE_TYPE;
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    AGD		:constant STRING	:= "__AGD" & LABEL_STR( NEW_LABEL );
	    AGC		:constant STRING	:= "__AGC" & LABEL_STR( NEW_LABEL );
	    SAUVE_NOM	:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
	    SAUVE_LVL	:constant LEVEL_NUM	:= CODI.REC_COURANT_LVL;
	    EXP_S	: SEQ_TYPE;
	    EXP		: TREE;
	    DECL_S	: SEQ_TYPE;
	    DECL	: TREE;
	  begin
	    if  not CODI.CHECKS_ENABLED  or else  CT.TY /= DN_CONSTRAINED_RECORD  then
	      return;
	    end if;
	    CB := FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) );
	    while  CB.TY = DN_CONSTRAINED_RECORD  loop
	      CB := FULL_TYPE_VIEW( D( SM_BASE_TYPE, CB ) );
	    end loop;
	    if  CB.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( CB )  then
	      return;
	    end if;
	    while  D( SM_DERIVED, PROPRIO ) /= TREE_VOID  loop						--| __DC_ : chez le record qui
	      PROPRIO := FULL_TYPE_VIEW( D( SM_DERIVED, PROPRIO ) );					--| declare le composant
	      while  PROPRIO.TY = DN_CONSTRAINED_RECORD  loop
	        PROPRIO := FULL_TYPE_VIEW( D( SM_BASE_TYPE, PROPRIO ) );
	      end loop;
	    end loop;
	    PUT_LINE( "VAR " & AGD & ", " & CODI.T_ADR );
	    PUT_LINE( "VAR " & AGC & ", " & CODI.T_ADR );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & AGD );						-- @record en construction
	    PUT( tab & "LIVA" & tab & LVL & ", " & AGD & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & AGC );						-- @composant
	    CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, AGD );
	    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, CT ) );
	    DECL_S := LIST( D( SM_DISCRIMINANT_S, CB ) );
	    while  not IS_EMPTY( DECL_S )  loop
	      POP( DECL_S, DECL );
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
		POP( ID_S, ID );
		POP( EXP_S, EXP );
		PUT( tab & OPER_LOADI_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab & LVL & ", " & AGC & ", " );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CB ) );
		PUT_LINE( TYPE_INFO_STR( CB ) & "." & PRINT_NAME( D( LX_SYMREP, ID ) ) );
		if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		  PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab
		       & IMAGE( DI( CD_LEVEL, PROPRIO ) ) & ", " );
		  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, PROPRIO ) );
		  PUT_LINE( TYPE_INFO_STR( PROPRIO ) & ".__DC_" & COMP_STR & '_'
			    & PRINT_NAME( D( LX_SYMREP, ID ) ) );
		else
		  CODE_VALEUR_DISCRIMINANT( CT, TREE_VOID, ID, EXP );
		end if;
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end;
	    end loop;
	    if  SAUVE_NOM'LENGTH > 0  then
	      CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );
	    else
	      CODI.OTER_REC_COURANT;
	    end if;
	  end	CONTROLER_CONTRAINTE_COMPOSANT;
		------------------------------

			-----------------------
	  procedure	CONTROLE_BAS_PARENTHESE
	  is		-----------------------
		--| Lot 93 : composant tableau contraint, valeur ((positionnel)) ou ("chaine") entre
		--| parentheses (LRM 4.3.2) : ses bornes partent de S'FIRST, S sous-type d'indice de
		--| la base, et doivent etre celles du composant (pas de glissement, LRM 4.3.1).
	    CT		: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
	    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CT ) );
	    BI		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) ) ) );
	    IDX, B, RNG, BR	: TREE;
	  begin
	    if  not CODI.CHECKS_ENABLED  or else  CT.TY /= DN_CONSTRAINED_ARRAY
	      or else  IS_EMPTY( IDX_S )  or else  IS_EMPTY( BI )
	    then
	      return;
	    end if;
	    POP( IDX_S, IDX );
	    POP( BI, B );
	    RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	    BR  := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	    if  IS_EMPTY( IDX_S )  and then  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
	      and then  BR /= TREE_VOID  and then  BR.TY = DN_RANGE
	    then
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	      CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	      PUT_LINE( tab & "CNE" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    end if;
	  end	CONTROLE_BAS_PARENTHESE;
		-----------------------
	begin
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
			--| Option B : la destination a deja ses descripteurs (objet neuf ou
			--| existant).  Donnees a objet + OFS.  Agregat tableau : bornes lues
			--| dans la destination (objet record courant) ; autre source : copie
			--| de SIZ octets du descripteur.
	    PUT_LINE( tab & "DUP" );
	    PUT( tab & "LVA" & tab & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );							-- @descripteur
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      declare
	        DAG	:constant STRING	:= "__DAG" & LABEL_STR( NEW_LABEL );
	      begin
	        PUT_LINE( "VAR " & DAG & ", " & CODI.T_ADR );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DAG );				-- @descripteur
	        CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	        declare
		C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	        begin
		C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
		C.DESC_LEN := DAG'LENGTH;
		C.APPARTENANCE := TRUE;								--| lot 55 (LRM 4.3.1)
		C.PARENTHESE := PARENTH;							--| lot 92 (c43004b, 4)
		CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
		CODE_AGGREGATE_CTX( COMP_EXP, COMP_TYPE, TREE_VOID, C );
		CODI.OTER_REC_COURANT;
	        end;
	      end;
	    else
	      CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	      PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
	      CODI.REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR & '+' & IMAGE( CODI.DESC_SIZ ) );
	      PUT_LINE( tab & "LI" & tab & "3" );
	      PUT_LINE( tab & "SAR" );								-- LEN (octets)
	      if  COMP_EXP.TY = DN_STRING_LITERAL  then							-- nom UNIQUE : A, B : T := agregat
	        declare										-- code deux fois le meme arbre
		NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
	        begin
		CODE_DOUBLET_LITTERAL( COMP_EXP, NOM );	--| lot 88
		PUT_LINE( tab & "LA" );								-- @doublet -> @data
	        end;
	      else
	        CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
	      end if;
	      PUT_LINE( tab & "BLKMOV" );
	    end if;
	    return;
	  end if;

	  if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then						--| lot 31 : objet composant a objet + OFS,
	    PUT_LINE( tab & "DUP" );									--| deja pose (discriminants, descripteurs) ;
	    PUT( tab & "LVA" & tab & ", " );								--| valeur comme par affectation (controle
	    CODI.REGIONS_PATH( TYPE_NAME );								--| des discriminants)
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
	    CODI.DESC_REC_VERS_OBJET( COMP_ID );
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	    else
	      CODE_COPIE_RECORD_DYNAMIQUE( COMP_EXP, COMP_TYPE );
	    end if;
	    return;
	  end if;

	  COMP_TYPE := CODI.VUE_COMPLETE( COMP_TYPE );

	  if  COMP_TYPE.TY = DN_CONSTRAINED_RECORD  then
	    COMP_TYPE := CODI.VUE_COMPLETE( D( SM_BASE_TYPE, COMP_TYPE ) );					--| lot 92 : P.PRIV (0), base privee
	  end if;											--| (c43004c, 7)

	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LVA" & tab & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );

	  if  COMP_EXP.TY = DN_AGGREGATE  then
	    if  PARENTH  and then  FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 92 (LRM 4.3.2) : composant
	      declare										--| ((positionnel)) -- borne basse
	        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, COMP_EXP ) );		--| S'FIRST du sous-type d'indice
	        ASSOC	: TREE;									--| (c43205f, F2)
	        POSIT	: BOOLEAN	:= not IS_EMPTY( SEQ );
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then  POSIT := FALSE;  end if;
	        end loop;
	        if  POSIT  then
		CONTROLE_BAS_PARENTHESE;
	        end if;
	      end;
	    end if;
	    CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	    if  COMP_TYPE.TY = DN_RECORD  then								--| lot 50 : contrainte du composant
	      CONTROLER_CONTRAINTE_COMPOSANT;
	    end if;

	  elsif  COMP_TYPE.TY = DN_RECORD  then
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
	    PUT_LINE( TYPE_INFO_STR( COMP_TYPE  ) & ".size" );

	    CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
	    PUT_LINE( tab & "BLKMOV" );
	    CONTROLER_CONTRAINTE_COMPOSANT;								--| lot 50

	  elsif  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	    declare
	      SIZ_BITS : NATURAL := DI( CD_IMPL_SIZE, COMP_TYPE );
	    begin
	      if  SIZ_BITS = 0  then
		PUT_LINE( "; CODE_AGGREGATE record : composant tableau de taille dynamique non gere" );
		raise PROGRAM_ERROR;								-- n 96 : bruyant, on completera au premier client
	      end if;
	      PUT_LINE( tab & "LI" & tab & IMAGE( SIZ_BITS / 8 ) );
	      if  COMP_EXP.TY = DN_PARENTHESIZED  and then  D( AS_EXP, COMP_EXP ).TY = DN_STRING_LITERAL  then	--| lot 93 : ("WHY") -- bornes
	        CONTROLE_BAS_PARENTHESE;								--| S'FIRST .. (c42007f, 2A)
	        CODE_DOUBLET_LITTERAL( D( AS_EXP, COMP_EXP ), "STRCMP_" & NEW_LABEL );
	      elsif  COMP_EXP.TY = DN_STRING_LITERAL  then						--| lot 92 : nom UNIQUE -- P | R => "ABC"
	        CODE_DOUBLET_LITTERAL( COMP_EXP, "STRCMP_" & NEW_LABEL );				--| code deux fois le meme arbre
	      else											--| (c43106a, symbole duplique)
	        CODE_EXP( COMP_EXP );									-- valeur tableau : adresse des data
	      end if;
	      PUT_LINE( tab & "LA  ,  0" );
	      PUT_LINE( tab & "BLKMOV" );								-- meme forme que la branche DN_RECORD
	    end;

	  else
	    CODE_EXP( COMP_EXP );
	    CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) );					--| lot 50 (LRM 4.3) : sous-type du composant
	    PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );					--| (discriminant compris)
	  end if;

	end	EMIT_ONE_COMPONENT_NU;
		---------------------

			------------------
	procedure		EMIT_ONE_COMPONENT  ( COMP_ID : TREE; COMP_EXP : TREE )
	is		------------------
		--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b) : le sous-agregat
		--| lui-meme, comme un composant agregat nu (type de contexte, destination).
	begin
	  EMIT_ONE_COMPONENT_NU( COMP_ID, CODI.AGREGAT_NU( COMP_EXP ), PARENTH => COMP_EXP.TY = DN_PARENTHESIZED );
	end	EMIT_ONE_COMPONENT;
		------------------

		------------------
	function  LOOKUP_DISCR_VALUE  ( DISCR_DEFN : TREE ) return INTEGER
	is	------------------
	begin
	  for I in 1 .. DISCR_CNT loop
	    if  DISCR_IDS( I ) = DISCR_DEFN  then
	      return DISCR_VALS( I );
	    end if;
	  end loop;

	  PUT_LINE( "; CODE_AGGREGATE record : discriminant de variante sans valeur statique" );
	  raise PROGRAM_ERROR;

	end	LOOKUP_DISCR_VALUE;
		------------------

		---------------
	function  VARIANT_MATCHES	( VAR_E : TREE; VAL : INTEGER ) return BOOLEAN
	is	---------------
	  CHOICES : SEQ_TYPE	:= LIST( D( AS_CHOICE_S, VAR_E ) );
	  CH		: TREE;
	begin
	  while  not IS_EMPTY( CHOICES )  loop
	    POP( CHOICES, CH );

	    if  CH.TY = DN_CHOICE_EXP  or else  CH.TY = DN_CHOICE_RANGE  then					--| lot 24 : valeur, intervalle,
	      declare										--| sous-type (BORNES_CHOIX)
	        LO, HI	: INTEGER;
	        OK	: BOOLEAN;
	      begin
	        BORNES_CHOIX( CH, LO, HI, OK );
	        if  not OK  then
		PUT_LINE( "; CODE_AGGREGATE record : choix de variante non statique" );
		raise PROGRAM_ERROR;
	        end if;
	        if  LO <= VAL  and then  VAL <= HI  then
		return TRUE;
	        end if;
	      end;

	    elsif  CH.TY = DN_CHOICE_OTHERS  then
	      return TRUE;										-- toujours en derniere position (RM83 3.7.3)

	    else
	      PUT_LINE( "; CODE_AGGREGATE record : choix de variante non gere "
			& NODE_NAME'IMAGE( CH.TY ) );
	      raise PROGRAM_ERROR;
	    end if;
	  end loop;

	  return  FALSE;

	end	VARIANT_MATCHES;
		---------------

		--------------
	procedure WALK_COMP_LIST	( CL : TREE )
	is	--------------
	  V_DECL_S	: SEQ_TYPE;
	  V_DECL  : TREE;
	begin
	  if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	    return;
	  end if;

	  V_DECL_S := LIST( D( AS_DECL_S, CL ) );

	  while  not IS_EMPTY( V_DECL_S )  loop
	    POP( V_DECL_S, V_DECL );

	    if  V_DECL.TY /= DN_NULL_COMP_DECL  then
	      declare
	        COMP_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, V_DECL ) );
	        COMP_ID	: TREE;
	      begin
	        while  not IS_EMPTY( COMP_ID_S )  loop
		POP( COMP_ID_S, COMP_ID );

		if  IS_EMPTY( NORM_SEQ )  then
		  PUT_LINE( "; CODE_AGGREGATE record : forme normalisee incomplete" );
		  raise PROGRAM_ERROR;
		end if;

		POP( NORM_SEQ, COMP_EXP );
		EMIT_ONE_COMPONENT( COMP_ID, COMP_EXP );
	        end loop;
	      end;
	    end if;
	  end loop;

	  declare
	    VP	: TREE	:= D( AS_VARIANT_PART, CL );
	  begin
	    if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	      declare
	        GOV_DEFN	: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
	        VAL	: INTEGER := LOOKUP_DISCR_VALUE( GOV_DEFN );
	        VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	        VAR_E	: TREE;
	      begin
	        while  not IS_EMPTY( VAR_S )  loop
		POP( VAR_S, VAR_E );

		if  VAR_E.TY = DN_VARIANT  and then  VARIANT_MATCHES( VAR_E, VAL )  then
		  WALK_COMP_LIST( D( AS_COMP_LIST, VAR_E ) );
		  return;
		end if;
	        end loop;

	        PUT_LINE( "; CODE_AGGREGATE record : aucune variante pour la valeur"
			& INTEGER'IMAGE( VAL ) );
	        raise PROGRAM_ERROR;
	      end;
	    end if;
	  end;

	end	WALK_COMP_LIST;
		--------------

        begin
	if  not IS_EMPTY( NORM_SEQ )  then

	  if  EST_DYN  then									--| option B : @record garde pour les
	    PUT_LINE( "VAR " & REC_VAR & ", " & CODI.T_ADR );					--| composants dynamiques
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR );
	  end if;

				-- 1. Discriminants, dans l'ordre de declaration ; leur valeur
				-- statique (SM_VALUE) est retenue pour choisir les variantes.
	  declare
	    DSCRMT_DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, EFFECTIVE_TYPE ) );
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

		if  IS_EMPTY( NORM_SEQ )  then
		  PUT_LINE( "; CODE_AGGREGATE record : discriminant absent de la forme normalisee" );
		  raise PROGRAM_ERROR;
		end if;

		POP( NORM_SEQ, COMP_EXP );

		declare
		  SV	: TREE	:= CODI.VALEUR_OU_VIDE( COMP_EXP );					--| lot 81 : discriminant A (I) (c32001c)
		begin
		  if  ( ( SV.PT  = HI  and then  SV.NOTY = DN_NUM_VAL )
	         or else ( SV.PT /= HI  and then  SV.TY	= DN_NUM_VAL ) )
		    and then  DISCR_CNT < MAX_DISCR
		  then
		    DISCR_CNT := DISCR_CNT + 1;
		    DISCR_IDS ( DISCR_CNT ) := DISCR_ID;
		    DISCR_VALS( DISCR_CNT ) := DI( SM_VALUE, COMP_EXP );
		  end if;
		end;

		if  EST_DYN  and then  CODI.CHECKS_ENABLED  then						--| option B : la destination a deja ses
		  declare										--| discriminants (objet existant ou neuf) :
		    LIBRE	:constant STRING	:= LABEL_STR( NEW_LABEL );					--| egalite exigee (LRM 5.2), avant d'ecrire --
		  begin										--| sauf destination MUTABLE (etape 3)
		    PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TYPE_NAME_STR & ".__MUTABLE" );
		    PUT_LINE( tab & "BT" & tab & LIBRE );
		    PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab
		         & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
		    CODI.REGIONS_PATH( DISCR_ID );
		    PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		    CODE_EXP( COMP_EXP );
		    PUT_LINE( tab & "CNE" );
		    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		    PUT_LINE( LIBRE & ':' );
		  end;
		end if;

		EMIT_ONE_COMPONENT( DISCR_ID, COMP_EXP );
	        end loop;
	      end;
	    end loop;
	  end;

	  if  EST_DYN  then										--| option B : les discriminants ont pu
	    DECLARATIONS.CODE_INIT_DESCRIPTEURS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );
	    if  DECLARATIONS.A_COMPOSANTS_RECORDS( EFFECTIVE_TYPE )  then					--| lot 31 : composants records reposes
	      DECLARATIONS.CODE_POSER_COMPOSANTS_RECORDS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );
	    end if;	--| CHANGER (destination mutable) : les
	  end if;											--| descripteurs suivent

				-- 2. Comp_list racine puis variante active, recursivement.
	  WALK_COMP_LIST( D( SM_COMP_LIST, EFFECTIVE_TYPE ) );

	  PUT_LINE( tab & "DROP" );									-- enlever @data record
	  return;
	end if;
        end	CANONICAL_RECORD_AGGREGATE;
		---------------------------

			-- Repli (agregat sans forme normalisee) : chemins historiques.
				-----------------------------
				NAMED_ASSIGN_RECORD_AGGREGATE:

        declare
	ASSOC_S	: SEQ_TYPE := LIST( D( AS_GENERAL_ASSOC_S, AGGREGATE ) );
	ASSOC	: TREE;
	HAS_NAMED : BOOLEAN := FALSE;
		------------------
	procedure STORE_RECORD_FIELD ( FIELD_ID : TREE; FIELD_EXP : TREE )
	is	------------------
	  FIELD_TYPE	: TREE		:= D( SM_OBJ_TYPE, FIELD_ID );
	  FIELD_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, FIELD_ID ) );
	begin
	  FIELD_TYPE := CODI.VUE_COMPLETE( FIELD_TYPE );

	  if  FIELD_TYPE.TY = DN_CONSTRAINED_RECORD  then
	    FIELD_TYPE := D( SM_BASE_TYPE, FIELD_TYPE );
	  end if;

	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LVA" & tab & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "." & FIELD_STR );

	  if  FIELD_EXP.TY = DN_AGGREGATE  then
	    CODE_AGGREGATE( FIELD_EXP, FIELD_TYPE );

	  elsif  FIELD_TYPE.TY = DN_RECORD  then
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, FIELD_TYPE ) );
	    PUT_LINE( TYPE_INFO_STR( FIELD_TYPE ) & ".size" );

	    CODE_COMPOSITE_DATA_ADDRESS( FIELD_EXP );
	    PUT_LINE( tab & "BLKMOV" );

	  else
	    EXPRESSIONS.CODE_EXP( FIELD_EXP );
	    PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( FIELD_TYPE ) );
	  end if;

	end	STORE_RECORD_FIELD;
		------------------

        begin
	while  not IS_EMPTY( ASSOC_S )  loop
	  POP( ASSOC_S, ASSOC );

	  if  ASSOC.TY = DN_NAMED  then
	    HAS_NAMED := TRUE;

	    declare
	      FIELD_EXP	: TREE		:= D( AS_EXP, ASSOC );
	      CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	      CH		: TREE;
	      FIELD_ID	: TREE;
	    begin
	      while  not IS_EMPTY( CHOICES )  loop
	        POP( CHOICES, CH );

	        if  CH.TY = DN_CHOICE_EXP  then
		FIELD_ID := D( SM_DEFN, D( AS_EXP, CH ) );

		if  FIELD_ID = TREE_VOID  or else  FIELD_ID = TREE_NIL  then
		  PUT_LINE( "; CODE_AGGREGATE record : choix sans SM_DEFN" );
		  raise PROGRAM_ERROR;
		end if;

		STORE_RECORD_FIELD( FIELD_ID, FIELD_EXP );

	        elsif CH.TY = DN_CHOICE_OTHERS then
		PUT_LINE( "; CODE_AGGREGATE record : others non encore traite" );
		raise PROGRAM_ERROR;

	        else
		PUT_LINE( "; CODE_AGGREGATE record : choix non gere " & NODE_NAME'IMAGE( CH.TY ) );
		raise PROGRAM_ERROR;
	        end if;
	      end loop;
	    end;
	  end if;
	end loop;

	if  HAS_NAMED  then
	  PUT_LINE( tab & "DROP" );	   -- enlever @record initial
	  return;
	end if;
        end	NAMED_ASSIGN_RECORD_AGGREGATE;
		-----------------------------

				-----------------------
				ASSIGN_RECORD_AGGREGATE:
        declare
	COMP_DECL_S	: SEQ_TYPE	:= LIST( D( AS_DECL_S, D( SM_COMP_LIST, EFFECTIVE_TYPE ) ) );
	COMP_EXP		: TREE;
	COMP_DECL		: TREE;

        begin
SCAN_DECLS:
	while not IS_EMPTY( COMP_DECL_S )  loop
	  POP( COMP_DECL_S, COMP_DECL );

	  if  COMP_DECL.TY /= DN_NULL_COMP_DECL  then

	    declare
	      COMP_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, COMP_DECL ) );
	      COMP_ID	: TREE;

	    begin
SCAN_IDS:
	      while  not IS_EMPTY( COMP_ID_S )  loop
	        POP( COMP_ID_S, COMP_ID );
	        exit SCAN_DECLS  when  IS_EMPTY( NORM_SEQ );						-- securite : agregat plus court que decls
	        POP( NORM_SEQ, COMP_EXP );
	        declare
		COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
		COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );

	        begin
		if  COMP_EXP.TY = DN_AGGREGATE  then
		  PUT_LINE( tab & "DUP" );
		  PUT( tab & "LVA" & tab & ", " );							-- composant composite : calculer adresse dans zone parent
		  CODI.REGIONS_PATH( TYPE_NAME );
		  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		  CODE_AGGREGATE( COMP_EXP, COMP_TYPE );						-- adresse du sous-composant empilée, appel récursif

		else
		  declare
		    EFFECTIVE_COMP_TYPE	: TREE	:= COMP_TYPE;
		  begin
		    EFFECTIVE_COMP_TYPE := CODI.VUE_COMPLETE( EFFECTIVE_COMP_TYPE );

		    if  EFFECTIVE_COMP_TYPE.TY = DN_RECORD  then
		  -- Composante record : BLKMOV depuis les donnees de la source vers l'offset dans le parent
		      declare
		        CN_STR : constant STRING := TYPE_INFO_STR( EFFECTIVE_COMP_TYPE );
		      begin
		    -- @DST = adresse de la composante dans le record parent
		        PUT_LINE( tab & "DUP" );
		        PUT( tab & "LVA" & tab & ", " );
		        CODI.REGIONS_PATH( TYPE_NAME );
		        PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );

		        PUT( tab & "LI" & tab );
		        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, EFFECTIVE_COMP_TYPE ) );
		        PUT_LINE( CN_STR & ".size" );	         -- LEN

		        CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );

		        PUT_LINE( tab & "BLKMOV" );
		      end;

		    else
		  -- Composante scalaire : store direct
		      PUT_LINE( tab & "DUP" );
		      PUT( tab & "LVA" & tab & ", " );
		      CODI.REGIONS_PATH( TYPE_NAME );
		      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		      EXPRESSIONS.CODE_EXP( COMP_EXP );
		      PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( EFFECTIVE_COMP_TYPE ) );
		    end if;
		  end;
		end if;
	        end;
	      end loop		SCAN_IDS;
				--------
	    end;
	  end if;
	end loop		SCAN_DECLS;
			----------
	PUT_LINE( tab & "DROP" );									-- Enlever l'adresse de debut data record de reference

        end	ASSIGN_RECORD_AGGREGATE;
		-----------------------
      end;
    end if;

  end	CODE_AGGREGATE_CTX;
	------------------


		----------------------------
  procedure	CODE_ARRAY_AGGREGATE_DYNAMIC	( AGG, TYPE_SPEC : TREE )
    is		----------------------------

      BASE_TYPE	: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
      COMP_TYPE	: TREE		:= D( SM_COMP_TYPE, BASE_TYPE );
      COMP_BITS	: INTEGER		:= DI( CD_IMPL_SIZE, COMP_TYPE );
      COMP_BYTES	: INTEGER		:= COMP_BITS / CODI.STORAGE_UNIT;
      LVL		: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
      TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
      ANON	: constant STRING	:= ANONYMOUS_NAME_AT( AGG );

    -- Bornes de l'agrégat : SM_DISCRETE_RANGE ou les CHOICES du premier NAMED
      NORM_SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
  begin
    -- ---- Declarations ----
    PUT_LINE( "namespace " & ANON );
    PUT_LINE( "  VAR SIZ__, D" );
    PUT_LINE( "  VAR _COMP_SIZ, D" );
    PUT_LINE( "  VAR _FST_1, D" );
    PUT_LINE( "  VAR _LST_1, D" );
    PUT_LINE( "end namespace" );
    PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
    PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

    -- ---- Calculer et stocker FST et LST ----
    -- Pour STRING'(1..COMPL=>'0'), SM_DISCRETE_RANGE de l'agrégat
    -- donne la range (AS_EXP1=1, AS_EXP2=COMPL).
    declare
      DR : TREE := D( SM_DISCRETE_RANGE, AGG );
    begin
      if DR /= TREE_VOID then
        CODE_DISCRETE_RANGE_BOUND( DR, IS_LAST => FALSE );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._FST_1" );
        CODE_DISCRETE_RANGE_BOUND( DR, IS_LAST => TRUE );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._LST_1" );
      else
        -- Pas de range explicite : FST=1, LST=nb d'elements dans l'agrégat
        PUT_LINE( tab & "LI  1" );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._FST_1" );
        -- LST = nombre d'associations (taille de NORM_SEQ)
        -- Pour 'others', c'est la range entière -> fallback LI 0
        PUT_LINE( tab & "LI  0" );
        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._LST_1" );
      end if;
    end;
    -- COMP_SIZ
    PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "._COMP_SIZ" );

    -- ---- Allouer (LST - FST + 1) * COMP_BYTES octets sur co-pile ----
    PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "._LST_1" );
    PUT_LINE( tab & "INC" );
    PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "._FST_1" );
    PUT_LINE( tab & "SUB" );
    -- SIZ total en bits
    if COMP_BITS /= CODI.STORAGE_UNIT then
      PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
    end if;
    PUT_LINE( tab & "DUP" );
    CODI.CONTROLE_TAILLE;										--| lot Booch A22
    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & ".SIZ__" );
    -- Re-calculer en octets pour l'allocation
    PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "._LST_1" );
    PUT_LINE( tab & "INC" );
    PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "._FST_1" );
    PUT_LINE( tab & "SUB" );
    if COMP_BYTES /= 1 then
      PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
      PUT_LINE( tab & "MUL" );
    end if;
    PUT_LINE( tab & "CO_VAR" );	      -- @data sur pile
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );  -- sauvegarder data_ptr

    -- ---- Remplir info_ptr ----
    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & ".SIZ__" );
    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

    -- ---- Appeler CODE_AGGREGATE avec @data en tête de pile ----
    -- (CO_VAR a laissé @data, DUP l'a copié, Sa l'a consommé,
    -- il reste le premier @data sur la pile pour CODE_AGGREGATE)
    CODE_AGGREGATE( AGG, TYPE_SPEC );

    -- ---- Laisser @doublet sur la pile ----
    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

  end	CODE_ARRAY_AGGREGATE_DYNAMIC;
	----------------------------


			-------------------------------
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE )
  is			-------------------------------
	-- Option B : pile = @descripteur du composant dynamique COMP_ID dans un
	-- objet qui a ses descripteurs.  Ecrit VALEUR dans ses donnees : agregat
	-- tableau aux bornes du DESCRIPTEUR (evaluation unique), sinon copie de
	-- SIZ octets.  Consomme l'adresse.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    DAG		:constant STRING	:= "__DAG" & LABEL_STR( NEW_LABEL );
  begin
    PUT_LINE( "VAR " & DAG & ", " & CODI.T_ADR );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & DAG );
    CODI.DESC_VERS_DONNEES( COMP_ID );									-- @donnees
    if  VALEUR.TY = DN_AGGREGATE  then
      declare
        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
      begin
        C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
        C.DESC_LEN := DAG'LENGTH;
        CODE_AGGREGATE_CTX( VALEUR, D( SM_OBJ_TYPE, COMP_ID ), TREE_VOID, C );
      end;
    elsif  SANS_GLISSEMENT  and then  CODI.CHECKS_ENABLED  then					--| lot 91 (LRM 3.7) : valeur par defaut
      declare											--| d'un composant -- bornes de la valeur
	N	:constant NATURAL	:= CODI.DESC_DIMS( COMP_ID );					--| egales a celles du descripteur, pas
	SI	:constant STRING	:= DAG & "_si";							--| de glissement (c37008c) ; puis copie
	SD	:constant STRING	:= DAG & "_sd";
	function  OFS_BORNE ( K :INTEGER;  IS_LAST :BOOLEAN )  return INTEGER  is			-- disposition d'un patron
	  OFS	: INTEGER;
	begin
	  if  K = N  then  OFS := 8;  else  OFS := 20 + 12 * ( N - 1 - K );  end if;
	  if  IS_LAST  then  OFS := OFS + 4;  end if;
	  return  OFS;
	end  OFS_BORNE;
      begin
	PUT_LINE( tab & "DROP" );									-- @donnees, reprises du descripteur
	PUT_LINE( "VAR " & SI & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & SD & ", " & CODI.T_ADR );
	CODE_ARRAY_OPERAND( VALEUR, "VCD_" & NEW_LABEL, FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) );	-- @doublet de la valeur
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "LA" & tab & "-1, 0" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SD );
	PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SI );
	for  K in 1 .. N  loop
	  for  B in BOOLEAN  loop
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SI );
	    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, B ) ) );
	    if  B  then
	      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_LST( K, N ) ) );
	    else
	      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_FST( K, N ) ) );
	    end if;
	    PUT_LINE( tab & "CNE" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end loop;
	end loop;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & DAG );
	CODI.DESC_VERS_DONNEES( COMP_ID );								-- @donnees
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- LEN (octets)
	PUT_LINE( tab & "LA" & tab & LVL & ", " & SD );
	PUT_LINE( tab & "BLKMOV" );
      end;
    else
      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
      PUT_LINE( tab & "LI" & tab & "3" );
      PUT_LINE( tab & "SAR" );									-- LEN (octets)
      if  VALEUR.TY = DN_STRING_LITERAL  then
        declare
	NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
        begin
	CODE_DOUBLET_LITTERAL( VALEUR, NOM );	--| lot 88
	PUT_LINE( tab & "LA" );
        end;
      else
        CODE_COMPOSITE_DATA_ADDRESS( VALEUR );
      end if;
      PUT_LINE( tab & "BLKMOV" );
    end if;
  end	CODE_VALEUR_COMPOSANT_DYNAMIQUE;
	-------------------------------


			---------------------------
  procedure		CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING )
  is			---------------------------
	-- Lot Booch A10 (LRM 4.3.2, 5.2) : R.C := (OTHERS => ...), C composant dynamique
	-- (option B).  Pile = adresse a remplir (les donnees du composant, ou un
	-- temporaire de meme taille) ; DESC = cellule qui contient @descripteur du
	-- composant COMP_ID.  L'agregat est ecrit aux bornes du DESCRIPTEUR, celles
	-- de la destination : pas de glissement.  Consomme l'adresse.
    C		: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
  begin
    C.DESC_VAR( 1 .. DESC'LENGTH ) := DESC;
    C.DESC_LEN := DESC'LENGTH;
    CODE_AGGREGATE_CTX( AGG, D( SM_OBJ_TYPE, COMP_ID ), TREE_VOID, C );
  end	CODE_AGREGAT_AU_DESCRIPTEUR;
	---------------------------


	--------
end	AGREGATS;
	--------
