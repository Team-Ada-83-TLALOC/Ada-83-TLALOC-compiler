------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER )
				------------
	package body		INSTRUCTIONS
				------------
  is


  package CODI	renames EXPANDER.UTILS;
  use CODI;


  procedure			CODE_STM_S		( STM_S :TREE )
  is
  begin
    declare
      STM_SEQ : SEQ_TYPE := LIST ( STM_S );
      STM_ELEM : TREE;
    begin
      while not IS_EMPTY ( STM_SEQ ) loop
        POP( STM_SEQ, STM_ELEM );
        CODE_STM_ELEM( STM_ELEM );
      end loop;
    end;
  end	CODE_STM_S;

			-------------
  procedure		CODE_STM_ELEM		( STM_ELEM :TREE )
  is			-------------
  begin

    if STM_ELEM.TY in CLASS_STM then
      CODE_STM( STM_ELEM );

    elsif STM_ELEM.TY = DN_STM_PRAGMA then
      CODE_STM_PRAGMA( STM_ELEM );

    else
      CODI.TROU( "CODE_STM_ELEM", STM_ELEM );								--| vague 3 : dispatch muet (fossile n 115)
    end if;

  end	CODE_STM_ELEM;
	-------------

			---------------
  procedure		CODE_STM_PRAGMA		( STM_PRAGMA :TREE )
  is			---------------
  begin
    null;												--| INTENTIONNEL (partiel) : aucun pragma d'instruction
												--| n'a d'effet de code dans le perimetre actuel ; si un
												--| pragma devient signifiant (SUPPRESS, INLINE...), le
												--| trier ICI au lieu d'elargir ce null (triage 28/07)
  end;



				--^^^^^^^^--
  procedure			  CODE_STM		( STM :TREE )
  is				------------
  begin
    CODI.MARQUER( STM );										--| lot 7
    if STM.TY = DN_LABELED  then
      CODE_LABELED( STM );

    elsif STM.TY = DN_NULL_STM  then
      CODE_NULL_STM( STM );

    elsif STM.TY = DN_ACCEPT  then
      CODE_ACCEPT( STM );

    elsif STM.TY = DN_TERMINATE  then
      CODE_TERMINATE( STM );

    elsif STM.TY = DN_ABORT  then
      CODE_ABORT( STM );

    elsif STM.TY in CLASS_CLAUSES_STM  then
      CODE_CLAUSES_STM( STM );

    elsif STM.TY in CLASS_BLOCK_LOOP  then
      CODE_BLOCK_LOOP( STM );

    elsif STM.TY in CLASS_ENTRY_STM  then
      CODE_ENTRY_STM( STM );

    elsif STM.TY in CLASS_STM_WITH_NAME  then
      CODE_STM_WITH_NAME( STM );

    elsif STM.TY in CLASS_STM_WITH_EXP  then
      CODE_STM_WITH_EXP( STM );

    else
      CODI.TROU( "CODE_STM", STM );									--| vague 3 : dispatch muet (fossile n 115)

    end if;

  end	CODE_STM;
	--====--


			------------
  procedure		CODE_LABELED		( LABELED :TREE )
  is			------------

    LBL_SEQ	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, LABELED ) );
    LBL_ID	: TREE;

  begin
    while  not IS_EMPTY( LBL_SEQ )  loop
      POP( LBL_SEQ, LBL_ID );
      declare
        E		: CODI.GOTO_LBL_IDX := CODI.GOTO_LABEL_ENTRY( LBL_ID );
        LX_STR	:constant STRING	:= LABEL_STR( CODI.GOTO_LABELS( E ).LBL );
        HAS_STUB	: BOOLEAN		:= FALSE;
      begin
        if  CODI.GOTO_LABELS( E ).DEFINED  then						-- sem garantit l'unicite (LRM 5.1) ;
	PUT_LINE( "; !!! CODE_LABELED : etiquette emise deux fois" );			-- ceinture bruyante (piege n 53)
	raise PROGRAM_ERROR;
        end if;

			-- 1. y a-t-il des raccords a poser (gotos en avant inter-niveaux) ?
        for  I in CODI.GOTO_PEND_BASE + 1 .. CODI.GOTO_PEND_TOP  loop
	if  CODI.GOTO_PENDING( I ).TARGET = LBL_ID
	  and then  CODI.GOTO_PENDING( I ).LEVEL /= CODI.CUR_LEVEL
	then
	  HAS_STUB := TRUE;
	end if;
        end loop;

        if  HAS_STUB  then								-- la chute normale saute les raccords
	PUT_LINE( tab & "BRA" & tab & LX_STR );
        end if;

			-- 2. raccords inter-niveaux : EXC_POP d'apres la PHOTO prise au
			--    site du goto (les blocs traverses sont refermes ici), puis
			--    UNLINK par niveau (piege n 69), puis BRA vers l'etiquette.
        for  I in CODI.GOTO_PEND_BASE + 1 .. CODI.GOTO_PEND_TOP  loop
	if  CODI.GOTO_PENDING( I ).TARGET = LBL_ID
	  and then  CODI.GOTO_PENDING( I ).LEVEL /= CODI.CUR_LEVEL
	then
	  if  CODI.GOTO_PENDING( I ).LEVEL < CODI.CUR_LEVEL  then				-- goto ENTRANT dans un bloc :
	    PUT_LINE( "; !!! CODE_LABELED : goto en avant vers un niveau plus profond" );	-- illegal (LRM 5.9), sem le refuse ;
	    raise PROGRAM_ERROR;							-- ceinture bruyante (piege n 53)
	  end if;
	  PUT_LINE( LABEL_STR( CODI.GOTO_PENDING( I ).LBL_G ) & ':' );
	  for  L in reverse CODI.CUR_LEVEL + 1 .. CODI.GOTO_PENDING( I ).LEVEL  loop
	    if  CODI.GOTO_PENDING( I ).CTX( L )  then  CODI.EXC_POP;  end if;
	    if  CODI.GOTO_PENDING( I ).MTR( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;		--| tasking E2
	    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( L ) );
	  end loop;
	  PUT_LINE( tab & "BRA" & tab & LX_STR );
	  CODI.GOTO_PENDING( I ).TARGET := TREE_VOID;					-- raccord resolu
	end if;
        end loop;

			-- 3. gotos en avant de MEME niveau : etiquette vide, chute vers Lx
        for  I in CODI.GOTO_PEND_BASE + 1 .. CODI.GOTO_PEND_TOP  loop
	if  CODI.GOTO_PENDING( I ).TARGET = LBL_ID  then
	  PUT_LINE( LABEL_STR( CODI.GOTO_PENDING( I ).LBL_G ) & ':' );
	  CODI.GOTO_PENDING( I ).TARGET := TREE_VOID;					-- raccord resolu
	end if;
        end loop;

        CODI.GOTO_LABELS( E ).DEFINED := TRUE;
        CODI.GOTO_LABELS( E ).LEVEL   := CODI.CUR_LEVEL;
        PUT_LINE( LX_STR & ':' );
      end;
    end loop;

    CODE_STM( D( AS_STM, LABELED ) );									-- l'instruction etiquetee elle-meme

  end	CODE_LABELED;
	------------

			-------------
  procedure		CODE_NULL_STM		( NULL_STM :TREE )
  is			-------------
  begin
    null;												--| INTENTIONNEL : le null Ada, aucun code a emettre
  end	CODE_NULL_STM;
	-------------

			-----------
  procedure		CODE_ACCEPT		( ADA_ACCEPT :TREE )
  is			-----------
  begin
    TACHES.CODE_ACCEPT( ADA_ACCEPT );									--| tasking E2

  end	CODE_ACCEPT;
	-----------

			--------------
  procedure		CODE_TERMINATE		( ADA_TERMINATE :TREE )
  is			--------------
  begin
    null;												--| tasking E3 : une alternative TERMINATE n'a pas de code a
												--| elle, TASKING.SELECTIONNER n'en revient pas

  end	CODE_TERMINATE;
	--------------

			----------
  procedure		CODE_ABORT		( ADA_ABORT :TREE )
  is			----------
  begin
    TACHES.CODE_ABORT( ADA_ABORT );									--| tasking E3

  end	CODE_ABORT;
	----------

			----------------
  procedure		CODE_CLAUSES_STM		( CLAUSES_STM :TREE )
  is			----------------
  begin
    if CLAUSES_STM.TY = DN_IF
    then
      CODE_IF( CLAUSES_STM );

    elsif CLAUSES_STM.TY = DN_SELECTIVE_WAIT
    then
      CODE_SELECTIVE_WAIT( CLAUSES_STM );

    else
      CODI.TROU( "CODE_CLAUSES_STM", CLAUSES_STM );						--| vague 3, HORS LISTE triage : dispatch muet
    end if;

  end	CODE_CLAUSES_STM;
	----------------

			-------
  procedure		CODE_IF			( ADA_IF :TREE )
  is
    POST_IF_LBL	:constant STRING	:= NEW_LABEL;
  begin
    if  CODI.DEBUG  then PUT( tab50 & "; debut if" ); end if;
    NEW_LINE;
    CODE_TEST_CLAUSE_ELEM_S( D( AS_TEST_CLAUSE_ELEM_S, ADA_IF ), POST_IF_LBL );
    CODE_STM_S( D( AS_STM_S, ADA_IF ) );								-- partie else
    PUT( POST_IF_LBL & ':' );
    if  CODI.DEBUG  then PUT( tab50 & "; post if" ); end if;
    NEW_LINE;

  end	CODE_IF;
	-------


			-----------------------
  procedure		CODE_SELECT_ALTERNATIVE	( SELECT_ALTERNATIVE :TREE )
  is			-----------------------
  begin
    CODI.TROU( "CODE_SELECT_ALTERNATIVE : les alternatives sont expansees par TACHES.CODE_SELECTIVE_WAIT", SELECT_ALTERNATIVE );

  end	CODE_SELECT_ALTERNATIVE;
	-----------------------

		-----------------------
  procedure	CODE_TEST_CLAUSE_ELEM_S	( TEST_CLAUSE_ELEM_S :TREE; STM_END_LBL :STRING )
  is		-----------------------
    TEST_CLAUSE_ELEM_SEQ	: SEQ_TYPE	:= LIST( TEST_CLAUSE_ELEM_S );
    TEST_CLAUSE_ELEM	: TREE;
  begin
    while  not IS_EMPTY( TEST_CLAUSE_ELEM_SEQ )  loop
      POP( TEST_CLAUSE_ELEM_SEQ, TEST_CLAUSE_ELEM );

      if  TEST_CLAUSE_ELEM.TY = DN_COND_CLAUSE  then
        CODE_COND_CLAUSE( TEST_CLAUSE_ELEM, STM_END_LBL );

      elsif  TEST_CLAUSE_ELEM.TY = DN_SELECT_ALTERNATIVE  then
        CODE_SELECT_ALTERNATIVE ( TEST_CLAUSE_ELEM );

      elsif  TEST_CLAUSE_ELEM.TY = DN_SELECT_ALT_PRAGMA  then
        CODE_SELECT_ALT_PRAGMA( TEST_CLAUSE_ELEM );

      else
        CODI.TROU( "CODE_TEST_CLAUSE_ELEM_S", TEST_CLAUSE_ELEM );						--| vague 3, HORS LISTE triage : dispatch muet
      end if;
    end loop;

  end	CODE_TEST_CLAUSE_ELEM_S;
	-----------------------


			----------------
  procedure		CODE_COND_CLAUSE		( COND_CLAUSE :TREE; STM_END_LBL :STRING )
  is
  begin
    declare
      EXP			: TREE		:= D( AS_EXP, COND_CLAUSE );
      NEXT_CLAUSE_LBL	:constant STRING	:= NEW_LABEL;
    begin
      CODI.MARQUER( EXP );										--| lot 7 : elsif
      EXPRESSIONS.CODE_EXP( EXP );									-- Expression booleenne de decision
      PUT_LINE( tab & "BF" & tab & NEXT_CLAUSE_LBL );
      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, COND_CLAUSE ) );
      PUT_LINE( tab & "BRA" & tab & STM_END_LBL );
      PUT_LINE( NEXT_CLAUSE_LBL & ':' );
    end;

  end	CODE_COND_CLAUSE;
	----------------


			-------------------
  procedure		CODE_SELECTIVE_WAIT		( SELECTIVE_WAIT :TREE )
  is			-------------------
  begin
    TACHES.CODE_SELECTIVE_WAIT( SELECTIVE_WAIT );							--| tasking E3

  end	CODE_SELECTIVE_WAIT;
	-------------------


			---------------
  procedure		CODE_BLOCK_LOOP		( BLOCK_LOOP :TREE )
  is			---------------
  begin

    if BLOCK_LOOP.TY = DN_LOOP
    then
      CODE_LOOP( BLOCK_LOOP );

    elsif BLOCK_LOOP.TY = DN_BLOCK
    then
      CODE_BLOCK( BLOCK_LOOP );

    else
      CODI.TROU( "CODE_BLOCK_LOOP", BLOCK_LOOP );								--| vague 3, HORS LISTE triage : dispatch muet
    end if;
  end	CODE_BLOCK_LOOP;
	---------------


			------------
  function		HORS_32_BITS		( EXP :TREE )	return BOOLEAN
  is			------------
	-- Lot 108 : EXP a une valeur statique entiere non representable sur 32 bits.
	-- Une petite valeur est un HI ; une grande, un noeud dont PRINT_NUM donne
	-- l'ecriture decimale (blancs, '-', zeros de tete), comparee a 2147483647
	-- (ou 2147483648 si negative).
    V	: TREE;
  begin
    case  EXP.TY  is
    when DN_NUMERIC_LITERAL | DN_USED_OBJECT_ID | DN_PARENTHESIZED | DN_FUNCTION_CALL =>
      V := D( SM_VALUE, EXP );
    when others =>
      return  FALSE;
    end case;
    if  V = TREE_VOID  or else  V.PT = HI  or else  V.TY /= DN_NUM_VAL  then
      return  FALSE;
    end if;
    declare
      S		:constant STRING	:= PRINT_NUM( V );
      DEB		: POSITIVE	:= S'FIRST;
      LIMITE		: STRING( 1 .. 10 )	:= "2147483647";
    begin
      while  DEB < S'LAST  and then  ( S( DEB ) = '-'  or else  S( DEB ) = ' '  or else  S( DEB ) = '+'
				   or else  S( DEB ) = '0' )  loop
        if  S( DEB ) = '-'  then  LIMITE( 10 ) := '8';  end if;
        DEB := DEB + 1;
      end loop;
      if  S'LAST - DEB + 1 /= 10  then
        return  S'LAST - DEB + 1 > 10;
      end if;
      return  S( DEB .. S'LAST ) > LIMITE;
    end;
  end	HORS_32_BITS;
	------------


				---------
  procedure			CODE_LOOP			( ADA_LOOP :TREE )
  is
    LOOP_STM_S		: TREE		:= D( AS_STM_S,	  ADA_LOOP );
    LOOP_NAME_ID		: TREE		:= D( AS_SOURCE_NAME, ADA_LOOP );
    ITERATION		: TREE		:= D( AS_ITERATION,	  ADA_LOOP );
    LOOP_LBL_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LOOP_NAME_ID ) );
    AFTER_LOOP_LBL		: LABEL_TYPE	:= NEW_LABEL;
    AFTER_LOOP_LBL_STR	:constant STRING	:= LABEL_STR( AFTER_LOOP_LBL );
  begin
    DI( CD_AFTER_LOOP, ADA_LOOP, INTEGER( AFTER_LOOP_LBL ) );
    DI( CD_LEVEL,	   ADA_LOOP, INTEGER( CODI.CUR_LEVEL ) );

--
--				SIMPLE BOUCLE
--
    if  ITERATION = TREE_VOID  then
      PUT_LINE( LOOP_LBL_STR & ':' );
      CODE_STM_S( LOOP_STM_S );
      CODI.MARQUER( ADA_LOOP );									--| lot 7 : le retour en tete est a la ligne de la boucle
      PUT_LINE( tab & "BRA" & tab & LOOP_LBL_STR );

--
--				BOUCLE WHILE
--
    elsif  ITERATION.TY = DN_WHILE  then
      PUT_LINE( LOOP_LBL_STR & ':' );
      EXPRESSIONS.CODE_EXP( D( AS_EXP, ITERATION ) );
      PUT_LINE( tab & "BF" & tab & LABEL_STR( AFTER_LOOP_LBL ) );
      CODE_STM_S( LOOP_STM_S );
      CODI.MARQUER( ADA_LOOP );									--| lot 7 : le retour en tete est a la ligne de la boucle
      PUT_LINE( tab & "BRA" & tab & LOOP_LBL_STR );

    elsif  ITERATION.TY in CLASS_FOR_REV  then

				FOR_OR_REVERSE_LOOP:

      declare
        ITERATION_ID	: TREE		:= D( AS_SOURCE_NAME, ITERATION );
        ITERATION_RANGE	: TREE		:= D( AS_DISCRETE_RANGE, ITERATION );
        ITERATION_TYPE	: TREE		:= D( SM_OBJ_TYPE, ITERATION_ID );
        TYPE_CHAR		: CHARACTER	:= OPER_SIZ_CHAR( ITERATION_TYPE );
        ITERATION_ID_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ITERATION_ID ) );
        ITERATION_ID_TAG	: LABEL_TYPE	:= NEW_LABEL;
        ITERATION_ID_VARSTR	:constant STRING	:= ITERATION_ID_STR & LABEL_STR( ITERATION_ID_TAG ) & "_disp";
        LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR		:constant STRING	:= INTEGER'IMAGE( LVL );
      begin
        DI( CD_LEVEL,  ITERATION_ID, LVL );
        DI( CD_OFFSET, ITERATION_ID, INTEGER( ITERATION_ID_TAG ) );

        PUT( "VAR" & tab & ITERATION_ID_VARSTR & ", " & TYPE_CHAR );
        if  CODI.DEBUG  then PUT( tab50 & "; compteur boucle " & LOOP_LBL_STR); end if;
        NEW_LINE;
        SYMBOLIQUE.INDICE( ITERATION_ID, ITERATION_ID_VARSTR );						--| lot 7 bis

        if  ITERATION_RANGE = TREE_VOID  then
	ITERATION_RANGE := D( SM_RANGE, D( SM_OBJ_TYPE, ITERATION_ID ) );
        end if;

        if  TYPE_CHAR = 'D'  and then  ITERATION_RANGE.TY = DN_RANGE					--| lot 108 (LRM 3.6.1, 5.5 ; c55b08a) :
	and then  ( HORS_32_BITS( D( AS_EXP1, ITERATION_RANGE ) )					--| borne statique universelle hors
		  or else  HORS_32_BITS( D( AS_EXP2, ITERATION_RANGE ) ) )				--| d'INTEGER, intervalle nul ou non
        then
	PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
        end if;

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ITERATION_RANGE, IS_LAST => FALSE );
        PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );

        PUT( "VAR" & tab & "LMT_" & ITERATION_ID_VARSTR & ", " & TYPE_CHAR );
        if  CODI.DEBUG  then PUT( tab50 & "; limite boucle " & LOOP_LBL_STR); end if;
        NEW_LINE;

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ITERATION_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
        DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( ITERATION_RANGE, OPER_LOAD_STR( ITERATION_TYPE ),	--| lot 87 : for I in MARQUE range L .. R
			LVL_STR & ", " & ITERATION_ID_VARSTR, LVL_STR & ", LMT_" & ITERATION_ID_VARSTR );	--| (LRM 3.3.2, c36104a)

