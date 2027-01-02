------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--	Lot 7 bis, CODE /DEBUG : les objets et leurs types, pour .debug_info.  Les .FINC les decrivent
--	(EXPANDER.SYMBOLIQUE, ou est la liste des lignes ;@V et ;@T) ; MARQUES a garde ces lignes, avec leur portee.
--
--	OU EST UN OBJET.  A FP( n ) + deplacement, n etant le niveau du sous-programme, ou du bloc, qui le declare.
--	FP( n ) est dans le display : c'est le cadre le plus recent de ce niveau.  Dans un appelant choisi par up, il peut
--	etre plus ancien (recursivite).  [ FP( n ) ] est la valeur que le display avait avant ce cadre (LINK) : on remonte
--	donc cette chaine jusqu'au premier cadre qui ne depasse pas le sommet de la pile de donnees de l'appelant choisi.
--	Le cadre d'une autre tache, au-dela de la limite de la pile (mot 16 du display), n'est pas depasse.
--
--	TABLEAUX.  Le type porte la lecture des bornes (DW_AT_data_location, bornes en expression) : gdb montre donc les
--	bornes de chaque objet, meme d'un type non contraint.
--
--	NOMS.  Codage de GNAT, comme les sous-programmes : vp__couleur est VP.COULEUR.

separate ( TARGET_CODE.EMITS.DEBOGAGE )
				------
