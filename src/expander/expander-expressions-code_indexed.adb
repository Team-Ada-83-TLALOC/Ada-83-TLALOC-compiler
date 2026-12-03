------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER.EXPRESSIONS )

				------------
  procedure			CODE_INDEXED	( INDEXED :TREE )
  is				------------

    NAME		: TREE	:= D( AS_NAME, INDEXED );
    DESC_DYN	: LABEL_TYPE	:= 0;						--| option B : /= 0 -> R.A(N), A composant dynamique,
											--| @descripteur dans la variable __DESC<n>
    DESC_N	: NATURAL		:= 1;						--| lot 55 : dimensions de ce composant

		--------------------
    function	DESIGNE_CONTRAINT_1D	return BOOLEAN				--| lot 59 : NAME rend un acces a un
    is		--------------------					--| tableau contraint a une dimension
      ARR	: TREE	:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
      IDX_S	: SEQ_TYPE;
      IDX	: TREE;
    begin
      if  ARR = TREE_VOID  or else  ARR.TY /= DN_CONSTRAINED_ARRAY  then
        return  FALSE;
      end if;
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
      POP( IDX_S, IDX );
      return  IS_EMPTY( IDX_S );
    end	DESIGNE_CONTRAINT_1D;
	--------------------

  begin
    if  PREFIXE_ACCES_TABLEAU( NAME ) /= TREE_VOID  then					--| Q1b : X(I), X.all(I), F(Y)(I) ...
      declare										--| bornes et pas lus dans l'en-tete
        ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( NAME );
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );				-- @donnees en sommet
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        EXP	: TREE;
        NB	: NATURAL		:= 0;
        K	: NATURAL		:= 0;
      begin
        while  not IS_EMPTY( EXP_S )  loop
	POP( EXP_S, EXP );
	NB := NB + 1;
        end loop;
        EXP_S := LIST( D( AS_EXP_S, INDEXED ) );
        while  not IS_EMPTY( EXP_S )  loop
	POP( EXP_S, EXP );
	K := K + 1;
	CODE_EXP( EXP );
	if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	  PUT_LINE( tab & "DUP" );
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( K ) );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
	CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	PUT_LINE( tab & "SUB" );
	if  K < NB  then
	  CHAMP_EN_TETE( INF, ARR, "SIZ_" & IMAGE( K ) );				-- pas de la dimension (bits)
	else
	  CHAMP_EN_TETE( INF, ARR, "COMP_SIZ" );
	end if;
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );								-- bits -> octets
	PUT_LINE( tab & "MUL" );
	PUT_LINE( tab & "ADD" );
        end loop;
      end;
      return;
    end if;

    if  ( NAME.TY = DN_FUNCTION_CALL  or else  NAME.TY = DN_SELECTED )			--| lot 59 : F (X) (I), F rendant un acces
      and then  DESIGNE_CONTRAINT_1D							--| a tableau CONTRAINT a une dimension
    then										--| (c41103a) : dereference implicite,
											--| valeur d'acces = @donnees, bornes
											--| du designe (regle C2) ; lot 77 : aussi
											--| P.ACC (I), nom developpe (c83051a)
      declare
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, NAME ) );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, ARR ) );
        IDX	: TREE;
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        EXP	: TREE;
        COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) ) );
      begin
        POP( IDX_S, IDX );
        POP( EXP_S, EXP );
        CODE_EXP( NAME );									-- @donnees du designe
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1 : acces null
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "LI" & tab & "0" );
	PUT_LINE( tab & "CEQ" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_EXP( EXP );
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
      return;
    end if;

    if  NAME.TY = DN_SLICE  then							--| lot 59 : H (2 .. 3) (2) (c41201d) : la
      declare										--| tranche, une dimension, en doublet ; ses
        PFX	:constant STRING	:= "__IXS" & NEW_LABEL;				--| bornes et la taille d'un composant sont
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| dans l'info (FST [+8], LST [+12],
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );			--| COMP_SIZ [+4], bits)
        EXP	: TREE;

        procedure  CHAMP	( OFS :STRING )	is
        begin
	PUT_LINE( tab & "LA" & tab & LVL & ", " & PFX );
	PUT_LINE( tab & "LA" & tab & "-1, 8" );
	PUT_LINE( tab & "LD" & tab & ", " & OFS );
        end	CHAMP;

      begin
        PUT_LINE( "VAR " & PFX & ", Q" );
        CODE_ARRAY_OPERAND( NAME, PFX & "_op", FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) );	-- @doublet de la tranche
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PFX );
        PUT_LINE( tab & "LA" & tab & "-1, 0" );							-- @donnees
        POP( EXP_S, EXP );
        CODE_EXP( EXP );
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	PUT_LINE( tab & "DUP" );  CHAMP( "8" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "DUP" );  CHAMP( "12" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        CHAMP( "8" );
        PUT_LINE( tab & "SUB" );
        CHAMP( "4" );
        PUT_LINE( tab & "LI" & tab & "3" );
        PUT_LINE( tab & "SAR" );								-- bits -> octets
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;
      return;
    end if;

    if  NAME.TY = DN_USED_OBJECT_ID  then
					----------------------
					NAME_DN_USED_OBJECT_ID:
      declare
        ACCESS_TYPE		: TREE	:= D( SM_EXP_TYPE, NAME );
      begin
        while ACCESS_TYPE.TY = DN_PRIVATE or else ACCESS_TYPE.TY = DN_L_PRIVATE loop
	ACCESS_TYPE := D( SM_TYPE_SPEC, ACCESS_TYPE );
        end loop;

        if  CODI.EST_ACCES( ACCESS_TYPE )  then
	declare
	  DESIG_TYPE	: TREE	:= D( SM_DESIG_TYPE, ACCESS_TYPE );
	begin
	  while  DESIG_TYPE.TY = DN_PRIVATE or else DESIG_TYPE.TY = DN_L_PRIVATE  loop
	    DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
	  end loop;

	  if  DESIG_TYPE.TY = DN_INCOMPLETE  then
	    DESIG_TYPE := D( XD_FULL_TYPE_SPEC, DESIG_TYPE );
	  end if;

        -- Ici DESIG_TYPE doit être T1, donc DN_CONSTRAINED_ARRAY
	  declare
	    DESIG_NAME     : TREE := D( XD_SOURCE_NAME, DESIG_TYPE );
	    TYPE_NAME_STR  : constant STRING := TYPE_INFO_STR( DESIG_TYPE );
	    TYPE_LVL       : INTEGER := DI( CD_LEVEL, DESIG_TYPE );
	    INDEX_NUM      : INTEGER := 1;
	    NB_DIMS        : INTEGER := 0;

			-----
	    procedure	INDEX	( EXP : TREE )
	    is		-----
	    INDEX_NUM_IMG	:constant STRING	:= IMAGE( INDEX_NUM );
	  begin
	    CODE_EXP( EXP );

	    -- PILIER CHECKS (E-C) : FST_n <= index <= LST_n (LRM 4.1.1)
	    if  CODI.CHECKS_ENABLED  then
	      PUT_LINE( tab & "DUP" );
	      PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	      REGIONS_PATH( DESIG_NAME );
	      PUT_LINE( TYPE_NAME_STR & "._FST_" & INDEX_NUM_IMG );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      PUT_LINE( tab & "DUP" );
	      PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	      REGIONS_PATH( DESIG_NAME );
	      PUT_LINE( TYPE_NAME_STR & "._LST_" & INDEX_NUM_IMG );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    end if;

	    PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	    REGIONS_PATH( DESIG_NAME );
	    PUT_LINE( TYPE_NAME_STR & "._FST_" & INDEX_NUM_IMG );

	    PUT_LINE( tab & "SUB" );

	    PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	    REGIONS_PATH( DESIG_NAME );
	    if  INDEX_NUM < NB_DIMS  then
	      PUT_LINE( TYPE_NAME_STR & "._SIZ_" & INDEX_NUM_IMG );					--| lot 53 : cellule _SIZ_k du
	    else													--| bloc (pas le deplacement SIZ_k)
	      PUT_LINE( TYPE_NAME_STR & "._COMP_SIZ" );
	    end if;

	    if  CODI.STORAGE_UNIT = 8  then
	      PUT_LINE( tab & "LI" & tab & "3" );
	      PUT_LINE( tab & "SAR" );									-- bits -> octets : /8 = >>3 (SIZ >= 0)
	    else
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
	    end if;

--	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
--	    PUT_LINE( tab & "DIV" );
	    PUT_LINE( tab & "MUL" );
	    PUT_LINE( tab & "ADD" );

	  end	INDEX;
		-----
	  begin
	-- Charge la valeur access : @data du tableau désigné.
	    CODE_EXP( NAME );

	    declare
	      CNT_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
	      DUMMY		: TREE;
	    begin
	      while  not IS_EMPTY( CNT_SEQ )  loop
	        POP( CNT_SEQ, DUMMY );
	      NB_DIMS := NB_DIMS + 1;
	      end loop;
	    end;

	    declare
	      EXP_SEQ : SEQ_TYPE := LIST( D( AS_EXP_S, INDEXED ) );
	      EXP	    : TREE;
	    begin
	      while  not IS_EMPTY( EXP_SEQ )  loop
	        POP( EXP_SEQ, EXP );
	        INDEX( EXP );
	        INDEX_NUM := INDEX_NUM + 1;
	      end loop;
	    end;

	    return;
	  end;
	end;
        end if;
      end				NAME_DN_USED_OBJECT_ID;
				----------------------
    end if;

    if  NAME.TY = DN_ALL  then
					-----------
					NAME_DN_ALL:
      declare
        EXP_TYPE		: TREE		:= D( SM_EXP_TYPE, NAME );
        EXP_TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, EXP_TYPE );
        TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( EXP_TYPE );
        TYPE_LVL		: INTEGER		:= DI( CD_LEVEL, EXP_TYPE );
        INDEX_NUM		: INTEGER		:= 1;
        NB_DIMS		: INTEGER		:= 0;

		-----
        procedure	INDEX	( EXP :TREE )
        is	-----
	INDEX_NUM_IMG	:constant STRING	:= IMAGE( INDEX_NUM );
        begin
	CODE_EXP( EXP );

	-- PILIER CHECKS (E-C) : FST_n <= index <= LST_n (LRM 4.1.1)
	if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "._FST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "._LST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;

	PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	PUT_LINE( TYPE_NAME_STR & "._FST_" & INDEX_NUM_IMG );

	PUT_LINE( tab & "SUB" );

	PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	if  INDEX_NUM < NB_DIMS  then
	  PUT_LINE( TYPE_NAME_STR & "._SIZ_" & INDEX_NUM_IMG );						--| lot 53 : idem
	else
	  PUT_LINE( TYPE_NAME_STR & "._COMP_SIZ" );
	end if;

	if  CODI.STORAGE_UNIT = 8  then
	  PUT_LINE( tab & "LI" & tab & "3" );
	  PUT_LINE( tab & "SAR" );									-- bits -> octets : /8 = >>3 (SIZ >= 0)
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
	end if;
