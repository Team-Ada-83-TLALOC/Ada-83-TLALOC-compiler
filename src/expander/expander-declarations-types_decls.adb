------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER.DECLARATIONS )
				-----------
package body			TYPES_DECLS
				-----------
is

    procedure CODE_ENUMERATION_DECL		( TYPE_DECL :TREE );
    procedure CODE_INTEGER_DECL		( TYPE_DECL :TREE );
    procedure CODE_FIXED_DECL			( TYPE_DECL :TREE );
    procedure CODE_FLOAT_DECL			( TYPE_DECL :TREE );

    procedure CODE_RECORD_DECL		( TYPE_DECL :TREE );
    procedure CODE_CONSTRAINED_RECORD_DECL	( TYPE_NAME : TREE; TYPE_SPEC : TREE );
    procedure CODE_UNCONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE;  MARQUER :BOOLEAN := TRUE );
    procedure CODE_CONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE );
    procedure CODE_ACCESS_DECL		( TYPE_DECL :TREE );
    procedure CONTROLE_DERIVE_INTERVALLE	( TYPE_DECL, SPEC :TREE;  NOM :STRING );			--| lot 92
    procedure CONTROLE_ACCES_TABLEAU		( T :TREE );							--| lot 92


			----------
  function		NOM_SIMPLE	( N :TREE )	return TREE
  is			----------
	--| Lot 93 : marque ecrite STANDARD.INTEGER (nom developpe) -> l'identificateur.
    R	: TREE	:= N;
  begin
    while  R.TY = DN_SELECTED  loop
      R := D( AS_DESIGNATOR, R );
    end loop;
    return  R;
  end	NOM_SIMPLE;
	----------



			--^^^^^^^^^^^^^^--
  procedure		  CODE_TYPE_DECL		( TYPE_DECL :TREE )
  is			------------------

    TYPE_NAME	: TREE	:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_SPEC	: TREE	:= D( SM_TYPE_SPEC, TYPE_NAME );
  begin
				-- SCALAR TYPES

    if	 TYPE_SPEC.TY = DN_ENUMERATION	then  CODE_ENUMERATION_DECL	     ( TYPE_DECL );
    elsif  TYPE_SPEC.TY = DN_INTEGER		then  CODE_INTEGER_DECL	     ( TYPE_DECL );
    elsif  TYPE_SPEC.TY = DN_FIXED		then  CODE_FIXED_DECL	     ( TYPE_DECL );
    elsif  TYPE_SPEC.TY = DN_FLOAT		then  CODE_FLOAT_DECL	     ( TYPE_DECL );

				-- COMPOSITE TYPES

    elsif  TYPE_SPEC.TY = DN_RECORD		then  CODE_RECORD_DECL	     ( TYPE_DECL );
    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD	then  CODE_CONSTRAINED_RECORD_DECL ( TYPE_NAME, TYPE_SPEC );
    elsif  TYPE_SPEC.TY = DN_ARRAY		then  CODE_UNCONSTRAINED_ARRAY_DECL( TYPE_DECL );
    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY	then  CODE_CONSTRAINED_ARRAY_DECL  ( TYPE_DECL );

				-- ACCESS TYPES

    elsif  TYPE_SPEC.TY = DN_ACCESS		then  CODE_ACCESS_DECL	     ( TYPE_DECL );

    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
			--| type T is access R (e) : l'analyse donne un sous-type d'acces
			--| contraint d'une base anonyme.  Contrainte du designe evaluee
			--| UNE fois, controlee, rangee (<type>.__D_x) -- LRM 3.3.2, 3.7.2
      declare
        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        DES	: TREE		:= D( SM_DESIG_TYPE, TYPE_SPEC );
      begin
        DI( CD_LEVEL,    TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
        DB( CD_COMPILED, TYPE_SPEC, TRUE );
        if  SUFFIXE_PORTEUR( DES ) = "__desig"
          and then  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_ACCESS_DEF					--| lot 87 : avec la contrainte SOURCE
        then											--| (compatibilite des intervalles, c36104a)
          DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( DES ), DES,
			D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) );
	if  CODI.CHECKS_ENABLED									--| lot 91 (LRM 3.3.2) : ACCESS S RANGE
	  and then  ( DES.TY = DN_INTEGER  or else  DES.TY = DN_ENUMERATION )			--| L .. R -- intervalle compatible
	then											--| avec la marque S (c35003b)
	  declare
	    IND	: TREE	:= D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
	    MARQUE	: TREE;
	  begin
	    if  IND.TY = DN_SUBTYPE_INDICATION  and then  D( AS_CONSTRAINT, IND ) /= TREE_VOID
	      and then  ( D( AS_CONSTRAINT, IND ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, IND ).TY = DN_RANGE_ATTRIBUTE )
	    then
	      MARQUE := D( AS_NAME, IND );
	      if  MARQUE.TY = DN_SELECTED  then
	        MARQUE := D( AS_DESIGNATOR, MARQUE );
	      end if;
	      if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	        and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	      then
	        CODE_COMPATIBILITE_INTERVALLE( DES,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), TYPE_INFO_STR( DES ) );
	      end if;
	    end if;
	  end;
	end if;
        elsif  SUFFIXE_PORTEUR( DES ) = "__desig"  then						--| lot 82 : ACCESS T (c), designe tableau
          DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( DES ), DES );				--| ANONYME : _A__desig, elabore avec le
        end if;											--| type (LRM 3.8)
        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
        PUT_LINE( "namespace " & TYPE_STR );
        PUT_LINE( "VAR use__info, " & CODI.T_ADR );						-- patron d'acces (comme
        PUT_LINE( "VAR SIZ__, D" );									-- CODE_ACCESS_DECL) : lu par
        PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );				-- les actuels generiques
        PUT_LINE( tab & "SA"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", use__info" );
        PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );
        PUT_LINE( "VAR DESIG__u, " & CODI.T_ADR );
        if  SUFFIXE_PORTEUR( DES ) = "__desig"  then							--| lot 82 : son patron
          PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & TYPE_INFO_STR( DES ) & ".use__info" );
        else
          PUT_LINE( tab & "LI" & tab & "0" );								-- designe anonyme : pas de patron
        end if;
        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", DESIG__u" );
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );
        end if;
        PUT_LINE( "end namespace" );
	if  DES.TY = DN_CONSTRAINED_RECORD								--| lot 34 (LRM 3.7.2) : designe record
	  and then  CODI.EST_RECORD_DYNAMIQUE( DES )						--| dynamique contraint -- compatibilite
	then											--| controlee a l'elaboration du type
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DES, LIST( D( SM_NORMALIZED_DSCRMT_S, DES ) ),
					     SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DROP" );
	elsif  DES.TY = DN_CONSTRAINED_ACCESS  then						--| lot 88 : ACCESS ACC (E), designe acces
	  DECLARATIONS.CONTROLER_COMPATIBILITE( DES, ANONYME_SEUL => TRUE );			--| contraint (c37211e)
	elsif  FULL_TYPE_VIEW( DES ).TY = DN_CONSTRAINED_ARRAY  then					--| lot 92 : NEW ACC (L .. R) (c34011b)
	  CONTROLE_ACCES_TABLEAU( TYPE_SPEC );
	else											--| lot 49 : designe record STATIQUE
	  DECLARATIONS.CONTROLER_COMPATIBILITE( DES, ACCES => TYPE_SPEC, ANONYME_SEUL => TRUE );
	end if;
      end;

			-- PRIVATE / LIMITED PRIVATE / INCOMPLETE TYPES

    elsif  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
				------------------------
				ANTICIPATE_PRIVATE_LEVEL:
      declare
        FULL_TYPE_SPEC	: TREE	:= D( SM_TYPE_SPEC, TYPE_SPEC );

      begin
        if  not (FULL_TYPE_SPEC.TY = DN_VOID)
	and then  not ( (FULL_TYPE_SPEC.TY = DN_PRIVATE)  or  (FULL_TYPE_SPEC.TY = DN_L_PRIVATE ))
	and then  ( ( D( CD_COMPILED, FULL_TYPE_SPEC ).PT = P						--| lot 82 : CD_COMPILED jamais pose
		    and then  D( CD_COMPILED, FULL_TYPE_SPEC ).TY = DN_VIRGIN )				--| (vue complete : sous-type d'acces
		  or else  not DB( CD_COMPILED, FULL_TYPE_SPEC ) )  then				--| contraint, c38002a) : pas compile
	DI( CD_LEVEL, FULL_TYPE_SPEC, CODI.CUR_LEVEL );
        end if;
      end			ANTICIPATE_PRIVATE_LEVEL;
			------------------------

      if  CODI.DEBUG  then
        if  D( SM_TYPE_SPEC, TYPE_SPEC ) = TREE_VOID
        and then  D( SM_DERIVED, TYPE_SPEC ) /= TREE_VOID  then
			--| Seconde saveur : type DERIVE d'un prive (SM_TYPE_SPEC VOID,
			--| aucune completion a attendre).  Aucun descripteur propre a
			--| elaborer : representation du PARENT, le percage aval suit
			--| SM_DERIVED (regle unique).  L'ancien commentaire FINC
			--| << deferred to full type >> MENTAIT pour cette saveur.
	PUT_LINE( "; EXPANDER.DECLARATIONS.CODE_TYPE_DECL : skip DERIVE-de-PRIVE "
		& PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) ) & " (representation du parent, percage via SM_DERIVED)" );

        else
	PUT_LINE( "; EXPANDER.DECLARATIONS.CODE_TYPE_DECL : skip PRIVATE "
		& PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) ) & " (deferred to full type)" );
        end if;
      end if;

    elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then
				---------------------------
				ANTICIPATE_INCOMPLETE_LEVEL:
      declare
        FULL_TYPE_SPEC	: TREE	:= CODI.VUE_COMPLETE( D( XD_FULL_TYPE_SPEC, TYPE_SPEC ) );		--| lot 81 : completion par un type
      begin												--| derive d'un incomplet (c38102a)
        if  not (FULL_TYPE_SPEC.TY = DN_VOID)  and then  not DB( CD_COMPILED, FULL_TYPE_SPEC )  then
	DI( CD_LEVEL, FULL_TYPE_SPEC, CODI.CUR_LEVEL );
        end if;
      end			ANTICIPATE_INCOMPLETE_LEVEL;
			---------------------------
      if  CODI.DEBUG  then
        PUT_LINE(	"; EXPANDER.DECLARATIONS.CODE_TYPE_DECL : skip INCOMPLETE "
		& PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) ) & " (deferred to full type)" );
      end if;

    elsif  TYPE_SPEC.TY = DN_TASK_SPEC  then								--| tasking E5 : type derive d'un type tache
      TACHES.CODE_TYPE_DERIVE( TYPE_NAME );

    else
      PUT_LINE( "; EXPANDER.DECLARATIONS.CODE_TYPE_DECL : TYPE_SPEC.TY ("
		& NODE_NAME'IMAGE( TYPE_SPEC.TY ) & " NON FAIT POUR ) "
		& PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) )
	        );
    end if;

    TACHES.CODE_TYPE_ACCES( TYPE_NAME );								--| tasking E4 : maitre d'un type acces a des taches

  end	  CODE_TYPE_DECL;
	--==============--


			---------------------
  procedure		CODE_ENUMERATION_DECL	( TYPE_DECL :TREE )
  is			---------------------

    TYPE_ID	: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    BASE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
    MAX_REP	: INTEGER		:= INTEGER'FIRST;
    MIN_REP	: INTEGER		:= INTEGER'LAST;

		-------------------
    procedure	CODE_ENUM_LITERAL_S		( ENUM_LITERAL_S :TREE )
    is
      ENUM_LITERAL_SEQ	: SEQ_TYPE	:= LIST ( ENUM_LITERAL_S );
      ENUM_LITERAL_ID	: TREE;
      LAST_LITERAL		: TREE;

      function	IMAGE_DE_TABLE	( S :STRING )	return STRING			--| lot 61 : les caracteres non graphiques
      is									--| de STANDARD s'appellent _nul, _soh... ;
      begin									--| leur image est NUL, SOH (LRM 3.5.5,
        if  S'LENGTH > 1  and then  S( S'FIRST ) = '_'  then			--| C.1) : un identificateur Ada ne
	return  S( S'FIRST + 1 .. S'LAST );					--| commence jamais par '_'
        end if;
        return  S;
      end	IMAGE_DE_TABLE;

    begin
      while  not IS_EMPTY( ENUM_LITERAL_SEQ )  loop
        POP( ENUM_LITERAL_SEQ, ENUM_LITERAL_ID );
        declare
	ENUM_ID_STR	:constant STRING	:= IMAGE_DE_TABLE( PRINT_NAME( D( LX_SYMREP, ENUM_LITERAL_ID ) ) );
	REP		: INTEGER		:= DI( SM_POS, ENUM_LITERAL_ID );
        begin
	if  MIN_REP > REP  then MIN_REP := REP; end if;
	if  MAX_REP < REP  then MAX_REP := REP; end if;
	if  ENUM_ID_STR /= "'""'"								--| lot 108 : REP mod 256 (octet) ; le
	then  PUT_LINE( "db" & INTEGER'IMAGE( REP mod 256 ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", """ & ENUM_ID_STR & """" );
	else  PUT_LINE( "db" & INTEGER'IMAGE( REP mod 256 ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", ""'""""'""" );
	end if;										--| runtime compte les positions (c35106a)
        end;
        LAST_LITERAL := ENUM_LITERAL_ID;
      end loop;
      DI( CD_LAST, ENUM_LITERAL_S, DI ( SM_POS, LAST_LITERAL ) );

  end	CODE_ENUM_LITERAL_S;
	-------------------

  begin
    DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  TYPE_SPEC, TRUE );

    if  BASE /= TREE_VOID  and then  BASE /= TYPE_SPEC  and then  BASE.TY = DN_ENUMERATION  then
			--| Enumeration DERIVEE CONTRAINTE (TYPE T IS NEW P RANGE A .. B, ou NEW S,
			--| S sous-type contraint) : SM_TYPE_SPEC (T) est un SOUS-TYPE de la base
			--| derivee anonyme, qui porte aussi le nom T.  La table des litteraux va
			--| dans _T__base (TYPE_INFO_STR de la base) ; _T est un patron de sous-type
			--| (FST, LST elaborees, PARENT__u) -- note conception_derives_contraints.
      DI( CD_LEVEL,    BASE, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, BASE, TRUE );
      declare
        BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE );				-- _T__base
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        SIZE_CHAR	: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        RNG		: TREE		:= D( SM_RANGE, TYPE_SPEC );
      begin
        PUT_LINE( BASE_STR & " = '" & BASE_STR & "'" );
        PUT_LINE( "namespace " & BASE_STR );
        PUT_LINE( "VAR use__info, " & CODI.T_ADR );
        PUT_LINE( "BEGIN_BLOC_DEF" );
        CODE_ENUM_LITERAL_S( D( SM_LITERAL_S, BASE ) );
        PUT_LINE( "END_BLOC_DEF " & IMAGE( DI( CD_IMPL_SIZE, BASE ) )
			& ',' & INTEGER'IMAGE( MIN_REP ) & ',' & INTEGER'IMAGE( MAX_REP ) );
        PUT_LINE( tab & "LCA" & tab & "SIZ" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "end namespace");

        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );					-- _T : patron de sous-type
        PUT_LINE( "namespace " & TYPE_STR );						-- (meme forme qu'ENUMERATION_SUBTYPE)
        PUT_LINE( "VAR use__info, " & CODI.T_ADR );
        PUT_LINE( "VAR SIZ__, D" );
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "VAR FST, D" );								--| lot 29 : disposition
        PUT_LINE( "VAR LST, D" );								--| d'ENUMERATION_SUBTYPE
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, BASE ) ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", LST" );
        PUT_LINE( "VAR IMAGES__d, " & CODI.T_ADR );
        PUT_LINE( "VAR IMAGES__i, " & CODI.T_ADR );
        PUT_LINE( "VAR PARENT__u, " & CODI.T_ADR );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & BASE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  " & CODI.OFS_IMAGES );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__d" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  " & CODI.OFS_IMAGES_INFO );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__i" );
        PUT_LINE( "end namespace" );
      end;
      CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, TYPE_SPEC, TYPE_STR );					--| lot 92 (c34011b)
      return;
    end if;

    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_STR & " ENUMERATION TYPE INFO" ); end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );
    PUT_LINE( "VAR use__info, " & CODI.T_ADR );

    PUT_LINE( "BEGIN_BLOC_DEF" );
    CODE_ENUM_LITERAL_S( D( SM_LITERAL_S, TYPE_SPEC ) );
    PUT_LINE( "END_BLOC_DEF " & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) )
			& ',' & INTEGER'IMAGE( MIN_REP ) & ',' & INTEGER'IMAGE( MAX_REP ) );

    if  CODI.DEBUG  then PUT( ASCII.HT & "; SIZ en bits !" ); end if;
    NEW_LINE;

    PUT_LINE( tab & "LCA" & tab & "SIZ" );								-- SIZ defini par END_BLOC_DEF
    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", use__info" );

    PUT_LINE( "end namespace");

  end	CODE_ENUMERATION_DECL;
	---------------------


			--------------------------
  procedure		CONTROLE_DERIVE_INTERVALLE	( TYPE_DECL, SPEC :TREE;  NOM :STRING )
  is			--------------------------
	--| Lots 91, 92 (LRM 3.4, 3.3.2) : TYPE T IS NEW S RANGE L .. R -- l'intervalle,
	--| range dans NOM.FST / NOM.LST, doit etre compatible avec S : entier (c35003a/b),
	--| enumeration, flottant, fixe (c34011b).
  begin
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_DERIVED_DEF  and then  CODI.CHECKS_ENABLED  then		--| lot 91 (LRM 3.4, 3.3.2) : NEW T
      declare											--| RANGE L .. R -- compatible avec T
        IND	: TREE	:= D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );			--| (c35003a/b)
        MARQUE	: TREE;
      begin
        if  IND /= TREE_VOID  and then  IND.TY = DN_SUBTYPE_INDICATION
	and then  D( AS_CONSTRAINT, IND ) /= TREE_VOID
	and then  ( D( AS_CONSTRAINT, IND ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, IND ).TY = DN_RANGE_ATTRIBUTE )
        then
	MARQUE := D( AS_NAME, IND );
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	  and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	then
	  CODE_COMPATIBILITE_INTERVALLE( SPEC, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	end if;
        end if;
      end;
    end if;
  end	CONTROLE_DERIVE_INTERVALLE;
	--------------------------


			-----------------
  procedure		CODE_INTEGER_DECL		( TYPE_DECL :TREE )
  is			-----------------

    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    INTEGER_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    INT_RANGE		: TREE		:= D( SM_RANGE, INTEGER_SPEC );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR		: CHARACTER;

		-----------
    function	PARENT_DU_DERIVE	return TREE
    is		-----------
      NOM	: TREE;
    begin
      if  D( AS_TYPE_DEF, TYPE_DECL ).TY /= DN_DERIVED_DEF  then
        return  TREE_VOID;
      end if;
      NOM := D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
      if  NOM.TY = DN_SUBTYPE_INDICATION  then
        NOM := D( AS_NAME, NOM );
      end if;
      if  NOM.TY = DN_SELECTED  then
        NOM := D( AS_DESIGNATOR, NOM );
      end if;
      return  D( SM_DEFN, NOM );
    end	PARENT_DU_DERIVE;
	----------------

		-----------
    procedure	BORNE	( IS_LAST :BOOLEAN )
    is		-----------
	--| Lot 94 (LRM 3.4, 12.3, cc1227a) : TYPE D IS NEW FORM, FORM formel generique
	--| (RANGE <>) : la copie de l'instance n'a pas d'intervalle -- celui du sous-type
	--| parent FORM, lu dans son patron (SUBTYPE FORM IS <actuel> de l'instance).
      PARENT	: TREE;
      SPEC	: TREE;
      NIV	: INTEGER;
    begin
      if  INT_RANGE /= TREE_VOID  and then  INT_RANGE.TY = DN_RANGE  then
        if  IS_LAST  then
	EXPRESSIONS.CODE_EXP( D( AS_EXP2, INT_RANGE ) );
        else
	EXPRESSIONS.CODE_EXP( D( AS_EXP1, INT_RANGE ) );
        end if;
        return;
      end if;
      PARENT := PARENT_DU_DERIVE;
      if  PARENT = TREE_VOID  then
        CODI.TROU( "CODE_INTEGER_DECL type entier sans intervalle", TYPE_DECL );
        return;
      end if;
      SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT ) );
      NIV := DI( CD_LEVEL, SPEC );
      if  D( XD_SOURCE_NAME, SPEC ) /= PARENT  and then  NIVEAU_SOUS_TYPE( PARENT ) >= 0  then
        NIV := NIVEAU_SOUS_TYPE( PARENT );
      end if;
      PUT( tab & OPER_LOAD_STR( SPEC ) & tab & IMAGE( NIV ) & ", " );
      if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, PARENT ).TY = DN_PACKAGE_ID
        or else  CODI.DANS_PAQUETAGE
      then
        REGIONS_PATH( PARENT );
      end if;
      PUT( '_' & PRINT_NAME( D( LX_SYMREP, PARENT ) ) & '.' );
      if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;
    end	BORNE;
	-----

  begin
    if  ( INT_RANGE = TREE_VOID  or else  INT_RANGE.TY /= DN_RANGE )				--| lot 94 : derive d'un formel, copie
      and then  PARENT_DU_DERIVE /= TREE_VOID						--| d'instance -- representation de
    then										--| l'actuel (LRM 3.4, 12.3)
      declare
        P_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT_DU_DERIVE ) );
        P_BASE	: TREE	:= D( SM_BASE_TYPE, P_SPEC );
      begin
        if  P_BASE /= TREE_VOID  and then  D( CD_IMPL_SIZE, P_BASE ) /= TREE_VOID  then
	DI( CD_IMPL_SIZE, D( SM_BASE_TYPE, INTEGER_SPEC ), DI( CD_IMPL_SIZE, P_BASE ) );
	DI( CD_IMPL_SIZE, INTEGER_SPEC, DI( CD_IMPL_SIZE, P_BASE ) );
        end if;
      end;
    end if;
    SIZE_CHAR := OPER_SIZ_CHAR( INTEGER_SPEC );
    DI( CD_LEVEL,	  INTEGER_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DI( CD_LEVEL,	  D( SM_BASE_TYPE, INTEGER_SPEC ), INTEGER( CODI.CUR_LEVEL  ) );
    DB( CD_COMPILED,  INTEGER_SPEC, TRUE );

    if  CODI.DEBUG  then  NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_STR & " TYPE RANGE INFO" ); end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron SIZ__
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut patron sur SIZ__
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );

    PUT_LINE( "VAR FST, " & SIZE_CHAR );
    PUT_LINE( "VAR LST, " & SIZE_CHAR );

    PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, INTEGER_SPEC ) ) );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron

    BORNE( IS_LAST => FALSE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

    BORNE( IS_LAST => TRUE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "end namespace" );

    if  ( INT_RANGE = TREE_VOID  or else  INT_RANGE.TY /= DN_RANGE )				--| lot 94 : les lecteurs de SM_RANGE
      and then  PARENT_DU_DERIVE /= TREE_VOID						--| (bornes statiques, sinon patron) :
    then										--| intervalle de l'actuel
      declare
        P_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PARENT_DU_DERIVE ) );
        BASE	: TREE	:= D( SM_BASE_TYPE, INTEGER_SPEC );
      begin
        D( SM_RANGE, INTEGER_SPEC, D( SM_RANGE, P_SPEC ) );
        if  BASE /= TREE_VOID  and then  BASE /= INTEGER_SPEC
	and then  ( D( SM_RANGE, BASE ) = TREE_VOID  or else  D( SM_RANGE, BASE ).TY /= DN_RANGE )
	and then  D( SM_BASE_TYPE, P_SPEC ) /= TREE_VOID
        then
	D( SM_RANGE, BASE, D( SM_RANGE, D( SM_BASE_TYPE, P_SPEC ) ) );
        end if;
      end;
    end if;

    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, INTEGER_SPEC, TYPE_STR );					--| lot 91 (c35003a/b)

  end	CODE_INTEGER_DECL;
	-----------------


		--------------------
  procedure	EMIT_FIXED_TYPE_INFO	( SUBTYPE_STR, LVL_STR :STRING; TYPE_SPEC :TREE )
  is
    SIZE_CHAR	: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
    SMALL_VAL	: TREE		:= D( CD_IMPL_SMALL, TYPE_SPEC );	-- herite du parent tel quel (dump F-1)
    FIXED_RANGE	: TREE		:= D( SM_RANGE, TYPE_SPEC );		-- contrainte pliee du subtype_indication
    EXP_FST	: TREE		:= D( AS_EXP1, FIXED_RANGE );
    EXP_LST	: TREE		:= D( AS_EXP2, FIXED_RANGE );
			----------------
    procedure		EMIT_TERME_SMALL	( S :STRING )
    is			----------------
	--| Lot 42 : numerateur ou denominateur du small. 2**63 (small 2**-63, SYSTEM.FINE_DELTA)
	--| ne tient pas en LI signe : on emet son motif de 64 bits, -2**63. Seuls les generiques
	--| (FIXED_USE_INFO) lisent ces champs, et ne savent pas encore traiter ce cas.
      use ENTIERS_EXACTS;
      V		: ENTIER_EXACT	:= LIRE( S );
    begin
      if  TIENT_64( V )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( V ) );
      elsif  EGAL( V, OPPOSE( EXACT( LONG_INTEGER'FIRST ) ) )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( LONG_INTEGER'FIRST ) ) );		--| 2**63 : motif non signe
      else											--| lot 105 : small sous 2**(-64) (delta
        PUT_LINE( "; small hors de 64 bits : terme inconnu des generiques (" & S & ")" );	--| tres fin, bornes tres petites,
        PUT_LINE( tab & "LI" & tab & "0" );							--| c35a03c) : les attributs sont plies
      end if;											--| par le frontal, aucun generique ne lit
    end	EMIT_TERME_SMALL;
	----------------

			-----
    procedure		BORNE		( EXP :TREE )
    is			-----
	--| Lot 67 : borne statique -> representant exact ; borne dynamique
	--| (SUBTYPE SFX IS FIX RANGE FIX (I) .. 3.0, cc3407b) : evaluee, sa
	--| valeur est deja le representant dans le type.
      VALEUR	: TREE	:= EXPRESSIONS.VALEUR_FIXE_STATIQUE( EXP, TYPE_SPEC );
    begin
      if  VALEUR = TREE_VOID  then
        EXPRESSIONS.CODE_EXP( EXP );
      elsif  SIZE_CHAR = 'B'  or else  SIZE_CHAR = 'W'  or else  SIZE_CHAR = 'D'  then			--| lot 106 : champ etroit (clause SIZE,
        declare											--| cd2a52e : 0.0 .. 8.0, small 1/16,
	use ENTIERS_EXACTS;									--| 7 bits) : une borne a un small
	SMALL	: constant TREE	:= D( CD_IMPL_SMALL, TYPE_SPEC );				--| au-dela du champ (128 en octet)
	REP	: ENTIER_EXACT;								--| est le dernier nombre modele
	BITS	: INTEGER		:= 32;							--| (LRM 3.5.9)
	MAXI	: LONG_INTEGER;
        begin
	if  SIZE_CHAR = 'B'  then  BITS := 8;  elsif  SIZE_CHAR = 'W'  then  BITS := 16;  end if;
	MAXI := 2 ** ( BITS - 1 ) - 1;
	REP := QUOTIENT( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, VALEUR ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		     PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, VALEUR ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) ) );
	if  TIENT_64( REP )  and then  VALEUR_64( REP ) = MAXI + 1  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MAXI ) );
	elsif  TIENT_64( REP )  and then  VALEUR_64( REP ) = - MAXI - 2  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( - MAXI - 1 ) );
	else
	  EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
	end if;
        exception
	when TROP_GRAND =>
	  EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
        end;
      else
        EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
      end if;
    end	BORNE;
	-----

  begin
	-- Bornes = SM_VALUE rationnels en unites du type (piege 71),
	-- scalees par la formule unique. Pas de PARENT__u : layout
	-- strictement identique a CODE_FIXED_DECL (SIZ, FST, LST, NUMER, DENOM).
    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & SUBTYPE_STR & " FIXED SUBTYPE INFO" ); end if;

    PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
    PUT_LINE( "namespace " & SUBTYPE_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );

    PUT_LINE( "VAR FST, " & SIZE_CHAR );
    PUT_LINE( "VAR LST, " & SIZE_CHAR );
    BORNE( EXP_FST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
    BORNE( EXP_LST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "VAR NUMER, " & CODI.T_MOT );
    PUT_LINE( "VAR DENOM, " & CODI.T_MOT );
    EMIT_TERME_SMALL( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", NUMER" );
    EMIT_TERME_SMALL( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
    PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", DENOM" );

    PUT_LINE( "end namespace" );

  end	EMIT_FIXED_TYPE_INFO;
	--------------------


			---------------
  procedure		CODE_FIXED_DECL		( TYPE_DECL :TREE )
  is			---------------

    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    FIXED_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

  begin
    DI( CD_LEVEL,	  FIXED_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  FIXED_SPEC, TRUE );

    EMIT_FIXED_TYPE_INFO( TYPE_STR, LVL_STR, FIXED_SPEC );
    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, FIXED_SPEC, TYPE_STR );					--| lot 92 (c34011b)

  end	CODE_FIXED_DECL;
	---------------


			---------------------
  procedure		EMIT_FLOAT_MODEL_INFO	( LVL_STR :STRING; TYPE_SPEC :TREE )
  is			---------------------
	--| Suite du bloc d'info flottant, apres LST : les grandeurs entieres du MODELE (LRM 3.5.7, 3.5.8),
	--| calculees a la compilation (UTILS.MODELE_FLOTTANT) ; NB_DIGITS car DIGITS est reserve.  Un corps generique PARTAGE en deduit les
	--| attributs d'un formel DIGITS <> par T__u (CODE_ATTRIBUTE, STANDARD._FLOAT_USE_INFO).
	--| Disposition identique a FLOAT_USE_INFO de _standrd.adb : SIZ, FST, LST, puis ces cinq entiers.

			----
    procedure		CHMP		( NOM :STRING; QUOI :CHARACTER )
    is			----
    begin
      PUT_LINE( "VAR " & NOM & ", D" );
      PUT_LINE( tab & "LI" & tab & IMAGE( MODELE_FLOTTANT( TYPE_SPEC, QUOI ) ) );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & NOM );
    end	CHMP;
	----

  begin
    CHMP( "NB_DIGITS",	   'D' );
    CHMP( "MANTISSA",	   'B' );
    CHMP( "SAFE_EMAX",	   'S' );
    CHMP( "BASE_DIGITS",   'd' );
    CHMP( "BASE_MANTISSA", 'b' );
  end	EMIT_FLOAT_MODEL_INFO;
	---------------------


			--------------------
  procedure		CODE_BORNE_FLOTTANTE	( EXP, CIBLE :TREE )
  is			--------------------
	--| Lot 93 (LRM 3.5.7, c35704a/d) : borne L ou R d'une contrainte flottante -- de
	--| n'importe quel type reel ; une borne FIXE est convertie dans le flottant (valeur
	--| statique exacte, sinon representant * small a l'execution).
    T	: TREE	:= TREE_VOID;
    V	: TREE;
  begin
    if  EXP /= TREE_VOID  and then  EXP.TY in CLASS_EXP  then
      T := D( SM_EXP_TYPE, EXP );
    end if;
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_FIXED  then
      EXPRESSIONS.CODE_EXP( EXP );
      return;
    end if;
    V := CODI.VALEUR_OU_VIDE( EXP );
    if  V /= TREE_VOID  then
      EXPRESSIONS.CODE_VALEUR_STATIQUE( V, CIBLE );
      return;
    end if;
    EXPRESSIONS.CODE_EXP( EXP );
    PUT_LINE( tab & "CVTIF" );
    if  PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) /= " 1"  and then  PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) /= "1"  then
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) );
      PUT_LINE( tab & "CVTIF" );
      PUT_LINE( tab & "FMUL" );
    end if;
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, D( CD_IMPL_SMALL, T ) ) ) );
    PUT_LINE( tab & "CVTIF" );
    PUT_LINE( tab & "FDIV" );
  end	CODE_BORNE_FLOTTANTE;
	--------------------

			---------------
  procedure		CODE_FLOAT_DECL		( TYPE_DECL :TREE )
  is			---------------

    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    FLOAT_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( FLOAT_SPEC );

  begin
    DI( CD_LEVEL,	  FLOAT_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  FLOAT_SPEC, TRUE );

    if  CODI.DEBUG  then  NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_STR & " FLOAT TYPE INFO" ); end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );

    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille du patron
    PUT_LINE( "VAR FST, " & CODI.T_MOT );
    PUT_LINE( "VAR LST, " & CODI.T_MOT );

    declare
      FLOAT_RANGE	: TREE		:= D( SM_RANGE, FLOAT_SPEC );
      EXP_FST	: TREE		:= D( AS_EXP1, FLOAT_RANGE );
      EXP_LST	: TREE		:= D( AS_EXP2, FLOAT_RANGE );
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    begin
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de ptron
      PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );

      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( CD_IMPL_SIZE, FLOAT_SPEC ) ) );
      CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille de patron

      CODE_BORNE_FLOTTANTE( EXP_FST, FLOAT_SPEC );							--| lot 93 : borne fixe convertie
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", FST" );

      CODE_BORNE_FLOTTANTE( EXP_LST, FLOAT_SPEC );
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", LST" );

      EMIT_FLOAT_MODEL_INFO( LVL_STR, FLOAT_SPEC );						-- DIGITS .. BASE_MANTISSA
    end;

    PUT_LINE( "end namespace" );
    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, FLOAT_SPEC, TYPE_STR );					--| lot 92 (c34011b)

  end	CODE_FLOAT_DECL;
	---------------


			--------------
  procedure		GABARIT_ET_PAS		( COMP_TYPE :TREE )
  is			--------------
	-- Lot 27, sorti au lot 54 : composant record DYNAMIQUE (option B) d'un type tableau.
	-- Declare la cellule _GABARIT du patron (espace de nom courant) et laisse au sommet
	-- le PAS en bits, taille d'un objet composant auto-relatif :
	--   contraint : GABARIT fabrique ici, avec le type (contrainte elaboree et
	--     controlee maintenant, LRM 3.6.1, 3.7.2) ; chaque objet tableau en recopie un
	--     par composant ; pas = son __TAILLE ;
	--   non contraint (discriminants par defaut, composants mutables) : pas = taille
	--     MAXIMALE, sans controle ; le gabarit aux defauts est fabrique, et controle, a
	--     chaque creation d'objet (_GABARIT = 0).
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    E_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
    E_BASE	: TREE		:= E_TYPE;
  begin
    PUT_LINE( "VAR _GABARIT, " & CODI.T_ADR );
    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
      E_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
    end if;
    if  E_TYPE.TY = DN_CONSTRAINED_RECORD  then
      DECLARATIONS.CODE_OBJET_DYNAMIQUE( E_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, E_TYPE ) ),
				 SUR_LE_TAS => FALSE, INITIALISER => TRUE );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );
      PUT( tab & "LID" & tab & LVL_STR & ", _GABARIT, " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
      PUT_LINE( CODI.TYPE_INFO_STR( E_BASE ) & ".__TAILLE" );
    else
      declare
        MAX	:constant STRING	:= "__PAS" & CODI.NEW_LABEL;
      begin
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );					--| pas de gabarit au type
        DECLARATIONS.CODE_TAILLE_MAX( E_BASE, MAX );
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX );
      end;
    end if;
    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
    PUT_LINE( tab & "MUL" );									-- octets -> bits
  end	GABARIT_ET_PAS;
	--------------


		-----------------------------
  procedure		CODE_UNCONSTRAINED_ARRAY_DECL		( TYPE_DECL :TREE;  MARQUER :BOOLEAN := TRUE )
  is			-----------------------------

    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_ID_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    INDEX_SUBTYPE_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, TYPE_SPEC ) );
    DIM_NBR		: NATURAL		:= 1;
    TOTAL_DIMS		: NATURAL		:= 0;
    LVL			: LEVEL_NUM	renames CODI.CUR_LEVEL;
    LVL_STR		:constant STRING	:= IMAGE( LVL );

		---------------
    procedure	USEINFO_OFFSETS	( IDX_TYPE_LIST :in out SEQ_TYPE )
    is		---------------
      IDX_TYPE		: TREE;
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR );
    begin
      POP( IDX_TYPE_LIST, IDX_TYPE );

      declare
        IDX_TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, IDX_TYPE );
        IDX_TYPE_NAME	: TREE		:= NOM_SIMPLE( D( AS_NAME, IDX_TYPE ) );		--| lot 93 : STANDARD.INTEGER RANGE <>
        IDX_TYPE_DEFN	: TREE		:= D( SM_DEFN, IDX_TYPE_NAME );

      begin
        TOTAL_DIMS := TOTAL_DIMS + 1;

        if  not IS_EMPTY( IDX_TYPE_LIST )  then								-- Encore des dimensions
	DIM_NBR := DIM_NBR + 1;
	USEINFO_OFFSETS( IDX_TYPE_LIST );

	PUT_LINE( "SIZ_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "FST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "LST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );

        else											-- Fini de parcourir les dimensions
	PUT_LINE( "COMP_SIZ = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "FST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "LST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );

        end if;

      end;
    end	USEINFO_OFFSETS;
	---------------

  begin
    if  MARQUER  then										--| FALSE : sous-type sans contrainte, noeud
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );				--| PARTAGE avec le type de base
      DB( CD_COMPILED,  TYPE_SPEC, TRUE );
      DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_COMP_TYPE, TYPE_SPEC ), ANONYME_SEUL => TRUE );	--| lot 87 : composant record contraint
    end if;											--| (LRM 3.6, 3.7.2 ; c37211a)
    if  SUFFIXE_PORTEUR( D( SM_COMP_TYPE, TYPE_SPEC ) ) = "__comp"  then				--| lot 82 : sous-type composant ANONYME
      DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( D( SM_COMP_TYPE, TYPE_SPEC ) ),		--| (ARRAY (...) OF STRING (F .. 5)) :
				D( SM_COMP_TYPE, TYPE_SPEC ) );					--| _T__comp, elabore avec le type
    end if;

    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_ID_STR & " UNCONSTRAINED ARRAY SUBTYPE INFO" ); end if;
    PUT_LINE( TYPE_ID_STR & " = '" & TYPE_ID_STR & "'" );
    PUT_LINE( "namespace " & TYPE_ID_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de patron
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & '1' );
    PUT_LINE( tab & "NEG" );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- SIZ=-1 UNCONSTRAINED
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then						--| lot 54 (c52008b) : composants records
      GABARIT_ET_PAS( D( SM_COMP_TYPE, TYPE_SPEC ) );							--| dynamiques -- gabarit et pas fabriques
      PUT_LINE( "VAR _PAS, D" );									--| une fois, avec le type (lot 27), pour
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", _PAS" );							--| les sous-types contraints anonymes
    end if;												--| (composant dynamique d'un record)

    PUT( "  virtual at 4" );										-- Commence apres SIZ
    if  CODI.DEBUG  then  PUT_LINE( tab50 & "; use info offsets pour acces sur array contraint" ); end if;
    NEW_LINE;

    USEINFO_OFFSETS( INDEX_SUBTYPE_S );

    PUT_LINE( "  end virtual" );									-- Commence apres SIZ

    PUT_LINE( "end namespace" );

  end	CODE_UNCONSTRAINED_ARRAY_DECL;
	-----------------------------


		------------------
    procedure	STATIC_BOUND_VALUE  ( BOUND :TREE;  VAL :out INTEGER;  OK :out BOOLEAN )
    is		------------------
	-- Valeur statique d'une borne discrete. Piege n 95a AMENDE : le
	-- test de propriete (valeur statique presente) ne vaut que la ou
	-- la LECTURE est licite -- l'espece fixe son jeu d'attributs
	-- (diana.idl) et D est stricte. D'ou : case sur l'espece, chaque
	-- D(...) couvert. En particulier used_name_id / used_op ne portent
	-- PAS sm_value : on passe par sm_defn.

      DEFN	: TREE;
      TROUVE	: BOOLEAN;										--| LOT 98 : OK EST OUT, NON LU (LRM 6.2)

		-------------
      procedure	LIRE_SM_VALUE	( N :TREE;  V :out INTEGER;  FOUND :out BOOLEAN )
      is 		-------------
	-- Prerequis : l'espece de N porte sm_value.
	SV : TREE := D( SM_VALUE, N );
      begin
	if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	  V := DI( SM_VALUE, N );			FOUND := TRUE;
	elsif  SV.TY = DN_NUM_VAL  then
	  V := INTEGER'VALUE( PRINT_NUM( SV ) );	FOUND := TRUE;
	else
	  V := 0;				FOUND := FALSE;
	end if;

      end LIRE_SM_VALUE;
	-------------


		--------------
      procedure	FOLD_BLTN_CALL	( FC :TREE;  V :out INTEGER;  FOUND :out BOOLEAN )
      is  	--------------
	-- Pliage minimal des operateurs PREDEFINIS entiers +, -, *
	-- (binaires et unaires) a operandes statiques : couvre les
	-- idiomes N-1, N+1, 2*N des bornes. La place DURABLE de ce
	-- pliage est SEM (LRM 4.9 : sm_value sur toute expression
	-- statique) ; ceci est le filet expander -- dette sem a solder.
	NAME	: TREE	:= D( AS_NAME, FC );
	DEFN	: TREE;
	PRM_S	: SEQ_TYPE;
	P1, P2	: TREE;
	V1, V2	: INTEGER;
	OK1, OK2  : BOOLEAN;
      begin
	V := 0;  FOUND := FALSE;

	if  NAME.TY /= DN_USED_OP  and then  NAME.TY /= DN_USED_NAME_ID  then
	  return;
	end if;
	DEFN := D( SM_DEFN, NAME );
	if  DEFN.TY /= DN_BLTN_OPERATOR_ID  then							-- jamais un "-" UTILISATEUR (meme garde que F-D)
	  return;
	end if;

	declare
	  OP : constant STRING := PRINT_NAME( D( LX_SYMREP, DEFN ) );
	begin
	  PRM_S := LIST( D( SM_NORMALIZED_PARAM_S, FC ) );
	  POP( PRM_S, P1 );
	  STATIC_BOUND_VALUE( P1, V1, OK1 );
	  if  not OK1  then  return;  end if;

	  if  IS_EMPTY( PRM_S )  then									-- unaire
	    if	OP = """-"""  then  V := -V1;  FOUND := TRUE;
	    elsif OP = """+"""  then  V :=  V1;  FOUND := TRUE;
	    end if;
	    return;
	  end if;

	  POP( PRM_S, P2 );
	  STATIC_BOUND_VALUE( P2, V2, OK2 );
	  if  not OK2  then  return;  end if;

	  if    OP = """+"""  then  V := V1 + V2;  FOUND := TRUE;
	  elsif OP = """-"""  then  V := V1 - V2;  FOUND := TRUE;
	  elsif OP = """*"""  then  V := V1 * V2;  FOUND := TRUE;
	  end if;						-- "/" exclu : troncature a valider avant
	end;

      end	FOLD_BLTN_CALL;
	--------------

    begin
      VAL := 0;
      OK  := FALSE;

      case  BOUND.TY  is

      when  DN_NUMERIC_LITERAL  |  DN_CONVERSION  |  DN_PARENTHESIZED  |  DN_FUNCTION_CALL =>			-- especes portant sm_value
	LIRE_SM_VALUE( BOUND, VAL, TROUVE );
	OK := TROUVE;
	if  TROUVE  then  return;  end if;

	if  BOUND.TY = DN_CONVERSION  or else  BOUND.TY = DN_PARENTHESIZED  then
	  STATIC_BOUND_VALUE( D( AS_EXP, BOUND ), VAL, OK );						-- conversion entiere statique :
												-- valeur inchangee (LRM 4.6)
	elsif  BOUND.TY = DN_FUNCTION_CALL  then
	  FOLD_BLTN_CALL( BOUND, VAL, OK );
	end if;

      when  DN_USED_NAME_ID | DN_USED_OP								-- PAS de sm_value ici : via sm_defn
	| DN_USED_OBJECT_ID | DN_USED_CHAR  =>								-- USED_OBJECT : sm_defn ET sm_value

	if  BOUND.TY in CLASS_USED_OBJECT  then								-- eux seuls portent sm_value
	  LIRE_SM_VALUE( BOUND, VAL, TROUVE );
	  OK := TROUVE;
	  if  TROUVE  then  return;  end if;
	end if;

	DEFN := D( SM_DEFN, BOUND );
	if  DEFN.TY = DN_ENUMERATION_ID  or else  DEFN.TY = DN_CHARACTER_ID  then
	  VAL := DI( SM_POS, DEFN );  OK := TRUE;
	elsif  DEFN.TY = DN_NUMBER_ID  then
	  STATIC_BOUND_VALUE( D( SM_INIT_EXP, DEFN ), VAL, OK );						-- nombre nomme (LRM 3.2.2)
	end if;

      when  DN_ENUMERATION_ID  |  DN_CHARACTER_ID  =>							-- borne = litteral DEFINISSANT
	VAL := DI( SM_POS, BOUND );
	OK := TRUE;

      when  others  =>
	null;											-- INTENTIONNEL : borne reellement dynamique : OK = FALSE
      end case;

    end	STATIC_BOUND_VALUE;
	------------------


			--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^--
  procedure		  PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC	( TYPE_SPEC :TREE; CONSTRAINT :TREE := TREE_VOID )
  is			---------------------------------------

    DIM_NBR		: NATURAL			:= 0;
    LVL			: LEVEL_NUM		renames CODI.CUR_LEVEL;
    LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
    TOTAL_ELEMENTS		: NATURAL;

    BASE_TYPE		: TREE			:= D( SM_BASE_TYPE, TYPE_SPEC );
    COMP_TYPE		: TREE			:= D( SM_COMP_TYPE, BASE_TYPE );
  begin
    COMP_TYPE := CODI.VUE_COMPLETE( COMP_TYPE );							--| lot 81 : aussi composant d'un type
												--| d'abord incomplet (c38005a)
    declare
      COMP_SIZE_TREE	: TREE			:= TREE_VOID;
      IS_STATIC		: BOOLEAN			:= COMP_SIZE_TREE /= TREE_VOID;
      ARRAY_STATIC_SIZE	: NATURAL			:= 0;

      function  TYPE_SIZE_BITS	( T :TREE )	return NATURAL;

		---------------------------
      function	CONSTRAINED_ARRAY_SIZE_BITS		( ARR :TREE )	return NATURAL
      is		---------------------------
        ARR_SPEC		: TREE		:= CODI.FULL_TYPE_VIEW( ARR );
        BASE_TYPE		: TREE;
        ELEM_TYPE		: TREE;
        IDX_S		: SEQ_TYPE;
        IDX_TYPE		: TREE;
        IDX_SPEC		: TREE;
        IDX_RANGE		: TREE;
        LO, HI		: INTEGER;
        LO_OK, HI_OK	: BOOLEAN;
        TOTAL		: NATURAL;

      begin
        if  ARR_SPEC = TREE_VOID  or else  ARR_SPEC = TREE_NIL
          or else  ARR_SPEC.TY /= DN_CONSTRAINED_ARRAY
        then
	TROU( "CONSTRAINED_ARRAY_SIZE_BITS erreur spec", ARR_SPEC );
          return  0;
        end if;

        if  D( CD_IMPL_SIZE, ARR_SPEC ) /= TREE_VOID
          and then D( CD_IMPL_SIZE, ARR_SPEC ) /= TREE_NIL
          and then DI( CD_IMPL_SIZE, ARR_SPEC ) > 0

        then
          return NATURAL( DI( CD_IMPL_SIZE, ARR_SPEC ) );
        end if;

        BASE_TYPE := D( SM_BASE_TYPE, ARR_SPEC );
        ELEM_TYPE := D( SM_COMP_TYPE, BASE_TYPE );

        TOTAL := TYPE_SIZE_BITS( ELEM_TYPE );

        if  TOTAL = 0  then
          return  0;
        end if;

        IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, ARR_SPEC ) );
        while  not IS_EMPTY( IDX_S )  loop
          POP( IDX_S, IDX_TYPE );
          IDX_SPEC := CODI.FULL_TYPE_VIEW( IDX_TYPE );
          IDX_RANGE := D( SM_RANGE, IDX_SPEC );

          if  IDX_RANGE = TREE_VOID  or else  IDX_RANGE = TREE_NIL  or else  IDX_RANGE.TY /= DN_RANGE
          then return  0;
          end if;

          STATIC_BOUND_VALUE( D( AS_EXP1, IDX_RANGE ), LO, LO_OK );
          STATIC_BOUND_VALUE( D( AS_EXP2, IDX_RANGE ), HI, HI_OK );

          if  not ( LO_OK and HI_OK )  or else  HI < LO  then
            return  0;
          end if;

          TOTAL := TOTAL * NATURAL( HI - LO + 1 );
        end loop;

        DI( CD_IMPL_SIZE, ARR_SPEC, INTEGER( TOTAL ) );
        return  TOTAL;

      end	CONSTRAINED_ARRAY_SIZE_BITS;
	---------------------------


		--------------
      function	TYPE_SIZE_BITS ( T :TREE )	return NATURAL
      is		--------------

        TS	: TREE		:= CODI.FULL_TYPE_VIEW( T );
        RAW	: INTEGER;

      begin
        if  CODI.EST_ACCES( TS )  or else  TS.TY = DN_FLOAT  then
          return  CODI.ADDR_SIZE * CODI.STORAGE_UNIT;

        elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
          return  CONSTRAINED_ARRAY_SIZE_BITS( TS );

        elsif  TS.TY = DN_RECORD  or else  TS.TY = DN_CONSTRAINED_RECORD  then
          if  TS.TY = DN_CONSTRAINED_RECORD  then
            TS := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );					--| lot 78 : sous-type contraint d'un type
          end if;										--| prive (cc3407d)
          if  TS.TY /= DN_RECORD  then
            return  0;
          end if;
          if  CODI.EST_RECORD_DYNAMIQUE( TS )  then						--| lot 27 : pas de taille statique
            return  0;										--| (CD_IMPL_SIZE non pose)
          end if;

          RAW := DI( CD_IMPL_SIZE, TS );
          if  RAW = 0  then
            return  0;
          end if;

          return  NATURAL( ( ( RAW + CODI.STORAGE_UNIT - 1 )
                            / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT );

        else
          RAW := DI( CD_IMPL_SIZE, TS );
          return  NATURAL( ( ( RAW + CODI.STORAGE_UNIT - 1 )
                            / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT );
        end if;

      end	TYPE_SIZE_BITS;
	--------------


		--------------
      function	COMP_SIZE_BITS	return NATURAL
      is		--------------
      begin
        return TYPE_SIZE_BITS( COMP_TYPE );

      end COMP_SIZE_BITS;
	--------------


      -- Staticite d'une borne discrete pour le calcul de CD_IMPL_SIZE.
      -- Deliberement conservateur : on ne reconnait d'abord que les bornes
      -- que le code existant savait deja exploiter dans le chemin sans
      -- CONSTRAINT, c'est-a-dire les DN_NUMERIC_LITERAL avec SM_VALUE.
      -- Le code d'initialisation du descripteur reste dynamique et continue
      -- d'utiliser CODE_DISCRETE_RANGE_BOUND ; seule la decision de poser
      -- CD_IMPL_SIZE est modifiee.

		-----------------------
      function	IS_STATIC_INTEGER_BOUND	( EXP :TREE )	return BOOLEAN
      is		-----------------------
      begin
        return  EXP /= TREE_VOID  and then  EXP.TY = DN_NUMERIC_LITERAL;

      end	IS_STATIC_INTEGER_BOUND;
	-----------------------


		-------------------
      procedure	STATIC_RANGE_BOUNDS	( RNG :in  TREE; IS_STATIC :out BOOLEAN; LO, HI :out INTEGER )
      is		-------------------

        EXP1	: TREE	:= TREE_VOID;
        EXP2	: TREE	:= TREE_VOID;

      begin
        IS_STATIC := FALSE;
        LO := 0;
        HI := -1;

        if RNG /= TREE_VOID and then RNG.TY = DN_RANGE then
	EXP1 := D( AS_EXP1, RNG );
	EXP2 := D( AS_EXP2, RNG );

	if IS_STATIC_INTEGER_BOUND( EXP1 )
	  and then IS_STATIC_INTEGER_BOUND( EXP2 )
	then
	  LO := DI( SM_VALUE, EXP1 );
	  HI := DI( SM_VALUE, EXP2 );
	  IS_STATIC := TRUE;
	end if;
        end if;

      end	STATIC_RANGE_BOUNDS;
	-------------------


		-------------------------
      procedure	MULTIPLY_STATIC_DIMENSION	( LO, HI :in INTEGER )
      is		-------------------------
        LEN : NATURAL;
      begin
        if HI < LO then
	LEN := 0;
        else
	LEN := NATURAL( HI - LO + 1 );
        end if;

        ARRAY_STATIC_SIZE := LEN * ARRAY_STATIC_SIZE;

      end	MULTIPLY_STATIC_DIMENSION;
	-------------------------


		----------------------------
    procedure	COMPILE_ARRAY_TYPE_DIMENSION		( IDX_TYPE_LIST, RANGE_LIST :in out SEQ_TYPE;
						  HAS_RANGES :BOOLEAN )
    is		----------------------------

      IDX_TYPE		: TREE;
      SRC_RANGE		: TREE		:= TREE_VOID;
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR+1 );
      MA_DIM		:constant NATURAL	:= DIM_NBR + 1;					--| lot 87 : DIM_NBR avance dans la recursion

    begin
      POP( IDX_TYPE_LIST, IDX_TYPE );
      IDX_TYPE := CODI.VUE_COMPLETE( IDX_TYPE );						--| lot 81 : indice d'un type d'abord
      if  HAS_RANGES  then										--| incomplet (ARRAY (X2) OF X3, c38102a)
        POP( RANGE_LIST, SRC_RANGE );
      end if;
      DIM_NBR := DIM_NBR + 1;

      if  IS_EMPTY( IDX_TYPE_LIST )  then
        declare
	ELEMENT_SIZ		: NATURAL		:= COMP_SIZE_BITS;					-- TAILLE EN BITS
	ELEMENT_SIZ_STR		:constant STRING	:= IMAGE( ELEMENT_SIZ );				-- IMAGE DE TAILLE EN BITS
        begin
	ARRAY_STATIC_SIZE := ELEMENT_SIZ;
	PUT_LINE( "VAR _COMP_SIZ, D" );
	PUT_LINE( "VAR _FST_" & DIM_NBR_STR & ", D" );
	PUT_LINE( "VAR _LST_" & DIM_NBR_STR & ", D" );

	DECLARATIONS.CONTROLER_COMPATIBILITE( COMP_TYPE, ANONYME_SEUL => TRUE );			--| lot 49 : composant record contraint
												--| (LRM 3.6.1, 3.7.2) ; lot 87 : aussi
												--| dynamique ou de taille inconnue
												--| (valeurs seules)

	if  CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then
		-- Lot 27 : composant record DYNAMIQUE (option B).  Pas = taille d'un
		-- objet composant, auto-relatif, en bits ; le tableau suit le chemin
		-- dynamique.
		--   contraint : GABARIT fabrique ici, avec le type (contrainte
		--     elaboree et controlee maintenant, LRM 3.6.1, 3.7.2) ; chaque
		--     objet tableau en recopie un par composant ;
		--   non contraint (discriminants par defaut, composants mutables) :
		--     pas = taille MAXIMALE, sans controle ; le gabarit aux defauts
		--     est fabrique, et controle, a chaque creation d'objet.
	  IS_STATIC := FALSE;
	  GABARIT_ET_PAS( COMP_TYPE );								--| lot 54 : sorti pour le type non contraint

	elsif  ELEMENT_SIZ = 0
	  and then ( COMP_TYPE.TY = DN_RECORD  or else  COMP_TYPE.TY = DN_CONSTRAINED_RECORD )
	then
		-- Pilier 3.7 / ACVC A7 : composant record dont la vue complete
		-- (type prive) n'est pas encore compilee.  Taille inconnue de
		-- l'EXPANDER mais pas de l'ASSEMBLEUR : emettre le symbole
		-- <rec>.size*8, defini plus loin dans le meme FINC (fasm est
		-- multi-passes).  Le tableau suit le chemin dynamique.
	  IS_STATIC := FALSE;

	  declare
	    REC	: TREE	:= COMP_TYPE;
	  begin
	    if  REC.TY = DN_CONSTRAINED_RECORD  then
	      REC := D( SM_BASE_TYPE, REC );
	    end if;

	    declare
	      REC_NAME	: TREE		:= D( XD_SOURCE_NAME, REC );
	      REC_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, REC_NAME ) );
	    begin
	      PUT( tab & "LI" & tab );
	      CODI.REGIONS_PATH( REC_NAME );
	      PUT_LINE( REC_STR & ".size*8" );							-- TAILLE SYMBOLIQUE (bits)
	    end;
	  end;

	elsif  ELEMENT_SIZ = 0  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  not ( D( CD_LEVEL, COMP_TYPE ).PT = P  and then  D( CD_LEVEL, COMP_TYPE ).TY = DN_VIRGIN )
	then											--| lot 82 : composant tableau contraint a
	  IS_STATIC := FALSE;									--| bornes DYNAMIQUES (STRING (F .. 5)) : la
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );			--| taille de son patron (bits), et non 0
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
	  PUT_LINE( TYPE_INFO_STR( COMP_TYPE ) & ".SIZ__" );

	else
	  PUT_LINE(	tab & "LI" & tab & ELEMENT_SIZ_STR );						-- TAILLE D'UN ELEMENT DU TABLEAU
	end if;

	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _COMP_SIZ" );						-- DWORD COMP_SIZ
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", _COMP_SIZ" );						-- recharge pour MUL suivant
        end;

      else
        COMPILE_ARRAY_TYPE_DIMENSION( IDX_TYPE_LIST, RANGE_LIST, HAS_RANGES );

        PUT_LINE( "VAR _SIZ_" & DIM_NBR_STR & ", D" );
        PUT_LINE( "VAR _FST_" & DIM_NBR_STR & ", D" );
        PUT_LINE( "VAR _LST_" & DIM_NBR_STR & ", D" );

        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _SIZ_" & DIM_NBR_STR );					-- METTRE LA TAILLE TRANCHE A CELLE LAISSEE PAR LE CALCUL SUR LA DIM PRECEDENTE
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", _SIZ_" & DIM_NBR_STR );					-- recharge pour MUL suivant
      end if;

      if  HAS_RANGES  and then  SRC_RANGE /= TREE_VOID  then

        declare
	RNG_STATIC : BOOLEAN;
	RNG_LO	 : INTEGER;
	RNG_HI	 : INTEGER;
        begin
	STATIC_RANGE_BOUNDS( SRC_RANGE, RNG_STATIC, RNG_LO, RNG_HI );

	if RNG_STATIC and then IS_STATIC then
	  MULTIPLY_STATIC_DIMENSION( RNG_LO, RNG_HI );
	else
	  IS_STATIC := FALSE;
	end if;
        end;

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( SRC_RANGE, IS_LAST => FALSE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( SRC_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );
        declare											--| lot 87 (LRM 3.6.1) : bornes d'une
	BASE_IDX	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( BASE_TYPE ) ) );		--| contrainte d'indice non nulle dans le
	IDX_B	: TREE		:= TREE_VOID;							--| sous-type d'indice de la base, puis
	S_OK	: BOOLEAN;									--| dans la marque ecrite (c36104a/b) ;
	I_OK	: BOOLEAN;									--| intervalles statiques : decide ici
	S_LO, S_HI	: INTEGER;
	I_LO, I_HI	: INTEGER;
        begin
	for  K in 1 .. MA_DIM  loop
	  exit when  IS_EMPTY( BASE_IDX );
	  POP( BASE_IDX, IDX_B );
	end loop;
	if  IDX_B /= TREE_VOID  and then  IDX_B.TY = DN_INDEX
	  and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE,					--| bornes rangees en D : indice de
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) ) ) ) ) <= 32			--| plus de 32 bits non controle (c36303a)
	then
	  IDX_B := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) );
	  STATIC_RANGE_BOUNDS( SRC_RANGE, S_OK, S_LO, S_HI );
	  STATIC_RANGE_BOUNDS( D( SM_RANGE, IDX_B ), I_OK, I_LO, I_HI );
	  if  S_OK  and then  I_OK  then
	    if  S_LO <= S_HI  and then  ( S_LO < I_LO  or else  S_HI > I_HI )  then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	    end if;
	  else
	    CODE_COMPATIBILITE_BORNES( IDX_B, IDX_B, "LD",
			LVL_STR & ", _FST_" & DIM_NBR_STR, LVL_STR & ", _LST_" & DIM_NBR_STR );
	  end if;
	else
	  IDX_B := TREE_VOID;
	end if;
	DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( SRC_RANGE, "LD",
			LVL_STR & ", _FST_" & DIM_NBR_STR, LVL_STR & ", _LST_" & DIM_NBR_STR, SAUF => IDX_B );
        end;

      elsif  IDX_TYPE.TY = DN_INTEGER  then
        declare
	IDX_RANGE		: TREE		:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
	RANGE_FIRST	: TREE		:= D( AS_EXP1, IDX_RANGE );
	RANGE_LAST	: TREE		:= D( AS_EXP2, IDX_RANGE );
        begin
	if  RANGE_FIRST.TY /= DN_NUMERIC_LITERAL
	or  RANGE_LAST.TY /= DN_NUMERIC_LITERAL
	then
	  IS_STATIC := FALSE;
	end if;

	EXPRESSIONS.CODE_EXP( RANGE_FIRST );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );
	EXPRESSIONS.CODE_EXP( RANGE_LAST );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );

	if  IS_STATIC  then									--| lot 80 : intervalle NUL (3 .. 1,
	  MULTIPLY_STATIC_DIMENSION( DI( SM_VALUE, RANGE_FIRST ), DI( SM_VALUE, RANGE_LAST ) );	--| c41104a) : longueur 0, et non
	end if;											--| negative (CONSTRAINT_ERROR)
        end;

      elsif  IDX_TYPE.TY = DN_ENUMERATION  then
	-- Index par MARQUE DE TYPE enumere : array (NODE_NAME) of ...
	-- (chemin sans INDEX_CONSTRAINT ; les plages explicites passent,
	-- elles, par HAS_RANGES / CODE_DISCRETE_RANGE_BOUND).
	-- Les bornes vivent dans SM_RANGE du type_spec ; ce sont des
	-- litteraux (definissants ou used names) : STATIC_BOUND_VALUE
	-- rend leur SM_POS, coherent avec le LI SM_POS emis au runtime (lot 60)
	-- pour les litteraux d'enumeration.
        declare
	IDX_RANGE		: TREE		:= D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
	RANGE_FIRST	: TREE		:= D( AS_EXP1, IDX_RANGE );
	RANGE_LAST	: TREE		:= D( AS_EXP2, IDX_RANGE );
	V_FST		: INTEGER;
	V_LST		: INTEGER;
	OK_FST		: BOOLEAN;
	OK_LST		: BOOLEAN;
        begin
	STATIC_BOUND_VALUE( RANGE_FIRST, V_FST, OK_FST );
	STATIC_BOUND_VALUE( RANGE_LAST,  V_LST, OK_LST );

	if  OK_FST  then
	  PUT_LINE( tab & "LI" & tab & IMAGE( V_FST ) );
	else
	  IS_STATIC := FALSE;
	  EXPRESSIONS.CODE_EXP( RANGE_FIRST );
	end if;
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );

	if  OK_LST  then
	  PUT_LINE( tab & "LI" & tab & IMAGE( V_LST ) );
	else
	  IS_STATIC := FALSE;
	  EXPRESSIONS.CODE_EXP( RANGE_LAST );
	end if;
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );

	if  IS_STATIC  then
	  MULTIPLY_STATIC_DIMENSION( V_FST, V_LST );							--| lot 80 : intervalle nul
	end if;
        end;

      else
        IS_STATIC := FALSE;
        CODI.TROU( "PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC index non entier", IDX_TYPE );				--| vague 5 : bornes symboliques douteuses en aval
      end if;

      PUT_LINE( tab & "LD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );

    end	COMPILE_ARRAY_TYPE_DIMENSION;
	----------------------------


		--------------------
    procedure	COMPUTE_INFO_OFFSETS	( IDX_TYPE_LIST :in out SEQ_TYPE )
    is
      IDX_TYPE		: TREE;
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR+1 );
    begin
      POP( IDX_TYPE_LIST, IDX_TYPE );
      DIM_NBR := DIM_NBR + 1;

      if  IS_EMPTY( IDX_TYPE_LIST )  then
	PUT_LINE( "COMP_SIZ = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "FST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );
	PUT_LINE( "LST_" & DIM_NBR_STR & " = $" );
	PUT_LINE( tab & "rd 1 " );
      else
        COMPUTE_INFO_OFFSETS( IDX_TYPE_LIST );

        PUT_LINE( "SIZ_" & DIM_NBR_STR & " = $" );
        PUT_LINE( tab & "rd 1 " );
        PUT_LINE( "FST_" & DIM_NBR_STR & " = $" );
        PUT_LINE( tab & "rd 1 " );
        PUT_LINE( "LST_" & DIM_NBR_STR & " = $" );
        PUT_LINE( tab & "rd 1 " );
      end if;

    end	COMPUTE_INFO_OFFSETS;
	--------------------

  begin
    if  CODI.EST_ACCES( COMP_TYPE )  or else  COMP_TYPE.TY in CLASS_SCALAR  then
      IS_STATIC := TRUE;
    else
      COMP_SIZE_TREE := D( CD_IMPL_SIZE, COMP_TYPE );
      IS_STATIC := COMP_SIZE_TREE /= TREE_VOID;
    end if;

    DI( CD_LEVEL, TYPE_SPEC, INTEGER( LVL ) );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de patron
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );

			-------------------
			DESCRIPTOR_ON_STACK:
    begin
      if  CONSTRAINT /= TREE_VOID  and then  CONSTRAINT.TY = DN_INDEX_CONSTRAINT  then
        declare
	IDX_TYPE_LIST	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_SPEC ) );
	RANGE_LIST	: SEQ_TYPE	:= LIST( D( AS_DISCRETE_RANGE_S, CONSTRAINT ) );
        begin
	COMPILE_ARRAY_TYPE_DIMENSION( IDX_TYPE_LIST, RANGE_LIST, TRUE );
        end;
      else
        declare
	IDX_TYPE_LIST	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_SPEC ) );
	DUMMY_LIST	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_SPEC ) );
        begin
	COMPILE_ARRAY_TYPE_DIMENSION( IDX_TYPE_LIST, DUMMY_LIST, FALSE );
        end;
      end if;

      PUT_LINE( tab & "MUL" );
      CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille de patron

      if  IS_STATIC  then
        DI( CD_IMPL_SIZE,	TYPE_SPEC,  ARRAY_STATIC_SIZE );
      end if;

      PUT_LINE( "  virtual at 4" );									-- Commence apres SIZ
      declare
        IDX_TYPE_LIST	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_SPEC ) );
      begin
        DIM_NBR := 0;
        COMPUTE_INFO_OFFSETS( IDX_TYPE_LIST );
      end;
      PUT_LINE( "  end virtual" );

      PUT_LINE( "end namespace" );

    end	DESCRIPTOR_ON_STACK;
	-------------------

    DB( CD_COMPILED, TYPE_SPEC, TRUE );
    end;

  end	PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC;
	-----------------------------------


			---------------------------
  procedure		CODE_CONSTRAINED_ARRAY_DECL		( TYPE_DECL :TREE )
  is			---------------------------

    TYPE_NAME		: TREE			:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_NAME_STR		:constant STRING		:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
    TYPE_SPEC		: TREE			:= D( SM_TYPE_SPEC, TYPE_NAME );

  begin
    declare
      COMPOSANT	: TREE	:= D( SM_COMP_TYPE, D( SM_BASE_TYPE, TYPE_SPEC ) );
    begin
      if  SUFFIXE_PORTEUR( COMPOSANT ) = "__comp"  then						--| lot 82 : sous-type composant ANONYME
        DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( COMPOSANT ), COMPOSANT );			--| _T__comp, avant le patron de T qui
      end if;											--| en lit la taille (_COMP_SIZ)
    end;
    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; array decl constrained array type info" ); end if;

    PUT_LINE( TYPE_NAME_STR & " = '" & TYPE_NAME_STR & "'" );
    PUT_LINE( "namespace " & TYPE_NAME_STR );

    if  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_CONSTRAINED_ARRAY_DEF  then					--| lot 87 : la DEFINITION (TYPE_DECL.TY
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, D( AS_CONSTRAINT, D( AS_TYPE_DEF, TYPE_DECL ) ) );	--| n'etait jamais ..._DEF) : intervalles
    elsif  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_DERIVED_DEF						--| sources, controles (c36104a) ; type
      and then  D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) /= TREE_VOID	--| derive contraint : NEW T (L .. R)
      and then  D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ).TY = DN_INDEX_CONSTRAINT
    then
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC,
			D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) );
    else
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC );
    end if;

  end	CODE_CONSTRAINED_ARRAY_DECL;
	---------------------------


			----------------
  procedure		CODE_RECORD_DECL		( TYPE_DECL :TREE )
  is			----------------

    TYPE_ID		: TREE			:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_SPEC		: TREE			:= D( SM_TYPE_SPEC, TYPE_ID );
    TYPE_ID_STR		:constant STRING		:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    LVL			: LEVEL_NUM		renames CODI.CUR_LEVEL;
    LVL_STR		:constant STRING		:= IMAGE( LVL );
    IS_STATIC		: BOOLEAN			:= TRUE;
    STATIC_SIZE		: NATURAL			:= 0;
    EST_DYNAMIQUE		: BOOLEAN			:= FALSE;				--| composant(s) dependant d'un discriminant (option B)


    function  STATIC_TYPE_SIZE_BITS	( T :TREE )	return NATURAL;
    function  STATIC_TYPE_ALIGN_BYTES	( T :TREE )	return NATURAL;					--| alignement du composant elementaire : 1/2/4/8
    function  STATIC_RECORD_SIZE_BITS	( REC :TREE )	return NATURAL;
    procedure DISPOSITION_ALIGNEE	( REC :TREE;  EMETTRE :BOOLEAN;  TAILLE :out NATURAL );		--| lot 90
    ALIGNEE		: BOOLEAN			:= FALSE;				--| lot 90 : clause de record alignee

			-----------------
    procedure		ALIGN_STATIC_BITS		( CUMUL : in out NATURAL;  COMP_TYPE : TREE )
    is			-----------------
    -- Arrondit le cumul de bits a l'alignement du champ qui va etre pose,
    -- MIROIR EXACT des align_* que STATOFS emet avec le meme
    -- STATIC_TYPE_ALIGN_BYTES.  Toute divergence entre ce calcul et le
    -- layout fasmg est un bug d'ecrasement memoire (cf. RPG_DATA).
      A_BITS	: NATURAL := STATIC_TYPE_ALIGN_BYTES( COMP_TYPE ) * CODI.STORAGE_UNIT;
    begin
      if  A_BITS > 0  then
        CUMUL := ( ( CUMUL + A_BITS - 1 ) / A_BITS ) * A_BITS;
      end if;

    end	ALIGN_STATIC_BITS;
	-----------------

			------------------
    function		ROUND_STORAGE_BITS		( SIZE_BITS :NATURAL )	return NATURAL
    is			------------------
      RESULT	: NATURAL		:= SIZE_BITS;
    begin
      if  RESULT < CODI.STORAGE_UNIT  then
	RESULT := CODI.STORAGE_UNIT;
      end if;

      return  CODI.STORAGE_UNIT * ( ( RESULT + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT );

    end	ROUND_STORAGE_BITS;
	------------------


			-----------------------
    function		STATIC_RECORD_SIZE_BITS	( REC :TREE ) return NATURAL
    is			-----------------------
      REC_SPEC	: TREE		:= FULL_TYPE_VIEW( REC );
      SIZE	: NATURAL		:= 0;
      UNKNOWN	: BOOLEAN		:= FALSE;
		-----------------
      procedure	ADD_DISCRIMINANTS	( DS : TREE )
      is		-----------------
        DSCRMT_DECL_S	: SEQ_TYPE;
        DSCRMT_DECL		: TREE;

      begin
        if  DS = TREE_VOID  or else  DS = TREE_NIL  then
	  return;
        end if;

        DSCRMT_DECL_S := LIST( DS );

        while  not IS_EMPTY( DSCRMT_DECL_S )  loop
	POP( DSCRMT_DECL_S, DSCRMT_DECL );

	declare
	  DISCR_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
	  DISCR_ID	: TREE;
	begin
	  while  not IS_EMPTY( DISCR_ID_S )  loop
	    POP( DISCR_ID_S, DISCR_ID );

	    declare
	      DISCR_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) );
	      DISCR_SIZE	: NATURAL := STATIC_TYPE_SIZE_BITS( DISCR_TYPE );
	    begin
	      if  DISCR_SIZE = 0  then
	        UNKNOWN := TRUE;
	        return;
	      end if;

	      ALIGN_STATIC_BITS( SIZE, DISCR_TYPE );
	      SIZE := SIZE + ROUND_STORAGE_BITS( DISCR_SIZE );
	    end;
	  end loop;
	end;
        end loop;

      end ADD_DISCRIMINANTS;
	-----------------

		-------------
      procedure	ADD_COMP_LIST	( CL : TREE )
      is		-------------
        V_DECL_S	: SEQ_TYPE;
        V_DECL	: TREE;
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

	      declare
	        COMP_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	        COMP_SIZE	: NATURAL := STATIC_TYPE_SIZE_BITS( COMP_TYPE );
	      begin
	        if  COMP_SIZE = 0  then
		UNKNOWN := TRUE;
		return;
	        end if;

	        ALIGN_STATIC_BITS( SIZE, COMP_TYPE );
	        SIZE := SIZE + ROUND_STORAGE_BITS( COMP_SIZE );
	      end;
	    end loop;
	  end;
	end if;
        end loop;

	--  Pilier 3.7, layout ADDITIF : les champs de TOUTES les variantes
	--  sont poses bout a bout par CODE_RECORD_DECL ; la taille statique
	--  est donc la somme (coherence avec TRAITER_LES_CHAMPS).
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  declare
	    VAR_S : SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	    VAR_E : TREE;
	  begin
	    while  not IS_EMPTY( VAR_S )  loop
	      POP( VAR_S, VAR_E );

	      if  VAR_E.TY = DN_VARIANT  then
	        ADD_COMP_LIST( D( AS_COMP_LIST, VAR_E ) );

	        if  UNKNOWN  then
		return;
	        end if;
	      end if;
	    end loop;
	  end;
	end if;
        end;

      end ADD_COMP_LIST;
	-------------

    begin
      if  REC_SPEC.TY /= DN_RECORD  then
	return 0;
      end if;

      if  REPRESENTED_ITEMS.EST_REP_ALIGNEE( REC_SPEC )  then					--| lot 90 : disposition de la clause
	DISPOSITION_ALIGNEE( REC_SPEC, FALSE, SIZE );
	return  SIZE;
      end if;

      if  REPRESENTED_ITEMS.HAS_RECORD_REP( REC_SPEC )  then
	return NATURAL( REPRESENTED_ITEMS.REPRESENTED_RECORD_SIZE_BITS( REC_SPEC ) );
      end if;

      if  D( SM_SIZE, REC_SPEC ) /= TREE_VOID  then
	return NATURAL( DI( SM_SIZE, REC_SPEC ) );
      end if;

      ADD_DISCRIMINANTS( D( SM_DISCRIMINANT_S, REC_SPEC ) );
      if  UNKNOWN  then
	return 0;
      end if;

      ADD_COMP_LIST( D( SM_COMP_LIST, REC_SPEC ) );

      if  UNKNOWN  then
	return 0;
      end if;

      if  SIZE /= 0  then
	DI( CD_IMPL_SIZE, REC_SPEC, INTEGER( SIZE ) );
      end if;

      return SIZE;

    end	STATIC_RECORD_SIZE_BITS;
	-----------------------


			-------------------
    function		STATIC_INDEX_LENGTH		( IDX_TYPE : TREE ) return NATURAL
    is			-------------------

      IDX_SPEC	: TREE	:= FULL_TYPE_VIEW( IDX_TYPE );
      IDX_RANGE	: TREE;
      FST		: TREE;
      LST		: TREE;
    begin
      if  IDX_SPEC = TREE_VOID  or else  IDX_SPEC = TREE_NIL  then
        return 0;
      end if;

      if  IDX_SPEC.TY = DN_INTEGER  or else  IDX_SPEC.TY = DN_ENUMERATION  then
        IDX_RANGE := D( SM_RANGE, IDX_SPEC );

        if  IDX_RANGE = TREE_VOID  or else  IDX_RANGE = TREE_NIL  then
	TROU( "STATIC_INDEX_LENGTH range vide", IDX_RANGE );
	return 0;
        end if;

        FST := D( AS_EXP1, IDX_RANGE );
        LST := D( AS_EXP2, IDX_RANGE );

	--  Perimetre : toute borne STATIQUE -- litteral, nombre nomme,
	--  litteral d'enumeration (index par marque de type), expression
	--  statique annotee SM_VALUE par sem.  Les bornes dynamiques
	--  continuent de rendre le record non statique (OK = FALSE -> 0).
        declare
	LO, HI		: INTEGER;
	LO_OK, HI_OK	: BOOLEAN;
        begin
	STATIC_BOUND_VALUE( FST, LO, LO_OK );
	STATIC_BOUND_VALUE( LST, HI, HI_OK );

	if  not( LO_OK and HI_OK )  then
	  return  0;										-- INTENTIONNEL : borne dynamique -> record non
												-- statique (perimetre ci-dessus). Le refus
												-- bruyant reste en aval : CHAMPS_REGULIERS
												-- "offset non statique" (piege n 121d).

	elsif  HI < LO  then
	  TROU( "STATIC_INDEX_LENGTH HI < LO", IDX_SPEC );
	  return  0;										-- tableau vide (garde existante)
	else
	  return NATURAL( HI + 1 - LO );
	end if;
        end;

      else
        TROU( "STATIC_INDEX_LENGTH idx_spec inattendu", IDX_SPEC );
        return  0;
      end if;

    end	STATIC_INDEX_LENGTH;
	-------------------


			----------------------------------
    function		STATIC_CONSTRAINED_ARRAY_SIZE_BITS	( ARR : TREE ) return NATURAL
    is			----------------------------------
      ARR_SPEC  : TREE := FULL_TYPE_VIEW( ARR );
      BASE_TYPE : TREE;
      COMP_TYPE : TREE;
      COMP_SIZE : NATURAL;
      IDX_S     : SEQ_TYPE;
      IDX_TYPE  : TREE;
      LEN	      : NATURAL;
      TOTAL     : NATURAL;
    begin
      if  ARR_SPEC = TREE_VOID  or else  ARR_SPEC = TREE_NIL
      or else  ARR_SPEC.TY /= DN_CONSTRAINED_ARRAY
      then
        return 0;
      end if;

