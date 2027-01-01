------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				---------
	package body		CONTROLES
				---------
is

	-- Controles et contraintes : bornes d'intervalles discrets, controles de gamme, de
	-- contrainte d'acces, de division par zero, de type de base ; discriminants elabores.

  package CODI	renames EXPANDER.UTILS;
  use CODI;





			-------------------------
  procedure		CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
						  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
						  DISCRET :BOOLEAN := FALSE;
						  OCTETS_PERMIS :BOOLEAN := FALSE )
  is			-------------------------
	--| DISCRET (attributs 'SUCC, 'PRED, 'VAL, LRM 3.5.5) : CONSTRAINT_ERROR hors du type de
	--| base, enumerations comprises (positions 0 .. n-1, sans clause de representation).
	--| Lot 48 (LRM 4.5, 4.5.7 ; LLIR V8, « Arithmetique entiere ») : le resultat d'un
	--| operateur arithmetique predefini d'un type entier dont le type de base fait moins de
	--| 64 bits (INTEGER, SHORT_INTEGER, et les types derives d'eux) est calcule sur 64 bits
	--| sans faute ; le code engendre le compare aux bornes du TYPE DE BASE (statiques) et
	--| leve NUMERIC_ERROR hors de celles-ci.  Les types de 64 bits sont controles par la
	--| machine (faute 129, lot 46).  Formels generiques et bornes non statiques : rien.
	--| Pile : resultat au sommet, PRESERVE.
    use ENTIERS_EXACTS;
    T		: TREE;
    BASE		: TREE;
    INTERVALLE	: TREE;
    BAS, HAUT	: TREE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  RES_TYPE = TREE_VOID  then
      return;
    end if;
    T := FULL_TYPE_VIEW( RES_TYPE );
    if  DISCRET  and then  T /= TREE_VOID  and then  T.TY = DN_ENUMERATION  then
      declare
        LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
        LIT	: TREE;
        N	: INTEGER		:= 0;
      begin
        while  not IS_EMPTY( LITS )  loop
	POP( LITS, LIT );
	if  DI( SM_POS, LIT ) /= N  then
	  return;									--| clause de representation : rien
	end if;
	N := N + 1;
        end loop;
        if  N = 0  then
	return;
        end if;
        if  OCTETS_PERMIS  and then  N = 128  and then  PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_BASE_TYPE, T ) ) ) ) = "CHARACTER"  then
	return;									--| CHARACTER'VAL : 128 valeurs en Ada 83, mais le
        end if;									--| runtime et TARGET_CODE transportent des octets
										--| 0 .. 255 par CHARACTER'VAL (BIO.WRITE du binaire) :
										--| pas de controle (choix d'implantation, lot 48) ;
										--| 'SUCC et 'PRED restent controles
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & IMAGE( N - 1 ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
      end;
      return;
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_INTEGER  then
      return;
    end if;
    BASE := D( SM_BASE_TYPE, T );
    if  BASE = TREE_VOID  or else  BASE.TY /= DN_INTEGER  then
      return;
    end if;
    INTERVALLE := D( SM_RANGE, BASE );
    if  INTERVALLE = TREE_VOID  or else  INTERVALLE.TY /= DN_RANGE  then
      return;
    end if;
    BAS  := D( SM_VALUE, D( AS_EXP1, INTERVALLE ) );
    HAUT := D( SM_VALUE, D( AS_EXP2, INTERVALLE ) );
    if  BAS = TREE_VOID  or else  HAUT = TREE_VOID  then
      return;
    end if;
    declare
      B	: ENTIER_EXACT	:= LIRE( PRINT_NUM( BAS ) );
      H	: ENTIER_EXACT	:= LIRE( PRINT_NUM( HAUT ) );
    begin
      if  EGAL( B, EXACT( LONG_INTEGER'FIRST ) )  and then  EGAL( H, EXACT( LONG_INTEGER'LAST ) )  then
        return;										--| 64 bits : faute 129 de la machine
      end if;
      if  not TIENT_64( B )  or else  not TIENT_64( H )  then
        return;
      end if;
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( B ) );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( H ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
    end;
  end	CODE_CONTROLE_TYPE_DE_BASE;
	-------------------------

			--^^^^^^^^^^^^^^^^^^^^^--
  procedure		CODE_DISCRETE_RANGE_BOUND	( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN )
  is			-------------------------

		--------------------------
    procedure	CODE_RANGE_ATTRIBUTE_BOUND	( RANGE_ATTRIBUTE :TREE )
    is		--------------------------

      RAW_PREFIX  : TREE := D( AS_NAME, RANGE_ATTRIBUTE );
      PREFIX_NAME	: TREE	:= RAW_PREFIX;
      DIM_EXP	: TREE	:= D( AS_EXP, RANGE_ATTRIBUTE );
      NUM_DIM	: INTEGER := 1;

    begin
      if  DIM_EXP /= TREE_VOID  then
        NUM_DIM := DI( SM_VALUE, DIM_EXP );
      end if;

      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then						--| Q1b : X'RANGE, X.all'RANGE
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
        begin
	PUT_LINE( tab & "DROP" );
	if  IS_LAST  then
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( NUM_DIM ) );
	else
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( NUM_DIM ) );
	end if;
        end;
        return;
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then							--| option B : borne lue dans le descripteur
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );							--| de l'objet (R.A'RANGE (K), lot 55)
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
        end if;
        return;
      end if;

      if  RAW_PREFIX.TY = DN_FUNCTION_CALL								--| lot 82 : F'RANGE, F rendant un acces a
        and then  CODI.EST_ACCES( CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) )			--| un tableau CONTRAINT (c38201a) : appel
        and then  CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) ) ).TY	--| evalue puis jete, bornes du patron
		= DN_CONSTRAINED_ARRAY									--| du designe
      then
        declare
	DESIG	: TREE	:= CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) ) );
        begin
	CODE_EXP( RAW_PREFIX );
	PUT_LINE( tab & "DROP" );
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, DESIG ) );
	if  IS_LAST  then
	  PUT_LINE( TYPE_INFO_STR( DESIG ) & "._LST_" & IMAGE( NUM_DIM ) );
	else
	  PUT_LINE( TYPE_INFO_STR( DESIG ) & "._FST_" & IMAGE( NUM_DIM ) );
	end if;
        end;
        return;
      end if;

      if  RAW_PREFIX.TY = DN_FUNCTION_CALL								--| lot 59 : F (X)'RANGE (c34005a...) :
        and then  ( FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) ).TY = DN_ARRAY				--| bornes lues dans l'info du doublet
		  or else  FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) ).TY = DN_CONSTRAINED_ARRAY )		--| de la valeur rendue (disposition
      then												--| d'un patron, comme un descripteur).
        declare											--| Pour 'RANGE, une evaluation par
	ARR	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) );			--| borne (limite connue).
	IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
	IDX	: TREE;
	NDIM	: NATURAL		:= 0;
        begin
	while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  NDIM := NDIM + 1;
	end loop;
	CODE_ARRAY_OPERAND( RAW_PREFIX, "__RAF" & NEW_LABEL, ARR );					-- @doublet de la valeur
	PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );						-- @info
	if  IS_LAST  then
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, NDIM ) ) );
	else
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, NDIM ) ) );
	end if;
        end;
        return;
      end if;

  -- Cas important pour A62006D :
  -- C3.X'RANGE, où C3.X est un DN_SELECTED et X est un composant array.
  -- Il ne faut pas prendre LAST_OF_SELECTED, car X seul est un component_id.
      if  RAW_PREFIX.TY = DN_SELECTED  then
        declare
	PREFIX_TYPE	: TREE	:= D( SM_EXP_TYPE, RAW_PREFIX );
        begin
	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );

	if  PREFIX_TYPE.TY = DN_CONSTRAINED_ARRAY  or else  PREFIX_TYPE.TY = DN_ARRAY  then
	  declare
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, PREFIX_TYPE );
	    TYPE_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_TYPE );
	    TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, PREFIX_TYPE );
	    SEL_DEFN	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
	  begin
	    PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );

	    if  SEL_DEFN.TY = DN_COMPONENT_ID
	    and then  D( SM_TYPE_SPEC, TYPE_NAME ) /= PREFIX_TYPE
	    then
	      -- Composant array a sous-type contraint ANONYME (piege n 99) :
	      -- XD_SOURCE_NAME remonte au type de BASE, dont le patron non
	      -- contraint n'a ni _FST_n ni _LST_n.  Les bornes sont LUES au
	      -- bloc info ELABORE du composant, _<comp>__type, meme regle
	      -- que CODE_SLICE / CODE_INDEXED (correctif record).
	      REGIONS_PATH( SEL_DEFN );
	      PUT( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type." );

	    else
	      if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, TYPE_NAME ).TY = DN_PACKAGE_ID
	      then
	        REGIONS_PATH( TYPE_NAME );
	      end if;

	      PUT( TYPE_STR & "." );
	    end if;

	    if  IS_LAST  then
	      PUT( "_LST_" );
	    else
	      PUT( "_FST_" );
	    end if;

	    PUT_LINE( IMAGE( NUM_DIM ) );
	    return;
	  end;
	end if;
        end;
      end if;

      if  RAW_PREFIX.TY = DN_USED_OBJECT_ID  then
        declare
	PREFIX_DEFN	: TREE		:= D( SM_DEFN, RAW_PREFIX );
	ARRAY_LVL		: INTEGER		:= DI( CD_LEVEL, PREFIX_DEFN );
	PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, RAW_PREFIX );
	PREFIX_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, PREFIX_DEFN ) );
        begin

	if  CODI.EST_ACCES( PREFIX_TYPE )  then
	  declare
	    DESIG_TYPE : TREE := D( SM_DESIG_TYPE, PREFIX_TYPE );
	  begin
	    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );

	    if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
	      or else DESIG_TYPE.TY = DN_ARRAY
	    then
	      declare
	        TYPE_NAME : TREE := D( XD_SOURCE_NAME, DESIG_TYPE );
	        TYPE_STR  :constant STRING := TYPE_INFO_STR( DESIG_TYPE );
	        TYPE_LVL  : INTEGER := DI( CD_LEVEL, DESIG_TYPE );
	      begin
	        PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );
	        REGIONS_PATH( TYPE_NAME );
	        PUT( TYPE_STR );

	        if  IS_LAST  then
		PUT( "._LST_" );
	        else
		PUT( "._FST_" );
	        end if;

	        PUT_LINE( IMAGE( NUM_DIM ) );
	        return;
	      end;
	    end if;
	  end;
	end if;

	PREFIX_TYPE := CODI.VUE_COMPLETE( PREFIX_TYPE );

	declare
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, PREFIX_TYPE );
	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_TYPE );
	begin
	  if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then
	    PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & PREFIX_STR & "_ofs" );
	    PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	    PUT( tab & "LD"  & tab & ", " );
	    REGIONS_PATH( TYPE_NAME );								--| lot Booch A11 : chemin complet, comme pour
	    PUT( TYPE_STR & "." );								--| FIRST / LAST (lot 77) : corps d'un generique
											--| copie hors de l'espace du type du formel

	  elsif  PREFIX_DEFN.TY in CLASS_VC_NAME  then
	    PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	    REGIONS_PATH( PREFIX_DEFN );
	    PUT( PREFIX_STR & "__u, " );
	    REGIONS_PATH( TYPE_NAME );
	    PUT( TYPE_STR & "." );

	  else
	    TROU( "CODE_RANGE_ATTRIBUTE_BOUND prefixe objet non traite", PREFIX_DEFN );				--| vague 5 : LI 0 conserve
	    PUT_LINE( tab & "LI" & tab & "0" );
	    return;
	  end if;

	  if  IS_LAST  then
	    PUT( "LST_" );
	  else
	    PUT( "FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );
	end;
        end;

    elsif  RAW_PREFIX.TY = DN_USED_NAME_ID  then
      declare
        PREFIX_DEFN		: TREE	:= D( SM_DEFN, RAW_PREFIX );
        TYPE_SPEC		: TREE	:= TREE_VOID;

      begin
        if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
	TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );
	TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );

	if  TYPE_SPEC.TY in CLASS_SCALAR  then
	  CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, TYPE_SPEC ), IS_LAST );

	elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY  then
	-- T'RANGE(N), T marque de sous-type tableau CONTRAINT : les bornes sont
	-- les VAR _FST_N/_LST_N du descripteur du type, initialisees a
	-- l'elaboration.  Meme idiome que le prefixe SELECTED ci-dessus.
	  declare
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	    TYPE_STR	: constant STRING	:= TYPE_INFO_STR( TYPE_SPEC );
	    TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );					-- piege n 58
	  begin
	    PUT( tab & "LD" & tab & IMAGE( TYPE_LVL ) & ", " );

	    if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )
	      or else  D( XD_REGION, TYPE_NAME ).TY = DN_PACKAGE_ID
	    then
	      REGIONS_PATH( TYPE_NAME );
	    end if;

	    PUT( TYPE_STR & "." );

	    if  IS_LAST  then
	      PUT( "_LST_" );
	    else
	      PUT( "_FST_" );
	    end if;

	    PUT_LINE( IMAGE( NUM_DIM ) );
	  end;

	else
	  TROU( "CODE_RANGE_ATTRIBUTE_BOUND prefixe type non scalaire", TYPE_SPEC );				--| vague 5 : LI 0 conserve
	  PUT_LINE( tab & "LI" & tab & "0" );
	end if;
        end if;
      end;

    else
      TROU( "CODE_RANGE_ATTRIBUTE_BOUND prefixe non traite", RAW_PREFIX );					--| vague 5 : LI 0 conserve
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  end	CODE_RANGE_ATTRIBUTE_BOUND;
	--------------------------

  begin
    if  DISCRETE_RANGE.TY = DN_RANGE  then
      if IS_LAST then
        CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
      else
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
      end if;

    elsif  DISCRETE_RANGE.TY = DN_RANGE_ATTRIBUTE  then
      CODE_RANGE_ATTRIBUTE_BOUND( DISCRETE_RANGE );

    elsif  DISCRETE_RANGE.TY = DN_DISCRETE_SUBTYPE  then
      declare
        SUB_IND	   : TREE := D( AS_SUBTYPE_INDICATION, DISCRETE_RANGE );
        SUB_CONSTRAINT : TREE := D( AS_CONSTRAINT, SUB_IND );
      begin
        if  SUB_CONSTRAINT /= TREE_VOID  then
	CODE_DISCRETE_RANGE_BOUND( SUB_CONSTRAINT, IS_LAST );

        else
	declare
	  TYPE_NAME : TREE := LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) );
	  TYPE_DEFN : TREE := D( SM_DEFN, TYPE_NAME );
	  TYPE_SPEC : TREE := D( SM_TYPE_SPEC, TYPE_DEFN );
	begin
	  TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );

	  CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, TYPE_SPEC ), IS_LAST );
	end;
        end if;
      end;

    else
      TROU( "CODE_DISCRETE_RANGE_BOUND forme de range", DISCRETE_RANGE );					--| vague 5 : LI 0 conserve
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  end	CODE_DISCRETE_RANGE_BOUND;
	-------------------------


		--=====================================================================--
		--  Contraintes ELABOREES (LRM 3.3.2, 3.7.2) : une contrainte de       --
		--  discriminant ecrite dans une declaration (sous-type nomme, type    --
		--  derive, sous-type d'acces, type d'acces a designe contraint) est   --
		--  evaluee UNE fois a l'elaboration, controlee, et rangee chez son    --
		--  proprietaire : <proprio>.__D_<discr>.  Expression statique : non   --
		--  rangee, relue.  Marque : CD_ALIGNMENT( C ) = 1 (inutilise sinon,   --
		--  -1 a la creation du noeud).                                        --
		--=====================================================================--

			-----------
    function		EST_STATIQUE	( EXP :TREE )	return BOOLEAN
    is			-----------
	-- Litteral, caractere, litteral d'enumeration, nombre nomme : relu sans
	-- effet de bord.  Tout le reste est range (valeur a l'elaboration).
    begin
      case  EXP.TY  is
      when DN_NUMERIC_LITERAL | DN_USED_CHAR =>
        return TRUE;
      when DN_PARENTHESIZED =>
        return EST_STATIQUE( D( AS_EXP, EXP ) );
      when DN_USED_OBJECT_ID =>
        return  D( SM_DEFN, EXP ).TY = DN_ENUMERATION_ID
	or else  D( SM_DEFN, EXP ).TY = DN_CHARACTER_ID
	or else  D( SM_DEFN, EXP ).TY = DN_NUMBER_ID;
      when others =>
        return FALSE;
      end case;
    end	EST_STATIQUE;
	------------


			-----------
    function		PROPRIETAIRE	( C :TREE; ACCES :TREE )	return TREE
    is			-----------
	-- Entite dont l'espace de nom porte les valeurs elaborees de C : le
	-- sous-type (ou type derive) NOMME qui le designe ; sinon, le type ou
	-- sous-type d'acces ACCES dont C est le designe anonyme ; sinon VIDE.
      N		: TREE	:= D( XD_SOURCE_NAME, C );
    begin
      if  ACCES /= TREE_VOID  and then  OBJET_DU_SOUS_TYPE_ANONYME( ACCES ) /= TREE_VOID  then	--| lot 94 : X : ACC (E), valeurs
        return  OBJET_DU_SOUS_TYPE_ANONYME( ACCES );						--| dans _X__sta (c32001d)
      end if;
      if  N /= TREE_VOID
        and then  ( N.TY = DN_SUBTYPE_ID  or else  N.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, N ) = C
      then
        return N;
      end if;
      if  ACCES /= TREE_VOID  then
        N := D( XD_SOURCE_NAME, ACCES );
        if  N /= TREE_VOID  and then  ( N.TY = DN_SUBTYPE_ID  or else  N.TY = DN_TYPE_ID )  then
	return N;
        end if;
      end if;
      return TREE_VOID;
    end	PROPRIETAIRE;
	------------


			----------------------
  procedure		ELABORER_DISCRIMINANTS	( C :TREE )
  is			----------------------
	-- A emettre DANS l'espace de nom du proprietaire (deja ouvert).  Chaque
	-- valeur : evaluee, controlee contre le sous-type de son discriminant
	-- (CONSTRAINT_ERROR a l'elaboration), rangee si non statique.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE_REC	: TREE;
    EXP_S		: SEQ_TYPE;
    EXP		: TREE;
    DECL_S	: SEQ_TYPE;
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
  begin
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  then
      return;
    end if;
    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, EXP );
        if  not EST_STATIQUE( EXP )  then
	PUT_LINE( "VAR __D_" & PRINT_NAME( D( LX_SYMREP, ID ) ) & ", "
		  & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
        end if;
        CODE_EXP( EXP );
        CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
        if  EST_STATIQUE( EXP )  then
	PUT_LINE( tab & "DROP" );
        else
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", __D_"
		  & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	DI( CD_ALIGNMENT, C, 1 );
        end if;
      end loop;
    end loop;
  end	ELABORER_DISCRIMINANTS;
	----------------------


			------------------------
  procedure		CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE )
  is			------------------------
	-- Empile la valeur du discriminant DISCR_ID donnee par EXP, expression
	-- de la contrainte C : valeur ELABOREE chez le proprietaire si C a ete
	-- elabore et EXP est bien SA i-eme expression ; sinon CODE_EXP( EXP ).
    PROPRIO	: TREE;
    BASE_REC	: TREE;
    EXP_S		: SEQ_TYPE;
    E		: TREE;
    DECL_S	: SEQ_TYPE;
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
    TROUVE	: BOOLEAN		:= FALSE;
  begin
    if  C = TREE_VOID  or else  C.TY /= DN_CONSTRAINED_RECORD
      or else  EST_STATIQUE( EXP )  or else  MARQUE_ALIGNEMENT( C ) /= 1
    then
      CODE_EXP( EXP );
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not TROUVE  and then  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not TROUVE  and then  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, E );
        TROUVE := ID = DISCR_ID;
      end loop;
    end loop;
    PROPRIO := PROPRIETAIRE( C, ACCES );
    if  not TROUVE  or else  E /= EXP  or else  PROPRIO = TREE_VOID  then
      CODE_EXP( EXP );
      return;
    end if;

    if  PROPRIO.TY = DN_VARIABLE_ID  or else  PROPRIO.TY = DN_CONSTANT_ID  then			--| lot 94 : objet a acces contraint
      PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab
	   & IMAGE( DI( CD_LEVEL, PROPRIO ) ) & ", " );
      if  DI( CD_LEVEL, PROPRIO ) /= INTEGER( CODI.CUR_LEVEL )
        or else  D( XD_REGION, PROPRIO ).TY = DN_PACKAGE_ID  or else  CODI.DANS_PAQUETAGE
      then
        REGIONS_PATH( PROPRIO );
      end if;
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, PROPRIO ) ) & "__sta.__D_" & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      return;
    end if;
    declare
      LVL	: INTEGER	:= DI( CD_LEVEL, D( SM_TYPE_SPEC, PROPRIO ) );
    begin
      PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab & IMAGE( LVL ) & ", " );
      if  LVL /= INTEGER( CODI.CUR_LEVEL )
        or else  D( XD_REGION, PROPRIO ).TY = DN_PACKAGE_ID
      then
        REGIONS_PATH( PROPRIO );
      end if;
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, PROPRIO ) ) & ".__D_" & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
    end;
  end	CODE_VALEUR_DISCRIMINANT;
	------------------------


			----------------------------
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" )
  is			----------------------------
	--| Lot 93 : PRE /= "" -- valeurs de la contrainte deja evaluees (PRE_EVALUER_CONTRAINTE),
	--| relues dans PRE_1, PRE_2... au lieu d'etre reevaluees (c32107a).
	--| Lot 86 (LRM 3.7.2, 4.6, 4.7, 3.2.1) : la valeur record dont l'@doublet est au SOMMET de
	--| pile (il y RESTE) doit satisfaire le sous-type record contraint TYPE_SPEC : ses
	--| discriminants egalent ceux de la contrainte (valeurs elaborees du proprietaire),
	--| sinon CONSTRAINT_ERROR.  Meme motif que CODE_ACCESS_CONSTRAINT_CHECK, sans le cas null.
    C		: TREE		:= TYPE_SPEC;
    BASE_REC	: TREE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  C = TREE_VOID  then
      return;
    end if;
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      C := FULL_TYPE_VIEW( C );
    end if;
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
      return;
    end if;

    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      OBJ	:constant STRING	:= "__RCC" & NEW_LABEL;
      EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
      EXP	: TREE;
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      K	: NATURAL	:= 0;
    begin
      PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      if  not DONNEES  then
        PUT_LINE( tab & "LA" );									-- @doublet -> @donnees
      end if;
      PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	K := K + 1;
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	if  PRE'LENGTH > 0  then
	  PUT_LINE( tab & "L" & CODI.T_MOT & tab & LVL & ", " & PRE & '_' & IMAGE( K ) );
	else
	  CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	end if;
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end;
  end	CODE_RECORD_CONSTRAINT_CHECK;
	----------------------------


			----------------------
  function		PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING
  is			----------------------
	--| Lot 93 (LRM 3.2.1, 3.3.2, c32107a) : X : REC (G * 100) := (...) -- l'indication
	--| de sous-type est elaboree AVANT la valeur initiale : valeurs de la contrainte
	--| (non statiques) evaluees ici, une fois, dans <PRE>_1, _2... ; rend PRE, ou ""
	--| si rien a pre-evaluer (contrainte statique ou elaboree avec son sous-type).
    C		: TREE		:= FULL_TYPE_VIEW( TYPE_SPEC );
    BASE_REC	: TREE;
    EXP_S	: SEQ_TYPE;
    EXP		: TREE;
    DYN		: BOOLEAN	:= FALSE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  C.TY /= DN_CONSTRAINED_RECORD  then
      return  "";
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )
      or else  ( D( XD_SOURCE_NAME, C ).TY = DN_SUBTYPE_ID					--| sous-type NOMME : contrainte elaboree
	       and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C ) ) = C )			--| avec lui
    then
      return  "";
    end if;
    EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    while  not IS_EMPTY( EXP_S )  loop
      POP( EXP_S, EXP );
      if  CODI.VALEUR_OU_VIDE( EXP ) = TREE_VOID  then
        DYN := TRUE;
      end if;
    end loop;
    if  not DYN  then
      return  "";
    end if;
    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      PRE	:constant STRING	:= "__PRC" & LABEL_STR( NEW_LABEL );
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      K	: NATURAL	:= 0;
    begin
      EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	K := K + 1;
	PUT_LINE( "VAR " & PRE & '_' & IMAGE( K ) & ", " & CODI.T_MOT );
	CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL & ", " & PRE & '_' & IMAGE( K ) );
        end loop;
      end loop;
      return  PRE;
    end;
  end	PRE_EVALUER_CONTRAINTE;
	----------------------


			-----------------------------
  procedure		CODE_ACCESS_CONSTRAINT_CHECK	( TYPE_SPEC :TREE )
  is			-----------------------------
	-- LRM 3.8 / 4.8 : une valeur d'acces non nulle d'un sous-type d'acces
	-- CONTRAINT designe un objet qui satisfait la contrainte.  Valeur au
	-- SOMMET de pile, elle y RESTE.  Designe record contraint : discriminants
	-- de l'objet egaux a ceux de la contrainte, sinon CONSTRAINT_ERROR.
	-- Designe tableau contraint : bornes absentes de l'objet au tas (valeur
	-- d'acces = @donnees nue) -- pas de controle (consigne).
    DESIG	: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, TYPE_SPEC ) );
    BASE_REC	: TREE;
  begin
    if  DESIG.TY = DN_CONSTRAINED_ARRAY  and then  EST_ACCES_TABLEAU_NC( TYPE_SPEC )  then
			--| Q1b : designe tableau a en-tete -- bornes de l'objet egales a
			--| celles de la contrainte, dimension par dimension.
      declare
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        ACC	:constant STRING	:= "__ACC" & NEW_LABEL;
        INF	:constant STRING	:= "__ACI" & NEW_LABEL;
        NUL	:constant STRING	:= LABEL_STR( NEW_LABEL );
        ARR	: TREE		:= TABLEAU_DESIGNE( TYPE_SPEC );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG ) );
        IDX	: TREE;
        K	: NATURAL		:= 0;

        procedure	BORNE	( CHAMP :STRING )
        is
        begin
	PUT( tab & "LID" & tab & LVL & ", " & INF & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
        end	BORNE;

        procedure	CONTRAINTE	( IDX :TREE;  K :NATURAL;  IS_LAST :BOOLEAN )
        is										--| lot 94 : X : ACC (L .. R), bornes
	  OBJ	: TREE	:= OBJET_DU_SOUS_TYPE_ANONYME( TYPE_SPEC );			--| rangees a l'elaboration de X
        begin										--| (_X__sta, c32107a G)
	  if  OBJ = TREE_VOID  then
	    CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
	    return;
	  end if;
	  PUT( tab & "L" & CODI.T_MOT & tab & IMAGE( DI( CD_LEVEL, OBJ ) ) & ", " );
	  if  DI( CD_LEVEL, OBJ ) /= INTEGER( CODI.CUR_LEVEL )
	    or else  D( XD_REGION, OBJ ).TY = DN_PACKAGE_ID  or else  CODI.DANS_PAQUETAGE
	  then
	    REGIONS_PATH( OBJ );
	  end if;
	  PUT( '_' & PRINT_NAME( D( LX_SYMREP, OBJ ) ) & "__sta." );
	  if  IS_LAST  then  PUT( "LST_" );  else  PUT( "FST_" );  end if;
	  PUT_LINE( IMAGE( K ) );
        end	CONTRAINTE;

      begin
        PUT_LINE( "VAR " & ACC & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & INF & ", " & CODI.T_ADR );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & NUL );							-- null : rien a controler
        PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( ARR ) ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & INF );
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	BORNE( "FST_" & IMAGE( K ) );
	CONTRAINTE( IDX, K, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CONTRAINTE( IDX, K, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
        PUT_LINE( NUL & ':' );
      end;
      return;
    end if;

    if  DESIG.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG ) );
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
      return;
    end if;

    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      ACC	:constant STRING	:= "__ACC" & NEW_LABEL;
      NUL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG ) );
      EXP	: TREE;
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
    begin
      PUT_LINE( "VAR " & ACC & ", " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & ACC );
      PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
      PUT_LINE( tab & "LI" & tab & "0" );								-- 64 bits : BT/BF ne testent que l'octet bas
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & NUL );								-- null : rien a controler
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & ACC & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	CODE_VALEUR_DISCRIMINANT( DESIG, TYPE_SPEC, ID, EXP );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
      PUT_LINE( NUL & ':' );
    end;

  end	CODE_ACCESS_CONSTRAINT_CHECK;
	-----------------------------


			----------------
  procedure		CODE_RANGE_CHECK		( TYPE_SPEC :TREE )
  is			----------------
	-- PILIER CHECKS (E-A) : check de gamme scalaire (LRM 3.5.4). La valeur controlee est au
	-- SOMMET de pile et y RESTE (idiome DUP -- s'insere entre evaluation et consommation).
	-- Bornes : celles du SOUS-TYPE DE LA VUE (motif pilier 3.7), lues dans _<SUBTYPE>.FST/.LST
	-- elaborees par TYPES_DECLS -- meme chemin statique/dynamique.
	-- Elision : sous-type = type de base, par comparaison de NOEUDS, jamais de bornes (note §5).
	--   Le placeholder d'un formel generique est son propre SM_BASE_TYPE (dump CHK_DUMP0) :
	--   l'elision couvre donc AUSSI les corps partages -- bornes du formel via GENERIC_FIRST_LAST
	--   a l'etape E-D, pas ici.
	-- E-A : DN_INTEGER et DN_ENUMERATION seulement ; fixed/float -> perimetre 2 (note §4).
	-- Comparaisons CLT/CGT signees, coherentes par construction : fetch codi movsx des deux cotes.
	-- Lot 66 : flottants (FCLT/FCGT) et fixes (representants, CLT/CGT) ; sous-type anonyme
	-- d'un objet (X : T RANGE A .. B) : bornes dans _X__sta (UTILS.OBJET_DU_SOUS_TYPE_ANONYME).
    ANONYME	: TREE	:= TREE_VOID;
  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;

    if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
      CODE_ACCESS_CONSTRAINT_CHECK( TYPE_SPEC );								-- LRM 3.8 : contrainte d'acces
      return;
    end if;

    if  TYPE_SPEC.TY /= DN_INTEGER  and  TYPE_SPEC.TY /= DN_ENUMERATION
      and  TYPE_SPEC.TY /= DN_FLOAT  and  TYPE_SPEC.TY /= DN_FIXED
    then
      return;
    end if;

    if  TYPE_SPEC = D( SM_BASE_TYPE, TYPE_SPEC )  then
      return;											-- pas de contrainte : elision
    end if;

    -- PIEGE n 80 (fossile A54B02A) : sous-type ANONYME -- contrainte portee par la
    -- declaration d'objet. XD_SOURCE_NAME remonte au TYPE DE BASE : le check
    -- chargerait les bornes du bloc du base (pour les predefinies : bloc de
    -- STANDARD JAMAIS ELABORE -> faux positif deterministe). Le controle contre
    -- les bornes du base serait vide de toute facon : ELISION par comparaison des
    -- NOEUDS de nom. La contrainte anonyme reste NON CONTROLEE : dette consignee
    -- (NOTE_MODELE_CHECKS, restrictions).
    -- Le PREMIER sous-type d'un type a intervalle propre (TYPE INT IS RANGE 1 .. 100)
    -- partage son XD_SOURCE_NAME avec sa base anonyme, mais il EST le sous-type
    -- designe par ce nom (SM_TYPE_SPEC du nom) : bornes _INT.FST/LST elaborees,
    -- controle du. Seul le sous-type vraiment anonyme est elide.
    ANONYME := OBJET_DU_SOUS_TYPE_ANONYME( TYPE_SPEC );

    if  SUFFIXE_PORTEUR( TYPE_SPEC )'LENGTH > 0							--| lot 83 : composant scalaire porte
      and then  D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN	--| (_T__comp) mais patron non elabore
    then												--| (porteur formel generique...) :
      return;											--| elision, comme avant le lot 83
    end if;

    if  ANONYME = TREE_VOID
      and then  D( XD_SOURCE_NAME, TYPE_SPEC )
	      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )
      and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
    then
      declare											--| lot 89 : sous-type anonyme sans patron
        RNG	: TREE	:= D( SM_RANGE, TYPE_SPEC );						--| (composant de record C : T RANGE 1 .. 10)
        B_LO, B_HI	: INTEGER;									--| a bornes STATIQUES : controle en ligne
        OK_L, OK_H	: BOOLEAN	:= FALSE;							--| (c62009a)

        procedure  BORNE ( E :TREE;  V :out INTEGER;  OK :out BOOLEAN )  is
	SV	: TREE;
        begin
	V := 0;  OK := FALSE;
	if  E = TREE_VOID  then  return;  end if;
	if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
	  V := DI( SM_POS, E );  OK := TRUE;  return;
	end if;
	SV := CODI.VALEUR_OU_VIDE( E );
	if  SV /= TREE_VOID  and then  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	  V := DI( SM_VALUE, E );  OK := TRUE;
	end if;
        end  BORNE;

      begin
        if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION )
	and then  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
        then
	BORNE( D( AS_EXP1, RNG ), B_LO, OK_L );
	BORNE( D( AS_EXP2, RNG ), B_HI, OK_H );
	if  OK_L  and then  OK_H  then
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( B_LO ) );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( B_HI ) );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
        end if;
      end;
      return;
    end if;

    declare
      SUBTYPE_NAME  : TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
      TYPE_LVL	: INTEGER;
      FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;

		-----------
      function	SUBTYPE_STR	return STRING
      is		-----------
      begin
        if  ANONYME /= TREE_VOID  and then  ANONYME.TY = DN_COMPONENT_ID  then			--| lot 91 : composant de record
	return  '_' & PRINT_NAME( D( LX_SYMREP, D( XD_REGION, ANONYME ) ) )
	      & "__" & PRINT_NAME( D( LX_SYMREP, ANONYME ) ) & "__sta";
        elsif  ANONYME /= TREE_VOID  then
	return  '_' & PRINT_NAME( D( LX_SYMREP, ANONYME ) ) & "__sta";
        else
	return  TYPE_INFO_STR( TYPE_SPEC );
        end if;

      end SUBTYPE_STR;
	-----------

		----------
      procedure	LOAD_BOUND	( IS_LAST :BOOLEAN )
      is		----------
      begin											-- idiome CODE_SCALAR_SUBTYPE_FIRST_LAST
        PUT( tab & OPER_LOAD_STR( TYPE_SPEC ) & tab & IMAGE( TYPE_LVL ) & ", " );
        if  TYPE_LVL /= INTEGER( CODI.CUR_LEVEL )
         or else  D( XD_REGION, SUBTYPE_NAME ).TY = DN_PACKAGE_ID
        then
	REGIONS_PATH( SUBTYPE_NAME );
        end if;
        PUT( SUBTYPE_STR & "." );
        if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;

      end LOAD_BOUND;
	----------

    begin
      if  ANONYME /= TREE_VOID  and then  ANONYME.TY = DN_COMPONENT_ID  then			--| lot 91 : patron pose avec le type
        SUBTYPE_NAME := D( XD_REGION, ANONYME );							--| du record, au niveau du type
        TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );
      elsif  ANONYME /= TREE_VOID  then
        SUBTYPE_NAME := ANONYME;
        TYPE_LVL := DI( CD_LEVEL, ANONYME );
      else
        TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );
      end if;

      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => FALSE );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => TRUE );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end;

  end	CODE_RANGE_CHECK;
	----------------


			----------------------
  procedure		CODE_ZERO_DIVIDE_CHECK
  is			----------------------
	-- PILIER CHECKS (E-E) : division par zero (4.5.5) -> NUMERIC_ERROR,
	-- trampoline ne_raise_ (pose en E-A). Diviseur au SOMMET, PRESERVE
	-- (idiome DUP, effet net nul). Flottants : perimetre 2 (FDIV intact).
	-- Ne concerne QUE les operateurs UTILISATEUR : les DIV internes du
	-- compilateur (adressage, STORAGE_UNIT) ne passent pas ici.
  begin
    if  CODI.CHECKS_ENABLED  then
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ne_raise_" );
    end if;

  end	CODE_ZERO_DIVIDE_CHECK;
	----------------------


			----------------------------
  procedure		CODE_FLOAT_ZERO_DIVIDE_CHECK
  is			----------------------------
	-- Lot 108 (LRM 4.5.5, 11.1 ; c4a012b, c4a013a) : 'MACHINE_OVERFLOWS est
	-- vrai, une division flottante par zero leve NUMERIC_ERROR.  Diviseur
	-- au SOMMET, PRESERVE (meme idiome DUP que CODE_ZERO_DIVIDE_CHECK).
  begin
    if  CODI.CHECKS_ENABLED  then
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LIF" & tab & "0.0" );
      PUT_LINE( tab & "FCEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ne_raise_" );
    end if;

  end	CODE_FLOAT_ZERO_DIVIDE_CHECK;
	----------------------------


	---------
end	CONTROLES;
	---------
