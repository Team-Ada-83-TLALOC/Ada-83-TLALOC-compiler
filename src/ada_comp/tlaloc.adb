------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

		--			|
		--		       \\ | //
		--		     \\ u ^ u //		/-------_______------\
		--		   \ )Y|Y|Y|Y|Y( /		|  T  h e		 |
		--		     / /o o o\ \		|  L  o n e s o m e  |
		--		    \|H|H|H|H|H|/		|  A  d a		 |
		--		   G))  Q	  Q  ((G		|  L  o v i n g	 |
		--		    / \	"   / \ 	   	|  O  l't i m e r's  |
		--		   /_/  \V¨V/  \_\		|  C  o m p i l e r  |
		--		       \vvvvv/		\-------______-------/
		--		     \ooooooooo/
		--
		--	Command language (see CLI) :
		--
		-- TLALOC HELP [verb]
		-- TLALOC COMPILE [/PROJECT=dir] [/STOP_PHASE[=WRITELIB|SYNTAX|LIB|SEMANTICS|EXPAND]] source
		-- TLALOC BIND    [/PROJECT=dir] unit			-- writes the fasmg main .fas
		-- TLALOC DUMP    [/PROJECT=dir] [/FORMAT[=U|P|A]]	-- DIANA tree of $$$.TMP
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64] [/MAP] unit
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
		-- TLALOC REMOVE  [/PROJECT=dir] unit			-- removes a unit, its body and subunits
		-- TLALOC PARENT  [/PROJECT=dir] [/REMOVE] dir		-- declares the project dir as a parent library (read only)
		-- TLALOC PROJECT dir					-- the project of the following orders
		-- TLALOC PROMPT  [/OFF]				-- writes a prompt before each order
		-- TLALOC EXIT
		--
		-- Lot 113 : orders are read on the standard input, one per line, until EXIT or the end
		-- of the input. An empty line or a line starting with -- is skipped. An order which
		-- fails ends the order, not the session.
		--
		-- /PROJECT : directory holding ADA__LIB, relative to the executable or
		-- absolute, default "./". SOURCE is relative to the project or absolute.
		-- COMPILE without /STOP_PHASE is the full compilation (old option W) ;
		-- /STOP_PHASE alone stops after the library write without coding (old w).

with TEXT_IO, CALENDAR;
use  TEXT_IO, CALENDAR;
with IDL, EXPANDER, TARGET_CODE, CLI, CATALOGUE;

					--==--
		procedure			TLALOC
					--==--

is

  use CLI.COMMAND_ACCESS;

  type STOP_PHASE_KIND	is ( SYNTAX, LIB, SEMANTICS, EXPAND, WRITELIB );

  CMD			: STRING( 1..512 );
  CMD_LENGTH		: NATURAL;

  SESSION_PROJECT		: STRING( 1..512 );							--| lot 113 : project of the orders without /PROJECT
  SESSION_PROJECT_LENGTH	: NATURAL		:= 0;
  WITH_PROMPT		: BOOLEAN		:= FALSE;
  SESSION_ENDED		: BOOLEAN		:= FALSE;


			---------------
  procedure		DEFINE_LANGUAGE
  is			---------------
    use CLI;
    use COMMAND_DEFINE;
  begin
    COMMAND_DEFINE.START( TOOL_NAME=> "TLALOC" );
    ADD_FREE_VALUE_QUALIFIER( "PROJECT" );									--| lot 113 : no default here, the session holds it

    ADD_VERB( "HELP" );
    ADD_PARAMETER( "VERB", REQUIRED=> FALSE );

    ADD_VERB( "COMPILE" );
    ADD_QUALIFIER( "STOP_PHASE", "SYNTAX,LIB,SEMANTICS,EXPAND,WRITELIB",
		IMPLICIT_FIRST_VALUE=> FALSE,
		NEGATABLE=> FALSE, DEFAULT=>"WRITELIB" );
    ADD_PARAMETER( "SOURCE" );

    ADD_VERB( "BIND" );
    ADD_PARAMETER( "UNIT" );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX,WINDOWS,UEFI", DEFAULT=> "LINUX" );

    ADD_VERB( "DUMP" );
    ADD_QUALIFIER( "FORMAT", "PRETTY,UGLY,ALLTREE", IMPLICIT_FIRST_VALUE=> TRUE );

    ADD_VERB( "CODE" );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX,WINDOWS", DEFAULT=> "LINUX" );
    ADD_QUALIFIER( "MAP" );
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "LIST" );											--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
    ADD_QUALIFIER( "ALL" );											--| lot 112 : the units of the parent libraries too
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

    ADD_VERB( "REMOVE" );											--| lot 110
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "PARENT" );											--| lot 112 : parent libraries
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "DIR" );

    ADD_VERB( "PROJECT" );											--| lot 113 : orders of the session
    ADD_PARAMETER( "DIR" );

    ADD_VERB( "PROMPT" );
    ADD_QUALIFIER( "OFF" );

    ADD_VERB( "EXIT" );

    COMMAND_DEFINE.STOP;

  end	DEFINE_LANGUAGE;
	---------------


			-------------
  function		ORDER_PROJECT				return STRING
  is			-------------
    -- Lot 113 : /PROJECT of the order, otherwise the project of the session.
  begin
    if  IS_PRESENT( "PROJECT" )  then
      return GET_VALUE( "PROJECT" );
    else
      return SESSION_PROJECT( 1 .. SESSION_PROJECT_LENGTH );
    end if;

  end	ORDER_PROJECT;
	-------------


			-----------
  procedure		SET_PROJECT
  is			-----------
    -- The project of the order into IDL.PROJECT_PATH, with a trailing '/',
    -- then IDL.LIB_PATH.
    P	: constant STRING := ORDER_PROJECT;
  begin
    IDL.PROJECT_PATH_LENGTH := P'LENGTH;
    IDL.PROJECT_PATH( 1 .. P'LENGTH ) := P;
    if P( P'LAST ) /= '/' then
      IDL.PROJECT_PATH_LENGTH := IDL.PROJECT_PATH_LENGTH + 1;
      IDL.PROJECT_PATH( IDL.PROJECT_PATH_LENGTH ) := '/';
    end if;

    IDL.LIB_PATH_LENGTH	:= IDL.PROJECT_PATH_LENGTH + IDL.DEFAULT_LIB_PATH'LENGTH;
    IDL.LIB_PATH( 1..IDL.LIB_PATH_LENGTH )
			:= IDL.PROJECT_PATH( 1 .. IDL.PROJECT_PATH_LENGTH )
			   & IDL.DEFAULT_LIB_PATH;

  end	SET_PROJECT;
	-----------


			-------
  function		PROJECT				return STRING
  is			-------
  begin
    return IDL.PROJECT_PATH( 1 .. IDL.PROJECT_PATH_LENGTH );

  end	PROJECT;
	-------


			----------
  procedure		DO_COMPILE
  is			----------

    SOURCE	:constant STRING := GET_VALUE( "SOURCE" );
    PHASE		: STOP_PHASE_KIND := WRITELIB;
    SEPARATOR	: NATURAL := SOURCE'FIRST - 1;		-- last '/' of SOURCE, or before it

    START_TIME, END_TIME	: CALENDAR.TIME;

  begin
    if  STATUS_OF( "STOP_PHASE" ) = PRESENT  then

--      PHASE := STOP_PHASE_KIND'VALUE( GET_VALUE( "STOP_PHASE" ) );		-- A VOIR EXPANDER NE PREND PAS CECI
  if  GET_VALUE( "STOP_PHASE" ) = "SYNTAX"  then PHASE := SYNTAX;
  elsif GET_VALUE( "STOP_PHASE" ) = "LIB"  then PHASE := LIB;
  elsif GET_VALUE( "STOP_PHASE" ) = "SEMANTICS"  then PHASE := SEMANTICS;
  elsif GET_VALUE( "STOP_PHASE" ) = "EXPAND"  then PHASE := EXPAND;
  elsif GET_VALUE( "STOP_PHASE" ) = "WRITELIB"  then PHASE := WRITELIB;
  end if;


    end if;

    for  I in SOURCE'RANGE  loop
      if  SOURCE( I ) = '/'  then
	SEPARATOR := I;
      end if;
    end loop;

			-----------------------
			SEPARE_PATH_NOM_EXECUTE:
    declare
      NOM_TEXTE		: constant STRING := SOURCE( SEPARATOR + 1 .. SOURCE'LAST );
      CHEMIN_RELATIF	: constant STRING := SOURCE( SOURCE'FIRST .. SEPARATOR );

      function CHEMIN_TEXTE return STRING is
      begin
	if SOURCE( SOURCE'FIRST ) = '/' then								--| absolute source path
	  return CHEMIN_RELATIF;
	else
	  return PROJECT & CHEMIN_RELATIF;
	end if;
      end CHEMIN_TEXTE;

    begin
      START_TIME := CLOCK;

      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );					--| lot 109 : the catalogue is read before, written by WRITE_LIB
      CATALOGUE.NOTER_SOURCE( SOURCE );								--| source name as given, relative to the project

      IDL.PAR_PHASE( CHEMIN_TEXTE, NOM_TEXTE, IDL.LIB_PATH );
      if  PHASE /= SYNTAX  then
	IDL.LIB_PHASE;
	if  PHASE /= LIB  then
	  IDL.SEM_PHASE;
	  if  PHASE = WRITELIB  or  PHASE = EXPAND  then							--| EXPAND : code but do not write, $$$.TMP kept for DUMP
	    EXPANDER;
	  end if;
	end if;
      end if;

      IDL.ERR_PHASE( CHEMIN_TEXTE & NOM_TEXTE );

      if  PHASE = WRITELIB  then									--| kills $$$.TMP
	IDL.WRITE_LIB;
      end if;

      END_TIME := CLOCK;
      PUT_LINE( " ..... Ok" & INTEGER'IMAGE( INTEGER( 1000 * (END_TIME - START_TIME) ) ) & " msec" );

    exception
      when NAME_ERROR =>
	PUT_LINE( "TLALOC: cannot open " & CHEMIN_TEXTE & NOM_TEXTE );

    end	SEPARE_PATH_NOM_EXECUTE;
	-----------------------

  end	DO_COMPILE;
	----------


			-------
  procedure		DO_BIND
  is			-------
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );						--| lot 110 : every unit the program needs must be in the
    if  not CATALOGUE.FERMETURE_A_JOUR( IDL.NOM_DE_FICHIER( GET_VALUE( "UNIT" ) ) & ".DCL" )  then			--| library and up to date, otherwise nothing is written
      PUT_LINE( "BIND : " & GET_VALUE( "UNIT" ) & " NOT BOUND" );
      return;
    end if;
    EXPANDER( GET_VALUE( "UNIT" ), GET_VALUE( "TARGET_CPU" ), GET_VALUE( "TARGET_OS" ) );				--| writes the fasmg main .fas

  end	DO_BIND;
	-------


			-------
  procedure		DO_LIST
  is			-------
    -- Units of the library, from its catalogue ; /DEPEND adds their direct dependences.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    if  STATUS_OF( "UNIT" ) = PRESENT  then
      CATALOGUE.LISTER( MOTIF=> GET_VALUE( "UNIT" ), DEPENDANCES=> IS_PRESENT( "DEPEND" ), TOUTES=> IS_PRESENT( "ALL" ) );
    else
      CATALOGUE.LISTER( DEPENDANCES=> IS_PRESENT( "DEPEND" ), TOUTES=> IS_PRESENT( "ALL" ) );
    end if;

  end	DO_LIST;
	-------


			---------
  procedure		DO_PARENT
  is			---------
    -- Declares, or with /REMOVE forgets, a parent library : the directory of another project, absolute
    -- or relative to this project. Its units are read, never written.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    if  IS_PRESENT( "REMOVE" )  then
      CATALOGUE.RETIRER_PARENTE( GET_VALUE( "DIR" ) );
    else
      CATALOGUE.AJOUTER_PARENTE( GET_VALUE( "DIR" ) );
    end if;

  end	DO_PARENT;
	---------


			----------
  procedure		DO_PROJECT
  is			----------
    -- The project of the following orders ; /PROJECT on an order still holds for that order.
    DIR	: constant STRING := GET_VALUE( "DIR" );
  begin
    if  DIR'LENGTH >= SESSION_PROJECT'LENGTH  then
      PUT_LINE( "TLALOC: project name too long" );
      return;
    end if;
    SESSION_PROJECT_LENGTH := DIR'LENGTH;
    SESSION_PROJECT( 1 .. DIR'LENGTH ) := DIR;

  end	DO_PROJECT;
	----------


			---------
  procedure		DO_REMOVE
  is			---------
    -- Removes a unit from the library : declaration, body, subunits, and their files.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    CATALOGUE.RETIRER( GET_VALUE( "UNIT" ) );

  end	DO_REMOVE;
	---------


			-------
  procedure		DO_DUMP
  is			-------
    -- $$$.TMP DIANA tree print. Do not use after a full COMPILE, which
    -- kills $$$.TMP ; use /STOP_PHASE=EXPAND before.
  begin
    IDL.PRETTY_DIANA( GET_VALUE( "FORMAT" )( GET_VALUE( "FORMAT" )'FIRST ) );

  end	DO_DUMP;
	-------


			-------
  procedure		DO_CODE
  is			-------
  begin
    TARGET_CODE( CPU_NAME=> GET_VALUE( "TARGET_CPU" ), OS_NAME=> GET_VALUE( "TARGET_OS" ),
		 UNIT_NAME=> GET_VALUE( "UNIT" ),
		 MAP=> IS_PRESENT( "MAP" ) );

  end	DO_CODE;
	-------


			-------
  procedure		DO_HELP
  is			-------
  begin
    if  IS_PRESENT( "VERB" )  then
      CLI.COMMAND_DEFINE.SHOW_SYNTAX( GET_VALUE( "VERB" ) );
    else
      CLI.COMMAND_DEFINE.SHOW_SYNTAX;
    end if;
  exception
    when  NO_SUCH_NAME =>
      PUT_LINE( "TLALOC: no such verb " & GET_VALUE( "VERB" ) );
      CLI.COMMAND_DEFINE.SHOW_SYNTAX;

  end	DO_HELP;
	-------


			----------
  function		IS_SKIPPED	( LINE :STRING )		return BOOLEAN
  is			----------
    -- An empty line, or a comment line.
  begin
    for  I in LINE'RANGE  loop
      if  LINE( I ) /= ' '  and then  LINE( I ) /= ASCII.HT  and then  LINE( I ) /= ASCII.CR  then
	return  I < LINE'LAST  and then  LINE( I ) = '-'  and then  LINE( I + 1 ) = '-';
      end if;
    end loop;
    return TRUE;

  end	IS_SKIPPED;
	----------


begin
  DEFINE_LANGUAGE;
  SESSION_PROJECT_LENGTH := 2;
  SESSION_PROJECT( 1 .. 2 ) := "./";

  while  not SESSION_ENDED  loop										--| lot 113 : the session, one order per line

    if  WITH_PROMPT  then
      PUT( "TLALOC> " );
    end if;

    begin
      GET_LINE( CMD, CMD_LENGTH );
    exception
      when END_ERROR =>											--| end of the input : end of the session
	SESSION_ENDED := TRUE;
	CMD_LENGTH := 0;
    end;

    if  not IS_SKIPPED( CMD( 1 .. CMD_LENGTH ) )  then
      begin
	CLI.PARSE_COMMAND_FROM_VERB( CMD( 1 .. CMD_LENGTH ) );
	SET_PROJECT;

	declare
	  VERB	: constant STRING := GET_VERB;
	begin
	  if    VERB = "HELP"    then DO_HELP;
	  elsif VERB = "COMPILE" then DO_COMPILE;
	  elsif VERB = "BIND"    then DO_BIND;
	  elsif VERB = "DUMP"    then DO_DUMP;
	  elsif VERB = "CODE"    then DO_CODE;
	  elsif VERB = "LIST"    then DO_LIST;
	  elsif VERB = "REMOVE"  then DO_REMOVE;
	  elsif VERB = "PARENT"  then DO_PARENT;
	  elsif VERB = "PROJECT" then DO_PROJECT;
	  elsif VERB = "PROMPT"  then WITH_PROMPT := not IS_PRESENT( "OFF" );
	  elsif VERB = "EXIT"    then SESSION_ENDED := TRUE;
	  end if;
	end;

      exception												--| the order fails, the session goes on. Any other
	when CLI.COMMAND_ERROR =>									--| exception ends the session as before : its site
	  PUT_LINE( "TLALOC: " & CLI.ERROR_MESSAGE );							--| must stay visible
	  CLI.COMMAND_DEFINE.SHOW_SYNTAX;
	when CATALOGUE.FORMAT_INCONNU =>								--| lot 109 : message already printed by CATALOGUE.OUVRIR
	  null;
      end;
    end if;

  end loop;

exception
  when CLI.COMMAND_DEFINE.DEFINITION_ERROR =>
    PUT_LINE( "TLALOC: internal error in command definition : " & CLI.ERROR_MESSAGE );

end	TLALOC;
	--==--
