------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with LEX, GRMR_OPS, GRMR_TBL;
use  LEX, GRMR_OPS, GRMR_TBL;
separate( IDL )

				---------
		procedure		PAR_PHASE		( PATH_TEXTE, NOM_TEXTE, LIB_PATH :STRING )
				---------
is

  USER_ROOT		: TREE;									--| POINTEUR VERS LA RACINE SECONDAIRE DE L ARBRE SYNTAXIQUE
  IFILE			: FILE_TYPE;								--| FICHIER TEXTE SOURCE ADA
  LINE_COUNT		: NATURAL		:= 0;							--| NOMBRE DE LIGNES VUES

  SOURCE_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| TETE DE LA LISTE DES ENREGISTREMENTS LIGNES DE SOURCE
  SOURCE_LINE		: TREE;									--| POINTEUR A LA LIGNE DE SOURCE COURANTE
  SOURCEPOS		: TREE;									--| POINTEUR VERS UN NOEUD POSITION SOURCE
  TOKENSYM		: LEX_TYPE;								--| BYTE WITH TER/NONTER REP

  DEBUG_PARSE		: BOOLEAN		:= FALSE;							--| PRINT PARSE TREE WHILE PARSING
  DEBUG_SEM		: BOOLEAN		:= FALSE;							--| PRINT SEMANTICS WHILE PARSING


		--| PILE POUR ACTIONS SEMANTIQUES CONSTRUCTIVES DE L ANALYSE SYNTAXIQUE


  type SEMSTAK_ELMT_KIND	is ( NODE_ELMT, TOKEN_ELMT, LIST_ELMT );

  type SEMSTAK_UNIT( KIND :SEMSTAK_ELMT_KIND := NODE_ELMT )
			is record
			  SPOS		: TREE;							--| POSITION SOURCE DE L ELEMENT
			  case KIND is
			  when NODE_ELMT
			     | TOKEN_ELMT =>
			    ELMT		: TREE;							--| ELEMENT DE PILE
			  when LIST_ELMT =>
			    SEQ		: SEQ_TYPE;
			  end case;
			end record;

  SEMSTAK			: array( 1 .. 100 ) of SEMSTAK_UNIT;						--| PILE SYNTAXIQUE
  SSITOP			: INTEGER;								--| INDICE HAUT DE PILE


		--| VARIABLES TEMPORAIRES DE TRAVAIL

  AUXA			: SEMSTAK_UNIT;
  TT			: SEMSTAK_UNIT;
  NODE_CREATED		: BOOLEAN;								--| NOEUD CREE PAR REDUCTION


				--------
  procedure			SET_DFLT		( NODE :TREE )	is separate;			--| POUR INITIALISATIONS
				--------


				-----------------
  procedure			READ_PARSE_TABLES
				-----------------
  is
  begin
    declare
      package GTIO		renames GRMR_TBL.GRMR_TBL_IO;
      BIN_FILE		: GTIO.FILE_TYPE;
      use GTIO;
    begin
      begin
        OPEN( BIN_FILE, IN_FILE, "parse.bin" );								--| OUVRIR LA FICHIER DE LA TABLE DE GRAMMAIRE
      exception
        when GTIO.NAME_ERROR =>	PUT_LINE( "parse.bin FILE MISSING" );
				raise PROGRAM_ERROR;
      end;
      READ ( BIN_FILE, GRMR_TBL.GRMR );									--| AMENER LA TABLE
      CLOSE( BIN_FILE );										--| FERMER LE FICHIER TABLE
    end;

  end	READ_PARSE_TABLES;
	-----------------


				---------
  procedure			GET_TOKEN								--| SEULE PROCEDURE APPELANT LEX_SCAN
				---------
  is
				---------------
    procedure			GET_SOURCE_LINE
				---------------
    is
    begin
      LINE_COUNT := LINE_COUNT + 1;									--| ON VA PRENDRE UNE LIGNE DE PLUS
      GET_LINE( IFILE, SLINE.BDY, SLINE.LEN );
      CATALOGUE.HACHER_LIGNE( SLINE.BDY( 1 .. SLINE.LEN ) );					--| LOT 109 : EMPREINTE DU TEXTE SOURCE
      if  LEX.LEX_DEBUG  then PUT( "Source Line={" ); PUT( SLINE.BDY( 1 .. SLINE.LEN ) ); PUT( '}' ); NEW_LINE; end if;
      LAST := SLINE.LEN;
      LEX.COL := 0;											--| POUR LE LEXEUR RETOUR COLONNE 0

    end	GET_SOURCE_LINE;
	---------------

  begin
    if  LTYPE /= LT_END_MARK  then									--| ON EST PAS EN FIN DE TAMPON LIGNE
      LEX_SCAN;											--| RETIRE UNE ULEX
    end if;
					--------------------
					CHERCHE_LIGNE_PLEINE:
    while  LTYPE = LT_END_MARK  loop									--| TANT QU ON A UNE LIGNE VIDE

      if  END_OF_FILE( IFILE )  then									--| SI ON EST EN FIN DE FICHIER SOURCE
        SLINE.BDY( 1 .. 5 ) := "*END*";									--| METTRE *END* COMME CONTENU DE TAMPON
        F_COL := 1;											--| AVEC DEBUT ET FIN DE COLONNE AD HOC
        E_COL := 5;
        exit;											--| SORTIE DE LA BOUCLE
      end if;

      GET_SOURCE_LINE;

      LEX_SCAN;											--| IDENTIFIER LE LEXEME OU UNE FIN DE LIGNE
      if  DEBUG_PARSE  then PUT_LINE( "@GT1 LTYPE=" & LEX_TYPE'IMAGE( LTYPE ) ); end if;

      if  LTYPE /= LT_END_MARK  then
        SOURCE_LINE := MAKE( DN_SOURCELINE );								--| FABRIQUER UN NOEUD LIGNE SOURCE
        if  DEBUG_PARSE  then
	PUT_LINE( "@GT2 LINE_COUNT=" & INTEGER'IMAGE( LINE_COUNT ) );
	NEW_LINE; PUT( "@GT2 noeud frais = " ); PRINT_NODE( SOURCE_LINE );
        end if;
        DI  ( XD_NUMBER, SOURCE_LINE, LINE_COUNT );							--| METTRE LE NUMERO DE LIGNE DANS L ATTRIBUT XD_NUMBER DE CE NOEUD
        if  DEBUG_PARSE  then NEW_LINE; PUT( "@GT2a apres DI = " ); PRINT_NODE( SOURCE_LINE ); end if;
        LIST( SOURCE_LINE, (TREE_NIL,TREE_NIL) );								--| POST FIXER LE NOEUD PAR UNE SEQUENCE VIDE
        if  DEBUG_PARSE  then NEW_LINE; PUT( "@GT2b apres LIST = " ); PRINT_NODE( SOURCE_LINE ); end if;
        SOURCE_LIST := APPEND( SOURCE_LIST, SOURCE_LINE );							--| AJOUTER LE NOEUD LIGNE SOURCE A LA LISTE DES LIGNES SOURCES
        if  DEBUG_PARSE  then PUT_LINE( "@GT3" ); end if;

        if  LAST = MAX_STRING  and then  not END_OF_LINE( IFILE )  then					--| ON EST SORTI SUR BUTEE EN FIN DE TAMPON
	ERROR( MAKE_SOURCE_POSITION( SOURCE_LINE, SRCCOL_IDX( MAX_STRING ) ),
		"LIGNE TROP LONGUE" );
        end if;
      end if;

    end loop	CHERCHE_LIGNE_PLEINE;
		--------------------

    if  LTYPE /= LT_END_MARK  then									--| ON EST SORTI AVEC UNE UNITE LEXICALE NON FIN
      if  DEBUG_PARSE  then PUT_LINE( "@GT3b F_COL=" & INTEGER'IMAGE( F_COL ) ); end if;
      SOURCEPOS := MAKE_SOURCE_POSITION( SOURCE_LINE, SRCCOL_IDX( F_COL ) );					--| FABRIQUER UN NOEUD POSITION SOURCE EN COLONNE DEBUT ET AVEC REFERENCE AU NOEUD LIGNE SOURCE
      if  DEBUG_PARSE  then PUT_LINE( "@GT4" ); end if;
      if  LEX.NOMBRE_FAUTIF  then									--| LOT 107 : ERREUR LEXICALE SIGNALEE
        LEX.NOMBRE_FAUTIF := FALSE;									--| ICI, HORS DE LA REPRISE SYNTAXIQUE
        ERROR( SOURCEPOS, "LITTERAL NUMERIQUE MAL FORME - " & SLINE.BDY( F_COL .. E_COL ) );
      end if;
    end if;
    if  LTYPE = LT_TASK  or else  LTYPE = LT_DELAY  or else  LTYPE = LT_SELECT				--| TASKING E1 : CE SOURCE A BESOIN DU NOYAU
        or else  LTYPE = LT_ACCEPT  or else  LTYPE = LT_ABORT
    then
      TASKING_VU := TRUE;
    end if;
    TOKENSYM := LTYPE;										--| TYPE DU LEXEME

  end	GET_TOKEN;
	---------


				--------------
  procedure			MAKE_AUXA_NODE		( ACTION :INTEGER )
				--------------
  is
  begin

    if  DEBUG_SEM  then
      PUT( ' ' & NODE_NAME'IMAGE( NODE_NAME'VAL( ACTION mod 1000 ) ) );
    end if;

    AUXA := ( NODE_ELMT, SOURCEPOS, MAKE( NODE_NAME'VAL( ACTION mod 1000 ) ) );					--| FABRIQUER UN POINTEUR NOEUD TYPE CODE SOUS 1000
    D( LX_SRCPOS, AUXA.ELMT, SOURCEPOS );								--| ET AUSSI DANS L ATTRIBUT LX_SRCPOS DU NOEUD FABRIQUE
    SET_DFLT( AUXA.ELMT );										--| INITIALISER PAR DEFAUT

  end	MAKE_AUXA_NODE;
	--------------


				-----------
  procedure			TABLE_ERROR		( MSG :STRING )
				-----------
  is
  begin
    NEW_LINE;
    PUT_LINE( SLINE.BDY( 1 .. SLINE.LEN ) );
    ERROR( SOURCEPOS, MSG );
    raise PROGRAM_ERROR;

  end	TABLE_ERROR;
	-----------


				--------
  procedure			POP_ITEM			( AA :out SEMSTAK_UNIT )			--| RETIRE UN ELEMENT DE PILE SS EN VERIFIANT L EPUISEMENT
				--------
  is
  begin
    if  SSITOP <= 0  then
      TABLE_ERROR("SEM STACK UNDERFLOW.");
    end if;
    AA := SEMSTAK( SSITOP );
    SSITOP := SSITOP - 1;

  end	POP_ITEM;
	--------


				--------
  procedure			POP_NODE			( AA :out SEMSTAK_UNIT )			--| RETIRE UN ELEMENT DE PILE EN VERIFIANT QUE C EST UN NOEUD
				--------
  is
    XX		: SEMSTAK_UNIT;
  begin
    POP_ITEM( XX );
    if  XX.KIND /= NODE_ELMT  then
      TABLE_ERROR( "POP_NODE : NOEUD ATTENDU SUR SEMSTAK." );
    end if;
    AA := XX;

  end	POP_NODE;
	--------

				---------------------
  procedure			POP_AUXA_SON_ARG_NODE	( SON :INTEGER )
				---------------------
  is
    NN		: SEMSTAK_UNIT;
  begin
    POP_NODE( NN );
    DABS( LINE_IDX( SON ), AUXA.ELMT, NN.ELMT );								--| LES ATTRIBUTS as_ DOIVENT ETRE AVANT TOUT AUTRE TYPE D ATTRIBUT

    if  DEBUG_SEM  then
      NEW_LINE; PUT( "popped AUXA SON " & INTEGER'IMAGE(SON+1) & " = " ); PRINT_NODE( NN.ELMT );
    end if;

    AUXA.SPOS := NN.SPOS;
    D( LX_SRCPOS, AUXA.ELMT, NN.SPOS );

  end	POP_AUXA_SON_ARG_NODE;
	---------------------


				--------------------------
  procedure			SET_AUXA_SON1_NEW_NAME_SEQ
				--------------------------
  is
    ID_S		: TREE	:= MAKE( DN_SOURCE_NAME_S );
  begin
    SET_DFLT( ID_S );
    LIST( ID_S, (TREE_NIL,TREE_NIL) );
    D( LX_SRCPOS, ID_S, TREE_VOID );
    DABS( 1, AUXA.ELMT, ID_S );

  end	SET_AUXA_SON1_NEW_NAME_SEQ;
	--------------------------


				------------------
  procedure			SET_AUXA_SON1_VOID
				------------------
  is
  begin
    DABS( 1, AUXA.ELMT, TREE_VOID );

  end	SET_AUXA_SON1_VOID;
	------------------


				---------
  procedure			POP_TOKEN			( AA :out SEMSTAK_UNIT )			--| DEPILE DE SS EN VERIFIANT QUE C'EST UN JETON
				---------
  is
    XX	: SEMSTAK_UNIT;
  begin
    POP_ITEM( XX );
    if  XX.KIND /= TOKEN_ELMT  then
      TABLE_ERROR( "POP_TOKEN : JETON ATTENDU SUR SEMSTAK." );
    end if;
    AA := XX;

  end	POP_TOKEN;
	---------


				--------
  procedure			POP_LIST			( AA :out SEMSTAK_UNIT )			--| DEPILE DE SS EN VERIFIANT QUE C EST UNE LISTE
				--------
  is
    XX	: SEMSTAK_UNIT;
  begin
    POP_ITEM( XX );
    if  XX.KIND = NODE_ELMT  or else  XX.KIND = TOKEN_ELMT  then
      TABLE_ERROR( "POP_LIST : LISTE ATTENDUE SUR SEMSTAK." );
    end if;
    AA := XX;

  end	POP_LIST;
	--------


				-------------
  procedure			MAKE_FCN_NODE		( ACTION :INTEGER; AP :in out INTEGER; SEQ :SEQ_TYPE )
				-------------
  is
    USED_STRING	: TREE	:= MAKE( DN_USED_OP );
    PARAM_S	: TREE	:= MAKE( DN_GENERAL_ASSOC_S );
  begin
    SET_DFLT( USED_STRING );
    SET_DFLT( PARAM_S );
    LIST( PARAM_S, SEQ );
    D( LX_SRCPOS, PARAM_S, D( LX_SRCPOS, HEAD( SEQ ) ) );
    D( LX_SRCPOS, USED_STRING, D( LX_SRCPOS, PARAM_S ) );
    AP := AP + 1;
    D( LX_SYMREP, USED_STRING,
         ( P,	TY=> DN_SYMBOL_REP,
		PG=> PAGE_IDX( ACTION mod 1000 ),
		LN=> LINE_IDX( GRMR_TBL.GRMR.AC_TBL( AP ) )
	)
     );
    MAKE_AUXA_NODE( NODE_NAME'POS( DN_FUNCTION_CALL ) );
    SET_DFLT( AUXA.ELMT );
    D ( AS_NAME, AUXA.ELMT, USED_STRING );
    DB( LX_PREFIX, AUXA.ELMT, FALSE );
    D ( AS_GENERAL_ASSOC_S, AUXA.ELMT, PARAM_S );

  end	MAKE_FCN_NODE;
	-------------


				--------------
  procedure			PUSH_AUXA_NODE								--| EMPILE AUXA SUR LA PILE SS
				--------------
  is
  begin
    SSITOP	  := SSITOP + 1;
    SEMSTAK( SSITOP ) := AUXA;
    NODE_CREATED	  := TRUE;

    if  DEBUG_SEM  then
      NEW_LINE; PUT( "pushed AUXA = " & SEMSTAK_ELMT_KIND'IMAGE( AUXA.KIND ) & ' ' );
      case AUXA.KIND is
      when NODE_ELMT | TOKEN_ELMT => PRINT_NODE( AUXA.ELMT );
      when LIST_ELMT => PRINT_NODE( AUXA.SEQ.FIRST );
      end case;
    end if;

  end	PUSH_AUXA_NODE;
	--------------


				---------------
procedure				DISPLAY_SEMSTAK
				---------------
is
begin
--      if  DEBUG_SEM  then
        for  I in 0 .. 6  loop
	exit when  SSITOP-I < 1;
	declare
	  SEK	: SEMSTAK_ELMT_KIND := SEMSTAK( SSITOP-I ).KIND;
	begin
	  PUT_LINE( " ssitop -" & INTEGER'IMAGE( I ) & ' ' & SEMSTAK_ELMT_KIND'IMAGE( SEK ) );
	  if  SEK /= LIST_ELMT  then PRINT_NODE( SEMSTAK( SSITOP-I ).ELMT ); end if;
	end;
        end loop;
--      end if;

 end	DISPLAY_SEMSTAK;
	---------------


				----------
  procedure			BUILD_TREE	( ACTION :INTEGER; AP: in out INTEGER )
				----------
  is
    ACTION_OP		: GRMR_OP		:= GRMR_OP'VAL( ACTION / 1000 );				--| UNE DES 28 ACTIONS SEMANTIQUES (MISE AUX MILLIERS DE ACTION)
    ID_NODE		: TREE;									--| XXX_ID CONSTRUCTED HERE
    LEFT_NODE		: TREE;									--| TEMP. FOR LEFTMOST NODE ($DEF)
    LEFT_KIND		: NODE_NAME;								--| TEMP FOR KIND OF ABOVE NODE
    T_SEQ			: SEQ_TYPE;

			--------------------
    procedure		CHECK_NAME_COHERENCE		( SYM_REP_ORIGINE :TREE )
			--------------------
    is
      FIRST_STR	:constant STRING	:= PRINT_NAME( SYM_REP_ORIGINE );
      SECND_STR	:constant STRING	:= PRINT_NAME( AUXA.ELMT );
    begin
      if  SECND_STR /= FIRST_STR  then
        ERROR( AUXA.SPOS, "identifier " & FIRST_STR & " expected" );
      end if;

    end	CHECK_NAME_COHERENCE;
	--------------------


  begin

    if  DEBUG_SEM  then
      PUT_LINE( "action construction : " & GRMR_OP_IMAGE( ACTION_OP ) );
    end if;

    case ACTION_OP is
    when G_ERROR =>
      raise PROGRAM_ERROR;

    when N_0 =>
      MAKE_AUXA_NODE( ACTION ); PUSH_AUXA_NODE;								--| FABRIQUE UN NOEUD POINTE DANS AUXA ET EMPILE AUXA

    when N_DEF =>
      POP_NODE( AUXA );
      POP_ITEM( TT );
      if  ( TT.KIND = NODE_ELMT  and then  AUXA.ELMT.TY in CLASS_BLOCK_LOOP )
	or else  TT.KIND = TOKEN_ELMT
      then null;
      else
        TABLE_ERROR( "TOKEN OR VOID EXPECTED ON STACK FOR $DEF" );
      end if;

      if  DEBUG_SEM  then
        PUT( ' ' & NODE_NAME'IMAGE( NODE_NAME'VAL( ACTION mod 1000 ) ) );
      end if;

      ID_NODE := MAKE( NODE_NAME'VAL( ACTION mod 1000 ) );
      D( LX_SYMREP, ID_NODE, TT.ELMT );
      D( LX_SRCPOS, ID_NODE, TT.SPOS );
      SET_DFLT( ID_NODE );

      LEFT_NODE := DABS( 1, AUXA.ELMT );
      LEFT_KIND := LEFT_NODE.TY;
      if  LEFT_KIND = DN_VOID  then
        DABS( 1, AUXA.ELMT, ID_NODE );
      elsif  LEFT_KIND = DN_SOURCE_NAME_S  then
        LIST( LEFT_NODE, INSERT( LIST( LEFT_NODE ), ID_NODE ) );
        D( LX_SRCPOS, LEFT_NODE, TT.SPOS );
      else
        TABLE_ERROR( "INVALID NODE ON STACK FOR $DEF." );
      end if;
      PUSH_AUXA_NODE;

    when N_1 =>											--| FABRIQUE UN NOEUD DANS AUXA DEPILE SON FILS 1 EMPILE AUXA
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 1 );
      PUSH_AUXA_NODE;

    when N_2 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 2 );  POP_AUXA_SON_ARG_NODE( 1 );
      PUSH_AUXA_NODE;

    when N_N2 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 2 );  SET_AUXA_SON1_NEW_NAME_SEQ;
      PUSH_AUXA_NODE;

    when N_V2 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 2 );  SET_AUXA_SON1_VOID;
      PUSH_AUXA_NODE;

    when N_3 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 3 );  POP_AUXA_SON_ARG_NODE( 2 );  POP_AUXA_SON_ARG_NODE( 1 );
      PUSH_AUXA_NODE;

    when N_N3 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 3 );  POP_AUXA_SON_ARG_NODE( 2 );  SET_AUXA_SON1_NEW_NAME_SEQ;
      PUSH_AUXA_NODE;

    when N_V3 =>
      MAKE_AUXA_NODE( ACTION );
      POP_AUXA_SON_ARG_NODE( 3 );  POP_AUXA_SON_ARG_NODE( 2 );  SET_AUXA_SON1_VOID;
      PUSH_AUXA_NODE;

    when N_L =>
      POP_LIST( TT );  MAKE_AUXA_NODE( ACTION );  LIST( AUXA.ELMT, TT.SEQ );  PUSH_AUXA_NODE;

      if  DEBUG_SEM  then
        PUT( "TT = " ); PRINT_NODE( TT.SEQ.FIRST );
      end if;

    when G_INFIX =>											--| POP DEUX ELEMENTS EN LISTE ARGS PUIS PUSH UN NOEUD FONCTION
      POP_NODE( TT );  T_SEQ := INSERT( (TREE_NIL,TREE_NIL) , TT.ELMT );
      POP_NODE( TT );  T_SEQ := INSERT( T_SEQ, TT.ELMT);
      MAKE_FCN_NODE( ACTION, AP, T_SEQ );
      PUSH_AUXA_NODE;

    when G_UNARY =>
      POP_NODE( TT );  T_SEQ := INSERT( (TREE_NIL,TREE_NIL), TT.ELMT );
      MAKE_FCN_NODE( ACTION, AP, T_SEQ );
      PUSH_AUXA_NODE;

    when G_LX_SYMREP =>
      POP_NODE( AUXA );  POP_TOKEN( TT );
      D( LX_SYMREP, AUXA.ELMT, TT.ELMT );
      D( LX_SRCPOS, AUXA.ELMT, TT.SPOS );
      PUSH_AUXA_NODE;

    when G_LX_NUMREP =>										--| PLACE LE NUMREP TT DANS LA TETE DE PILE
      POP_NODE( AUXA );  POP_TOKEN( TT );

      if  TT.ELMT.TY /= DN_TXTREP  then
        TABLE_ERROR( "TXTREP EXPECTED FOR LX_NUMREP." );
      end if;

      D( LX_NUMREP, AUXA.ELMT, TT.ELMT);
      D( LX_SRCPOS, AUXA.ELMT, TT.SPOS );

      PUSH_AUXA_NODE;

    when G_LX_DEFAULT =>
      POP_NODE( AUXA );  DB( LX_DEFAULT, AUXA.ELMT, TRUE );  PUSH_AUXA_NODE;

    when G_NOT_LX_DEFAULT =>
      POP_NODE( AUXA );  DB( LX_DEFAULT, AUXA.ELMT, FALSE );  PUSH_AUXA_NODE;

    when G_NIL =>											--| PUSH LISTE VIDE AUXA
      AUXA := (KIND=> LIST_ELMT, SPOS=> SOURCEPOS, SEQ=> (TREE_NIL,TREE_NIL) );  PUSH_AUXA_NODE;

    when G_INSERT =>										--| INSERE AU DEBUT DANS LA LISTE EN TETE DE PILE LE NOEUD TT
      POP_LIST( AUXA );  POP_NODE( TT );
      AUXA.SEQ := INSERT( AUXA.SEQ, TT.ELMT );  AUXA.SPOS := TT.SPOS;
      PUSH_AUXA_NODE;

    when G_APPEND =>										--| AJOUTE EN FIN LE NOEUD TT A UNE LISTE REMISE EN TETE DE PILE
      POP_NODE( TT );  POP_LIST( AUXA );
      AUXA.SEQ := APPEND( AUXA.SEQ, TT.ELMT );
      if  AUXA.SPOS = TREE_VOID  then
        AUXA.SPOS := TT.SPOS;
      end if;
      PUSH_AUXA_NODE;

    when G_CAT =>											--| CONCATENER DEUX LISTES TT A AUXA
      POP_LIST( TT );  POP_LIST( AUXA );
      if  AUXA.SEQ.FIRST = TREE_NIL  then
        AUXA := TT;
      elsif  TT.SEQ.FIRST = TREE_NIL  then
        null;
      else
        AUXA.SEQ := APPEND( AUXA.SEQ, TT.SEQ.FIRST );
      end if;
      PUSH_AUXA_NODE;

    when G_VOID =>
      AUXA := ( KIND=> NODE_ELMT, SPOS=> SOURCEPOS, ELMT=> MAKE( DN_VOID ) );
      PUSH_AUXA_NODE;

    when G_LIST =>
      if  SEMSTAK( SSITOP ).KIND /= NODE_ELMT  then						--| LOT 95 : PAS D'ELEMENT (SELECT SANS
        ERROR( SOURCEPOS, "SYNTAX ERROR : LIST ELEMENT MISSING" );				--| ALTERNATIVE, b97102i) : ERREUR, PAS DE PLANTAGE
        AUXA := ( KIND=> LIST_ELMT, SPOS=> SOURCEPOS, SEQ=> (TREE_NIL,TREE_NIL) );			--| L'ALTERNATIVE VIDE N'A RIEN EMPILE :
        PUSH_AUXA_NODE;									--| LISTE VIDE EN PLUS
      else
        POP_NODE( TT );
        AUXA := ( KIND=> LIST_ELMT, SPOS=> TT.SPOS, SEQ=> INSERT( (TREE_NIL,TREE_NIL) , TT.ELMT ) );
        PUSH_AUXA_NODE;
      end if;

    when G_EXCH_1 =>
      AUXA := SEMSTAK( SSITOP );  SEMSTAK( SSITOP ) := SEMSTAK( SSITOP - 1 );  SEMSTAK( SSITOP - 1 ) := AUXA;

    when G_EXCH_2 =>
      AUXA := SEMSTAK( SSITOP );  SEMSTAK( SSITOP ) := SEMSTAK( SSITOP - 2 );  SEMSTAK( SSITOP - 2 ) := AUXA;


    when G_CHECK_NAME =>										-- VERIFIER L IDENTITE DU NOM DE FIN DE BLOC AVEC CELUI DU BLOC

      if  DEBUG_SEM  then  DISPLAY_SEMSTAK;  end if;

