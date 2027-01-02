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
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64|ARMV6] [/MAP] [/OPTIMIZE] [/DEBUG] unit
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
		-- TLALOC LIST    [/PROJECT=dir] /SOURCE		-- the known sources and what is to compile
		-- TLALOC LOAD    [/PROJECT=dir] [/REMOVE] source	-- makes a source known without compiling it
		-- TLALOC MAKE    [/PROJECT=dir] [/LIST] [/NOCODE] [/TARGET_CPU=...] [/MAP] [/OPTIMIZE] [/DEBUG] [unit]
		--						-- compiles what the program needs, in order, binds, codes ;
		--						-- without unit : every known source, no bind
		-- TLALOC REMOVE  [/PROJECT=dir] unit			-- removes a unit, its body and subunits
		-- TLALOC PARENT  [/PROJECT=dir] [/REMOVE] dir		-- declares the project dir as a parent library (read only)
		-- TLALOC PROJECT dir				-- the project of the following orders
		-- TLALOC PROMPT  [/OFF]				-- writes a prompt before each order
		-- TLALOC EXIT
		--
		-- Lot 113 : orders are read on the standard input, one per line, until EXIT or the end
		-- of the input. An empty line or a line starting with -- is skipped. An order which
		-- fails ends the order, not the session.
		--
		-- Exit status : 0 every order succeeded ; 2 one order at least was refused or failed
		-- (see CODE_RETOUR) ; 1 an exception stopped the compiler.
		--
		-- /PROJECT : directory holding ADA__LIB, relative to the executable or
		-- absolute, default "./". SOURCE is relative to the project or absolute.
		-- COMPILE without /STOP_PHASE is the full compilation (old option W) ;
		-- /STOP_PHASE alone stops after the library write without coding (old w).

with TEXT_IO, CALENDAR;
use  TEXT_IO, CALENDAR;
with IDL, EXPANDER, TARGET_CODE, CLI, CATALOGUE, CODE_RETOUR;

					--==--
		procedure			TLALOC
					--==--