--	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
--	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "MUL" );
	PUT_LINE( tab & "ADD" );

        end	INDEX;
		-----

      begin
        CODE_OBJECT_ADDRESS( NAME );									-- @data pointee par l'access

        declare
	CNT_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
	DUMMY		: TREE;
        begin
	while  not IS_EMPTY( CNT_SEQ )  loop
	  POP( CNT_SEQ, DUMMY );
	  NB_DIMS := NB_DIMS + 1;
	end loop;
        end;

        declare
	EXP_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
	EXP		: TREE;
        begin
	while  not IS_EMPTY( EXP_SEQ )  loop
	  POP( EXP_SEQ, EXP );
	  INDEX( EXP );
	  INDEX_NUM := INDEX_NUM + 1;
	end loop;
        end;

        return;
      end				NAME_DN_ALL;
				-----------
    end if;

--    if  NAME.TY = DN_SELECTED  then
--      CODE_SELECTED( NAME, IS_SOURCE=> FALSE );
--      NAME := D( AS_DESIGNATOR, NAME );
--    end if;
    if  NAME.TY = DN_SELECTED  then
			--| n 148 (segfaults T2 lot goto : lex, lib_phase, err_phase,
			--| expressions, declarations, ada_comp -- 12/08) : DOUBLE
			--| EMPILEMENT de l'@data pour un prefixe NOM ETENDU PKG.ARR(I).
			--| CODE_SELECTED empilait l'adresse de la table, puis la queue
			--| commune (ARRAY_DEFN /= DN_COMPONENT_ID) la RE-empilait --
			--| fuite +1 par reference, resorbee aux frontieres d'instruction
			--| SAUF quand elle nait dans un bloc de parametres : le calle
			--| lisait -result__ofs = @table nue, SIq corrompait [table+0]
			--| en silence et le BLKMOV d'info de CODE_RETURN visait
			--| [table+8] (petit champ de l'element 1) -- stos sur 0x1.
			--| Empreinte FINC : deux "LA n, ...ARR_disp" CONSECUTIFS.
			--| Seul le COMPOSANT (R.A(N)) doit pre-empiler l'adresse --
			--| meme predicat que la queue commune : DN_COMPONENT_ID.
      if  D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ).TY = DN_COMPONENT_ID  then
	CODE_SELECTED( NAME, IS_SOURCE=> FALSE );
	if  CODI.EST_COMPOSANT_DYNAMIQUE( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) )  then
			--| Option B : CODE_SELECTED a empile l'@descripteur (place du
			--| composant dans la partie statique) ; on le garde pour les bornes
			--| (PUT_INFO_DIRECT) et on empile l'@donnees.
	  DESC_DYN := NEW_LABEL;
	  DESC_N := CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );
	  PUT_LINE( "VAR __DESC" & LABEL_STR( DESC_DYN ) & ", Q" );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __DESC" & LABEL_STR( DESC_DYN ) );
	  CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );
	end if;
      end if;
      NAME := D( AS_DESIGNATOR, NAME );
    end if;

    if  NAME.TY = DN_INDEXED  then
					---------------
					NAME_DN_INDEXED:
    declare
      PREFIX_TYPE	   : TREE := D( SM_EXP_TYPE, NAME );
      PREFIX_BASE_TYPE : TREE;
      PREFIX_TYPE_NAME : TREE;
      TYPE_NAME_STR	   : STRING(1 .. 200);
      TYPE_NAME_LEN	   : NATURAL := 0;
      TYPE_LVL	   : INTEGER;
      INDEX_NUM	   : INTEGER := 1;
      NB_DIMS	   : INTEGER := 0;

		---------------
      function	NIVEAU_CONNU	( T :TREE )	return BOOLEAN
      is		---------------
      -- Lot 53 : le sous-type a ete compile par l'expanseur (CD_LEVEL entier).
         ATTR	: TREE	:= D( CD_LEVEL, T );
      begin
         return  ( ATTR.PT = HI  and then  ATTR.NOTY = DN_NUM_VAL )
	or else  ( ATTR.PT = P  and then  ATTR.TY = DN_NUM_VAL );
      end NIVEAU_CONNU;
	------------

		------------------------
      procedure	INDEXER_SOUS_TYPE_ANONYME
      is		------------------------
      -- Lot 53 (dette D6) : X (I) (J), ou le prefixe X (I) est un composant d'un tableau
      -- de tableaux dont le sous-type composant ANONYME (ARRAY (1 .. 2) OF T1 (2 .. 3))
      -- n'a pas de bloc info elabore.  Bornes re-emises au site d'emploi, comme pour un
      -- operande composant inline (CODE_ARRAY_OPERAND) : litteral, constante, nombre
      -- nomme, litteral d'enumeration ; sinon TROU explicite.  Pas de la dimension K :
      -- taille du composant x produit des longueurs des dimensions suivantes.
         IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, PREFIX_TYPE ) );
         IDX	: TREE;
         RNG	: TREE;
         FST, LST	: array( 1 .. 8 ) of TREE;
         N	: NATURAL	:= 0;
         COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, PREFIX_BASE_TYPE ) ) );
         EXP_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
         EXP	: TREE;

         function	RE_EMISSIBLE	( B :TREE )	return BOOLEAN
         is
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
         end RE_EMISSIBLE;

      begin
         while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	  if  N = 8  or else  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE
	    or else  not RE_EMISSIBLE( D( AS_EXP1, RNG ) )  or else  not RE_EMISSIBLE( D( AS_EXP2, RNG ) )
	  then
	    TROU( "CODE_INDEXED composant de sous-type anonyme a bornes non re-emissibles", PREFIX_TYPE );
	  end if;
	  N := N + 1;
	  FST( N ) := D( AS_EXP1, RNG );
	  LST( N ) := D( AS_EXP2, RNG );
         end loop;

         CODE_INDEXED( NAME );								-- @donnees du composant X (I)

         for  K  in  1 .. N  loop
	  POP( EXP_SEQ, EXP );
	  CODE_EXP( EXP );
	  if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	    PUT_LINE( tab & "DUP" );
	    CODE_EXP( FST( K ) );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    PUT_LINE( tab & "DUP" );
	    CODE_EXP( LST( K ) );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end if;
	  CODE_EXP( FST( K ) );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS / CODI.STORAGE_UNIT ) );
	  for  J  in  K + 1 .. N  loop
	    CODE_EXP( LST( J ) );
	    CODE_EXP( FST( J ) );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "INC" );
	    PUT_LINE( tab & "CLAMP0" );
	    PUT_LINE( tab & "MUL" );
	  end loop;
	  PUT_LINE( tab & "MUL" );
	  PUT_LINE( tab & "ADD" );
         end loop;
      end INDEXER_SOUS_TYPE_ANONYME;
	-------------------------

		---------------
      function	FULL_VIEW_LOCAL ( T : TREE ) return TREE
      is		---------------
         R : TREE := T;
      begin
         loop
	  if  R.TY = DN_PRIVATE or else R.TY = DN_L_PRIVATE  then
	     R := D( SM_TYPE_SPEC, R );

	  elsif  R.TY = DN_INCOMPLETE  then
	     R := D( XD_FULL_TYPE_SPEC, R );

	  else
	     return R;
	  end if;
         end loop;

      end FULL_VIEW_LOCAL;
	---------------

		-------------
      procedure	SET_TYPE_NAME ( S : STRING )
      is		-------------
      begin
       TYPE_NAME_LEN := S'LENGTH;
       TYPE_NAME_STR(1 .. TYPE_NAME_LEN) := S;

      end SET_TYPE_NAME;
	-------------

		-----
      procedure	INDEX ( EXP : TREE )
      is		-----
         INDEX_NUM_IMG : constant STRING := IMAGE( INDEX_NUM );
      begin
         CODE_EXP( EXP );

         -- PILIER CHECKS (E-C) : FST_n <= index <= LST_n (LRM 4.1.1)
         if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	  REGIONS_PATH( PREFIX_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._FST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	  REGIONS_PATH( PREFIX_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._LST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
         end if;

         PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
         REGIONS_PATH( PREFIX_TYPE_NAME );
         PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._FST_" & INDEX_NUM_IMG );

         PUT_LINE( tab & "SUB" );

         PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
         REGIONS_PATH( PREFIX_TYPE_NAME );

         if  INDEX_NUM < NB_DIMS  then
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._SIZ_" & INDEX_NUM_IMG );			--| lot 53 : idem (c64109b)
         else
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._COMP_SIZ" );
         end if;

        if  CODI.STORAGE_UNIT = 8  then
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- bits -> octets : /8 = >>3 (SIZ >= 0)
        else
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
        end if;
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );

      end INDEX;

    begin
      PREFIX_TYPE := FULL_VIEW_LOCAL( PREFIX_TYPE );

      if  PREFIX_TYPE.TY = DN_CONSTRAINED_ARRAY  then
         PREFIX_BASE_TYPE := D( SM_BASE_TYPE, PREFIX_TYPE );
      else
         PREFIX_BASE_TYPE := PREFIX_TYPE;
      end if;

      PREFIX_TYPE_NAME := D( XD_SOURCE_NAME, PREFIX_TYPE );
      if  PREFIX_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  not NIVEAU_CONNU( PREFIX_TYPE )  then	--| lot 53 : sous-type composant
         INDEXER_SOUS_TYPE_ANONYME;									--| anonyme non elabore
         return;
      end if;
      TYPE_LVL	   := DI( CD_LEVEL, PREFIX_TYPE );

      SET_TYPE_NAME( TYPE_INFO_STR( PREFIX_TYPE ) );

      --  Calcule l'adresse de X2(1), c'est-à-dire l'adresse de début
      --  du tableau composant T2.
      CODE_INDEXED( NAME );

      declare
         CNT_SEQ : SEQ_TYPE := LIST( D( AS_EXP_S, INDEXED ) );
         DUMMY   : TREE;
      begin
         while  not IS_EMPTY( CNT_SEQ )  loop
	  POP( CNT_SEQ, DUMMY );
	  NB_DIMS := NB_DIMS + 1;
         end loop;
      end;

      declare
         EXP_SEQ : SEQ_TYPE := LIST( D( AS_EXP_S, INDEXED ) );
         EXP     : TREE;
      begin
        while  not IS_EMPTY( EXP_SEQ )  loop
	POP( EXP_SEQ, EXP );
	INDEX( EXP );
	INDEX_NUM := INDEX_NUM + 1;
        end loop;
      end;

        return;
      end				NAME_DN_INDEXED;
				---------------
    end if;

    if  NAME.TY = DN_FUNCTION_CALL  then
      -- Indexation directe du resultat d'une fonction tableau :
      -- TOKEN( TOKEN'FIRST ), function TOKEN return STRING (IDL.READ_GRMR).
      -- Forme RESOLUE par le semantiseur (assoc_s vide, SM_DEFN=FUNCTION_ID),
      -- pas un reliquat d'ambiguite appel/indexation.
      -- Modele : CODE_EXP(appel) laisse @doublet anonyme (PREPARE_ARRAY_RESULT_PLACE) ;
      -- bornes runtime dans <anon>_info (_FST_1/_LST_1/_COMP_SIZ, 1-dim, dette D6).
      declare
        ANON      :constant STRING := ANONYMOUS_NAME_AT( NAME );   -- MEME nom que PREPARE_ARRAY_RESULT_PLACE
        LVL_STR   :constant STRING := IMAGE( CODI.CUR_LEVEL );
        INDEX_NUM : INTEGER := 1;
        NB_DIMS   : INTEGER := 0;

        RES_TYPE  : TREE    := D( SM_EXP_TYPE, NAME );

        procedure CHAMP_INFO ( NOM :STRING ) is						--| lot 35 : [info + offset NOM du type
        begin										--| du resultat], info lue par le doublet
	PUT( tab & "LID " & LVL_STR & ", " & ANON & "_inf, " );
	REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );
	PUT_LINE( TYPE_INFO_STR( RES_TYPE ) & "." & NOM );
        end CHAMP_INFO;

        procedure INDEX ( EXP :TREE ) is
	INDEX_NUM_IMG :constant STRING := IMAGE( INDEX_NUM );
        begin
	CODE_EXP( EXP );
	-- PILIER CHECKS (E-C) : FST_1 <= index <= LST_1 (LRM 4.1.1)
	if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
	  CHAMP_INFO( "FST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  CHAMP_INFO( "LST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;

	CHAMP_INFO( "FST_" & INDEX_NUM_IMG );
	PUT_LINE( tab & "SUB" );
	if  INDEX_NUM < NB_DIMS  then									--| lot 35 : pas de la dimension =
	  CHAMP_INFO( "SIZ_" & INDEX_NUM_IMG );								--| taille d'une tranche
	else
	  CHAMP_INFO( "COMP_SIZ" );
	end if;

	if  CODI.STORAGE_UNIT = 8  then
	  PUT_LINE( tab & "LI" & tab & "3" );
	  PUT_LINE( tab & "SAR" );									-- bits -> octets : /8 = >>3 (SIZ >= 0)
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
	end if;

	PUT_LINE( tab & "MUL" );
	PUT_LINE( tab & "ADD" );
        end INDEX;

      begin
        CODE_EXP( NAME );			 -- appel : laisse @doublet anonyme
        PUT_LINE( "VAR" & tab & ANON & "_inf, Q" );							--| lot 35 : info du doublet
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LA  ,  8" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );
        PUT_LINE( tab & "LA" );		 -- @doublet -> data_ptr (pilier 3.7)

        declare
	CNT_SEQ : SEQ_TYPE := LIST( D( AS_EXP_S, INDEXED ) );
	DUMMY   : TREE;
        begin
	while  not IS_EMPTY( CNT_SEQ )  loop
	  POP( CNT_SEQ, DUMMY );
	  NB_DIMS := NB_DIMS + 1;
	end loop;
        end;


        declare
	EXP_SEQ : SEQ_TYPE := LIST( D( AS_EXP_S, INDEXED ) );
	EXP     : TREE;
        begin
	while  not IS_EMPTY( EXP_SEQ )  loop
	  POP( EXP_SEQ, EXP );
	  INDEX( EXP );
	  INDEX_NUM := INDEX_NUM + 1;
	end loop;
        end;

        return;
      end;
    end if;


    declare
      ARRAY_DEFN		: TREE			:= D( SM_DEFN, NAME );
      EXP_TYPE		: TREE			:= D( SM_EXP_TYPE, NAME );
      EXP_TYPE_NAME		: TREE			:= D( XD_SOURCE_NAME, EXP_TYPE );
      ARRAY_NAME		:constant STRING		:= PRINT_NAME( D( LX_SYMREP, NAME ) );
      TYPE_NAME_STR		:constant STRING		:= TYPE_INFO_STR( EXP_TYPE );
      ARRAY_LVL		: INTEGER			:= 0;
      TYPE_LVL		: INTEGER			:= DI( CD_LEVEL, EXP_TYPE );
      INDEX_NUM		: INTEGER			:= 1;
      NB_DIMS		: INTEGER			:= 0;
      IS_PARAM		: BOOLEAN			:= FALSE;
      USE_TYPE_INFO_DIRECT	: BOOLEAN			:= FALSE;
      IS_ANON_COMP		:constant BOOLEAN		:= ARRAY_DEFN.TY = DN_COMPONENT_ID
					and then  D( SM_TYPE_SPEC, EXP_TYPE_NAME ) /= EXP_TYPE;

		---------------
      procedure	PUT_INFO_DIRECT	( FIELD :STRING;  EOL :BOOLEAN := TRUE )
      is		---------------
      -- Reference "type info direct" du cas R.A(N) (ARRAY_DEFN = DN_COMPONENT_ID).
      -- Composant de sous-type tableau ANONYME : XD_SOURCE_NAME remonte au type
      -- de base (STANDARD._STRING), dont le patron NON contraint n'a ni _FST_n
      -- ni _COMP_SIZ (et que l'ancien " namespace _STRING" du record polluait
      -- en fasmg) -> viser le bloc LOCAL _<comp>__type emis dans le namespace
      -- du record par CODE_RECORD_TYPE_DECL ; REGIONS_PATH d'un DN_COMPONENT_ID
      -- fournit le prefixe ..._<RECORD>. (meme idiome que le LIVA de
      -- CODE_SELECTED).  Type/sous-type NOMME : chemin historique inchange.
      begin
	if  DESC_DYN /= 0  then								--| option B : bornes dans le descripteur de l'objet
	  PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __DESC" & LABEL_STR( DESC_DYN ) & "," );
	  if  FIELD = "._COMP_SIZ"  then
	    PUT( INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
	  elsif  FIELD'LENGTH = 7  and then  FIELD( FIELD'FIRST + 5 ) = '_'				--| lot 55 : ._FST_k, ._LST_k,
	    and then  FIELD( FIELD'LAST ) in '1' .. '8'							--| ._SIZ_k (N dimensions)
	  then
	    declare
	      K	:constant NATURAL	:= CHARACTER'POS( FIELD( FIELD'LAST ) ) - CHARACTER'POS( '0' );
	      CH	:constant STRING	:= FIELD( FIELD'FIRST .. FIELD'FIRST + 4 );
	    begin
	      if     CH = "._FST"  then  PUT( INTEGER'IMAGE( CODI.DESC_FST( K, DESC_N ) ) );
	      elsif  CH = "._LST"  then  PUT( INTEGER'IMAGE( CODI.DESC_LST( K, DESC_N ) ) );
	      elsif  CH = "._SIZ"  then  PUT( INTEGER'IMAGE( CODI.DESC_SIZ_K( K, DESC_N ) ) );
	      else   TROU( "CODE_INDEXED composant dynamique : champ " & FIELD );
	      end if;
	    end;
	  else   TROU( "CODE_INDEXED composant dynamique : champ " & FIELD );
	  end if;
	  if  EOL  then  NEW_LINE;  end if;
	  return;
	end if;

	PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	if  IS_ANON_COMP  then
	  REGIONS_PATH( ARRAY_DEFN );
	  PUT( '_' & PRINT_NAME( D( LX_SYMREP, ARRAY_DEFN ) ) & "__type" & FIELD );
	else
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT( TYPE_NAME_STR & FIELD );
	end if;
	if  EOL  then  NEW_LINE;  end if;

      end	PUT_INFO_DIRECT;
	---------------

		-----
      procedure	INDEX	( EXP :TREE )
      is		-----

        INDEX_NUM_IMG	:constant STRING	:= IMAGE( INDEX_NUM );
        LVL_IMG		:constant STRING	:= IMAGE( ARRAY_LVL );

      begin
        CODE_EXP( EXP );

        -- PILIER CHECKS (E-C) : FST_n <= index <= LST_n (LRM 4.1.1),
        -- bornes chargees par la MEME sequence que le calcul d'offset
        -- ci-dessous, sous-cas par sous-cas.
        if  CODI.CHECKS_ENABLED  then
	PUT_LINE( tab & "DUP" );

	if  IS_PARAM  then
	  PUT_LINE( tab & "LVA" & tab &	LVL_IMG & ", -" & ARRAY_NAME & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", 0, " & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".FST_" & INDEX_NUM_IMG );

	elsif  USE_TYPE_INFO_DIRECT  then
	  PUT_INFO_DIRECT( "._FST_" & INDEX_NUM_IMG );

	else
	  PUT( tab & "LID" & tab & LVL_IMG & ", " );
	  REGIONS_PATH( ARRAY_DEFN );
	  PUT( ARRAY_NAME & "__u" & ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".FST_" & INDEX_NUM_IMG );

	end if;
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );

	PUT_LINE( tab & "DUP" );

	if  IS_PARAM  then
	  PUT_LINE( tab & "LVA" & tab & LVL_IMG & ", -" & ARRAY_NAME & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", 0, " & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".LST_" & INDEX_NUM_IMG );

	elsif  USE_TYPE_INFO_DIRECT  then
	  PUT_INFO_DIRECT( "._LST_" & INDEX_NUM_IMG );

	else
	  PUT( tab & "LID" & tab & LVL_IMG & ", " );
	  REGIONS_PATH( ARRAY_DEFN );
	  PUT( ARRAY_NAME & "__u" );
	  PUT( ", " );
	  REGIONS_PATH( EXP_TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".LST_" & INDEX_NUM_IMG );

	end if;
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;

        -- Charger FST_n depuis useinfo
        if  IS_PARAM  then

	PUT_LINE( tab & "LVA" & tab & LVL_IMG & ", -" & ARRAY_NAME & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", 0, " & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT( tab & "LD" & tab & ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	PUT( TYPE_NAME_STR & ".FST_" & INDEX_NUM_IMG );

        elsif  USE_TYPE_INFO_DIRECT  then
	PUT_INFO_DIRECT( "._FST_" & INDEX_NUM_IMG, EOL => FALSE );

        else
	PUT( tab & "LID" & tab & LVL_IMG & ", " );
	REGIONS_PATH( ARRAY_DEFN );
	PUT( ARRAY_NAME & "__u" );
	PUT( ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	PUT( TYPE_NAME_STR & ".FST_" & INDEX_NUM_IMG );

        end if;

        if  CODI.DEBUG  then PUT( tab50 & "; (index - FST_" & INDEX_NUM_IMG & ") * SIZ_" & INDEX_NUM_IMG ); end if;
        NEW_LINE;
        PUT_LINE( tab & "SUB" );

        -- Charger COMP_SIZ depuis useinfo
        if  IS_PARAM  then
	PUT_LINE( tab & "LVA" & tab & LVL_IMG & ", -" & ARRAY_NAME & "_ofs" );
	PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	PUT( tab & "LD" & tab & ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	if  INDEX_NUM < NB_DIMS  then
	  PUT_LINE( TYPE_NAME_STR & ".SIZ_" & INDEX_NUM_IMG );		-- En bits
	else
	  PUT_LINE( TYPE_NAME_STR & ".COMP_SIZ" );			-- En bits
	end if;

        elsif  USE_TYPE_INFO_DIRECT  then
	if  INDEX_NUM < NB_DIMS  then
	  PUT_INFO_DIRECT( "._SIZ_" & INDEX_NUM_IMG );			-- En bits (lot 53 : cellule _SIZ_k)
	else
	  PUT_INFO_DIRECT( "._COMP_SIZ" );				-- En bits
	end if;

        else
	PUT( tab & "LID" & tab & LVL_IMG & ", " );
	REGIONS_PATH( ARRAY_DEFN );
	PUT( ARRAY_NAME & "__u" );
	PUT( ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	if  INDEX_NUM < NB_DIMS  then
	  PUT_LINE( TYPE_NAME_STR & ".SIZ_" & INDEX_NUM_IMG );		-- En bits
	else
	  PUT_LINE( TYPE_NAME_STR & ".COMP_SIZ" );			-- En bits
	end if;

        end if;

        if  CODI.STORAGE_UNIT = 8  then
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- bits -> octets : /8 = >>3 (SIZ >= 0)
        else
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
        end if;
--        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
--        PUT_LINE( tab & "DIV" );									-- En STORAGE_UNIT
        PUT_LINE( tab & "MUL" );
        PUT( tab & "ADD" );
        if  CODI.DEBUG  then PUT( tab50 & "; add offset to start address" ); end if;
        NEW_LINE;

      end INDEX;
	-----

    begin
      if ARRAY_DEFN.TY /= DN_COMPONENT_ID  then

        ARRAY_LVL := DI( CD_LEVEL, ARRAY_DEFN );

        if  ARRAY_DEFN.TY in CLASS_PARAM_NAME  then
	-- Parametre composite : charger ptr_data via le doublet
	IS_PARAM := TRUE;
	PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & ARRAY_NAME & "_ofs" );
	PUT(  tab & "LIA" & tab & ", , 0" );

        else
	-- Variable locale : acces direct a _disp dans le frame
	PUT(  tab & "LA" & tab & INTEGER'IMAGE( ARRAY_LVL ) & ", " );
	REGIONS_PATH( ARRAY_DEFN );
	PUT( ARRAY_NAME & "_disp" );	      end if;
        if  CODI.DEBUG  then PUT( tab50 & "; array data start address on stack" ); end if;
        NEW_LINE;

      else

        if CODI.DEBUG then
	PUT_LINE( "; EXPRESSIONS.CODE_INDEXED adresse component id" );
        end if;
        -- Cas R.A(N) : l'adresse de R.A a deja ete empilee par CODE_SELECTED.
        -- Il n'y a pas de A__u objet ; les infos viennent du type TABLE.
        USE_TYPE_INFO_DIRECT := TRUE;

      end if;

      declare
        CNT_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        DUMMY	: TREE;
      begin
        while  not IS_EMPTY( CNT_SEQ )  loop
	POP( CNT_SEQ, DUMMY );
	NB_DIMS := NB_DIMS + 1;
        end loop;
      end;

      declare
        EXP_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        EXP	: TREE;
      begin
        while  not IS_EMPTY( EXP_SEQ )  loop
	POP( EXP_SEQ, EXP );
	INDEX( EXP );
	INDEX_NUM := INDEX_NUM + 1;
        end loop;
      end;

    end;
  end	CODE_INDEXED;
	------------


------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