package body			OBJETS
is				------

  use SYMBOLS;

		--  abreviations ; 1 a 5 sont celles de ECRIRE_INFO

  A_BASE			:constant	:= 6;
  A_ENUM			:constant	:= 7;
  A_LITTERAL		:constant	:= 8;
  A_FIXE			:constant	:= 9;
  A_SMALL			:constant	:= 10;
  A_ACCES			:constant	:= 11;
  A_ACCES_NU		:constant	:= 12;
  A_RECORD		:constant	:= 13;
  A_COMPOSANT		:constant	:= 14;
  A_COMPOSANT_BITS		:constant	:= 15;
  A_COMPOSANT_EXPR		:constant	:= 16;
  A_PARTIE		:constant	:= 17;
  A_VARIANTE_AUTRES		:constant	:= 18;
  A_VARIANTE		:constant	:= 19;
  A_VARIANTE_LISTE		:constant	:= 20;
  A_TABLEAU		:constant	:= 21;								--| sans nom ; + 1 nomme ; + 2 donnees ailleurs
  A_INDICE		:constant	:= 25;
  A_INDICE_EXPR		:constant	:= 26;
  A_VARIABLE		:constant	:= 27;
  A_PARAMETRE		:constant	:= 28;
  A_BLOC			:constant	:= 29;

		--  types, dans l'ordre des .FINC

  type ETAT_TYPE		is ( INCONNU, EXAMINE, BON, MAUVAIS );

  type TYPE_CELL		is record
			  LECTURE		: NATURAL;						--| le .FINC ou son numero a un sens
			  NUMERO		: NATURAL;
			  TEXTE		: NATURAL;						--| rang de sa ligne ;@T dans MARQUES
			  TITULAIRE	: NATURAL;						--| le meme type, deja decrit par une autre unite
			  ETAT		: ETAT_TYPE;
			  PLACE		: NATURAL;						--| dans l'unite de .debug_info ; 0 : pas encore ecrit
			  SUITE		: NATURAL;						--| chaine de PAR_NUMERO
			  HOMONYME	: NATURAL;						--| chaine de PAR_NOM
			end record;
  TYPES_MAX		:constant			:= 200_000;
  TYPES			: array ( 1 .. TYPES_MAX ) of TYPE_CELL;
  NB_TYPES		: NATURAL			:= 0;

  MODULE			:constant			:= 16_384;
  PAR_NUMERO, PAR_NOM	: array ( NATURAL range 0 .. MODULE - 1 ) of NATURAL;

		--  objets

  type OBJET_CELL		is record
			  TEXTE		: NATURAL;
			  TYPE_OBJET	: NATURAL;						--| rang dans TYPES
			  SUIVANT		: NATURAL;						--| du meme corps
			end record;
  OBJETS_MAX		:constant			:= 300_000;
  LES_OBJETS		: array ( 1 .. OBJETS_MAX ) of OBJET_CELL;
  NB_OBJETS		: NATURAL			:= 0;
  DE_BIBLIOTHEQUE		: NATURAL			:= 0;						--| le premier objet de niveau 0

  CORPS_DE		: array ( SYMBOLS.SCOPE_ID ) of NATURAL;					--| sous-programme ou bloc de cette portee, ou 0

		--  references vers un type pas encore ecrit

  type RENVOI_CELL		is record
			  PLACE		: NATURAL;
			  CIBLE		: NATURAL;
			end record;
  RENVOIS_MAX		:constant			:= 300_000;
  RENVOIS			: array ( 1 .. RENVOIS_MAX ) of RENVOI_CELL;
  NB_RENVOIS		: NATURAL			:= 0;

		--  lecture d'une ligne, mot a mot

  LIGNE_MAX		:constant			:= 2_000;
  LIGNE			: STRING( 1 .. LIGNE_MAX );
  LONG			: NATURAL			:= 0;
  POS			: POSITIVE		:= 1;

		--  une expression DWARF en preparation

  EXPR			: array ( 1 .. 250 ) of INTEGER;
  NB_EXPR			: NATURAL			:= 0;


			----
  procedure		LIRE		( T :POSITIVE )							--| la ligne de rang T, sans son genre
  is			----
    S	:constant STRING	:= MARQUES.SYMBOLE( T );
  begin
    LONG := S'LENGTH;
    LIGNE( 1 .. LONG ) := S;
    POS := 2;
  end	LIRE;
	----


		---
  function	MOT						return STRING					--| "" en fin de ligne
  is		---
    D	: POSITIVE;
  begin
    while  POS <= LONG  and then  LIGNE( POS ) = ' '  loop
      POS := POS + 1;
    end loop;
    D := POS;
    while  POS <= LONG  and then  LIGNE( POS ) /= ' '  loop
      POS := POS + 1;
    end loop;
    declare
      R	:constant STRING( 1 .. POS - D )	:= LIGNE( D .. POS - 1 );
    begin
      return  R;
    end;
  end	MOT;
	---


		------
  function	NOMBRE						return INTEGER
  is		------
  begin
    return  INTEGER'VALUE( MOT );
  end	NOMBRE;
	------


		------------
  function	RESTE_UN_MOT				return BOOLEAN
  is		------------
  begin
    while  POS <= LONG  and then  LIGNE( POS ) = ' '  loop
      POS := POS + 1;
    end loop;
    return  POS <= LONG;
  end	RESTE_UN_MOT;
	------------


		-----
  function	GENRE		( T :NATURAL )		return CHARACTER					--| de la ligne de rang T ; ' ' apres la derniere
  is		-----
  begin
    if  T > MARQUES.NOMBRE_DE_SYMBOLES  then
      return  ' ';
    end if;
    declare
      S	:constant STRING	:= MARQUES.SYMBOLE( T );
    begin
      return  S( S'FIRST );
    end;
  end	GENRE;
	-----


		-------
  function	CASE_DE		( S :STRING )		return NATURAL
  is		-------
    H	: NATURAL		:= 0;
  begin
    for  I in S'RANGE  loop
      H := ( H * 31 + CHARACTER'POS( S( I ) ) ) mod MODULE;
    end loop;
    return  H;
  end	CASE_DE;
	-------


			------
  function		TROUVE		( LECTURE, NUMERO :NATURAL )		return NATURAL				--| rang dans TYPES du titulaire, ou 0
  is			------
    T	: NATURAL;
  begin
    if  NUMERO = 0  then
      return  0;
    end if;
    T := PAR_NUMERO( ( LECTURE * 97 + NUMERO ) mod MODULE );
    while  T /= 0  loop
      if  TYPES( T ).NUMERO = NUMERO  and then  TYPES( T ).LECTURE = LECTURE  then
        return  TYPES( T ).TITULAIRE;
      end if;
      T := TYPES( T ).SUITE;
    end loop;
    return  0;

  end	TROUVE;
	------


			------
  procedure		RANGER		( TEXTE :POSITIVE )							--| un nouveau type
  is			------
    T, H, A	: NATURAL;
  begin
    if  NB_TYPES = TYPES_MAX  then  COMPLET( "TYPES_MAX" );  end if;
    NB_TYPES := NB_TYPES + 1;
    T := NB_TYPES;
    LIRE( TEXTE );
    TYPES( T ).LECTURE   := MARQUES.LECTURE_DU_SYMBOLE( TEXTE );
    TYPES( T ).NUMERO    := NOMBRE;
    TYPES( T ).TEXTE     := TEXTE;
    TYPES( T ).TITULAIRE := T;
    TYPES( T ).ETAT      := INCONNU;
    TYPES( T ).PLACE     := 0;
    TYPES( T ).HOMONYME  := 0;
    H := ( TYPES( T ).LECTURE * 97 + TYPES( T ).NUMERO ) mod MODULE;
    TYPES( T ).SUITE := PAR_NUMERO( H );
    PAR_NUMERO( H ) := T;

    if  LIGNE( LONG ) /= '-'  then									--| un type nomme n'est ecrit qu'une fois : tout ce
      declare											--| qui suit le numero l'identifie
        CLE	:constant STRING	:= LIGNE( POS .. LONG );
      begin
        H := CASE_DE( CLE );
        A := PAR_NOM( H );
        while  A /= 0  loop
	LIRE( TYPES( A ).TEXTE );
	if  NOMBRE > 0  and then  LIGNE( POS .. LONG ) = CLE  then
	  TYPES( T ).TITULAIRE := A;
	  return;
	end if;
	A := TYPES( A ).HOMONYME;
        end loop;
        TYPES( T ).HOMONYME := PAR_NOM( H );
        PAR_NOM( H ) := T;
      end;
    end if;

  end	RANGER;
	------


			----------
  procedure		RATTACHER		( TEXTE :POSITIVE )							--| un objet a son corps
  is			----------
    PORTEE	: SYMBOLS.SCOPE_ID	:= MARQUES.PORTEE_DU_SYMBOLE( TEXTE );
    CORPS	: NATURAL;
  begin
    while  PORTEE /= SYMBOLS.ROOT_SCOPE  and then  CORPS_DE( PORTEE ) = 0  loop					--| a travers les paquetages
      PORTEE := SYMBOLS.ENGLOBANTE( PORTEE );
    end loop;
    CORPS := CORPS_DE( PORTEE );

    if  NB_OBJETS = OBJETS_MAX  then  COMPLET( "OBJETS_MAX" );  end if;
    NB_OBJETS := NB_OBJETS + 1;
    LIRE( TEXTE );
    LES_OBJETS( NB_OBJETS ).TEXTE := TEXTE;
    if  MOT = ""  then
      return;
    end if;
    LES_OBJETS( NB_OBJETS ).TYPE_OBJET := TROUVE( MARQUES.LECTURE_DU_SYMBOLE( TEXTE ), NOMBRE );
    if  CORPS = 0  then
      LES_OBJETS( NB_OBJETS ).SUIVANT := DE_BIBLIOTHEQUE;
      DE_BIBLIOTHEQUE := NB_OBJETS;
    else
      LES_OBJETS( NB_OBJETS ).SUIVANT := PROCS( CORPS ).OBJETS;
      PROCS( CORPS ).OBJETS := NB_OBJETS;
    end if;

  end	RATTACHER;
	----------


			--------
  procedure		PREPARER
  is			--------
  begin
    PAR_NUMERO := ( others => 0 );
    PAR_NOM    := ( others => 0 );
    for  T in 1 .. MARQUES.NOMBRE_DE_SYMBOLES  loop
      if  GENRE( T ) = 'T'  then
        RANGER( T );
      end if;
    end loop;

    for  S in SYMBOLS.ROOT_SCOPE .. SYMBOLS.SCOPE_ID( SYMBOLS.SCOPE_COUNT )  loop
      CORPS_DE( S ) := 0;
    end loop;
    for  I in 1 .. NB_PROCS  loop
      CORPS_DE( PROCS( I ).PORTEE ) := I;
    end loop;
    for  T in reverse 1 .. MARQUES.NOMBRE_DE_SYMBOLES  loop							--| les listes sont alors dans l'ordre du texte
      if  GENRE( T ) = 'V'  then
        RATTACHER( T );
      end if;
    end loop;

  end	PREPARER;
	--------


			------------
  procedure		ABREVIATIONS
  is			------------

    NAME		:constant	:= 16#03#;
    BYTE_SIZE	:constant	:= 16#0B#;
    ENCODING	:constant	:= 16#3E#;
    DW_TYPE	:constant	:= 16#49#;
    LOCATION	:constant	:= 16#02#;
    F_STRING	:constant	:= 16#08#;
    F_DATA1	:constant	:= 16#0B#;
    F_DATA4	:constant	:= 16#06#;
    F_ADDR	:constant	:= 16#01#;
    F_UDATA	:constant	:= 16#0F#;
    F_SDATA	:constant	:= 16#0D#;
    F_REF4	:constant	:= 16#13#;
    F_EXPR	:constant	:= 16#18#;
    F_BLOCK1	:constant	:= 16#0A#;

		-------
    procedure	ABREGER	( CODE, ETIQUETTE :POSITIVE; ENFANTS :BOOLEAN := FALSE )
    is		-------
    begin
      ULEB( CODE );  ULEB( ETIQUETTE );
      B( BOOLEAN'POS( ENFANTS ) );
    end	ABREGER;
	-------

		--------
    procedure	ATTRIBUT	( NOM, FORME :NATURAL )
    is		--------
    begin
      ULEB( NOM );  ULEB( FORME );
    end	ATTRIBUT;
	--------

		---
    procedure	FIN
    is		---
    begin
      B( 0 );  B( 0 );
    end	FIN;
	---

  begin
    ABREGER( A_BASE, 16#24# );										--| base_type
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_DATA1 );  ATTRIBUT( ENCODING, F_DATA1 );  FIN;
    ABREGER( A_ENUM, 16#04#, ENFANTS => TRUE );								--| enumeration_type
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_DATA1 );  FIN;
    ABREGER( A_LITTERAL, 16#28# );									--| enumerator ; const_value
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( 16#1C#, F_UDATA );  FIN;
    ABREGER( A_FIXE, 16#24# );										--| base_type ; small
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_DATA1 );  ATTRIBUT( ENCODING, F_DATA1 );
      ATTRIBUT( 16#5D#, F_REF4 );  FIN;
    ABREGER( A_SMALL, 16#27# );										--| constant ; GNU_numerator, GNU_denominator
      ATTRIBUT( 16#2303#, F_UDATA );  ATTRIBUT( 16#2304#, F_UDATA );  FIN;
    ABREGER( A_ACCES, 16#0F# );										--| pointer_type
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_DATA1 );  ATTRIBUT( DW_TYPE, F_REF4 );  FIN;
    ABREGER( A_ACCES_NU, 16#0F# );
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_DATA1 );  FIN;
    ABREGER( A_RECORD, 16#13#, ENFANTS => TRUE );								--| structure_type
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( BYTE_SIZE, F_UDATA );  FIN;
    ABREGER( A_COMPOSANT, 16#0D# );									--| member ; data_member_location
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( 16#38#, F_UDATA );  FIN;
    ABREGER( A_COMPOSANT_BITS, 16#0D# );									--| bit_size, data_bit_offset
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( 16#0D#, F_UDATA );  ATTRIBUT( 16#6B#, F_UDATA );  FIN;
    ABREGER( A_COMPOSANT_EXPR, 16#0D# );
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( 16#38#, F_EXPR );  FIN;
    ABREGER( A_PARTIE, 16#33#, ENFANTS => TRUE );								--| variant_part ; discr
      ATTRIBUT( 16#15#, F_REF4 );  FIN;
    ABREGER( A_VARIANTE_AUTRES, 16#19#, ENFANTS => TRUE );							--| variant : others
      FIN;
    ABREGER( A_VARIANTE, 16#19#, ENFANTS => TRUE );							--| discr_value
      ATTRIBUT( 16#16#, F_SDATA );  FIN;
    ABREGER( A_VARIANTE_LISTE, 16#19#, ENFANTS => TRUE );							--| discr_list
      ATTRIBUT( 16#3D#, F_BLOCK1 );  FIN;
    for  I in 0 .. 3  loop
      ABREGER( A_TABLEAU + I, 16#01#, ENFANTS => TRUE );							--| array_type ; ordering : par lignes
        if  I mod 2 = 1  then  ATTRIBUT( NAME, F_STRING );  end if;
        ATTRIBUT( DW_TYPE, F_REF4 );
        if  I >= 2  then  ATTRIBUT( 16#50#, F_EXPR );  end if;							--|   data_location
        FIN;
    end loop;
    ABREGER( A_INDICE, 16#21# );										--| subrange_type ; lower_bound, upper_bound
      ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( 16#22#, F_SDATA );  ATTRIBUT( 16#2F#, F_SDATA );  FIN;
    ABREGER( A_INDICE_EXPR, 16#21# );
      ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( 16#22#, F_EXPR );  ATTRIBUT( 16#2F#, F_EXPR );  FIN;
    ABREGER( A_VARIABLE, 16#34# );									--| variable ; decl_file, decl_line
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( 16#3A#, F_UDATA );  ATTRIBUT( 16#3B#, F_UDATA );
      ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( LOCATION, F_EXPR );  FIN;
    ABREGER( A_PARAMETRE, 16#05# );									--| formal_parameter
      ATTRIBUT( NAME, F_STRING );  ATTRIBUT( 16#3A#, F_UDATA );  ATTRIBUT( 16#3B#, F_UDATA );
      ATTRIBUT( DW_TYPE, F_REF4 );  ATTRIBUT( LOCATION, F_EXPR );  FIN;
    ABREGER( A_BLOC, 16#0B#, ENFANTS => TRUE );								--| lexical_block ; low_pc, high_pc (longueur)
      ATTRIBUT( 16#11#, F_ADDR );  ATTRIBUT( 16#12#, F_DATA4 );  FIN;

  end	ABREVIATIONS;
	------------


  -------------------------------------------------------------------------------------------------------------------
  --			expressions
  -------------------------------------------------------------------------------------------------------------------

			--
  procedure		OP		( OCTET :NATURAL )
  is			--
  begin
    NB_EXPR := NB_EXPR + 1;
    EXPR( NB_EXPR ) := OCTET;
  end	OP;
	--


			----
  procedure		OP_U		( OCTET, V :NATURAL )							--| operation a operande ULEB
  is			----
    U	: NATURAL		:= V;
  begin
    OP( OCTET );
    while  U >= 128  loop
      OP( U mod 128 + 128 );
      U := U / 128;
    end loop;
    OP( U );
  end	OP_U;
	----


			-------
  procedure		OP_BASE		( REGISTRE, V :NATURAL )							--| DW_OP_breg : registre + V (operande SLEB)
  is			-------
    U	: NATURAL		:= V;
  begin
    OP( 16#70# + REGISTRE );
    while  U >= 64  loop
      OP( U mod 128 + 128 );
      U := U / 128;
    end loop;
    OP( U );
  end	OP_BASE;
	-------


			-----------
  procedure		ECRIRE_EXPR
  is			-----------
  begin
    ULEB( NB_EXPR );
    for  I in 1 .. NB_EXPR  loop
      B( EXPR( I ) );
    end loop;
    NB_EXPR := 0;
  end	ECRIRE_EXPR;
	-----------


			--------
  procedure		CADRE_DE		( NIVEAU :NATURAL )							--| empile FP( NIVEAU ) de l'appelant choisi
  is			--------
    DISPLAY, PILE	: NATURAL;
  begin
    case  TARGET_CPU  is
      when X86_64  => DISPLAY := 15;	PILE := 6;
      when ARM64   => DISPLAY := 28;	PILE := 29;
      when RISCV64 => DISPLAY := 9;	PILE := 8;
      when ARMV6   => DISPLAY := 10;	PILE := 11;								--| lot 8
    end case;
    OP_BASE( DISPLAY, 8 * NIVEAU );  OP( 16#06# );								--| deref
    if  NIVEAU > 0  then
      OP( 16#12# );  OP_BASE( PILE, 0 );  OP( 16#2B# );							--| A : dup ; > sommet de la pile de donnees ?
      OP( 16#14# );  OP_BASE( DISPLAY, 128 );  OP( 16#06# );  OP( 16#2C# );					--| over ; <= limite de cette pile ?
      OP( 16#1A# );										--| and
      OP( 16#28# );  OP( 3 );  OP( 0 );									--| bra B
      OP( 16#2F# );  OP( 4 );  OP( 0 );									--| skip C
      OP( 16#06# );										--| B : deref, le cadre precedent de ce niveau
      OP( 16#2F# );  OP( 256 - 21 );  OP( 255 );								--| skip A ; C :
    end if;

  end	CADRE_DE;
	--------


			-------------
  procedure		REGLE_DE_PILE	( NIVEAU :NATURAL )							--| le sommet de la pile de donnees chez l'appelant
  is			-------------
  begin
    CADRE_DE( NIVEAU );
    OP( 16#38# );  OP( 16#1C# );									--| lit8, minus : sous la sauvegarde du display
    B( 16#16# );											--| DW_CFA_val_expression
    case  TARGET_CPU  is
      when X86_64  => ULEB( 6 );
      when ARM64   => ULEB( 29 );
      when RISCV64 => ULEB( 8 );
      when ARMV6   => ULEB( 11 );									--| lot 8
    end case;
    ECRIRE_EXPR;

  end	REGLE_DE_PILE;
	-------------


  -------------------------------------------------------------------------------------------------------------------
  --			types
  -------------------------------------------------------------------------------------------------------------------

			------
  procedure		RENVOI		( CIBLE :POSITIVE )							--| DW_FORM_ref4
  is			------
  begin
    if  TYPES( CIBLE ).PLACE = 0  then
      if  NB_RENVOIS = RENVOIS_MAX  then  COMPLET( "RENVOIS_MAX" );  end if;
      NB_RENVOIS := NB_RENVOIS + 1;
      RENVOIS( NB_RENVOIS ).PLACE := TOP;
      RENVOIS( NB_RENVOIS ).CIBLE := CIBLE;
    end if;
    D32( TYPES( CIBLE ).PLACE );

  end	RENVOI;
	------


		---------
  function	VALEUR_DE		( SYMBOLE :STRING )		return INTEGER					--| chemin complet ; -1 : inconnu
  is		---------
    S	:constant SYMBOLS.SYM_ID	:= SYMBOLS.TRY_RESOLVE( SYMBOLE );
  begin
    if  S = SYMBOLS.NO_SYM  or else  not SYMBOLS.VALUE_IS_SET( S )  then
      return  -1;
    end if;
    return  INTEGER( SYMBOLS.VALUE_OF( S ) );
  end	VALEUR_DE;
	---------


			-------
  function		VALABLE		( T :NATURAL )		return BOOLEAN					--| ce type peut-il etre ecrit ?
  is			-------
    TEXTE	: POSITIVE;
    R	: BOOLEAN		:= TRUE;
  begin
    if  T = 0  then
      return  FALSE;
    end if;
    if  TYPES( T ).ETAT = BON  or else  TYPES( T ).ETAT = EXAMINE  then
      return  TRUE;
    elsif  TYPES( T ).ETAT = MAUVAIS  then
      return  FALSE;
    end if;

    TYPES( T ).ETAT := EXAMINE;
    TEXTE := TYPES( T ).TEXTE;
    LIRE( TEXTE );
    if  NOMBRE > 0  then
      declare
        G	:constant STRING	:= MOT;
      begin
        if  G = "R"  then
	R := VALEUR_DE( MOT & ".size" ) >= 0;								--| sinon, declare dans du code jamais atteint
        elsif  G = "A"  then
	if  MOT = "R"  and then  NOMBRE > 0  then
	  R := VALEUR_DE( MOT ) >= 0;
	end if;
	while  R  and then  ( GENRE( TEXTE + 1 ) = 'A'  or else  GENRE( TEXTE + 1 ) = 'I' )  loop			--| element, indices
	  TEXTE := TEXTE + 1;
	  LIRE( TEXTE );
	  R := VALABLE( TROUVE( MARQUES.LECTURE_DU_SYMBOLE( TEXTE ), NOMBRE ) );
	end loop;
        end if;
      end;
    end if;
    if  R  then  TYPES( T ).ETAT := BON;  else  TYPES( T ).ETAT := MAUVAIS;  end if;
    return  R;

  end	VALABLE;
	-------


			----------
  procedure		ECRIRE_NOM	( CHEMIN :STRING )
  is			----------
  begin
    CHAINE_C( NOM_CODE( CHEMIN, SOUS_PROGRAMME => FALSE ) );
  end	ECRIRE_NOM;
	----------


			--------------------
  procedure		ECRIRE_LES_LITTERAUX	( REGION :STRING; TEXTE :POSITIVE )
  is			--------------------
    T	: POSITIVE	:= TEXTE;
    N	: NATURAL		:= 0;

		-----------
    procedure	UN_LITTERAL	( S :STRING )
    is		-----------
      HEXA	:constant STRING	:= "0123456789abcdef";
      C	: NATURAL;
    begin
      ULEB( A_LITTERAL );
      if  S( S'FIRST ) = '''  then									--| litteral caractere : Qc, minuscule ou chiffre ;
        C := INTEGER'VALUE( S( S'FIRST + 1 .. S'LAST ) );							--| QUhh, les autres
        if  CHARACTER'VAL( C ) in 'a' .. 'z'  or else  CHARACTER'VAL( C ) in '0' .. '9'  then
	CHAINE_C( "Q" & CHARACTER'VAL( C ) );
        else
	CHAINE_C( "QU" & HEXA( C / 16 + 1 ) & HEXA( C mod 16 + 1 ) );
        end if;
      else
        ECRIRE_NOM( REGION & S );
      end if;
      ULEB( N );
      N := N + 1;

    end	UN_LITTERAL;
	-----------

  begin
    while  GENRE( T ) = 'E'  loop
      LIRE( T );
      while  RESTE_UN_MOT  loop
        UN_LITTERAL( MOT );
      end loop;
      T := T + 1;
    end loop;
    B( 0 );

  end	ECRIRE_LES_LITTERAUX;
	--------------------


			---------------------
  procedure		ECRIRE_LES_COMPOSANTS	( CHEMIN :STRING; TEXTE :POSITIVE )
  is			---------------------
    LECTURE	:constant NATURAL	:= MARQUES.LECTURE_DU_SYMBOLE( TEXTE );
    T		: POSITIVE	:= TEXTE;
    CIBLE		: NATURAL;
    OFS		: INTEGER;

    type ECRIT_CELL	is record
		  TEXTE		: POSITIVE	:= 1;						--| la ligne d'un composant deja ecrit, pour le retrouver
		  PLACE		: NATURAL		:= 0;						--| s'il gouverne une partie variante
		end record;
    ECRITS	: array ( 1 .. 256 ) of ECRIT_CELL;
    NB_ECRITS	: NATURAL		:= 0;

    PROFONDEUR_MAX	:constant		:= 32;
    PLATE, EN_COURS	: array ( 1 .. PROFONDEUR_MAX ) of BOOLEAN	:= ( others => FALSE );			--| partie sans discriminant connu : ses variantes
    SIGNE		: array ( 1 .. PROFONDEUR_MAX ) of BOOLEAN	:= ( others => FALSE );			--| sont a la suite ; une variante est ouverte
    P		: NATURAL		:= 0;									--| parties variantes ouvertes

		------------
    procedure	UN_COMPOSANT
    is		------------
      NOUVEAU	: ECRIT_CELL;
    begin
      LIRE( T );
      CIBLE := TROUVE( LECTURE, NOMBRE );
      if  not VALABLE( CIBLE )  then
        return;
      end if;
      LIRE( T );
      if  NOMBRE < 0  then
        return;
      end if;
      NOUVEAU.TEXTE := T;
      NOUVEAU.PLACE := TOP - PLACES( INFO );
      declare
        FORME	:constant STRING	:= MOT;
        NOM	:constant STRING	:= MOT;
      begin
        if  FORME = "B"  then
	OFS := NOMBRE;
	ULEB( A_COMPOSANT_BITS );  ECRIRE_NOM( NOM );  RENVOI( CIBLE );
	ULEB( NOMBRE );  ULEB( OFS );
        else
	OFS := VALEUR_DE( CHEMIN & '.' & NOM );
	if  OFS < 0  then
	  return;
	end if;
	if  FORME = "D"  then									--| a objet + [ descripteur ]
	  ULEB( A_COMPOSANT_EXPR );  ECRIRE_NOM( NOM );  RENVOI( CIBLE );
	  OP( 16#12# );  OP_U( 16#23#, OFS );  OP_U( 16#94#, 4 );  OP( 16#22# );				--| dup, plus_uconst, deref_size 4, plus
	  ECRIRE_EXPR;
	else
	  ULEB( A_COMPOSANT );  ECRIRE_NOM( NOM );  RENVOI( CIBLE );  ULEB( OFS );
	end if;
        end if;
      end;
      if  NB_ECRITS < ECRITS'LAST  then
        NB_ECRITS := NB_ECRITS + 1;
        ECRITS( NB_ECRITS ) := NOUVEAU;
      end if;

    end	UN_COMPOSANT;
	------------

		-----------------
    procedure	OUVRIR_UNE_PARTIE
    is		-----------------
      PLACE	: NATURAL		:= 0;
      TYPE_D	: NATURAL		:= 0;
    begin
      P := P + 1;
      LIRE( T );
      declare
        NOM	:constant STRING	:= MOT;
      begin
        for  I in 1 .. NB_ECRITS  loop
	LIRE( ECRITS( I ).TEXTE );
	CIBLE := TROUVE( LECTURE, NOMBRE );
	if  MOT /= ""  and then  MOT = NOM  then
	  PLACE  := ECRITS( I ).PLACE;
	  TYPE_D := CIBLE;
	end if;
        end loop;
      end;
      EN_COURS( P ) := FALSE;
      PLATE( P ) := PLACE = 0;
      if  PLACE /= 0  then
        ULEB( A_PARTIE );  D32( PLACE );
        LIRE( TYPES( TYPE_D ).TEXTE );
        if  NOMBRE > 0  and then  MOT = "I"  and then  MOT /= ""  then
	SIGNE( P ) := MOT = "S";
        else
	SIGNE( P ) := FALSE;
        end if;
      end if;

    end	OUVRIR_UNE_PARTIE;
	-----------------

		-------------------
    procedure	FERMER_UNE_VARIANTE
    is		-------------------
    begin
      if  EN_COURS( P )  and then  not PLATE( P )  then
        B( 0 );
      end if;
      EN_COURS( P ) := FALSE;
    end	FERMER_UNE_VARIANTE;
	-------------------

		-------------------
    procedure	OUVRIR_UNE_VARIANTE
    is		-------------------
      N		: NATURAL		:= 0;								--| bornes lues
      BAS, HAUT	: INTEGER		:= 0;
      PLACE	: NATURAL;

		------
      procedure	METTRE	( V :INTEGER )
      is		------
      begin
        if  SIGNE( P )  then  SLEB( V );  else  ULEB( V );  end if;
      end	METTRE;
	------

    begin
      FERMER_UNE_VARIANTE;
      EN_COURS( P ) := TRUE;
      if  PLATE( P )  then
        return;
      end if;
      LIRE( T );
      while  RESTE_UN_MOT  loop
        BAS  := NOMBRE;
        HAUT := NOMBRE;
        N := N + 1;
      end loop;

      if  N = 0  then
        ULEB( A_VARIANTE_AUTRES );
      elsif  N = 1  and then  BAS = HAUT  then
        ULEB( A_VARIANTE );  SLEB( BAS );
      else
        ULEB( A_VARIANTE_LISTE );
        PLACE := TOP;
        B( 0 );											--| longueur, sur un octet
        LIRE( T );
        while  RESTE_UN_MOT  loop
	BAS  := NOMBRE;
	HAUT := NOMBRE;
	if  TOP - PLACE < 240  then
	  if  BAS = HAUT  then
	    B( 0 );  METTRE( BAS );								--| DW_DSC_label
	  else
	    B( 1 );  METTRE( BAS );  METTRE( HAUT );							--| DW_DSC_range
	  end if;
	end if;
        end loop;
        CORRIGER( PLACE, TOP - PLACE - 1, 1 );
      end if;

    end	OUVRIR_UNE_VARIANTE;
	-------------------

  begin
    loop
      case  GENRE( T )  is
      when 'C'	=> UN_COMPOSANT;
      when '('	=> OUVRIR_UNE_PARTIE;
      when '|'	=> OUVRIR_UNE_VARIANTE;
      when ')'	=> FERMER_UNE_VARIANTE;
		   if  not PLATE( P )  then
		     B( 0 );
		   end if;
		   P := P - 1;
      when others	=> exit;
      end case;
      T := T + 1;
    end loop;
    B( 0 );

  end	ECRIRE_LES_COMPOSANTS;
	---------------------


			-----------------
  procedure		ECRIRE_UN_TABLEAU	( T :POSITIVE )							--| la ligne est lue jusqu'au genre
  is			-----------------
    FORME		:constant STRING	:= MOT;
    DIMS		:constant NATURAL	:= NOMBRE;
    TEXTE		: POSITIVE	:= TYPES( T ).TEXTE;
    LECTURE	:constant NATURAL	:= TYPES( T ).LECTURE;
    BAS, HAUT	: array ( 1 .. 32 ) of INTEGER	:= ( others => 0 );
    OFS		: NATURAL		:= 0;									--| forme R : place du descripteur
    CODE		: POSITIVE	:= A_TABLEAU;

		-----
    procedure	BORNE	( DEPLACEMENT :NATURAL )							--| un mot de l'information du tableau
    is		-----
    begin
      OP( 16#96# );										--| nop : sans lui, gdb reconnait le doublet de GNAT,
      OP( 16#97# );										--| et perd les bornes dont le type d'indice n'a pas
      if  FORME = "D"  then										--| 4 octets ; push_object_address
        OP_U( 16#23#, 8 );  OP( 16#06# );								--| plus_uconst, deref : info_ptr
      elsif  FORME = "H"  then
        OP( 16#08# );  OP( ( 4 + 12 * DIMS + 7 ) / 8 * 8 );  OP( 16#1C# );					--| const1u, minus : l'en-tete
      end if;
      OP_U( 16#23#, DEPLACEMENT );
      OP_U( 16#94#, 4 );										--| deref_size 4, puis extension du signe
      OP( 16#08# );  OP( 32 );  OP( 16#24# );
      OP( 16#08# );  OP( 32 );  OP( 16#26# );
      ECRIRE_EXPR;

    end	BORNE;
	-----

  begin
    if  FORME = "S"  then
      for  I in 1 .. DIMS  loop
        BAS( I )  := NOMBRE;
        HAUT( I ) := NOMBRE;
      end loop;
    elsif  FORME = "R"  then
      OFS := VALEUR_DE( MOT );
    end if;

    if  FORME = "D"  or else  FORME = "R"  then
      CODE := CODE + 2;
    end if;
    declare
      NOM	:constant STRING	:= MOT;
    begin
      if  NOM /= "-"  and then  FORME = "D"  then								--| les autres formes sont celles d'un composant, d'un
        ULEB( CODE + 1 );  ECRIRE_NOM( NOM );								--| designe : gdb ne doit trouver le nom qu'une fois
      else
        ULEB( CODE );
      end if;
    end;

    TEXTE := TEXTE + 1;
    LIRE( TEXTE );
    RENVOI( TROUVE( LECTURE, NOMBRE ) );
    if  FORME = "D"  then
      OP( 16#97# );  OP( 16#06# );									--| data_ptr
      ECRIRE_EXPR;
    elsif  FORME = "R"  then										--| objet + deplacement range apres les bornes
      OP( 16#97# );  OP( 16#12# );  OP_U( 16#23#, 4 + 12 * DIMS );  OP_U( 16#94#, 4 );  OP( 16#22# );
      OP_U( 16#10#, OFS );  OP( 16#1C# );								--| constu, minus : le descripteur est a OFS
      ECRIRE_EXPR;
    end if;

    for  K in 1 .. DIMS  loop
      TEXTE := TEXTE + 1;
      LIRE( TEXTE );
      if  FORME = "S"  then
        ULEB( A_INDICE );  RENVOI( TROUVE( LECTURE, NOMBRE ) );
        SLEB( BAS( K ) );  SLEB( HAUT( K ) );
      else
        ULEB( A_INDICE_EXPR );  RENVOI( TROUVE( LECTURE, NOMBRE ) );
        BORNE( 8 + 12 * ( DIMS - K ) );									--| la derniere dimension est la premiere rangee
        BORNE( 12 + 12 * ( DIMS - K ) );
      end if;
    end loop;
    B( 0 );

  end	ECRIRE_UN_TABLEAU;
	-----------------


			--------------
  procedure		ECRIRE_UN_TYPE	( T :POSITIVE )
  is			--------------
    TEXTE		:constant POSITIVE	:= TYPES( T ).TEXTE;
    CIBLE		: NATURAL;
    TAILLE	: INTEGER;
    G		: CHARACTER;

		---------
    procedure	NUMERIQUE	( ENCODAGE :NATURAL )
    is		---------
    begin
      TYPES( T ).PLACE := TOP - PLACES( INFO );
      ULEB( A_BASE );  ECRIRE_NOM( MOT );  B( TAILLE );  B( ENCODAGE );
    end	NUMERIQUE;
	---------

  begin
    LIRE( TEXTE );
    if  NOMBRE = 0  then
      return;
    end if;

    declare
      S	:constant STRING	:= MOT;
    begin
      G := S( S'FIRST );
    end;

    case  G  is
    when 'I' =>
      TAILLE := NOMBRE;
      if  MOT = "U"  then  NUMERIQUE( 7 );  else  NUMERIQUE( 5 );  end if;					--| DW_ATE_unsigned, signed
    when 'B' =>
      TAILLE := 1;
      NUMERIQUE( 2 );										--| boolean
    when 'C' =>
      TAILLE := 1;
      NUMERIQUE( 8 );										--| unsigned_char
    when 'F' =>
      TAILLE := NOMBRE;
      NUMERIQUE( 4 );										--| float

    when 'X' =>
      TAILLE := NOMBRE;
      declare
        SMALL	:constant NATURAL	:= TOP - PLACES( INFO );
        NUM, DEN	: INTEGER;
      begin
        NUM := NOMBRE;
        DEN := NOMBRE;
        ULEB( A_SMALL );  ULEB( NUM );  ULEB( DEN );
        TYPES( T ).PLACE := TOP - PLACES( INFO );
        ULEB( A_FIXE );  ECRIRE_NOM( MOT );  B( TAILLE );  B( 16#0D# );  D32( SMALL );				--| signed_fixed
      exception
        when CONSTRAINT_ERROR | NUMERIC_ERROR =>								--| small trop fin pour un entier : sa valeur brute
	LIRE( TEXTE );
	for  I in 1 .. 5  loop
	  if  MOT = ""  then  exit;  end if;
	end loop;
	NUMERIQUE( 5 );
      end;

    when 'E' =>
      TAILLE := NOMBRE;
      TYPES( T ).PLACE := TOP - PLACES( INFO );
      declare
        NOM	:constant STRING	:= MOT;
        P		: NATURAL		:= NOM'LAST;
      begin
        ULEB( A_ENUM );  ECRIRE_NOM( NOM );  B( TAILLE );
        while  P >= NOM'FIRST  and then  NOM( P ) /= '.'  loop						--| un litteral est declare la ou l'est son type
	P := P - 1;
        end loop;
        ECRIRE_LES_LITTERAUX( NOM( NOM'FIRST .. P ), TEXTE + 1 );
      end;

    when 'P' =>
      LIRE( TEXTE + 1 );
      CIBLE := TROUVE( TYPES( T ).LECTURE, NOMBRE );
      if  not VALABLE( CIBLE )  then
        CIBLE := 0;
      end if;
      LIRE( TEXTE );
      TYPES( T ).PLACE := TOP - PLACES( INFO );
      if  NOMBRE > 0  and then  MOT = "P"  then
        if  CIBLE = 0  then
	ULEB( A_ACCES_NU );  ECRIRE_NOM( MOT );  B( 8 );
        else
	ULEB( A_ACCES );  ECRIRE_NOM( MOT );  B( 8 );  RENVOI( CIBLE );
        end if;
      end if;

    when 'R' =>
      TYPES( T ).PLACE := TOP - PLACES( INFO );
      declare
        CHEMIN	:constant STRING	:= MOT;
      begin
        ULEB( A_RECORD );  ECRIRE_NOM( MOT );  ULEB( VALEUR_DE( CHEMIN & ".size" ) );
        ECRIRE_LES_COMPOSANTS( CHEMIN, TEXTE + 1 );
      end;

    when 'A' =>
      TYPES( T ).PLACE := TOP - PLACES( INFO );
      ECRIRE_UN_TABLEAU( T );

    when others =>
      FAULT( "DEBOGAGE.OBJETS : description de type inconnue " & LIGNE( 1 .. LONG ) );
    end case;

  end	ECRIRE_UN_TYPE;
	--------------


			----------------
  procedure		ECRIRE_LES_TYPES
  is			----------------
  begin
    SYMBOLS.USE_SCOPE( SYMBOLS.ROOT_SCOPE );
    for  T in 1 .. NB_TYPES  loop
      if  TYPES( T ).TITULAIRE = T  and then  VALABLE( T )  then
        ECRIRE_UN_TYPE( T );
      end if;
    end loop;
    for  I in 1 .. NB_RENVOIS  loop
      CORRIGER( RENVOIS( I ).PLACE, TYPES( RENVOIS( I ).CIBLE ).PLACE, 4 );
    end loop;

  end	ECRIRE_LES_TYPES;
	----------------


  -------------------------------------------------------------------------------------------------------------------
  --			objets
  -------------------------------------------------------------------------------------------------------------------

		---------
  function	PAQUETAGE		( PORTEE :SYMBOLS.SCOPE_ID )	return STRING					--| ceux qui separent l'objet de son corps, "P.Q."
  is		---------
  begin
    if  PORTEE = SYMBOLS.ROOT_SCOPE  or else  CORPS_DE( PORTEE ) /= 0  then
      return  "";
    end if;
    return  PAQUETAGE( SYMBOLS.ENGLOBANTE( PORTEE ) ) & SYMBOLS.NOM_SIMPLE( PORTEE ) & '.';
  end	PAQUETAGE;
	---------


			------------
  procedure		ECRIRE_OBJET	( O :POSITIVE; NIVEAU :NATURAL )
  is			------------
    TEXTE		:constant POSITIVE		:= LES_OBJETS( O ).TEXTE;
    PORTEE	:constant SYMBOLS.SCOPE_ID	:= MARQUES.PORTEE_DU_SYMBOLE( TEXTE );
    CIBLE		:constant NATURAL		:= LES_OBJETS( O ).TYPE_OBJET;
    S		: SYMBOLS.SYM_ID;
    V		: SYMBOLS.VALUE_TYPE;
  begin
    if  not VALABLE( CIBLE )  then
      return;
    end if;
    LIRE( TEXTE );
    declare
      FORME	:constant STRING	:= MOT;
      NUMERO	:constant STRING	:= MOT;
      SYMBOLE	:constant STRING	:= MOT;
      NOM		:constant STRING	:= MOT;
    begin
      S := SYMBOLS.CHERCHER( PORTEE, SYMBOLE );
      if  S = SYMBOLS.NO_SYM  then									--| objet sans place : constante repliee, code jamais
        return;											--| atteint
      end if;
      V := SYMBOLS.VALUE_OF( S );
      if  FORME = "T"  then
        S := SYMBOLS.CHERCHER( PORTEE, NOM & "__u" );							--| le doublet doit en etre un
        if  S = SYMBOLS.NO_SYM  or else  SYMBOLS.VALUE_OF( S ) /= V + 8  then
	return;
        end if;
      end if;

      if  FORME( 1 ) in 'a' .. 'z'  then
        ULEB( A_PARAMETRE );
      else
        ULEB( A_VARIABLE );
      end if;
      ECRIRE_NOM( PAQUETAGE( PORTEE ) & NOM );
      ULEB( MARQUES.FICHIER_DU_SYMBOLE( TEXTE ) );
      ULEB( MARQUES.LIGNE_DU_SYMBOLE( TEXTE ) );
      D32( TYPES( CIBLE ).PLACE );

      CADRE_DE( NIVEAU );
      if  FORME( 1 ) in 'a' .. 'z'  then
        OP_U( 16#10#, INTEGER( V ) );  OP( 16#1C# );							--| constu, minus
      else
        OP_U( 16#23#, INTEGER( V ) );									--| plus_uconst
      end if;
      case  FORME( 1 )  is
      when 'I' | 'i' | 't' =>
        OP( 16#06# );
      when 'r' =>
        OP( 16#06# );  OP( 16#06# );
      when others =>
        null;
      end case;
      ECRIRE_EXPR;
      NB_DECRITS := NB_DECRITS + 1;
    end;

  end	ECRIRE_OBJET;
	------------


			------------
  procedure		ECRIRE_LISTE	( PREMIER, NIVEAU :NATURAL )
  is			------------
    O	: NATURAL		:= PREMIER;
  begin
    while  O /= 0  loop
      ECRIRE_OBJET( O, NIVEAU );
      O := LES_OBJETS( O ).SUIVANT;
    end loop;
  end	ECRIRE_LISTE;
	------------


			------------------
  procedure		ECRIRE_LES_GLOBAUX
  is			------------------
  begin
    ECRIRE_LISTE( DE_BIBLIOTHEQUE, 0 );
  end	ECRIRE_LES_GLOBAUX;
	------------------


			-----------------
  procedure		ECRIRE_LES_OBJETS	( CORPS :POSITIVE )
  is			-----------------
  begin
    ECRIRE_LISTE( PROCS( CORPS ).OBJETS, PROCS( CORPS ).NIVEAU );
  end	ECRIRE_LES_OBJETS;
	-----------------


	------
end	OBJETS;
	------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