--			VERIFIER POUR NULL RANGE

        PUT( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );
        if  CODI.DEBUG  then
	PUT( tab50 & "; test null range " & LOOP_LBL_STR );
        end if;
        NEW_LINE;
        PUT_LINE( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR
		& ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BT" & tab & AFTER_LOOP_LBL_STR );

--			INVERSER CNT LMT POUR REVERSE

        if  ITERATION.TY = DN_REVERSE  then
	PUT( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );
	if  CODI.DEBUG  then
	  PUT( tab50 & "; inversion range " & LOOP_LBL_STR );
	end if;
	NEW_LINE;
	PUT_LINE( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR & ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
	PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );
	PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
        end if;

--			DEBUT ET CORPS DE BOUCLE

        PUT( LOOP_LBL_STR & ':' );
        if  CODI.DEBUG  then
	PUT( tab50 & "; corps boucle " & LOOP_LBL_STR );
        end if;
        NEW_LINE;
        CODE_STM_S ( LOOP_STM_S );

--			TEST DE SORTIE

        CODI.MARQUER( ADA_LOOP );									--| lot 7
        PUT( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );
        if  CODI.DEBUG  then
	PUT( tab50 & "; test de sortie " & LOOP_LBL_STR );
        end if;
        NEW_LINE;
        PUT_LINE( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR
		& ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & AFTER_LOOP_LBL_STR );

--			MISE A JOUR DU COMPTEUR

        PUT( tab & OPER_LOAD_STR( ITERATION_TYPE ) & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );
        if  CODI.DEBUG  then
	PUT( tab50 & "; mise a jour compteur " & LOOP_LBL_STR );
        end if;
        NEW_LINE;

        if  ITERATION.TY = DN_FOR  then
	PUT_LINE( tab & "INC" );

        elsif  ITERATION.TY = DN_REVERSE  then
	PUT_LINE( tab & "DEC" );

        else
	CODI.TROU( "FOR_OR_REVERSE_LOOP iteration", ITERATION );						--| vague 3, HORS LISTE : sans INC/DEC la boucle
												--| generee serait INFINIE en silence
        end if;
        PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & ITERATION_ID_VARSTR );

        PUT( tab & "BRA" & tab & LOOP_LBL_STR );
        if  CODI.DEBUG  then
	PUT( tab50 & "; iteration suivante " & LOOP_LBL_STR );
        end if;
        NEW_LINE;

      end			FOR_OR_REVERSE_LOOP;
			-------------------
    end if;

    PUT( AFTER_LOOP_LBL_STR & ':' );
    if  CODI.DEBUG  then
      PUT( tab50 & "; post loop " & LOOP_LBL_STR );
    end if;
    NEW_LINE;

  end	CODE_LOOP;
	---------


			----------
  procedure		CODE_BLOCK		( BLOCK :TREE )
  is
    LOOP_NAME_ID	: TREE		:= D( AS_SOURCE_NAME, BLOCK );
    PROC_LBL	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LOOP_NAME_ID ) );
  begin
    PUT_LINE( "namespace" & tab &  PROC_LBL );
    INC_LEVEL;
    TACHES.DEBUT_DE_BLOC( LOOP_NAME_ID );								--| tasking E5 : bloc d'un corps d'accept
    STRUCTURES.CODE_BLOCK_BODY( D( AS_BLOCK_BODY, BLOCK ) );
    TACHES.FIN_DE_BLOC;
    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );						-- RESTAURER LE DISPLAY, LA PILE ET LA CO-PILE APRES LE BLOC (n 163)
    DEC_LEVEL;
    PUT_LINE( "endPRO" );										-- POUR CALCUL DU LOC_SIZ AVANT FERMETURE DU NAMESPACE

  end	CODE_BLOCK;
	----------


			--------------
  procedure		CODE_ENTRY_STM		( ENTRY_STM :TREE )
  is			--------------
  begin

    if  ENTRY_STM.TY = DN_COND_ENTRY  then
      CODE_COND_ENTRY ( ENTRY_STM );

    elsif  ENTRY_STM.TY = DN_TIMED_ENTRY  then
      CODE_TIMED_ENTRY ( ENTRY_STM );

    else
      CODI.TROU( "CODE_ENTRY_STM", ENTRY_STM );								--| vague 3, HORS LISTE triage : dispatch muet
    end if;
  end	CODE_ENTRY_STM;
	--------------


			---------------
  procedure		CODE_COND_ENTRY		( COND_ENTRY :TREE )
  is			---------------
  begin
    TACHES.CODE_APPEL_BORNE( COND_ENTRY );								--| tasking E3
  end	CODE_COND_ENTRY;
	---------------


			----------------
  procedure		CODE_TIMED_ENTRY		( TIMED_ENTRY :TREE )
  is			----------------
  begin
    TACHES.CODE_APPEL_BORNE( TIMED_ENTRY );								--| tasking E3
  end	CODE_TIMED_ENTRY;
	----------------

			------------------
  procedure		CODE_STM_WITH_NAME		( STM_WITH_NAME :TREE )
  is			------------------
  begin
    if  STM_WITH_NAME.TY = DN_GOTO  then
      CODE_GOTO( STM_WITH_NAME );

    elsif  STM_WITH_NAME.TY = DN_RAISE  then
      CODE_RAISE( STM_WITH_NAME );

    elsif  STM_WITH_NAME.TY in CLASS_CALL_STM  then
      CODE_CALL_STM( STM_WITH_NAME );

    else
      CODI.TROU( "CODE_STM_WITH_NAME", STM_WITH_NAME );						--| vague 3 : dispatch muet (fossile n 115)
    end if;
  end	CODE_STM_WITH_NAME;
	------------------


			---------
  procedure		CODE_GOTO			( ADA_GOTO :TREE )
  is			---------

    TARGET	: TREE	:= D( AS_NAME, ADA_GOTO );

  begin
    while  TARGET.TY = DN_SELECTED  loop								--| tasking E5 (c41307d) : GOTO P.L, nom developpe
      TARGET := D( AS_DESIGNATOR, TARGET );
    end loop;
    if  TARGET.TY /= DN_LABEL_ID  then
      TARGET := D( SM_DEFN, TARGET );							-- forme du dump GOTO_DUMP :
    end if;										-- DN_USED_NAME_ID -> SM_DEFN -> DN_LABEL_ID
    if  TARGET.TY /= DN_LABEL_ID  then
      PUT_LINE( "; !!! CODE_GOTO : cible non resolue " & NODE_NAME'IMAGE( TARGET.TY ) );		-- refus bruyant (piege n 53)
      raise PROGRAM_ERROR;
    end if;

    declare
      E	: CODI.GOTO_LBL_IDX := CODI.GOTO_LABEL_ENTRY( TARGET );
    begin
      if  CODI.GOTO_LABELS( E ).DEFINED  then						-- GOTO ARRIERE : deniveler ICI, forme de
        for  L in reverse CODI.GOTO_LABELS( E ).LEVEL + 1 .. CODI.CUR_LEVEL  loop			-- CODE_EXIT (pieges n 69 et 34)
	if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;				-- pop des blocs proteges traverses
	if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;				--| tasking E2
	PUT_LINE( tab & "UNLINK" & LEVEL_NUM'IMAGE( L ) );
        end loop;
        PUT_LINE( tab & "BRA" & tab & LABEL_STR( CODI.GOTO_LABELS( E ).LBL ) );

      else										-- GOTO AVANT : BRA vers le RACCORD propre a
        if  CODI.GOTO_PEND_TOP = MAX_GOTO_LABELS  then					-- ce goto ; le denivele sera emis par
	PUT_LINE( "; !!! CODE_GOTO : table des raccords pleine" );				-- CODE_LABELED qui connaitra les 2 niveaux
	raise PROGRAM_ERROR;
        end if;
        CODI.GOTO_PEND_TOP := CODI.GOTO_PEND_TOP + 1;
        CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).TARGET := TARGET;
        CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).LBL_G  := NEW_LABEL;
        CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).LEVEL  := CODI.CUR_LEVEL;
        for  L in LEVEL_NUM  loop								-- PHOTO des contextes au site du goto
	CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).CTX( L ) := CODI.HANDLER_CTX_AT( L );		-- (miroir du principe d'EXC_MACH : les
	CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).MTR( L ) := CODI.MAITRE_AT( L );			--| tasking E2
        end loop;										-- blocs seront refermes a l'etiquette)
        PUT_LINE( tab & "BRA" & tab & LABEL_STR( CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).LBL_G ) );
      end if;

    end;

  end	CODE_GOTO;
	---------


			----------
  procedure		CODE_RAISE		( ADA_RAISE :TREE )
  is
    NAME  : TREE	:= D( AS_NAME, ADA_RAISE );
  begin
    if  NAME = TREE_VOID  then									-- raise; nu (LRM 11.3) -- forme confirmee au dump E-C
      if  CODI.HANDLER_LVL < 0  then
        PUT_LINE( "ANOMALIE : raise nu hors handler" );							--| DEFAUT DOCUMENTE (vague 5) : ceinture d'impossible
												--| (sem le garantit), bruyante non fatale
      else
        PUT_LINE( tab & "LA " & IMAGE( CODI.HANDLER_LVL ) & ',' & tab
			& "exc_ctx_" & LABEL_STR( CODI.HANDLER_CTX_SUF ) );				-- l'exception DU handler, pas la globale
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        CODI.MARQUER_RELANCE;										--| lot 7
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
      end if;

    else
      declare
        EXCEPTION_ID    : TREE  := CODI.EXCEPTION_ID_OF( NAME );						-- resout selected + renames (LRM 8.5);
      begin
        PUT( tab & "LCA" & tab );
        CODI.REGIONS_PATH( EXCEPTION_ID );
        PUT_LINE( PRINT_NAME( D( LX_SYMREP, EXCEPTION_ID ) ) & "__exc.data_ptr" );				-- l'ADRESSE fait identite
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );						-- derouler
      end;
    end if;

  end	CODE_RAISE;
	----------


			---------------
  procedure		CODE_ENTRY_CALL	( ENTRY_CALL :TREE )
  is			---------------
    NAME_ID	: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    if  NAME_ID.TY = DN_INDEXED  then									--| tasking E3 : entree d'une famille
      NAME_ID := D( AS_NAME, NAME_ID );
    end if;
    while  NAME_ID.TY = DN_SELECTED  loop
      NAME_ID := D( AS_DESIGNATOR, NAME_ID );
    end loop;
    TACHES.EMPILER_TACHE_APPELEE( ENTRY_CALL );								--| tasking E2 : la tache, puis les parametres
    CODE_PROCEDURE_CALL( ENTRY_CALL, NAME_ID );								--| comme pour une procedure
  end	CODE_ENTRY_CALL;
	---------------


			-------------
  procedure		CODE_CALL_STM		( CALL_STM :TREE )
  is			-------------

    NAME_ID		: TREE	:= D( AS_NAME, CALL_STM );

  begin
    while  NAME_ID.TY = DN_SELECTED  loop
      NAME_ID := D( AS_DESIGNATOR, NAME_ID );
    end loop;

    if  CALL_STM.TY = DN_PROCEDURE_CALL  then
        if  NAME_ID.TY in CLASS_DESIGNATOR								--| tasking E5 : procedure qui renomme une entree :
	  and then  SUBPROGRAM_ORIGIN( D( SM_DEFN, NAME_ID ) ).TY = DN_ENTRY_ID			--| la tache relevee au renommage, puis les
        then												--| parametres
	TACHES.EMPILER_TACHE_RENOMMEE( D( SM_DEFN, NAME_ID ) );
        end if;
        CODE_PROCEDURE_CALL ( CALL_STM, NAME_ID );

    elsif  CALL_STM.TY = DN_ENTRY_CALL  then
      CODE_ENTRY_CALL ( CALL_STM );

    else
      CODI.TROU( "CODE_CALL_STM", CALL_STM );							--| vague 3 : dispatch muet (fossile n 115)
    end if;

  end	CODE_CALL_STM;
	-------------

				-------------------
  procedure			CODE_PROCEDURE_CALL		( PROCEDURE_CALL :TREE; USED_NAME_ID : TREE )
  is
    NORM_ACT_PRM_S  : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, PROCEDURE_CALL ) );

    ORIGINE	: TREE		:= SUBPROGRAM_ORIGIN( D( SM_DEFN, USED_NAME_ID ) );
    EST_ENTREE	:constant BOOLEAN	:= ORIGINE.TY = DN_ENTRY_ID;					--| tasking E2 : appel d'entree
    NEGATION	:constant BOOLEAN	:= not EST_ENTREE
				   and then  D( SM_UNIT_DESC, ORIGINE ).TY = DN_IMPLICIT_NOT_EQ;	--| "/=" implicite : appel du "=", puis NOT
    PROC_ID	: TREE		:= ORIGINE_EGALITE( ORIGINE );
    SUB_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, PROC_ID ) ) );
    LBL		: LABEL_TYPE	:= 0;

    SPEC_PRM_GRP_S  : SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, PROC_ID) ) );
    FRM_PRM_GRP	: TREE;
    SPEC_PRM_ID_S	: SEQ_TYPE;

    MAX_COPIES	:constant	:= 64;									--| LRM 6.2 : scalaires et acces out / in out PAR
    type T_COPIE	is record									--| COPIE, cote appelant (note conception_copie_
		  FRM, ACT	: TREE;								--| parametres) : l'appele recoit l'adresse d'une
		  V_TYPE		: TREE;								--| actuel T (V) d'un autre type : type de V, sinon vide
		  LBL		: LABEL_TYPE;							--| cellule __CP<n> ; __CA<n> garde l'adresse de
		end record;									--| l'actuel pour la recopie au retour normal
    COPIES	: array( 1 .. MAX_COPIES ) of T_COPIE;
    NB_COPIES	: NATURAL	:= 0;


		----------------
    function	COPIE_PAR_VALEUR	( FRM, ACT :TREE ) return BOOLEAN
    is		----------------
	-- Formel out / in out scalaire ou d'acces, actuel NOMME dont l'adresse est empilee
	-- par INVERSE_RECURSE_ON_PARAMETERS.  Hors corps generiques (lot ulterieur) ; hors
	-- conversion en actuel (sauf T (V) d'acces, deja ramene a V) ; hors renommage.
      F_TYPE	: TREE;
      DEFN	: TREE;
    begin
      if  FRM.TY /= DN_OUT_ID  and then  FRM.TY /= DN_IN_OUT_ID  then
        return FALSE;
      end if;
      F_TYPE := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM ) );
      if  not ( F_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( F_TYPE ) )
        or else  CODI.EST_SELECTION_DYNAMIQUE( ACT )
      then
        return FALSE;
      end if;
      if  ACT.TY = DN_USED_OBJECT_ID  then
        DEFN := D( SM_DEFN, ACT );
        if  DEFN.TY = DN_VARIABLE_ID  then
	return  TRUE;										--| lot 78 : renommant et clause d'adresse aussi
											--| (l'adresse empilee est celle de l'objet)
        end if;
        return  DEFN.TY = DN_OUT_ID  or else  DEFN.TY = DN_IN_OUT_ID;
      end if;
      return  ACT.TY = DN_INDEXED  or else  ACT.TY = DN_SELECTED  or else  ACT.TY = DN_ALL;

    end	COPIE_PAR_VALEUR;
	----------------

		--------------
    function	VUE_CONTROLE	( T :TREE ) return TREE
    is		--------------
	-- Vue a CONTROLER : la vue privee est percee, mais un sous-type d'acces contraint
	-- reste tel quel (FULL_TYPE_VIEW le ramenerait a sa base, sans contrainte).
    begin
      if  T.TY = DN_PRIVATE  or else  T.TY = DN_L_PRIVATE  then
        return  CODI.FULL_TYPE_VIEW( T );
      end if;
      return  T;

    end	VUE_CONTROLE;
	--------------

		----------------
    function	SOUS_TYPE_ACTUEL	( ACT :TREE ) return TREE
    is		----------------
	-- Sous-type de l'actuel, contre lequel la valeur rendue est controlee (LRM 6.4.1).
    begin
      if  ACT.TY = DN_USED_OBJECT_ID  then
        return  VUE_CONTROLE( D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ) );
      end if;
      return  VUE_CONTROLE( D( SM_EXP_TYPE, ACT ) );

    end	SOUS_TYPE_ACTUEL;
	----------------

			----------------------
    procedure		CONTROLE_BORNES_FORMEL	( FRM_PRM_ID :TREE )
    is			----------------------
	--| Lot 89 (LRM 6.4.1, 3.6.1 ; c64104c, cc1311b) : l'actuel tableau (doublet en pile,
	--| conserve) d'un formel de sous-type CONTRAINT a des bornes EGALES a celles du
	--| formel, controlees avant l'appel, tout mode.  Lot 92 : sorti en procedure, aussi
	--| pour un actuel appel de fonction (c34005u).
      FT	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
      IDX	: TREE;
      NDIM	: NATURAL		:= 0;
      K	: NATURAL		:= 0;
      PB	:constant STRING	:= "__PBI" & NEW_LABEL;
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

      function  OFS ( K :INTEGER;  IS_LAST :BOOLEAN )  return INTEGER  is			-- disposition de l'info (comme
        O	: INTEGER;									-- CODE_COPIE_TABLEAU)
      begin
        if  K = NDIM  then  O := 8;  else  O := 20 + 12 * ( NDIM - 1 - K );  end if;
        if  IS_LAST  then  O := O + 4;  end if;
        return  O;
      end  OFS;

    begin
      if  not CODI.CHECKS_ENABLED  then
        return;
      end if;
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;
      PUT_LINE( "VAR " & PB & ", " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & PB );
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        K := K + 1;
        for  B in BOOLEAN  loop
	PUT_LINE( tab & "LA" & tab & LVL & ", " & PB );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS( K, IS_LAST => B ) ) );
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => B );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end	CONTROLE_BORNES_FORMEL;
	----------------------


			-------------------
    function		AGREGAT_POSITIONNEL	( AGG :TREE )	return BOOLEAN
    is			-------------------
	--| Lot 93 : agregat sans association nommee (ni others).
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
    begin
      if  IS_EMPTY( SEQ )  then
        return  FALSE;
      end if;
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	return  FALSE;
        end if;
      end loop;
      return  TRUE;
    end	AGREGAT_POSITIONNEL;
	-------------------

			-----------------------------
    procedure		INVERSE_RECURSE_ON_PARAMETERS
    is			-----------------------------
      ACT_PRM	: TREE;
      FRM_PRM_ID	: TREE;
      COPIE	: BOOLEAN	:= FALSE;							--| actuel passe par COPIE (cellule __CP<n>)
      V_TYPE	: TREE	:= TREE_VOID;								--| T (V) scalaire d'un autre type : type de V

		------------------------------
      procedure	WRAP_COMPOSITE_ACTUAL_DOUBLET		( FRM_PRM_ID, ACT_PRM :TREE )
      is		------------------------------
      -- A appeler juste APRES CODE_EXP( ACT_PRM ) quand celui-ci laisse
      -- une @data nue.  Ne fait rien si le formel n'est pas composite.
        FRM_TYPE	: TREE	:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
      begin
        if  FRM_TYPE.TY = DN_CONSTRAINED_RECORD  then
	FRM_TYPE := D( SM_BASE_TYPE, FRM_TYPE );				-- pilier 3.7 : use__info de la base
        end if;

        if  FRM_TYPE.TY /= DN_RECORD
	and then  FRM_TYPE.TY /= DN_CONSTRAINED_ARRAY
	and then  FRM_TYPE.TY /= DN_ARRAY
        then
	return;								-- scalaire / access : rvalue deja correcte
        end if;

        declare
	ANON	:constant STRING	:= ANONYMOUS_NAME_AT( ACT_PRM ) & "_dbl_" & NEW_LABEL;
	TYPE_NAME : TREE		:= D( XD_SOURCE_NAME, FRM_TYPE );
	TN_STR	:constant STRING	:= TYPE_INFO_STR( FRM_TYPE );
	LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        begin
	-- doublet = 2 qwords ADJACENTS (meme motif que TTR_disp/TTR__u)
	PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
	PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );

	PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );		-- consomme l'@element de CODE_EXP
	if  DECLARATIONS.A_PATRON_CONTRAINTE( FRM_TYPE )					--| lot 51 (LRM 3.7.4) : composant de
	  and then  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_RECORD	--| sous-type contraint -- patron
	then											--| anonyme contraint
	  DECLARATIONS.CODE_PATRON_CONTRAINT( ANON & "_pat", CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ) );
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_pat" );
	else
	  PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, FRM_TYPE ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TN_STR & ".use__info" );
	end if;
	PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "__u" );

	PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );		-- @doublet, a la place de l'@data
        end;
      end WRAP_COMPOSITE_ACTUAL_DOUBLET;
	------------------------------

   begin

      while  not IS_EMPTY( NORM_ACT_PRM_S )  loop

        if  IS_EMPTY( SPEC_PRM_ID_S )  then
	POP( SPEC_PRM_GRP_S, FRM_PRM_GRP );
	SPEC_PRM_ID_S := LIST( D( AS_SOURCE_NAME_S, FRM_PRM_GRP ) );
        end if;
        POP( SPEC_PRM_ID_S, FRM_PRM_ID );
        POP( NORM_ACT_PRM_S, ACT_PRM );

        INVERSE_RECURSE_ON_PARAMETERS;

        if  FRM_PRM_ID.TY /= DN_IN_ID
	and then  ACT_PRM.TY = DN_CONVERSION
	and then  D( AS_EXP, ACT_PRM ).TY = DN_USED_OBJECT_ID
	and then  CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) )
        then											--| out / in out : T (V), T et V d'acces (meme
	ACT_PRM := D( AS_EXP, ACT_PRM );							--| representation) : passer V PAR REFERENCE ;
        end if;											--| contraintes : avant / au retour (6.4.1)

        if  FRM_PRM_ID.TY /= DN_IN_ID								--| lot 89 : out / in out, S (V) entre
	and then  ACT_PRM.TY = DN_CONVERSION							--| sous-types d'une meme base entiere ou
	and then  D( AS_EXP, ACT_PRM ).TY = DN_USED_OBJECT_ID					--| enumeree : V par copie (COPIE_PAR_VALEUR),
	and then  D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) /= TREE_VOID				--| sans controle avant l'appel en mode out,
	and then  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) ) )	--| sous-type de V au retour (c64105a)
		= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) ) ) )
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY in CLASS_SCALAR
        then
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

        if  FRM_PRM_ID.TY /= DN_IN_ID								--| LRM 6.4.1 : out / in out, T (V) entre
	and then  ACT_PRM.TY = DN_CONVERSION							--| types scalaires DIFFERENTS (entiers
	and then  D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) /= TREE_VOID				--| distincts, entier / réel...) : V passe
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY in CLASS_SCALAR		--| par copie ; la valeur est convertie
	and then  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) ).TY in CLASS_SCALAR	--| vers le formel avant l'appel (in out),
	and then  COPIE_PAR_VALEUR( FRM_PRM_ID, D( AS_EXP, ACT_PRM ) )				--| vers V au retour (c64103a, b, c95084a)
        then
	V_TYPE  := CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) );
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

        if  FRM_PRM_ID.TY = DN_IN_ID									--| lot 92 (LRM 4.9, 4.6) : reel statique
	and then  EXPRESSIONS.VALEUR_FIXE_STATIQUE( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ) ) /= TREE_VOID	--| (nombre nomme R : CONSTANT := 1.0)
        then												--| vers un formel fixe : representant
	EXPRESSIONS.CODE_STATIC_FIXED_VALUE(								--| exact dans le type du formel, pas
	  EXPRESSIONS.VALEUR_FIXE_STATIQUE( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ) ),			--| un flottant (c34004a)
	  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) );

        elsif  CODI.EST_SELECTION_DYNAMIQUE( ACT_PRM )  then						--| option B : doublet {donnees, descripteur}
	EXPRESSIONS.CODE_DOUBLET_DYNAMIQUE( ACT_PRM, "SELARG_" & NEW_LABEL );			--| (par reference, tout mode)

        elsif  ACT_PRM.TY = DN_ALL
	and then  CODI.EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, ACT_PRM ) ) )
        then											--| Q1b : doublet ( @donnees, en-tete ),
	EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, "ALLARG_" & NEW_LABEL,				--| par reference, tout mode
				  CODI.TABLEAU_DESIGNE( D( SM_EXP_TYPE, D( AS_NAME, ACT_PRM ) ) ) );

        elsif  ACT_PRM.TY = DN_SELECTED  or else ACT_PRM.TY = DN_ALL  then

	declare
	  ACT_TYPE	: TREE	:= D( SM_EXP_TYPE, ACT_PRM );
	begin
	  ACT_TYPE := CODI.VUE_COMPLETE( ACT_TYPE );							--| lot 79 : aussi type d'abord incomplet

	  while  ACT_TYPE.TY = DN_CONSTRAINED_RECORD							--| lot 31 : remede annonce ci-dessous --
	    and then  CODI.EST_RECORD_DYNAMIQUE( ACT_TYPE )						--| use__info de la BASE dans le doublet
	  loop											--| (composant record dynamique contraint)
	    ACT_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, ACT_TYPE ) );
	  end loop;

	  if  ACT_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Vague 2 (n 112, dette commune SELARG/INDARG) : vue contrainte
			--| absente du test composite -- l'actuel serait retombe dans la
			--| branche scalaire (adresse seule, pas de doublet).  Refus
			--| bruyant ; remede le jour du temoin : use__info de la BASE
			--| (pilier 3.7) dans le doublet SELARG.
	    if  ACT_PRM.TY = DN_SELECTED  then							--| lot 91 : paye comme INDARG -- @donnees,
	      EXPRESSIONS.CODE_SELECTED( ACT_PRM, IS_SOURCE => FALSE );				--| puis doublet ( @donnees, patron contraint
	    else										--| anonyme ou use__info de la base ) (c37405a)
	      EXPRESSIONS.CODE_OBJECT_ADDRESS( ACT_PRM );
	    end if;
	    WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );

	  elsif  ACT_TYPE.TY = DN_ARRAY  or else  ACT_TYPE.TY = DN_CONSTRAINED_ARRAY  or  else ACT_TYPE.TY = DN_RECORD
	  then
	    declare
	      ANON	:constant STRING	:= "SELARG_" & NEW_LABEL;
	      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, ACT_TYPE );
	      TYPE_NAME_STR :constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	    begin
	      PUT_LINE( tab & "VAR " & ANON & "_disp, " & CODI.T_ADR );
	      PUT_LINE( tab & "VAR " & ANON & "__u, " & CODI.T_ADR );

		      if  ACT_PRM.TY = DN_SELECTED  then
		        EXPRESSIONS.CODE_SELECTED( ACT_PRM, IS_SOURCE => FALSE );
		      else
		        EXPRESSIONS.CODE_OBJECT_ADDRESS( ACT_PRM );
		      end if;
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ANON & "_disp" );

	      declare
	        SEL_DEFN	: TREE	:= TREE_VOID;
	        IS_ANON_COMP	: BOOLEAN	:= FALSE;
	      begin
	        if  ACT_PRM.TY = DN_SELECTED  then
		SEL_DEFN := D( SM_DEFN, D( AS_DESIGNATOR, ACT_PRM ) );
		IS_ANON_COMP := SEL_DEFN.TY = DN_COMPONENT_ID
			and then  ACT_TYPE.TY = DN_CONSTRAINED_ARRAY
			and then  D( SM_TYPE_SPEC, TYPE_NAME ) /= ACT_TYPE;
	        end if;

	        if  IS_ANON_COMP  then
		-- Segfault OPEN/GET_LINE du bootstrap (aout 2026) : composant de
		-- sous-type tableau ANONYME en actual -- XD_SOURCE_NAME remonte au
		-- patron NON contraint (SIZ=-1, pas de _FST/_LST), historiquement
		-- amorti par la greffe " namespace _STRING" supprimee au correctif
		-- record.  Viser le bloc _<comp>__type ELABORE du record (meme
		-- famille que CODE_INDEXED/CODE_SLICE) ; niveau = CD_LEVEL pose
		-- par le producteur.  Type NOMME / record / .all : chemin
		-- historique inchange ci-dessous.
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, ACT_TYPE ) ) & ", " );
		CODI.REGIONS_PATH( SEL_DEFN );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type.use__info" );
	        elsif  SEL_DEFN /= TREE_VOID
	        and then  ( SEL_DEFN.TY = DN_VARIABLE_ID  or else  SEL_DEFN.TY = DN_CONSTANT_ID )
	        then
		-- Nom ETENDU d'objet (IDL.LIB_PATH, classif 6 aout) : reprendre le
		-- __u de l'OBJET (son info elaboree), jamais le patron du type.
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, SEL_DEFN ) ) & ", " );
		CODI.REGIONS_PATH( SEL_DEFN );
		PUT_LINE( PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__u" );

	        else
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, ACT_TYPE ) ) & ", " );
		CODI.REGIONS_PATH( TYPE_NAME );
		PUT_LINE( TYPE_NAME_STR & ".use__info" );
	        end if;
	      end;
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ANON & "__u" );

	      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );
	    end;

	  else
	    if  FRM_PRM_ID.TY = DN_IN_ID  and then  ACT_PRM.TY = DN_ALL  then				--| in : X.ALL scalaire ou d'acces, rvalue par
	      EXPRESSIONS.CODE_EXP( ACT_PRM );								--| CODE_EXP (CODE_SELECTED lit AS_DESIGNATOR, absent
												--| de DN_ALL : c41303o)
	    elsif  FRM_PRM_ID.TY = DN_IN_ID  then
	      EXPRESSIONS.CODE_SELECTED( ACT_PRM );							-- in : rvalue (historique)
	    else
	      EXPRESSIONS.CODE_OBJECT_ADDRESS( ACT_PRM );							-- out / in out : adresse seule
	    end if;
	  end if;
	end;

        elsif  ACT_PRM.TY = DN_USED_OBJECT_ID  then
	declare
	  DEFN		: TREE	:= D( SM_DEFN, ACT_PRM );
	  EXP_TYPE	: TREE	:= D( SM_EXP_TYPE, ACT_PRM );
	  DEFN_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	begin
	  if  DEFN.TY = DN_CONSTANT_ID  then

	    EXP_TYPE := CODI.FULL_TYPE_VIEW( EXP_TYPE );							--| lot 83 : FULL_TYPE_VIEW suit aussi SM_DERIVED
												--| (PRIV IS NEW SP, SP prive : c74302b)							-- n 81 ter : vue privee -> vue complete
											-- (TREE_VOID et autres constantes differees
											-- en actuel), reflexe maison avant dispatch.

	    if  EXP_TYPE.TY = DN_ENUMERATION  and then  D( SM_VALUE, ACT_PRM ) /= TREE_VOID  then
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, ACT_PRM ) ) );

	    elsif EXP_TYPE.TY = DN_ARRAY  or else  EXP_TYPE.TY = DN_CONSTRAINED_ARRAY
	        or else  EXP_TYPE.TY = DN_RECORD  or else  EXP_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      PUT( tab & "LVA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
	      REGIONS_PATH( DEFN );
	      PUT( DEFN_STR & "_disp" );
	      if  CODI.DEBUG  then PUT( tab50 & "; array actual" ); end if;
	      NEW_LINE;

	    elsif  EXP_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( EXP_TYPE )  then			-- PIEGE n 81 : INTEGER/FIXED/FLOAT ; lot 67 :
												-- enumeration non statique, reels, acces
	      LOAD_MEM( DEFN );									-- Constante ELABOREE (slot _disp, cf.

	    else											-- style BRUYANT (piege n 53) : la retombee
	      PUT_LINE( "; !!! CODE_PROCEDURE_CALL : actuel constant non gere "				-- silencieuse de cette branche a coute le
		      & NODE_NAME'IMAGE( EXP_TYPE.TY ) );						-- fossile n 81 (IDENT_INT inerte).
	      raise PROGRAM_ERROR;

	    end if;

	  elsif  DEFN.TY = DN_VARIABLE_ID  then
	    if FRM_PRM_ID.TY = DN_IN_ID then
	      LOAD_MEM( DEFN );
	    else
	      if  CODI.EST_INDIRECT( DEFN )
	        and then  ( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY in CLASS_SCALAR
			or else  CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) )
	      then										--| lot 72 : la cellule porte l'adresse
	        PUT( tab & "LA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );	--| de l'objet (clause d'adresse,
	        REGIONS_PATH( DEFN );								--| renommant) : @actuel = son contenu
	        PUT_LINE( DEFN_STR & "_disp" );

	      elsif  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR  then
	        PUT( tab & "LVA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
	        REGIONS_PATH( DEFN );
	        PUT_LINE( DEFN_STR & "_disp" );

	      else
	        PUT( tab & "LVA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
	        REGIONS_PATH( DEFN );
	        PUT_LINE(  DEFN_STR & "_disp" );
	      end if;
	    end if;

	  elsif  DEFN.TY = DN_IN_ID  then								-- Appel avec un parametre entrant de la procedure englobante

	    LOAD_MEM( DEFN );

	  elsif  DEFN.TY = DN_OUT_ID  or  DEFN.TY = DN_IN_OUT_ID  then					-- Param out/in_out de la procedure englobante
	    if  FRM_PRM_ID.TY = DN_IN_ID  then
	      declare
	        OBJ_TYPE	: TREE	:= D( SM_OBJ_TYPE, DEFN );
	      begin
	        if  OBJ_TYPE.TY = DN_PRIVATE  or  OBJ_TYPE.TY = DN_L_PRIVATE  then
		OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
	        end if;

	        if  OBJ_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( OBJ_TYPE )  then
	      -- out/inout -> in scalaire : dereferencement, charger la valeur pointee
		  PUT_LINE( tab & OPER_LOADI_STR( OBJ_TYPE ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab
			& '-' & DEFN_STR & "_ofs" );
	        else
	      -- out/inout -> in composite : le slot contient deja l'adresse, la propager
		PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab
			& '-' & DEFN_STR & "_ofs" );
	        end if;
	      end;
	    elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY = DN_CONSTRAINED_RECORD		--| lot 91 (LRM 3.7.4) : formel d'un
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) )	--| sous-type contraint, contraint quel que
	    then											--| soit son actuel : doublet neuf a patron
	      PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab		--| contraint (c37405a)
		      & '-' & DEFN_STR & "_ofs" );
	      PUT_LINE( tab & "LA" );									-- @donnees
	      WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );
	    else
	      -- out/inout -> out/inout : propager l'adresse
	      PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab
		      & '-' & DEFN_STR & "_ofs" );
	    end if;

	  elsif  DEFN.TY = DN_ITERATION_ID  then		     -- Variable de boucle for
	    declare
	      ITERATION_ID_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	      ITERATION_ID_TAG	: LABEL_TYPE	:= LABEL_TYPE( DI( CD_OFFSET, DEFN ) );
	      ITERATION_ID_VARSTR	: constant STRING	:= ITERATION_ID_STR
						& LABEL_STR( ITERATION_ID_TAG ) & "_disp";

	    begin
	      PUT_LINE( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' '
			& INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
			& tab & ITERATION_ID_VARSTR );
	    end;

	  elsif  DEFN.TY = DN_ENUMERATION_ID  then							-- Appel avec un énuméré
	    PUT_LINE( tab & "LI" & ' ' & INTEGER'IMAGE( DI( SM_POS, DEFN ) ) );				--| Lot 60 : modele des POSITIONS (la valeur d'un
												--| enumere est sa position partout ; la clause de
												--| representation ne change pas le code genere).

	  elsif  DEFN.TY = DN_COMPONENT_ID  then							-- Appel avec une composante
			--| Vague 3, DECOUVERTE : ce site emettait un "LI " SANS
			--| OPERANDE -- ligne FINC cassee, erreur d'assemblage
			--| differee au lieu d'un signal au site.
	    CODI.TROU( "INVERSE_RECURSE_ON_PARAMETERS actuel DN_COMPONENT_ID (LI sans operande)", DEFN );

	  elsif  DEFN.TY = DN_DISCRIMINANT_ID  and then  FRM_PRM_ID.TY = DN_IN_ID  then			--| lot 83 : F (D) dans la valeur par defaut
	    EXPRESSIONS.CODE_EXP( ACT_PRM );								--| d'un composant (c32117a) : lu dans l'objet
												--| record courant (option B, CODE_USED_OBJECT_ID)
	  elsif  DEFN.TY = DN_NUMBER_ID  then								-- Appel avec un nombre nomme
	    EXPRESSIONS.CODE_EXP( ACT_PRM );								--| lot 108 : par CODE_USED_OBJECT_ID, valeur
												--| statique controlee dans le type du formel
												--| (MAX_INT vers INTEGER, c46014a) ; avant :						--| plie A L'USAGE — idiome expressions:450
												--| (CODE_USED_OBJECT_ID) ; mode in seul,
												--| rvalue empilee = protocole attendu.
												--| Temoins : numarg_test +
												--| TARGET_CODE.EMITS ( Q64( ENTRY_PT ) ).
	  elsif  DEFN.TY in CLASS_TYPE_NAME  then							--| tasking E5 : type tache nomme dans son corps,
	    TACHES.CODE_NOM_D_UNITE( DEFN );								--| la tache qui l'execute (LRM 9.1(4))

	  else
			--| Vague 3, DECOUVERTE (etait liste vague 5, mais c'est une
			--| frontiere d'appel) : demi-bruyant, l'actuel n'etait PAS
			--| empile -- desequilibre du protocole d'appel garanti.
	    CODI.TROU( "INVERSE_RECURSE_ON_PARAMETERS DEFN non fait", DEFN );
	  end if;
	end;
	if  ACT_PRM.TY = DN_USED_OBJECT_ID								--| lot 89 (LRM 6.4.1) : objet tableau
	  and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY	--| actuel d'un formel CONTRAINT :
	  and then  D( SM_EXP_TYPE, ACT_PRM ) /= TREE_VOID
	  and then  ( CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_ARRAY
		    or else  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_ARRAY )
	then
	  CONTROLE_BORNES_FORMEL( FRM_PRM_ID );							--| lot 92 : sorti en procedure
	end if;

        elsif  ACT_PRM.TY = DN_STRING_LITERAL  then
	declare
	  NOM_ANONYME	:constant STRING	:= "STR_" & NEW_LABEL;
	begin
	  EXPRESSIONS.CODE_DOUBLET_LITTERAL( ACT_PRM, NOM_ANONYME,					--| lot 88 : formel NON contraint -- bornes
				 TYPE_CTX => D( SM_OBJ_TYPE, FRM_PRM_ID ) );			--| S'FIRST .. (LRM 4.2, c42007a)
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 52 (LRM 6.4.1) : formel de
	    EXPRESSIONS.CONTROLE_CONVERSION_TABLEAU( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ),		--| sous-type contraint -- valeur
						     D( SM_OBJ_TYPE, FRM_PRM_ID ),			--| convertie : longueur, bornes du
						     DOUBLET_GARANTI => TRUE );			--| formel (glissement, c43214b)
	  end if;
	end;

        elsif  ACT_PRM.TY = DN_SLICE  then								-- SLICE PARAMETER
	EXPRESSIONS.CODE_SLICE( ACT_PRM, IS_DESTINATION=> FALSE );

        elsif  ACT_PRM.TY = DN_AGGREGATE
	 or  ( ACT_PRM.TY = DN_QUALIFIED  and then D( AS_EXP, ACT_PRM).TY = DN_AGGREGATE ) then

	declare												--| point 2 : agregat qualifie ?
	  QUALIFIE	:constant BOOLEAN	:= ACT_PRM.TY = DN_QUALIFIED;
	begin
	if  ACT_PRM.TY = DN_QUALIFIED  then
	  EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( ACT_PRM );					--| lot 89 (LRM 4.7)
	  ACT_PRM := D( AS_EXP, ACT_PRM);
	end if;
	declare
	  ANONYMOUS_STR	:constant STRING	:= ANONYMOUS_NAME_AT( ACT_PRM );
	  TYPE_SPEC	: TREE		:= D( SM_EXP_TYPE, ACT_PRM );
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY
	    and then  QUALIFIE  and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY
	  then												--| point 2 : agregat qualifie par un
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| sous-type contraint : contrainte
				      CODI.FULL_TYPE_VIEW( TYPE_SPEC ),				--| applicable (others, LRM 4.3.2)
				      CONTRAINTE_APPLICABLE => TRUE );
	  elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY		--| lot 80 : formel CONTRAINT, agregat
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_ARRAY					--| type par la base ANONYME du type
	    and then  D( SM_TYPE_SPEC, TYPE_NAME ) /= TYPE_SPEC						--| tableau contraint (jamais compilee :
	  then												--| c61008a, c74302b) : contrainte du
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| formel applicable (LRM 4.3.2)
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ),
				      CONTRAINTE_APPLICABLE => TRUE );
	  elsif  not QUALIFIE										--| lot 93 (LRM 8.5, c85013a) : appel par
	    and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY		--| un renommage -- le frontal a type
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY				--| l'agregat par le formel du RENOMMANT
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ) /= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) )	--| (STA2) ; la contrainte applicable
	    and then  AGREGAT_POSITIONNEL( ACT_PRM )							--| est celle du formel appele (STA1) --
	  then												--| positionnel seulement (choix nommes :
												--| leurs bornes, c61008a)
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ),
				      CONTRAINTE_APPLICABLE => TRUE );
	  elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY  then			--| formel tableau NON contraint : bornes
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| de l'agregat (choix, ou S'FIRST en
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) );	--| positionnel, LRM 4.3.2) -- le patron
												--| du type de base n'en a pas (SIZ = -1)
	  elsif  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then						--| option B : objet neuf sur la co-pile
	    declare										--| (discriminants de l'agregat), doublet
	      B_TYPE	: TREE	:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );				--| use__info de la BASE (pilier 3.7)
	    begin
	      if  B_TYPE.TY = DN_CONSTRAINED_RECORD  then
	        B_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, B_TYPE ) );
	      end if;
	      PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "_disp, " & CODI.T_ADR );
	      PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "__u, " & CODI.T_ADR );
	      DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, ACT_PRM ) ), SUR_LE_TAS => FALSE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	      EXPRESSIONS.CODE_AGGREGATE( ACT_PRM, TYPE_SPEC );
	      PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, B_TYPE ) ) & ", " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, B_TYPE ) );
	      PUT_LINE( TYPE_INFO_STR( B_TYPE ) & ".use__info" );
	      PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );
	      PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	    end;

	  else
	  PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "_disp, " & CODI.T_ADR );
	  PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "__u, " & CODI.T_ADR );
			--| Lot 74 : espace des donnees de l'agregat.  Avant : << VAR __dat,
			--| T.SIZ__ >> -- or SIZ__ est une CELLULE du patron : le symbole
			--| vaut son DEPLACEMENT dans le cadre, pas la taille ; la reserve,
			--| arbitraire, debordait sur le cadre (dernier composant faux au
			--| retour d'une fonction, cd5003c/f).  Record (statique) : la
			--| constante size de sa base ; tableau : CO_VAR de SIZ__ / 8 octets,
			--| comme COVAR_ALLOCATE pour une variable.
	  if  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_RECORD
	    or else  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_RECORD
	  then
	    declare
	      R_BASE	: TREE	:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	    begin
	      if  R_BASE.TY = DN_CONSTRAINED_RECORD  then
	        R_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R_BASE ) );
	      end if;
	      PUT( tab & "VAR " & ANONYMOUS_STR & "__dat, " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, R_BASE ) );
	      PUT_LINE( TYPE_INFO_STR( R_BASE ) & ".size" );
	      PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__dat" );
	    end;
	  else
	    PUT( tab & "LD " & IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & '8' );
	    PUT_LINE( tab & "DIV" );
	    PUT_LINE( tab & "CO_VAR" );
	  end if;
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );

	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );

	  PUT_LINE( tab & "LA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );		--| lot 74 : @donnees (data_ptr)
	  EXPRESSIONS.CODE_AGGREGATE( ACT_PRM, TYPE_SPEC );
	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	  end if;
	end;
	end;

        elsif  ACT_PRM.TY = DN_INDEXED  then								-- COMPOSANT INDEXE EN ACTUAL

	if  FRM_PRM_ID.TY = DN_IN_ID  then
	  EXPRESSIONS.CODE_EXP( ACT_PRM );								-- in : rvalue (scalaire charge, composite laisse @)
	  WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );						-- composite : @data -> @doublet

	else
	  EXPRESSIONS.CODE_OBJECT_ADDRESS( ACT_PRM );							-- out / in out : @element (par reference)
	  WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );						--| n 112 INDARG paye (aout 2026) : composite
												--| indexe out/in-out normalise en doublet,
												--| use__info de la base (pilier 3.7).  No-op
												--| scalaire (historique).  Temoins :
												--| indarg_test + TARGET_CODE.LEX
												--| ( OPEN( FILES( FTOP ), ... ) ).
	end if;

        else
	EXPRESSIONS.CODE_EXP( ACT_PRM );
	if  ACT_PRM.TY = DN_FUNCTION_CALL								--| lot 92 (LRM 6.4.1) : resultat tableau
	  and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY	--| d'une fonction, formel CONTRAINT :
	  and then  D( SM_EXP_TYPE, ACT_PRM ) /= TREE_VOID						--| bornes egales (c34005u)
	  and then  ( CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_ARRAY
		    or else  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_ARRAY )
	then
	  CONTROLE_BORNES_FORMEL( FRM_PRM_ID );
	end if;
        end if;

	-- LRM 6.2 / 6.4.1 : out / in out scalaire ou d'acces PAR COPIE.  Pile = @actuel ;
	-- on la range dans __CA<n>, on copie la valeur dans __CP<n> (in out : controlee
	-- contre le sous-type du formel ; out : copiee sans controle, l'appele peut la
	-- relire -- tolerance C3) et on passe @__CP<n>.  Recopie apres le CALL.
        if  COPIE_PAR_VALEUR( FRM_PRM_ID, ACT_PRM )  and then  NB_COPIES < MAX_COPIES  then
	declare
	  LBL		: LABEL_TYPE	:= NEW_LABEL;
	  LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  CA		:constant STRING	:= "__CA" & LABEL_STR( LBL );
	  CP		:constant STRING	:= "__CP" & LABEL_STR( LBL );
	  F_TYPE	: TREE		:= D( SM_OBJ_TYPE, FRM_PRM_ID );
	begin
	  COPIE := TRUE;
	  NB_COPIES := NB_COPIES + 1;
	  COPIES( NB_COPIES ) := ( FRM_PRM_ID, ACT_PRM, V_TYPE, LBL );
	  PUT_LINE( "VAR " & CA & ", " & CODI.T_ADR );
	  PUT_LINE( "VAR " & CP & ", " & OPER_SIZ_CHAR( F_TYPE ) );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CA );					-- @actuel
	  if  V_TYPE = TREE_VOID  then
	    PUT_LINE( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		-- valeur de l'actuel
	    if  FRM_PRM_ID.TY = DN_IN_OUT_ID  then
	      EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );			-- avant l'appel : sous-type du formel
	    end if;
	    PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );

	  elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID  then							--| T (V) : valeur de V convertie vers le formel.
	    PUT_LINE( tab & OPER_LOADI_STR( V_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		--| En mode out, V n'est pas lu : sa valeur peut
	    EXPRESSIONS.CONVERTIR_SCALAIRE( V_TYPE, CODI.FULL_TYPE_VIEW( F_TYPE ) );			--| ne pas être convertible, et la cellule reste
	    EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );					--| indéfinie (LRM 6.4.1)
	    PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & CP );					-- @copie, passee a l'appele
	end;
        end if;

	-- LRM 6.4.1 : formel de sous-type record CONTRAINT -> discriminants de
	-- l'actuel egaux a ceux de la contrainte, tout mode.  Pile = @doublet
	-- (rendu tel quel) ; [@doublet] = @donnees.
        if  CODI.CHECKS_ENABLED
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_RECORD
        then
	declare
	  F_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
	  F_BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, F_TYPE ) );
	  ADR		:constant STRING	:= "__PRM" & NEW_LABEL;
	  LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  EXP_S		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, F_TYPE ) );
	  EXP		: TREE;
	  DECL_S	: SEQ_TYPE;
	  DECL		: TREE;
	begin
	  if  F_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( F_BASE )  then
	    PUT_LINE( "VAR " & ADR & ", " & CODI.T_ADR );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @donnees de l'actuel
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ADR );
	    DECL_S := LIST( D( SM_DISCRIMINANT_S, F_BASE ) );
	    while  not IS_EMPTY( DECL_S )  loop
	      POP( DECL_S, DECL );
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
		POP( ID_S, ID );
		POP( EXP_S, EXP );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL_STR & ", " & ADR & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( F_TYPE, TREE_VOID, ID, EXP );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end;
	    end loop;
	  end if;
	end;
        end if;

	-- E-D2 : gamme du SOUS-TYPE DU FORMEL (LRM 6.4.1), mode in.  Les in out copies
	-- (COPIE) sont controles ci-dessus ; reste ici l'acces contraint non copie.
        if  FRM_PRM_ID.TY = DN_IN_ID  then
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
        elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID  and then  not COPIE
	and then  D( SM_OBJ_TYPE, FRM_PRM_ID ).TY = DN_CONSTRAINED_ACCESS
	and then  ( ACT_PRM.TY = DN_USED_OBJECT_ID  or else  ACT_PRM.TY = DN_CONVERSION )	--| conversion : son propre controle (4.6)
        then											--| in out d'acces contraint (6.4.1) : la VALEUR
	EXPRESSIONS.CODE_EXP( ACT_PRM );							--| de l'actuel, controlee avant l'appel
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
	PUT_LINE( tab & "DROP" );
        end if;

      end loop;
    end	INVERSE_RECURSE_ON_PARAMETERS;
	-----------------------------

  begin
    if not IS_EMPTY( SPEC_PRM_GRP_S ) then
      POP( SPEC_PRM_GRP_S, FRM_PRM_GRP );
      SPEC_PRM_ID_S := LIST( D( AS_SOURCE_NAME_S, FRM_PRM_GRP ) );

      INVERSE_RECURSE_ON_PARAMETERS;

    end if;

    if  EST_ENTREE  then										--| tasking E2 : TASKING.APPELER
      TACHES.APPELER_ENTREE( PROC_ID );
    else
      LBL := LABEL_TYPE( DI( CD_LABEL, PROC_ID ) );
      PUT( tab & "CALL" & tab );
      CODI.REGIONS_PATH( PROC_ID );
      PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
    end if;

    if  NEGATION  then										--| "/=" implicite : NOT du resultat booleen
      PUT_LINE( tab & "LI" & tab & "1" );								--| du "=" (LRM 6.7)
      PUT_LINE( tab & "OUX" );
    end if;

			--| LRM 6.2 / 6.4.1 : retour NORMAL seulement (une exception de l'appele
			--| saute ce code : l'actuel reste intact).  Valeur controlee contre le
			--| sous-type de l'ACTUEL, puis rangee a l'adresse gardee dans __CA<n>.
    for  K in 1 .. NB_COPIES  loop
      declare
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        F_TYPE	: TREE		:= D( SM_OBJ_TYPE, COPIES( K ).FRM );
      begin
        PUT_LINE( tab & OPER_LOAD_STR( F_TYPE ) & tab & LVL_STR & ", __CP" & LABEL_STR( COPIES( K ).LBL ) );
        if  COPIES( K ).V_TYPE /= TREE_VOID  then								--| T (V) : conversion inverse vers le type de V,
          EXPRESSIONS.CONVERTIR_SCALAIRE( F_TYPE, COPIES( K ).V_TYPE );					--| puis contrôle contre le sous-type de V
          F_TYPE := COPIES( K ).V_TYPE;									--| et rangement à la taille de V
        end if;
        EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_ACTUEL( COPIES( K ).ACT ) );
        PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", __CA" & LABEL_STR( COPIES( K ).LBL ) & ", 0" );
      end;
    end loop;

			--| LRM 6.4.1 : au RETOUR, un actuel out / in out de sous-type
			--| d'acces CONTRAINT doit encore satisfaire sa contrainte.
    if  CODI.CHECKS_ENABLED  then
      declare
        ACT_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, PROCEDURE_CALL ) );
        GRP_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, PROC_ID ) ) );
        GRP	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
        ACT	: TREE;
      begin
        while  not IS_EMPTY( GRP_S )  loop
	POP( GRP_S, GRP );
	ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
	while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( ACT_S )  loop
	  POP( ID_S, ID );
	  POP( ACT_S, ACT );
	  if  ACT.TY = DN_CONVERSION  then							--| T (V) en actuel : c'est V qui recoit
	    ACT := D( AS_EXP, ACT );								--| la valeur au retour (6.4.1)
	  end if;
	  if  ( ID.TY = DN_OUT_ID  or else  ID.TY = DN_IN_OUT_ID )
	    and then  not COPIE_PAR_VALEUR( ID, ACT )						--| deja controle par la recopie
	    and then  ACT.TY = DN_USED_OBJECT_ID
	    and then  ( D( SM_DEFN, ACT ).TY in CLASS_VC_NAME  or else  D( SM_DEFN, ACT ).TY in CLASS_PARAM_NAME )
	    and then  D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ).TY = DN_CONSTRAINED_ACCESS
	  then
	    EXPRESSIONS.CODE_EXP( ACT );
	    EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ) );
	    PUT_LINE( tab & "DROP" );
	  end if;
	end loop;
        end loop;
      end;
    end if;

  end	CODE_PROCEDURE_CALL;
	-------------------


			-----------------
  procedure		CODE_STM_WITH_EXP		( STM_WITH_EXP :TREE )
  is			-----------------
  begin

    if  STM_WITH_EXP.TY = DN_RETURN
    then
      CODE_RETURN( STM_WITH_EXP );

    elsif  STM_WITH_EXP.TY = DN_DELAY
    then
      CODE_DELAY( STM_WITH_EXP );

    elsif  STM_WITH_EXP.TY = DN_CASE
    then
      CODE_CASE( STM_WITH_EXP );

    elsif  STM_WITH_EXP.TY in CLASS_STM_WITH_EXP_NAME
    then
      CODE_STM_WITH_EXP_NAME( STM_WITH_EXP );

    else
      CODI.TROU( "CODE_STM_WITH_EXP", STM_WITH_EXP );							--| vague 3 : dispatch muet (fossile n 115)
    end if;

  end	CODE_STM_WITH_EXP;
	-----------------

				-----------
  procedure			CODE_RETURN		( ADA_RETURN :TREE )
  is				-----------
  begin
    if  TACHES.DANS_UN_ACCEPT  then									--| tasking E2 : RETURN termine l'accept
      TACHES.CODE_RETURN_D_ACCEPT;									--| (LRM 5.8)
      return;
    end if;
    declare
      EXP			: TREE		:= D( AS_EXP, ADA_RETURN );
      BLOCK_BODY		: TREE		:= D( AS_BODY, CODI.ENCLOSING_BODY );
      ENCLOSING_LEVEL	: INTEGER		:= DI( CD_LEVEL, BLOCK_BODY );
    begin
      EXP := CODI.AGREGAT_NU( EXP );									--| lot 80 : RETURN ((agregat)) (c74302b)
      if  EXP /= TREE_VOID  then
			---------------------
			STORE_FUNCTION_RESULT:
        declare
	EXPR_TYPE		: TREE	:= D ( SM_EXP_TYPE, EXP );
	FULL_TYPE		: TREE	:= CODI.FULL_TYPE_VIEW( EXPR_TYPE );
	ENCLOSING_NAME	: TREE	:= D( AS_NAME, D( AS_HEADER, CODI.ENCLOSING_BODY ) );
	DEFN		: TREE	:= D( SM_DEFN, CODI.LAST_OF_SELECTED( ENCLOSING_NAME ) );
	RETURN_SUBTYPE	: TREE	:= D( SM_TYPE_SPEC, DEFN );

        begin
	if  CODI.DEBUG  then
	  PUT_LINE( "; CODE_RETURN : EXPR TYPE = " & NODE_NAME'IMAGE( EXPR_TYPE.TY )
		& "  VUE COMPLETE = " & NODE_NAME'IMAGE( FULL_TYPE.TY ));
	end if;

	if  FULL_TYPE.TY = DN_UNIVERSAL_INTEGER  or  FULL_TYPE.TY = DN_UNIVERSAL_REAL
	  or  FULL_TYPE.TY = DN_ANY_INTEGER  or  FULL_TYPE.TY = DN_ANY_REAL				--| lot 83 : operateur predefini d'une vue
	then													--| complete, type laisse indetermine (c83031a)
	  FULL_TYPE := CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE );						-- LRM 83 : conversion implicite
	end if;

	if  FULL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( FULL_TYPE )  then
	  EXPRESSIONS.CODE_EXP( EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( RETURN_SUBTYPE );						-- E-D3 : gamme / contrainte d'acces du
												-- SOUS-TYPE DE RETOUR

--	  PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( FULL_TYPE ) & ' ' & INTEGER'IMAGE( ENCLOSING_LEVEL )
--			& ',' & tab & "-result__ofs" );
			--| FIX 30/07 (paye par POW1 v2, B**3 = -27) : le slot resultat est
			--| une cellule de 8 octets relue BRUTE par l'appelant apres RTD
			--| (aucune re-extension de signe) ; l'ecrire a la taille memoire du
			--| type (Sd/Sw/Sb selon OPER_SIZ_CHAR) laisse les bits hauts a
			--| zero -- tout resultat de fonction scalaire NEGATIF etait faux.
			--| Latent depuis toujours : le corpus ne retourne jamais de
			--| negatif (tailles, comptes, positions).  La valeur en pile est
			--| deja un 64 bits SIGNE complet (Ld etend, LI est quadval, MUL
			--| est imul 64) : ecrire le slot PLEIN, Sq, toujours -- l'acces
			--| (Sa = Sq) ne change pas.  Les VARIABLES d/w/b ne sont pas
			--| concernees : leurs relectures re-etendent (FETCH_DWORD signe).
	  PUT_LINE( tab & "S" & CODI.T_MOT & " " & INTEGER'IMAGE( ENCLOSING_LEVEL ) & ',' & tab & "-result__ofs" );

	elsif  FULL_TYPE.TY = DN_ARRAY  or  FULL_TYPE.TY = DN_CONSTRAINED_ARRAY
	or     EXP.TY = DN_STRING_LITERAL								-- return "..." : SM_EXP_TYPE est DN_VOID
	then
	  declare
	    SRC_LVL_STR : constant STRING := INTEGER'IMAGE( CODI.CUR_LEVEL );
	    RES_LVL_STR : constant STRING := INTEGER'IMAGE( ENCLOSING_LEVEL );
	  begin
	    if  EXP.TY = DN_STRING_LITERAL  then
		-- La macro STR pose une constante dont le champ data_ptr ouvre un
		-- doublet complet : LCA nom.data_ptr = @doublet (idiome de
		-- CODE_ARRAY_OPERAND).  La mecanique de copie ci-dessous s'applique.
	      declare
	        STR_NAME	:constant STRING	:= "RET_STR_" & NEW_LABEL;
	      begin
	        EXPRESSIONS.CODE_DOUBLET_LITTERAL( EXP, STR_NAME, TYPE_CTX => RETURN_SUBTYPE );	--| lot 88 : bornes du type resultat
	      end;

	    elsif  EXP.TY = DN_SLICE  then
		-- return S( A .. B ) : le chemin par defaut (CODE_EXP -> CODE_NAME ->
		-- CODE_SLICE en mode destination) laisserait @data, len ; la mecanique
		-- ci-dessous attend un @doublet.  Le mode source de CODE_SLICE construit
		-- le doublet anonyme (info aux offsets standard, bornes REELLES de la
		-- tranche conservees -- semantique Ada d'une tranche).
	      EXPRESSIONS.CODE_SLICE( EXP, IS_DESTINATION => FALSE );

	    elsif  EXP.TY = DN_INDEXED  or else  EXP.TY = DN_SELECTED  or else  EXP.TY = DN_ALL  then
			--| Vague 2 (n 112, dette AUDITS) : la mecanique ci-dessous
			--| suppose @doublet_src ; une reference de composant (return
			--| TAB2D(I)) laisse @data nue -- trou jamais exerce, refus
			--| bruyant pose.  Remede le jour du temoin : doublet anonyme
			--| a la WRAP_COMPOSITE_ACTUAL_DOUBLET (use__info du type).
	      declare										--| lot 100 : composant d'un sous-type
	        COMP_TYPE	: constant TREE	:= CODI.FULL_TYPE_VIEW( EXPR_TYPE );			--| tableau contraint nomme : @data nue,
	      begin										--| doublet anonyme { @data, use__info
	        if  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  EXP.TY /= DN_ALL			--| du sous-type } (meme motif que
		and then  D( XD_SOURCE_NAME, COMP_TYPE ).TY in CLASS_TYPE_NAME			--| WRAP_COMPOSITE_ACTUAL_DOUBLET)
	        then
		declare
		  ANON	:constant STRING	:= "RET_DBL_" & NEW_LABEL;
		begin
		  EXPRESSIONS.CODE_EXP( EXP );							-- @data
		  PUT_LINE( "VAR" & tab & ANON & "_disp, " & CODI.T_ADR );
		  PUT_LINE( "VAR" & tab & ANON & "__u, " & CODI.T_ADR );
		  PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & ANON & "_disp" );
		  PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
		  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
		  PUT_LINE( CODI.TYPE_INFO_STR( COMP_TYPE ) & ".use__info" );
		  PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & ANON & "__u" );
		  PUT_LINE( tab & "LVA " & SRC_LVL_STR & ", " & ANON & "_disp" );		-- @doublet
		end;
	        else
		CODI.TROU( "CODE_RETURN tableau : source reference de composant (@data)", EXP );
	        end if;
	      end;

	    elsif  EXP.TY = DN_AGGREGATE  then
		-- return ( ... ) : CODE_EXP n'a pas de type de contexte pour l'agregat
		-- (CODE_AGGREGATE : « type contexte absent »).  Doublet anonyme de
		-- l'operande d'agregat, le SOUS-TYPE DE RETOUR fournissant la contrainte
		-- d'indice applicable (LRM 4.3.2) : others et positionnel en tirent
		-- leurs bornes s'il est contraint.
	      EXPRESSIONS.CODE_ARRAY_OPERAND( EXP, "RET_AGG_" & NEW_LABEL, CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ),
					CONTRAINTE_APPLICABLE => TRUE );

	    else
	      EXPRESSIONS.CODE_EXP( EXP );
	    end if;										-- Pile : @doublet_src

	    if  CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 41, LRM 5.8 : la valeur est
	      declare										--| convertie au sous-type resultat
	        SRC_TYPE	: TREE	:= RETURN_SUBTYPE;					--| contraint (LRM 4.6) : longueurs
	      begin										--| egales, sinon CONSTRAINT_ERROR ;
	        if  FULL_TYPE.TY = DN_ARRAY  or else  FULL_TYPE.TY = DN_CONSTRAINED_ARRAY  then	--| doublet { donnees, info du sous-
		SRC_TYPE := EXPR_TYPE;							--| type } : ses bornes sont rendues
	        end if;									--| (glissement) et l'info du patron
	        EXPRESSIONS.CONTROLE_CONVERSION_TABLEAU( EXP, SRC_TYPE, RETURN_SUBTYPE,		--| n'est plus ecrasee
					       DOUBLET_GARANTI => TRUE );
	      end;
	    end if;

    -- doublet_src = [data_ptr_src : q, info_ptr_src : q]
    -- result__ofs contient @doublet_dest, initialisé par l'appelant.
    -- Convention BLKMOV : pile = ... @DST, LEN, @SRC.

	    declare
	      INFO_SRC : constant STRING := "RET_INFO_" & NEW_LABEL;
	    begin
	      PUT_LINE( "VAR" & tab & INFO_SRC & ", " & CODI.T_ADR );

		-- Copier data_ptr : data_ptr_dest <- data_ptr_src
		-- EXP laisse @doublet_src sur pile ; on en garde une copie.
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA  ,  0" );
	      PUT_LINE( tab & "SI" & CODI.T_ADR & "  " & RES_LVL_STR & ", -result__ofs,  0" );

      -- Sauver info_ptr_src = [@doublet_src + 8].
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );
	      PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & INFO_SRC );
	      PUT_LINE( tab & "DROP" );

      -- Copier l'info vers info_ptr_dest = [@doublet_dest + 8] : 16 octets pour une
      -- dimension, + 12 par dimension de plus (lot 35 : SIZ_K, FST_K, LST_K).
	      PUT_LINE( tab & "LA  " & RES_LVL_STR & ", -result__ofs" );
	      PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );
	      declare
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ) ) ) ) );
	        IDX	: TREE;
	        LONG	: NATURAL		:= 4;
	      begin
	        while  not IS_EMPTY( IDX_S )  loop
		POP( IDX_S, IDX );
		LONG := LONG + 12;
	        end loop;
	        PUT_LINE( tab & "LI" & tab & IMAGE( LONG ) );
	      end;
	      PUT_LINE( tab & "LA  " & SRC_LVL_STR & ", " & INFO_SRC );
	      PUT_LINE( tab & "BLKMOV" );
	    end;
	  end;

	elsif  FULL_TYPE.TY = DN_ENUM_LITERAL_S  then
	  EXPRESSIONS.CODE_EXP( EXP );
	  raise PROGRAM_ERROR;

	elsif  FULL_TYPE.TY = DN_RECORD
	or     FULL_TYPE.TY = DN_CONSTRAINED_RECORD
	or     FULL_TYPE.TY = DN_L_PRIVATE
	or     FULL_TYPE.TY = DN_PRIVATE
	then
				-- Copier les donnees dans le doublet alloue par l appelant (adresse dans result__ofs)
	  declare
	    TYPE_SPEC	: TREE	:= FULL_TYPE;

	  begin
	    if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	      TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );							-- (symbole .size de la vue anonyme inexistant)
	    end if;

	    declare
	      TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	      TN_STR	: constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	      LVL_STR	: constant STRING	:= INTEGER'IMAGE( ENCLOSING_LEVEL );
	    begin
	      if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
			--| Option B, etape 3 : objet resultat alloue sur la co-pile de
			--| l'APPELE (gardee : EXIT_UNLINK_MNEMONIC -> UNLINK) ; son adresse
			--| va dans data_ptr du doublet de l'appelant.  Resultat = valeur
			--| CONTRAINTE : __MUTABLE := 0.
	        declare
		RES	:constant STRING	:= "__RES" & NEW_LABEL;
		CUR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	        begin
		PUT_LINE( "VAR " & RES & ", " & CODI.T_ADR );
		if  EXP.TY = DN_AGGREGATE  then
		  DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, EXP ) ), SUR_LE_TAS => FALSE );
		  PUT_LINE( tab & "DUP" );
		  PUT_LINE( tab & "SA" & tab & CUR & ", " & RES );
		  EXPRESSIONS.CODE_AGGREGATE( EXP, TYPE_SPEC );
		else
		  declare
		    SRC	:constant STRING	:= "__SRC" & NEW_LABEL;
		  begin
		    PUT_LINE( "VAR " & SRC & ", " & CODI.T_ADR );
		    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( EXP );
		    PUT_LINE( tab & "SA" & tab & CUR & ", " & SRC );
		    PUT( tab & "LID" & tab & CUR & ", " & SRC & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TN_STR & ".__TAILLE" );
		    PUT_LINE( tab & "CO_VAR" );
		    PUT_LINE( tab & "DUP" );
		    PUT_LINE( tab & "SA" & tab & CUR & ", " & RES );					-- @DST
		    PUT( tab & "LID" & tab & CUR & ", " & SRC & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TN_STR & ".__TAILLE" );						-- LEN
		    PUT_LINE( tab & "LA" & tab & CUR & ", " & SRC );					-- @SRC
		    PUT_LINE( tab & "BLKMOV" );
		  end;
		end if;
		PUT_LINE( tab & "LI" & tab & "0" );
		PUT( tab & "SID" & tab & CUR & ", " & RES & ", " );
		CODI.REGIONS_PATH( TYPE_NAME );
		PUT_LINE( TN_STR & ".__MUTABLE" );
		PUT_LINE( tab & "LA" & tab & CUR & ", " & RES );						-- data_ptr := @objet
		PUT_LINE( tab & "SI" & CODI.T_ADR & "  " & LVL_STR & ", -result__ofs,  0" );
	        end;

	      elsif  EXP.TY = DN_AGGREGATE  then
	      -- result__ofs contient l'adresse du doublet alloue par l'appelant
	      -- Extraire data_ptr (offset 0 du doublet) pour CODE_AGGREGATE
	        PUT_LINE( tab & "LA  " & LVL_STR & ',' & tab & "-result__ofs" );
	        PUT_LINE( tab & "LA  ,  0" );			    -- data_ptr = [doublet + 0]
	        EXPRESSIONS.CODE_AGGREGATE( EXP, TYPE_SPEC );

	      else
	      -- EXP est une variable ou expression composite : BLKMOV vers la destination
	      -- Destination : data_ptr du doublet result__ofs
	        PUT_LINE( tab & "LA  " & LVL_STR & ',' & tab & "-result__ofs" );
	        PUT_LINE( tab & "LA  ,  0" );			    -- @DST = data_ptr du doublet appelant

	        PUT( tab & "LI" & tab );
	        CODI.REGIONS_PATH( TYPE_NAME );
	        PUT_LINE( TN_STR & ".size" );			    -- LEN

	        EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( EXP );
	        PUT_LINE( tab & "BLKMOV" );
	      end if;
	    end;
	  end;

	else
	-- Trou auparavant SILENCIEUX (cause du segfault R6 : result__ofs jamais
	-- rempli, BLKMOV appelant depuis un pointeur non initialise).
	-- Refus bruyant (piege n 53).
	  PUT_LINE( "; CODE_RETURN : type de retour non gere "
		& NODE_NAME'IMAGE( EXPR_TYPE.TY ) );
	  raise PROGRAM_ERROR;
	end if;

        end	STORE_FUNCTION_RESULT;
		---------------------
      end if;

		-- Chantier co-pile (n 163) : les blocs traverses par un return gardent
		-- UNLINK (pas UNLINKR) -- la valeur rendue peut vivre dans leur region
		-- (declare T : STRING := ... begin return T & T; end).  C'est l'epilogue
		-- ret_lbl du frame (EXIT_UNLINK_MNEMONIC) qui tranche pour tout le frame.
		-- PILIER 11 : depiler le contexte de chaque bloc protege traverse
		-- (note v2 par. 5bis).  Dans un HANDLER le drapeau du niveau est faux
		-- (contexte deja depile) : rien n'est emis pour ce bloc-la.
      for  L in reverse LEVEL_NUM( ENCLOSING_LEVEL + 1 ) .. CODI.CUR_LEVEL  loop
        if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;
        if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;					--| tasking E2
        PUT_LINE( tab & "UNLINK" & LEVEL_NUM'IMAGE( L ) );
      end loop;
      if  CODI.HANDLER_CTX_AT( LEVEL_NUM( ENCLOSING_LEVEL ) )  then						-- return depuis le corps protege de la
        CODI.EXC_POP;										-- procedure elle-meme (son UNLINK est a ret_lbl)
      end if;
      if  CODI.MAITRE_AT( LEVEL_NUM( ENCLOSING_LEVEL ) )  then						--| tasking E2 : le sous-programme est un maitre
        TACHES.SORTIE_DE_MAITRE;
      end if;

      PUT_LINE( tab & "BRA ret_lbl" );
    end;

  end	CODE_RETURN;
	-----------


			----------
  procedure		CODE_DELAY		( ADA_DELAY :TREE )
  is			----------
  begin
    if  TACHES.DELAI_DEJA_COMPTE( ADA_DELAY )  then							--| tasking E3 : le DELAY d'un select n'est pas
      return;											--| une instruction
    end if;
    EXPRESSIONS.CODE_EXP( D( AS_EXP, ADA_DELAY ) );							--| tasking E1 : TASKING.ATTENDRE( D ), LRM 9.6
    CODI.APPEL_NOYAU( "ATTENDRE" );

  end	CODE_DELAY;
	----------


			---------
  procedure		CODE_CASE			( ADA_CASE :TREE )
  is			---------

    CASE_EXP		: TREE		:= D( AS_EXP, ADA_CASE );
    ALTERNATIVE_S		: TREE		:= D( AS_ALTERNATIVE_S, ADA_CASE );
    POST_CASE_LBL		: constant STRING	:= NEW_LABEL;

    HAS_OTHERS		: BOOLEAN		:= FALSE;
    OTHERS_LBL		: LABEL_TYPE	:= 0;

		----------------------
    function	ALTERNATIVE_HAS_OTHERS	( ALTERNATIVE :TREE ) return BOOLEAN
    is		----------------------
      CHOICE_SEQ	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ALTERNATIVE ) );
      CHOICE		: TREE;
    begin
      while not IS_EMPTY( CHOICE_SEQ ) loop
        POP( CHOICE_SEQ, CHOICE );

        if CHOICE.TY = DN_CHOICE_OTHERS then
	return TRUE;
        end if;
      end loop;

      return FALSE;

    end	ALTERNATIVE_HAS_OTHERS;
	----------------------

			---------------------------
    procedure		ALLOCATE_ALTERNATIVE_LABELS
    is			---------------------------
      ALT_SEQ		: SEQ_TYPE	:= LIST( ALTERNATIVE_S );
      ALT_ELEM		: TREE;
      CHOICE_S		: TREE;
      ALT_LBL		: LABEL_TYPE;
    begin
      while not IS_EMPTY( ALT_SEQ ) loop
        POP( ALT_SEQ, ALT_ELEM );

        if ALT_ELEM.TY = DN_ALTERNATIVE then
	CHOICE_S := D( AS_CHOICE_S, ALT_ELEM );
	ALT_LBL  := NEW_LABEL;

	DI( CD_LABEL, CHOICE_S, INTEGER( ALT_LBL ) );

	if ALTERNATIVE_HAS_OTHERS( ALT_ELEM ) then
	  HAS_OTHERS := TRUE;
	  OTHERS_LBL := ALT_LBL;
	end if;

        elsif ALT_ELEM.TY = DN_ALTERNATIVE_PRAGMA then
	null;											--| INTENTIONNEL : pragma d'alternative, aucun code

        else
	CODI.TROU( "CODE_CASE.ALLOCATE_ALTERNATIVE_LABELS", ALT_ELEM );					--| vague 3 : boucle d'alternatives muette
        end if;
      end loop;

    end	ALLOCATE_ALTERNATIVE_LABELS;
	---------------------------

			--------------------
    procedure		CODE_CHOICE_EXP_TEST	( CHOICE :TREE; ALT_LBL :LABEL_TYPE )
    is			--------------------
      CHOICE_EXP	: TREE		:= D( AS_EXP, CHOICE );
    begin
      PUT_LINE( tab & "DUP" );					-- garde le selecteur case
      EXPRESSIONS.CODE_EXP( CHOICE_EXP );			-- valeur du choix
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & LABEL_STR( ALT_LBL ) );

    end	CODE_CHOICE_EXP_TEST;
	--------------------

			----------------------
    procedure		CODE_CHOICE_RANGE_TEST	( CHOICE :TREE; ALT_LBL :LABEL_TYPE )
    is			----------------------

      DISCRETE_RANGE	: TREE		:= D( AS_DISCRETE_RANGE, CHOICE );
      NEXT_CHOICE_LBL	: constant STRING	:= NEW_LABEL;

    begin
      if  DISCRETE_RANGE.TY = DN_RANGE  or else  DISCRETE_RANGE.TY = DN_DISCRETE_SUBTYPE  then
			--| Chantier C2 (recensement 28/07, 82 traversees ; temoin
			--| CASE_ST1) : choix = MARQUE DE SOUS-TYPE, LRM 5.4 -- la marque
			--| denote son intervalle.  MEME fenetre CGE/CGT/BF que DN_RANGE,
			--| bornes par la regle exportee CODE_DISCRETE_RANGE_BOUND, qui
			--| rend CODE_EXP(AS_EXP1/2) sur un DN_RANGE : emission de la
			--| forme historique INCHANGEE par construction (oracle : diff
			--| FINC corpus = fenetres AJOUTEES aux 82 sites, rien d'autre).
			--| Les choix de case sont STATIQUES (LRM 5.4(4)) : re-evaluer
			--| les bornes du SM_RANGE de la marque est sur.  Reste au TROU :
			--| DN_RANGE_ATTRIBUTE en choix (aucune traversee au recensement).

        -- Test borne basse : selector >= first
        PUT_LINE( tab & "DUP" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
        PUT_LINE( tab & "CGE" );
        PUT_LINE( tab & "BF" & tab & NEXT_CHOICE_LBL );

        -- Test borne haute : not (selector > last)
        PUT_LINE( tab & "DUP" );
        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & LABEL_STR( ALT_LBL ) );

        PUT_LINE( NEXT_CHOICE_LBL & ':' );

      else
        CODI.TROU( "CODE_CASE forme de choix-intervalle", DISCRETE_RANGE );					--| vague 5 : aucun test emis, l'alternative
												--| ne serait JAMAIS appariee
      end if;

    end	CODE_CHOICE_RANGE_TEST;
	----------------------

			----------------------
    procedure		CODE_ALTERNATIVE_TESTS	( ALTERNATIVE :TREE )
    is			----------------------

      CHOICE_S		: TREE		:= D( AS_CHOICE_S, ALTERNATIVE );
      CHOICE_SEQ	: SEQ_TYPE	:= LIST( CHOICE_S );
      CHOICE		: TREE;
      ALT_LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, CHOICE_S ) );

    begin
      while not IS_EMPTY( CHOICE_SEQ ) loop
        POP( CHOICE_SEQ, CHOICE );

        if CHOICE.TY = DN_CHOICE_EXP then
	CODE_CHOICE_EXP_TEST( CHOICE, ALT_LBL );

        elsif CHOICE.TY = DN_CHOICE_RANGE then
	CODE_CHOICE_RANGE_TEST( CHOICE, ALT_LBL );

        elsif CHOICE.TY = DN_CHOICE_OTHERS then
	null;											-- INTENTIONNEL : traite apres tous les tests

        else
	CODI.TROU( "CODE_ALTERNATIVE_TESTS forme de choix", CHOICE );					--| vague 5 : demi-bruyant hors lexique de grep,
												--| pris par la verification de fini
        end if;
      end loop;

    end	CODE_ALTERNATIVE_TESTS;
	----------------------

			--------------
    procedure		CODE_ALL_TESTS
    is			--------------

      ALT_SEQ		: SEQ_TYPE	:= LIST( ALTERNATIVE_S );
      ALT_ELEM		: TREE;

    begin
      while not IS_EMPTY( ALT_SEQ ) loop
        POP( ALT_SEQ, ALT_ELEM );

        if ALT_ELEM.TY = DN_ALTERNATIVE then
	CODE_ALTERNATIVE_TESTS( ALT_ELEM );

        elsif ALT_ELEM.TY = DN_ALTERNATIVE_PRAGMA then
	null;											--| INTENTIONNEL : pragma d'alternative, aucun code

        else
	CODI.TROU( "CODE_CASE.CODE_ALL_TESTS", ALT_ELEM );						--| vague 3 : boucle d'alternatives muette
        end if;
      end loop;

    end	CODE_ALL_TESTS;
	--------------

			---------------------
    procedure		CODE_ALTERNATIVE_BODY	( ALTERNATIVE :TREE )
    is			---------------------

      CHOICE_S		: TREE		:= D( AS_CHOICE_S, ALTERNATIVE );
      ALT_LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, CHOICE_S ) );
      IS_OTHERS_ALT : BOOLEAN := ALTERNATIVE_HAS_OTHERS( ALTERNATIVE );

    begin
      PUT_LINE( LABEL_STR( ALT_LBL ) & ':' );

      -- Les alternatives ordinaires sont atteintes par BT avec le selecteur
      -- encore sur la pile. L'alternative others est atteinte apres DROP.
      if not IS_OTHERS_ALT then
        PUT_LINE( tab & "DROP" );
      end if;

      CODE_STM_S( D( AS_STM_S, ALTERNATIVE ) );
      PUT_LINE( tab & "BRA" & tab & POST_CASE_LBL );

    end	CODE_ALTERNATIVE_BODY;
	---------------------

			---------------
    procedure		CODE_ALL_BODIES
    is			---------------

      ALT_SEQ		: SEQ_TYPE	:= LIST( ALTERNATIVE_S );
      ALT_ELEM		: TREE;

    begin
      while not IS_EMPTY( ALT_SEQ ) loop
        POP( ALT_SEQ, ALT_ELEM );

        if ALT_ELEM.TY = DN_ALTERNATIVE then
	CODE_ALTERNATIVE_BODY( ALT_ELEM );

        elsif ALT_ELEM.TY = DN_ALTERNATIVE_PRAGMA then
	null;											--| INTENTIONNEL : pragma d'alternative, aucun code

        else
	CODI.TROU( "CODE_CASE.CODE_ALL_BODIES", ALT_ELEM );						--| vague 3 : boucle d'alternatives muette
        end if;
      end loop;

    end	CODE_ALL_BODIES;
	---------------

  begin
    if CODI.DEBUG then
      PUT( tab50 & "; debut case" );
      NEW_LINE;
    end if;

    ALLOCATE_ALTERNATIVE_LABELS;

    -- Le selecteur reste vivant sur la pile pendant tous les tests.
    EXPRESSIONS.CODE_EXP( CASE_EXP );

    CODE_ALL_TESTS;

    -- Aucun choix ordinaire n'a reussi : on consomme le selecteur.
    PUT_LINE( tab & "DROP" );

    if HAS_OTHERS then
      PUT_LINE( tab & "BRA" & tab & LABEL_STR( OTHERS_LBL ) );
    else
      -- Normalement impossible si la semantique Ada a verifie l'exhaustivite.
      PUT_LINE( tab & "BRA" & tab & POST_CASE_LBL );
    end if;

    CODE_ALL_BODIES;

    PUT_LINE( POST_CASE_LBL & ':' );

    if CODI.DEBUG then
      PUT( tab50 & "; fin case" );
      NEW_LINE;
    end if;

  end	CODE_CASE;
	---------

			----------------------
  procedure		CODE_STM_WITH_EXP_NAME	( STM_WITH_EXP_NAME :TREE )
  is			----------------------
  begin
    if  STM_WITH_EXP_NAME.TY = DN_CODE  then
      CODE_CODE( STM_WITH_EXP_NAME );

    elsif  STM_WITH_EXP_NAME.TY = DN_ASSIGN  then
      CODE_ASSIGN( STM_WITH_EXP_NAME );

    elsif  STM_WITH_EXP_NAME.TY = DN_EXIT  then
      CODE_EXIT( STM_WITH_EXP_NAME );

    else
      CODI.TROU( "CODE_STM_WITH_EXP_NAME", STM_WITH_EXP_NAME );					--| vague 3 : dispatch muet (fossile n 115)
    end if;
  end	CODE_STM_WITH_EXP_NAME;
	----------------------

				---------
  procedure			CODE_CODE			( CODE :TREE )
  is
    OP_TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, CODE ) ) );
    AGGREG		: TREE		:= D( AS_EXP, CODE );
    NAMED_ASSOC_LIST	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, AGGREG ) );
    NAMED_ASSOC		: TREE;
    CODE_OP_B		: TREE		:= TREE_VOID;							--| ASM_OP_B : l'opcode attend sa cible
  begin

    while  not IS_EMPTY( NAMED_ASSOC_LIST )  loop
      POP( NAMED_ASSOC_LIST, NAMED_ASSOC );
      declare
        CHOICE_LIST		: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, NAMED_ASSOC ) );
        CHOICE_EXP		: TREE;
        USED_OBJECT_ID	: TREE		:= D( AS_EXP, NAMED_ASSOC );
      begin

				-- OPERATION ASM 0 PARAMETRE

        if  OP_TYPE_STR = "ASM_OP_0"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT_LINE( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

				-- OPERATION ASM 1 PARAMETRE

        elsif  OP_TYPE_STR = "ASM_OP_1"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "VAL"  then
	  declare
	    NUM_REP	:constant STRING	:=   PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) );
	  begin
	    if  NUM_REP'LENGTH >= 4 and then NUM_REP( NUM_REP'FIRST .. NUM_REP'FIRST+2) = "16#"  then
	      PUT_LINE( tab & "0x" & NUM_REP( NUM_REP'FIRST+3 .. NUM_REP'LAST-1 ) );
	    else
	      PUT_LINE( tab & NUM_REP );
	    end if;
	  end;
	end if;

				-- OPERATION ASM 2 PARAMETRES

        elsif  OP_TYPE_STR = "ASM_OP_2"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "LVL"  then
	  PUT( ' ' & PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OFS"  then
	  if  USED_OBJECT_ID.TY = DN_NUMERIC_LITERAL  then
	    PUT_LINE( " ," & tab & PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) ) );
	  elsif  USED_OBJECT_ID.TY = DN_FUNCTION_CALL
	     and then PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) ) = """-"""
	  then
	    declare
	      NAMED_ASSOC_LIST	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, USED_OBJECT_ID ) );
	      NAMED_ASSOC		: TREE;
	      FUNCTION_NAME_STRING	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) );
	    begin
	      POP( NAMED_ASSOC_LIST, NAMED_ASSOC );
	      PUT_LINE( " ," & tab & '-' & PRINT_NAME( D( LX_NUMREP, NAMED_ASSOC ) ) );
	    end;
	  end if;
	end if;

				-- OPERATION ASM 3 PARAMETRES

        elsif  OP_TYPE_STR = "ASM_OP_3"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "LVL"  then
	  PUT( ' ' & PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "DISP"  then
	  if  USED_OBJECT_ID.TY = DN_NUMERIC_LITERAL  then
	    PUT( " ," & tab & PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) ) );
	  elsif  USED_OBJECT_ID.TY = DN_FUNCTION_CALL
	     and then PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) ) = """-"""
	  then
	    declare
	      NAMED_ASSOC_LIST	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, USED_OBJECT_ID ) );
	      NAMED_ASSOC		: TREE;
	      FUNCTION_NAME_STRING	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) );
	    begin
	      POP( NAMED_ASSOC_LIST, NAMED_ASSOC );
	      PUT( " ," & tab & '-' & PRINT_NAME( D( LX_NUMREP, NAMED_ASSOC ) ) );
	    end;
	  end if;
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OFS"  then
	  if  USED_OBJECT_ID.TY = DN_NUMERIC_LITERAL  then
	    PUT_LINE( ',' & tab & PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) ) );
	  elsif  USED_OBJECT_ID.TY = DN_FUNCTION_CALL
	     and then PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) ) = """-"""
	  then
	    declare
	      NAMED_ASSOC_LIST	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, USED_OBJECT_ID ) );
	      NAMED_ASSOC		: TREE;
	      FUNCTION_NAME_STRING	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D(AS_NAME, USED_OBJECT_ID ) ) );
	    begin
	      POP( NAMED_ASSOC_LIST, NAMED_ASSOC );
	      PUT_LINE( " ," & tab & '-' & PRINT_NAME( D( LX_NUMREP, NAMED_ASSOC ) ) );
	    end;
	  end if;
	end if;

				-- BRANCHEMENT OU ETIQUETTE LOCALE (MACHINE_CODE.ASM_OP_B)

        elsif  OP_TYPE_STR = "ASM_OP_B"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  CODE_OP_B := USED_OBJECT_ID;
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "CIBLE"  then
	  declare
	    OP	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, CODE_OP_B ) );
	    NUM	:constant STRING	:= PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) );
	  begin
	    if  OP = "LBL"  then
	      PUT_LINE( "MC" & NUM & ':' );								-- etiquette de l'espace de noms de la procedure
	    elsif  NUM = "0"  then
	      PUT_LINE( tab & OP & tab & "ret_lbl" );							-- sortie de la procedure
	    else
	      PUT_LINE( tab & OP & tab & "MC" & NUM );
	    end if;
	  end;
	end if;

				-- CELLULE DU NIVEAU 0 PARTAGEE AVEC LE RUN-TIME (MACHINE_CODE.ASM_OP_S)

        elsif  OP_TYPE_STR = "ASM_OP_S"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "CELLULE"  then
	  PUT_LINE( tab & "0, STANDARD." & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) & "_disp" );
	end if;

				-- BRANCHEMENT VERS UNE ETIQUETTE DU RUN-TIME (MACHINE_CODE.ASM_OP_R)

        elsif  OP_TYPE_STR = "ASM_OP_R"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "ETIQUETTE"  then
	  declare
	    LITTERAL	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) );		-- EXC_RAISE : STANDARD.exc_raise_
	    NOM		: STRING( LITTERAL'RANGE );
	  begin
	    for  I in LITTERAL'RANGE  loop
	      if  LITTERAL( I ) in 'A' .. 'Z'  then
	        NOM( I ) := CHARACTER'VAL( CHARACTER'POS( LITTERAL( I ) ) + 32 );
	      else
	        NOM( I ) := LITTERAL( I );
	      end if;
	    end loop;
	    PUT_LINE( tab & "STANDARD." & NOM & '_' );
	  end;
	end if;

        end if;

      end;
    end loop;

  end	CODE_CODE;
	---------


			---------------
  function		REFERENCE_OBJET	( E, DEFN :TREE )		return BOOLEAN
  is			---------------
	--| Lot 50 (LRM 5.2) : l'expression E nomme-t-elle l'objet DEFN ?  Pour un agregat
	--| affecte a son propre objet (R := (X => 1, Y => R.X)), la valeur doit etre
	--| construite AVANT d'ecrire la destination.  Reponse prudente : TRUE pour toute
	--| forme non reconnue.
    S	: SEQ_TYPE;
    X	: TREE;
  begin
    if  E = TREE_VOID  or else  E = TREE_NIL  then
      return  FALSE;
    end if;
    case  E.TY  is
    when  DN_USED_OBJECT_ID  =>
      return  D( SM_DEFN, E ) = DEFN;
    when  DN_NUMERIC_LITERAL | DN_STRING_LITERAL | DN_NULL_ACCESS | DN_USED_CHAR  =>
      return  FALSE;
    when  DN_PARENTHESIZED | DN_QUALIFIED | DN_CONVERSION | DN_NAMED  =>
      return  REFERENCE_OBJET( D( AS_EXP, E ), DEFN );
    when  DN_SELECTED | DN_ALL | DN_SLICE  =>
      return  REFERENCE_OBJET( D( AS_NAME, E ), DEFN );
    when  DN_SHORT_CIRCUIT  =>
      return  REFERENCE_OBJET( D( AS_EXP1, E ), DEFN )  or else  REFERENCE_OBJET( D( AS_EXP2, E ), DEFN );
    when  DN_INDEXED  =>
      if  REFERENCE_OBJET( D( AS_NAME, E ), DEFN )  then
        return  TRUE;
      end if;
      S := LIST( D( AS_EXP_S, E ) );
    when  DN_FUNCTION_CALL  =>
      S := LIST( D( SM_NORMALIZED_PARAM_S, E ) );
    when  DN_AGGREGATE  =>
      S := LIST( D( SM_NORMALIZED_COMP_S, E ) );
      if  IS_EMPTY( S )  then
        return  TRUE;
      end if;
    when  others  =>
      return  TRUE;
    end case;
    while  not IS_EMPTY( S )  loop
      POP( S, X );
      if  REFERENCE_OBJET( X, DEFN )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	REFERENCE_OBJET;
	---------------


			--------
  function		A_OTHERS		( AGG :TREE )	return BOOLEAN
  is			--------
	--| Tasking E5 : l'agregat, ou un de ses sous-agregats, a-t-il un choix OTHERS ?  Lui seul
	--| demande les bornes de l'objet ; sans lui l'agregat a les siennes (c64105e : tableaux nuls).
	--| Lot Booch A10 : remontee au niveau du paquetage (aussi pour un composant dynamique).
    SEQ, CHOIX	: SEQ_TYPE;
    X, C		: TREE;
  begin
    if  AGG.TY /= DN_AGGREGATE  then
      return  FALSE;
    end if;
    SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, X );
      if  X.TY = DN_NAMED  then
        CHOIX := LIST( D( AS_CHOICE_S, X ) );
        while  not IS_EMPTY( CHOIX )  loop
	POP( CHOIX, C );
	if  C.TY = DN_CHOICE_OTHERS  then
	  return  TRUE;
	end if;
        end loop;
        X := D( AS_EXP, X );
      end if;
      if  A_OTHERS( X )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	A_OTHERS;
	--------


			------------------
  function		LIT_LA_DESTINATION	( SRC_EXP, DST_NAME :TREE )	return BOOLEAN
  is			------------------
	--| Lot Booch A10 (LRM 5.2) : la valeur SRC_EXP nomme-t-elle l'objet dont DST_NAME
	--| (R.C, T (I).C, R.C (L .. H)...) est une partie ?  Reponse prudente : TRUE si la
	--| racine de la destination n'est pas un simple nom d'objet (P.all.C, F (X).C).
    RACINE	: TREE	:= DST_NAME;
  begin
    while  RACINE.TY = DN_SELECTED  or else  RACINE.TY = DN_INDEXED  or else  RACINE.TY = DN_SLICE  loop
      RACINE := D( AS_NAME, RACINE );
    end loop;
    if  RACINE.TY /= DN_USED_OBJECT_ID  then
      return  TRUE;
    end if;
    return  REFERENCE_OBJET( SRC_EXP, D( SM_DEFN, RACINE ) );
  end	LIT_LA_DESTINATION;
	------------------


			---------------
  function		RECORD_CONTROLE	( REC_TYPE :TREE;  SOUS_TYPE_CONTRAINT :BOOLEAN )	return BOOLEAN
  is			---------------
	--| Lot 34 (LRM 5.2) : affectation a un record STATIQUE a discriminants dont la
	--| destination est CONTRAINTE (sous-type contraint, objet designe, ou type sans
	--| defauts) : les discriminants de la valeur doivent etre ceux de la destination.
    BASE	: TREE	:= CODI.FULL_TYPE_VIEW( REC_TYPE );
  begin
    return  CODI.CHECKS_ENABLED
      and then  BASE.TY = DN_RECORD
      and then  not CODI.EST_RECORD_DYNAMIQUE( BASE )
      and then  not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, BASE ) ) )
      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )
      and then  ( SOUS_TYPE_CONTRAINT  or else  not CODI.A_DISCRIMINANTS_PAR_DEFAUT( BASE ) );
  end	RECORD_CONTROLE;
	---------------


			----------------------
  procedure		COPIE_RECORD_CONTROLEE	( SRC_EXP, REC_TYPE :TREE;  PATRON :STRING := "" )
  is			----------------------
	--| Lot 34 : pile = @DST.  Source (agregat : temporaire de cadre) ; discriminants
	--| egaux, sinon CONSTRAINT_ERROR avant toute ecriture ; copie de .size octets.
	--| Lot 51 : PATRON /= "" (formel out / in out d'un record a defauts) -- cellule
	--| contenant @patron de l'actuel : controle seulement si son _CONTR /= 0.
    N	:constant STRING	:= NEW_LABEL;
    LIBRE	:constant STRING	:= NEW_LABEL;
    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    DST	:constant STRING	:= "__RDD" & N;
    SRC	:constant STRING	:= "__RDS" & N;
    TMP	:constant STRING	:= "__RDT" & N;
    BASE	: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID	: TREE;

    procedure	CHAMP	( V :STRING;  DISCR :TREE )
    is
    begin
      PUT( tab & CODI.OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR ) ) & tab & LVL & ", " & V & ", " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & "."
    	    & PRINT_NAME( D( LX_SYMREP, DISCR ) ) );
    end	CHAMP;
  begin
    PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
    PUT_LINE( "VAR " & SRC & ", " & CODI.T_ADR );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
    if  SRC_EXP.TY = DN_AGGREGATE  then							--| agregat : temporaire de cadre
      PUT( "VAR " & TMP & "__dat, " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & ".size" );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
    else
      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
    end if;
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
    if  PATRON /= ""  then									--| lot 51 : actuel non contraint ->
      PUT_LINE( tab & "LA" & tab & LVL & ", " & PATRON );					--| discriminants libres
      PUT_LINE( tab & "LD  ,  4" );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & LIBRE );
    end if;
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, ID );
        CHAMP( DST, ID );
        CHAMP( SRC, ID );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end loop;
    if  PATRON /= ""  then
      PUT_LINE( LIBRE & ':' );
    end if;
    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
    PUT( tab & "LI" & tab );
    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & ".size" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );
    PUT_LINE( tab & "BLKMOV" );
  end	COPIE_RECORD_CONTROLEE;
	----------------------


				-----------
  procedure			CODE_ASSIGN		( ASSIGN :TREE )
  is				-----------

    DST_NAME	: TREE	:= D( AS_NAME, ASSIGN );							-- DESTINATION DONT ON VEUT L ADRESSE POUR Y METTRE LA SOURCE
    SRC_EXP	: TREE	:= CODI.AGREGAT_NU( D( AS_EXP, ASSIGN ) );					-- EXPRESSION SOURCE A AFFECTER (lot 80 : ((agregat)))
    BASE_DST_NAME	: TREE	:= DST_NAME;								-- Pour le cas DN_SELECTED eventuel

  begin
    declare

		-------------------
      procedure	AGREGAT_A_L_ADRESSE	( TYP :TREE )						--| lot Booch A12 (LRM 5.2) : @DST sur la pile.
      is		-------------------							--| Un agregat qui lit l'objet de sa destination
											--| (X.Q := (X.Q.B, X.Q.A);) est construit dans
											--| un temporaire de la co-pile puis copie ;
											--| ecrit en place, il lisait des composants
											--| deja modifies.  Composant, element de
											--| tableau, objet designe -- l'objet entier et
											--| la tranche le font deja (lots 88, A14).
        N		:constant STRING	:= NEW_LABEL;
        LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        TMP		:constant STRING	:= "__TCS" & N;
        DST		:constant STRING	:= "__TCD" & N;
        ARTICLE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  not CODI.EST_RECORD_DYNAMIQUE( TYP );
        DYNAMIQUE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( TYP );
        MUTABLE	: BOOLEAN		:= DYNAMIQUE  and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYP );	--| lot Booch A12b : l'objet peut changer
        LEN		:constant STRING	:= "__TCL" & N;						--| de discriminants, donc de longueur
        MAX		:constant STRING	:= "__TCM" & N;						--| -- temporaire a la taille MAXIMALE
        TABLEAU	: BOOLEAN		:= TYP.TY = DN_CONSTRAINED_ARRAY
					   and then  ( D( XD_SOURCE_NAME, TYP ).TY = DN_TYPE_ID
						     or else  D( XD_SOURCE_NAME, TYP ).TY = DN_SUBTYPE_ID );

		--------
        procedure	LONGUEUR								-- octets de la destination
        is	--------
        begin
	if  ARTICLE  then
	  PUT( tab & "LI" & tab );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYP ) ) ) & ".size" );
	elsif  DYNAMIQUE  then									-- option B : cellule LEN (voir plus bas)
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
	else
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, TYP ) ) & ", " );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".SIZ__" );						-- SIZ (bits)
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );
	end if;
        end	LONGUEUR;
	--------

      begin
        if  ( ARTICLE  or else  DYNAMIQUE  or else  TABLEAU )  and then  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )  then
	PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	if  DYNAMIQUE  then									--| option B : __TAILLE de l'objet ; objet
	  PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );						--| MUTABLE (lot A12b) : taille maximale du
	  PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );					--| type, celle de sa place
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__TAILLE" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	  if  MUTABLE  then
	    declare
	      FIGE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      DECLARATIONS.CODE_TAILLE_MAX( TYP, MAX );
	      PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "BT" & tab & FIGE );						-- objet contraint : meme longueur
	      PUT_LINE( tab & "LD" & tab & LVL & ", " & MAX );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	      PUT_LINE( FIGE & ':' );
	    end;
	  end if;
	end if;
	LONGUEUR;
	PUT_LINE( tab & "CO_VAR" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	if  DYNAMIQUE  then									-- le temporaire part d'une copie de l'objet :
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );					-- ses descripteurs (OFS relatifs) y sont
	  LONGUEUR;										-- valides avant que l'agregat s'y ecrive
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "BLKMOV" );
	end if;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, TYP );
	PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	LONGUEUR;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	PUT_LINE( tab & "BLKMOV" );
        else
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, TYP );
        end if;
      end	AGREGAT_A_L_ADRESSE;
	-------------------

		---------
      procedure	STORE_VAL		( VAL_TYPE_SPEC :TREE )
      is		---------
        TYPE_SPEC	: TREE	:= VAL_TYPE_SPEC;
      begin
        TYPE_SPEC := CODI.VUE_COMPLETE( TYPE_SPEC );							--| lot 79 : aussi type d'abord incomplet

        case  TYPE_SPEC.TY  is
        when  DN_ACCESS | DN_CONSTRAINED_ACCESS =>
	PUT_LINE( tab & "SA" );

        when  DN_ENUMERATION | DN_INTEGER | DN_FIXED | DN_FLOAT =>
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );							--| lot 66 (LRM 5.2) : gamme du sous-type du
	PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( TYPE_SPEC ) );						--| composant, de l'objet designe ou nomme

        when others =>
	PUT_LINE ( "!!! STORE_VAL TYPE_SPEC.TY ILLICITE " & NODE_NAME'IMAGE ( TYPE_SPEC.TY ) );
	raise  PROGRAM_ERROR;
        end case;

      end STORE_VAL;
	---------

    begin

      if  D( SM_EXP_TYPE, DST_NAME ).TY = DN_VOID  then
        PUT_LINE( "!!! CODE_ASSIGN: destination selected non typee ou composante inexistante probleme frontend probable" );
        raise PROGRAM_ERROR;
      end if;

      if  DST_NAME.TY = DN_ALL
        and then  CODI.EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, DST_NAME ) ) )
      then												--| Q1b : bornes dans l'en-tete
        EXPRESSIONS.CODE_AFFECTATION_EN_TETE( DST_NAME, SRC_EXP );

      elsif  DST_NAME.TY = DN_ALL  then									-- AFFECTATION A UN ELEMENT POINTE
        declare
	DST_TYPE : TREE := D( SM_EXP_TYPE, DST_NAME );
        begin
	DST_TYPE := CODI.VUE_COMPLETE( DST_TYPE );							--| lot 79 : aussi type d'abord incomplet

	if  DST_TYPE.TY = DN_CONSTRAINED_RECORD  then							-- pilier 3.7 : vue contrainte -> base
	  DST_TYPE := D( SM_BASE_TYPE, DST_TYPE );
	end if;

	EXPRESSIONS.CODE_OBJECT_ADDRESS( DST_NAME );							-- @objet designe

	if  DST_TYPE.TY = DN_RECORD  and then  RECORD_CONTROLE( DST_TYPE, TRUE )  then		--| lot 34 : objet designe, contraint
	  COPIE_RECORD_CONTROLEE( SRC_EXP, DST_TYPE );
	elsif  DST_TYPE.TY = DN_RECORD  then
	  if  SRC_EXP.TY = DN_AGGREGATE  then								--| LEN n'est empile que pour BLKMOV : avant,
	    AGREGAT_A_L_ADRESSE( DST_TYPE );						--| CODE_AGGREGATE le prenait pour @DST

	  elsif  CODI.EST_RECORD_DYNAMIQUE( DST_TYPE )  then						--| option B : LEN = __TAILLE de la source
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, DST_TYPE );

	  else
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DST_TYPE ) ) ) & ".size" );
			--| Vague 2 (n 112) : le "A VERIFIER" est verifie -- le La
			--| inconditionnel etait un trou (source reference de composant
			--| = @data nue, le La lisait un data comme un data_ptr).
			--| Regle unique.  Diff FINC : identique sur les sources
			--| @doublet, La retire sur les sources @data (bug latent paye).
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );

	    PUT_LINE( tab & "BLKMOV" );
	  end if;

	elsif  DST_TYPE.TY = DN_ARRAY or else DST_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    AGREGAT_A_L_ADRESSE( DST_TYPE );
	  elsif  DST_TYPE.TY = DN_CONSTRAINED_ARRAY						--| designe tableau contraint NOMME : BLKMOV,
	    and then  ( D( XD_SOURCE_NAME, DST_TYPE ).TY = DN_TYPE_ID				--| LEN = SIZ du patron du type (comme la voie
		      or else  D( XD_SOURCE_NAME, DST_TYPE ).TY = DN_SUBTYPE_ID )			--| variable) ; c41303b/j
	  then
	    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DST_TYPE ) ) & ", " );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( CODI.TYPE_INFO_STR( DST_TYPE ) & ".SIZ__" );					-- SIZ (bits)
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );									-- LEN en octets
	    if  SRC_EXP.TY = DN_STRING_LITERAL  then
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), DST_TYPE );	--| lot 88
	      PUT_LINE( tab & "LCA" & tab & IDL.ANONYMOUS_NAME_AT( SRC_EXP ) & ".data_ptr" );
	      PUT_LINE( tab & "LA" );									-- @SRC = data_ptr
	    elsif  SRC_EXP.TY = DN_SLICE  then
	      EXPRESSIONS.CODE_SLICE( SRC_EXP, IS_DESTINATION => TRUE );				-- @src, len_src
	      PUT_LINE( tab & "DROP" );								-- longueur = celle de la destination
	    else
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	    end if;
	    PUT_LINE( tab & "BLKMOV" );

	  else
	    PUT_LINE( "; CODE_ASSIGN DN_ALL array source non aggregate a completer" );
	    raise PROGRAM_ERROR;
	  end if;

	else
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  STORE_VAL( DST_TYPE );
	end if;
        end;

      elsif  DST_NAME.TY = DN_SELECTED  then								-- AFFECTATION A UN SELECTED (COMPOSANTE DE RECORD PAR EX.)
			------------------------------
			SEE_IF_REPRESENTED_DESTINATION:
        declare
	DESIGNATOR      : TREE := D( AS_DESIGNATOR, DST_NAME );
	DESIGNATOR_DEFN : TREE := D( SM_DEFN, DESIGNATOR );
        begin
	if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( DESIGNATOR_DEFN )  then
	  EXPRESSIONS.CODE_OBJECT_ADDRESS( D( AS_NAME, DST_NAME ) );
	  REPRESENTED_ITEMS.CODE_STORE_REP_COMPONENT( DESIGNATOR_DEFN, SRC_EXP );
	  return;
	end if;
        end	SEE_IF_REPRESENTED_DESTINATION;
		------------------------------

			--------------------
			DESTINATION_SELECTED:
        declare
	DST_TYPE : TREE := CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, DST_NAME ) );				--| lot 31 : vue complete (composant de type
												--| prive, c61010a : retombait au scalaire)
        begin
	if  DST_TYPE.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	  DST_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, DST_TYPE ) );
	end if;

	if  CODI.EST_SELECTION_DYNAMIQUE( DST_NAME )  then
			--| Option B : destination = donnees du composant, LEN = SIZ du
			--| descripteur (bits -> octets), source = @data (regle n 112).
	  declare
	    DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    PUT_LINE( "VAR " & DESC & ", " & CODI.T_ADR );
	    EXPRESSIONS.CODE_SELECTED( DST_NAME, IS_SOURCE => FALSE );				-- @descripteur
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	    CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, DST_NAME ) ) );		-- @DST
	    if  SRC_EXP.TY /= DN_AGGREGATE  then						--| lot 58 (LRM 5.2.1) : le descripteur a la
	      declare									--| disposition d'un patron (lot 55) : c'est
	        DD	:constant STRING	:= "__AFV" & NEW_LABEL;			--| l'info de la destination ; longueurs
	      begin									--| controlees (tranche, fonction, objet)
	        PUT_LINE( "VAR " & DD & ", " & CODI.T_ADR );
	        PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	        EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, DST_TYPE, DD, DESC );
	      end;
	      return;
	    end if;
	    if  A_OTHERS( SRC_EXP )  then								--| lot Booch A10 (LRM 4.3.2) : OTHERS prend
	      declare										--| les bornes de la destination, lues
	        COMP_ID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, DST_NAME ) );		--| dans son descripteur ; ni glissement
	        TMP	:constant STRING	:= "__AFT" & NEW_LABEL;				--| ni controle de longueur
	      begin
	        if  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )  then					--| LRM 5.2 : l'agregat lit l'objet --
		PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );					--| construit dans un temporaire de la
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );	--| co-pile, puis copie (comme le lot 88)
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "CO_VAR" );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
		EXPRESSIONS.CODE_AGREGAT_AU_DESCRIPTEUR( SRC_EXP, COMP_ID, DESC );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );							-- LEN
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );				-- @SRC
		PUT_LINE( tab & "BLKMOV" );
	        else
		EXPRESSIONS.CODE_AGREGAT_AU_DESCRIPTEUR( SRC_EXP, COMP_ID, DESC );		-- @DST consommee
	        end if;
	      end;
	      return;
	    end if;
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );									-- LEN
	    declare										--| agregat : doublet a bornes propres (choix,
	      SRCI	:constant STRING	:= "__AFI" & NEW_LABEL;					--| ou S'FIRST) ; longueur controlee (SIZ egales)
	    begin
	      PUT_LINE( "VAR " & SRCI & ", " & CODI.T_ADR );
	      EXPRESSIONS.CODE_ARRAY_OPERAND( SRC_EXP, "AFDYN_" & NEW_LABEL,
					  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, D( SM_EXP_TYPE, DST_NAME ) ) ) );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & SRCI );
	      PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @SRC
	      if  CODI.CHECKS_ENABLED  then
		PUT_LINE( tab & "LID" & tab & LVL & ", " & SRCI & ", 0" );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
	    end;
	    PUT_LINE( tab & "BLKMOV" );
	  end;
	  return;
	end if;

      -- Calculer l'adresse destination : @R.C, @A(I).C, etc.
	EXPRESSIONS.CODE_SELECTED( DST_NAME, IS_SOURCE => FALSE );

	if  DST_TYPE.TY = DN_RECORD  then

	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    AGREGAT_A_L_ADRESSE( DST_TYPE );

	  elsif  CODI.EST_RECORD_DYNAMIQUE( DST_TYPE )  then					--| lot 31 : composant record dynamique --
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, DST_TYPE );			--| __TAILLE de la source, discriminants

	  else
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DST_TYPE ) ) ) & ".size" );

	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );				--| vague 2 (n 112) : discrimination locale -> regle unique
										--| (QUALIFIED desormais dans la regle) ; diff FINC = orthographe seule

	    PUT_LINE( tab & "BLKMOV" );
	  end if;

	elsif  DST_TYPE.TY = DN_ARRAY  or else  DST_TYPE.TY = DN_CONSTRAINED_ARRAY  then

	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    AGREGAT_A_L_ADRESSE( DST_TYPE );
	  else
			--| Lot 58 (LRM 5.2.1) : composant tableau R.C d'un sous-type contraint.  Pas
			--| de .size pour un tableau : la destination devient un doublet de cellules
			--| ( @donnees, @info ELABOREE du sous-type du composant ), puis copie avec
			--| controle des longueurs et glissement.
	    declare
	      N	:constant STRING	:= NEW_LABEL;
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & DIC & ", " & CODI.T_ADR );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );					-- @donnees du composant (deja empilee)
	      EXPRESSIONS.CODE_INFO_COMPOSANT( DST_NAME, "AFC_" & N );				-- @info
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, DST_TYPE, DD, DIC );
	    end;
	  end if;

	else
         -- Scalaire : pile = @destination, valeur
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  STORE_VAL( DST_TYPE );
	end if;
        end	DESTINATION_SELECTED;
		--------------------


      elsif  DST_NAME.TY = DN_INDEXED  then								-- AFFECTATION A UN ELEMENT DE TABLEAU
				-------------------
				DESTINATION_INDEXED:
        declare
	INDEXED_TYPE	: TREE	:= D( SM_EXP_TYPE, DST_NAME );
	CONTRAINT		: BOOLEAN;

        begin
	INDEXED_TYPE := CODI.VUE_COMPLETE( INDEXED_TYPE );
	CONTRAINT := INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD;

	if  INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD  then							-- pilier 3.7 : vue contrainte -> base
	  INDEXED_TYPE := D( SM_BASE_TYPE, INDEXED_TYPE );
	end if;

	EXPRESSIONS.CODE_INDEXED( DST_NAME );								-- @DST

	if  INDEXED_TYPE.TY = DN_RECORD  and then  RECORD_CONTROLE( INDEXED_TYPE, CONTRAINT )  then	--| lot 91 (LRM 5.2) : element d'un
	  COPIE_RECORD_CONTROLEE( SRC_EXP, INDEXED_TYPE );						--| sous-type composant contraint

	elsif  SRC_EXP.TY = DN_AGGREGATE  then
	  AGREGAT_A_L_ADRESSE( INDEXED_TYPE );

	elsif  CODI.EST_RECORD_DYNAMIQUE( INDEXED_TYPE )  then						--| lot 27 : composant record dynamique,
	  EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, INDEXED_TYPE );				--| LEN = __TAILLE de la source, controle

	elsif  INDEXED_TYPE.TY in CLASS_UNCONSTRAINED_COMPOSITE						-- DN_RECORD .. DN_ARRAY
		or else  INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD
		or else  INDEXED_TYPE.TY = DN_CONSTRAINED_ARRAY
	then
	  if  SRC_EXP.TY = DN_STRING_LITERAL  and then  INDEXED_TYPE.TY /= DN_CONSTRAINED_ARRAY  then	--| lot 58 : tableau contraint -> copie controlee
			--| FIX v3 30/07 (SLICE1 : le v2 emettait LI 0 -- CD_IMPL_SIZE
			--| n'est PAS pose sur les sous-types composants, et DI rend 0
			--| sans aboyer, contrairement a CD_LEVEL : incoherence des
			--| defauts d'attributs, notee).  Pour un LITTERAL, la longueur
			--| juste et DISPONIBLE est celle du litteral : LX_SYMREP contient
			--| les guillemets (cf. CODE_STRING_LITERAL, 'FIRST+1..'LAST-1),
			--| donc 'LENGTH - 2.  Source : STR + LCA data_ptr + La (idiome
			--| de la branche destination-objet).
	    declare
	      LIT_LEN	:constant INTEGER	:= PRINT_NAME( D( LX_SYMREP, SRC_EXP ) )'LENGTH - 2;
	    begin
	      PUT_LINE( tab & "LI" & tab & IMAGE( LIT_LEN ) );					-- LEN = longueur du litteral (octets)
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), INDEXED_TYPE );	--| lot 88
	      PUT_LINE( tab & "LCA" & tab & IDL.ANONYMOUS_NAME_AT( SRC_EXP ) & ".data_ptr" );
	      PUT_LINE( tab & "LA" );							-- @SRC = data_ptr
	      PUT_LINE( tab & "BLKMOV" );
	    end;

	  elsif  INDEXED_TYPE.TY = DN_CONSTRAINED_ARRAY  then					--| lot 58 (LRM 5.2.1) : element tableau d'un
	    declare									--| tableau de tableaux -- doublet de cellules
	      N	:constant STRING	:= NEW_LABEL;					--| ( @donnees, @info elaboree ), longueurs
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| controlees, glissement
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & DIC & ", " & CODI.T_ADR );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	      EXPRESSIONS.CODE_INFO_COMPOSANT( DST_NAME, "AFC_" & N );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, INDEXED_TYPE, DD, DIC );
	    end;

	  else
	    PUT( tab & "LI" & tab );								-- record : .size existe (nomme par construction)
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, INDEXED_TYPE ) );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, INDEXED_TYPE ) ) ) & ".size" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );					--| vague 2 (n 112) : regle unique
	    PUT_LINE( tab & "BLKMOV" );
	  end if;

	else
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  STORE_VAL( INDEXED_TYPE );
	end if;

        end	DESTINATION_INDEXED;
		-------------------

      elsif  DST_NAME.TY = DN_USED_OBJECT_ID  then							-- AFFECTATION A UN OBJET
				--------------------------
				DESTINATION_USED_OBJECT_ID:
        declare
	NAME_TYPE : TREE		:= D( SM_EXP_TYPE, DST_NAME );
	DEFN	: TREE		:= D( SM_DEFN, DST_NAME );
	BORNES	: LABEL_TYPE	:= 0;								--| tasking E5 : bloc des bornes de l'objet

			-----------------
	function		SOUS_TYPE_CONTROLE	return TREE
	is		-----------------
	    -- Lot 67 (LRM 8.5) : un objet renommant a le sous-type de l'objet renomme
	    -- (XJ : INTEGER RENAMES J, J : INT -- XJ := INTEGER'LAST leve) ; a travers
	    -- une chaine de renommages (formel in out d'une instance, c85005g).
	  T	: TREE	:= NAME_TYPE;
	  O	: TREE	:= DEFN;
	  E	: TREE;
	begin
	  while  O.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, O )  loop
	    E := D( SM_INIT_EXP, O );
	    exit when  E = TREE_VOID  or else  E.TY not in CLASS_NAME;
	    if  D( SM_EXP_TYPE, E ) /= TREE_VOID  then
	      T := D( SM_EXP_TYPE, E );
	    end if;
	    exit when  E.TY /= DN_USED_OBJECT_ID;
	    O := D( SM_DEFN, E );
	  end loop;
	  return  T;
	end	SOUS_TYPE_CONTROLE;
		-----------------

			----------------
	procedure		PREPARER_BORNES
	is		----------------
	    -- Tasking E5 (LRM 4.3.2, c85006a) : agregat affecte a un objet d'un type tableau NON
	    -- contraint (formel, renommage) : ses bornes sont celles de l'objet, relevees ici dans
	    -- un bloc local, lu par l'agregat (OTHERS, controle des longueurs).
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, NAME_TYPE ) );
	  IDX	: TREE;
	  N	: NATURAL		:= 0;
	begin
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    N := N + 1;
	  end loop;
	  BORNES := NEW_LABEL;
	  declare
	    B	:constant STRING	:= "__BOA" & LABEL_STR( BORNES );
	    P	:constant STRING	:= B & "_p";

	    procedure	CHAMP	( SOURCE, CIBLE :STRING )
	    is
	    begin
	      PUT( tab & "LID" & tab & LVL & ", " & P & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, NAME_TYPE ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( NAME_TYPE ) & '.' & SOURCE );
	      PUT_LINE( tab & "SD" & tab & LVL & ", " & B & '.' & CIBLE );
	    end	CHAMP;

	  begin
	    PUT_LINE( "namespace " & B );
	    PUT_LINE( "  VAR SIZ__, D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    for  K in 1 .. N  loop
	      PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
	      PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
	    end loop;
	    PUT_LINE( "end namespace" );
	    PUT_LINE( "VAR " & P & ", " & CODI.T_ADR );
	    if  DEFN.TY in CLASS_PARAM_NAME  then							-- @info : seconde moitie du doublet
	      PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) )
		      & ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	    else
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
	      CODI.REGIONS_PATH( DEFN );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u" );
	    end if;
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & P );
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & P & ", 0" );
	    CODI.CONTROLE_TAILLE;										--| lot Booch A22
	    PUT_LINE( tab & "SD" & tab & LVL & ", " & B & ".SIZ__" );
	    CHAMP( "COMP_SIZ", "_COMP_SIZ" );
	    for  K in 1 .. N  loop
	      CHAMP( "FST_" & IMAGE( K ), "_FST_" & IMAGE( K ) );
	      CHAMP( "LST_" & IMAGE( K ), "_LST_" & IMAGE( K ) );
	    end loop;
	  end;
	end	PREPARER_BORNES;
		----------------

			------------------
	procedure		AGREGAT_DE_L_OBJET							--| @DST sur la pile
	is		------------------
	begin
	  if  BORNES /= 0  then
	    EXPRESSIONS.CODE_AGGREGATE_INFO( SRC_EXP, NAME_TYPE, "__BOA" & LABEL_STR( BORNES ), PATRON => FALSE );
	  else
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );
	  end if;
	end	AGREGAT_DE_L_OBJET;
		------------------

        begin
				-- Resolve private to full type -- regle unique de percage (suit
				-- SM_DERIVED : temoin CONV_DER1 30/07, DS := DSET(S), derive d'un prive)
	NAME_TYPE := CODI.FULL_TYPE_VIEW( NAME_TYPE );

	if  CODI.EST_INDIRECT( DEFN )  then								--| lot 72 : renommant ou clause d'adresse
				--------------
				MANAGE_RENAMES:
	  declare
	    DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	    DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	  begin
	    if  NAME_TYPE.TY in CLASS_SCALAR  then
	      EXPRESSIONS.CODE_EXP( SRC_EXP );
	      EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );					--| lot 67 : sous-type de l'objet renomme
	      PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( NAME_TYPE ) & tab & IMAGE( DEFN_LVL ) & ", " & tab );
	      REGIONS_PATH( DEFN );
	      PUT_LINE( DEFN_STR & "_disp, 0" );
	      return;
	    end if;
	  end	MANAGE_RENAMES;
		--------------
	end if;

	if  CODI.EST_ACCES( NAME_TYPE )  then								-- OBJET ASSIGNE DE TYPE ACCES
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  if  DEFN.TY in CLASS_VC_NAME  or else  DEFN.TY in CLASS_PARAM_NAME  then
	    EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, DEFN ) );					-- sous-type d'acces contraint (3.8)
	  end if;
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_ARRAY  or  NAME_TYPE.TY = DN_CONSTRAINED_ARRAY  then				-- OBJET ASSIGNE TABLEAU

	  if  SRC_EXP.TY = DN_AGGREGATE  and then  NAME_TYPE.TY = DN_ARRAY				--| tasking E5 : objet d'un type non contraint
	    and then  ( DEFN.TY in CLASS_PARAM_NAME  or else  DEFN.TY in CLASS_VC_NAME )
	    and then  A_OTHERS( SRC_EXP )
	  then
	    PREPARER_BORNES;
	  end if;

	  if  SRC_EXP.TY = DN_AGGREGATE  and then  REFERENCE_OBJET( SRC_EXP, DEFN )  then		--| lot 88 (LRM 5.2) : l'agregat lit la
	    declare											--| destination -- construit dans un
	      TMP	:constant STRING	:= "__TAT" & NEW_LABEL;						--| temporaire de la co-pile, puis copie
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );					--| (c52102a/b/c/d)

	      procedure  LONGUEUR  is								-- octets de la destination
	      begin
	        if  DEFN.TY in CLASS_PARAM_NAME  then
		PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) )
			  & ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
		PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
		PUT_LINE( tab & "LD" & tab & ", 0" );
	        else
		PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
		CODI.REGIONS_PATH( DEFN );
		PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u, 0" );
	        end if;
	        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	        PUT_LINE( tab & "DIV" );
	      end  LONGUEUR;

	    begin
	      PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );
	      LONGUEUR;
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	      AGREGAT_DE_L_OBJET;
	      if  DEFN.TY in CLASS_PARAM_NAME  then
	        CODI.LOAD_MEM( DEFN );
	        PUT_LINE( tab & "LA" );
	      else
	        CODE_OBJECT( DEFN );
	      end if;
	      LONGUEUR;
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	      PUT_LINE( tab & "BLKMOV" );
	    end;

	  elsif  SRC_EXP.TY = DN_AGGREGATE  then
	    if  DEFN.TY in CLASS_PARAM_NAME  then							--| formel tableau : @donnees lues dans le
	      CODI.LOAD_MEM( DEFN );									--| doublet, comme la voie BLKMOV ci-dessous
	      PUT_LINE( tab & "LA" );									--| (CODE_OBJECT emettait LVA niv, ARR :
	    else											--| symbole introuvable, c64109)
	      CODE_OBJECT( DEFN );									-- @DST (data) — chemin valide, inchange
	    end if;
	    AGREGAT_DE_L_OBJET;

	  elsif  ( ( SRC_EXP.TY = DN_INDEXED  or else  SRC_EXP.TY = DN_SELECTED )		--| composant tableau inline dont l'info
		    and then  not CODI.EST_SELECTION_DYNAMIQUE( SRC_EXP )			--| n'est pas disponible (lot 58 : sinon
		    and then  not ( ( SRC_EXP.TY = DN_INDEXED					--| copie controlee ci-dessous), agregat
				  or else  D( SM_DEFN, D( AS_DESIGNATOR, SRC_EXP ) ).TY = DN_COMPONENT_ID )
				and then  EXPRESSIONS.INFO_COMPOSANT_DISPONIBLE( SRC_EXP ) ) )
	    or else  ( SRC_EXP.TY = DN_QUALIFIED							--| qualifie (bornes d'un agregat vide
		       and then  D( AS_EXP, SRC_EXP ).TY = DN_AGGREGATE )			--| multidimensionnel non fiables, c52103s) :
	  then										--| copie non controlee, comme avant le lot 30
			-- Convention BLKMOV : pile = @DST, LEN, @SRC.
	    if  SRC_EXP.TY = DN_QUALIFIED  then
	      EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( SRC_EXP );					--| lot 89 (LRM 4.7, c47007a)
	    end if;
	    CODI.LOAD_MEM( DEFN );									-- @doublet destination (variable ou parametre)
	    PUT_LINE( tab & "LA" );									-- @DST = data_ptr (offset 0 du doublet)

        -- LEN (octets) lu dynamiquement dans le descripteur de la DESTINATION :
        -- SIZ (bits, dword a l'offset 0 du bloc info) / STORAGE_UNIT.
        -- Robuste pour les sous-types anonymes (STRING(1..6)) et les parametres,
        -- la ou un `_TYPE.size` statique remonterait au type de base non contraint
        -- via XD_SOURCE_NAME (meme famille que le piege n° 46).
        -- ; CHK: egalite des longueurs source/destination (pilier exceptions)
	    if  DEFN.TY in CLASS_PARAM_NAME  then							-- idiome CODE_LENGTH, chemin parametre
	      PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) )
			& ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );				-- @info
	      PUT_LINE( tab & "LD" & tab & ", 0" );							-- SIZ (bits)

	    else											-- idiome CODE_LENGTH, chemin variable
	      PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
	      CODI.REGIONS_PATH( DEFN );								-- chemin absolu (lot 67 : aussi au meme niveau,
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u, 0" );					-- objet d'un paquetage ou d'une instance : cc3234a)

	    end if;

	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );									-- LEN en octets

	    if  SRC_EXP.TY = DN_STRING_LITERAL  then
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), NAME_TYPE );	--| lot 88
	      PUT_LINE( tab & "LCA" & tab & IDL.ANONYMOUS_NAME_AT( SRC_EXP ) & ".data_ptr" );			-- @SRC (idiome concat, l. 2550)
	      PUT_LINE( tab & "LA" );									-- @SRC = data_ptr  <<< LIGNE AJOUTEE

	    elsif  SRC_EXP.TY = DN_SLICE  then
	      EXPRESSIONS.CODE_SLICE( SRC_EXP, IS_DESTINATION => TRUE );					-- @src, len_src
	      PUT_LINE( tab & "DROP" );								-- longueur = celle de la destination

	    else
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	    end if;

	    PUT_LINE( tab & "BLKMOV" );

	  else										--| lot 30 (LRM 5.2.1) : conversion implicite
	    declare									--| au sous-type de la variable -- longueurs
	      N	:constant STRING	:= NEW_LABEL;					--| controlees, bornes de la variable
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", " & CODI.T_ADR );
	      PUT_LINE( "VAR " & DIC & ", " & CODI.T_ADR );
	      CODI.LOAD_MEM( DEFN );							-- @doublet destination (variable ou parametre)
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA" );							-- @donnees
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	      PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );		-- @info
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, NAME_TYPE, DD, DIC );
	    end;
	  end if;


	elsif  NAME_TYPE.TY = DN_ENUMERATION  then							-- OBJET ASSIGNE ENUMERATION (DONT BOOLEAN, CHARACTER)
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_INTEGER  or  NAME_TYPE.TY = DN_FIXED  or  NAME_TYPE.TY = DN_FLOAT  then		-- OBJET ASSIGNE SCALAIRE


	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_RECORD  or else NAME_TYPE.TY = DN_CONSTRAINED_RECORD  then
	  declare
	    REC_TYPE : TREE := NAME_TYPE;
	  begin
	    if  REC_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      REC_TYPE := D( SM_BASE_TYPE, REC_TYPE );
	    end if;

	    if  DEFN.TY = DN_COMPONENT_ID  then
	      CODI.TROU( "DESTINATION_USED_OBJECT_ID affectation : destination composant record", DEFN );		--| vague 5 : rien charge, le La ,0 d'apres
												--| dereferencait n'importe quoi
	    else
	      CODI.LOAD_MEM( DEFN );									-- @variable (adresse du doublet @data @use__info)
	    end if;
	    PUT_LINE( tab & "LA" );									-- @DST (adresse des data)

	    if  ( DEFN.TY = DN_OUT_ID  or else  DEFN.TY = DN_IN_OUT_ID )				--| lot 51 (LRM 5.2, 6.2) : formel d'un
	      and then  CODI.CHECKS_ENABLED									--| record a defauts -- controle si le
	      and then  NAME_TYPE.TY = DN_RECORD							--| patron de l'actuel est contraint
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( REC_TYPE )
	    then
	      declare
		PAT	:constant STRING	:= "__PAT" & NEW_LABEL;
	      begin
		PUT_LINE( "VAR " & PAT & ", " & CODI.T_ADR );
		PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", -"
			& PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );				-- @doublet de l'actuel
		PUT_LINE( tab & "LA  ,  " & CODI.OFS_INFO );					-- @patron
		PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & PAT );
		COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE, PAT );
	      end;

	    elsif  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD			--| lot 34 (LRM 5.2) ; lot 91 : objet
				or else  CODI.FULL_TYPE_VIEW( SOUS_TYPE_CONTROLE ).TY		--| renomme contraint (formel in out
					 = DN_CONSTRAINED_RECORD )					--| generique, c37208b)
	    then
	      COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE );

	    elsif  SRC_EXP.TY = DN_AGGREGATE
	      and then  not CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )
	      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( CODI.FULL_TYPE_VIEW( REC_TYPE ) )
	      and then  REFERENCE_OBJET( SRC_EXP, DEFN )
	    then
	      declare									--| lot 50 (LRM 5.2) : l'agregat lit
		TMP	:constant STRING	:= "__RAT" & NEW_LABEL;				--| la destination -- construit dans
		LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| un temporaire, puis copie
	      begin
		PUT( "VAR " & TMP & "__dat, " );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CODI.FULL_TYPE_VIEW( REC_TYPE ) ) );
		PUT_LINE( CODI.TYPE_INFO_STR( CODI.FULL_TYPE_VIEW( REC_TYPE ) ) & ".size" );
		PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
		EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );
		PUT( tab & "LI" & tab );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CODI.FULL_TYPE_VIEW( REC_TYPE ) ) );
		PUT_LINE( CODI.TYPE_INFO_STR( CODI.FULL_TYPE_VIEW( REC_TYPE ) ) & ".size" );
		PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
		PUT_LINE( tab & "BLKMOV" );							-- @DST LEN @SRC
	      end;

	    elsif  SRC_EXP.TY = DN_AGGREGATE  and then  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then		--| lot Booch A12b : objet entier, article
	      AGREGAT_A_L_ADRESSE( CODI.FULL_TYPE_VIEW( REC_TYPE ) );					--| dynamique -- temporaire si l'agregat le lit

	    elsif  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

	    elsif  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then						--| option B : LEN = __TAILLE de la source
	      EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, REC_TYPE );

	    else
	      PUT( tab & "LI" & tab );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, NAME_TYPE ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, NAME_TYPE ) ) ) & ".size" );		-- LEN (taille en octets, calculee par FASM)

	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	      PUT_LINE( tab & "BLKMOV" );								-- COPY_BLOCK  @DST LEN @SRC
	    end if;
	  end;

	else											-- AUTRE TYPE SCALAIRE (type formel generique, etc.)
	  EXPRESSIONS.CODE_EXP( SRC_EXP );

	  CODI.STORE( DEFN );
	end if;

        end	DESTINATION_USED_OBJECT_ID;
		--------------------------

      elsif  DST_NAME.TY = DN_SLICE  then								-- AFFECTATION A UNE TRANCHE
        if  SRC_EXP.TY = DN_AGGREGATE  and then  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )		--| tasking E5 (LRM 5.2, c85006c) : l'agregat lit
        then										--| l'objet de la tranche : construit dans un
											--| temporaire de la co-pile, puis copie ; lot
											--| Booch A14 : aussi la tranche d'un composant
	declare
	  N	:constant STRING	:= NEW_LABEL;
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  TMP	:constant STRING	:= "__TAS" & N;
	  DST	:constant STRING	:= "__TAD" & N;
	  LEN	:constant STRING	:= "__TAL" & N;
	begin
	  PUT_LINE( "VAR " & TMP & ", " & CODI.T_ADR );
	  PUT_LINE( "VAR " & DST & ", " & CODI.T_ADR );
	  PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
	  EXPRESSIONS.CODE_SLICE( DST_NAME );							-- @donnees, octets
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "CO_VAR" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	  EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), D( AS_DISCRETE_RANGE, DST_NAME ) );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	  PUT_LINE( tab & "BLKMOV" );
	end;

        elsif  SRC_EXP.TY = DN_AGGREGATE  then
	EXPRESSIONS.CODE_SLICE( DST_NAME );
	PUT_LINE( tab & "DROP" );
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), D( AS_DISCRETE_RANGE, DST_NAME ) );

        else										--| lot 59 (LRM 5.2.1) : la tranche
	declare									--| destination en doublet (mode source
	  N	:constant STRING	:= NEW_LABEL;					--| de CODE_SLICE : bornes de la
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| tranche), copie a longueurs
	  DD	:constant STRING	:= "__AFV" & N;					--| controlees (c52104c, sous-test 8 :
	  DIC	:constant STRING	:= "__AFW" & N;					--| avant, longueur de la destination
	begin									--| sans controle)
	  PUT_LINE( "VAR " & DD & ", " & CODI.T_ADR );
	  PUT_LINE( "VAR " & DIC & ", " & CODI.T_ADR );
	  EXPRESSIONS.CODE_SLICE( DST_NAME, IS_DESTINATION => FALSE );			-- @doublet de la tranche
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA" & tab & "-1, 0" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	  PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), DD, DIC,
			RECOUVREMENT => LIT_LA_DESTINATION( SRC_EXP, DST_NAME ) );			--| lot 88 : tranches d'un meme objet ; lot
											--| Booch A14 : aussi R.A (L .. H) := R.A (..)
	end;
        end if;

      end if;
    end;
  end	CODE_ASSIGN;
	-----------


			---------
  procedure		CODE_EXIT			( ADA_EXIT :TREE )
  is			---------
  begin
    declare
      LVB_LBL		:constant STRING	:= NEW_LABEL;
      EXP			: TREE		:= D ( AS_EXP, ADA_EXIT );
      LOOP_STM		: TREE		:= D ( SM_STM, ADA_EXIT );
      EXITED_LOOP_LEVEL	: LEVEL_NUM	:= LEVEL_NUM( DI( CD_LEVEL, LOOP_STM ) );
      AFTER_LOOP_LABEL	: LABEL_TYPE	:= LABEL_TYPE( DI( CD_AFTER_LOOP, LOOP_STM ) );
    begin
      if  EXP = TREE_VOID  then
        for  L in reverse EXITED_LOOP_LEVEL + 1 .. CODI.CUR_LEVEL  loop					-- UNLINK par NIVEAU (bug compte-comme-niveau
	if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;						-- corrige) + pop des blocs proteges traverses
	if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;					--| tasking E2
	PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( L ) );						-- n 163 : les blocs quittes rendent leur co-pile
        end loop;
        PUT_LINE( tab & "BRA" & tab & LABEL_STR( AFTER_LOOP_LABEL ) );

      else
        EXPRESSIONS.CODE_EXP( EXP );
        if EXITED_LOOP_LEVEL /= CODI.CUR_LEVEL then
	declare
	  SKIP_LBL	:constant STRING	:= NEW_LABEL;
	begin
	  PUT_LINE( tab & "BF" & tab & SKIP_LBL );

	  for  L in reverse EXITED_LOOP_LEVEL + 1 .. CODI.CUR_LEVEL  loop
	    if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;
	    if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;				--| tasking E2
	    PUT_LINE( tab & "UNLINKR" & LEVEL_NUM'IMAGE( L ) );
	  end loop;

	  PUT_LINE( tab & "BRA" & tab & LABEL_STR( AFTER_LOOP_LABEL ) );
	  PUT_LINE( SKIP_LBL & ':' );
	end;
        else
	PUT_LINE( tab & "BT" & tab & LABEL_STR( AFTER_LOOP_LABEL ) );

        end if;
      end if;
    end;

  end	CODE_EXIT;
	---------


	------------
end	INSTRUCTIONS;
	------------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