--      if  SEMSTAK( SSITOP-2).KIND = NODE_ELMT  then
        declare
	SYM_REP_ORIGINE	: TREE		:= SEMSTAK( SSITOP-2 ).ELMT;
        begin
	declare
	  CHECK_ELMT_TY	: NODE_NAME	:= SEMSTAK( SSITOP-2 ).ELMT.TY;
	begin
	if  CHECK_ELMT_TY = DN_PACKAGE_ID  or  CHECK_ELMT_TY = DN_GENERIC_ID					--| FIN DE PACK OU DE GENERIQUE
	    or CHECK_ELMT_TY = DN_VARIABLE_ID  or CHECK_ELMT_TY = DN_TYPE_ID					--| OU SPEC TASK OU TASK TYPE
	then
	  SYM_REP_ORIGINE := D( LX_SYMREP, SEMSTAK( SSITOP-2 ).ELMT );
	elsif  CHECK_ELMT_TY = DN_VOID  or  CHECK_ELMT_TY = DN_WHILE
	       or  CHECK_ELMT_TY = DN_FOR  or CHECK_ELMT_TY = DN_REVERSE  then				--| FIN DE BLOC OU DE BOUCLE WHILE OU FOR/REVERSE
	  SYM_REP_ORIGINE := SEMSTAK( SSITOP-3 ).ELMT;
	end if;
	end;

	CHECK_NAME_COHERENCE( SYM_REP_ORIGINE );
        end;