-- Cache : une taille N'EST en cache que si elle est CONNUE et
	-- POSITIVE. Piege n 95a : l'absence se lit VOID *ou* NIL selon
	-- le noeud, et un 0 signifie "inconnu", pas "tableau vide" --
	-- un tableau vide se recalcule pour rien, c'est sans danger.
      declare
        CIS	: TREE	:= D( CD_IMPL_SIZE, ARR_SPEC );

      begin
        if  CIS /= TREE_VOID  and then  CIS /= TREE_NIL
		and then  DI( CD_IMPL_SIZE, ARR_SPEC ) > 0
        then
	return  NATURAL( DI( CD_IMPL_SIZE, ARR_SPEC ) );
        end if;
      end;

      BASE_TYPE := D( SM_BASE_TYPE, ARR_SPEC );
      COMP_TYPE := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE_TYPE ) );
      COMP_SIZE := STATIC_TYPE_SIZE_BITS( COMP_TYPE );

      if  COMP_SIZE = 0  then
        return 0;
      end if;

      COMP_SIZE := ( ( COMP_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;	--| lot Booch A16 : un element occupe des octets
													--| entiers (piege n 10 ; BOOLEAN : 1 bit, pas 8)
      TOTAL := COMP_SIZE;
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, ARR_SPEC ) );

      while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX_TYPE );
	LEN := STATIC_INDEX_LENGTH( IDX_TYPE );

	if  LEN = 0  then
	  return 0;
	end if;

	TOTAL := TOTAL * LEN;
      end loop;

      DI( CD_IMPL_SIZE, ARR_SPEC, INTEGER( TOTAL ) );
      return TOTAL;

    end	STATIC_CONSTRAINED_ARRAY_SIZE_BITS;
	----------------------------------


			---------------------
    function		STATIC_TYPE_SIZE_BITS	( T : TREE )	return NATURAL
    is			---------------------
      TS : TREE := FULL_TYPE_VIEW( T );
    begin
	--| CONTRAT DU 0 (vague 2, triage 28/07) : 0 = "taille non calculable
	--| STATIQUEMENT", sentinelle contractuelle.  Appelants verifies le
	--| 28/07 : ADD_DISCRIMINANTS et ADD_COMP_LIST (UNKNOWN := TRUE),
	--| STATIC_CONSTRAINED_ARRAY_SIZE_BITS (propagation), IS_STATIC :=
	--| FALSE (insert use__info), et le garde COMP_SIZE = 0 -> raise du
	--| layout represente.  Les 0 LEGITIMES : type vide (garde d'entree),
	--| DN_ARRAY non contraint.  Les 0 d'IGNORANCE (scalaire sans
	--| CD_IMPL_SIZE, noeud hors classes) passent par TROU : en STRICT ils
	--| levent, en RECENSEMENT ils rendent 0 (= chemin dynamique) apres
	--| comptage.
      if  TS = TREE_VOID  or else  TS = TREE_NIL  then
        return  0;											-- INTENTIONNEL : vue vide -> non statique
      end if;

      if  CODI.EST_ACCES( TS )  then
        return  CODI.ADDR_SIZE * CODI.STORAGE_UNIT;

      elsif  TS.TY = DN_RECORD  then
        return  STATIC_RECORD_SIZE_BITS( TS );

      elsif  TS.TY = DN_CONSTRAINED_RECORD  then
	-- Pilier 3.7 : vue contrainte (nommee ou anonyme) -> taille du record
	-- de base (layout additif : la contrainte ne change pas la taille).
        return  STATIC_RECORD_SIZE_BITS( D( SM_BASE_TYPE, TS ) );

      elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
        return  STATIC_CONSTRAINED_ARRAY_SIZE_BITS( TS );

      elsif  TS.TY = DN_ARRAY  then
        return  0;											-- INTENTIONNEL : non contraint -> non statique

      elsif  TS.TY = DN_FLOAT  then									--| lot 32 : FLOAT et LONG_FLOAT sont portes en
	return  CODI.STACK_ELEMENT_SIZE * CODI.STORAGE_UNIT;							--| double (LIQ / SQ) : 8 octets dans un record,
												--| comme dans un tableau (COMP_SIZE_BITS) ; avec
												--| 4, le champ suivant ecrasait la moitie haute
												--| (C : R := (5, 6.0, TRUE), c37009a)

      elsif  TS.TY in CLASS_SCALAR  or else  TS.TY in CLASS_CONSTRAINED  then
        if  D( CD_IMPL_SIZE, TS ) /= TREE_VOID  then
	return  NATURAL( DI( CD_IMPL_SIZE, TS ) );
        else
	CODI.TROU( "STATIC_TYPE_SIZE_BITS scalaire sans CD_IMPL_SIZE", TS );					-- vague 2 : le front-end aurait du le poser
	return  0;
        end if;

      else
        CODI.TROU( "STATIC_TYPE_SIZE_BITS", TS );								-- vague 2 : noeud hors classes, 0 mentait
        return 0;
      end if;

    end	STATIC_TYPE_SIZE_BITS;
	-----------------------

			------------------------
    function		STATIC_TYPE_ALIGN_BYTES	( T : TREE )	return NATURAL
    is			-----------------------
    -- Alignement naturel du composant ELEMENTAIRE d'un type, en octets.
    -- Scalaire : la taille de son conteneur. Tableau : l'alignement de son
    -- composant (recursif : tableau de tableaux d'octets -> 1). Record,
    -- access, inconnu : 8, conservateur (= comportement STATOFS historique).
    --| DEFAUT DOCUMENTE (vague 2, triage 28/07 cat. D) : le 8 par defaut
    --| n'est PAS un trou, c'est le miroir du STATOFS fasmg (piege n 110) --
    --| mais il est a CROISER OBLIGATOIREMENT avec le chantier n 117
    --| (alignement 8 impose aux records representes) le jour ou l'un des
    --| deux cotes bouge.  Ne pas resserrer ici sans son test-miroir.

      TS  : TREE	:= FULL_TYPE_VIEW( T );
    begin
      if  TS = TREE_VOID  or else  TS = TREE_NIL  then
        return 8;
      end if;

      if  TS.TY = DN_INTEGER  or else  TS.TY = DN_ENUMERATION  or else  TS.TY = DN_FIXED  then
        case  OPER_SIZ_CHAR( TS )  is
	when 'B'		=>  return 1;
	when 'W'		=>  return 2;
	when 'D'		=>  return 4;
	when others	=>  return 8;
        end case;
      end if;

       if  TS.TY = DN_CONSTRAINED_ARRAY  or else  TS.TY = DN_ARRAY  then
        declare
	BASE	: TREE	:= D( SM_BASE_TYPE, TS );				-- SM_COMP_TYPE vit sur la BASE
        begin									-- (idiome l.555)
	if  BASE = TREE_VOID  or else  BASE = TREE_NIL  then
	  BASE := TS;
	end if;
    -- Un tableau PACKED ne doit pas introduire l'alignement naturel
    -- de son type composant entre ses composants ni lorsqu'il est
    -- lui-même composant d'un record.
	if  BASE.TY = DN_ARRAY  and then  DB( SM_IS_PACKED, BASE )  then
	  return 1;
	end if;

	return  STATIC_TYPE_ALIGN_BYTES( D( SM_COMP_TYPE, BASE ) );
        end;
      end if;

      return 8;								-- DN_FLOAT, DN_ACCESS, DN_RECORD, autres

    end	STATIC_TYPE_ALIGN_BYTES;
	-----------------------


			-------------------
    procedure		DISPOSITION_ALIGNEE	( REC :TREE;  EMETTRE :BOOLEAN;  TAILLE :out NATURAL )
    is			-------------------
	--| Lot 90 (LRM 13.4) : disposition d'un record a clause ALIGNEE
	--| (REPRESENTED_ITEMS.EST_REP_ALIGNEE).  Composants de la clause par
	--| octets croissants, a l'octet de la clause, trous combles (__BOURRE<k>,
	--| alignement 1) ; composants hors clause ensuite, alignement ordinaire.
	--| Le stockage d'un composant est celui d'un record ordinaire (octets
	--| entiers) : deux composants dont les octets se chevauchent -> TROU
	--| (clause non prise en charge).  TAILLE en bits ; EMETTRE : STATOFS.
      MAXI	:constant		:= 64;
      type	T_IDS	is array( 1 .. MAXI ) of TREE;
      type	T_ENT	is array( 1 .. MAXI ) of INTEGER;
      IDS	: T_IDS;
      OCT	: T_ENT;									-- octet de la clause ; -1 hors clause ; -2 pose
      LG	: T_ENT;									-- octets occupes
      N	: NATURAL		:= 0;
      CUMUL	: NATURAL		:= 0;									-- bits
      NB_PAD	: NATURAL		:= 0;

		-------
      procedure	AJOUTER	( ID :TREE )
      is		-------
        B	: NATURAL		:= STATIC_TYPE_SIZE_BITS( D( SM_OBJ_TYPE, ID ) );
        TROUVE	: BOOLEAN;
        PREMIER, DERNIER	: INTEGER;
      begin
        if  N = MAXI  then
	if  EMETTRE  then  TROU( "DISPOSITION_ALIGNEE : plus de 64 composants", ID );  end if;
	return;
        end if;
        N := N + 1;
        IDS( N ) := ID;
        if  B < CODI.STORAGE_UNIT  then
	B := CODI.STORAGE_UNIT;
        end if;
        LG( N ) := ( B + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT;
        REPRESENTED_ITEMS.COMPOSANT_DANS_CLAUSE( REC, ID, TROUVE, OCT( N ), PREMIER, DERNIER );
        if  not TROUVE  then
	OCT( N ) := -1;
        end if;
      end	AJOUTER;
	-------

		-----
      procedure	POSER	( K :POSITIVE;  ALIGN :NATURAL )
      is		-----
      begin
        if  EMETTRE  then
	PUT_LINE( "STATOFS " & PRINT_NAME( D( LX_SYMREP, IDS( K ) ) ) & ','
		& INTEGER'IMAGE( LG( K ) ) & ',' & INTEGER'IMAGE( ALIGN ) );
        end if;
        CUMUL := CUMUL + LG( K ) * CODI.STORAGE_UNIT;
      end	POSER;
	-----

    begin
      declare
        L	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, REC ) );
        DECL	: TREE;
        IDL	: SEQ_TYPE;
        ID	: TREE;
      begin
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( IDL )  loop
	  POP( IDL, ID );
	  AJOUTER( ID );
	end loop;
        end loop;
        L := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( IDL )  loop
	    POP( IDL, ID );
	    AJOUTER( ID );
	  end loop;
	end if;
        end loop;
      end;

      loop												-- clause : octets croissants
        declare
	K	: NATURAL		:= 0;
        begin
	for  J  in  1 .. N  loop
	  if  OCT( J ) >= 0  and then  ( K = 0  or else  OCT( J ) < OCT( K ) )  then
	    K := J;
	  end if;
	end loop;
	exit  when  K = 0;
	if  OCT( K ) * CODI.STORAGE_UNIT < CUMUL  then
	  if  EMETTRE  then
	    TROU( "DISPOSITION_ALIGNEE : octets de composants chevauches", IDS( K ) );
	  end if;
	elsif  OCT( K ) * CODI.STORAGE_UNIT > CUMUL  then
	  NB_PAD := NB_PAD + 1;
	  if  EMETTRE  then
	    PUT_LINE( "STATOFS __BOURRE" & IMAGE( NB_PAD ) & ','
		    & INTEGER'IMAGE( OCT( K ) - CUMUL / CODI.STORAGE_UNIT ) & ", 1" );
	  end if;
	  CUMUL := OCT( K ) * CODI.STORAGE_UNIT;
	end if;
	POSER( K, 1 );
	OCT( K ) := -2;
        end;
      end loop;

      for  K  in  1 .. N  loop										-- hors clause
        if  OCT( K ) = -1  then
	ALIGN_STATIC_BITS( CUMUL, D( SM_OBJ_TYPE, IDS( K ) ) );
	POSER( K, STATIC_TYPE_ALIGN_BYTES( D( SM_OBJ_TYPE, IDS( K ) ) ) );
        end if;
      end loop;

      TAILLE := CUMUL;

    end	DISPOSITION_ALIGNEE;
	-------------------

  begin
				-- Resolve private/incomplete to full type
    if  TYPE_SPEC.TY = DN_L_PRIVATE
    or  TYPE_SPEC.TY = DN_PRIVATE
    then
      TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
    elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then
      TYPE_SPEC := D( XD_FULL_TYPE_SPEC, TYPE_SPEC );
    end if;

    if  REPRESENTED_ITEMS.HAS_RECORD_REP( TYPE_SPEC )  then
      REPRESENTED_ITEMS.CODE_REPRESENTED_RECORD_DECL( TYPE_ID, TYPE_SPEC );
      return;
    end if;
    ALIGNEE := REPRESENTED_ITEMS.EST_REP_ALIGNEE( TYPE_SPEC );

			--------------------------
			GAMMES_DES_COMPOSANTS:
    declare
	--| Lot 91 (LRM 3.7, 3.3.2) : composant scalaire a intervalle ECRIT, sous-type
	--| anonyme (C : INTEGER RANGE L .. R) : bornes evaluees a l'elaboration du type,
	--| rangees dans _<REC>__<C>__sta (FST, LST), ou CODE_RANGE_CHECK les lit
	--| (affectation, agregat, valeur par defaut) -- comme _X__sta d'un objet
	--| (lot 66) ; meme critere d'anonymat (c37005a).
      REC_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );

      procedure	GAMMES	( CL :TREE )
      is
        L	: SEQ_TYPE;
        DECL	: TREE;
        ID	: TREE;
        T	: TREE;
        BASE	: TREE;
        SOURCE	: TREE;
        RNG	: TREE;
        SD	: TREE;
        IDS	: SEQ_TYPE;
      begin
        if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
        end if;
        L := LIST( D( AS_DECL_S, CL ) );
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	if  DECL.TY = DN_VARIABLE_DECL
	  and then  not IS_EMPTY( LIST( D( AS_SOURCE_NAME_S, DECL ) ) )
	then
	  IDS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  POP( IDS, ID );
	  T := D( SM_OBJ_TYPE, ID );
	  SD := D( AS_TYPE_DEF, DECL );
	  if  ( T.TY = DN_INTEGER  or else  T.TY = DN_ENUMERATION
	        or else  T.TY = DN_FLOAT  or else  T.TY = DN_FIXED )
	    and then  SD /= TREE_VOID  and then  SD.TY = DN_SUBTYPE_INDICATION
	    and then  D( AS_CONSTRAINT, SD ) /= TREE_VOID
	    and then  ( D( AS_CONSTRAINT, SD ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, SD ).TY = DN_RANGE_ATTRIBUTE )
	  then
	    BASE   := D( SM_BASE_TYPE, T );
	    SOURCE := D( XD_SOURCE_NAME, T );
	    RNG    := D( SM_RANGE, T );
	    if  BASE /= TREE_VOID  and then  BASE /= TREE_NIL  and then  BASE /= T
	      and then  SOURCE = D( XD_SOURCE_NAME, BASE )
	      and then  not ( SOURCE.TY in CLASS_TYPE_NAME  and then  D( SM_TYPE_SPEC, SOURCE ) = T )
	      and then  RNG /= TREE_VOID  and then  RNG /= TREE_NIL
	      and then  ( RNG.TY = DN_RANGE  or else  RNG.TY = DN_RANGE_ATTRIBUTE )
	      and then  CODI.OBJET_DU_SOUS_TYPE_ANONYME( T ) = TREE_VOID
	    then
	      loop												--| A, B : T RANGE L .. F : une
	        declare											--| evaluation par composant (LRM 3.7 ;
		NOM	:constant STRING	:= REC_STR & "__" & PRINT_NAME( D( LX_SYMREP, ID ) ) & "__sta";
		C	:constant CHARACTER	:= OPER_SIZ_CHAR( T );
		LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	        begin
		PUT_LINE( NOM & " = '" & NOM & "'" );
		PUT_LINE( "namespace " & NOM );
		PUT_LINE( "VAR FST, " & C );
		PUT_LINE( "VAR LST, " & C );
		EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		PUT_LINE( tab & 'S' & C & tab & LVL & ", FST" );
		EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
		PUT_LINE( tab & 'S' & C & tab & LVL & ", LST" );
		PUT_LINE( "end namespace" );
		DI( CD_LEVEL, T, INTEGER( CODI.CUR_LEVEL ) );
		CODI.NOTER_SOUS_TYPE_ANONYME( T, ID );						--| c37003a) ; noeud partage : la note
		declare										--| compatibilite avec la marque
		  MARQUE	: TREE	:= D( AS_NAME, SD );						--| (LRM 3.3.2, c35003a)
		begin
		  if  MARQUE.TY = DN_SELECTED  then
		    MARQUE := D( AS_DESIGNATOR, MARQUE );
		  end if;
		  if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
		    and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
		  then
		    CODE_COMPATIBILITE_INTERVALLE( T, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
		  end if;
		end;
	        end;
	        exit  when  IS_EMPTY( IDS );								--| designe le dernier
	        POP( IDS, ID );
	      end loop;
	    end if;
	  end if;
	end if;
        end loop;
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      GAMMES( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
        end;
      end	GAMMES;

    begin
      if  CODI.CHECKS_ENABLED  then
        GAMMES( D( SM_COMP_LIST, TYPE_SPEC ) );
      end if;
    end	GAMMES_DES_COMPOSANTS;
		--------------------------

			-------------------------
			MARQUER_LES_REGULIERS:
    declare
	-- Composant tableau a bornes NON statiques, hors discriminant (A : S
	-- avec S IS ARR (1 .. F (X)), ou A : ARR (1 .. F (X))) : ses bornes
	-- sont elaborees UNE fois au type (patron du sous-type nomme, ou bloc
	-- local _<comp>__type ci-dessous) ; l'objet le porte comme un composant
	-- DYNAMIQUE de l'option B.  Marque CD_ALIGNMENT( sous-type ) = 2.
		-------------
      procedure	MARQUER_LISTE	( CL :TREE )
      is		-------------
        DECL_S	: SEQ_TYPE;
        DECL	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
        T	: TREE;
      begin
        if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
        end if;
        DECL_S := LIST( D( AS_DECL_S, CL ) );
        while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    T := CODI.TYPE_DU_COMPOSANT( ID );							--| lot Booch A9 : aussi a travers un type prive
	    if  T.TY = DN_CONSTRAINED_ARRAY
	      and then  not CODI.EST_COMPOSANT_DISCR( ID )
	      and then  STATIC_TYPE_SIZE_BITS( T ) = 0
	    then
	      declare
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	        IDX	: TREE;
	        ELEM	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, T ) ) );
	      begin
	        POP( IDX_S, IDX );
	        if  ( CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT				-- lot 55 : N dimensions
			  or else  ( D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID
				   and then  DI( CD_IMPL_SIZE, ELEM ) > 0 ) )		-- element de taille statique
	        then
		DI( CD_ALIGNMENT, T, 2 );
	        end if;
	      end;
	    end if;
	  end loop;
	end if;
        end loop;
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      MARQUER_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
        end;
      end	MARQUER_LISTE;
	-------------
    begin
      MARQUER_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );
    end	MARQUER_LES_REGULIERS;
	---------------------

    EST_DYNAMIQUE := CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC );

    DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  TYPE_SPEC, TRUE );

    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_ID_STR & " RECORD TYPE INFO" ); end if;

    PUT_LINE( TYPE_ID_STR & " = '" & TYPE_ID_STR & "'" );
    PUT_LINE( "namespace " & TYPE_ID_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );									-- Var taille de patron
    if  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )  then						--| lot 51 (LRM 3.7.4) : patron du TYPE
      PUT_LINE( "VAR _CONTR, D" );									--| a defauts, adjacent a SIZ__ : non
      PUT_LINE( tab & "LI" & tab & "0" );								--| contraint
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", _CONTR" );
    end if;
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse de debut de patron
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );

			------------------------
			INSERE_LES_DISCRIMINANTS:
    declare
      DSCRMT_DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) );		--| lot 33 : discriminants HERITES compris (TYPE D IS NEW R)
      DSCRMT_DECL		: TREE;
    begin
      while  not IS_EMPTY( DSCRMT_DECL_S )  loop
        POP( DSCRMT_DECL_S, DSCRMT_DECL );
        declare
	DISCRIMINANT_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
	DISCRIMINANT_ID	: TREE;
        begin
	while  not IS_EMPTY( DISCRIMINANT_ID_S )  loop
	  POP( DISCRIMINANT_ID_S, DISCRIMINANT_ID );
	  declare
	    DISCRIMINANT_TYPE_SPEC	: TREE		:= D( SM_OBJ_TYPE, DISCRIMINANT_ID );
	    DISCRIMINANT_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, DISCRIMINANT_TYPE_SPEC );
	    DISCRIMINANT_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DISCRIMINANT_ID ) );
	    DISCRIMINANT_TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, DISCRIMINANT_TYPE_NAME ) );
	  begin
	    PUT( "USEINFO " & LVL_STR & ", " & DISCRIMINANT_STR & ", " );
	    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, CODI.VUE_COMPLETE( DISCRIMINANT_TYPE_SPEC ) ) ) & ", " );	--| lot 81 : discriminant
	    REGIONS_PATH( D( XD_SOURCE_NAME, DISCRIMINANT_TYPE_SPEC ) );						--| de type prive (c74306a)
	    PUT_LINE( DISCRIMINANT_TYPE_STR & ".use__info" );
	  end;
	end loop;
        end;
      end loop;
    end	INSERE_LES_DISCRIMINANTS;
	------------------------

			-----------------
			INSERE_LES_CHAMPS:
    declare
		---
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	  K	: NATURAL		:= 0;
	begin
	  if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	    return;
	  end if;
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	  while  not IS_EMPTY( IDX_S )  loop							--| lot 55 : chaque dimension
	    POP( IDX_S, IDX );
	    K := K + 1;
	    if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	      PUT_LINE( "VAR " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) & ", D" );
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST );
	      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
	    end if;
	  end loop;
	end	UNE;
		---

		------
	procedure	DISCRS	( COMP_ID :TREE )						--| composant record : expressions de
	is		------							--| contrainte sans discriminant
	  C	: TREE;
	  EXPS	: SEQ_TYPE;
	  DS	: SEQ_TYPE;
	  DD	: TREE;
	  IDS	: SEQ_TYPE;
	  DI_ID	: TREE;
	  EXP	: TREE;
	begin
	  if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	    return;
	  end if;
	  C := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	  if  C.TY /= DN_CONSTRAINED_RECORD  then
	    return;
	  end if;
	  EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  DS := LIST( D( SM_DISCRIMINANT_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) ) ) );
	  while  not IS_EMPTY( DS )  loop
	    POP( DS, DD );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DD ) );
	    while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( EXPS )  loop
	      POP( IDS, DI_ID );
	      POP( EXPS, EXP );
	      if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		declare
		  NOM	:constant STRING	:= "__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
						   & PRINT_NAME( D( LX_SYMREP, DI_ID ) );
		begin
		  PUT_LINE( "VAR " & NOM & ", " & CODI.T_MOT );
		  EXPRESSIONS.CODE_EXP( EXP );						--| controle a la creation de l'objet
		  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DI_ID ) ) & tab & LVL_STR & ", " & NOM );
		end;
	      end if;
	    end loop;
	  end loop;
	end	DISCRS;
		------
		-----------------
      procedure	INSERER_COMP_LIST		( CL : TREE )
      is		-----------------
        V_DECL_S		: SEQ_TYPE;
        V_DECL		: TREE;
      begin
        if  CL = TREE_VOID  then
	return;
        end if;

        V_DECL_S := LIST( D( AS_DECL_S, CL ) );

      -- 1. Champs ordinaires de CE comp_list
        while  not IS_EMPTY( V_DECL_S )  loop
	POP( V_DECL_S, V_DECL );

	if  V_DECL.TY /= DN_NULL_COMP_DECL  then

	  declare
	    COMP_ID_S	: SEQ_TYPE := LIST( D( AS_SOURCE_NAME_S, V_DECL ) );
	    COMP_ID	: TREE;
	    COMP_TYPE	: TREE;
	  begin
	    while  not IS_EMPTY( COMP_ID_S )  loop
	      POP( COMP_ID_S, COMP_ID );

	      COMP_TYPE := D( SM_OBJ_TYPE, COMP_ID );

	      if  COMP_TYPE.TY = DN_PRIVATE  or else  COMP_TYPE.TY = DN_L_PRIVATE  then
	        if  D( SM_TYPE_SPEC, COMP_TYPE ) = TREE_VOID  then				--| LOT 95 : PRIVE DERIVE HORS DU PAQUETAGE,
	          COMP_TYPE := FULL_TYPE_VIEW( COMP_TYPE );				--| JAMAIS COMPLETE : VUE DU PARENT (legal95)
	        else
	          COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
	        end if;
	      end if;
			----------------------------
			PROCESS_INSERT_ONE_COMPONENT:
	      declare
	        COMP_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	        COMP_TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, COMP_TYPE_NAME ) );
	        COMP_ID_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        COMP_TYPE_DEF	: TREE		:= D( AS_TYPE_DEF, V_DECL );
	        LOCAL_INFO_STR	:constant STRING	:= '_' & COMP_ID_STR & "__type";

	      begin
	        if  CODI.EST_COMPOSANT_DISCR( COMP_ID )  then					--| (un composant REGULIER garde son bloc info :
		--| Option B : bornes propres a chaque OBJET -- elles vivent dans le
		--| descripteur de l'objet (CODE_INIT_DESCRIPTEURS), pas dans un bloc
		--| info de niveau type. CD_LEVEL pose pour les lecteurs (TYPE_LVL de
		--| CODE_INDEXED), sans bloc derriere.
		DI( CD_LEVEL, COMP_TYPE, INTEGER( CODI.CUR_LEVEL ) );

	        elsif  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  then
		--| Piege n 46 generalise aux COMPOSANTS (session 5 aout) : le noeud
		--| DN_CONSTRAINED_ARRAY anonyme revient CD_COMPILED=TRUE au compile du
		--| CORPS (rechargement DCL apres la spec) -> le bloc info imbrique
		--| sautait ; et le USEINFO retombait dans les DEUX unites sur
		--| STANDARD._<base> (patron NON contraint, SIZ=-1) via XD_SOURCE_NAME.
		--| Remede aligne sur COMPILE_ARRAY_VAR (journal A21001A) : descripteur
		--| LOCAL _<comp>__type des qu'il y a contrainte anonyme, INDEPENDANT de
		--| CD_COMPILED ; le USEINFO pointe le bloc local au niveau courant.
		--| Type/sous-type NOMME : chemin REGIONS_PATH inchange.
		declare
		  COMP_CONSTRAINT	: TREE	:= TREE_VOID;
		  USE_LOCAL_INFO	: BOOLEAN	:= FALSE;
		begin
		  if  COMP_TYPE_DEF /= TREE_VOID  and then  COMP_TYPE_DEF.TY = DN_SUBTYPE_INDICATION  then
		    COMP_CONSTRAINT := D( AS_CONSTRAINT, COMP_TYPE_DEF );
		  end if;

--		  if  COMP_CONSTRAINT /= TREE_VOID  or else  not DB( CD_COMPILED, COMP_TYPE )  then
--		    USE_LOCAL_INFO := TRUE;
		  if  COMP_CONSTRAINT /= TREE_VOID
		  or else  D( SM_TYPE_SPEC, COMP_TYPE_NAME ) /= COMP_TYPE				-- ANONYME : le nom remonte au type de base (piege n 99)
		  then
		    USE_LOCAL_INFO := TRUE;
		    DI( CD_LEVEL, COMP_TYPE, INTEGER( CODI.CUR_LEVEL ) );				-- niveau du bloc local, lu par CODE_INDEXED (TYPE_LVL)

		    PUT_LINE( LOCAL_INFO_STR & " = '" & LOCAL_INFO_STR & "'" );
		    PUT_LINE( " namespace " & LOCAL_INFO_STR );
		    PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( COMP_TYPE );
		  end if;

		  PUT( "USEINFO " & LVL_STR & ", " & COMP_ID_STR & ", " );
		  if  USE_LOCAL_INFO  then
		    PUT_LINE( tab & "LA " & LVL_STR & ", " & LOCAL_INFO_STR & ".use__info" );
		  else
		    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
		    REGIONS_PATH( D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, COMP_TYPE_NAME ) ) );
		    PUT_LINE( COMP_TYPE_STR & ".use__info" );
		  end if;
		end;

	        else
		declare
		  NIVEAU	: TREE	:= FULL_TYPE_VIEW( COMP_TYPE );					--| ACR (F) : niveau de la base
		begin
		  if  D( CD_LEVEL, NIVEAU ).PT = P  and then  D( CD_LEVEL, NIVEAU ).TY = DN_VIRGIN	--| lot 80 : sous-type ANONYME jamais
		  then										--| compile (C : E RANGE E2 .. E3,
		    NIVEAU := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, COMP_TYPE_NAME ) );			--| c37008a) : niveau du type nomme,
		  end if;										--| dont le patron est designe
		  PUT( "USEINFO " & LVL_STR & ", " & COMP_ID_STR & ", " );
		  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, NIVEAU ) ) & ", " );
		  REGIONS_PATH( COMP_TYPE_NAME );
		  PUT_LINE( COMP_TYPE_STR & ".use__info" );
		end;
	        end if;

	        if  STATIC_TYPE_SIZE_BITS( COMP_TYPE ) = 0  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )
		  and then  not CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )					--| lot 31 : descripteur OFS | TAILLE
		then
		IS_STATIC := FALSE;
	        end if;


	      end		PROCESS_INSERT_ONE_COMPONENT;
			----------------------------
	      if  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then					--| lot 94 : contraintes sans discriminant
	        UNE( COMP_ID, FALSE );							--| evaluees UNE fois, dans l'ordre des
	        UNE( COMP_ID, TRUE );							--| composants (LRM 3.7, c37010a) ; derive :
	        DISCRS( COMP_ID );							--| celles du parent
	      end if;
	    end loop;
	  end;
	end if;
        end loop;

      -- 2. Champs contenus dans les variantes de CE comp_list
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  declare
	    VAR_S		: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	    VAR_E		: TREE;
	  begin
	    while  not IS_EMPTY( VAR_S )  loop
	      POP( VAR_S, VAR_E );

	      if  VAR_E.TY = DN_VARIANT  then
	        INSERER_COMP_LIST( D( AS_COMP_LIST, VAR_E ) );
	      end if;
	    end loop;
	  end;
	end if;
        end;

      end INSERER_COMP_LIST;
	-----------------
    begin
      INSERER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );

    end	INSERE_LES_CHAMPS;
	-----------------

    if  IS_STATIC  then
      PUT( "virtual at 0" );
      if  CODI.DEBUG  then  PUT( tab50 & "; calcul des offsets statiques" ); end if;
      NEW_LINE;
    end	if;

			-------------------------
			TRAITER_LES_DISCRIMINANTS:
    declare
      DSCRMT_DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) );		--| lot 33 : discriminants HERITES compris (TYPE D IS NEW R)
      DSCRMT_DECL		: TREE;
    begin
      if  ALIGNEE  then										--| lot 90 : discriminants et champs
        DISPOSITION_ALIGNEE( TYPE_SPEC, TRUE, STATIC_SIZE );						--| aux octets de la clause
      end if;
      while  not ALIGNEE  and then  not IS_EMPTY( DSCRMT_DECL_S )  loop
        POP( DSCRMT_DECL_S, DSCRMT_DECL );
        declare
	DISCRIMINANT_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
	DISCR_TYPE_DEFN	: TREE		:= D( SM_DEFN, NOM_SIMPLE( D( AS_NAME, DSCRMT_DECL ) ) );		--| lot 93 : (D : STANDARD.INTEGER)
	DISCR_TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, DISCR_TYPE_DEFN );
	DISCRIMINANT_ID	: TREE;
	SIZE_CHAR		: CHARACTER	:= 'x';
        begin
	if  TYPE_SPEC.TY = DN_INTEGER  then
	  SIZE_CHAR := OPER_SIZ_CHAR( TYPE_SPEC );
	end if;
	while  not IS_EMPTY( DISCRIMINANT_ID_S )  loop
	  POP( DISCRIMINANT_ID_S, DISCRIMINANT_ID );

	  declare
	    DISCR_TYPE	: TREE		:= D( SM_OBJ_TYPE, DISCRIMINANT_ID );
	    DISCR_SIZE	: NATURAL;
	  begin
	    if  DISCR_TYPE.TY = DN_PRIVATE  or else  DISCR_TYPE.TY = DN_L_PRIVATE  then
	      DISCR_TYPE := D( SM_TYPE_SPEC, DISCR_TYPE );
	    end if;

	    DISCR_SIZE := DI( CD_IMPL_SIZE, DISCR_TYPE );

	    if DISCR_SIZE < CODI.STORAGE_UNIT then
	      DISCR_SIZE := CODI.STORAGE_UNIT;
	    end if;

	    PUT_LINE( "STATOFS " & PRINT_NAME( D( LX_SYMREP, DISCRIMINANT_ID ) ) & ','
			& INTEGER'IMAGE( ( DISCR_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) & ','
			& INTEGER'IMAGE( STATIC_TYPE_ALIGN_BYTES( DISCR_TYPE ) ) );

	    ALIGN_STATIC_BITS( STATIC_SIZE, DISCR_TYPE );
	    STATIC_SIZE := STATIC_SIZE
		+ CODI.STORAGE_UNIT * ( ( DISCR_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT );
	  end;

	end loop;
        end;
      end loop;

    end		TRAITER_LES_DISCRIMINANTS;
		-------------------------

			------------------
			TRAITER_LES_CHAMPS:
    declare

		-----------------
      procedure	TRAITER_COMP_LIST	( CL : TREE )
      is		-----------------
        V_DECL_S		: SEQ_TYPE	:= LIST( D( AS_DECL_S, CL ) );
        V_DECL		: TREE;
      begin

        while  not IS_EMPTY( V_DECL_S )  loop
	POP( V_DECL_S, V_DECL	);

	if  V_DECL.TY /= DN_NULL_COMP_DECL  then

			----------------
			CHAMPS_REGULIERS:
	  declare
	    COMP_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, V_DECL ) );
	    COMP_ID	: TREE;
	    COMP_TYPE	: TREE;

	  begin
	    while  not IS_EMPTY( COMP_ID_S )  loop
	      POP( COMP_ID_S, COMP_ID );
	      COMP_TYPE := D( SM_OBJ_TYPE, COMP_ID );
	      if  COMP_TYPE.TY = DN_PRIVATE  or  COMP_TYPE.TY = DN_L_PRIVATE  then
	        if  D( SM_TYPE_SPEC, COMP_TYPE ) = TREE_VOID  then				--| LOT 95 : PRIVE DERIVE HORS DU PAQUETAGE
	          COMP_TYPE := FULL_TYPE_VIEW( COMP_TYPE );
	        else
	          COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
	        end if;
	      end if;

	      declare
	        COMP_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	        COMP_TYPE_STR	:constant STRING	:= '_'  & PRINT_NAME( D( LX_SYMREP, COMP_TYPE_NAME ) );
	        COMP_ID_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        COMP_SIZE		: NATURAL;

	      begin
	        if  IS_STATIC  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
		--| Option B : DESCRIPTEUR dans la partie statique (aligne sur 4) ; lot 55 :
		--| N dimensions, disposition d'un patron de type tableau suivie de OFS.
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_TAILLE_N( CODI.DESC_DIMS( COMP_ID ) ) ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_TAILLE_N( CODI.DESC_DIMS( COMP_ID ) ) * CODI.STORAGE_UNIT;

	        elsif  IS_STATIC  and then  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then
		--| Lot 31 : composant record dynamique contraint -- descripteur OFS | TAILLE
		--| (aligne sur 4) ; l'objet composant est dans la zone dynamique.
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_REC ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_REC * CODI.STORAGE_UNIT;

	        elsif  IS_STATIC  then
		COMP_SIZE := STATIC_TYPE_SIZE_BITS( COMP_TYPE );
		if  COMP_SIZE = 0  then
		  PUT_LINE( "; OFFSET NON STATIQUE A FAIRE ; taille inconnue pour " & COMP_ID_STR );
		  raise  PROGRAM_ERROR;
		end if;


		if  COMP_SIZE < CODI.STORAGE_UNIT  then
		  COMP_SIZE := CODI.STORAGE_UNIT;
		end if;

		PUT_LINE( "STATOFS " & COMP_ID_STR & ','
			& INTEGER'IMAGE( ( COMP_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) & ','
			& INTEGER'IMAGE( STATIC_TYPE_ALIGN_BYTES( COMP_TYPE ) ) );

		ALIGN_STATIC_BITS( STATIC_SIZE, COMP_TYPE );
		STATIC_SIZE := STATIC_SIZE
			   + CODI.STORAGE_UNIT * ( ( COMP_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT );

	        else
		CODI.TROU( "CHAMPS_REGULIERS : offset non statique (les offsets SUIVANTS seraient faux)" );	--| vague 5, cat. D
	        end if;
	      end;
	    end loop;
	  end		CHAMPS_REGULIERS;
			----------------
	end if;
        end loop;
			----------------
			CHAMPS_VARIANTES:
        declare
	VP	: TREE := D( AS_VARIANT_PART, CL );
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  declare
	    VAR_S		: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	    VAR_E		: TREE;
	  begin
	    while  not IS_EMPTY( VAR_S )  loop
	      POP( VAR_S, VAR_E );

	      if  VAR_E.TY = DN_VARIANT  then
	        TRAITER_COMP_LIST( D( AS_COMP_LIST, VAR_E ) );
	      end if;
	    end loop;
	  end;
	end if;
        end		CHAMPS_VARIANTES;
			----------------

      end TRAITER_COMP_LIST;
	-----------------

    begin
      if  not ALIGNEE  then										--| lot 90 : deja pose
        TRAITER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );
      end if;

      if  IS_STATIC  and then  EST_DYNAMIQUE  then
        PUT_LINE( "STATOFS __TAILLE, 4, 4" );								--| taille totale de l'OBJET (octets)
        PUT_LINE( "STATOFS __MUTABLE, 4, 4" );								--| /= 0 : objet NON CONTRAINT (taille max,
        STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32 + 64;						--| discriminants modifiables, LRM 3.7.1)
      end if;

      if  IS_STATIC  then
        PUT_LINE( "size = $" );									--| record dynamique : partie STATIQUE seule
        PUT_LINE( "end virtual" );
        PUT_LINE( tab & "LI" & tab & " size*" & IMAGE( CODI.STORAGE_UNIT ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron
        if  not EST_DYNAMIQUE  then									--| pas de taille statique d'OBJET : un
	DI( CD_IMPL_SIZE, TYPE_SPEC, STATIC_SIZE );							--| lecteur non adapte leve bruyamment
        end if;
      end if;


      if  D( SM_SIZE, TYPE_SPEC ) /= TREE_VOID  then
        DI( CD_IMPL_SIZE, TYPE_SPEC, DI( SM_SIZE, TYPE_SPEC ) );
      end if;

    end		TRAITER_LES_CHAMPS;
		------------------

    PUT_LINE( "end namespace" );

			-------------------------------
			CONTROLER_COMPOSANTS_RECORDS:
    declare
	--| Lot 31 (LRM 3.7, 3.7.2) : un composant record dynamique a contrainte FIXE (C : T (1),
	--| sans discriminant englobant) a sa contrainte elaboree avec le type : sa compatibilite
	--| (bornes des composants dependants dans leurs sous-types d'indice) est controlee ICI,
	--| en fabriquant un objet composant d'essai (CONSTRAINT_ERROR a l'elaboration du type).
		-----------
      procedure	CTL_LISTE	( CL :TREE )
      is		-----------
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID	: TREE;
	VP	: TREE;
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;

		------
	function	FIXE	( C :TREE )	return BOOLEAN
	is		------
	  EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  EXP	: TREE;
	begin
	  while  not IS_EMPTY( EXP_S )  loop
	    POP( EXP_S, EXP );
	    if  CODI.CONTIENT_DISCRIMINANT( EXP )  then
	      return  FALSE;
	    end if;
	  end loop;
	  return  TRUE;
	end	FIXE;
		----
      begin
	if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	  return;
	end if;
	DECL_S := LIST( D( AS_DECL_S, CL ) );
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  if  DECL.TY /= DN_NULL_COMP_DECL  then
	    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
	      if  EST_DYNAMIQUE
		and then  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ).TY = DN_CONSTRAINED_RECORD	--| lot 32 : mutable, rien au type
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CODE_OBJET_DYNAMIQUE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ),
					   LIST( D( SM_NORMALIZED_DSCRMT_S, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) ),
					   SUR_LE_TAS => FALSE );
		PUT_LINE( tab & "DROP" );
	      elsif  ID.TY = DN_COMPONENT_ID						--| lot 49 : composant record STATIQUE
		and then  not CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )			--| a contrainte fixe (LRM 3.7.2)
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ).TY = DN_CONSTRAINED_RECORD
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, ID ), COMP_ID => ID, OWNER => TYPE_SPEC,
						      ANONYME_SEUL => TRUE );
	      elsif  ID.TY = DN_COMPONENT_ID						--| lot 88 : composant ACC (E), acces
		and then  D( SM_OBJ_TYPE, ID ).TY = DN_CONSTRAINED_ACCESS			--| contraint anonyme a contrainte fixe
		and then  CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, D( SM_OBJ_TYPE, ID ) ) ).TY = DN_CONSTRAINED_RECORD
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, D( SM_OBJ_TYPE, ID ) ) ) )	--| (LRM 3.7.2, c37211e)
	      then
		DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, ID ), ANONYME_SEUL => TRUE );
	      end if;
	    end loop;
	  end if;
	end loop;
	VP := D( AS_VARIANT_PART, CL );
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      CTL_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
      end	CTL_LISTE;
		---------
    begin
      if  EST_DYNAMIQUE  or else  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then			--| lot 49 : aussi les records statiques
	CTL_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );						--| (derive : controles du parent)
      end if;
    end			CONTROLER_COMPOSANTS_RECORDS;
			----------------------------

    DECLARATIONS.COMPATIBILITES_DIFFEREES( TYPE_SPEC );						--| lot 91 : ACCESS T (E), T incomplet

  end	CODE_RECORD_DECL;
	----------------


  function ROOT_RECORD ( T : TREE ) return TREE is
    R : TREE := FULL_TYPE_VIEW( T );
  begin
    while R.TY = DN_CONSTRAINED_RECORD loop
      R := FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;

    return R;
  end ROOT_RECORD;

		-------------
  function	RACINE_DERIVEE	( NOM, T : TREE )	return TREE
  is		-------------
	--| Lot 31 : TYPE N IS NEW R (C) -- la base de la vue contrainte est le record DERIVE
	--| anonyme, dont le nom source est N lui-meme et qui n'a pas de disposition propre
	--| (alias de N sur N : symboles introuvables, derrec1).  Remonter SM_DERIVED jusqu'au
	--| record qui porte la disposition (representation identique, LRM 3.4).
	--| Lot 102 : pour le type complet d'un prive, le record derive porte le nom du PRIVE
	--| (SM_FIRST du nom complet, LRM 7.4.1) : PRIVE ... ; TYPE P IS NEW CREC.
    R	: TREE	:= ROOT_RECORD( T );
    PREMIER	: TREE	:= NOM;
  begin
    if  NOM.PT = P  and then  A_ATTRIBUT( SM_FIRST, NOM )  and then  D( SM_FIRST, NOM ) /= TREE_VOID  then
      PREMIER := D( SM_FIRST, NOM );
    end if;
    while  R.TY = DN_RECORD
      and then  ( D( XD_SOURCE_NAME, R ) = NOM  or else  D( XD_SOURCE_NAME, R ) = PREMIER )
      and then  D( SM_DERIVED, R ) /= TREE_VOID
    loop
      R := ROOT_RECORD( D( SM_DERIVED, R ) );
    end loop;
    return  R;
  end	RACINE_DERIVEE;
	--------------

		----------------------------
  procedure	CODE_CONSTRAINED_RECORD_DECL  ( TYPE_NAME : TREE; TYPE_SPEC : TREE )
  is
    TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );


    BASE_REC	: TREE		:= RACINE_DERIVEE( TYPE_NAME, TYPE_SPEC );				--| lot 31
    BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
    BASE_STR	: constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, BASE_NAME ) );

  procedure EMIT_BASE_PREFIX is
  begin
    REGIONS_PATH( BASE_NAME );
    PUT( BASE_STR );
  end EMIT_BASE_PREFIX;

  procedure EMIT_ALIAS ( NAME : STRING ) is
  begin
    PUT( NAME & " = " );
    EMIT_BASE_PREFIX;
    PUT_LINE( "." & NAME );
  end EMIT_ALIAS;

  procedure EMIT_COMP_LIST_ALIASES ( CL : TREE ) is
    V_DECL_S : SEQ_TYPE;
    V_DECL   : TREE;
  begin
    if CL = TREE_VOID or else CL = TREE_NIL then
      return;
    end if;

    V_DECL_S := LIST( D( AS_DECL_S, CL ) );

    while not IS_EMPTY( V_DECL_S ) loop
      POP( V_DECL_S, V_DECL );

      if V_DECL.TY /= DN_NULL_COMP_DECL then
        declare
	COMP_ID_S : SEQ_TYPE := LIST( D( AS_SOURCE_NAME_S, V_DECL ) );
	COMP_ID	: TREE;
        begin
	while not IS_EMPTY( COMP_ID_S ) loop
	  POP( COMP_ID_S, COMP_ID );
	  EMIT_ALIAS( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
	end loop;
        end;
      end if;
    end loop;

    declare
      VP : TREE := D( AS_VARIANT_PART, CL );
    begin
      if VP /= TREE_VOID and then VP /= TREE_NIL then
        declare
	VAR_S : SEQ_TYPE := LIST( D( AS_VARIANT_S, VP ) );
	VAR_E : TREE;
        begin
	while not IS_EMPTY( VAR_S ) loop
	  POP( VAR_S, VAR_E );

	  if VAR_E.TY = DN_VARIANT then
	    EMIT_COMP_LIST_ALIASES( D( AS_COMP_LIST, VAR_E ) );
	  end if;
	end loop;
        end;
      end if;
    end;
  end EMIT_COMP_LIST_ALIASES;

begin
  if BASE_REC.TY /= DN_RECORD then
    PUT_LINE( "; CODE_CONSTRAINED_RECORD_DECL : base non record "
	  & NODE_NAME'IMAGE( BASE_REC.TY ) );
    raise PROGRAM_ERROR;
  end if;

  DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
  DB( CD_COMPILED, TYPE_SPEC, TRUE );

  declare										--| lot 102 : TYPE N IS NEW R (C), N prive
    R	: TREE	:= ROOT_RECORD( TYPE_SPEC );						--| ou non : le record derive anonyme
  begin											--| (nom source N) n'a pas de disposition
    while  R /= BASE_REC  and then  R.TY = DN_RECORD						--| propre ; il est designe par N, dont le
      and then  ( D( CD_LEVEL, R ).PT = P  and then  D( CD_LEVEL, R ).TY = DN_VIRGIN )		--| namespace ci-dessous porte use__info,
    loop											--| SIZ__, size et les composants (resultat
      DI( CD_LEVEL, R, INTEGER( CODI.CUR_LEVEL ) );						--| de fonction, patron d'objet)
      DB( CD_COMPILED, R, TRUE );
      exit when  D( SM_DERIVED, R ) = TREE_VOID;
      R := ROOT_RECORD( D( SM_DERIVED, R ) );
    end loop;
  end;

  if D( CD_IMPL_SIZE, BASE_REC ) /= TREE_VOID then
    DI( CD_IMPL_SIZE, TYPE_SPEC, DI( CD_IMPL_SIZE, BASE_REC ) );
  end if;

  if CODI.DEBUG then
    NEW_LINE;
    PUT_LINE( tab50 & "; " & TYPE_STR & " CONSTRAINED RECORD VIEW" );
  end if;

  PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
  PUT_LINE( "namespace " & TYPE_STR );

  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
    and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC
  then										--| lot 51 (LRM 3.7.4) : sous-type CONTRAINT
    PUT_LINE( "VAR use__info, " & CODI.T_ADR );						--| d'un record a defauts -- patron PROPRE,
    PUT_LINE( "VAR SIZ__, D" );								--| disposition de celui du type, _CONTR = 1 ;
												--| chaque nom a le sien (SUBTYPE T IS S :
												--| noeud partage, XD_SOURCE_NAME renomme)
    PUT_LINE( "VAR _CONTR, D" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, BASE_REC ) ) & ", " );
    EMIT_BASE_PREFIX;
    PUT_LINE( ".SIZ__" );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "LI" & tab & "1" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", _CONTR" );

  else
    PUT( "use__info = " );
    EMIT_BASE_PREFIX;
    PUT_LINE( ".use__info" );

    PUT( "SIZ__ = " );								-- objet d'un sous-type NOMME :
    EMIT_BASE_PREFIX;								-- COMPILE_RECORD_VAR lit <sous-type>.SIZ__
    PUT_LINE( ".SIZ__" );
  end if;

  PUT( "SIZ = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".SIZ__" );

  PUT( "size = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".size" );

  -- Discriminants du record racine.
  declare
    DSCRMT_DECL_S : SEQ_TYPE := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    DSCRMT_DECL   : TREE;
  begin
    while not IS_EMPTY( DSCRMT_DECL_S ) loop
      POP( DSCRMT_DECL_S, DSCRMT_DECL );

      declare
        DISCR_ID_S : SEQ_TYPE := LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
        DISCR_ID   : TREE;
      begin
        while not IS_EMPTY( DISCR_ID_S ) loop
	POP( DISCR_ID_S, DISCR_ID );
	EMIT_ALIAS( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
        end loop;
      end;
    end loop;
  end;

  -- Composants ordinaires et variants du record racine.
  EMIT_COMP_LIST_ALIASES( D( SM_COMP_LIST, BASE_REC ) );
  if  CODI.EST_RECORD_DYNAMIQUE( BASE_REC )  then						--| lot 31 : champs caches de l'option B
    EMIT_ALIAS( "__TAILLE" );								--| (TYPE N IS NEW R (C) d'un record dynamique)
    EMIT_ALIAS( "__MUTABLE" );
  end if;

  -- LRM 3.7.2 : contrainte evaluee UNE fois, controlee, rangee (<vue>.__D_x)
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME  then
    EXPRESSIONS.ELABORER_DISCRIMINANTS( TYPE_SPEC );
  end if;

  PUT_LINE( "end namespace" );

  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME		--| lot 34 (LRM 3.7.2) : compatibilite de la
    and then  CODI.EST_RECORD_DYNAMIQUE( BASE_REC )						--| contrainte d'un record dynamique controlee
  then												--| a l'elaboration du sous-type : objet d'essai
    if  ( D( CD_COMPILED, BASE_REC ).PT = P  and then  D( CD_COMPILED, BASE_REC ).TY = DN_VIRGIN )	--| lot 93 : base privee pas encore completee
      or else  not DB( CD_COMPILED, BASE_REC )
    then
      DECLARATIONS.CONTROLER_COMPATIBILITE( TYPE_SPEC );						--| (SUBTYPE C IS P (2) dans la partie
    else												--| visible, cc3605a) : pas de patron -- les
    DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) ),	--| valeurs seules
				       SUR_LE_TAS => FALSE );
    PUT_LINE( tab & "DROP" );
    end if;
  elsif  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME	--| lot 49 : record STATIQUE (LRM 3.7.2),
  then												--| composants a contrainte dependante
    DECLARATIONS.CONTROLER_COMPATIBILITE( TYPE_SPEC );
  end if;

  end	CODE_CONSTRAINED_RECORD_DECL;
	----------------------------


				----------------
  procedure			CODE_ACCESS_DECL		( TYPE_DECL :TREE )
  is				----------------
    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    TYPE_STR		: constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
    RAW_DESIG_TYPE		: TREE		:= D( SM_DESIG_TYPE, TYPE_SPEC );
    DESIG_TYPE		: TREE		:= RAW_DESIG_TYPE;
    DESIG_IS_FORWARD	: BOOLEAN		:= FALSE;
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

  begin
    DI( CD_LEVEL,	   TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,   TYPE_SPEC, TRUE );

    if  SUFFIXE_PORTEUR( RAW_DESIG_TYPE ) = "__desig"  then						--| lot 84 : ACCESS INTEGER RANGE L .. R :
      DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( RAW_DESIG_TYPE ), RAW_DESIG_TYPE );		--| designe scalaire porte (_A__desig),
    end if;												--| elabore avant l'espace du type

  --  Le type access lui-même est complet immédiatement :
  --  sa représentation est toujours un pointeur machine.
  --  En revanche, le type désigné peut encore être une vue privée
  --  ou un incomplete.

    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
      if  D( SM_TYPE_SPEC, DESIG_TYPE ) = TREE_VOID  then
        exit;
      end if;

      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
    end loop;

    --  Si le type désigné est incomplet, l'access type est légalement
    --  déclaré avant le full type. On utilise alors le full type comme
    --  source du use_info, mais sans le marquer compilé.
    if  DESIG_TYPE.TY = DN_INCOMPLETE  then
			--------------------
			ACCESS_TO_INCOMPLETE:
      declare
        FULL_DESIG_TYPE : TREE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
      begin
        if  FULL_DESIG_TYPE /= TREE_VOID  then
	DESIG_TYPE := FULL_DESIG_TYPE;

	--  Le full type sera codé plus tard dans la même partie déclarative.
	--  On initialise seulement son niveau pour permettre la référence
	--  forward à CELL.use__info.
	DI( CD_LEVEL, DESIG_TYPE, INTEGER( CODI.CUR_LEVEL ) );
        end if;
      end		ACCESS_TO_INCOMPLETE;
		--------------------
    end if;

    if  DESIG_TYPE /= TREE_VOID
	and then DESIG_TYPE.TY /= DN_PRIVATE
	and then DESIG_TYPE.TY /= DN_L_PRIVATE
	and then DESIG_TYPE.TY /= DN_INCOMPLETE
    then
      if  D( CD_LEVEL, DESIG_TYPE ).PT = P  and then  D( CD_LEVEL, DESIG_TYPE ).TY = DN_VIRGIN  then
      --  Cas : access vers un full type connu sémantiquement,
      --  mais déclaré/codé plus loin dans la même région.
        DI( CD_LEVEL, DESIG_TYPE, INTEGER( CODI.CUR_LEVEL ) );
        DESIG_IS_FORWARD := TRUE;
      end if;
    end if;

    if  CODI.DEBUG  then
      NEW_LINE;
      PUT_LINE( tab50 & "; " & TYPE_STR & " ACCESS TYPE INFO" );
    end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );

    PUT_LINE( "VAR use__info, " & CODI.T_ADR );
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de patron
    PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
    CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
    PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );							-- Taille de patron

    if  D( SM_STORAGE_SIZE, TYPE_SPEC ) /= TREE_VOID  then						--| lot 90 : compteur de la collection
      PUT_LINE( "VAR COLL__, " & CODI.T_MOT );								--| a clause T'STORAGE_SIZE (octets
      PUT_LINE( tab & "LI" & tab & '0' );								--| alloues ; ALLOCATEURS.ALLOUER)
      PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", COLL__" );
    end if;

    PUT_LINE( "VAR DESIG__u, " & CODI.T_ADR );

    if  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE
	or else  DESIG_TYPE.TY = DN_INCOMPLETE  or else  DESIG_TYPE = TREE_VOID
    then
    --  Patron désigné encore indisponible.
    --  Suffisant pour les déclarations pures de A33003A.
      PUT_LINE( tab & "LI" & tab & "0" );

    else
      declare
        DESIG_NAME  : TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
        DESIG_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, DESIG_NAME ) );
        DESIG_LVL	:constant INTEGER	:= DI( CD_LEVEL, DESIG_TYPE );

      begin
        if  DESIG_IS_FORWARD  then
         --  Important : ne pas faire La ..., use__info ici.
         --  Le code de TA est exécuté avant l'initialisation de TD.use__info.
         --  On stocke donc directement le pointeur vers le bloc use_info.
	if  DESIG_TYPE.TY = DN_ENUMERATION  then
	  PUT( tab & "LCA" & tab );									-- CONSTANTE
	  REGIONS_PATH( DESIG_NAME );
	  PUT_LINE( DESIG_STR & ".SIZ" );								-- Defini par STR
	else
	  PUT( tab & "LVA" & tab & IMAGE( DESIG_LVL ) & ", " );
	  REGIONS_PATH( DESIG_NAME );
	  PUT_LINE( DESIG_STR & ".SIZ__" );								-- SIZ__ en patron
	end if;

        elsif  SUFFIXE_PORTEUR( DESIG_TYPE )'LENGTH > 0  then						--| lot 84
	PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( TYPE_INFO_STR( DESIG_TYPE ) & ".use__info" );
        else
	PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & ".use__info" );
        end if;
      end;
    end if;

    PUT_LINE( tab & "SA" & tab & LVL_STR & ", DESIG__u" );

    -- access R (e) : contrainte ANONYME du designe, elaboree ici (<type>.__D_x)
    if  RAW_DESIG_TYPE.TY = DN_CONSTRAINED_RECORD
      and then  not ( D( XD_SOURCE_NAME, RAW_DESIG_TYPE ).TY = DN_SUBTYPE_ID
		  and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, RAW_DESIG_TYPE ) ) = RAW_DESIG_TYPE )
    then
      EXPRESSIONS.ELABORER_DISCRIMINANTS( RAW_DESIG_TYPE );
    end if;
    PUT_LINE( "end namespace" );

  end	CODE_ACCESS_DECL;


			----------------------
  procedure		CONTROLE_ACCES_TABLEAU	( T :TREE )
  is			----------------------
	--| Lot 92 (LRM 3.3.2, 3.6.1) : TYPE T IS NEW ACC (L .. R), SUBTYPE S IS ACC (L .. R) --
	--| la contrainte d'indice du designe ANONYME est compatible avec les sous-types
	--| d'indice : bornes relues dans le patron du designe s'il est elabore (lot 82),
	--| sinon evaluees (CONTROLER_INDICES_TABLEAU, via CONTROLER_COMPATIBILITE).
    DES	: TREE;
  begin
    if  T.TY /= DN_CONSTRAINED_ACCESS  then
      return;
    end if;
    DES := D( SM_DESIG_TYPE, T );
    if  FULL_TYPE_VIEW( DES ).TY /= DN_CONSTRAINED_ARRAY
      or else  ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
	       and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
    then
      return;
    end if;
    if  SUFFIXE_PORTEUR( DES ) = "__desig"  then						--| patron du designe deja elabore
      declare										--| (lot 82) : ses bornes, pas une
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );					--| seconde evaluation (anon1)
        PATRON	:constant STRING	:= TYPE_INFO_STR( DES );
        BASE_IDX	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( DES ) ) ) ) );
        IDX_B	: TREE;
        K	: NATURAL		:= 0;
      begin
        if  not CODI.CHECKS_ENABLED  then
	return;
        end if;
        while  not IS_EMPTY( BASE_IDX )  loop
	POP( BASE_IDX, IDX_B );
	K := K + 1;
	if  IDX_B.TY = DN_INDEX
	  and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) ) ) ) ) <= 32
	then
	  IDX_B := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) );
	  CODE_COMPATIBILITE_BORNES( IDX_B, IDX_B, "LD",
			LVL & ", " & PATRON & "._FST_" & IMAGE( K ), LVL & ", " & PATRON & "._LST_" & IMAGE( K ) );
	end if;
        end loop;
      end;
    else
      DECLARATIONS.CONTROLER_COMPATIBILITE( T );
    end if;
  end	CONTROLE_ACCES_TABLEAU;
	----------------------
	----------------


			-----------------------------
  procedure		CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING )
  is			-----------------------------
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    CODE_COMPATIBILITE_BORNES( TYPE_SPEC, MARQUE, "",						--| "" : OPER_LOAD_STR( TYPE_SPEC ), pris
			 LVL_STR & ", " & NOM & ".FST", LVL_STR & ", " & NOM & ".LST" );
  end	CODE_COMPATIBILITE_INTERVALLE;
	-----------------------------


			-------------------------
  procedure		CODE_COMPATIBILITE_BORNES	( TYPE_SPEC, MARQUE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING )
  is			-------------------------
	-- Lot 66 (LRM 3.3.2, 3.5) : une contrainte d'intervalle NON NULLE est compatible
	-- avec le sous-type MARQUE de l'indication si ses deux bornes appartiennent a
	-- l'intervalle de MARQUE ; sinon CONSTRAINT_ERROR a l'elaboration.  Les bornes
	-- de la contrainte viennent d'etre rangees (lot 87 : en FST_ADR, LST_ADR,
	-- lues par CHARGE).  MARQUE egale a sa base (INTEGER, FLOAT, formel
	-- generique) : pas de controle.
    FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;
    MARQUE_NOM	: TREE;
    MARQUE_LVL	: INTEGER;

  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;
    if  MARQUE = TREE_VOID  or else  MARQUE.TY /= TYPE_SPEC.TY
      or else  MARQUE = D( SM_BASE_TYPE, MARQUE )
    then
      return;
    end if;
    MARQUE_NOM := D( XD_SOURCE_NAME, MARQUE );
    if  MARQUE_NOM = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, MARQUE ) )				--| marque sans patron propre (meme critere
      and then  ( MARQUE_NOM.TY not in CLASS_TYPE_NAME						--| que l'elision du controle de gamme)
	        or else  D( SM_TYPE_SPEC, MARQUE_NOM ) /= MARQUE )
    then
      return;
    end if;
    if  MARQUE.TY = DN_ENUMERATION  then							--| lot 87 : formel discret (<>) -- sans
      declare											--| litteraux, pas de charge connue
        B	: TREE	:= D( SM_BASE_TYPE, MARQUE );						--| (cc3408c)
      begin
        if  B = TREE_VOID  or else  B = TREE_NIL  then
	B := MARQUE;
        end if;
        if  B.TY /= DN_ENUMERATION
	or else  D( SM_LITERAL_S, B ) = TREE_VOID  or else  D( SM_LITERAL_S, B ) = TREE_NIL
	or else  IS_EMPTY( LIST( D( SM_LITERAL_S, B ) ) )
        then
	return;
        end if;
      end;
    end if;
    MARQUE_LVL := DI( CD_LEVEL, MARQUE );

    declare
      NULLE	:constant STRING	:= LABEL_STR( NEW_LABEL );					--| etiquette prise seulement si le controle est
      CHARGE_M	:constant STRING	:= OPER_LOAD_STR( MARQUE );					--| emis (numerotation des etiquettes stable)

		-----------
      function	CHARGE_B	return STRING								--| lot 87 : "" -- charge du type de la
      is		-----------								--| contrainte, apres les filtres (un
      begin											--| formel generique n'en a pas)
        if  CHARGE = ""  then
	return  OPER_LOAD_STR( TYPE_SPEC );
        end if;
        return  CHARGE;
      end	CHARGE_B;
	-----------

		-----------
      procedure	BORNE_MARQUE	( CHAMP :STRING )
      is		-----------
      begin
        PUT( tab & CHARGE_M & tab & IMAGE( MARQUE_LVL ) & ", " );
        if  MARQUE_LVL /= INTEGER( CODI.CUR_LEVEL )
	or else  D( XD_REGION, MARQUE_NOM ).TY = DN_PACKAGE_ID
        then
	REGIONS_PATH( MARQUE_NOM );
        end if;
        PUT_LINE( TYPE_INFO_STR( MARQUE ) & '.' & CHAMP );
      end	BORNE_MARQUE;
	-----------

    begin
      PUT_LINE( tab & CHARGE_B & tab & FST_ADR );
      PUT_LINE( tab & CHARGE_B & tab & LST_ADR );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & NULLE );								--| intervalle nul : toujours compatible
      PUT_LINE( tab & CHARGE_B & tab & FST_ADR );
      BORNE_MARQUE( "FST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & CHARGE_B & tab & LST_ADR );
      BORNE_MARQUE( "LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( NULLE & ':' );
    end;

  end	CODE_COMPATIBILITE_BORNES;
	-------------------------


				--^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL_1		( SUBTYPE_DECL :TREE );

			--^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE )
  is				---------------------
	--| Lot 93 : SUBTYPE S IS T, T tableau, sans contrainte -- le frontal ne renomme plus
	--| le noeud de T (cc1301a) : S partage le noeud, qui garde son niveau (les patrons
	--| de T sont lus a son niveau, cc3224a).  Comme le record (lot 33) et le scalaire
	--| (PARTAGE, lot 67).
    SUBTYPE_ID	: TREE		:= D( AS_SOURCE_NAME, SUBTYPE_DECL );
    TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, SUBTYPE_ID );
    NIVEAU	: TREE;
  begin
    if  ( TYPE_SPEC.TY = DN_ARRAY  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY )
      and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID
      and then  not ( D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN )
    then
      NIVEAU := D( CD_LEVEL, TYPE_SPEC );
      CODE_SUBTYPE_DECL_1( SUBTYPE_DECL );
      D( CD_LEVEL, TYPE_SPEC, NIVEAU );
    else
      if  ( TYPE_SPEC.TY = DN_ARRAY  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY			--| noeud jamais compile qui n'est pas
	  or else  TYPE_SPEC.TY in CLASS_SCALAR )
        and then  D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN
        and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID					--| celui du type nomme (copie d'une
        and then  D( XD_SOURCE_NAME, TYPE_SPEC ).TY in CLASS_TYPE_NAME				--| instance, cc3224a) : il est au
        and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC			--| sous-type, qui le nomme
      then
        D( XD_SOURCE_NAME, TYPE_SPEC, SUBTYPE_ID );
      end if;
      CODE_SUBTYPE_DECL_1( SUBTYPE_DECL );
    end if;
  end	CODE_SUBTYPE_DECL;
	-----------------

			--^^^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL_1		( SUBTYPE_DECL :TREE )
  is				---------------------

    SUBTYPE_ID		: TREE		:= D( AS_SOURCE_NAME, SUBTYPE_DECL) ;
    TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, SUBTYPE_ID );
    SUBTYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID	) );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    PARTAGE		: BOOLEAN		:= FALSE;					--| SUBTYPE S IS T scalaire sans contrainte :
    NIVEAU_PARTAGE	: INTEGER		:= 0;					--| TYPE_SPEC est le noeud de T
  begin
    if  TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE  then
      if  CODI.DEBUG  then
        PUT_LINE( "; CODE_SUBTYPE_DECL : skip PRIVATE subtype " & SUBTYPE_STR & " (deferred to full type)" );
      end if;
      return;

    elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then
      if  CODI.DEBUG  then
        PUT_LINE( "; CODE_SUBTYPE_DECL : skip INCOMPLETE subtype " & SUBTYPE_STR & " (deferred to full type)" );
      end if;
      return;
    end if;

    if  TYPE_SPEC.TY = DN_RECORD  then
			--| subtype SS is S, S record : TYPE_SPEC EST le noeud de S (aucun
			--| noeud neuf).  Ne pas ecraser son CD_LEVEL ; exporter les alias
			--| de la vue (<SS>.size, .SIZ__, .use__info, champs) que lisent
			--| les sites qui nomment le sous-type (COMPILE_RECORD_VAR...).
      declare
        BASE	: TREE	:= D( SM_BASE_TYPE, TYPE_SPEC );
        MARQUE	: TREE	:= D( AS_NAME, D( AS_SUBTYPE_INDICATION, SUBTYPE_DECL ) );
        TYPE_ID	: TREE	:= TREE_VOID;
      begin
        if  MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_SELECTED  then
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	TYPE_ID := D( SM_DEFN, MARQUE );
        end if;
        if  D( XD_SOURCE_NAME, TYPE_SPEC ) = SUBTYPE_ID
	and then  TYPE_ID /= TREE_VOID  and then  TYPE_ID.TY = DN_TYPE_ID
	and then  D( SM_TYPE_SPEC, TYPE_ID ) = TYPE_SPEC
        then											--| noeud du TYPE renomme au nom du sous-type
	D( XD_SOURCE_NAME, TYPE_SPEC, TYPE_ID );						--| par l'analyse : rendre son nom au type
        end if;

        if  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID  then				--| noeud PARTAGE avec le type
	declare
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );
	begin
	  CODE_CONSTRAINED_RECORD_DECL( SUBTYPE_ID, TYPE_SPEC );
	  DI( CD_LEVEL, TYPE_SPEC, NIVEAU );
	end;
	return;

        elsif  BASE /= TREE_VOID  and then  BASE /= TYPE_SPEC  and then  BASE.TY = DN_RECORD  then	--| COPIE nommee du sous-type :
	declare										--| alias vers la base
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, BASE );
	begin
	  CODE_CONSTRAINED_RECORD_DECL( SUBTYPE_ID, BASE );
	  DI( CD_LEVEL, BASE, NIVEAU );
	  DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
	  DB( CD_COMPILED, TYPE_SPEC, TRUE );
	  if  D( CD_IMPL_SIZE, BASE ) /= TREE_VOID  then
	    DI( CD_IMPL_SIZE, TYPE_SPEC, DI( CD_IMPL_SIZE, BASE ) );
	  end if;
	end;
	return;
        end if;
      end;
    end if;

    if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
	or else  TYPE_SPEC.TY = DN_FLOAT  or else  TYPE_SPEC.TY = DN_FIXED )
      and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID
      and then  not ( D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN )
    then											--| le niveau reste celui du type nomme :
      PARTAGE := TRUE;										--| ses bornes sont lues par _T, au niveau de T
      NIVEAU_PARTAGE := DI( CD_LEVEL, TYPE_SPEC );						--| (piege : sous-type d'un actuel dans une
      NOTER_NIVEAU_SOUS_TYPE( SUBTYPE_ID, INTEGER( CODI.CUR_LEVEL ) );				--| instance copiee, niveau plus profond) ;
    end if;											--| S'FIRST lit _S a son niveau

    if  not PARTAGE  then										--| lot 67 : le noeud partage garde son niveau
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );					--| PENDANT l'emission aussi (base = noeud
    end if;											--| d'une enumeration : PARENT__u, c35502e)
    DB( CD_COMPILED,  TYPE_SPEC, TRUE );

    if  TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION  then
      declare									-- representation = celle de la base :
        BASE	: TREE	:= D( SM_BASE_TYPE, TYPE_SPEC );				-- recopier pour les lecteurs directs
      begin									-- de CD_IMPL_SIZE (COMP_SIZE_BITS...)
        if  BASE /= TREE_VOID  and then  BASE /= TREE_NIL  then
	DI( CD_IMPL_SIZE, TYPE_SPEC, DI( CD_IMPL_SIZE, BASE ) );
        end if;
      end;
    end if;

    if  TYPE_SPEC.TY = DN_INTEGER  then
				---------------
				INTEGER_SUBTYPE:
      declare
        SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INT_RANGE		: TREE		:= D( SM_RANGE, TYPE_SPEC );
        LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
        BASETYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP,
					   D( XD_SOURCE_NAME, BASE_TYPE ) ) );
      begin
        if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & SUBTYPE_STR & " INTEGER SUBTYPE INFO" ); end if;

        PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
        PUT_LINE( "namespace " & SUBTYPE_STR );

        PUT_LINE( "VAR use__info, " & CODI.T_ADR );
        PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );						-- Adresse debut de patron
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( INT_RANGE, IS_LAST => FALSE );		--| lot 80 : aussi X'RANGE
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( INT_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

        PUT_LINE( "VAR PARENT__u, " & CODI.T_ADR );
        PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) ) );
        PUT_LINE(  BASETYPE_STR & ".use__info"	);
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );

        PUT_LINE( "end namespace" );

      end		INTEGER_SUBTYPE;
		---------------

    elsif  TYPE_SPEC.TY = DN_ENUMERATION  then
				-------------------
				ENUMERATION_SUBTYPE:
      declare
        SIZE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        ENUM_RANGE		: TREE		:= D( SM_RANGE, TYPE_SPEC );
        LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
        BASETYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP,
					   D( XD_SOURCE_NAME, BASE_TYPE ) ) );
      begin

        if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & SUBTYPE_STR & " ENUMERATION SUBTYPE INFO" ); end if;

        PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
        PUT_LINE( "namespace " & SUBTYPE_STR );

        PUT_LINE( "VAR use__info, " & CODI.T_ADR );
        PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );						-- Adresse debut patron
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );

			--| Lot 29 : disposition de STANDARD._ENUM_USE_INFO et du bloc d'un type
			--| enumere (END_BLOC_DEF) -- SIZ@0, FST@4, LST@8 (D), doublet des
			--| IMAGES du type de base @16 / @24, puis PARENT__u @32.  Le code
			--| generique lit FST / LST en D a +4 / +8 (GENERIC_FIRST_LAST) et
			--| ENUMERATION_IO les images a +16 sur l'info de l'ACTUEL : avec un
			--| SOUS-TYPE actuel il lisait des octets voisins (FST, LST d'un octet)
			--| et de la memoire au-dela du patron.  Les lectures symboliques
			--| (L<taille> _S.FST) restent justes : poids faible en tete.
        PUT_LINE( "VAR FST, D" );
        PUT_LINE( "VAR LST, D" );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ENUM_RANGE, IS_LAST => FALSE );		--| lot 80 : aussi X'RANGE
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ENUM_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", LST" );

        PUT_LINE( "VAR IMAGES__d, " & CODI.T_ADR );						-- @16 : doublet des images
        PUT_LINE( "VAR IMAGES__i, " & CODI.T_ADR );						-- @24   du type de base
        PUT_LINE( "VAR PARENT__u, " & CODI.T_ADR );						-- @32
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE(  BASETYPE_STR & ".use__info"	);
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  " & CODI.OFS_IMAGES );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__d" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  " & CODI.OFS_IMAGES_INFO );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__i" );

        PUT_LINE( "end namespace" );

      end		ENUMERATION_SUBTYPE;
		-------------------

    elsif  TYPE_SPEC.TY = DN_FLOAT  then
			------------
			GARDE_FORMEL:
  declare
    FLOAT_RANGE : TREE := D( SM_RANGE, TYPE_SPEC );
    BASE_TYPE   : TREE := D( SM_BASE_TYPE, TYPE_SPEC );
  begin
    if FLOAT_RANGE = TREE_VOID then
      -- Cas typique : SUBTYPE SF IS F; où F est un type formel flottant.
      -- Ne surtout pas chercher AS_EXP1/AS_EXP2.
      if CODI.DEBUG then
        PUT_LINE( "; CODE_SUBTYPE_DECL : FLOAT subtype without range "
	      & SUBTYPE_STR & " treated as alias" );
      end if;

      -- Minimalement : le type est connu/compilé, mais aucun patron FST/LST
      -- propre n'est généré.
      DB( CD_COMPILED, TYPE_SPEC, TRUE );
      if  PARTAGE  then
        DI( CD_LEVEL, TYPE_SPEC, NIVEAU_PARTAGE );
      end if;
      return;
    end if;

  end	GARDE_FORMEL;
	------------

				-------------
				FLOAT_SUBTYPE:
      declare
        FLOAT_RANGE		: TREE		:= D( SM_RANGE, TYPE_SPEC );
        EXP_FST		: TREE		:= D( AS_EXP1, FLOAT_RANGE );
        EXP_LST		: TREE		:= D( AS_EXP2, FLOAT_RANGE );
        BASE_TYPE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
        BASETYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE_TYPE ) ) );
      begin
        if  CODI.DEBUG  then
	NEW_LINE;
	PUT_LINE( tab50 & "; " & SUBTYPE_STR & " FLOAT SUBTYPE INFO" );
        end if;

        PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
        PUT_LINE( "namespace " & SUBTYPE_STR );

        PUT_LINE( "VAR use__info, " & CODI.T_ADR );
        PUT_LINE( "VAR SIZ__, D" );									-- VAR taille patron
        PUT_LINE( "VAR FST, " & CODI.T_MOT );
        PUT_LINE( "VAR LST, " & CODI.T_MOT );

        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );						-- Adresse debut patron
        PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );

        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron

        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
        PUT_LINE( tab & "S" & CODI.T_MOT & tab & LVL_STR & ", LST" );

        EMIT_FLOAT_MODEL_INFO( LVL_STR, TYPE_SPEC );						-- DIGITS .. BASE_MANTISSA, avant PARENT__u

        PUT_LINE( "VAR PARENT__u, " & CODI.T_ADR );
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE( BASETYPE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );

        PUT_LINE( "end namespace" );

      end		FLOAT_SUBTYPE;
		-------------

    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY
    then
      PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
      PUT( "namespace " & SUBTYPE_STR );
      if  CODI.DEBUG  then PUT( tab50 & "; " & SUBTYPE_STR & " CONSTRAINED ARRAY SUBTYPE INFO" ); end if;
      NEW_LINE;

      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, SUBTYPE_DECL ) ) );

    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then
      CODE_CONSTRAINED_RECORD_DECL( SUBTYPE_ID, TYPE_SPEC );

    elsif  TYPE_SPEC.TY = DN_FIXED  then
      EMIT_FIXED_TYPE_INFO( SUBTYPE_STR, LVL_STR, TYPE_SPEC );

    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
			--| subtype A3 is ACC (e) : contrainte du designe evaluee UNE
			--| fois, controlee, rangee (<sous-type>.__D_x) -- LRM 3.3.2
      PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
      PUT_LINE( "namespace " & SUBTYPE_STR );
      declare
        DES	: TREE	:= D( SM_DESIG_TYPE, TYPE_SPEC );
        BASE	: TREE	:= D( SM_BASE_TYPE, TYPE_SPEC );
      begin
        PUT_LINE( "VAR use__info, " & CODI.T_ADR );						--| patron d'acces, comme le type (CODE_ACCESS_DECL) :
        PUT_LINE( "VAR SIZ__, D" );								--| lu par un allocateur dont le designe est ce
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );					--| sous-type (NEW CA_UR'(...), c48009c)
        PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );
        PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
        CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22
        PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( "VAR DESIG__u, " & CODI.T_ADR );
        if  BASE.TY = DN_ACCESS  and then  D( XD_SOURCE_NAME, BASE ).TY = DN_TYPE_ID  then		--| patron du designe : celui de la base nommee
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	  PUT_LINE( TYPE_INFO_STR( BASE ) & ".DESIG__u" );
        else
	  PUT_LINE( tab & "LI" & tab & "0" );
        end if;
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", DESIG__u" );
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );					-- designe ANONYME seulement
        end if;
      end;
      PUT_LINE( "end namespace" );
      CONTROLE_ACCES_TABLEAU( TYPE_SPEC );								--| lot 92 : ACC (L .. R) (c34011b)

    elsif  TYPE_SPEC.TY = DN_ARRAY  then							--| SUBTYPE STR IS STRING : le noeud est celui de la
      CODE_UNCONSTRAINED_ARRAY_DECL( SUBTYPE_DECL, MARQUER => FALSE );				--| base ; patron _STR propre au nom (STR (5 .. 9)
											--| y lit _STR.FST_1 ; c36205)
    else
      PUT_LINE( ";  CODE_SUBTYPE_DECL : TYPE_SPEC.TY PAS FAIT " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
    end if;

    if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
	or else  TYPE_SPEC.TY = DN_FLOAT  or else  TYPE_SPEC.TY = DN_FIXED )
      and then  not PARTAGE
    then											--| lot 66 : contrainte d'intervalle ecrite,
      declare										--| compatible avec la marque (LRM 3.3.2)
        INDICATION	: TREE	:= D( AS_SUBTYPE_INDICATION, SUBTYPE_DECL );
        CONTRAINTE	: TREE	:= D( AS_CONSTRAINT, INDICATION );
        MARQUE	: TREE	:= D( AS_NAME, INDICATION );
        MARQUE_SPEC	: TREE	:= TREE_VOID;
      begin
        if  MARQUE.TY = DN_SELECTED  then
	MARQUE := D( AS_DESIGNATOR, MARQUE );
        end if;
        if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
        then
	MARQUE_SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) );
        end if;

        if  MARQUE_SPEC /= TREE_VOID  and then  MARQUE_SPEC.TY = TYPE_SPEC.TY
	and then  CODI.CHECKS_ENABLED
        then
	if  CONTRAINTE.TY = DN_FLOAT_CONSTRAINT						--| LRM 3.5.7 : DIGITS au plus celui de la marque
	  and then  MODELE_FLOTTANT( MARQUE_SPEC, 'D' ) > 0
	  and then  MODELE_FLOTTANT( TYPE_SPEC, 'D' ) > MODELE_FLOTTANT( MARQUE_SPEC, 'D' )
	then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	elsif  CONTRAINTE.TY = DN_FIXED_CONSTRAINT					--| LRM 3.5.9 : DELTA au moins celui de la marque
	  and then  D( SM_ACCURACY, TYPE_SPEC ) /= TREE_VOID
	  and then  D( SM_ACCURACY, MARQUE_SPEC ) /= TREE_VOID
	then
	  declare
	    use ENTIERS_EXACTS;
	    SOUS	: TREE	:= D( SM_ACCURACY, TYPE_SPEC );
	    MAR	: TREE	:= D( SM_ACCURACY, MARQUE_SPEC );
	    A	: ENTIER_EXACT	:= PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, SOUS ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, MAR ) ) ) );
	    B	: ENTIER_EXACT	:= PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, MAR ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SOUS ) ) ) );
	  begin
	    if  EST_NUL( QUOTIENT( A, B ) )  and then  not EST_NUL( A )  then	--| 0 < A < B : delta plus fin que la marque
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	    end if;
	  end;
	end if;
        end if;

        if  CONTRAINTE.TY = DN_FLOAT_CONSTRAINT  or else  CONTRAINTE.TY = DN_FIXED_CONSTRAINT  then
	CONTRAINTE := D( AS_RANGE, CONTRAINTE );
        end if;
        if  ( CONTRAINTE.TY = DN_RANGE  or else  CONTRAINTE.TY = DN_RANGE_ATTRIBUTE )		--| lot 91 : aussi S RANGE A'RANGE
	and then  MARQUE_SPEC /= TREE_VOID								--| (c35003a/b)
        then
	CODE_COMPATIBILITE_INTERVALLE( TYPE_SPEC, MARQUE_SPEC, SUBTYPE_STR );
        end if;
      end;
    end if;

    if  PARTAGE  then
      DI( CD_LEVEL, TYPE_SPEC, NIVEAU_PARTAGE );
    end if;

  end	  CODE_SUBTYPE_DECL_1;
	--=================--


	-----------
end	TYPES_DECLS;
	-----------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
