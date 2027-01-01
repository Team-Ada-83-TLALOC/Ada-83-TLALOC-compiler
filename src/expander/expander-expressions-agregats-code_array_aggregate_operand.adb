------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS.AGREGATS )

			----------------------------
	  procedure	CODE_ARRAY_AGGREGATE_OPERAND		( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
							  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		----------------------------

	  COMP_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, CONTEXT_TYPE ) ) );
	  COMP_BITS	: INTEGER		:= COMP_SIZE_BITS( COMP_TYPE );
	  COMP_BYTES	: INTEGER		:= COMP_BITS / CODI.STORAGE_UNIT;

	    LVL		: constant STRING := IMAGE( CODI.CUR_LEVEL );

	    AGG_TYPE	: TREE := D( SM_EXP_TYPE, AGG );
	    RNG		: TREE := TREE_VOID;
	    CTX_TYPE	: TREE := FULL_TYPE_VIEW( CONTEXT_TYPE );
	    BORNES_DU_CONTEXTE : BOOLEAN := FALSE;
	    DYN		: BOOLEAN := DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE );		--| lot 28
			---------------
	    function	AGGREGATE_RANGE		return TREE
	    is		---------------
	      R		: TREE := D( SM_DISCRETE_RANGE, AGG );
	      SEQ		: SEQ_TYPE;
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH		: TREE;
	    begin
	      if R /= TREE_VOID then
	        return R;
	      end if;

	      -- Cas fréquent des agrégats nommés :
	      -- (1..TEST_NAME_LEN => ' ')
	      SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );

	      while not IS_EMPTY( SEQ ) loop
	        POP( SEQ, ASSOC );

	        if ASSOC.TY = DN_NAMED then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );

		while not IS_EMPTY( CHOICES ) loop
		  POP( CHOICES, CH );

		  if CH.TY = DN_CHOICE_RANGE then
		    return D( AS_DISCRETE_RANGE, CH );
		  end if;
		end loop;
	        end if;
	      end loop;

	      return  TREE_VOID;

	    end	AGGREGATE_RANGE;
		---------------


			---------------
	    function	NB_POSITIONNELS		return NATURAL
	    is		---------------
	      -- Nombre de composants d'un agregat PUREMENT positionnel ; 0 des
	      -- qu'une association nommee (ou others) est presente.
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		return  0;
	        end if;
	        N := N + 1;
	      end loop;
	      return  N;

	    end	NB_POSITIONNELS;
		---------------


			--------
	    function	NB_CHOIX		return NATURAL
	    is		--------
	      -- Lot 50 : nombre de choix (hors others) des associations nommees.
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH		: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY /= DN_CHOICE_OTHERS  then
		    N := N + 1;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  N;
	    end	NB_CHOIX;
		--------


			------------------------
	    procedure	CODE_INDEX_SUBTYPE_FIRST
	    is		------------------------
	      -- Empile S'FIRST, S sous-type d'indice (premiere dimension) du type de
	      -- base du contexte. Litteral d'enumeration DEFINISSANT : SM_POS direct
	      -- (meme regle que STATIC_BOUND_VALUE de TYPES_DECLS).
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, BASE_TYPE ) );				-- DN_ARRAY : sm_index_s (diana.idl)
	      IDX_TYPE	: TREE;
	      IDX_RANGE	: TREE;
	      FST		: TREE;
	    begin
	      POP( IDX_S, IDX_TYPE );
	      if  IDX_TYPE.TY = DN_INDEX  then							-- idiome ADD_INDEX_DIMENSION
	        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	      end if;
	      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );

	      if  IDX_RANGE.TY = DN_RANGE  then
	        FST := D( AS_EXP1, IDX_RANGE );
	        if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
	        else
		CODE_EXP( FST );
	        end if;
	      else
	        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => FALSE );
	      end if;

	    end	CODE_INDEX_SUBTYPE_FIRST;
		------------------------

		------------------------
	    procedure	CODE_INDEX_SUBTYPE_LAST
	    is		------------------------
	      -- Lot 92 : S'LAST, comme CODE_INDEX_SUBTYPE_FIRST (c43215a/b).
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, BASE_TYPE ) );				-- DN_ARRAY : sm_index_s (diana.idl)
	      IDX_TYPE	: TREE;
	      IDX_RANGE	: TREE;
	      FST		: TREE;
	    begin
	      POP( IDX_S, IDX_TYPE );
	      if  IDX_TYPE.TY = DN_INDEX  then							-- idiome ADD_INDEX_DIMENSION
	        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	      end if;
	      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );

	      if  IDX_RANGE.TY = DN_RANGE  then
	        FST := D( AS_EXP2, IDX_RANGE );
	        if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
	        else
		CODE_EXP( FST );
	        end if;
	      else
	        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => TRUE );
	      end if;

	    end	CODE_INDEX_SUBTYPE_LAST;
		------------------------


			-----------
	    function	AVEC_OTHERS		return BOOLEAN
	    is		-----------
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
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
		  if  CH.TY = DN_CHOICE_OTHERS  then
		    return  TRUE;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  FALSE;

	    end	AVEC_OTHERS;
		-----------


			-------------
	    function	NB_DIMENSIONS		return NATURAL
	    is		-------------
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) ) ) );
	      IDX	: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( IDX_S )  loop
	        POP( IDX_S, IDX );
	        N := N + 1;
	      end loop;
	      return  N;

	    end	NB_DIMENSIONS;
		-------------


			------------------
	    procedure	CODE_CONTEXT_BOUND	( IS_LAST :BOOLEAN )
	    is		------------------
	      -- Borne de la 1re dimension du sous-type CONTRAINT du contexte, lue
	      -- dans son bloc info (idiome 'FIRST/'LAST de marque de type tableau).
	    begin
	      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
	      if  IS_LAST  then
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._LST_1" );
	      else
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_1" );
	      end if;

	    end	CODE_CONTEXT_BOUND;
		------------------

			-----------------
	    procedure	OPERANDE_MULTIDIM
	    is		-----------------
	      -- Lot 35 (dette D6, LRM 4.3.2) : agregat a N > 1 dimensions en
	      -- operande.  Bornes de la dimension K : PREMIER sous-agregat de
	      -- profondeur K (contexte contraint si others ou positionnel, choix
	      -- nommes min .. max, positionnel S'FIRST .. S'FIRST + N - 1).  Bloc
	      -- info anonyme a la disposition des types, dimension interieure
	      -- d'abord : SIZ__, _COMP_SIZ, _FST_n, _LST_n, _SIZ_n-1, _FST_n-1, ...,
	      -- _SIZ_1, _FST_1, _LST_1 (_SIZ_K : taille d'une tranche, en bits).
	      -- Remplissage : CODE_ARRAY_AGGREGATE lit les bornes dans ce bloc.
	      INFO	:constant STRING	:= ANON & "_info";
	      N		: NATURAL		:= NB_DIMENSIONS;
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE		:= LIST( D( SM_INDEX_S, BASE_TYPE ) );
	      IDX	: TREE;
	      SUB	: TREE		:= AGG;
	      CHOIX_EVALUE	: TABLE_CHOIX;							--| lot 36 : choix intervalle deja evalue
										--| pour les bornes (dimension K)
			---------
	      procedure	BORNE_DE	( NOM :STRING;  K :NATURAL )
	      is		---------
	      begin
	        PUT_LINE( tab & "LD  " & LVL & ", " & INFO & "." & NOM & "_" & IMAGE( K ) );
	      end	BORNE_DE;
		--------

			-------------
	      procedure	INDICE_FIRST	( IDX_NODE :TREE )						--| S'FIRST, S sous-type d'indice
	      is		-------------							--| (idiome CODE_INDEX_SUBTYPE_FIRST)
	        IDX_TYPE	: TREE		:= IDX_NODE;
	        IDX_RANGE	: TREE;
	        FST	: TREE;
	      begin
	        if  IDX_TYPE.TY = DN_INDEX  then
		IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	        end if;
	        IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
	        if  IDX_RANGE.TY = DN_RANGE  then
		FST := D( AS_EXP1, IDX_RANGE );
		if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		  PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
		else
		  CODE_EXP( FST );
		end if;
	        else
		CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => FALSE );
	        end if;
	      end	INDICE_FIRST;
		------------

			-------------------
	      function	UN_CHOIX_INTERVALLE	( S, R :TREE )	return TREE
	      is		-------------------
	        -- Lot 36 : le choix intervalle unique de S, si son intervalle EST R
	        -- (meme noeud : memes expressions, deja evaluees) ; sinon TREE_VOID.
	        SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_RANGE  and then  D( AS_DISCRETE_RANGE, CH ) = R  then
		      return  CH;
		    end if;
		  end loop;
		end if;
	        end loop;
	        return  TREE_VOID;
	      end	UN_CHOIX_INTERVALLE;
		-------------------

			----------
	      procedure	BORNES_DIM	( K :NATURAL;  S :TREE;  IDX_NODE :TREE )
	      is		----------
	        FST_V	:constant STRING	:= INFO & "._FST_" & IMAGE( K );
	        LST_V	:constant STRING	:= INFO & "._LST_" & IMAGE( K );
	        R	: TREE		:= D( SM_DISCRETE_RANGE, S );
	        NB_POS	: NATURAL		:= 0;
	        NB_NOM	: NATURAL		:= 0;
	        OTH	: BOOLEAN		:= FALSE;
	        SEQ	: SEQ_TYPE;
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	        PREMIER	: BOOLEAN		:= TRUE;

			--------
	        procedure	MIN_MAX	( EST_MAX :BOOLEAN )					--| pile : valeur candidate
	        is		--------
		V	:constant STRING	:= LABEL_STR( NEW_LABEL );
		CIBLE	: STRING( 1 .. LST_V'LENGTH + FST_V'LENGTH );
		LC	: NATURAL;
	        begin
		if  EST_MAX  then
		  CIBLE( 1 .. LST_V'LENGTH ) := LST_V;  LC := LST_V'LENGTH;
		else
		  CIBLE( 1 .. FST_V'LENGTH ) := FST_V;  LC := FST_V'LENGTH;
		end if;
		if  PREMIER  then
		  PUT_LINE( tab & "SD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		  return;
		end if;
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "LD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		if  EST_MAX  then
		  PUT_LINE( tab & "CGT" );
		else
		  PUT_LINE( tab & "CLT" );
		end if;
		PUT_LINE( tab & "BF" & tab & V );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		PUT_LINE( V & ':' );
		PUT_LINE( tab & "DROP" );
	        end	MIN_MAX;
		-------

	      begin
	        if  S.TY = DN_STRING_LITERAL  then							--| sous-agregat chaine : positionnel
		declare										--| de longueur le nombre de caracteres
		  CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, S ) );		--| ("" compte pour un)
		  I	: INTEGER		:= CHN'FIRST + 1;
		begin
		  while  I <= CHN'LAST - 1  loop
		    NB_POS := NB_POS + 1;
		    if  CHN( I ) = '"'  then
		      I := I + 1;
		    end if;
		    I := I + 1;
		  end loop;
		end;
		INDICE_FIRST( IDX_NODE );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		if  NB_POS = 0  then									--| lot 83 : "" : intervalle nul,
		  PUT_LINE( tab & "LI" & tab & "1" );							--| LAST = FIRST - 1 (c43214a ;
		  PUT_LINE( tab & "SUB" );								--| IMAGE de -1 levait)
		else
		  PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		  PUT_LINE( tab & "ADD" );
		end if;
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
		return;
	        elsif  S.TY /= DN_AGGREGATE  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND sous-agregat multi-dimensions non agregat", S );
	        end if;
	        SEQ := LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_OTHERS  then
		      OTH := TRUE;
		    else
		      NB_NOM := NB_NOM + 1;
		    end if;
		  end loop;
		else
		  NB_POS := NB_POS + 1;
		end if;
	        end loop;

	        if  CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY
		and then  ( OTH  or else  NB_POS > 0 )
	        then											--| contrainte applicable
		PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
		REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
		PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_" & IMAGE( K ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
		REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
		PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._LST_" & IMAGE( K ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );

	        elsif  OTH  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions : others hors contexte contraint", S );

	        elsif  NB_POS > 0  then								--| positionnel (LRM 4.3.2)
		INDICE_FIRST( IDX_NODE );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
		if  CODI.CHECKS_ENABLED  then							--| lot 36 : S'FIRST + N - 1 <= S'LAST
		  declare
		    IDX_TYPE	: TREE		:= IDX_NODE;
		    IDX_RANGE	: TREE;
		  begin
		    if  IDX_TYPE.TY = DN_INDEX  then
		      IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
		    end if;
		    IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
		    PUT_LINE( tab & "LD  " & LVL & ", " & LST_V );
		    if  IDX_RANGE.TY = DN_RANGE
		      and then  ( D( AS_EXP2, IDX_RANGE ).TY = DN_ENUMERATION_ID
				or else  D( AS_EXP2, IDX_RANGE ).TY = DN_CHARACTER_ID )
		    then
		      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, D( AS_EXP2, IDX_RANGE ) ) ) );
		    else
		      CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => TRUE );
		    end if;
		    PUT_LINE( tab & "CGT" );
		    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		  end;
		end if;

	        elsif  R /= TREE_VOID  then							--| intervalle calcule par le frontal
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
		if  NB_NOM = 1  then
		  CHOIX_EVALUE( K ) := UN_CHOIX_INTERVALLE( S, R );
		end if;

	        else										--| choix nommes : min .. max
		SEQ := LIST( D( SM_NORMALIZED_COMP_S, S ) );
		while  not IS_EMPTY( SEQ )  loop
		  POP( SEQ, ASSOC );
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_RANGE  then
		      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => FALSE );
		      MIN_MAX( EST_MAX => FALSE );
		      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => TRUE );
		      MIN_MAX( EST_MAX => TRUE );
		      if  NB_NOM = 1  then							--| lot 36 : le remplissage relira
		        CHOIX_EVALUE( K ) := CH;							--| les bornes, sans reevaluer
		      end if;
		    else
		      CODE_EXP( D( AS_EXP, CH ) );
		      PUT_LINE( tab & "DUP" );
		      MIN_MAX( EST_MAX => FALSE );
		      MIN_MAX( EST_MAX => TRUE );
		    end if;
		    PREMIER := FALSE;
		  end loop;
		end loop;
	        end if;
	      end	BORNES_DIM;
		----------

			---------------
	      function	PREMIER_SOUS_AGREGAT	( S :TREE )	return TREE
	      is		---------------
	        SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        ASSOC	: TREE;
	      begin
	        if  IS_EMPTY( SEQ )  then
		return  TREE_VOID;
	        end if;
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		return  D( AS_EXP, ASSOC );
	        end if;
	        return  ASSOC;
	      end	PREMIER_SOUS_AGREGAT;
		--------------------

	    begin
	      if  DYN  then
	        TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau multi-dimensions de records dynamiques", AGG );
	      end if;
	      PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	      PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
	      PUT_LINE( "namespace " & INFO );
	      PUT_LINE( "  VAR SIZ__,      D" );
	      PUT_LINE( "  VAR _COMP_SIZ, D" );
	      PUT_LINE( "  VAR _FST_" & IMAGE( N ) & ", D" );
	      PUT_LINE( "  VAR _LST_" & IMAGE( N ) & ", D" );
	      for  K  in reverse  1 .. N - 1  loop
	        PUT_LINE( "  VAR _SIZ_" & IMAGE( K ) & ", D" );
	        PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
	        PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
	      end loop;
	      PUT_LINE( "end namespace" );

	      CHOIX_EVALUE := ( others => TREE_VOID );
	      for  K  in  1 .. N  loop								--| bornes, dimension par dimension
	        POP( IDX_S, IDX );
	        if  SUB = TREE_VOID  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions vide", AGG );
	        end if;
	        BORNES_DIM( K, SUB, IDX );
	        if  K < N  then
		SUB := PREMIER_SOUS_AGREGAT( SUB );
	        end if;
	      end loop;

	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );					--| tailles : COMP_SIZ, tranches, total
	      PUT_LINE( tab & "SD  " & LVL & ", " & INFO & "._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	      for  K  in reverse  1 .. N  loop
	        if  K < N  then
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & INFO & "._SIZ_" & IMAGE( K ) );
	        end if;
	        BORNE_DE( "_LST", K );
	        BORNE_DE( "_FST", K );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        PUT_LINE( tab & "MUL" );
	      end loop;
	      PUT_LINE( tab & "DUP" );
	      CODI.CONTROLE_TAILLE;										--| lot Booch A22
	      PUT_LINE( tab & "SD  " & LVL & ", " & INFO & ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );				--| donnees : octets
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	      PUT_LINE( tab & "LVA " & LVL & ", " & INFO & ".SIZ__" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	      declare										--| remplissage : bornes du bloc info
	        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	      begin
	        C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
	        C.INFO_LEN := INFO'LENGTH;
	        C.INFO_CTX := CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY;
	        for  K  in  C.CHOIX'RANGE  loop							--| composant par composant : R.C := V,
		C.CHOIX( K ) := CHOIX_EVALUE( K );							--| C de type tableau nomme, appelle un
	        end loop;										--| symbole <type>.size absent (defaut connu)
	        PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	        CODE_AGGREGATE_CTX( AGG, AGG_TYPE, TREE_VOID, C );
	      end;
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	    end	OPERANDE_MULTIDIM;
		-----------------

		-----------------
	    function	CHOIX_DE_L_INTERVALLE	return TREE
	    is		-----------------
	    -- Lot 94 (LRM 4.3.2, c32001e) : une dimension, choix intervalle unique dont
	    -- l'intervalle EST celui de l'agregat (RNG) -- deja evalue pour le bloc info ;
	    -- le remplissage le relit (contexte CHOIX) au lieu de le reevaluer.
	      SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH	: TREE;
	    begin
	      if  RNG = TREE_VOID  or else  NB_CHOIX /= 1  or else  NB_POSITIONNELS /= 0  or else  BORNES_DU_CONTEXTE  then
	        return  TREE_VOID;
	      end if;
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY = DN_CHOICE_RANGE  and then  D( AS_DISCRETE_RANGE, CH ) = RNG  then
		    return  CH;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  TREE_VOID;
	    end	CHOIX_DE_L_INTERVALLE;
		---------------------

	  begin
	    CONTROLER_CHOIX_DISCRETS( AGG );							--| lot 87 : choix MARQUE range L .. R
	    if  DYN  and then  CTX_TYPE.TY /= DN_CONSTRAINED_ARRAY  then				--| lot 28 : pas lu dans l'info du contexte
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau de records dynamiques, contexte non contraint", CONTEXT_TYPE );
	    end if;
	    if  AGG_TYPE = TREE_VOID  or else  AGG_TYPE.TY = DN_VOID  then
	      -- Dans une concaténation de STRING, le type contextuel est le
	      -- type résultat de l'opérateur "&".
	      AGG_TYPE := CONTEXT_TYPE;
	    end if;

	    RNG := AGGREGATE_RANGE;

	    if  NB_DIMENSIONS > 1  then								--| lot 35 (dette D6)
	      OPERANDE_MULTIDIM;
	      return;
	    end if;

	    -- Contrainte d'indice APPLICABLE (LRM 4.3.2 : resultat de fonction a
	    -- sous-type de retour contraint...) : others et positionnel prennent
	    -- les bornes du sous-type contraint.
	    BORNES_DU_CONTEXTE := CONTRAINTE_APPLICABLE
				and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY
				and then  ( AVEC_OTHERS  or else  NB_POSITIONNELS > 0  or else  RNG = TREE_VOID );

	    if  not BORNES_DU_CONTEXTE  and then  AVEC_OTHERS  then
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat nomme sans choix intervalle (ou others hors contexte contraint)", AGG );	--| bornes = min..max des choix (LRM 4.3.2) : a faire
	    end if;

	    PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	    PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	    PUT_LINE( "namespace " & ANON & "_info" );
	    PUT_LINE( "  VAR SIZ__,      D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    PUT_LINE( "  VAR _FST_1,    D" );
	    PUT_LINE( "  VAR _LST_1,    D" );
	    PUT_LINE( "end namespace" );

	    if  BORNES_DU_CONTEXTE  and then  NB_POSITIONNELS = 0  then

	      CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	      CODE_CONTEXT_BOUND( IS_LAST => TRUE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

	    elsif  ( RNG = TREE_VOID  or else  NB_CHOIX > 1 )  and then  NB_POSITIONNELS = 0  then
	      -- AGREGAT NOMME a choix INDIVIDUELS (3 => A, 4 => B) : LRM 4.3.2,
	      -- bornes = plus petit et plus grand choix ; COUNT = LST - FST + 1.
	      -- Lot 50 : aussi a choix INTERVALLES multiples (1 .. 2 | 4 .. 10 => A,
	      -- 3 => B ; statiques, LRM 4.3.2(3)) -- le premier intervalle seul
	      -- donnait les bornes (c37208a).
	      declare
	        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	        PREMIER	: BOOLEAN		:= TRUE;
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY = DN_CHOICE_RANGE  then						--| lot 50 : intervalle -- sa borne
		    CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => TRUE );	--| haute pour le maximum, puis sa
		    if  PREMIER  then							--| borne basse comme une valeur
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		    else
		      declare
		        PAS_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
		      begin
		        PUT_LINE( tab & "DUP" );
		        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
		        PUT_LINE( tab & "CGT" );
		        PUT_LINE( tab & "BF" & tab & PAS_MAX );
		        PUT_LINE( tab & "DUP" );
		        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		        PUT_LINE( PAS_MAX & ':' );
		        PUT_LINE( tab & "DROP" );
		      end;
		    end if;
		    CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => FALSE );
		  else
		    CODE_EXP( D( AS_EXP, CH ) );
		  end if;
		  if  PREMIER  and then  CH.TY = DN_CHOICE_RANGE  then
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		    PREMIER := FALSE;
		  elsif  PREMIER  then
		    PUT_LINE( tab & "DUP" );
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		    PREMIER := FALSE;
		  else
		    declare
		      PAS_MIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
		      PAS_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
		    begin
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );
		      PUT_LINE( tab & "CLT" );
		      PUT_LINE( tab & "BF" & tab & PAS_MIN );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		      PUT_LINE( PAS_MIN & ':' );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
		      PUT_LINE( tab & "CGT" );
		      PUT_LINE( tab & "BF" & tab & PAS_MAX );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		      PUT_LINE( PAS_MAX & ':' );
		      PUT_LINE( tab & "DROP" );
		    end;
		  end if;
		end loop;
	        end loop;
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	      end;

	    elsif  RNG /= TREE_VOID  then

	      -- FST_1
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );

	      -- LST_1, en gardant une copie pour COUNT
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );

	      -- COUNT = LST - FST + 1
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );			--| lot 94 : FST evalue une fois
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

	    else
	      -- AGREGAT POSITIONNEL : LRM 4.3.2(7), FST = borne de la contrainte
	      -- applicable s'il y en a une, sinon S'FIRST du sous-type d'indice
	      -- (operande de "&", de "=", de "<"...) ; LST = FST + N - 1, COUNT = N.
	      if  BORNES_DU_CONTEXTE  then
	        CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      else
	        CODE_INDEX_SUBTYPE_FIRST;
	      end if;
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS - 1 ) );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      if  not BORNES_DU_CONTEXTE  and then  CODI.CHECKS_ENABLED  then			--| lot 92 (LRM 4.3.2, c43215a/b) :
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );			--| S'FIRST + N - 1 <= S'LAST
	        CODE_INDEX_SUBTYPE_LAST;
	        PUT_LINE( tab & "CGT" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS ) );
	    end if;

	    if  DYN  then
				--| lot 28 : composants records dynamiques -- pas lu dans
				--| l'info du contexte (gabarit elabore avec le type)
	      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
	      PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._COMP_SIZ" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "DUP" );								-- SIZ = COUNT * COMP_SIZ
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "MUL" );
	      CODI.CONTROLE_TAILLE;										--| lot Booch A22
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );			-- donnees : COUNT * COMP_SIZ / 8
	      PUT_LINE( tab & "MUL" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );
	    else
	    -- COMP_SIZ en bits
	    PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );

	    -- SIZ = COUNT * COMP_BITS
	    PUT_LINE( tab & "DUP" );
	    if COMP_BITS /= 1 then
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
	    CODI.CONTROLE_TAILLE;										--| lot Booch A22
	    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );

	    -- Allocation données : COUNT * COMP_BYTES
	    if COMP_BYTES /= 1 then
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
	    end if;
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );

	    -- use_info du doublet temporaire
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	    -- Remplissage des données de l'agrégat.
	    -- CODE_AGGREGATE attend l'adresse des données au sommet de pile.
	    if  DYN  then
	      PUT_LINE( "VAR" & tab & ANON & "_pas, " & CODI.T_ADR );					--| lot 28
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_pas" );
	      CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGG, CTX_TYPE, ANON & "_disp",
				      ANON & "_info._FST_1", ANON & "_info._LST_1", ANON & "_pas" );
	    elsif  CHOIX_DE_L_INTERVALLE /= TREE_VOID  then					--| lot 94 : bornes relues dans le
	      declare										--| bloc info (une seule evaluation)
	        INFO	:constant STRING		:= ANON & "_info";
	        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	      begin
	        C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
	        C.INFO_LEN := INFO'LENGTH;
	        C.CHOIX( 1 ) := CHOIX_DE_L_INTERVALLE;
	        PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	        CODE_AGGREGATE_CTX( AGG, AGG_TYPE, TREE_VOID, C );
	      end;
	    else
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	    CODE_AGGREGATE( AGG, AGG_TYPE );
	    end if;

	    -- Résultat attendu par la concat : adresse du doublet.
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	  end	CODE_ARRAY_AGGREGATE_OPERAND;
		----------------------------