is

  use CLI.COMMAND_ACCESS;

  type STOP_PHASE_KIND	is ( SYNTAX, LIB, SEMANTICS, EXPAND, WRITELIB );

  CMD			: STRING( 1..512 );
  CMD_LENGTH		: NATURAL;

  SESSION_PROJECT		: STRING( 1..512 );								--| lot 113 : project of the orders without /PROJECT
  SESSION_PROJECT_LENGTH	: NATURAL		:= 0;
  WITH_PROMPT		: BOOLEAN		:= FALSE;
  SESSION_ENDED		: BOOLEAN		:= FALSE;
  SESSION_FAILED		: BOOLEAN		:= FALSE;								--| one order at least was refused or failed : exit status 2


			-------------
  procedure		ORDER_FAILURE	( MESSAGE :STRING )
  is			-------------
    -- Says why the order fails ; the session goes on, its exit status will tell.
  begin
    PUT_LINE( MESSAGE );
    SESSION_FAILED := TRUE;

  end	ORDER_FAILURE;
	-------------


			---------------
  procedure		DEFINE_LANGUAGE
  is			---------------
    use CLI;
    use COMMAND_DEFINE;
  begin
    COMMAND_DEFINE.START( TOOL_NAME=> "TLALOC" );
    ADD_FREE_VALUE_QUALIFIER( "PROJECT" );								--| lot 113 : no default here, the session holds it

    ADD_VERB( "HELP" );
    ADD_PARAMETER( "VERB", REQUIRED=> FALSE );

    ADD_VERB( "COMPILE" );
    ADD_QUALIFIER( "STOP_PHASE", "SYNTAX,LIB,SEMANTICS,EXPAND,WRITELIB",
		IMPLICIT_FIRST_VALUE=> FALSE,
		NEGATABLE=> FALSE, DEFAULT=>"WRITELIB" );
    ADD_PARAMETER( "SOURCE" );

    ADD_VERB( "BIND" );
    ADD_PARAMETER( "UNIT" );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64,ARMV6", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX,WINDOWS,UEFI", DEFAULT=> "LINUX" );

    ADD_VERB( "DUMP" );
    ADD_QUALIFIER( "FORMAT", "PRETTY,UGLY,ALLTREE", IMPLICIT_FIRST_VALUE=> TRUE );

    ADD_VERB( "CODE" );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64,ARMV6", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX", DEFAULT=> "LINUX" );
    ADD_QUALIFIER( "MAP" );
    ADD_QUALIFIER( "OPTIMIZE" );									--| lot 2 : off unless asked for
    ADD_QUALIFIER( "DEBUG" );										--| lot 7 : symbols and source lines
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "LIST" );										--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
    ADD_QUALIFIER( "ALL" );										--| lot 112 : the units of the parent libraries too
    ADD_QUALIFIER( "SOURCE" );									--| lot 114 : the known sources
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

    ADD_VERB( "REMOVE" );										--| lot 110
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "PARENT" );										--| lot 112 : parent libraries
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "DIR" );

    ADD_VERB( "PROJECT" );										--| lot 113 : orders of the session
    ADD_PARAMETER( "DIR" );

    ADD_VERB( "PROMPT" );
    ADD_QUALIFIER( "OFF" );

    ADD_VERB( "EXIT" );

    ADD_VERB( "LOAD" );										--| lot 114 : the builder
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "SOURCE" );

    ADD_VERB( "MAKE" );
    ADD_QUALIFIER( "LIST" );
    ADD_QUALIFIER( "CODE", NEGATABLE=> TRUE );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64,ARMV6", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX", DEFAULT=> "LINUX" );
    ADD_QUALIFIER( "MAP" );
    ADD_QUALIFIER( "OPTIMIZE" );									--| lot 2 : off unless asked for
    ADD_QUALIFIER( "DEBUG" );										--| lot 7 : symbols and source lines
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

    COMMAND_DEFINE.STOP;

  end	DEFINE_LANGUAGE;
	---------------


			-------------
  function		ORDER_PROJECT		return STRING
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
    P	:constant STRING := ORDER_PROJECT;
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
  function		PROJECT			return STRING
  is			-------
  begin
    return IDL.PROJECT_PATH( 1 .. IDL.PROJECT_PATH_LENGTH );

  end	PROJECT;
	-------


			--------------
  procedure		PROCESS_SOURCE	( SOURCE :STRING; PHASE :STOP_PHASE_KIND; LOAD_ONLY :BOOLEAN := FALSE )
  is			--------------
    -- One source through the phases, up to PHASE. LOAD_ONLY : the syntax analysis and the
    -- survey of its units, written to the catalogue ; nothing is compiled.

    SEPARATOR	: NATURAL := SOURCE'FIRST - 1;							-- last '/' of SOURCE, or before it

    START_TIME, END_TIME	: CALENDAR.TIME;

  begin
    IDL.NB_ERREURS := 0;

    for  I in SOURCE'RANGE  loop
      if  SOURCE( I ) = '/'  then
	SEPARATOR := I;
      end if;
    end loop;

			-----------------------
			SEPARE_PATH_NOM_EXECUTE:
    declare
      NOM_TEXTE		:constant STRING := SOURCE( SEPARATOR + 1 .. SOURCE'LAST );
      CHEMIN_RELATIF	:constant STRING := SOURCE( SOURCE'FIRST .. SEPARATOR );

		------------
      function	CHEMIN_TEXTE	return STRING
      is		------------
      begin
	if  SOURCE( SOURCE'FIRST ) = '/'  then								--| absolute source path
	  return  CHEMIN_RELATIF;
	else
	  return  PROJECT & CHEMIN_RELATIF;
	end if;

      end	CHEMIN_TEXTE;
	------------

    begin
      START_TIME := CLOCK;

      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );						--| lot 109 : the catalogue is read before, written by WRITE_LIB
      CATALOGUE.NOTER_SOURCE( SOURCE );									--| source name as given, relative to the project

      IDL.PAR_PHASE( CHEMIN_TEXTE, NOM_TEXTE, IDL.LIB_PATH );
      IDL.SRC_PHASE;										--| lot 114 : what the source provides and names, for MAKE
      if  PHASE /= SYNTAX  and then  not LOAD_ONLY  then
	IDL.LIB_PHASE;
	if  PHASE /= LIB  then
	  IDL.SEM_PHASE;
	  if  PHASE = WRITELIB  or  PHASE = EXPAND  then							--| EXPAND : code but do not write, $$$.TMP kept for DUMP
	    EXPANDER;
	  end if;
	end if;
      end if;

      IDL.ERR_PHASE( CHEMIN_TEXTE & NOM_TEXTE );

      if  LOAD_ONLY  then										--| lot 114 : the catalogue keeps what the source says
	if  IDL.NB_ERREURS = 0  then
	  CATALOGUE.ECRIRE;
	end if;
      elsif  PHASE = WRITELIB  then									--| kills $$$.TMP
	IDL.WRITE_LIB;
      end if;

      END_TIME := CLOCK;
      if  IDL.NB_ERREURS /= 0  then									--| lot 114 : no more Ok after errors
	ORDER_FAILURE( " ....." & INTEGER'IMAGE( IDL.NB_ERREURS ) & " error(s)" );
      elsif  LOAD_ONLY  then
	PUT_LINE( " ..... loaded" );
      else
	PUT_LINE( " ..... Ok" & INTEGER'IMAGE( INTEGER( 1000 * (END_TIME - START_TIME) ) ) & " msec" );
      end if;

    exception
      when NAME_ERROR =>
	ORDER_FAILURE( "TLALOC: cannot open " & CHEMIN_TEXTE & NOM_TEXTE );

    end	SEPARE_PATH_NOM_EXECUTE;
	-----------------------

  end	PROCESS_SOURCE;
	--------------


			----------
  procedure		DO_COMPILE
  is			----------
    PHASE		: STOP_PHASE_KIND := WRITELIB;
  begin
    if  STATUS_OF( "STOP_PHASE" ) = PRESENT  then

--      PHASE := STOP_PHASE_KIND'VALUE( GET_VALUE( "STOP_PHASE" ) );						-- A VOIR EXPANDER NE PREND PAS CECI
      if  GET_VALUE( "STOP_PHASE" ) = "SYNTAX"  then PHASE := SYNTAX;
      elsif GET_VALUE( "STOP_PHASE" ) = "LIB"  then PHASE := LIB;
      elsif GET_VALUE( "STOP_PHASE" ) = "SEMANTICS"  then PHASE := SEMANTICS;
      elsif GET_VALUE( "STOP_PHASE" ) = "EXPAND"  then PHASE := EXPAND;
      elsif GET_VALUE( "STOP_PHASE" ) = "WRITELIB"  then PHASE := WRITELIB;
      end if;


    end if;

    PROCESS_SOURCE( GET_VALUE( "SOURCE" ), PHASE );

  end	DO_COMPILE;
	----------


			-------
  procedure		DO_LOAD
  is			-------
    -- Makes a source known to the library : its units, the units its WITH clauses name, its
    -- stubs. /REMOVE forgets it. MAKE then finds the order of the compilations.
  begin
    if  IS_PRESENT( "REMOVE" )  then
      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
      CATALOGUE.SOURCES.OUBLIER( GET_VALUE( "SOURCE" ) );
    else
      PROCESS_SOURCE( GET_VALUE( "SOURCE" ), SYNTAX, LOAD_ONLY=> TRUE );
    end if;

  end	DO_LOAD;
	-------


			-------
  procedure		DO_BIND
  is			-------
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );						--| lot 110 : every unit the program needs must be in the
    if  not CATALOGUE.FERMETURE_A_JOUR( IDL.NOM_DE_FICHIER( GET_VALUE( "UNIT" ) ) & ".DCL" )  then			--| library and up to date, otherwise nothing is written
      ORDER_FAILURE( "BIND : " & GET_VALUE( "UNIT" ) & " NOT BOUND" );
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
    if  IS_PRESENT( "SOURCE" )  then									--| lot 114
      CATALOGUE.SOURCES.LISTER;
    elsif  STATUS_OF( "UNIT" ) = PRESENT  then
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
    DIR	:constant STRING := GET_VALUE( "DIR" );
  begin
    if  DIR'LENGTH >= SESSION_PROJECT'LENGTH  then
      ORDER_FAILURE( "TLALOC: project name too long" );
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
		 MAP=> IS_PRESENT( "MAP" ), OPTIMIZE=> IS_PRESENT( "OPTIMIZE" ), DEBUG=> IS_PRESENT( "DEBUG" ) );

  end	DO_CODE;
	-------


			---------
  function		MAIN_NAME			return STRING
  is			---------
    -- The unit given to MAKE, in upper case as the library names it ; "" if none.
  begin
    if  STATUS_OF( "UNIT" ) /= PRESENT  then
      return "";
    end if;
    declare
      NAME	: STRING( 1 .. GET_VALUE( "UNIT" )'LENGTH )	:= GET_VALUE( "UNIT" );
    begin
      for  I in NAME'RANGE  loop
	if  NAME( I ) in 'a' .. 'z'  then
	  NAME( I ) := CHARACTER'VAL( CHARACTER'POS( NAME( I ) ) - 32 );
	end if;
      end loop;
      return NAME;
    end;

  end	MAIN_NAME;
	---------


			-------
  procedure		DO_MAKE
  is			-------
    -- Lot 114. Brings the program MAIN up to date : the sources it needs, from the surveys of
    -- the catalogue, in an order which respects their dependences ; each one is compiled if
    -- one of its units is missing, comes from another text, or is obsolete. Then BIND and CODE.
    -- The need is judged just before each compilation : a specification recompiled to the
    -- same unit leaves its dependents alone. Without MAIN : every known source, no BIND.

    MAIN		:constant STRING	:= MAIN_NAME;
    CPU		:constant STRING	:= GET_VALUE( "TARGET_CPU" );
    OS		:constant STRING	:= GET_VALUE( "TARGET_OS" );
    LIST_ONLY	:constant BOOLEAN	:= IS_PRESENT( "LIST" );
    WITH_CODE	:constant BOOLEAN	:= STATUS_OF( "CODE" ) /= NEGATED;
    WITH_MAP	:constant BOOLEAN	:= IS_PRESENT( "MAP" );
    OPTIMIZED	:constant BOOLEAN	:= IS_PRESENT( "OPTIMIZE" );
    WITH_DEBUG	:constant BOOLEAN	:= IS_PRESENT( "DEBUG" );
    CHANGED	: BOOLEAN;
    COUNT		: NATURAL		:= 0;

		--------------
    procedure	OPEN_CATALOGUE
    is		--------------
    begin
      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );

    end	OPEN_CATALOGUE;
	--------------

  begin
    CATALOGUE.SOURCES.COMMENCER_CONSTRUCTION;

    loop												--| 1. the needed sources ; a text which has changed is
      OPEN_CATALOGUE;										--| surveyed again, and that may change what is needed
      if  not CATALOGUE.SOURCES.PREPARER( MAIN )  then
	ORDER_FAILURE( "MAKE : " & MAIN & " NOT MADE" );
	return;
      end if;
      CHANGED := FALSE;
      for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop
	declare
	  SOURCE	: constant STRING	:= CATALOGUE.SOURCES.A_CONSTRUIRE( I );
	begin
	  if  CATALOGUE.SOURCES.EST_MODIFIE( SOURCE )  then
	    PROCESS_SOURCE( SOURCE, SYNTAX, LOAD_ONLY=> TRUE );
	    OPEN_CATALOGUE;
	    if  CATALOGUE.SOURCES.EST_MODIFIE( SOURCE )  then						--| syntax errors, or no such file
	      ORDER_FAILURE( "MAKE : " & SOURCE & " NOT LOADED - " & MAIN & " NOT MADE" );
	      return;
	    end if;
	    CHANGED := TRUE;
	  end if;
	end;
      end loop;
      exit when  not CHANGED;
    end loop;

    if  LIST_ONLY  then										--| what MAKE would compile, as far as one can tell
      for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop						--| before compiling
	if  CATALOGUE.SOURCES.EST_A_COMPILER( CATALOGUE.SOURCES.A_CONSTRUIRE( I ) )  then
	  PUT_LINE( CATALOGUE.SOURCES.A_CONSTRUIRE( I ) & "  " & CATALOGUE.SOURCES.MOTIF );
	  COUNT := COUNT + 1;
	end if;
      end loop;
      PUT_LINE( "MAKE :" & INTEGER'IMAGE( COUNT ) & " SOURCE(S) TO COMPILE OUT OF"
		& INTEGER'IMAGE( CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE ) & " ; THEIR DEPENDENTS MAY FOLLOW" );
      return;
    end if;

    for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop						--| 2. the compilations, in order
      declare
	SOURCE	: constant STRING	:= CATALOGUE.SOURCES.A_CONSTRUIRE( I );
      begin
	OPEN_CATALOGUE;
	if  CATALOGUE.SOURCES.EST_A_COMPILER( SOURCE )  then
	  PROCESS_SOURCE( SOURCE, WRITELIB );
	  COUNT := COUNT + 1;
	  OPEN_CATALOGUE;
	  if  CATALOGUE.SOURCES.EST_A_COMPILER( SOURCE )  then						--| the catalogue is the witness
	    ORDER_FAILURE( "MAKE : " & SOURCE & " NOT COMPILED - " & MAIN & " NOT MADE" );
	    return;
	  end if;
	end if;
      end;
    end loop;
    PUT_LINE( "MAKE :" & INTEGER'IMAGE( COUNT ) & " SOURCE(S) COMPILED OUT OF"
	      & INTEGER'IMAGE( CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE ) );

    if  MAIN = ""  then										--| a library, no program
      return;
    end if;
    OPEN_CATALOGUE;											--| 3. BIND, then CODE
    if  not CATALOGUE.FERMETURE_A_JOUR( IDL.NOM_DE_FICHIER( MAIN ) & ".DCL" )  then
      ORDER_FAILURE( "MAKE : " & MAIN & " NOT BOUND" );
      return;
    end if;
    EXPANDER( MAIN, CPU, OS );
    if  WITH_CODE  then
      TARGET_CODE( CPU_NAME=> CPU, OS_NAME=> OS, UNIT_NAME=> MAIN, MAP=> WITH_MAP, OPTIMIZE=> OPTIMIZED,
		   DEBUG=> WITH_DEBUG );
    end if;

  end	DO_MAKE;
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
      ORDER_FAILURE( "TLALOC: no such verb " & GET_VALUE( "VERB" ) );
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

  while  not SESSION_ENDED  loop									--| lot 113 : the session, one order per line

    if  WITH_PROMPT  then
      PUT( "TLALOC> " );
    end if;

    begin
      GET_LINE( CMD, CMD_LENGTH );
    exception
      when END_ERROR =>										--| end of the input : end of the session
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
	  elsif VERB = "LOAD"    then DO_LOAD;
	  elsif VERB = "MAKE"    then DO_MAKE;
	  end if;
	end;

      exception											--| the order fails, the session goes on. Any other
	when CLI.COMMAND_ERROR =>									--| exception ends the session as before : its site
	  ORDER_FAILURE( "TLALOC: " & CLI.ERROR_MESSAGE );							--| must stay visible
	  CLI.COMMAND_DEFINE.SHOW_SYNTAX;
	when CATALOGUE.FORMAT_INCONNU =>								--| lot 109 : message already printed by CATALOGUE.OUVRIR
	  SESSION_FAILED := TRUE;
      end;
    end if;

  end loop;

  if  SESSION_FAILED  or else  CATALOGUE.ORDRE_REFUSE  then
    CODE_RETOUR.SORTIR_EN_ERREUR;
  end if;

exception
  when CLI.COMMAND_DEFINE.DEFINITION_ERROR =>
    PUT_LINE( "TLALOC: internal error in command definition : " & CLI.ERROR_MESSAGE );
    CODE_RETOUR.SORTIR_EN_ERREUR;

end	TLALOC;
	--==--


--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
