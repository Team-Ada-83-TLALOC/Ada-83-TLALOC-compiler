------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--	Lot 7, CODE /DEBUG.
--
--	Le fichier, au-dela de ce que donne CODE sans l'option :
--
--	  | en-tete, code, constantes | relais | chaines "fichier:ligne" |  sections de debogage | table des sections |
--	  |<------------------ charge en memoire ---------------------->|<------------ jamais chargees ------------->|
--
--	RELAIS DE LEVEE.  Un controle qui echoue saute a STANDARD.ce_raise_ (ou ne_, se_, pe_, exc_) sans dire d'ou il
--	vient.  Sous /DEBUG, le meme saut, de la meme taille, vise un relais propre a la ligne :
--
--		relais :	empile l'adresse de la chaine "essai.ada:12" ; appelle STANDARD.ce_site_
--		ce_site_ :	SA 0, EXC_SITE_disp ; BRA ce_raise_			( ecrit par EXPANDER, programme principal )
--
--	C'est un appel, dont on ne revient pas, pour que le relais, qui est a la ligne fautive, reste visible dans la pile
--	des appels quand gdb s'arrete a exc_raise_ ; EXC_RAISE remet de toute facon la pile des retours ou elle etait.
--	Le chemin normal ne coute donc rien.  Le sentinelle exc_uncaught_ imprime la chaine.
--
--	DWARF 4.  Une seule unite de compilation pour tout l'executable : la table des lignes nomme tous les sources.
--	Les noms de sous-programmes suivent le codage de GNAT (calendar__clock__2, _ada_essai), que gdb decode en
--	Ada : calendar.clock.
--
--	APPELS.  La pile des retours ne contient que des adresses de retour : dans tout sous-programme, l'adresse de
--	l'appelant est au sommet de sp.  .debug_frame le dit en une regle ; le code de niveau 0 n'a pas d'appelant.

separate ( TARGET_CODE.EMITS )
				--------