--      end if;

      SSITOP := SSITOP - 1;


    when G_CHECK_SUBP_NAME =>										--| VERIFIER L IDENTITE DU NOM DE FIN DE PROC OU PACK AVEC SON CORRESPONDANT

      if  DEBUG_SEM  then  DISPLAY_SEMSTAK;  end if;

      declare
        INDICE_VERIF	: INTEGER := 5;
      begin
        if  SEMSTAK( SSITOP-2).KIND = NODE_ELMT  and then  SEMSTAK( SSITOP-2 ).ELMT.TY = DN_PACKAGE_ID  then
	INDICE_VERIF := 2;
        elsif  SEMSTAK( SSITOP-4).KIND = NODE_ELMT
	and then  ( SEMSTAK( SSITOP-4 ).ELMT.TY = DN_PACKAGE_ID  or  SEMSTAK( SSITOP-4 ).ELMT.TY = DN_TASK_BODY_ID )
        then
	INDICE_VERIF := 4;
        end if;

        CHECK_NAME_COHERENCE( D( LX_SYMREP, SEMSTAK( SSITOP-INDICE_VERIF ).ELMT ) );

      end;
      SSITOP := SSITOP - 1;

    when G_CHECK_ACCEPT_NAME =>

      if  DEBUG_SEM  then  DISPLAY_SEMSTAK;  end if;
      declare
        NOM	: TREE	:= SEMSTAK( SSITOP-3 ).ELMT;
      begin
        if  NOM.TY = DN_INDEXED  then								--| LOT 95 : ACCEPT E (I) ... END E ; (b95006a)
	NOM := D( AS_NAME, NOM );
        end if;
        CHECK_NAME_COHERENCE( D( LX_SYMREP, NOM ) );
      end;
      SSITOP := SSITOP - 1;

    end case;

    if DEBUG_SEM then NEW_LINE; end if;

    AP := AP + 1;

  end	BUILD_TREE;
	----------


				-----------------
  procedure			PARSE_COMPILATION
				-----------------
  is
    type STACK_TYPE		is record
			  STATE	: POSITIVE;
			  SRCPOS  : TREE;
			end record;

    STACK_MAX		:constant				:= 125;
    STACK			: array( 1 .. STACK_MAX ) of STACK_TYPE;
    SP			: INTEGER range 1 .. STACK_MAX	:= 1;					--| POINTEUR DE PILE SYNTAXIQUE
    STATE			: POSITIVE			:= 1;					--| ETAT D ANALYSEUR INITIALISE A 1
    AP			: INTEGER;
    ACTION		: INTEGER;
    ASYM			: AC_BYTE;
    NBR_OF_SYLS		: NATURAL;								--| NUMBER OF SYLLABLES TO BE POPPED
    ZERO_BYTE		:constant AC_BYTE			:= 0;

	--| LOT 102 : REPRISE APRES ERREUR DE SYNTAXE, EN VERIFICATION SEULE.  APRES LA PREMIERE ERREUR, L'ARBRE
	--| N'EST PLUS CONSTRUIT (PILE SEMANTIQUE FIGEE, PAS D'ANALYSE SEMANTIQUE ENSUITE) ; L'ANALYSE CONTINUE POUR
	--| SIGNALER LES ERREURS SUIVANTES.  PAS DE CHANGEMENT DE GRAMMAIRE NI DE TABLES.
    EN_REPRISE		: BOOLEAN				:= FALSE;				--| UNE ERREUR A ETE VUE
    DEPUIS_REPRISE		: NATURAL				:= 0;					--| LEXEMES DEPLACES DEPUIS LA REPRISE
    SEUIL_SIGNAL		:constant				:= 3;					--| EN DECA : ERREUR EN CASCADE, TUE
    POS_REPRISE		: TREE				:= TREE_VOID;				--| LEXEME DE LA DERNIERE REPRISE
    PILE_BORNE		: array( 1 .. STACK_MAX ) of POSITIVE;					--| ETATS DE LA PILE A LA BORNE (AVANT
											--| LES REDUCTIONS PAR DEFAUT QU'UN
											--| LEXEME FAUTIF A DECLENCHEES)
    BORNE			: INTEGER				:= 1;					--| NIVEAU DE PILE DE LA LISTE (DECLARATIONS,
    DERNIER_LEX		: LEX_TYPE				:= LT_SEMICOLON;			--| INSTRUCTIONS...) OU COMMENCE LA CONSTRUCTION
											--| COURANTE : POSE AU DEPLACEMENT D'UN LEXEME
											--| QUI SUIT ";", BEGIN, IS, THEN, ELSE, LOOP...
    FINI			: BOOLEAN				:= FALSE;


				-------
    function			ACCEPTE		( S : POSITIVE )	return BOOLEAN
    is				-------
	--| L'ETAT S A-T-IL UNE ACTION EXPLICITE (NON ERREUR) POUR LE LEXEME COURANT ?  UNE REDUCTION PAR DEFAUT
	--| NE COMPTE PAS : ELLE ACCEPTERAIT N'IMPORTE QUEL LEXEME.
      P			: INTEGER	:= GRMR_TBL.GRMR.ST_TBL( S );
      SYM			: AC_BYTE;
    begin
      if  P <= 0  then
        return FALSE;
      end if;
      loop
        SYM := GRMR_TBL.GRMR.AC_SYM( P );
        if  SYM = ZERO_BYTE  then
	return FALSE;
        end if;
        if  SYM = LEX_TYPE'POS( TOKENSYM )  then
	return GRMR_TBL.GRMR.AC_TBL( P ) /= 0;
        end if;
        P := P + 1;
      end loop;
    end	ACCEPTE;
	-------


				--------
    procedure			REPRENDRE
    is				--------
	--| SAUTER LES LEXEMES JUSQU'APRES UN ";" OU JUSQU'A UN MOT CLE DE STRUCTURE (BEGIN, END, EXCEPTION,
	--| ELSE, ELSIF, WHEN, PRIVATE), PUIS DEPILER JUSQU'A UN ETAT QUI ACCEPTE LE LEXEME COURANT.  SI AUCUN
	--| ETAT NE L'ACCEPTE, LE LEXEME EST SAUTE ET L'ON RECOMMENCE.  UNE ERREUR SUR LE LEXEME MEME DE LA
	--| REPRISE PRECEDENTE, SANS AUCUN DEPLACEMENT ENTRE LES DEUX, FAIT D'ABORD SAUTER CE LEXEME.
    begin
      for  K in 1 .. BORNE  loop									--| PILE REMISE A LA BORNE : LES
        STACK( K ).STATE := PILE_BORNE( K );								--| REDUCTIONS PAR DEFAUT ONT PU
      end loop;											--| DEPILER LA LISTE OU L'ERREUR
      SP := BORNE;											--| EST APPARUE (bc1202e)
      if  DEPUIS_REPRISE = 0  and then  SOURCEPOS = POS_REPRISE  and then  LTYPE /= LT_END_MARK  then
        GET_TOKEN;
      end if;
      loop
        loop
	exit when  LTYPE = LT_END_MARK;
	if  LTYPE = LT_SEMICOLON  then
	  GET_TOKEN;
	  exit;
	end if;
	exit when  LTYPE = LT_BEGIN  or else  LTYPE = LT_END  or else  LTYPE = LT_EXCEPTION
		or else  LTYPE = LT_ELSE  or else  LTYPE = LT_ELSIF  or else  LTYPE = LT_WHEN
		or else  LTYPE = LT_PRIVATE;
	GET_TOKEN;
        end loop;
        if  LTYPE = LT_END_MARK  then
	FINI := TRUE;
	return;
        end if;
        for  K in reverse 1 .. SP  loop
	if  ACCEPTE( STACK( K ).STATE )  then
	  SP := K;
	  BORNE := K;
	  for  J in 1 .. K  loop
	    PILE_BORNE( J ) := STACK( J ).STATE;
	  end loop;
	  STATE := STACK( K ).STATE;
	  DEPUIS_REPRISE := 0;
	  POS_REPRISE := SOURCEPOS;
	  return;
	end if;
        end loop;
        GET_TOKEN;
      end loop;
    end	REPRENDRE;
	--------


				-----------
    procedure			DEBUG_PRINT		( TXT : STRING )
				-----------
    is
    begin
      for  I in 2 .. SP  loop
        PUT("  ");
      end loop;
      PUT( 's' & POSITIVE'IMAGE( STATE ) & '~' );
      if  2 * SP + TXT'LENGTH > 77  then
        PUT_LINE( TXT( TXT'FIRST .. 77 - 2 * SP ) );
      else
        PUT_LINE( TXT );
      end if;

    end	DEBUG_PRINT;
	-----------


				-----------
    procedure			DEBUG_PRINT		( V : TREE )
    is				-----------
    begin
      DEBUG_PRINT( PRINT_NAME( V ) );

    end	DEBUG_PRINT;
	-----------

  begin
    LTYPE	    := LT_END_MARK;										--| INITIALISER A LIGNE VIDE
    TASKING_VU := FALSE;										--| TASKING E1 : PAS ENCORE DE MOT RESERVE DES TACHES
    SOURCEPOS := TREE_VOID;										--| INITIALISER LA POSITION SOURCE A VIDE
    GET_TOKEN;											--| ALLER CHERCHER UN LEXEME

    STACK( 1 ).STATE  := 1;
    PILE_BORNE( 1 )   := 1;										--| LOT 102 : BORNE INITIALE
    STACK( 1 ).SRCPOS := SOURCEPOS;
    STACK( 2 ).SRCPOS := SOURCEPOS;

    SSITOP := 0;											-- START WITH EMPTY SEMANTIC STACK

    loop
      AP := GRMR_TBL.GRMR.ST_TBL( STATE );
      if  DEBUG_PARSE  then
        PUT_LINE( "@PC1 STATE=" & INTEGER'IMAGE( STATE ) & " AP=" & INTEGER'IMAGE( AP )
	& " TOK=" & INTEGER'IMAGE( LEX_TYPE'POS( TOKENSYM ) ) );
      end if;

      if  AP <= 0  then
        ACTION := AP;
      else
       -- POINTS TO SHIFT STUFF
        loop
	ASYM := GRMR_TBL.GRMR.AC_SYM( AP );
	exit when  ASYM = ZERO_BYTE  or else  ASYM = LEX_TYPE'POS( TOKENSYM );
	AP := AP + 1;
        end loop;
        ACTION := INTEGER( GRMR_TBL.GRMR.AC_TBL( AP ) );
      end if;

      if  DEBUG_PARSE  then PUT_LINE( "@PC2 ACTION=" & INTEGER'IMAGE( ACTION ) ); end if;

      if  ACTION > 0  then										-- CAN'T BE SEMANTICS SINCE DIDN'T INDIRECT

        if  DEBUG_PARSE  then
	if  LTYPE in LT_WITH_SEMANTICS  or else  LTYPE = LT_ERROR  then
	  DEBUG_PRINT( LEX_IMAGE( LTYPE ) & "\" & TOKEN_STRING);
	else
	  DEBUG_PRINT( TOKEN_STRING );
	end if;
        end if;

					-- ADD TO SEMANTIC STACK IF THIS TOKEN HAS SEMANTICS
        if  DERNIER_LEX = LT_SEMICOLON  or else  DERNIER_LEX = LT_BEGIN  or else  DERNIER_LEX = LT_IS		--| LOT 102 : DEBUT D'UNE CONSTRUCTION
	or else  DERNIER_LEX = LT_THEN  or else  DERNIER_LEX = LT_ELSE  or else  DERNIER_LEX = LT_LOOP		--| DANS UNE LISTE
	or else  DERNIER_LEX = LT_DO  or else  DERNIER_LEX = LT_PRIVATE  or else  DERNIER_LEX = LT_DECLARE
	or else  DERNIER_LEX = LT_RECORD  or else  DERNIER_LEX = LT_GENERIC  or else  DERNIER_LEX = LT_ARROW
        then
	BORNE := SP;
	for  K in 1 .. SP  loop
	  PILE_BORNE( K ) := STACK( K ).STATE;
	end loop;
        end if;
        DERNIER_LEX := LTYPE;
        if  EN_REPRISE  then										--| LOT 102 : PLUS D'ARBRE
	DEPUIS_REPRISE := DEPUIS_REPRISE + 1;
        elsif  LTYPE in LT_WITH_SEMANTICS  then
	if  LTYPE = LT_NUMERIC_LIT  then
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_TEXT( TOKEN_STRING ) );
	else
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_SYM( TOKEN_STRING ) );
	end if;
	PUSH_AUXA_NODE;
        end if;

        if  LTYPE = LT_END_MARK  and then  EN_REPRISE  then							--| LOT 102 : PAS D'ARBRE A SAUVER
	exit;
        elsif  LTYPE = LT_END_MARK  then									--| ARRIVE EN FIN DE COMPILATION
	if  SP /= 2  then
	  PUT_LINE( "FIN COMPILE MAIS SP = " & INTEGER'IMAGE( SP ) );
	end if;
	if  SSITOP /= 1  then
	  PUT( "FIN COMPILE MAIS SSITOP = " & INTEGER'IMAGE( SSITOP ) );
	else
	  AUXA := SEMSTAK( 1 );
	  if  AUXA.KIND /= NODE_ELMT  then
	    PUT_LINE( "FIN COMPILE MAIS SEMSTAK(1) PAS UN NOEUD." );
	  else											--| SAUVER L'ARBRE SYNTAXIQUE DANS LE XD_STRUCTURE DU USER_ROOT

--put_line( "TEST avant D( XD_STRUCTURE, USER_ROOT," );

	    D( XD_STRUCTURE, USER_ROOT, AUXA.ELMT );

--put_line( "TEST apres D( XD_STRUCTURE, USER_ROOT," );

	    if  DEBUG_PARSE  then PRINT_NODE( D( XD_STRUCTURE, USER_ROOT ) ); end if;
	  end if;
	end if;
	exit;
        end if;

        SP := SP + 1;
        STATE := ACTION;
        STACK( SP ).STATE    := ACTION;
        STACK( SP ).SRCPOS   := SOURCEPOS;
        STACK( SP+1 ).SRCPOS := SOURCEPOS;
        GET_TOKEN;

      elsif  ACTION = 0  then										--| ERREUR DE SYNTAXE
        if  not EN_REPRISE												--| LOT 102 : LES SUIVANTES AUSSI,
	or else  ( DEPUIS_REPRISE >= SEUIL_SIGNAL  and then  LTYPE /= LT_END_MARK				--| SAUF CASCADE IMMEDIATE, OU SUR
		 and then  not ( LTYPE = LT_END  and then  DERNIER_LEX = LT_SEMICOLON )			--| UN "END" QUI SUIT ";" ET SUR LE
		 and then  DERNIER_LEX /= LT_END )							--| NOM QUI SUIT "END" (IMBRICATION
        then													--| PERDUE PAR LA REPRISE)
	ERROR( SOURCEPOS, "ERREUR DE SYNTAXE - " & SLINE.BDY( F_COL..E_COL ) );
        end if;
        EN_REPRISE := TRUE;
        REPRENDRE;
        exit when  FINI;

      else
					-- SEMANTIC AND REDUCE ACTIONS
        NODE_CREATED := FALSE;
        loop

	if  ACTION > -10000  then  -- TRANSFER TO SEMANTIC ACTION TABLE
	  AP := - ACTION; -- TRANSFER IN TABLE
	  if  DEBUG_PARSE  then PUT_LINE( "@PC3 XFER AP=" & INTEGER'IMAGE( AP ) ); end if;
	  loop
	    ACTION := INTEGER( GRMR_TBL.GRMR.AC_TBL( AP ) );
	    exit when  ACTION <= 0;
	    if  EN_REPRISE  then									--| LOT 102 : ACTION SEMANTIQUE SAUTEE
	      if  GRMR_OP'VAL( ACTION / 1000 ) = G_INFIX  or else  GRMR_OP'VAL( ACTION / 1000 ) = G_UNARY  then
	        AP := AP + 1;										--| (OPERANDE DE MAKE_FCN_NODE)
	      end if;
	      AP := AP + 1;
	    else
	      BUILD_TREE( ACTION, AP );									--| CONSTRUCTION DE L ARBRE INCREMENTE AP EN INTERNE
	    end if;
	  end loop;
	end if;

	if  ACTION > -30000 and ACTION <= -10000  then
	       -- REDUCE
	  ACTION	    :=  - ACTION - 10000;
	  NBR_OF_SYLS := ACTION/1000;
	  ACTION	    := ACTION mod 1000; -- I.E., RULE
	  if  DEBUG_PARSE  then
	    PUT_LINE( "@PC4 RED NBR=" & INTEGER'IMAGE( NBR_OF_SYLS ) & " RULE=" & INTEGER'IMAGE( ACTION )
		& " SP=" & INTEGER'IMAGE( SP ) & " SSITOP=" & INTEGER'IMAGE( SSITOP ) );
	  end if;
	  SP := SP - NBR_OF_SYLS; -- POP THE STACK
	  STATE := STACK( SP ).STATE;
	  if  EN_REPRISE  then										--| LOT 102 : PILE SEMANTIQUE FIGEE
	    null;
	  else
	  SEMSTAK( SSITOP ).SPOS := STACK( SP+1 ).SRCPOS;
	  end if;
	  if  not EN_REPRISE  and then  NODE_CREATED  and then  SEMSTAK( SSITOP ).KIND = NODE_ELMT
	      and then  SEMSTAK( SSITOP ).ELMT /= TREE_VOID
	  then

--put_line( "TEST avant D( LX_SRCPOS, SEMSTAK( SSITOP ) SSITOP =" & INTEGER'IMAGE( SSITOP ) );

	    D( LX_SRCPOS, SEMSTAK( SSITOP ).ELMT, SEMSTAK( SSITOP ).SPOS);

--put_line( "TEST apres D( LX_SRCPOS, SEMSTAK( SSITOP )" );

	  end if;
	        -- FIND GOTO FOR NONTERMINAL IN THIS STATE
	  AP := GRMR_TBL.GRMR.ST_TBL( STATE );
	  loop
	    AP := AP - 1;
	    ASYM := GRMR_TBL.GRMR.AC_SYM( AP );
	    if  ASYM = ZERO_BYTE  then
	      PUT_LINE ( "!! ****** NONTER GOTO NOT FOUND." );
	      raise PROGRAM_ERROR;
	    end if;
	    exit when  INTEGER( ASYM ) = ACTION;
	  end loop;
	  STATE := INTEGER( GRMR_TBL.GRMR.AC_TBL( AP ) );
	  if  DEBUG_PARSE  then PUT_LINE( "@PC5 GOTO STATE=" & INTEGER'IMAGE( STATE ) ); end if;
	  SP := SP + 1;
	  STACK( SP ).STATE := STATE;
	  if  NBR_OF_SYLS = 0  then
		-- NULLABLE REDUCTION; SRCPOS NOT ALREADY THERE
	    STACK( SP ).SRCPOS := SOURCEPOS;
	  end if;
	  STACK( SP+1 ).SRCPOS := SOURCEPOS;
	  exit;

	else
	  PUT_LINE( "!! PARSE_TABLE_ERROR" );
	  raise PROGRAM_ERROR;
	end if;

        end loop;
      end if;
    end loop;

  end	PARSE_COMPILATION;
	-----------------

begin
  READ_PARSE_TABLES;										--| TABLES DE LA GRAMMAIRE LUES DANS PARSE.BIN
  begin
    OPEN( IFILE, IN_FILE, PATH_TEXTE & NOM_TEXTE );							--| OUVRIR LE FICHIER SOURCE A COMPILER
  exception
    when NAME_ERROR =>
      PUT_LINE( "FILE NOT FOUND : " & PATH_TEXTE & NOM_TEXTE );
      raise;
  end;
  PUT( "ada83 compiling " & PATH_TEXTE & NOM_TEXTE );
  CREATE_IDL_TREE_FILE( IDL.LIB_PATH( 1..LIB_PATH_LENGTH ) & "$$$.TMP" );					--| CREER LE FICHIER D'ARBRE (AVEC SON NOEUD RACINE DE TYPE DN_ROOT)

--put_line( "TEST post CREATE_IDL_TREE_FILE" );

  USER_ROOT := MAKE( DN_USER_ROOT );									--| CREER UN NOEUD RACINE SECONDAIRE DU TYPE DN_USER_ROOT

--put_line( "TEST avant D( XD_USER_ROOT" );

  D( XD_USER_ROOT,  TREE_ROOT, USER_ROOT );								--| NOEUD USER_ROOT DANS LE CHAMP XD_USER_ROOT DU NOEUD TREE_ROOT

--put_line( "TEST avant D( XD_SOURCENAME" );

  D( XD_SOURCENAME, USER_ROOT, STORE_TEXT( NOM_TEXTE ) );							--| NOM DU SOURCE DANS LE CHAMP XD_XOURCENAME DU NOEUD USER_ROOT

--put_line( "TEST avant PARSE_COMPILATION" );

  PARSE_COMPILATION;										--| EFFECTUER LA PHASE D'ANALYSE SYNTAXIQUE DU SOURCE

--put_line( "TEST post PARSE_COMPILATION" );

  D( XD_SOURCE_LIST, TREE_ROOT, SOURCE_LIST.FIRST );							--| STOCKE LA LISTE SOURCE_LIST DANS L'ATTRIBUT XD_SOURCE_LIST
  CLOSE( IFILE );
  CLOSE_PAGE_MANAGER;										--| FERMER LE FICHIER ARBRE

end	PAR_PHASE;
	---------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
