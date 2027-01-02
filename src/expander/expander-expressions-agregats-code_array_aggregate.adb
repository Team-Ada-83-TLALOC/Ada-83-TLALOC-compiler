------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS.AGREGATS )

  procedure		CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
					  CONTEXTE :CONTEXTE_AGREGAT )
  is			--------------------

    MAX_DIMS	: constant NATURAL  := 8;

    type DIM_INFO is record
      FST_EXP	: TREE;
      LST_EXP	: TREE;
    end record;

    DIM_TBL	: array( 1 .. MAX_DIMS ) of DIM_INFO;
    NB_DIMS	: NATURAL := 0;
    IDX_BASE	: array( 1 .. MAX_DIMS ) of TREE;
    INDICES_DU_TYPE	: BOOLEAN	:= FALSE;									--| lot 93 : IDX_BASE = contrainte du type							--| lot 36 : sous-types d'indice du
    NB_MULTI	: NATURAL := 0;									--| type tableau (premier niveau)

    COMP_TYPE	: TREE		:= TREE_VOID;
    COMP_BITS	: INTEGER := 0;
    COMP_BYTES	: INTEGER := 0;

    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  	: constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
    DESC_LOC	: constant STRING	:= CONTEXTE.DESC_VAR( 1 .. CONTEXTE.DESC_LEN );				--| contexte : descripteur de la destination
    APPARTENANCE : constant BOOLEAN	:= CONTEXTE.APPARTENANCE  and then  CONTEXTE.DESC_LEN > 0;			--| lot 55 : sans glissement (LRM 4.3.1)
    INFO_LOC	: constant STRING	:= CONTEXTE.INFO_VAR( 1 .. CONTEXTE.INFO_LEN );				--| lot 35 : bloc info, toutes dimensions
    LONGUEURS_SURES : constant BOOLEAN	:= CONTEXTE.INFO_LEN > 0  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY;		--| lot 36 : _LEN_ fiables
    POSITIONNEL_SFIRST : constant BOOLEAN := CONTEXTE.INFO_LEN > 0  and then  not CONTEXTE.INFO_CTX;			--| lot 36 : positionnel a S'FIRST
    MAX_PRE	: constant NATURAL	:= 16;									--| lot 53 : choix non statiques des
    PRE_CH	: array( 1 .. MAX_PRE ) of TREE;								--| sous-agregats repetes, evalues une
    PRE_LBL	: array( 1 .. MAX_PRE ) of LABEL_TYPE;								--| fois (__PCH<n>_L / _H)
    NB_PRE	: NATURAL		:= 0;

			---------
    function		VAR_NAME  ( PREFIX :STRING; NUM :NATURAL ) return STRING
    is			---------
    begin
      return ANON & "." & PREFIX & "_" & IMAGE( NUM );
    end	VAR_NAME;
	---------

			--------
    function		FST_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_FST", NUM );
    end	FST_NAME;
	--------

			--------
    function		LST_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_LST", NUM );
    end	LST_NAME;
	--------

			--------
    function		LEN_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_LEN", NUM );
    end	LEN_NAME;
	--------

			--------
    function		STR_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_STR", NUM );
    end	STR_NAME;
	--------

			--------
    function		PTR_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_PTR", NUM );
    end	PTR_NAME;
	--------

			--------
    function		CNT_NAME  ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_CNT", NUM );
    end	CNT_NAME;
	--------

			---------
    function		EMIS_NAME ( NUM :NATURAL ) return STRING is
    begin
      return VAR_NAME( "_EMIS", NUM );
    end	EMIS_NAME;
	---------

			-------------------
    procedure		ADD_DIMENSION_RANGE		( RNG :TREE )
    is			-------------------
      FST : TREE;
      LST : TREE;
    begin
      if  RNG = TREE_VOID  then
        PUT_LINE( "; CODE_ARRAY_AGGREGATE : range de dimension absente" );
        raise PROGRAM_ERROR;
      end if;

      if  NB_DIMS = MAX_DIMS  then
        PUT_LINE( "; CODE_ARRAY_AGGREGATE : plus de 8 dimensions" );
        raise PROGRAM_ERROR;
      end if;

      NB_DIMS := NB_DIMS + 1;

      if  RNG.TY = DN_RANGE_ATTRIBUTE  or else  RNG.TY = DN_DISCRETE_SUBTYPE  then			--| X'RANGE (lot 80 : ou sous-type discret) :
										--| l'intervalle lui-meme ;
        DIM_TBL( NB_DIMS ).FST_EXP := RNG;							--| CODE_BOUND le lit par
        DIM_TBL( NB_DIMS ).LST_EXP := RNG;							--| CODE_DISCRETE_RANGE_BOUND
        return;
      end if;

      FST := D( AS_EXP1, RNG );
      LST := D( AS_EXP2, RNG );

      DIM_TBL( NB_DIMS ).FST_EXP := FST;
      DIM_TBL( NB_DIMS ).LST_EXP := LST;
    end	ADD_DIMENSION_RANGE;
	---------------------

			-------------------
    procedure		ADD_INDEX_DIMENSION		( INDEX_NODE :TREE )
    is			-------------------
      RNG : TREE;
      IDX_TYPE	: TREE;
    begin
      -- In a constrained array, SM_INDEX_SUBTYPE_S generally contains
      -- constrained subtypes that directly carry SM_RANGE.
      --
      -- In an unconstrained array, SM_INDEX_S may contain DN_INDEX nodes;
      -- their SM_TYPE_SPEC carries the range.  This is the shape seen in
      -- aggregates such as 1 .. LENGTH(...).
      if  INDEX_NODE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, INDEX_NODE );
        RNG      := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );						--| lot 81 : aussi indice d'un type
												--| d'abord incomplet
      else
        RNG      := D( SM_RANGE, CODI.VUE_COMPLETE( INDEX_NODE ) );
      end if;

      ADD_DIMENSION_RANGE( RNG );
    end	ADD_INDEX_DIMENSION;
	-------------------

			--------------------
    function		FIRST_RANGE_FROM_AGG	( AGG :TREE ) return TREE
    is			--------------------
      RNG : TREE		:= D( SM_DISCRETE_RANGE, AGG );
      SEQ : SEQ_TYPE;
      ASSOC	: TREE;
      CHOICES	: SEQ_TYPE;
      CH  : TREE;
    begin
      if  RNG /= TREE_VOID  then
        return RNG;
      end if;

      SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      while not  IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );

        if  ASSOC.TY = DN_NAMED  then
	CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
	while not  IS_EMPTY( CHOICES )  loop
	  POP( CHOICES, CH );
	  if  CH.TY = DN_CHOICE_RANGE  then
	    return D( AS_DISCRETE_RANGE, CH );
	  end if;
	end loop;
        end if;
      end loop;

      return  TREE_VOID;

    end	FIRST_RANGE_FROM_AGG;
	--------------------

			----------------------
    function		FIRST_NESTED_AGGREGATE	( AGG :TREE ) return TREE
    is			----------------------
      SEQ : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      EXP : TREE;
    begin
      while not  IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );

        if  ASSOC.TY = DN_AGGREGATE  then
	return ASSOC;

        elsif  ASSOC.TY = DN_NAMED  then
	EXP := D( AS_EXP, ASSOC );
	if  EXP.TY = DN_AGGREGATE  then
	  return EXP;
	end if;
        end if;
      end loop;

      return  TREE_VOID;

    end	FIRST_NESTED_AGGREGATE;
	----------------------

			-----------------
    procedure		ADD_AGG_DIMENSION	( AGG :TREE; INDEX_NODE :TREE )
    is			-----------------
      RNG : TREE	:= TREE_VOID;
    begin
      if  AGG /= TREE_VOID  then
        RNG := FIRST_RANGE_FROM_AGG( AGG );
      end if;

      if  RNG /= TREE_VOID  then
        ADD_DIMENSION_RANGE( RNG );
      else
        -- Positional aggregate or constrained index fallback.
        ADD_INDEX_DIMENSION( INDEX_NODE );
      end if;

    end	ADD_AGG_DIMENSION;
	-----------------

			------------------
    procedure		COLLECT_DIMENSIONS  ( AGG :TREE; TS :TREE )
    is			------------------
      CUR_TYPE	: TREE	:= TS;
      CUR_AGG	: TREE	:= AGG;
      BASE_TYPE	: TREE;
      INDEX_S	: SEQ_TYPE;
      INDEX_NODE: TREE;
    begin
      while  CUR_TYPE.TY = DN_ARRAY
      or else CUR_TYPE.TY = DN_CONSTRAINED_ARRAY  loop

        if  CUR_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	INDEX_S := LIST( D( SM_INDEX_SUBTYPE_S, CUR_TYPE ) );
        else
	INDEX_S := LIST( D( SM_INDEX_S, CUR_TYPE ) );
        end if;

        while not  IS_EMPTY( INDEX_S )  loop
	POP( INDEX_S, INDEX_NODE );

	if  CUR_TYPE.TY = DN_ARRAY  then
	  ADD_AGG_DIMENSION( CUR_AGG, INDEX_NODE );
	  if  CUR_AGG /= TREE_VOID  then
	    CUR_AGG := FIRST_NESTED_AGGREGATE( CUR_AGG );
	  end if;
	else
	  ADD_INDEX_DIMENSION( INDEX_NODE );
	end if;
        end loop;

        BASE_TYPE := D( SM_BASE_TYPE, CUR_TYPE );
        COMP_TYPE := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE_TYPE ) );
        CUR_TYPE  := COMP_TYPE;
      end loop;

      if  NB_DIMS = 0  then
        PUT_LINE( "; CODE_ARRAY_AGGREGATE TYPE_SPEC NON GERE " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
        raise PROGRAM_ERROR;
      end if;

      if  COMP_TYPE = TREE_VOID  then
        BASE_TYPE := D( SM_BASE_TYPE, TYPE_SPEC );
        COMP_TYPE := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE_TYPE ) );
      end if;

    end	COLLECT_DIMENSIONS;
	------------------

			----------------
    procedure		CODE_BOUND	( EXP :TREE )
    is			----------------
      B	: TREE	:= EXP;
    begin
      -- Do not use SM_VALUE here.  DN_CONSTRAINED_ARRAY may still contain
      -- dynamic bounds, for instance LENGTH(ACTUAL_LIST).
      while  B.TY = DN_CONVERSION  loop
        B := D( AS_EXP, B );
      end loop;

      CODE_EXP( B );

    end	CODE_BOUND;
	----------

			---------
    function		PRE_INDEX	( CH :TREE )	return NATURAL
    is			---------
    begin
      for  K  in  1 .. NB_PRE  loop
        if  PRE_CH( K ) = CH  then
	return  K;
        end if;
      end loop;
      return  0;
    end	PRE_INDEX;
	---------

			---------
    function		PRE_NOM	( K :NATURAL;  IS_LAST :BOOLEAN )	return STRING
    is			---------
    begin
      if  IS_LAST  then
        return  "__PCH" & LABEL_STR( PRE_LBL( K ) ) & "_H";
      end if;
      return  "__PCH" & LABEL_STR( PRE_LBL( K ) ) & "_L";
    end	PRE_NOM;
	-------

			---------
    procedure		PRE_BORNE	( K :NATURAL;  IS_LAST :BOOLEAN )
    is			---------
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & PRE_NOM( K, IS_LAST ) );
    end	PRE_BORNE;
	---------

			-----------
    procedure		PRE_EVALUER	( AGG :TREE;  DEPTH :NATURAL )
    is			-----------
      -- Lot 53 (LRM 4.3.2) : les choix d'un agregat et de ses sous-agregats sont evalues
      -- une seule fois (premiere etape), puis les expressions (seconde etape).  Un
      -- sous-agregat REPETE (choix intervalle ou others d'une dimension englobante) ne
      -- reevalue donc pas ses choix a chaque composant (c43207c, cas C2).  AGG est un
      -- sous-agregat de la dimension DEPTH ; ses choix non statiques, et ceux de ses
      -- propres sous-agregats, sont ranges dans __PCH<n>_L / _H, relus par
      -- EMIT_COUNT_FOR_CHOICE, BORNE_CHOIX et EVALUER_CHOIX.  Un choix deja range
      -- (repetition imbriquee) ou deja evalue pour les bornes d'un operande (CHOIX_EVALUE)
      -- ne l'est pas deux fois.  Table pleine : evaluation a chaque composant, comme avant.
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      CH	: TREE;
      SUB	: TREE;
      RNG	: TREE;

		----------
      function	SANS_EFFET	( E :TREE )	return BOOLEAN
      is		----------
      begin
        case  E.TY  is
        when DN_NUMERIC_LITERAL | DN_USED_CHAR =>
	return  TRUE;
        when DN_PARENTHESIZED =>
	return  SANS_EFFET( D( AS_EXP, E ) );
        when DN_USED_OBJECT_ID =>
	return  D( SM_DEFN, E ).TY = DN_ENUMERATION_ID
	  or else  D( SM_DEFN, E ).TY = DN_CHARACTER_ID
	  or else  D( SM_DEFN, E ).TY = DN_NUMBER_ID;
        when others =>
	return  FALSE;
        end case;
      end	SANS_EFFET;
	----------

		--------
      procedure	NOUVEAU
      is		--------
      begin
        NB_PRE := NB_PRE + 1;
        PRE_CH( NB_PRE ) := CH;
        PRE_LBL( NB_PRE ) := NEW_LABEL;
        PUT_LINE( "VAR " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) & ", D" );
        PUT_LINE( "VAR " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) & ", D" );
      end	NOUVEAU;
	-------

    begin
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        SUB := ASSOC;
        if  ASSOC.TY = DN_NAMED  then
	SUB := D( AS_EXP, ASSOC );
	CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	while  not IS_EMPTY( CS )  loop
	  POP( CS, CH );
	  if  NB_PRE < MAX_PRE  and then  PRE_INDEX( CH ) = 0
	    and then  not ( INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CONTEXTE.CHOIX( DEPTH ) = CH )
	  then
	    if  CH.TY = DN_CHOICE_RANGE  then
	      RNG := D( AS_DISCRETE_RANGE, CH );
	      if  RNG.TY = DN_RANGE
	        and then  not ( SANS_EFFET( D( AS_EXP1, RNG ) )  and then  SANS_EFFET( D( AS_EXP2, RNG ) ) )
	      then
	        NOUVEAU;
	        CODE_BOUND( D( AS_EXP1, RNG ) );
	        PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) );
	        CODE_BOUND( D( AS_EXP2, RNG ) );
	        PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) );
	      end if;
	    elsif  CH.TY /= DN_CHOICE_OTHERS  and then  not SANS_EFFET( D( AS_EXP, CH ) )  then
	      NOUVEAU;
	      CODE_EXP( D( AS_EXP, CH ) );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) );
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) );
	    end if;
	  end if;
	end loop;
        end if;
        if  ( DEPTH < NB_MULTI  or else  ( DEPTH > NB_MULTI  and then  DEPTH < NB_DIMS ) )		--| lot 92 : aussi dans un composant
	and then  SUB.TY = DN_AGGREGATE								--| multidimensionnel (pas a travers
        then												--| la frontiere NB_MULTI)
	PRE_EVALUER( SUB, DEPTH + 1 );
        end if;
      end loop;
    end	PRE_EVALUER;
	-----------

			-------------------
    procedure		DECLARE_TEMPORARIES
    is			-------------------
    begin
      PUT_LINE( "namespace " & ANON );
      for  I  in  1 .. NB_DIMS  loop
        PUT_LINE( "  VAR _FST_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _LST_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _LEN_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _STR_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _PTR_"  & IMAGE( I ) & ", " & CODI.T_ADR );
        PUT_LINE( "  VAR _CNT_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _EMIS_" & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _LO_"   & IMAGE( I ) & ", D" );					--| lot 36 : borne basse du sous-agregat
        PUT_LINE( "  VAR _AF_"   & IMAGE( I ) & ", D" );					--| courant, du premier, et drapeau
        PUT_LINE( "  VAR _VU_"   & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _HI_"   & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _BAS_"  & IMAGE( I ) & ", " & CODI.T_ADR );				--| point 2 : debut du sous-tableau et
        PUT_LINE( "  VAR _IX_"   & IMAGE( I ) & ", D" );					--| indice courant (choix nommes + others)
      end loop;
      PUT_LINE( "end namespace" );

    end	DECLARE_TEMPORARIES;
	-------------------

			---------------
    procedure		LONGUEUR_BORNEE	( I :POSITIVE )
    is			---------------
	--| Lot 8 (P32) : bornes de tout le sous-type d'indice (T range <>), INTEGER'FIRST .. INTEGER'LAST souvent :
	--| cette longueur, que rien ne lira, ne tient pas dans un mot.  Au-dela de 2**30 par les moities : INTEGER'LAST.
      GRANDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      FIN		:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( I ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SAR" );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( I ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SAR" );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( CODI.PUISSANCE_MOT - 1 ) );
      PUT_LINE( tab & "CGE" );
      PUT_LINE( tab & "BT" & tab & GRANDE );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( I ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( I ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "BRA" & tab & FIN );
      PUT_LINE( GRANDE & ':' );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( CODI.MOT_LAST ) );
      PUT_LINE( FIN & ':' );
    end	LONGUEUR_BORNEE;
	---------------

			--------------------
    procedure		COMPUTE_DYNAMIC_DIMS
    is			--------------------
    begin
      for  I  in  1 .. NB_DIMS  loop
        if  INFO_LOC'LENGTH > 0  and then  I <= NB_MULTI  then					--| lot 35 : bornes du bloc info (lot 93 :
												--| dimensions du TYPE seulement ; celles du
												--| composant tableau suivent, c36174a)
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( I ) );		--| anonyme (operande multidimensionnel)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( I ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  ( DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE  or else  DIM_TBL( I ).FST_EXP.TY = DN_DISCRETE_SUBTYPE )
	and then  not ( I <= NB_MULTI  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID )
        then
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).FST_EXP, IS_LAST => FALSE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).LST_EXP, IS_LAST => TRUE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  I <= NB_MULTI  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID  then	--| lot 55 : toutes les dimensions
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST( I, NB_MULTI ) ) );	--| bornes du DESCRIPTEUR
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );					--| de la destination
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST( I, NB_MULTI ) ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        else
        CODE_BOUND( DIM_TBL( I ).FST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );

        CODE_BOUND( DIM_TBL( I ).LST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        end if;

        if  IDL.PROFIL_32  and then  not LONGUEURS_SURES  then
	LONGUEUR_BORNEE( I );									--| lot 8
        else
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( I ) );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( I ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );
        end if;
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & LEN_NAME( I ) );
      end loop;

      if  COMP_TYPE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( COMP_TYPE )  then
			--| SECV1 etage A (7/08) : CD_IMPL_SIZE d un record ordinaire
			--| multi-mots est faux (64 pour 2 quadwords) -- taille SYMBOLIQUE
			--| _TYPE.size, modele EMIT_ONE_COMPONENT ; le site longueur
			--| (EMIT_ONE_COMP) porte la MEME garde, les deux restent d accord.
        PUT( tab & "LI" & tab );
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
        PUT_LINE( TYPE_INFO_STR( COMP_TYPE ) & ".size" );

      else
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );
      end if;

      PUT_LINE( tab & "SD  " & LVL_STR & ", " & STR_NAME( NB_DIMS ) );

      for  K  in reverse  1 .. NB_DIMS - 1  loop
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( K + 1 ) );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( K + 1 ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & STR_NAME( K ) );
      end loop;

      for  K  in  2 .. NB_DIMS  loop							--| lot 36 : aucun sous-agregat vu
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_VU", K ) );
      end loop;

    end	COMPUTE_DYNAMIC_DIMS;
	--------------------

			-------------
    procedure		EMIT_INC_EMIS	( DEPTH :NATURAL )
    is			-------------
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );
    end	EMIT_INC_EMIS;
	-------------

			----------------
    procedure		EMIT_ADVANCE_PTR	( DEPTH :NATURAL )
    is			----------------
    begin
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( DEPTH ) );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
    end	EMIT_ADVANCE_PTR;
	----------------

			----------
    function		CHAINE_NUE	( E :TREE )	return TREE
    is			----------
      -- Lot 93 : ("ABC") -> "ABC" ; toute autre expression inchangee.
    begin
      if  E.TY = DN_PARENTHESIZED  and then  D( AS_EXP, E ).TY = DN_STRING_LITERAL  then
        return  D( AS_EXP, E );
      end if;
      return  E;
    end	CHAINE_NUE;
	----------

			-----------------
    procedure		EMIT_AGG_AT_DEPTH	( AGG :TREE; DEPTH :NATURAL );
			-----------------

			----------------
    procedure		EMIT_ONE_COMP_NU	( COMP :TREE; DEPTH :NATURAL;  PARENTH :BOOLEAN := FALSE )	--| lot 92 : PARENTH,
    is			-------------

		----------------------
      procedure	CONTROLE_SOUS_AGREGAT	( C_TYPE :TREE;  AGG :TREE;  PARENTH :BOOLEAN := FALSE;
					  VARS_DIM :NATURAL := 0 )
      is		----------------------
	--| Lot 52 (LRM 4.3, 4.3.2) : agregat composant d'un tableau de tableaux dont le
	--| sous-type composant est CONTRAINT (une dimension) : pas de glissement pour une
	--| expression de composant -- ses bornes (choix nommes sans others : min .. max ;
	--| positionnel : nombre de composants) doivent etre celles du sous-type, sinon
	--| CONSTRAINT_ERROR (c43213a).  Choix statiques seulement.
	--| Lot 92 (c43004b/c) : bornes du sous-type DYNAMIQUES -- controle a l'execution,
	--| lues dans _FST/_LST_<VARS_DIM> (agregat aplati) ou reevaluees ; agregat
	--| positionnel PARENTHESE (PARENTH, hors contexte 4.3.2 c) : borne basse = 'FIRST du
	--| sous-type d'indice, la contrainte n'est pas applicable.
	CT	: TREE		:= FULL_TYPE_VIEW( C_TYPE );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	ASSOC	: TREE;
	CS	: SEQ_TYPE;
	CH	: TREE;
	FST, LST	: INTEGER		:= 0;
	MIN, MAX	: INTEGER		:= 0;
	CLO, CHI	: INTEGER;
	OK	: BOOLEAN;
	STATIQUE	: BOOLEAN		:= TRUE;
	NB_POS	: NATURAL		:= 0;
	NB_NOM	: NATURAL		:= 0;
	BAS	: INTEGER		:= 0;

	procedure	VALEUR	( E :TREE;  V :out INTEGER;  LU :out BOOLEAN )
	is
	  SV	: TREE;
	begin
	  V := 0;  LU := FALSE;
	  if  E = TREE_VOID  or else  E = TREE_NIL  or else  E.TY = DN_USED_NAME_ID  or else  E.TY = DN_USED_OP  then
	    return;
	  end if;
	  SV := D( SM_VALUE, E );
	  if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	    V := DI( SM_VALUE, E );  LU := TRUE;
	  end if;
	end	VALEUR;

	procedure	BORNE_DYN	( IS_LAST :BOOLEAN;  ATTENDU :INTEGER )
	is									--| lot 92 : borne du sous-type /= ATTENDU
	begin									--| -> CONSTRAINT_ERROR
	  if  VARS_DIM > 0  then
	    if  IS_LAST  then
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
	    else
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );
	    end if;
	  else
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => IS_LAST );
	  end if;
	  PUT_LINE( tab & "LI" & tab & IMAGE( ATTENDU ) );
	  PUT_LINE( tab & "CNE" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end	BORNE_DYN;
      begin
	if  CT.TY /= DN_CONSTRAINED_ARRAY  or else  not CODI.CHECKS_ENABLED  then
	  return;
	end if;
	IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, CT ) );
	if  IS_EMPTY( IDX_S )  then
	  return;
	end if;
	POP( IDX_S, IDX );
	if  not IS_EMPTY( IDX_S )  then
	  return;										-- une dimension seulement
	end if;
	RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	if  RNG = TREE_VOID  or else  RNG = TREE_NIL  or else  RNG.TY /= DN_RANGE  then
	  return;
	end if;
	VALEUR( D( AS_EXP1, RNG ), FST, OK );
	if  OK  then
	  VALEUR( D( AS_EXP2, RNG ), LST, OK );
	end if;
	if  not OK  then
	  STATIQUE := FALSE;
	elsif  LST < FST  then
	  return;
	end if;
	while  not IS_EMPTY( SEQ )  loop
	  POP( SEQ, ASSOC );
	  if  ASSOC.TY = DN_NAMED  then
	    CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	    while  not IS_EMPTY( CS )  loop
	      POP( CS, CH );
	      if  CH.TY = DN_CHOICE_OTHERS  then
	        return;									-- bornes du sous-type
	      end if;
	      BORNES_CHOIX( CH, CLO, CHI, OK );
	      if  not OK  or else  CHI < CLO  then
	        return;
	      end if;
	      if  NB_NOM = 0  or else  CLO < MIN  then  MIN := CLO;  end if;
	      if  NB_NOM = 0  or else  CHI > MAX  then  MAX := CHI;  end if;
	      NB_NOM := NB_NOM + 1;
	    end loop;
	  else
	    NB_POS := NB_POS + 1;
	  end if;
	end loop;
	if  PARENTH  and then  NB_POS > 0  and then  NB_NOM = 0  then				--| lot 92 : bornes S'FIRST ..
	  declare										--| S'FIRST + n - 1, S sous-type
	    BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) ) ) );	--| d'indice de la base
	    B	: TREE;
	    BR	: TREE;
	  begin
	    if  IS_EMPTY( BI )  then  return;  end if;
	    POP( BI, B );
	    BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	    if  BR = TREE_VOID  or else  BR = TREE_NIL  or else  BR.TY /= DN_RANGE  then  return;  end if;
	    VALEUR( D( AS_EXP1, BR ), BAS, OK );
	    if  not OK  then								--| S'FIRST dynamique (c43004b, 10) :
	      for  IS_LAST in BOOLEAN  loop						--| FST = S'FIRST, LST = S'FIRST + n - 1
	        if  STATIQUE  then
		if  IS_LAST  then  PUT_LINE( tab & "LI" & tab & IMAGE( LST ) );
		else  PUT_LINE( tab & "LI" & tab & IMAGE( FST ) );  end if;
	        elsif  VARS_DIM > 0  then
		if  IS_LAST  then  PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
		else  PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );  end if;
	        else
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => IS_LAST );
	        end if;
	        CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	        if  IS_LAST  then
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
	        end if;
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	      return;
	    end if;
	  end;
	  MIN := BAS;
	  MAX := BAS + NB_POS - 1;
	  NB_NOM := NB_POS;
	  NB_POS := 0;
	end if;
	if  STATIQUE  then
	  if  ( NB_NOM > 0  and then  NB_POS = 0  and then  ( MIN /= FST  or else  MAX /= LST ) )
	    or else  ( NB_POS > 0  and then  NB_NOM = 0  and then  NB_POS /= LST - FST + 1 )
	  then
	    PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );				-- bornes /= celles du sous-type
	  end if;
	elsif  NB_NOM > 0  and then  NB_POS = 0  then
	  BORNE_DYN( FALSE, MIN );
	  BORNE_DYN( TRUE, MAX );
	elsif  NB_POS > 0  and then  NB_NOM = 0  then						-- longueur : LST - FST + 1
	  if  VARS_DIM > 0  then
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );
	  else
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	  end if;
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS ) );
	  PUT_LINE( tab & "CNE" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
      end	CONTROLE_SOUS_AGREGAT;
	---------------------

    begin
      if  COMP.TY = DN_AGGREGATE  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );

        if  DEPTH < NB_DIMS  then
	if  DEPTH = NB_MULTI  then								--| lot 52 : dimension suivante = celle
	  CONTROLE_SOUS_AGREGAT( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ),	--| du composant (tableau de tableaux)
			   COMP, PARENTH => PARENTH, VARS_DIM => DEPTH + 1 );
	end if;
	if  DEPTH = NB_MULTI  and then  DEPTH + 1 < NB_DIMS  then					--| lot 92 (LRM 4.3.2, c43208b) : composant
	  PRE_EVALUER( COMP, DEPTH + 1 );							--| agregat multidimensionnel -- ses choix
	end if;											--| evalues une fois par composant
	EMIT_AGG_AT_DEPTH( COMP, DEPTH + 1 );
        else
	CONTROLE_SOUS_AGREGAT( COMP_TYPE, COMP, PARENTH => PARENTH );							--| lot 52
	CODE_AGGREGATE( COMP, COMP_TYPE );
        end if;

      elsif  COMP.TY in CLASS_EXP  then
        if  DEPTH < NB_DIMS  then
			--| AGGSTR_TEST (8/08, bootstrap _standrd / SHORT_INTEGER) :
			--| COLLECT_DIMENSIONS aplatit le tableau DE tableaux en
			--| descendant dans le type composant ; une composante
			--| NON-agregat couvrant les dimensions restantes (litteral de
			--| chaine "AND", objet, appel) tombait dans la voie SCALAIRE --
			--| SId rangeait l'@DOUBLET du litteral : BLTN_TEXT_ARRAY
			--| recevait des tranches de pointeurs (pas de 40 octets des
			--| blocs STR successifs), rognage '!' aveugle, symboles-poison
			--| dedupliques, deflist de "-" vide, HEAD leve.
			--| Copie en bloc : longueur = _STR_(DEPTH), taille du bloc des
			--| dimensions restantes deja posee par COMPUTE_DYNAMIC_DIMS
			--| (garde record symbolique comprise) ; source = @data par la
			--| regle unique n 112.
	if  COMP.TY = DN_PARENTHESIZED  and then  D( AS_EXP, COMP ).TY = DN_STRING_LITERAL		--| lot 93 (LRM 4.3.2) : ("WHO") --
	  and then  DEPTH = NB_MULTI  and then  DEPTH + 1 = NB_DIMS  and then  CODI.CHECKS_ENABLED	--| bornes S'FIRST .., celles du
	then											--| composant sinon (c42007f, 1A)
	  declare
	    BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE,
					FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) ) ) ) ) );
	    B, BR	: TREE;
	  begin
	    if  not IS_EMPTY( BI )  then
	      POP( BI, B );
	      BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	      if  BR /= TREE_VOID  and then  BR.TY = DN_RANGE  then
	        CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	        PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH + 1 ) );
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
	    end if;
	  end;
	end if;
	if  CHAINE_NUE( COMP ).TY = DN_STRING_LITERAL  and then  DEPTH + 1 = NB_DIMS	--| lot 36 : sous-agregat chaine de
	  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES				--| la longueur de la dimension
	then
	  declare
	    CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, CHAINE_NUE( COMP ) ) );
	    I	: INTEGER		:= CHN'FIRST + 1;
	    N	: NATURAL		:= 0;
	  begin
	    while  I <= CHN'LAST - 1  loop
	      N := N + 1;
	      if  CHN( I ) = '"'  then
	        I := I + 1;
	      end if;
	      I := I + 1;
	    end loop;
	    PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( DEPTH + 1 ) );
	    PUT_LINE( tab & "CNE" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end;
	end if;
	PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );					-- destination
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( DEPTH ) );					-- longueur : bloc des dims restantes
	CODE_COMPOSITE_DATA_ADDRESS( COMP );								-- @data source (regle n 112)
	PUT_LINE( tab & "BLKMOV" );
        else
	declare
	  CT	: TREE	:= FULL_TYPE_VIEW( COMP_TYPE );
	begin
	  if  CT.TY = DN_RECORD
		or else  CT.TY = DN_CONSTRAINED_RECORD
		or else  CT.TY = DN_CONSTRAINED_ARRAY
	  then
	  -- Composant COMPOSITE (ex. TREE, record represente 32 bits) :
	  -- CODE_EXP pousse une ADRESSE (convention composite) -- SId
	  -- stockerait l'adresse tronquee en dword, pas la valeur
	  -- (bug PAG(RP).DATA.all := (others => TREE_VIRGIN)).
	  -- Copie de COMP_BYTES octets, meme forme que la branche
	  -- DN_RECORD de EMIT_ONE_COMPONENT (agregat record).
	    PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );					-- destination
	    if  CT.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( CT )  then
	      PUT( tab & "LI" & tab );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CT ) );
	      PUT_LINE( TYPE_INFO_STR( CT ) & ".size" );							-- longueur symbolique (cf. 7.1)

	    else
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );						-- longueur
	    end if;
			--| SECV1 (7/08) : CODE_EXP d un objet composite pousse l @DOUBLET
			--| (LVA X_disp) -- BLKMOV copiait le POINTEUR data_ptr dans chaque
			--| element (residu uniforme = bas d adresse de X__dat ; c est la
			--| valeur [DN_ITERATION_ID,P6996,L102] des cellules "vierges" du
			--| bootstrappe).  Regle unique n 112 : source BLKMOV = @data,
			--| soit CODE_COMPOSITE_DATA_ADDRESS (CODE_EXP + La discrimine).
	    CODE_COMPOSITE_DATA_ADDRESS( COMP );							-- @data source
	    PUT_LINE( tab & "BLKMOV" );
	  else
	    EXPRESSIONS.CODE_EXP( COMP );
	    EXPRESSIONS.CODE_RANGE_CHECK( COMP_TYPE );							--| lot 89 (LRM 4.3.2) : composant dans
	    PUT_LINE( tab & "SI" & EXP_TYPE_CHAR( COMP ) & "  " & LVL_STR & ", " & PTR_NAME( DEPTH ) & ", 0" );	--| son sous-type (c52012a)
	  end if;
	end;
        end if;

      else
        TROU( "agregat tableau : composante non geree", COMP );						--| vague 5 : composante non emise, donnees fausses
      end if;

      EMIT_ADVANCE_PTR( DEPTH );
      EMIT_INC_EMIS( DEPTH );

    end	EMIT_ONE_COMP_NU;
	----------------

			-------------
    procedure		EMIT_ONE_COMP	( COMP :TREE; DEPTH :NATURAL )
    is			-------------
	--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b, c74302b) : le sous-agregat
	--| lui-meme, ecrit en place comme un sous-agregat nu ; par CODE_EXP, il n'avait ni type de
	--| contexte ni destination.  Les autres composants parentheses sont inchanges.
    begin
      EMIT_ONE_COMP_NU( CODI.AGREGAT_NU( COMP ), DEPTH,
		    PARENTH => COMP.TY = DN_PARENTHESIZED );						--| lot 92 : bornes propres (c43004b)
    end	EMIT_ONE_COMP;
	-------------

			-----------
    procedure		BORNE_INDICE	( K :NATURAL;  IS_LAST :BOOLEAN )
    is			-----------
      -- Lot 36 : empile S'FIRST ou S'LAST, S sous-type d'indice K du type de base.
      IDX_TYPE	: TREE		:= IDX_BASE( K );
      IDX_RANGE	: TREE;
      B		: TREE;
    begin
      if  INDICES_DU_TYPE  and then  INFO_LOC'LENGTH > 0  and then  CONTEXTE.INFO_PATRON  then		--| lot 93 : sous-type d'indice = contrainte
        if  IS_LAST  then										--| du type, deja elaboree dans le patron
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( K ) );		--| local (c32107a : pas de second appel
        else												--| de H)
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( K ) );
        end if;
        return;
      elsif  INDICES_DU_TYPE
        and then  D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ).TY = DN_TYPE_ID			--| type NOMME : son patron
        and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) = FULL_TYPE_VIEW( TYPE_SPEC )
      then
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) & ", " );
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ) );
        if  IS_LAST  then
	PUT_LINE( TYPE_INFO_STR( FULL_TYPE_VIEW( TYPE_SPEC ) ) & "._LST_" & IMAGE( K ) );
        else
	PUT_LINE( TYPE_INFO_STR( FULL_TYPE_VIEW( TYPE_SPEC ) ) & "._FST_" & IMAGE( K ) );
        end if;
        return;
      end if;
      if  IDX_TYPE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
      if  IDX_RANGE.TY = DN_RANGE  then
        if  IS_LAST  then  B := D( AS_EXP2, IDX_RANGE );  else  B := D( AS_EXP1, IDX_RANGE );  end if;
        if  B.TY = DN_ENUMERATION_ID  or else  B.TY = DN_CHARACTER_ID  then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, B ) ) );
        else
	CODE_EXP( B );
        end if;
      else
        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST );
      end if;
    end	BORNE_INDICE;
	------------

			--------------
    procedure		INDICE_STATIQUE	( K :NATURAL;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN )
    is			--------------
      -- Lot 93 : bornes statiques du sous-type d'indice K (OK sinon FALSE).
      IDX_TYPE	: TREE		:= IDX_BASE( K );
      IDX_RANGE	: TREE;
      V		: INTEGER;
      LU		: BOOLEAN	:= TRUE;

      procedure	UNE	( B :TREE )
      is
        SV	: TREE;
      begin
        V := 0;
        if  B.TY = DN_ENUMERATION_ID  or else  B.TY = DN_CHARACTER_ID  then
	V := DI( SM_POS, B );
        else
	SV := CODI.VALEUR_OU_VIDE( B );
	if  SV /= TREE_VOID  and then  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	  V := DI( SM_VALUE, B );
	else
	  LU := FALSE;
	end if;
        end if;
      end	UNE;
    begin
      BAS := 0;  HAUT := 0;  OK := FALSE;
      if  IDX_TYPE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
      if  IDX_RANGE = TREE_VOID  or else  IDX_RANGE.TY /= DN_RANGE  then
        return;
      end if;
      UNE( D( AS_EXP1, IDX_RANGE ) );  BAS := V;
      UNE( D( AS_EXP2, IDX_RANGE ) );  HAUT := V;
      OK := LU;
    end	INDICE_STATIQUE;
	--------------

			------------------
    function		CONTROLE_1D_STATIQUE	( CH :TREE;  DEPTH :NATURAL )	return BOOLEAN
    is			------------------
      -- Lot 93 (LRM 4.3.2, c36004a) : une dimension -- choix et sous-type d'indice
      -- statiques : decide ici (BRA ce_raise_ si hors du sous-type), rend TRUE ; sinon
      -- FALSE, et le controle se fait a l'execution comme en multidimensionnel.
      LO, HI, ILO, IHI	: INTEGER;
      OK1, OK2		: BOOLEAN;
      IDX		: TREE		:= IDX_BASE( DEPTH );
    begin
      if  IDX.TY = DN_INDEX  then
        IDX := D( SM_TYPE_SPEC, IDX );
      end if;
      IDX := CODI.VUE_COMPLETE( IDX );
      if  D( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, IDX ) ) ) = TREE_VOID			--| bornes rangees en D : un indice de
        or else  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, IDX ) ) ) > 32			--| plus de 32 bits n'est pas controle
      then												--| (c64103c, comme le lot 87)
        return  TRUE;
      end if;
      BORNES_CHOIX( CH, LO, HI, OK1 );
      INDICE_STATIQUE( DEPTH, ILO, IHI, OK2 );
      if  not ( OK1  and then  OK2 )  then
        return  FALSE;
      end if;
      if  LO <= HI  and then  ( LO < ILO  or else  HI > IHI )  then
        PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
      end if;
      return  TRUE;
    end	CONTROLE_1D_STATIQUE;
	------------------

			----------------
    procedure		EMIT_CHECK_INDICE	( DEPTH :NATURAL )
    is			----------------
      -- Lot 36 (LRM 4.3.2) : intervalle NON NUL _LO_ .. _HI_ d'un choix -> ses bornes
      -- appartiennent au sous-type d'indice, sinon CONSTRAINT_ERROR.
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );								-- intervalle nul
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      BORNE_INDICE( DEPTH, IS_LAST => FALSE );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
      BORNE_INDICE( DEPTH, IS_LAST => TRUE );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( FIN & ':' );
    end	EMIT_CHECK_INDICE;
	-----------------

			---------------------
    procedure		CONTROLE_DIMS_NULLES
    is			---------------------
      -- Lot 92 (LRM 4.3.2, c43206a C1) : agregat multidimensionnel dont la PREMIERE
      -- dimension peut etre nulle -- les sous-agregats ne sont alors jamais parcourus,
      -- et leurs choix jamais compares au sous-type d'indice (EMIT_CHECK_INDICE).  Les
      -- bornes _FST_K .. _LST_K (K >= 2) d'un intervalle NON NUL appartiennent au sous-type
      -- d'indice K, sinon CONSTRAINT_ERROR.  Premiere dimension statique non nulle : rien.
      V1, V2	: INTEGER;
      OK1, OK2	: BOOLEAN;

      procedure	VALEUR	( E :TREE;  V :out INTEGER;  LU :out BOOLEAN )
      is
        SV	: TREE;
      begin
        V := 0;  LU := FALSE;
        if  E = TREE_VOID  or else  E = TREE_NIL  or else  E.TY not in CLASS_EXP  then
	return;
        end if;
        SV := D( SM_VALUE, E );
        if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	V := DI( SM_VALUE, E );  LU := TRUE;
        end if;
      end	VALEUR;

    begin
      if  NB_MULTI < 2  or else  not CODI.CHECKS_ENABLED  then
        return;
      end if;
      VALEUR( DIM_TBL( 1 ).FST_EXP, V1, OK1 );
      VALEUR( DIM_TBL( 1 ).LST_EXP, V2, OK2 );
      if  OK1  and then  OK2  and then  V1 <= V2  then
        return;
      end if;
      for  K  in  2 .. NB_MULTI  loop
        declare
	FIN	: constant STRING	:= NEW_LABEL;
        begin
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT  " & FIN );							-- intervalle nul
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	BORNE_INDICE( K, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	BORNE_INDICE( K, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( FIN & ':' );
        end;
      end loop;
    end	CONTROLE_DIMS_NULLES;
	---------------------

			--------------
    procedure		EMIT_CHECK_LO	( DEPTH :NATURAL )
    is			--------------
      -- Lot 36 (LRM 4.3.2) : tous les sous-agregats d'une meme dimension ont les
      -- MEMES bornes.  _LO_ : borne basse du sous-agregat courant, deja evaluee
      -- (pas de seconde evaluation) ; le premier la pose dans _AF_, les suivants
      -- y sont compares (CONSTRAINT_ERROR, avant le glissement vers la cible).
      PREM	: constant STRING	:= NEW_LABEL;
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_VU", DEPTH ) );
      PUT_LINE( tab & "BF  " & PREM );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_AF", DEPTH ) );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "BRA " & FIN );
      PUT_LINE( PREM & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_AF", DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_VU", DEPTH ) );
      PUT_LINE( FIN & ':' );
    end	EMIT_CHECK_LO;
	-------------

			-----------
    procedure		BORNE_CHOIX	( CH :TREE;  IS_LAST :BOOLEAN )
    is			-----------
      -- Point 2 : empile la borne basse ou haute d'un choix nomme (valeur ou
      -- intervalle). Avec others, ces choix sont statiques (LRM 4.3.2(3)) :
      -- les evaluer plusieurs fois n'a pas d'effet observable.
      RNG	: TREE;
    begin
      if  PRE_INDEX( CH ) > 0  then								--| lot 53 : deja evalue
        PRE_BORNE( PRE_INDEX( CH ), IS_LAST );
      elsif  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  RNG.TY = DN_RANGE  then
	if  IS_LAST  then CODE_BOUND( D( AS_EXP2, RNG ) ); else CODE_BOUND( D( AS_EXP1, RNG ) ); end if;
        else
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST );
        end if;
      else
        CODE_EXP( D( AS_EXP, CH ) );
      end if;
    end	BORNE_CHOIX;
	-----------

			-----------
    procedure		PLACER_CHOIX	( CH :TREE;  DEPTH :NATURAL )
    is			-----------
      -- Point 2 (LRM 4.3.2) : un choix nomme d'un agregat avec others est place a
      -- son indice et non a la suite des precedents : _PTR_ := _BAS_ + (bas - _FST_)
      -- * _STR_. Intervalle non nul : ses bornes dans celles de l'agregat, sinon
      -- CONSTRAINT_ERROR (l'ecriture sortirait de l'objet).
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      BORNE_CHOIX( CH, IS_LAST => FALSE );
      BORNE_CHOIX( CH, IS_LAST => TRUE );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );								-- intervalle nul : rien a placer
      if  CODI.CHECKS_ENABLED  then
        BORNE_CHOIX( CH, IS_LAST => FALSE );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        BORNE_CHOIX( CH, IS_LAST => TRUE );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( DEPTH ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      BORNE_CHOIX( CH, IS_LAST => FALSE );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( DEPTH ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      PUT_LINE( FIN & ':' );
    end	PLACER_CHOIX;
	------------

			-----------------
    procedure		PLACER_OTHERS	( AGG, COMP :TREE;  DEPTH :NATURAL )
    is			-----------------
      -- Point 2 (LRM 4.3.2) : others couvre les indices qu'aucun choix nomme ne
      -- couvre ; son expression est evaluee une fois par composant couvert (LRM
      -- 4.3). Boucle sur _IX_ de _FST_ a _LST_ : un indice couvert par un choix
      -- est saute (pointeur avance sans ecriture).
      BOUCLE	: constant STRING	:= NEW_LABEL;
      FIN	: constant STRING	:= NEW_LABEL;
      SAUT	: constant STRING	:= NEW_LABEL;
      SUITE	: constant STRING	:= NEW_LABEL;
      SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      C	: TREE;
    begin
      if  COMP.TY = DN_AGGREGATE  and then  DEPTH < NB_MULTI  then					--| lot 53 : sous-agregat repete
        PRE_EVALUER( COMP, DEPTH + 1 );
      end if;
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( DEPTH ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );
      while  not IS_EMPTY( SEQ )  loop								-- indice couvert par un choix ?
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	while  not IS_EMPTY( CS )  loop
	  POP( CS, C );
	  if  C.TY /= DN_CHOICE_OTHERS  then
	    declare
	      HORS	: constant STRING	:= NEW_LABEL;
	    begin
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
	      BORNE_CHOIX( C, IS_LAST => FALSE );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT  " & HORS );
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
	      BORNE_CHOIX( C, IS_LAST => TRUE );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BF  " & SAUT );							-- dans l'intervalle du choix
	      PUT_LINE( HORS & ':' );
	    end;
	  end if;
	end loop;
        end if;
      end loop;
      EMIT_ONE_COMP( COMP, DEPTH );								-- ecrit, avance, compte
      PUT_LINE( tab & "BRA " & SUITE );
      PUT_LINE( SAUT & ':' );
      EMIT_ADVANCE_PTR( DEPTH );
      PUT_LINE( SUITE & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "BRA " & BOUCLE );
      PUT_LINE( FIN & ':' );
    end	PLACER_OTHERS;
	-------------

			---------------------
    procedure		EMIT_COUNT_FOR_CHOICE	( CH :TREE; DEPTH :NATURAL; CAPTURE :BOOLEAN := FALSE )
    is			---------------------
      RNG : TREE;
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CONTEXTE.CHOIX( DEPTH ) = CH  then	--| lot 36 : deja evalue pour les
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( DEPTH ) );	--| bornes de l'operande (LRM 4.3.2 :
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( DEPTH ) );	--| une seule evaluation)
        elsif  PRE_INDEX( CH ) > 0  then								--| lot 53 : choix d'un sous-agregat
	PRE_BORNE( PRE_INDEX( CH ), IS_LAST => TRUE );						--| repete, evalue avant la boucle
	PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
        elsif  RNG.TY = DN_RANGE  then
	CODE_BOUND( D( AS_EXP2, RNG ) );
	CODE_BOUND( D( AS_EXP1, RNG ) );
        else											--| X'RANGE, marque de sous-type
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        end if;
        if  CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI					--| lot 36 : bornes dans le sous-type
	and then  ( NB_MULTI > 1  or else  not CONTROLE_1D_STATIQUE( CH, DEPTH ) )		--| lot 93 : une dimension aussi
        then
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );		--| d'indice (evaluees une fois)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	EMIT_CHECK_INDICE( DEPTH );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
        elsif  CAPTURE  then								--| lot 36 : borne basse gardee
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
        end if;
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );

      elsif  CH.TY = DN_CHOICE_OTHERS  then
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( DEPTH ) );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );
        PUT_LINE( tab & "SUB" );

      else
        -- Single discrete choice.
        if  CAPTURE												--| lot 36 : valeur evaluee une fois :
	or else  ( CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI						--| borne du premier choix, et
		 and then  ( NB_MULTI > 1  or else  not CONTROLE_1D_STATIQUE( CH, DEPTH ) ) )		--| appartenance au sous-type d'indice
        then													--| (lot 93 : une dimension aussi)
	if  PRE_INDEX( CH ) > 0  then										--| lot 53 : deja evalue
	  PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
	else
	  CODE_EXP( D( AS_EXP, CH ) );
	end if;
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	if  CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI  then
	  EMIT_CHECK_INDICE( DEPTH );
	end if;
        end if;
        PUT_LINE( tab & "LI" & tab & "1" );
      end if;
    end	EMIT_COUNT_FOR_CHOICE;
	---------------------

			------------------
    procedure		EMIT_REPEATED_COMP  ( COMP :TREE; CH :TREE; DEPTH :NATURAL; CAPTURE :BOOLEAN := FALSE )
    is			------------------
      LBL_LOOP	: constant STRING	:= NEW_LABEL;
      LBL_END	: constant STRING	:= NEW_LABEL;
      LBL_NUL	: constant STRING	:= NEW_LABEL;
      SOUS_NUL	: constant BOOLEAN	:= COMP.TY = DN_AGGREGATE  and then  NB_MULTI > 1		--| lot 36 (LRM 4.3.2) : choix nul ->
					   and then  DEPTH < NB_MULTI;					--| bornes du sous-agregat evaluees

			-------------
      procedure	EVALUER_CHOIX	( AGG :TREE )							--| bornes des choix intervalles du
      is		-------------							--| sous-agregat, evaluees et jetees
        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        ASSOC	: TREE;
        CS	: SEQ_TYPE;
        C	: TREE;
      begin
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY = DN_NAMED  then
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, C );
	    if  C.TY = DN_CHOICE_RANGE  and then  PRE_INDEX( C ) = 0  then			--| lot 53 : sinon deja evalue
	      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, C ), IS_LAST => FALSE );
	      PUT_LINE( tab & "DROP" );
	      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, C ), IS_LAST => TRUE );
	      PUT_LINE( tab & "DROP" );
	    end if;
	  end loop;
	end if;
        end loop;
      end	EVALUER_CHOIX;
	-------------
    begin
      EMIT_COUNT_FOR_CHOICE( CH, DEPTH, CAPTURE );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      if  COMP.TY = DN_AGGREGATE  and then  DEPTH < NB_MULTI						--| lot 53 (LRM 4.3.2) : choix du
        and then  ( CH.TY = DN_CHOICE_RANGE  or else  CH.TY = DN_CHOICE_OTHERS )			--| sous-agregat repete evalues une
      then												--| fois, avant la boucle
        PRE_EVALUER( COMP, DEPTH + 1 );
      end if;
      if  CAPTURE  then
        EMIT_CHECK_LO( DEPTH );
      end if;

      PUT_LINE( tab & "LD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CLE" );
      if  SOUS_NUL  then
        PUT_LINE( tab & "BT  " & LBL_NUL );
      else
        PUT_LINE( tab & "BT  " & LBL_END );
      end if;

      PUT_LINE( LBL_LOOP & ':' );
      EMIT_ONE_COMP( COMP, DEPTH );

      PUT_LINE( tab & "LD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      PUT_LINE( tab & "DEC" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & LBL_LOOP );
      if  SOUS_NUL  then
        PUT_LINE( tab & "BRA " & LBL_END );
        PUT_LINE( LBL_NUL & ':' );
        EVALUER_CHOIX( COMP );
      end if;

      PUT_LINE( LBL_END & ':' );

    end	EMIT_REPEATED_COMP;
	------------------

			-----------------
    procedure		EMIT_AGG_AT_DEPTH	( AGG :TREE; DEPTH :NATURAL )
    is			-----------------
      SEQ : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      PREMIER	: BOOLEAN		:= DEPTH > 1  and then  CODI.CHECKS_ENABLED;		--| lot 36 : sous-agregat
      PLACEMENT	: BOOLEAN		:= FALSE;					--| point 2 : choix nommes et others

			-----------
      function	AVEC_OTHERS	return BOOLEAN							--| lot 36 : others -> bornes du
      is		-----------							--| contexte, pas de controle
        S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A	: TREE;
        CS	: SEQ_TYPE;
        C	: TREE;
      begin
        while  not IS_EMPTY( S )  loop
	POP( S, A );
	if  A.TY = DN_NAMED  then
	  CS := LIST( D( AS_CHOICE_S, A ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, C );
	    if  C.TY = DN_CHOICE_OTHERS  then
	      return  TRUE;
	    end if;
	  end loop;
	end if;
        end loop;
        return  FALSE;
      end	AVEC_OTHERS;
	-----------
			-----------
      function	TOUS_NOMMES	return BOOLEAN							--| aucune association positionnelle
      is		-----------
        S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A	: TREE;
      begin
        while  not IS_EMPTY( S )  loop
	POP( S, A );
	if  A.TY /= DN_NAMED  then
	  return  FALSE;
	end if;
        end loop;
        return  TRUE;
      end	TOUS_NOMMES;
	-----------
    begin
      if  PREMIER  and then  AVEC_OTHERS  then
        PREMIER := FALSE;
      end if;
      PLACEMENT := AVEC_OTHERS  and then  TOUS_NOMMES;
      -- Consume the incoming data address and keep it in a depth-local
      -- temporary.  This avoids carrying the current pointer on the LLIR
      -- stack while nested dynamic loops are generated.
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      if  PLACEMENT  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      end if;

      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );

      while not  IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );

        if  ASSOC.TY = DN_NAMED  then
	declare
	  COMP_EXP	: TREE		:= D( AS_EXP, ASSOC );
	  CHOICES		: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	  CH		: TREE;
	  HAD_CHOICE	: BOOLEAN := FALSE;
	begin
	  while not  IS_EMPTY( CHOICES )  loop
	    POP( CHOICES, CH );
	    HAD_CHOICE := TRUE;
	    if  PLACEMENT  and then  CH.TY = DN_CHOICE_OTHERS  then				--| point 2 : indices non couverts
	      PLACER_OTHERS( AGG, COMP_EXP, DEPTH );
	    else
	      if  PLACEMENT  then								--| point 2 : a son indice
	        PLACER_CHOIX( CH, DEPTH );
	      end if;
	      EMIT_REPEATED_COMP( COMP_EXP, CH, DEPTH,
			      CAPTURE => PREMIER  and then  CH.TY /= DN_CHOICE_OTHERS );
	    end if;
	    PREMIER := FALSE;
	  end loop;

	  if  not HAD_CHOICE  then
	    EMIT_ONE_COMP( COMP_EXP, DEPTH );
	  end if;
	end;

        else
	if  PREMIER  and then  POSITIONNEL_SFIRST  and then  DEPTH <= NB_MULTI  then		--| lot 36 : sous-agregat positionnel
	  BORNE_INDICE( DEPTH, IS_LAST => FALSE );						--| sans contrainte applicable : borne
	  PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );			--| basse S'FIRST, comparee aux autres
	  EMIT_CHECK_LO( DEPTH );
	end if;
	EMIT_ONE_COMP( ASSOC, DEPTH );
	PREMIER := FALSE;
        end if;
      end loop;

      if  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES  then					--| lot 36 (LRM 4.3.2, 5.2.1) :
												--| lot 84 : premier niveau aussi
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );			--| autant de composants que la
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( DEPTH ) );				--| dimension
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;

    end	EMIT_AGG_AT_DEPTH;
	-----------------

			---------------------
    procedure		CONTROLE_APPARTENANCE
    is			---------------------
      -- Lot 55 (LRM 4.3.1, c43103b) : un agregat tableau, valeur d'un composant
      -- dynamique dans un agregat de RECORD, doit APPARTENIR au sous-type du composant :
      -- memes bornes que le descripteur, dimension par dimension, sans glissement
      -- (comme le lot 52 pour un tableau de tableaux).  Choix evalues une fois
      -- (PRE_EVALUER, relus par le remplissage) ; sur la chaine des premiers
      -- sous-agregats, un agregat nomme sans others a pour bornes son choix unique, ou
      -- le min .. max de ses choix statiques.  Positionnel et others : bornes du
      -- contexte, rien a controler ici.
      A		: TREE		:= AGGREGATE;
      SEQ	: SEQ_TYPE;
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      CH	: TREE;
      UNIQUE	: TREE;
      NB	: NATURAL;
      CONTROLABLE	: BOOLEAN;
      STATIQUE	: BOOLEAN;
      LO, HI	: INTEGER;
      CLO, CHI	: INTEGER;
      OK	: BOOLEAN;
      OTH	: BOOLEAN;
    begin
      PRE_EVALUER( AGGREGATE, 1 );
      for  K  in  1 .. NB_MULTI  loop
        exit when  A = TREE_VOID  or else  A.TY /= DN_AGGREGATE;
        SEQ := LIST( D( SM_NORMALIZED_COMP_S, A ) );
        NB := 0;  OTH := FALSE;  CONTROLABLE := TRUE;  STATIQUE := TRUE;  LO := 0;  HI := 0;  UNIQUE := TREE_VOID;
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY /= DN_NAMED  then
	  CONTROLABLE := FALSE;
	else
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, CH );
	    if  CH.TY = DN_CHOICE_OTHERS  then
	      CONTROLABLE := FALSE;
	      OTH := TRUE;
	    else
	      NB := NB + 1;
	      UNIQUE := CH;
	      BORNES_CHOIX( CH, CLO, CHI, OK );
	      if  not OK  then
	        STATIQUE := FALSE;
	      else
	        if  NB = 1  or else  CLO < LO  then  LO := CLO;  end if;
	        if  NB = 1  or else  CHI > HI  then  HI := CHI;  end if;
	      end if;
	    end if;
	  end loop;
	end if;
        end loop;
        if  K = 1  and then  CONTEXTE.PARENTHESE  and then  NB = 0  and then  not IS_EMPTY( LIST( D( SM_NORMALIZED_COMP_S, A ) ) )
	and then  not OTH
        then										--| lot 92 (LRM 4.3.2) : ((positionnel))
	declare									--| -- borne basse = S'FIRST, S sous-type
	  BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| d'indice (c43004b, 4)
	  B	: TREE;
	  BR	: TREE;
	begin
	  if  not IS_EMPTY( BI )  then
	    POP( BI, B );
	    BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	    if  BR /= TREE_VOID  and then  BR /= TREE_NIL  and then  BR.TY = DN_RANGE  then
	      CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	      PUT_LINE( tab & "CNE" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    end if;
	  end if;
	end;
        elsif  CONTROLABLE  and then  NB = 1  then
	BORNE_CHOIX( UNIQUE, IS_LAST => FALSE );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE_CHOIX( UNIQUE, IS_LAST => TRUE );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        elsif  CONTROLABLE  and then  NB > 1  and then  STATIQUE  then
	PUT_LINE( tab & "LI" & tab & IMAGE( LO ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "LI" & tab & IMAGE( HI ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        A := FIRST_NESTED_AGGREGATE( A );
      end loop;
    end	CONTROLE_APPARTENANCE;
	---------------------

  begin
    CONTROLER_CHOIX_DISCRETS( AGGREGATE );							--| lot 87 : choix MARQUE range L .. R
    if  CODI.CHECKS_ENABLED  then								--| lot 89 (LRM 5.2, 4.3.2) : composant
      declare											--| STATIQUE hors du sous-type composant :
        CT	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE,				--| CONSTRAINT_ERROR avant toute ecriture
				FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) ) );	--| (c52012a/b)
        R	: TREE;
        SEQ	: SEQ_TYPE;
        A	: TREE;
        E	: TREE;

        function  PETIT ( X :TREE )  return BOOLEAN  is
	V	: TREE;
        begin
	if  X = TREE_VOID  or else  X = TREE_NIL  or else  X.TY = DN_AGGREGATE  or else  X.TY = DN_STRING_LITERAL  then
	  return  FALSE;
	end if;
	V := CODI.VALEUR_OU_VIDE( X );
	return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
        end  PETIT;

      begin
        if  CT /= TREE_VOID  and then  CT.TY in CLASS_SCALAR  then
	R := D( SM_RANGE, CT );
	if  R /= TREE_VOID  and then  R.TY = DN_RANGE
	  and then  not ( PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) ) )
	  and then  CT /= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) )
	then											-- bornes dynamiques : valeurs
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGGREGATE ) );					-- statiques controlees a part
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, A );
	    if  A.TY = DN_NAMED  then  E := D( AS_EXP, A );  else  E := A;  end if;
	    if  PETIT( E )  then
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, E ) ) );
	      EXPRESSIONS.CODE_RANGE_CHECK( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) ) );
	      PUT_LINE( tab & "DROP" );
	    end if;
	  end loop;
	elsif  R /= TREE_VOID  and then  R.TY = DN_RANGE
	  and then  PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) )
	then
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGGREGATE ) );
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, A );
	    if  A.TY = DN_NAMED  then  E := D( AS_EXP, A );  else  E := A;  end if;
	    if  PETIT( E )
	      and then  ( DI( SM_VALUE, E ) < DI( SM_VALUE, D( AS_EXP1, R ) )
			or else  DI( SM_VALUE, E ) > DI( SM_VALUE, D( AS_EXP2, R ) ) )
	    then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      exit;
	    end if;
	  end loop;
	end if;
        end if;
      end;
    end if;
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then				--| lot 28 : composants records dynamiques
      if  DST_SLICE_RANGE /= TREE_VOID  or else  TYPE_SPEC.TY /= DN_CONSTRAINED_ARRAY
        or else  NB_DIMENSIONS_DE( TYPE_SPEC ) /= 1
      then
        TROU( "CODE_ARRAY_AGGREGATE tableau de records dynamiques : tranche, non contraint ou multi-dimensions", TYPE_SPEC );
      end if;
      declare
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        DST	:constant STRING	:= "__AGD" & NEW_LABEL;
        function	TLVL	return STRING	is						--| lot 54 : un sous-type anonyme de
        begin										--| composant n'a pas de niveau ; lu
	return  IMAGE( DI( CD_LEVEL, TYPE_SPEC ) );						--| seulement sans descripteur
        end	TLVL;
      begin
        PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & DST & "_F, D" );
        PUT_LINE( "VAR " & DST & "_L, D" );
        PUT_LINE( "VAR " & DST & "_P, " & CODI.T_ADR );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST );						-- @donnees (consommee)
        if  DESC_LOC'LENGTH > 0  then								--| lot 54 (c52008b) : composant dynamique
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );	--| d'un record -- bornes et pas dans le
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );					--| DESCRIPTEUR de la destination
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
        else
	PUT( tab & "LD" & tab & TLVL & ", " );							-- bornes du TYPE (elaborees)
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._FST_1" );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );
	PUT( tab & "LD" & tab & TLVL & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._LST_1" );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
	PUT( tab & "LD" & tab & TLVL & ", " );							-- pas en octets
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._COMP_SIZ" );
        end if;
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST & "_P" );
        CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGGREGATE, TYPE_SPEC, DST, DST & "_F", DST & "_L", DST & "_P" );
      end;
      return;
    end if;
    if  TYPE_SPEC.TY /= DN_CONSTRAINED_ARRAY
    and then TYPE_SPEC.TY /= DN_ARRAY  then
      PUT_LINE( "; CODE_ARRAY_AGGREGATE TYPE_SPEC NON GERE " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
      raise PROGRAM_ERROR;
    end if;

    if  CODI.DEBUG  then
      PUT_LINE( tab50 & "; Assign_array_aggregate dynamic type " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
    end if;

    COLLECT_DIMENSIONS( AGGREGATE, TYPE_SPEC );
    declare											--| lot 36 : sous-types d'indice du
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| type tableau lui-meme (pas
      IDX	: TREE;										--| d'un composant tableau)
      BASE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
      NOM	: TREE		:= D( XD_SOURCE_NAME, BASE );
    begin
      if  NOM /= TREE_VOID  and then  NOM.TY = DN_TYPE_ID						--| lot 93 (LRM 3.6, c36004a) : TYPE A IS
        and then  D( SM_TYPE_SPEC, NOM ) /= BASE							--| ARRAY (1 .. 3) -- la base anonyme a
        and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, NOM ) ).TY = DN_CONSTRAINED_ARRAY			--| pour sous-types d'indice ceux de la
      then												--| contrainte, pas INTEGER
        IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, NOM ) ) ) );
        INDICES_DU_TYPE := TRUE;
      end if;
      while  not IS_EMPTY( IDX_S )  and then  NB_MULTI < MAX_DIMS  loop
        POP( IDX_S, IDX );
        NB_MULTI := NB_MULTI + 1;
        IDX_BASE( NB_MULTI ) := IDX;
      end loop;
      if  not INDICES_DU_TYPE  and then  FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY  then	--| lot 93 : base ANONYME d'un sous-type
        declare											--| anonyme (A : ARRAY (1 .. H) OF T) : ses
	CS	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, FULL_TYPE_VIEW( TYPE_SPEC ) ) );	--| sous-types d'indice SONT la contrainte
	CI	: TREE;										--| (memes intervalles) -- bornes lues
	K	: NATURAL	:= 0;									--| dans _FST_K, pas reevaluees (c32107a)
	PAREIL	: BOOLEAN	:= NB_MULTI > 0;

	function  INTERV	( T :TREE )	return TREE	is
	  X	: TREE	:= T;
	begin
	  if  X.TY = DN_INDEX  then  X := D( SM_TYPE_SPEC, X );  end if;
	  return  D( SM_RANGE, CODI.VUE_COMPLETE( X ) );
	end	INTERV;
        begin
	while  not IS_EMPTY( CS )  and then  K < NB_MULTI  loop
	  POP( CS, CI );
	  K := K + 1;
	  if  INTERV( CI ) /= INTERV( IDX_BASE( K ) )  then
	    PAREIL := FALSE;
	  end if;
	end loop;
	INDICES_DU_TYPE := PAREIL  and then  K = NB_MULTI;
        end;
      end if;
    end;
			--| n 146 (segfault WRITE_LIB, DONT_MOVE(H+1..MAX) := (others=>TRUE)) :
			--| cible TRANCHE -- la contrainte applicable de l'agregat est celle
			--| de la TRANCHE (RM83 4.3.2), pas celle du type tableau : remplir
			--| aux bornes du type ecrasait la queue du tableau + (bas_tranche -
			--| FST_type) octets au-dela (cellule LINK -> UNLINK segfault).
			--| Dimension 1 seule (tranches 1-dim, RM83 4.1.2) ; dims aplaties
			--| suivantes inchangees.  Bornes de tranche re-evaluees ici (2e fois
			--| apres CODE_SLICE) : pures dans le corpus.
    if  DST_SLICE_RANGE /= TREE_VOID
      and then  ( DST_SLICE_RANGE.TY = DN_RANGE_ATTRIBUTE  or else  DST_SLICE_RANGE.TY = DN_DISCRETE_SUBTYPE )
    then											--| lot 80 : tranche A (X'RANGE) ou A (S) :
      DIM_TBL( 1 ).FST_EXP := DST_SLICE_RANGE;							--| l'intervalle lui-meme, lu par
      DIM_TBL( 1 ).LST_EXP := DST_SLICE_RANGE;							--| CODE_DISCRETE_RANGE_BOUND
    elsif  DST_SLICE_RANGE /= TREE_VOID  then
      DIM_TBL( 1 ).FST_EXP := D( AS_EXP1, DST_SLICE_RANGE );
      DIM_TBL( 1 ).LST_EXP := D( AS_EXP2, DST_SLICE_RANGE );
      if  DIM_TBL( 1 ).FST_EXP = TREE_VOID  or else  DIM_TBL( 1 ).LST_EXP = TREE_VOID  then
        TROU( "agregat vers tranche : range sans AS_EXP1/AS_EXP2", DST_SLICE_RANGE );
      end if;
    end if;

    COMP_TYPE := FULL_TYPE_VIEW( COMP_TYPE );
    COMP_BITS  := COMP_SIZE_BITS( COMP_TYPE );
    COMP_BYTES := COMP_BITS / CODI.STORAGE_UNIT;
    if  COMP_BYTES = 0  then
      COMP_BYTES := 1;
    end if;

    DECLARE_TEMPORARIES;
    COMPUTE_DYNAMIC_DIMS;
    CONTROLE_DIMS_NULLES;										--| lot 92 (c43206a)
    if  APPARTENANCE  and then  CODI.CHECKS_ENABLED  then
      CONTROLE_APPARTENANCE;
    end if;
    EMIT_AGG_AT_DEPTH( AGGREGATE, 1 );

  end	CODE_ARRAY_AGGREGATE;
	--------------------