package body			DEBOGAGE
is				--------

  subtype ADRESSE		is INTEGER;									--| image sous 2**31 (controle de P2B : 2**32)

		--  relais et chaines

  GENRES			:constant			:= 5;
  TRAMPOLINES		: array ( 1 .. GENRES ) of SYMBOLS.VALUE_TYPE;					--| STANDARD.ce_raise_ ...
  ENTREES			: array ( 1 .. GENRES ) of SYMBOLS.VALUE_TYPE;					--| STANDARD.ce_site_ ...
  AVEC_RELAIS		: BOOLEAN			:= FALSE;						--| faux : programme lie par un TLALOC anterieur

  type CHAINE_CELL		is record
			  FICHIER		: NATURAL		:= 0;
			  LIGNE		: NATURAL		:= 0;
			  PLACE		: NATURAL		:= 0;					--| depuis le debut des chaines
			end record;
  CHAINES_MAX		:constant			:= 300_000;
  CHAINES			: array ( 1 .. CHAINES_MAX ) of CHAINE_CELL;
  NB_CHAINES		: NATURAL			:= 0;
  TAILLE_CHAINES		: NATURAL			:= 0;

  type RELAIS_CELL		is record
			  CHAINE		: NATURAL		:= 0;
			  GENRE		: NATURAL		:= 0;
			end record;
  RELAIS_MAX		:constant			:= 400_000;
  LES_RELAIS		: array ( 1 .. RELAIS_MAX ) of RELAIS_CELL;
  NB_RELAIS		: NATURAL			:= 0;
  DERNIER_RELAIS		: array ( 1 .. GENRES ) of NATURAL	:= ( others => 0 );				--| le dernier de chaque genre, pour le reemployer
  BASE_RELAIS		: ADRESSE			:= 0;

		--  lignes

  type LIGNE_CELL		is record
			  ADR		: ADRESSE		:= 0;
			  FICHIER		: NATURAL		:= 0;
			  LIGNE		: NATURAL		:= 0;					--| 0 : code sans ligne connue
			end record;
  LIGNES_MAX		:constant			:= 1_000_000;
  LIGNES			: array ( 1 .. LIGNES_MAX ) of LIGNE_CELL;
  NB_LIGNES		: NATURAL			:= 0;

		--  sous-programmes, dans l'ordre du texte : un sous-programme precede ceux qu'il contient

  type PROC_CELL		is record
			  NOM		: LEX.SLICE;						--| codage de GNAT
			  DEBUT, FIN	: ADRESSE		:= 0;
			  FICHIER		: NATURAL		:= 0;
			  LIGNE		: NATURAL		:= 0;
			  PRINCIPAL	: BOOLEAN		:= FALSE;
			  SANS_APPELANT	: BOOLEAN		:= FALSE;					--| enveloppe d'une tache : lancee par le noyau
			  NOM_ELF		: NATURAL		:= 0;					--| place dans .strtab
			  PORTEE		: SYMBOLS.SCOPE_ID	:= SYMBOLS.ROOT_SCOPE;			--| lot 7 bis : ses objets y sont declares,
			  NIVEAU		: NATURAL		:= 0;					--| dans le cadre FP( NIVEAU )
			  CADRE_POSE	: ADRESSE		:= 0;					--| apres ELB
			  OBJETS		: NATURAL		:= 0;					--| le premier de la liste (package OBJETS)
			  BLOC		: BOOLEAN		:= FALSE;					--| un bloc, sans nom
			end record;
  PROCS_MAX		:constant			:= 60_000;
  PROCS			: array ( 1 .. PROCS_MAX ) of PROC_CELL;
  NB_PROCS		: NATURAL			:= 0;							--| blocs compris
  NB_BLOCS		: NATURAL			:= 0;
  NB_DECRITS		: NATURAL			:= 0;							--| objets ecrits dans .debug_info
  CADRE_ATTENDU		: NATURAL			:= 0;							--| le corps dont ELB vient d'etre emis

		--  morceaux : un sous-programme interieur coupe le code de celui qui le contient

  type MORCEAU_CELL		is record
			  ADR		: ADRESSE		:= 0;
			  PROC		: NATURAL		:= 0;					--| 0 : niveau 0 (elaboration des unites) ; LEVEE
			end record;
  LEVEE			:constant			:= PROCS_MAX + 1;						--| exc_raise_ et les trampolines : pas d'ELB, mais
												--| l'adresse de l'appelant est au sommet
  MORCEAUX_MAX		:constant			:= 150_000;
  MORCEAUX		: array ( 1 .. MORCEAUX_MAX ) of MORCEAU_CELL;
  NB_MORCEAUX		: NATURAL			:= 0;

		--  corps ouverts (PRO ou bloc, jusqu'a endPRO)

  type CORPS_CELL		is record
			  PORTEE		: SYMBOLS.SCOPE_ID	:= SYMBOLS.ROOT_SCOPE;
			  PROC		: NATURAL		:= 0;					--| 0 : un bloc
			  BLOC		: NATURAL		:= 0;					--| lot 7 bis : sa place dans PROCS
			end record;
  PILE_MAX		:constant			:= 512;
  PILE			: array ( 1 .. PILE_MAX ) of CORPS_CELL;
  SOMMET			: NATURAL			:= 0;

		--  sections

  TEXTE			:constant			:= 1;
  SYMTAB			:constant			:= 2;
  STRTAB			:constant			:= 3;
  ABBREV			:constant			:= 4;
  INFO			:constant			:= 5;
  LINE			:constant			:= 6;
  FRAME			:constant			:= 7;
  SHSTRTAB		:constant			:= 8;
  PLACES, TAILLES		: array ( 1 .. 8 ) of NATURAL	:= ( others => 0 );


			-------
  procedure		COMPLET		( TABLE :STRING )
  is			-------
  begin
    FAULT( "DEBOGAGE : table pleine (" & TABLE & ')' );
  end	COMPLET;
	-------


			---
  function		ICI						return ADRESSE
  is			---
  begin
    return  ORG + TOP;
  end	ICI;
	---


			------
  function		VALEUR		( NOM :STRING )		return SYMBOLS.VALUE_TYPE				--| 0 si le symbole n'existe pas
  is			------
    use SYMBOLS;
    S	: SYMBOLS.SYM_ID	:= SYMBOLS.TRY_RESOLVE( NOM );
  begin
    if  S = SYMBOLS.NO_SYM  then
      return  0;
    end if;
    return  SYMBOLS.VALUE_OF( S );
  end	VALEUR;
	------


			---------
  procedure		COMMENCER
  is			---------
    use SYMBOLS;
  begin
    MARQUES.REVENIR;
    TRAMPOLINES( 1 ) := VALEUR( "STANDARD.ce_raise_" );	ENTREES( 1 ) := VALEUR( "STANDARD.ce_site_" );
    TRAMPOLINES( 2 ) := VALEUR( "STANDARD.ne_raise_" );	ENTREES( 2 ) := VALEUR( "STANDARD.ne_site_" );
    TRAMPOLINES( 3 ) := VALEUR( "STANDARD.se_raise_" );	ENTREES( 3 ) := VALEUR( "STANDARD.se_site_" );
    TRAMPOLINES( 4 ) := VALEUR( "STANDARD.pe_raise_" );	ENTREES( 4 ) := VALEUR( "STANDARD.pe_site_" );
    TRAMPOLINES( 5 ) := VALEUR( "STANDARD.exc_raise_" );	ENTREES( 5 ) := VALEUR( "STANDARD.exc_site_" );
    AVEC_RELAIS := ENTREES( 5 ) /= 0;

    BASE_RELAIS := INTEGER( ENTRY_PT + ASM );								--| sur 16, apres les constantes
    BASE_RELAIS := ( BASE_RELAIS + 15 ) / 16 * 16;

    NB_MORCEAUX := 1;										--| le niveau 0
    MORCEAUX( 1 ).ADR := ENTRY_PT;

  end	COMMENCER;
	---------


			--------
  function		NOM_CODE		( CHEMIN :STRING; SOUS_PROGRAMME :BOOLEAN := TRUE ) return STRING			--| STANDARD.CALENDAR.CLOCK_L2 -> calendar__clock__2
  is			--------
    R	: STRING( 1 .. 2 * CHEMIN'LENGTH + 16 );
    N	: NATURAL		:= 0;
    D, F	: NATURAL;
    L	: NATURAL		:= 0;									--| debut du suffixe _Ln du dernier composant
    NB	: NATURAL		:= 0;									--| composants gardes

		------
    procedure	METTRE	( S :STRING )
    is		------
    begin
      for  I in S'RANGE  loop
        if  S( I ) in 'A' .. 'Z'  then
	N := N + 1;  R( N ) := CHARACTER'VAL( CHARACTER'POS( S( I ) ) + 32 );
        elsif  S( I ) in 'a' .. 'z'  or else  S( I ) in '0' .. '9'  then
	N := N + 1;  R( N ) := S( I );
        elsif  S( I ) = '_'  and then  N > 0  and then  R( N ) /= '_'  then					--| "__" separe les composants : jamais dans un nom
	N := N + 1;  R( N ) := '_';
        end if;
      end loop;

    end	METTRE;
	------

  begin
    D := CHEMIN'FIRST;
    while  D <= CHEMIN'LAST  loop
      F := D;
      while  F < CHEMIN'LAST  and then  CHEMIN( F + 1 ) /= '.'  loop
        F := F + 1;
      end loop;

      if  not ( D = CHEMIN'FIRST  and then  CHEMIN( D .. F ) = "STANDARD" )  then
        L := F;											--| suffixe _Ln ?
        while  L > D  and then  CHEMIN( L ) in '0' .. '9'  loop
	L := L - 1;
        end loop;
        if  L = F  or else  L < D + 2  or else  CHEMIN( L ) /= 'L'  or else  CHEMIN( L - 1 ) /= '_'
	or else  ( not SOUS_PROGRAMME  and then  F = CHEMIN'LAST )							--| lot 7 bis : un objet peut s'appeler X_L2
        then
	L := 0;
        end if;
        if  NB > 0  then
	N := N + 2;  R( N - 1 .. N ) := "__";
        end if;
        NB := NB + 1;
        if  L = 0  then
	METTRE( CHEMIN( D .. F ) );
        else
	METTRE( CHEMIN( D .. L - 2 ) );
        end if;
        if  R( N ) = '_'  and then  ( N = 1  or else  R( N - 1 ) = '_' )  then					--| operateur, nom sans lettre
	R( N + 1 ) := 'o';  N := N + 1;
        end if;
      end if;
      D := F + 2;
    end loop;

    if  not SOUS_PROGRAMME  then
      return  R( 1 .. N );
    elsif  NB = 1  and then  ( L = 0  or else  CHEMIN( L .. CHEMIN'LAST ) = "L1" )  then				--| sous-programme de bibliotheque
      return  "_ada_" & R( 1 .. N );
    elsif  NB = 1  then										--| primitive cachee de STANDARD
      return  "standard__" & R( 1 .. N ) & "__" & CHEMIN( L + 1 .. CHEMIN'LAST );
    elsif  L /= 0  then
      return  R( 1 .. N ) & "__" & CHEMIN( L + 1 .. CHEMIN'LAST );						--| distingue les homonymes ; gdb l'efface
    end if;
    return  R( 1 .. N );

  end	NOM_CODE;
	--------


			-------------
  function		EN_MAJUSCULES	( S :STRING )		return STRING
  is			-------------
    R	: STRING( S'RANGE )	:= S;
  begin
    for  I in R'RANGE  loop
      if  R( I ) in 'a' .. 'z'  then
        R( I ) := CHARACTER'VAL( CHARACTER'POS( R( I ) ) - 32 );
      end if;
    end loop;
    return  R;
  end	EN_MAJUSCULES;
	-------------


			--------
  procedure		DECOUPER		( PROC :NATURAL )							--| un autre morceau commence ici
  is			--------
  begin
    if  MORCEAUX( NB_MORCEAUX ).ADR /= ICI  then
      if  NB_MORCEAUX = MORCEAUX_MAX  then  COMPLET( "MORCEAUX_MAX" );  end if;
      NB_MORCEAUX := NB_MORCEAUX + 1;
    end if;
    MORCEAUX( NB_MORCEAUX ).ADR  := ICI;
    MORCEAUX( NB_MORCEAUX ).PROC := PROC;

  end	DECOUPER;
	--------


			--------------
  function		PROC_ENGLOBANT					return NATURAL
  is			--------------
  begin
    for  I in reverse 1 .. SOMMET  loop
      if  PILE( I ).PROC /= 0  then
        return  PILE( I ).PROC;
      end if;
    end loop;
    return  0;
  end	PROC_ENGLOBANT;
	--------------


			-----
  procedure		NOTER		( E :IR.ELT_ID )
  is			-----
    use SYMBOLS;
    M		:constant STRING	:= LEX.IMAGE( IR.MNEMO_OF( E ) );
    PORTEE	: SYMBOLS.SCOPE_ID	:= IR.SCOPE_OF( E );
  begin
    MARQUES.SITUER( E );
    if  CADRE_ATTENDU /= 0  then
      PROCS( CADRE_ATTENDU ).CADRE_POSE := ICI;
      CADRE_ATTENDU := 0;
    end if;
											-- la ligne
    if  NB_LIGNES = 0
      or else  LIGNES( NB_LIGNES ).LIGNE /= MARQUES.LIGNE  or else  LIGNES( NB_LIGNES ).FICHIER /= MARQUES.FICHIER
    then
      if  NB_LIGNES = 0  or else  LIGNES( NB_LIGNES ).ADR /= ICI  then					--| sinon, la precedente n'a pas produit de code
        if  NB_LIGNES = LIGNES_MAX  then  COMPLET( "LIGNES_MAX" );  end if;
        NB_LIGNES := NB_LIGNES + 1;
      end if;
      LIGNES( NB_LIGNES ).ADR     := ICI;
      LIGNES( NB_LIGNES ).FICHIER := MARQUES.FICHIER;
      LIGNES( NB_LIGNES ).LIGNE   := MARQUES.LIGNE;
    end if;
    if  SOMMET = 0  and then  SYMBOLS.VALUE_TYPE( ICI ) = TRAMPOLINES( 5 )  then					-- la levee des exceptions
      DECOUPER( LEVEE );
    end if;
											-- le sous-programme
    if  M = "PRO"  then
      if  NB_PROCS = PROCS_MAX  then  COMPLET( "PROCS_MAX" );  end if;
      if  SOMMET = PILE_MAX  then  COMPLET( "PILE_MAX" );  end if;
      NB_PROCS := NB_PROCS + 1;
      declare
        CHEMIN	:constant STRING	:= SYMBOLS.CHEMIN( PORTEE );
      begin
        PROCS( NB_PROCS ).NOM       := LEX.POOL_STRING( NOM_CODE( CHEMIN ) );
        PROCS( NB_PROCS ).SANS_APPELANT := CHEMIN'LENGTH > 7  and then  CHEMIN( CHEMIN'LAST - 6 .. CHEMIN'LAST ) = "__tache";
        PROCS( NB_PROCS ).PRINCIPAL := CHEMIN = "STANDARD." & EN_MAJUSCULES( PROGRAMME ) & "_L1";
      end;
      PROCS( NB_PROCS ).FICHIER := MARQUES.FICHIER;
      PROCS( NB_PROCS ).LIGNE   := MARQUES.LIGNE;
      PROCS( NB_PROCS ).PORTEE  := PORTEE;
      SOMMET := SOMMET + 1;
      PILE( SOMMET ).PORTEE := PORTEE;
      PILE( SOMMET ).PROC   := NB_PROCS;

    elsif  M = "ELB"  then
      if  SOMMET > 0  and then  PILE( SOMMET ).PORTEE = PORTEE  and then  PILE( SOMMET ).PROC /= 0  then		--| l'entree du sous-programme
        PROCS( PILE( SOMMET ).PROC ).DEBUT  := ICI;
        PROCS( PILE( SOMMET ).PROC ).NIVEAU := INTEGER( OPV( E, 1, 0 ) );
        CADRE_ATTENDU := PILE( SOMMET ).PROC;
        DECOUPER( PILE( SOMMET ).PROC );
      else
        if  SOMMET = PILE_MAX  then  COMPLET( "PILE_MAX" );  end if;
        SOMMET := SOMMET + 1;
        PILE( SOMMET ).PORTEE := PORTEE;								--| un bloc
        PILE( SOMMET ).PROC   := 0;
        if  NB_PROCS = PROCS_MAX  then  COMPLET( "PROCS_MAX" );  end if;
        NB_BLOCS := NB_BLOCS + 1;
        NB_PROCS := NB_PROCS + 1;
        PROCS( NB_PROCS ).BLOC   := TRUE;
        PROCS( NB_PROCS ).PORTEE := PORTEE;
        PROCS( NB_PROCS ).NIVEAU := INTEGER( OPV( E, 1, 0 ) );
        PROCS( NB_PROCS ).DEBUT  := ICI;
        PILE( SOMMET ).BLOC := NB_PROCS;
      end if;

    elsif  M = "endPRO"  and then  SOMMET > 0  and then  PILE( SOMMET ).PORTEE = PORTEE  then
      if  PILE( SOMMET ).PROC /= 0  then
        PROCS( PILE( SOMMET ).PROC ).FIN := ICI;
        SOMMET := SOMMET - 1;
        DECOUPER( PROC_ENGLOBANT );
      else
        PROCS( PILE( SOMMET ).BLOC ).FIN := ICI;
        SOMMET := SOMMET - 1;
      end if;
    end if;

  end	NOTER;
	-----


			---------
  function		NOM_COURT		( F :POSITIVE )		return STRING					--| sans le repertoire
  is			---------
    S	:constant STRING	:= MARQUES.NOM_DU_FICHIER( F );
    I	: NATURAL		:= S'LAST;
  begin
    while  I >= S'FIRST  and then  S( I ) /= '/'  loop
      I := I - 1;
    end loop;
    return  S( I + 1 .. S'LAST );
  end	NOM_COURT;
	---------


			-------
  function		CONTENU		( C :POSITIVE )		return STRING					--| "fichier:ligne"
  is			-------
    L	:constant STRING	:= NATURAL'IMAGE( CHAINES( C ).LIGNE );
  begin
    return  NOM_COURT( CHAINES( C ).FICHIER ) & ':' & L( L'FIRST + 1 .. L'LAST );
  end	CONTENU;
	-------


			--------------
  function		CIBLE_DE_LEVEE	( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			--------------
    use SYMBOLS;
    GENRE	: NATURAL	:= 0;
  begin
    if  not DEBOGUER  or else  not AVEC_RELAIS  or else  MARQUES.LIGNE = 0  or else  MARQUES.RELANCE  then
      return  V;
    end if;
    for  G in 1 .. GENRES  loop
      if  TRAMPOLINES( G ) = V  then
        GENRE := G;
      end if;
    end loop;
    if  GENRE = 0  then										--| un saut ordinaire
      return  V;
    end if;

    if  NB_CHAINES = 0  or else  CHAINES( NB_CHAINES ).LIGNE /= MARQUES.LIGNE
      or else  CHAINES( NB_CHAINES ).FICHIER /= MARQUES.FICHIER
    then
      if  NB_CHAINES = CHAINES_MAX  then  COMPLET( "CHAINES_MAX" );  end if;
      NB_CHAINES := NB_CHAINES + 1;
      CHAINES( NB_CHAINES ).FICHIER := MARQUES.FICHIER;
      CHAINES( NB_CHAINES ).LIGNE   := MARQUES.LIGNE;
      CHAINES( NB_CHAINES ).PLACE   := TAILLE_CHAINES;
      TAILLE_CHAINES := TAILLE_CHAINES + ( 32 + CONTENU( NB_CHAINES )'LENGTH + 7 ) / 8 * 8;
    end if;

    if  DERNIER_RELAIS( GENRE ) = 0  or else  LES_RELAIS( DERNIER_RELAIS( GENRE ) ).CHAINE /= NB_CHAINES  then
      if  NB_RELAIS = RELAIS_MAX  then  COMPLET( "RELAIS_MAX" );  end if;
      NB_RELAIS := NB_RELAIS + 1;
      LES_RELAIS( NB_RELAIS ).CHAINE := NB_CHAINES;
      LES_RELAIS( NB_RELAIS ).GENRE  := GENRE;
      DERNIER_RELAIS( GENRE ) := NB_RELAIS;
    end if;
    return  SYMBOLS.VALUE_TYPE( BASE_RELAIS + ( DERNIER_RELAIS( GENRE ) - 1 ) * TR.RELAIS_SIZE );

  end	CIBLE_DE_LEVEE;
	--------------


  -------------------------------------------------------------------------------------------------------------------
  --			ecriture
  -------------------------------------------------------------------------------------------------------------------

			-------
  procedure		ALIGNER		( N :POSITIVE )
  is			-------
  begin
    while  TOP mod N /= 0  loop
      B( 0 );
    end loop;
  end	ALIGNER;
	-------


			----
  procedure		ULEB		( V :NATURAL )							--| entier non signe, 7 bits par octet
  is			----
    U	: NATURAL		:= V;
  begin
    while  U >= 128  loop
      B( U mod 128 + 128 );
      U := U / 128;
    end loop;
    B( U );
  end	ULEB;
	----


			----
  procedure		SLEB		( V :INTEGER )							--| entier signe, 7 bits par octet
  is			----
    U	: INTEGER		:= V;
    R	: INTEGER;
  begin
    loop
      R := U mod 128;
      U := ( U - R ) / 128;
      if  ( U = 0  and then  R < 64 )  or else  ( U = -1  and then  R >= 64 )  then
        B( R );
        return;
      end if;
      B( R + 128 );
    end loop;
  end	SLEB;
	----


			--------
  procedure		CHAINE_C		( S :STRING )
  is			--------
  begin
    for  I in S'RANGE  loop
      B( CHARACTER'POS( S( I ) ) );
    end loop;
    B( 0 );
  end	CHAINE_C;
	--------


			--------
  procedure		CORRIGER		( PLACE :NATURAL; V :INTEGER; OCTETS :POSITIVE )				--| champ deja ecrit, valeur positive
  is			--------
    U	: INTEGER		:= V;
  begin
    for  I in 0 .. OCTETS - 1  loop
      BIN( PLACE + I ) := U mod 256;
      U := U / 256;
    end loop;
  end	CORRIGER;
	--------


			------
  procedure		OUVRIR		( SECTION, ALIGNEMENT :POSITIVE )
  is			------
  begin
    ALIGNER( ALIGNEMENT );
    PLACES( SECTION ) := TOP;
  end	OUVRIR;
	------


			------
  procedure		FERMER		( SECTION :POSITIVE )
  is			------
  begin
    TAILLES( SECTION ) := TOP - PLACES( SECTION );
  end	FERMER;
	------


			-----------------
  procedure		ECRIRE_LES_RELAIS								--| et leurs chaines, des doublets STRING comme ceux de STR
  is			-----------------
    BASE_CHAINES	: ADRESSE;
    P		: ADRESSE;
  begin
    while  ICI < BASE_RELAIS  loop
      B( TR.PAD_BYTE );
    end loop;
    BASE_CHAINES := ( BASE_RELAIS + NB_RELAIS * TR.RELAIS_SIZE + 7 ) / 8 * 8;

    for  I in 1 .. NB_RELAIS  loop
      RELAIS( SYMBOLS.VALUE_TYPE( BASE_CHAINES + CHAINES( LES_RELAIS( I ).CHAINE ).PLACE ), ENTREES( LES_RELAIS( I ).GENRE ) );
      if  ICI /= BASE_RELAIS + I * TR.RELAIS_SIZE  then
        FAULT( "DEBOGAGE : taille de relais /= RELAIS_SIZE" );
      end if;
    end loop;
    ALIGNER( 8 );

    for  C in 1 .. NB_CHAINES  loop
      P := ICI;
      if  P /= BASE_CHAINES + CHAINES( C ).PLACE  then
        FAULT( "DEBOGAGE : chaine de site deplacee" );
      end if;
      declare
        S	:constant STRING	:= CONTENU( C );
      begin
        Q64( SYMBOLS.VALUE_TYPE( P + 32 ) );								--| data_ptr
        Q64( SYMBOLS.VALUE_TYPE( P + 16 ) );								--| info_ptr
        D32( 8 * S'LENGTH );  D32( 8 );  D32( 1 );  D32( S'LENGTH );						--| SIZ, COMP_SIZ, FST_1, LST_1
        for  I in S'RANGE  loop
	B( CHARACTER'POS( S( I ) ) );
        end loop;
      end;
      ALIGNER( 8 );
    end loop;

    CORRIGER( 16#60#, TOP - 16#78#, 8 );								--| p_filesz et p_memsz : relais et chaines sont charges
    CORRIGER( 16#68#, TOP - 16#78# + INTEGER( TR.MEMSZ_RESERVE ), 8 );

  end	ECRIRE_LES_RELAIS;
	-----------------


			---------------
  procedure		ECRIRE_SYMBOLES								--| .strtab, puis .symtab
  is			---------------
    NIVEAU_0, LES_SITES, LA_LEVEE	: NATURAL;
    NOM, FIN		: NATURAL;
  begin
    OUVRIR( STRTAB, 1 );
    B( 0 );
    NIVEAU_0 := TOP - PLACES( STRTAB );
    CHAINE_C( "elaboration" );
    LES_SITES := TOP - PLACES( STRTAB );
    CHAINE_C( "exception_sites" );
    LA_LEVEE := TOP - PLACES( STRTAB );
    CHAINE_C( "exc_raise_" );										--| gdb : break exc_raise_ arrete a toute exception
    for  I in 1 .. NB_PROCS  loop
      if  not PROCS( I ).BLOC  then
        PROCS( I ).NOM_ELF := TOP - PLACES( STRTAB );
        CHAINE_C( LEX.IMAGE( PROCS( I ).NOM ) );
      end if;
    end loop;
    FERMER( STRTAB );

    OUVRIR( SYMTAB, 8 );
    for  I in 1 .. 24  loop
      B( 0 );											--| symbole nul
    end loop;
    for  I in 1 .. NB_MORCEAUX + 1  loop
      if  I <= NB_MORCEAUX  then
        if  I < NB_MORCEAUX  then  FIN := MORCEAUX( I + 1 ).ADR;  else  FIN := INTEGER( ENTRY_PT + ASM );  end if;
        if  MORCEAUX( I ).PROC = 0  then
	NOM := NIVEAU_0;
        elsif  MORCEAUX( I ).PROC = LEVEE  then
	NOM := LA_LEVEE;
        else
	NOM := PROCS( MORCEAUX( I ).PROC ).NOM_ELF;
        end if;
        D32( NOM );
        B( 2 );  B( 0 );  W16( TEXTE );								--| STB_LOCAL, STT_FUNC
        Q64( SYMBOLS.VALUE_TYPE( MORCEAUX( I ).ADR ) );
        Q64( SYMBOLS.VALUE_TYPE( FIN - MORCEAUX( I ).ADR ) );
      elsif  NB_RELAIS > 0  then
        D32( LES_SITES );
        B( 2 );  B( 0 );  W16( TEXTE );
        Q64( SYMBOLS.VALUE_TYPE( BASE_RELAIS ) );
        Q64( SYMBOLS.VALUE_TYPE( NB_RELAIS * TR.RELAIS_SIZE ) );
      end if;
    end loop;
    FERMER( SYMTAB );

  end	ECRIRE_SYMBOLES;
	---------------


			-------------
  procedure		ECRIRE_LIGNES									--| .debug_line, DWARF 4
  is			-------------
    EN_TETE	: NATURAL;
    ADR		: ADRESSE;										--| etat de la machine a lignes
    FICHIER	: NATURAL;
    LIGNE		: INTEGER;
    OUVERTE	: BOOLEAN		:= FALSE;

		---------------
    procedure	COMMENCER_SUITE	( A :ADRESSE )
    is		---------------
    begin
      B( 0 );  B( 9 );  B( 2 );  Q64( SYMBOLS.VALUE_TYPE( A ) );						--| DW_LNE_set_address
      ADR     := A;
      FICHIER := 1;
      LIGNE   := 1;
      OUVERTE := TRUE;

    end	COMMENCER_SUITE;
	---------------

		------
    procedure	ENTREE		( A :ADRESSE; F, L :NATURAL )
    is		------
    begin
      if  A /= ADR  then
        B( 2 );  ULEB( A - ADR );									--| DW_LNS_advance_pc
        ADR := A;
      end if;
      if  F /= FICHIER  then
        B( 4 );  ULEB( F );										--| DW_LNS_set_file
        FICHIER := F;
      end if;
      if  L /= LIGNE  then
        B( 3 );  SLEB( L - LIGNE );									--| DW_LNS_advance_line
        LIGNE := L;
      end if;
      B( 1 );											--| DW_LNS_copy

    end	ENTREE;
	------

		-----------
    procedure	FINIR_SUITE	( A :ADRESSE )
    is		-----------
    begin
      B( 2 );  ULEB( A - ADR );
      B( 0 );  B( 1 );  B( 1 );									--| DW_LNE_end_sequence
      OUVERTE := FALSE;

    end	FINIR_SUITE;
	-----------

  begin
    OUVRIR( LINE, 1 );
    D32( 0 );											--| longueur, corrigee a la fin
    W16( 4 );
    D32( 0 );											--| longueur de l'en-tete, idem
    EN_TETE := TOP;
    B( 1 );  B( 1 );  B( 1 );									--| instruction minimale, operations par instruction,
    B( 16#FB# );  B( 14 );  B( 13 );									--| is_stmt ; line_base -5, line_range, opcode_base
    B( 0 );  B( 1 );  B( 1 );  B( 1 );  B( 1 );  B( 0 );  B( 0 );  B( 0 );  B( 1 );  B( 0 );  B( 0 );  B( 1 );
    B( 0 );											--| pas de repertoires : les noms portent leur chemin
    for  F in 1 .. MARQUES.NOMBRE_DE_FICHIERS  loop
      CHAINE_C( MARQUES.NOM_DU_FICHIER( F ) );
      B( 0 );  B( 0 );  B( 0 );									--| repertoire, date, taille
    end loop;
    B( 0 );
    CORRIGER( EN_TETE - 4, TOP - EN_TETE, 4 );

    if  NB_LIGNES > 0  then
      for  I in 1 .. NB_LIGNES  loop									--| un code sans ligne coupe la suite
        if  LIGNES( I ).LIGNE /= 0  then
	if  not OUVERTE  then
	  COMMENCER_SUITE( LIGNES( I ).ADR );
	end if;
	ENTREE( LIGNES( I ).ADR, LIGNES( I ).FICHIER, LIGNES( I ).LIGNE );
        elsif  OUVERTE  then
	FINIR_SUITE( LIGNES( I ).ADR );
        end if;
      end loop;
      if  OUVERTE  then
        FINIR_SUITE( INTEGER( ENTRY_PT + ASM ) );
      end if;
    end if;
    if  NB_RELAIS > 0  then										--| un relais est a la ligne dont il vient
      COMMENCER_SUITE( BASE_RELAIS );
      for  I in 1 .. NB_RELAIS  loop
        ENTREE( BASE_RELAIS + ( I - 1 ) * TR.RELAIS_SIZE,
	      CHAINES( LES_RELAIS( I ).CHAINE ).FICHIER, CHAINES( LES_RELAIS( I ).CHAINE ).LIGNE );
      end loop;
      FINIR_SUITE( BASE_RELAIS + NB_RELAIS * TR.RELAIS_SIZE );
    end if;
    FERMER( LINE );
    CORRIGER( PLACES( LINE ), TAILLES( LINE ) - 4, 4 );

  end	ECRIRE_LIGNES;
	-------------


			------
  package			OBJETS
  is			------

    --| Lot 7 bis : les variables, les parametres et leurs types (;@V et ;@T des .FINC).

    procedure PREPARER;										--| quel objet est a quel corps
    procedure ABREVIATIONS;										--| a la suite de celles de ECRIRE_INFO
    procedure ECRIRE_LES_TYPES;
    procedure ECRIRE_LES_GLOBAUX;									--| ceux des paquetages de bibliotheque
    procedure ECRIRE_LES_OBJETS	( CORPS :POSITIVE );							--| rang dans PROCS
    procedure REGLE_DE_PILE	( NIVEAU :NATURAL );							--| .debug_frame, pour un corps de ce niveau
    BLOC_LEXICAL	:constant		:= 29;								--| abreviation

	------
  end	OBJETS;
	------

  package body OBJETS is separate;									--| target_code-emits-debogage-objets.adb


			-----------
  procedure		ECRIRE_INFO									--| .debug_abbrev et .debug_info, DWARF 4
  is			-----------

    PILE_FIN	: array ( 1 .. PILE_MAX ) of ADRESSE;							--| fin des sous-programmes ouverts
    N		: NATURAL		:= 0;
    FICHIER_PRINCIPAL	: NATURAL		:= 0;

		------
    procedure	ABREGE	( CODE, ETIQUETTE :POSITIVE; ENFANTS :BOOLEAN )
    is		------
    begin
      ULEB( CODE );  ULEB( ETIQUETTE );
      if  ENFANTS  then  B( 1 );  else  B( 0 );  end if;

    end	ABREGE;
	------

  begin
    OUVRIR( ABBREV, 1 );
    ABREGE( 1, 16#11#, TRUE );									--| compile_unit
      B( 16#25# );  B( 16#08# );									--|   producer	string
      B( 16#13# );  B( 16#0B# );									--|   language	data1
      B( 16#03# );  B( 16#08# );									--|   name		string
      B( 16#10# );  B( 16#17# );									--|   stmt_list	sec_offset
      B( 16#11# );  B( 16#01# );									--|   low_pc	addr
      B( 16#12# );  B( 16#06# );									--|   high_pc	data4 (longueur)
      B( 0 );  B( 0 );
    for  CODE in 2 .. 5  loop										--| subprogram : 2, 3 sans et avec enfants ;
      ABREGE( CODE, 16#2E#, ENFANTS => CODE mod 2 = 1 );							--| 4, 5 de meme, principal
      B( 16#03# );  B( 16#08# );									--|   name		string
      B( 16#3A# );  B( 16#0F# );									--|   decl_file	udata
      B( 16#3B# );  B( 16#0F# );									--|   decl_line	udata
      B( 16#11# );  B( 16#01# );									--|   low_pc	addr
      B( 16#12# );  B( 16#06# );									--|   high_pc	data4
      if  CODE >= 4  then
        B( 16#6A# );  B( 16#19# );									--|   main_subprogram	flag_present
      end if;
      B( 0 );  B( 0 );
    end loop;
    OBJETS.ABREVIATIONS;
    B( 0 );
    FERMER( ABBREV );
    OBJETS.PREPARER;

    for  I in 1 .. NB_PROCS  loop
      if  PROCS( I ).PRINCIPAL  then
        FICHIER_PRINCIPAL := PROCS( I ).FICHIER;
      end if;
    end loop;

    OUVRIR( INFO, 1 );
    D32( 0 );											--| longueur, corrigee a la fin
    W16( 4 );  D32( 0 );  B( 8 );									--| version, .debug_abbrev, taille d'adresse
    ULEB( 1 );
    CHAINE_C( "TLALOC Ada 83" );
    B( 3 );											--| DW_LANG_Ada83
    if  FICHIER_PRINCIPAL /= 0  then
      CHAINE_C( MARQUES.NOM_DU_FICHIER( FICHIER_PRINCIPAL ) );
    else
      CHAINE_C( PROGRAMME );
    end if;
    D32( 0 );											--| .debug_line
    Q64( ENTRY_PT );
    D32( BASE_RELAIS + NB_RELAIS * TR.RELAIS_SIZE - ENTRY_PT );
    OBJETS.ECRIRE_LES_TYPES;
    OBJETS.ECRIRE_LES_GLOBAUX;

    for  I in 1 .. NB_PROCS  loop
      while  N > 0  and then  PILE_FIN( N ) <= PROCS( I ).DEBUT  loop
        B( 0 );											--| fin des enfants
        N := N - 1;
      end loop;
      declare
        ENFANTS	:constant BOOLEAN	:= PROCS( I ).BLOC  or else  PROCS( I ).OBJETS /= 0
				   or else  ( I < NB_PROCS  and then  PROCS( I + 1 ).DEBUT < PROCS( I ).FIN );
        CODE	: POSITIVE	:= 2;
      begin
        if  PROCS( I ).PRINCIPAL  then  CODE := 4;  end if;
        if  ENFANTS  then
	CODE := CODE + 1;
	N := N + 1;
	PILE_FIN( N ) := PROCS( I ).FIN;
        end if;
        if  PROCS( I ).BLOC  then
	ULEB( OBJETS.BLOC_LEXICAL );
        else
	ULEB( CODE );
	CHAINE_C( LEX.IMAGE( PROCS( I ).NOM ) );
	ULEB( PROCS( I ).FICHIER );
	ULEB( PROCS( I ).LIGNE );
        end if;
        Q64( SYMBOLS.VALUE_TYPE( PROCS( I ).DEBUT ) );
        D32( PROCS( I ).FIN - PROCS( I ).DEBUT );
        OBJETS.ECRIRE_LES_OBJETS( I );
      end;
    end loop;
    for  I in 0 .. N  loop
      B( 0 );											--| enfants encore ouverts, puis ceux de l'unite
    end loop;
    FERMER( INFO );
    CORRIGER( PLACES( INFO ), TAILLES( INFO ) - 4, 4 );

  end	ECRIRE_INFO;
	-----------


			-------------
  procedure		ECRIRE_CADRES									--| .debug_frame : retrouver l'appelant
  is			-------------
    SP, RETOUR	: NATURAL;									--| numeros DWARF des registres
    DEBUT		: NATURAL;

		-----
    procedure	CADRE	( ADR, LONGUEUR :INTEGER; PREMIER :BOOLEAN; PROC :NATURAL := 0 )
    is		-----
      AVANCE	: NATURAL;
    begin
      if  LONGUEUR = 0  then
        return;
      end if;
      DEBUT := TOP;
      D32( 0 );
      D32( 0 );											--| le CIE, en tete de section
      Q64( SYMBOLS.VALUE_TYPE( ADR ) );
      Q64( SYMBOLS.VALUE_TYPE( LONGUEUR ) );
      if  PREMIER  then
        B( 7 );  ULEB( RETOUR );									--| DW_CFA_undefined : pas d'appelant
      elsif  PROC /= 0  and then  PROC /= LEVEE  then							--| lot 7 bis : la pile de donnees de l'appelant,
        AVANCE := 0;										--| une fois le cadre en place
        if  ADR = PROCS( PROC ).DEBUT  then
	AVANCE := PROCS( PROC ).CADRE_POSE - ADR;
        end if;
        if  AVANCE < LONGUEUR  then
	if  AVANCE > 0  then
	  B( 4 );  D32( AVANCE );									--| DW_CFA_advance_loc4
	end if;
	OBJETS.REGLE_DE_PILE( PROCS( PROC ).NIVEAU );
        end if;
      end if;
      while  ( TOP - DEBUT - 4 ) mod 8 /= 0  loop
        B( 0 );
      end loop;
      CORRIGER( DEBUT, TOP - DEBUT - 4, 4 );

    end	CADRE;
	-----

		-------------
    function	SANS_APPELANT	( PROC :NATURAL )		return BOOLEAN
    is		-------------
    begin
      return  PROC = 0  or else  ( PROC /= LEVEE  and then  PROCS( PROC ).SANS_APPELANT );
    end	SANS_APPELANT;
	-------------

  begin
    case  TARGET_CPU  is
      when X86_64  => SP := 7;	RETOUR := 16;
      when ARM64   => SP := 31;	RETOUR := 30;
      when RISCV64 => SP := 2;	RETOUR := 1;
      when ARMV6   => SP := 13;	RETOUR := 14;								--| lot 8 : pour memoire, /DEBUG y est refuse
    end case;

    OUVRIR( FRAME, 8 );
    DEBUT := TOP;
    D32( 0 );
    D32( -1 );											--| un CIE
    B( 1 );  B( 0 );										--| version, pas d'augmentation
    ULEB( 1 );  SLEB( -8 );  B( RETOUR );								--| facteurs de code et de donnees, adresse de retour
    B( 16#0C# );  ULEB( SP );  ULEB( TR.CALL_FRAME );							--| DW_CFA_def_cfa : sp + CALL_FRAME
    B( 16#80# + RETOUR );  ULEB( TR.CALL_FRAME / 8 );							--| DW_CFA_offset : le retour est a sp
    while  ( TOP - DEBUT - 4 ) mod 8 /= 0  loop
      B( 0 );											--| DW_CFA_nop
    end loop;
    CORRIGER( DEBUT, TOP - DEBUT - 4, 4 );

    for  I in 1 .. NB_MORCEAUX  loop
      if  I < NB_MORCEAUX  then
        CADRE( MORCEAUX( I ).ADR, MORCEAUX( I + 1 ).ADR - MORCEAUX( I ).ADR, SANS_APPELANT( MORCEAUX( I ).PROC ),
	       MORCEAUX( I ).PROC );
      else
        CADRE( MORCEAUX( I ).ADR, INTEGER( ENTRY_PT + ASM ) - MORCEAUX( I ).ADR, SANS_APPELANT( MORCEAUX( I ).PROC ),
	       MORCEAUX( I ).PROC );
      end if;
    end loop;
    CADRE( BASE_RELAIS, NB_RELAIS * TR.RELAIS_SIZE, FALSE );
    FERMER( FRAME );

  end	ECRIRE_CADRES;
	-------------


			-------------------
  procedure		ECRIRE_LES_SECTIONS								--| .shstrtab et la table des sections
  is			-------------------
    TABLE	: NATURAL;
    NOMS	: array ( 1 .. 8 ) of NATURAL;

		---
    procedure	NOM	( SECTION :POSITIVE; S :STRING )
    is		---
    begin
      NOMS( SECTION ) := TOP - PLACES( SHSTRTAB );
      CHAINE_C( S );
    end	NOM;
	---

		-------
    procedure	DECRIRE	( SECTION, GENRE :POSITIVE; DRAPEAUX, ADR, LIEN, INFO, ALIGNEMENT, ELEMENT :NATURAL := 0 )
    is		-------
    begin
      D32( NOMS( SECTION ) );  D32( GENRE );
      Q64( SYMBOLS.VALUE_TYPE( DRAPEAUX ) );  Q64( SYMBOLS.VALUE_TYPE( ADR ) );
      Q64( SYMBOLS.VALUE_TYPE( PLACES( SECTION ) ) );  Q64( SYMBOLS.VALUE_TYPE( TAILLES( SECTION ) ) );
      D32( LIEN );  D32( INFO );
      Q64( SYMBOLS.VALUE_TYPE( ALIGNEMENT ) );  Q64( SYMBOLS.VALUE_TYPE( ELEMENT ) );

    end	DECRIRE;
	-------

  begin
    OUVRIR( SHSTRTAB, 1 );
    B( 0 );
    NOM( TEXTE, ".text" );	NOM( SYMTAB, ".symtab" );	NOM( STRTAB, ".strtab" );	NOM( ABBREV, ".debug_abbrev" );
    NOM( INFO, ".debug_info" );	NOM( LINE, ".debug_line" );	NOM( FRAME, ".debug_frame" );	NOM( SHSTRTAB, ".shstrtab" );
    FERMER( SHSTRTAB );

    ALIGNER( 8 );
    TABLE := TOP;
    for  I in 1 .. 64  loop
      B( 0 );											--| section nulle
    end loop;
    DECRIRE( TEXTE,    1, DRAPEAUX=> 7, ADR=> ENTRY_PT, ALIGNEMENT=> 8 );					--| PROGBITS, WRITE + ALLOC + EXECINSTR
    DECRIRE( SYMTAB,   2, LIEN=> STRTAB, INFO=> TAILLES( SYMTAB ) / 24, ALIGNEMENT=> 8, ELEMENT=> 24 );
    DECRIRE( STRTAB,   3, ALIGNEMENT=> 1 );
    DECRIRE( ABBREV,   1, ALIGNEMENT=> 1 );
    DECRIRE( INFO,     1, ALIGNEMENT=> 1 );
    DECRIRE( LINE,     1, ALIGNEMENT=> 1 );
    DECRIRE( FRAME,    1, ALIGNEMENT=> 8 );
    DECRIRE( SHSTRTAB, 3, ALIGNEMENT=> 1 );

    CORRIGER( 16#28#, TABLE, 8 );									--| e_shoff
    CORRIGER( 16#3A#, 64, 2 );									--| e_shentsize
    CORRIGER( 16#3C#, 9, 2 );										--| e_shnum
    CORRIGER( 16#3E#, SHSTRTAB, 2 );									--| e_shstrndx

  end	ECRIRE_LES_SECTIONS;
	-------------------


			--------
  procedure		TERMINER
  is			--------
  begin
    ECRIRE_LES_RELAIS;
    PLACES( TEXTE )  := 16#78#;
    TAILLES( TEXTE ) := TOP - 16#78#;
    ECRIRE_SYMBOLES;
    ECRIRE_LIGNES;
    ECRIRE_INFO;
    ECRIRE_CADRES;
    ECRIRE_LES_SECTIONS;

    NEW_LINE;
    PUT_LINE( "DEBUG :" & NATURAL'IMAGE( NB_PROCS - NB_BLOCS ) & " subprograms," & NATURAL'IMAGE( NB_DECRITS ) & " objects," & NATURAL'IMAGE( NB_LIGNES ) & " line entries,"
	    & NATURAL'IMAGE( MARQUES.NOMBRE_DE_FICHIERS ) & " source files," & NATURAL'IMAGE( NB_RELAIS ) & " exception sites" );

  end	TERMINER;
	--------


	--------
end	DEBOGAGE;
	--------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
