------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER.EXPRESSIONS.COMPOSITES )

			--------------------
  procedure		CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
						  A_CELL, B_CELL :STRING := "" )
  is			--------------------

-- Pilier 3.7 (RM83 4.5.2) : "=" / "/=" de records.
-- SANS variantes : BLKCMP total (champs arrondis au STORAGE_UNIT, contigus).
-- A VARIANTES : le layout ADDITIF laisse des zones mortes -> BLKCMP total
-- serait faux ; generation champ par champ (ET cumules) avec cascade
-- statique sur la valeur du discriminant gouvernant (variante ACTIVE seule
-- comparee).  Indispensable au bootstrap : idl.adb compare des TREE.
-- Convention BLKCMP (miroir BLKMOV) : pile = @A, LEN, @B  ->  0/1.

    BASE  : TREE	:= CONTEXT_TYPE;

		--------------------
    procedure	OPERAND_DATA_ADDRESS	( E : TREE )
    is		--------------------
    begin
      if  A_CELL /= ""  then								--| lot 28 : @donnees deja dans des cellules
        if  E = PRM_1  then									--| (composants d'un tableau)
	PUT_LINE( tab & "LA  " & IMAGE( CODI.CUR_LEVEL ) & ", " & A_CELL );
        else
	PUT_LINE( tab & "LA  " & IMAGE( CODI.CUR_LEVEL ) & ", " & B_CELL );
        end if;
        return;
      end if;
      if  E.TY = DN_AGGREGATE  and then  CODI.EST_RECORD_DYNAMIQUE( CONTEXT_TYPE )  then
			--| Option B : objet neuf (discriminants de l'agregat) sur la co-pile,
			--| rempli par CODE_AGGREGATE, puis son @data.
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( CONTEXT_TYPE, LIST( D( SM_NORMALIZED_COMP_S, E ) ), SUR_LE_TAS => FALSE );
        PUT_LINE( tab & "DUP" );
        CODE_AGGREGATE( E, CONTEXT_TYPE );
        return;
      end if;

      if  E.TY = DN_AGGREGATE  then
			--| Operande AGREGAT (R = (1, 2), LRM 4.5.2) : temporaire de cadre a la
			--| taille STATIQUE du record, rempli par CODE_AGGREGATE (qui consomme
			--| l'adresse empilee), puis @data du temporaire -- meme contrat que
			--| CODE_COMPOSITE_DATA_ADDRESS. Idiome du doublet anonyme des actuels.
        declare
	ANON		:constant STRING	:= ANONYMOUS_NAME_AT( E );
	LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	REC_TYPE		: TREE		:= FULL_TYPE_VIEW( CONTEXT_TYPE );
	SIZE_REC		: TREE;
	SIZE_BITS		: INTEGER		:= 0;
        begin
	if  REC_TYPE.TY = DN_CONSTRAINED_RECORD  then
	  REC_TYPE := D( SM_BASE_TYPE, REC_TYPE );
	end if;
	SIZE_REC := REC_TYPE;
	loop
	  if  D( CD_IMPL_SIZE, SIZE_REC ) /= TREE_VOID  then
	    SIZE_BITS := DI( CD_IMPL_SIZE, SIZE_REC );
	  end if;
	  exit when  SIZE_BITS > 0  or else  SIZE_REC.TY /= DN_RECORD
		or else  D( SM_DERIVED, SIZE_REC ) = TREE_VOID;
			--| lot 49 : TYPE N IS NEW R (C) -- le record derive n'a pas de disposition
			--| propre (LRM 3.4 : representation du parent, cf. RACINE_DERIVEE) ;
			--| la taille statique est celle de l'ancetre qui la porte.
	  SIZE_REC := FULL_TYPE_VIEW( D( SM_DERIVED, SIZE_REC ) );
	  if  SIZE_REC.TY = DN_CONSTRAINED_RECORD  then
	    SIZE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SIZE_REC ) );
	  end if;
	end loop;
	if  SIZE_BITS <= 0  then
	  TROU( "CODE_RECORD_EQUALITY operande agregat : taille non statique", REC_TYPE );
	end if;

	PUT_LINE( "VAR" & tab & ANON & "__dat, " & IMAGE( ( SIZE_BITS + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "__dat" );
	CODE_AGGREGATE( E, REC_TYPE );
	PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "__dat" );						-- @data du temporaire
        end;
        return;
      end if;

			--| n 112, 5e occurrence : cette discrimination locale etait
			--| l'ANCETRE de la regle unique (cf. en-tete de
			--| CODE_COMPOSITE_DATA_ADDRESS) mais n'avait jamais ete
			--| rebranchee dessus -- DN_PARENTHESIZED (motif UARITH
			--| « ( LEFT <= RIGHT ) = U_VAL(1) ») passait sans La : le Ld
			--| chargeait l'adresse du doublet, CEQ toujours faux.
			--| La garde agregat ci-dessus reste locale (hors contrat regle).
      CODE_COMPOSITE_DATA_ADDRESS( E );							-- @data par la regle n 112

--      CODE_EXP( E );
--      if  E.TY = DN_USED_OBJECT_ID  or else  E.TY = DN_FUNCTION_CALL  then
--        PUT_LINE( tab & "LA  ,  0" );							-- @doublet -> data_ptr
--      end if;
    end	OPERAND_DATA_ADDRESS;
	--------------------

		-----------------------
    function	TROUS_DE_REMPLISSAGE	( REC : TREE )	return BOOLEAN
    is		-----------------------
	-- Record SANS variantes dont le layout STATOFS laisse des TROUS d'alignement
	-- (I : INTEGER puis J : record, aligne a 8) : le remplissage n'est pas initialise,
	-- un BLKCMP total le comparerait (c41301a).  Miroir de STATIC_TYPE_ALIGN_BYTES et
	-- STATIC_RECORD_SIZE_BITS (types_decls).  Reponse PRUDENTE : TRUE seulement si un
	-- trou est vu ET que chaque champ est comparable par EMIT_FIELD_CMP ; dans le doute,
	-- FALSE (BLKCMP total, comportement anterieur).
      CUMUL	: NATURAL	:= 0;
      TROU	: BOOLEAN	:= FALSE;
      OK	: BOOLEAN	:= TRUE;
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;

		------------
      function	ALIGN_OCTETS	( T : TREE )	return NATURAL
      is		------------
        TS	: TREE	:= FULL_TYPE_VIEW( T );
        B	: TREE;
      begin
        if  TS.TY = DN_INTEGER  or else  TS.TY = DN_ENUMERATION  or else  TS.TY = DN_FIXED  then
	case  OPER_SIZ_CHAR( TS )  is
	  when 'B'		=>  return 1;
	  when 'W'		=>  return 2;
	  when 'D'		=>  return 4;
	  when others	=>  return 8;
	end case;
        elsif  TS.TY = DN_CONSTRAINED_ARRAY  or else  TS.TY = DN_ARRAY  then
	B := D( SM_BASE_TYPE, TS );
	if  B = TREE_VOID  or else  B = TREE_NIL  then
	  B := TS;
	end if;
	if  B.TY = DN_ARRAY  and then  DB( SM_IS_PACKED, B )  then
	  return 1;
	end if;
	return  ALIGN_OCTETS( D( SM_COMP_TYPE, B ) );
        end if;
        return 8;										-- flottant, acces, record
      end	ALIGN_OCTETS;
	------------

		-----
      procedure	CHAMP	( COMP_ID : TREE )
      is		-----
        TS	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
        A	: NATURAL;
        S	: NATURAL	:= 0;
      begin
        if  TS.TY = DN_CONSTRAINED_RECORD  then
	TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
        end if;
        if  EST_ACCES( TS )  then
	S := CODI.ADDR_SIZE;
        elsif  TS.TY in CLASS_SCALAR  then							-- taille du conteneur (la base)
	case  OPER_SIZ_CHAR( TS )  is
	  when 'B'		=>  S := 1;
	  when 'W'		=>  S := 2;
	  when 'D'		=>  S := 4;
	  when others	=>  S := 8;
	end case;
        elsif  ( TS.TY = DN_RECORD
		    and then  ( D( AS_VARIANT_PART, D( SM_COMP_LIST, TS ) ) = TREE_VOID
			      or else  D( AS_VARIANT_PART, D( SM_COMP_LIST, TS ) ) = TREE_NIL ) )
	  or else  TS.TY = DN_CONSTRAINED_ARRAY
        then
	if  D( CD_IMPL_SIZE, TS ) /= TREE_VOID  and then  DI( CD_IMPL_SIZE, TS ) > 0  then
	  S := ( DI( CD_IMPL_SIZE, TS ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT;
	end if;
        end if;
        if  S = 0  then									-- champ non comparable ou taille
	OK := FALSE;									-- inconnue : garder le BLKCMP
	return;
        end if;
        A := ALIGN_OCTETS( TS );
        if  CUMUL mod A /= 0  then
	TROU := TRUE;
	CUMUL := ( ( CUMUL + A - 1 ) / A ) * A;
        end if;
        CUMUL := CUMUL + S;
      end	CHAMP;
	-----

    begin
      DECL_S := LIST( D( SM_DISCRIMINANT_S, REC ) );
      while  OK  and then  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        declare
	ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	ID	: TREE;
        begin
	while  OK  and then  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  CHAMP( ID );
	end loop;
        end;
      end loop;
      DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
      while  OK  and then  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY /= DN_NULL_COMP_DECL  then
	declare
	  ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  ID	: TREE;
	begin
	  while  OK  and then  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    CHAMP( ID );
	  end loop;
	end;
        end if;
      end loop;
      return  OK  and then  TROU;

    end	TROUS_DE_REMPLISSAGE;
	-----------------------

  begin
    if  BASE.TY = DN_CONSTRAINED_RECORD  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE ) );					-- base PRIVEE possible (derive d'un prive)
    end if;

    declare
      BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE );
      BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE );
      LVL :constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      VP_ROOT	: TREE		:= D( AS_VARIANT_PART, D( SM_COMP_LIST, BASE ) );

		----------
      procedure	PATH_FIELD	( F_STR : STRING )
      is		----------
      begin
        CODI.REGIONS_PATH( BASE_NAME );
        PUT( BASE_STR & "." & F_STR );
      end PATH_FIELD;
	----------

		----------
      procedure	TEST_CHOIX	( CH, GOV_ID : TREE;  AV : STRING;
				  N_TESTS : in out NATURAL;  IS_OTHERS : in out BOOLEAN )
      is		----------
	-- Choix de variante (RM83 3.7.3), commun aux voies statique et dynamique (lot 24) :
	-- empile 1 si le discriminant gouvernant de l'operande AV satisfait CH ; plusieurs
	-- choix d'une meme variante : OU cumule.  others (seul et dernier) : rien d'empile.
	-- Intervalle : not ( d < lo or d > hi ), bornes statiques (BORNES_CHOIX).
        GOV_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GOV_ID ) );
        LO, HI	: INTEGER;
        OK	: BOOLEAN;

		-----
        procedure	DISCR
        is		-----
        begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, GOV_ID ) ) & tab & LVL & ", " & AV & ", " );
	PATH_FIELD( GOV_STR );	NEW_LINE;
        end	DISCR;
		-----

      begin
        if  CH.TY = DN_CHOICE_OTHERS  then
	IS_OTHERS := TRUE;
	return;
        end if;
        BORNES_CHOIX( CH, LO, HI, OK );
        if  not OK  then
	TROU( "CODE_RECORD_EQUALITY choix de variante non statique", CH );
        end if;
        if  LO = HI  then
	DISCR;
	PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	PUT_LINE( tab & "CEQ" );
        else
	DISCR;
	PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	PUT_LINE( tab & "CLT" );								-- d < lo
	DISCR;
	PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( HI ) );
	PUT_LINE( tab & "CGT" );								-- d > hi
	PUT_LINE( tab & "OU" );
	PUT_LINE( tab & "LI" & tab & "1" );
	PUT_LINE( tab & "OUX" );								-- dans l'intervalle
        end if;
        N_TESTS := N_TESTS + 1;
        if  N_TESTS >= 2  then
	PUT_LINE( tab & "OU" );								-- choix multiples : A | B
        end if;
      end	TEST_CHOIX;
	----------

    begin
      if CODI.DEBUG then PUT_LINE( "; CODE record equality " & OP_STR & ' ' & BASE_STR ); end if;

      if  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )  then

		-- Record REPRESENTE (LRM 13.4) : composants = champs de bits,
		-- pas de symboles d'offset -- ni BLKCMP par .size ni cascade
		-- par champs. Cas couvert : representation PLEINE d'un mot
		-- unique (chaque bit appartient a un composant, chaque branche
		-- de variante couvre le mot -- TREE : 2+7+15+8 = 32 partout) :
		-- l'egalite 4.5.2 coincide avec l'egalite du MOT.
		-- Trous ou multi-mots : refus BRUYANT (n 96).
        if  REPRESENTED_ITEMS.REP_RECORD_USED_BITS( BASE )
	    = DI( SM_SIZE, BASE )
	and then  DI( SM_SIZE, BASE ) <= 32
        then
	OPERAND_DATA_ADDRESS( PRM_1 );					-- @A
	PUT_LINE( tab & "LD" );						-- mot A	 (Ld = Ld -1, 0)
	OPERAND_DATA_ADDRESS( PRM_2 );					-- @B
	PUT_LINE( tab & "LD" );						-- mot B
	PUT_LINE( tab & "CEQ" );						-- empile 0/1, comme BLKCMP
        else
	PUT_LINE( "; CODE_RECORD_EQUALITY : rep clause a trous ou multi-mots non geree" );
	raise PROGRAM_ERROR;
        end if;

      elsif  CODI.EST_RECORD_DYNAMIQUE( BASE )  then

		-- Option B : record a composants DYNAMIQUES.  Pas de BLKCMP total
		-- (le remplissage avant descripteurs et __TAILLE n'est pas initialise,
		-- les donnees sont hors partie statique) : discriminants et champs
		-- un a un, puis les donnees de chaque composant dynamique sur SIZ
		-- octets (descripteur de A).  ET cumules, comme la cascade a variantes.
		-- A variantes (lot 24) : composants de chaque liste puis cascade sur le
		-- discriminant gouvernant (CMP_LISTE, recursive), variante ACTIVE seule ;
		-- sortie immediate apres les discriminants s'ils different.
        declare
	EQ_UID	:constant STRING	:= NEW_LABEL;
	A_VAR	:constant STRING	:= "EQA_" & EQ_UID;
	B_VAR	:constant STRING	:= "EQB_" & EQ_UID;
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID		: TREE;
	FIN	:constant STRING	:= NEW_LABEL;						-- sortie si discriminants differents

			---------
	procedure		CMP_CHAMP	( COMP_ID : TREE )
	is		---------
	  F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	  F_TYPE  : TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	begin
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );					-- @A + OFS(A)
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS_N( CODI.DESC_DIMS( COMP_ID ) ) ) );			--| lot 55 : N dimensions
	    PUT_LINE( tab & "ADD" );
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );		-- LEN = SIZ(A) / 8
	    PUT_LINE( '+' & IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );					-- @B + OFS(B)
	    PUT( tab & "LID" & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS_N( CODI.DESC_DIMS( COMP_ID ) ) ) );
	    PUT_LINE( tab & "ADD" );
	    PUT_LINE( tab & "BLKCMP" );

	  elsif  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then				--| lot 31 : composant record dynamique --
	    declare									--| egalite de records (recursion), operandes
	      CA	:constant STRING	:= "__EQC" & NEW_LABEL;				--| a objet + OFS (cellules)
	      CB	:constant STRING	:= "__EQD" & NEW_LABEL;
	    begin
	      PUT_LINE( "VAR " & CA & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & CB & ", " & CODI.T_ADR );
	      PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	      CODI.DESC_REC_VERS_OBJET( COMP_ID );
	      PUT_LINE( tab & "SA  " & LVL & ", " & CA );
	      PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	      CODI.DESC_REC_VERS_OBJET( COMP_ID );
	      PUT_LINE( tab & "SA  " & LVL & ", " & CB );
	      CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, CA, CB );			-- 0/1
	    end;

	  elsif  F_TYPE.TY = DN_RECORD  or else  F_TYPE.TY = DN_CONSTRAINED_RECORD
	  or else  F_TYPE.TY = DN_ARRAY  or else  F_TYPE.TY = DN_CONSTRAINED_ARRAY
	  then
	    if  D( CD_IMPL_SIZE, F_TYPE ) = TREE_VOID  then
	      TROU( "CODE_RECORD_EQUALITY record dynamique : champ composite de taille non statique", COMP_ID );
	    end if;
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "LI" & tab & IMAGE( ( DI( CD_IMPL_SIZE, F_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "BLKCMP" );

	  else										-- scalaire, enumere, access
	    PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "CEQ" );
	  end if;
	  PUT_LINE( tab & "ET" );

	end	CMP_CHAMP;
		---------

			---------
	procedure		CMP_LISTE	( CL : TREE )
	is		---------
	  L_S	: SEQ_TYPE;
	  L_D	: TREE;
	  VP	: TREE;
	begin
	  if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	    return;
	  end if;
	  L_S := LIST( D( AS_DECL_S, CL ) );
	  while  not IS_EMPTY( L_S )  loop
	    POP( L_S, L_D );
	    if  L_D.TY /= DN_NULL_COMP_DECL  then
	      declare
	        I_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, L_D ) );
	        I	: TREE;
	      begin
	        while  not IS_EMPTY( I_S )  loop
		POP( I_S, I );
		CMP_CHAMP( I );
	        end loop;
	      end;
	    end if;
	  end loop;

	  VP := D( AS_VARIANT_PART, CL );
	  if  VP = TREE_VOID  or else  VP = TREE_NIL  then
	    return;
	  end if;
	  declare
	    GOV_ID	: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
	    LBL_DONE	:constant STRING	:= NEW_LABEL;
	    VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	    VAR_E	: TREE;
	  begin
	    while  not IS_EMPTY( VAR_S )  loop
	      POP( VAR_S, VAR_E );
	      if  VAR_E.TY = DN_VARIANT  then
	        declare
		LBL_NEXT	:constant STRING	:= NEW_LABEL;
		CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, VAR_E ) );
		CH		: TREE;
		IS_OTHERS	: BOOLEAN		:= FALSE;
		N_TESTS	: NATURAL		:= 0;
	        begin
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  TEST_CHOIX( CH, GOV_ID, A_VAR, N_TESTS, IS_OTHERS );
		end loop;
		if  not IS_OTHERS  then
		  PUT_LINE( tab & "BF" & tab & LBL_NEXT );
		end if;
		CMP_LISTE( D( AS_COMP_LIST, VAR_E ) );
		PUT_LINE( tab & "BRA" & tab & LBL_DONE );
		if  not IS_OTHERS  then
		  PUT_LINE( LBL_NEXT & ':' );
		end if;
	        end;
	      end if;
	    end loop;
	    PUT_LINE( LBL_DONE & ':' );
	  end;
	end	CMP_LISTE;
		---------

        begin
	PUT_LINE( "VAR " & A_VAR & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & B_VAR & ", " & CODI.T_ADR );
	OPERAND_DATA_ADDRESS( PRM_1 );
	PUT_LINE( tab & "SA  " & LVL & ", " & A_VAR );
	OPERAND_DATA_ADDRESS( PRM_2 );
	PUT_LINE( tab & "SA  " & LVL & ", " & B_VAR );
	PUT_LINE( tab & "LI" & tab & "1" );								-- accumulateur

	DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE ) );						-- discriminants
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    CMP_CHAMP( ID );
	  end loop;
	end loop;

	if  VP_ROOT /= TREE_VOID  and then  VP_ROOT /= TREE_NIL  then
	  PUT_LINE( tab & "DUP" );							-- discriminants differents :
	  PUT_LINE( tab & "BF" & tab & FIN );						-- resultat faux, variantes non comparees
	end if;
	CMP_LISTE( D( SM_COMP_LIST, BASE ) );							-- composants, variantes
	PUT_LINE( FIN & ':' );
        end;

      elsif  ( VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL )
	and then  ( TROUS_DE_REMPLISSAGE( BASE )
		    or else  DECLARATIONS.CHAMP_A_VARIANTES( BASE ) )				--| lot 34 : composant a variantes
      then
		-- Record SANS variantes a TROUS d'alignement : le remplissage n'est pas
		-- initialise, BLKCMP total serait faux (c41301a).  Champ par champ,
		-- ET cumules ; un champ record a trous est compare recursivement, les
		-- autres champs composites par BLKCMP de leur taille.
        declare
	EQ_UID	:constant STRING	:= NEW_LABEL;
	A_VAR	:constant STRING	:= "EQA_" & EQ_UID;
	B_VAR	:constant STRING	:= "EQB_" & EQ_UID;

			--------
	procedure	COMPARER	( REC : TREE;  AV, BV : STRING )
	is		--------
	  REC_NAME	: TREE		:= D( XD_SOURCE_NAME, REC );
	  REC_STR	:constant STRING	:= TYPE_INFO_STR( REC );
	  DECL_S	: SEQ_TYPE;
	  DECL		: TREE;

			-----
	  procedure	CHAMP	( COMP_ID : TREE )
	  is		-----
	    F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	    F_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );

			----------
	    procedure	ADR_CHAMP	( V : STRING )					-- @V.F
	    is		----------
	    begin
	      PUT_LINE( tab & "LA  " & LVL & ", " & V );
	      PUT( tab & "LVA" & tab & ", " );  CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	    end	ADR_CHAMP;
			----------
	  begin
	    if  F_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      F_TYPE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, F_TYPE ) );
	    end if;

	    if  F_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( F_TYPE )  then
	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & AV & ", " );
	      CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & BV & ", " );
	      CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	      PUT_LINE( tab & "CEQ" );

	    elsif  F_TYPE.TY = DN_RECORD  and then  DECLARATIONS.RECORD_A_VARIANTES( F_TYPE )  then
	      declare									--| lot 34 : record a variantes --
		AV2	:constant STRING	:= AV & "_" & NEW_LABEL;			--| egalite 4.5.2 (variante active seule)
		BV2	:constant STRING	:= BV & "_" & NEW_LABEL;
	      begin
		PUT_LINE( "VAR" & tab & AV2 & ", " & CODI.T_ADR );
		PUT_LINE( "VAR" & tab & BV2 & ", " & CODI.T_ADR );
		ADR_CHAMP( AV );  PUT_LINE( tab & "SA  " & LVL & ", " & AV2 );
		ADR_CHAMP( BV );  PUT_LINE( tab & "SA  " & LVL & ", " & BV2 );
		CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, AV2, BV2 );
	      end;

	    elsif  F_TYPE.TY = DN_RECORD  and then  TROUS_DE_REMPLISSAGE( F_TYPE )  then
	      declare									--| record imbrique a trous : recursion
	        AV2	:constant STRING	:= AV & "_" & NEW_LABEL;
	        BV2	:constant STRING	:= BV & "_" & NEW_LABEL;
	      begin
	        PUT_LINE( "VAR" & tab & AV2 & ", " & CODI.T_ADR );
	        PUT_LINE( "VAR" & tab & BV2 & ", " & CODI.T_ADR );
	        ADR_CHAMP( AV );  PUT_LINE( tab & "SA  " & LVL & ", " & AV2 );
	        ADR_CHAMP( BV );  PUT_LINE( tab & "SA  " & LVL & ", " & BV2 );
	        PUT_LINE( tab & "LI" & tab & "1" );
	        COMPARER( F_TYPE, AV2, BV2 );
	      end;

	    elsif  F_TYPE.TY = DN_RECORD  then							--| record sans trou : BLKCMP de sa taille
	      ADR_CHAMP( AV );
	      PUT( tab & "LI" & tab );  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, F_TYPE ) );  PUT_LINE( TYPE_INFO_STR( F_TYPE ) & ".size" );
	      ADR_CHAMP( BV );
	      PUT_LINE( tab & "BLKCMP" );

	    else										--| tableau contraint de taille statique
	      ADR_CHAMP( AV );								--| (garanti par TROUS_DE_REMPLISSAGE)
	      PUT_LINE( tab & "LI" & tab & IMAGE( ( DI( CD_IMPL_SIZE, F_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	      ADR_CHAMP( BV );
	      PUT_LINE( tab & "BLKCMP" );
	    end if;
	    PUT_LINE( tab & "ET" );
	  end	CHAMP;
		-----

	begin
	  DECL_S := LIST( D( SM_DISCRIMINANT_S, REC ) );
	  while  not IS_EMPTY( DECL_S )  loop
	    POP( DECL_S, DECL );
	    declare
	      ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	      ID	: TREE;
	    begin
	      while  not IS_EMPTY( ID_S )  loop
	        POP( ID_S, ID );  CHAMP( ID );
	      end loop;
	    end;
	  end loop;
	  DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
	  while  not IS_EMPTY( DECL_S )  loop
	    POP( DECL_S, DECL );
	    if  DECL.TY /= DN_NULL_COMP_DECL  then
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  loop
		  POP( ID_S, ID );  CHAMP( ID );
	        end loop;
	      end;
	    end if;
	  end loop;
	end	COMPARER;
		--------

        begin
	PUT_LINE( "VAR" & tab & A_VAR & ", " & CODI.T_ADR );
	PUT_LINE( "VAR" & tab & B_VAR & ", " & CODI.T_ADR );
	OPERAND_DATA_ADDRESS( PRM_1 );
	PUT_LINE( tab & "SA  " & LVL & ", " & A_VAR );
	OPERAND_DATA_ADDRESS( PRM_2 );
	PUT_LINE( tab & "SA  " & LVL & ", " & B_VAR );
	PUT_LINE( tab & "LI" & tab & "1" );							-- accumulateur
	COMPARER( BASE, A_VAR, B_VAR );
        end;

      elsif  VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL  then

		-- Record SANS variantes : BLKCMP total (champs arrondis au
		-- STORAGE_UNIT et contigus : comparaison memoire sure).
        OPERAND_DATA_ADDRESS( PRM_1 );							-- @A

        PUT( tab & "LI" & tab );							-- LEN (statique)
        CODI.REGIONS_PATH( BASE_NAME );
        PUT_LINE( BASE_STR & ".size" );

        OPERAND_DATA_ADDRESS( PRM_2 );							-- @B

        PUT_LINE( tab & "BLKCMP" );							-- empile 0/1

      else
		-- Record A VARIANTES (RM83 4.5.2) : discriminants, champs fixes,
		-- puis champs de la variante ACTIVE seulement -- le layout additif
		-- laisse des zones mortes, BLKCMP total serait faux.  Generation
		-- statique : comparaisons champ par champ cumulees par ET (pas de
		-- court-circuit : ET d'un accumulateur deja a 0 reste 0 ; lire la
		-- zone morte de l'autre operande est sur, memoire allouee), et
		-- cascade de tests sur la valeur du discriminant gouvernant.
        declare
	EQ_UID	:constant STRING	:= NEW_LABEL;
	A_VAR	:constant STRING	:= "EQA_" & EQ_UID;
	B_VAR	:constant STRING	:= "EQB_" & EQ_UID;

			--------------
	procedure		EMIT_FIELD_CMP	( COMP_ID : TREE )
	is		--------------
	  F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	  F_TYPE  : TREE		:= D( SM_OBJ_TYPE, COMP_ID );
	begin
	  F_TYPE := CODI.VUE_COMPLETE( F_TYPE );

	  if  F_TYPE.TY = DN_CONSTRAINED_RECORD  then
	    F_TYPE := D( SM_BASE_TYPE, F_TYPE );
	  end if;

	  if  F_TYPE.TY = DN_RECORD  then
	    declare
	      SUB_VP	: TREE		:= D( AS_VARIANT_PART, D( SM_COMP_LIST, F_TYPE ) );
	      SUB_NAME	: TREE		:= D( XD_SOURCE_NAME, F_TYPE );
	      SUB_STR	:constant STRING	:= TYPE_INFO_STR( F_TYPE );
	    begin
	      if  SUB_VP /= TREE_VOID  and then  SUB_VP /= TREE_NIL  then		--| lot 34 : recursion (cellules)
		declare
		  CA	:constant STRING	:= "__EQV" & NEW_LABEL;
		  CB	:constant STRING	:= "__EQW" & NEW_LABEL;
		begin
		  PUT_LINE( "VAR " & CA & ", " & CODI.T_ADR );
		  PUT_LINE( "VAR " & CB & ", " & CODI.T_ADR );
		  PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
		  PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );    NEW_LINE;
		  PUT_LINE( tab & "SA  " & LVL & ", " & CA );
		  PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
		  PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );    NEW_LINE;
		  PUT_LINE( tab & "SA  " & LVL & ", " & CB );
		  CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, CA, CB );
		  PUT_LINE( tab & "ET" );
		end;
		return;
	      end if;

	      PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );	NEW_LINE; -- @A.F

	      PUT( tab & "LI" & tab );
	      CODI.REGIONS_PATH( SUB_NAME );
	      PUT_LINE( SUB_STR & ".size" );						-- LEN

	      PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );	NEW_LINE; -- @B.F

	      PUT_LINE( tab & "BLKCMP" );
	      PUT_LINE( tab & "ET" );
	    end;

	  elsif  F_TYPE.TY = DN_CONSTRAINED_ARRAY
	    and then  D( CD_IMPL_SIZE, F_TYPE ) /= TREE_VOID  and then  DI( CD_IMPL_SIZE, F_TYPE ) > 0
	  then										--| lot 24 : tableau contraint de taille
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );				--| statique, BLKCMP de sa taille
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );	NEW_LINE;
	    PUT_LINE( tab & "LI" & tab & IMAGE( ( DI( CD_IMPL_SIZE, F_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );	NEW_LINE;
	    PUT_LINE( tab & "BLKCMP" );
	    PUT_LINE( tab & "ET" );

	  elsif  F_TYPE.TY = DN_ARRAY  or else  F_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	    PUT_LINE( "; CODE_RECORD_EQUALITY : champ tableau de record a variantes non supporte" );
	    raise PROGRAM_ERROR;

	  else		-- scalaire, enumere, access ; float compare bit a bit (comme BLKCMP)
	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & A_VAR & ", " );
	      PATH_FIELD( F_STR );	NEW_LINE;

	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & B_VAR & ", " );
	      PATH_FIELD( F_STR );	NEW_LINE;

	      PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "ET" );
	  end if;

	end	EMIT_FIELD_CMP;
		--------------

		-------
	procedure WALK_EQ	( CL : TREE )
	is		-------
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
		EMIT_FIELD_CMP( COMP_ID );
	        end loop;
	      end;
	    end if;
	  end loop;

	  declare
	    VP	: TREE	:= D( AS_VARIANT_PART, CL );
	  begin
	    if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	      declare
	        GOV_ID	: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
	        GOV_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GOV_ID ) );
	        LBL_DONE	:constant STRING	:= NEW_LABEL;
	        VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	        VAR_E	: TREE;
	      begin
	        while  not IS_EMPTY( VAR_S )  loop
		POP( VAR_S, VAR_E );

		if  VAR_E.TY = DN_VARIANT  then
		  declare
		    LBL_NEXT	:constant STRING	:= NEW_LABEL;
		    CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, VAR_E ) );
		    CH	: TREE;
		    IS_OTHERS	: BOOLEAN := FALSE;
		    N_TESTS	: NATURAL := 0;
		  begin
		    while  not IS_EMPTY( CHOICES )  loop
		      POP( CHOICES, CH );
		      TEST_CHOIX( CH, GOV_ID, A_VAR, N_TESTS, IS_OTHERS );			-- lot 24 : choix partages
		    end loop;

		    if  not IS_OTHERS  then
		      PUT_LINE( tab & "BF" & tab & LBL_NEXT );
		    end if;

		    WALK_EQ( D( AS_COMP_LIST, VAR_E ) );				-- variantes imbriquees : recursion

		    PUT_LINE( tab & "BRA" & tab & LBL_DONE );

		    if  not IS_OTHERS  then
		      PUT_LINE( LBL_NEXT & ':' );
		    end if;
		  end;
		end if;
	        end loop;

	        PUT_LINE( LBL_DONE & ':' );
	      end;
	    end if;
	  end;

	end	WALK_EQ;
		-------

        begin
	PUT_LINE( "VAR" & tab & A_VAR & ", " & CODI.T_ADR );
	PUT_LINE( "VAR" & tab & B_VAR & ", " & CODI.T_ADR );

	OPERAND_DATA_ADDRESS( PRM_1 );
	PUT_LINE( tab & "SA  " & LVL & ", " & A_VAR );					-- @dataA

	OPERAND_DATA_ADDRESS( PRM_2 );
	PUT_LINE( tab & "SA  " & LVL & ", " & B_VAR );					-- @dataB

	PUT_LINE( tab & "LI" & tab & "1" );						-- accumulateur

			-- 1. Discriminants
	declare
	  DSCRMT_DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE ) );
	  DSCRMT_DECL	: TREE;
	begin
	  while  not IS_EMPTY( DSCRMT_DECL_S )  loop
	    POP( DSCRMT_DECL_S, DSCRMT_DECL );

	    declare
	      DISCR_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
	      DISCR_ID	: TREE;
	    begin
	      while  not IS_EMPTY( DISCR_ID_S )  loop
	        POP( DISCR_ID_S, DISCR_ID );
	        EMIT_FIELD_CMP( DISCR_ID );
	      end loop;
	    end;
	  end loop;
	end;

			-- 2. Champs fixes puis cascade de la variante active
	WALK_EQ( D( SM_COMP_LIST, BASE ) );
        end;
      end if;

      if  OP_STR = """/="""  then
        PUT_LINE( tab & "LI"  & tab & "1" );
        PUT_LINE( tab & "OUX" );							-- NOT booleen (piege n 5)
      end if;
    end;

  end	CODE_RECORD_EQUALITY;
	--------------------


------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
