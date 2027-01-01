------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

		--------------------------------------------------------------------------------
		--	O P T I M I S E U R   x 8 6 - 6 4   ( CODE /OPTIMIZE, MAKE /OPTIMIZE )
		--
		--	La forme ordinaire de chaque instruction LLIR depile ses operandes en
		--	memoire et y empile son resultat. Ici, dans une suite d'instructions sans
		--	etiquette ni appel (un bloc de base) :
		--
		--	1. le sommet de pile reste dans rax quand l'instruction suivante sait l'y
		--	   prendre ;
		--	2. l'adresse du dernier cadre designe, FP( lvl ), reste dans r10 ;
		--	3. un litteral de 32 bits devient l'operande immediat de l'instruction qui
		--	   le consomme : LI 5 ; ADD	donne	add rax, 5
		--	4. une comparaison suivie de BT ou BF se passe de booleen :
		--	   CGT ; BT L			donne	cmp ; jg L
		--
		--	La LLIR n'est pas modifiee, ni l'ordre des instructions : seule change la
		--	suite d'octets de chacune. Trois regles en font la surete :
		--
		--	R1. Avant une etiquette, un appel, un saut sans condition ou une instruction
		--	    laissee a sa forme ordinaire, le sommet est rendu a la pile : l'etat de
		--	    la machine y est exactement celui du code ordinaire.
		--	R2. r10 n'est tenu pour connu ni apres une etiquette, ni apres une
		--	    instruction qui n'est pas de la liste ORDINAIRE.
		--	R3. Les controles de debordement sont ceux du code ordinaire, et leur saut
		--	    vers ne_raise_ n'attend rien de la pile de travail.
		--
		--	ANALYSER decide de tout une fois, par une passe arriere puis une passe
		--	avant. CODER sert ensuite deux fois, a blanc pour les tailles (P2B) et pour
		--	de bon (P3) : pas de seconde table de longueurs a tenir. P3 verifie que
		--	chaque etiquette tombe ou P2B l'a posee.
		---------------------------------------------------------------------------------

separate ( TARGET_CODE.EMITS.X86_64_TARGET )

					----------
package body				OPTIMISEUR
is					----------

  type NATURE		is ( NEUTRE,								--| aucun octet, aucun effet : VAR, PRM, STATOFS...
			     BARRIERE,								--| forme ordinaire, r10 perdu : etiquette, CALL, LINK...
			     ORDINAIRE,								--| forme ordinaire, r10 intact : DIV, FADD, UBFX...

			     N_LI, N_LIF, N_LCA, N_LSPA,						--| constantes
			     N_LVA, N_LIVA,								--| adresses
			     N_LB, N_LW, N_LD, N_LQ, N_ULB, N_ULW, N_ULD,				--| chargements
			     N_LIB, N_LIW, N_LID, N_LIQ, N_ULIB, N_ULIW, N_ULID,			--| chargements indirects
			     N_DUP,
			     N_ADD, N_SUB, N_MUL, N_ET, N_OU, N_OUX,					--| deux operandes
			     N_SHL, N_SHR, N_SAR,							--| decalages (d'un litteral seulement)
			     N_INC, N_DEC, N_NEG, N_NON, N_CLAMP0,					--| un operande
			     N_CEQ, N_CNE, N_CGT, N_CGE, N_CLT, N_CLE,					--| comparaisons

			     N_SB, N_SW, N_SD, N_SQ,							--| rangements : rien ne reste dans rax
			     N_SIB, N_SIW, N_SID, N_SIQ,						--| rangements indirects
			     N_DROP, N_BT, N_BF );

  subtype OPTIMISEE		is NATURE range N_LI .. N_BF;							--| codee ici
  subtype PRODUIT		is NATURE range N_LI .. N_CLE;							--| laisse un sommet, qui peut rester dans rax
  subtype DECALAGE		is NATURE range N_SHL .. N_SAR;
  subtype COMPARAISON		is NATURE range N_CEQ .. N_CLE;
  subtype RANGEMENT		is NATURE range N_SB .. N_SQ;
  subtype RANGEMENT_INDIRECT	is NATURE range N_SIB .. N_SIQ;

  type TABLE_DE_NATURES		is array ( IR.ELT_ID range 1 .. IR.ELT_ID'LAST ) of NATURE;
  type TABLE_DE_DRAPEAUX	is array ( IR.ELT_ID range 1 .. IR.ELT_ID'LAST ) of BOOLEAN;

  NATURES			: TABLE_DE_NATURES;								--| les cinq tables sont remplies par ANALYSER,
  GARDE			: TABLE_DE_DRAPEAUX;							--| pour les seuls elements actifs. Le resultat reste dans rax
  LITTERAL		: TABLE_DE_DRAPEAUX;							--| LI : fournit un immediat ; autre : le consomme
  FUSION			: TABLE_DE_DRAPEAUX;							--| comparaison et BT / BF joints
  R10_PERDU		: TABLE_DE_DRAPEAUX;							--| une barriere depuis la derniere instruction codee ici

  --  etat au fil du code, le meme en P2B et en P3

  EN_RAX			: BOOLEAN			:= FALSE;						--| le sommet est dans rax, pas dans la pile
  NIVEAU_R10		: INTEGER			:= -1;						--| r10 = FP( NIVEAU_R10 ) ; -1 : inconnu
  IMMEDIAT		: SYMBOLS.VALUE_TYPE	:= 0;						--| valeur du LI en attente
  CONDITION		: INTEGER			:= 0;						--| jcc de la comparaison en attente

  A_BLANC			: BOOLEAN			:= FALSE;						--| on mesure : adresses du code inconnues

  --  registres de base des acces

  RAX			: constant		:= 0;
  RBX			: constant		:= 3;
  R10			: constant		:= 10;


  -------------------------------------------------------------------------------------------------------------------
  --			A N A L Y S E
  -------------------------------------------------------------------------------------------------------------------

  --  mnemoniques : une chaine par premiere lettre

  NOMS_MAX		: constant		:= 100;
  type NOM_CONNU		is record
			  TEXTE		: STRING( 1 .. 8 );
			  LONG		: NATURAL;
			  SENS		: NATURE;
			  SUIVANT		: NATURAL;
			end record;
  NOMS			: array ( 1 .. NOMS_MAX ) of NOM_CONNU;
  NOMBRE			: NATURAL			:= 0;
  PREMIER			: array ( CHARACTER ) of NATURAL	:= ( others=> 0 );

			--------
  procedure		INSCRIRE		( TEXTE :STRING; SENS :NATURE )
  is			--------
  begin
    NOMBRE := NOMBRE + 1;
    NOMS( NOMBRE ).TEXTE( 1 .. TEXTE'LENGTH ) := TEXTE;
    NOMS( NOMBRE ).LONG    := TEXTE'LENGTH;
    NOMS( NOMBRE ).SENS    := SENS;
    NOMS( NOMBRE ).SUIVANT := PREMIER( TEXTE( TEXTE'FIRST ) );
    PREMIER( TEXTE( TEXTE'FIRST ) ) := NOMBRE;

  end	INSCRIRE;
	--------

			-------------------
  procedure		INSCRIRE_MNEMONIQUES
  is			-------------------
  begin
    if  NOMBRE > 0  then
      return;
    end if;

    INSCRIRE( "VAR",     NEUTRE );	INSCRIRE( "PRM",     NEUTRE );	INSCRIRE( "PRMS",    NEUTRE );
    INSCRIRE( "endPRMS", NEUTRE );	INSCRIRE( "STATOFS", NEUTRE );	INSCRIRE( "USEINFO", NEUTRE );
    INSCRIRE( "rd",      NEUTRE );	INSCRIRE( "rq",      NEUTRE );
    INSCRIRE( "STR",     NEUTRE );	INSCRIRE( "CST",     NEUTRE );						--| differes : emis apres le code

    INSCRIRE( "DIV",     ORDINAIRE );	INSCRIRE( "MODI",    ORDINAIRE );	INSCRIRE( "REMI",    ORDINAIRE );	--| lus un par un dans ENCODE :
    INSCRIRE( "ABS",     ORDINAIRE );	INSCRIRE( "UBFX",    ORDINAIRE );	INSCRIRE( "SBFX",    ORDINAIRE );	--| aucun n'ecrit r10
    INSCRIRE( "BFI",     ORDINAIRE );
    INSCRIRE( "FADD",    ORDINAIRE );	INSCRIRE( "FSUB",    ORDINAIRE );	INSCRIRE( "FMUL",    ORDINAIRE );
    INSCRIRE( "FDIV",    ORDINAIRE );	INSCRIRE( "FNEG",    ORDINAIRE );	INSCRIRE( "FABS",    ORDINAIRE );
    INSCRIRE( "FCEQ",    ORDINAIRE );	INSCRIRE( "FCNE",    ORDINAIRE );	INSCRIRE( "FCGT",    ORDINAIRE );
    INSCRIRE( "FCGE",    ORDINAIRE );	INSCRIRE( "FCLT",    ORDINAIRE );	INSCRIRE( "FCLE",    ORDINAIRE );
    INSCRIRE( "CVTIF",   ORDINAIRE );	INSCRIRE( "CVTFI",   ORDINAIRE );	INSCRIRE( "CVTFIR",  ORDINAIRE );
    INSCRIRE( "CVTIX",   ORDINAIRE );	INSCRIRE( "CVTXI",   ORDINAIRE );

    INSCRIRE( "LI",      N_LI );	INSCRIRE( "LIF",     N_LIF );	INSCRIRE( "LCA",     N_LCA );
    INSCRIRE( "LSPA",    N_LSPA );	INSCRIRE( "LVA",     N_LVA );	INSCRIRE( "LIVA",    N_LIVA );
    INSCRIRE( "LB",      N_LB );	INSCRIRE( "LW",      N_LW );	INSCRIRE( "LD",      N_LD );
    INSCRIRE( "LQ",      N_LQ );	INSCRIRE( "LA",      N_LQ );
    INSCRIRE( "ULB",     N_ULB );	INSCRIRE( "ULW",     N_ULW );	INSCRIRE( "ULD",     N_ULD );
    INSCRIRE( "LIB",     N_LIB );	INSCRIRE( "LIW",     N_LIW );	INSCRIRE( "LID",     N_LID );
    INSCRIRE( "LIQ",     N_LIQ );	INSCRIRE( "LIA",     N_LIQ );
    INSCRIRE( "ULIB",    N_ULIB );	INSCRIRE( "ULIW",    N_ULIW );	INSCRIRE( "ULID",    N_ULID );
    INSCRIRE( "SB",      N_SB );	INSCRIRE( "SW",      N_SW );	INSCRIRE( "SD",      N_SD );
    INSCRIRE( "SQ",      N_SQ );	INSCRIRE( "SA",      N_SQ );
    INSCRIRE( "SIB",     N_SIB );	INSCRIRE( "SIW",     N_SIW );	INSCRIRE( "SID",     N_SID );
    INSCRIRE( "SIQ",     N_SIQ );	INSCRIRE( "SIA",     N_SIQ );

    INSCRIRE( "ADD",     N_ADD );	INSCRIRE( "SUB",     N_SUB );	INSCRIRE( "MUL",     N_MUL );
    INSCRIRE( "ET",      N_ET );	INSCRIRE( "OU",      N_OU );	INSCRIRE( "OUX",     N_OUX );
    INSCRIRE( "SHL",     N_SHL );	INSCRIRE( "SHR",     N_SHR );	INSCRIRE( "SAR",     N_SAR );
    INSCRIRE( "INC",     N_INC );	INSCRIRE( "DEC",     N_DEC );	INSCRIRE( "NEG",     N_NEG );
    INSCRIRE( "NON",     N_NON );	INSCRIRE( "CLAMP0",  N_CLAMP0 );
    INSCRIRE( "CEQ",     N_CEQ );	INSCRIRE( "CNE",     N_CNE );	INSCRIRE( "CGT",     N_CGT );
    INSCRIRE( "CGE",     N_CGE );	INSCRIRE( "CLT",     N_CLT );	INSCRIRE( "CLE",     N_CLE );
    INSCRIRE( "DUP",     N_DUP );	INSCRIRE( "DROP",    N_DROP );	INSCRIRE( "BT",      N_BT );
    INSCRIRE( "BF",      N_BF );

  end	INSCRIRE_MNEMONIQUES;
	-------------------

			---------
  function		NATURE_DE		( E :IR.ELT_ID )		return NATURE
  is			---------
  begin
    if  IR.KIND_OF( E ) = IR.LABEL_DEF  then
      return  BARRIERE;
    elsif  IR.KIND_OF( E ) /= IR.MACRO_CALL  then								--| virtual, affectations, carto : aucun octet
      return  NEUTRE;
    end if;

    declare
      M	:constant STRING	:= LEX.IMAGE( IR.MNEMO_OF( E ) );
      N	: NATURAL		:= PREMIER( M( M'FIRST ) );
    begin
      while  N /= 0  loop
        if  NOMS( N ).LONG = M'LENGTH  and then  NOMS( N ).TEXTE( 1 .. M'LENGTH ) = M  then
	return  NOMS( N ).SENS;
        end if;
        N := NOMS( N ).SUIVANT;
      end loop;
    end;
    return  BARRIERE;										--| tout ce qui n'est pas inscrit : CALL, BRA, LINK, SYS_...

  end	NATURE_DE;
	---------

			----------------
  function		LITTERAL_UTILE	( E :IR.ELT_ID; POUR :NATURE )		return BOOLEAN
  is			----------------
	--| Le LI E peut-il devenir l'operande immediat de l'instruction suivante ?
    V	: SYMBOLS.VALUE_TYPE;
  begin
    if  IR.OP_TAG( E, 1 ) /= IR.INT_OP  then								--| nom, expression : valeur peut-etre pas posee
      return  FALSE;
    end if;
    V := IR.OP_INT( E, 1 );
    if  POUR in DECALAGE  then
      return  V >= 0  and then  V <= 63;
    end if;
    return  ( POUR in N_ADD .. N_OUX  or else  POUR in COMPARAISON  or else  POUR in RANGEMENT )
       and then  V > -2147483648  and then  V <= 2147483647;

  end	LITTERAL_UTILE;
	----------------

			--------
  procedure		ANALYSER		( FROM, TO :IR.ELT_ID )
  is			--------
    E		: IR.ELT_ID		:= TO;
    N		: NATURE;
    SUIVANTE	: NATURE			:= BARRIERE;							--| nature de l'instruction suivante, NEUTRE sautees
    SUIVANT	: IR.ELT_ID		:= 0;								--| et son element
    PERDU		: BOOLEAN			:= TRUE;
  begin
    INSCRIRE_MNEMONIQUES;

    while  E >= FROM  and then  E > 0  loop								--| 1. en arriere : chacune connait la suivante
      if  PASSES.ACTIVE( E )  then
        N := NATURE_DE( E );
        GARDE( E )     := FALSE;
        LITTERAL( E )  := FALSE;
        FUSION( E )    := FALSE;
        R10_PERDU( E ) := FALSE;

        if  N in DECALAGE  then									--| forme ordinaire, sauf si le LI qui precede
	GARDE( E ) := SUIVANTE in OPTIMISEE;								--| la reclame, plus bas
	N := ORDINAIRE;
        end if;

        if  N = N_LI  and then  SUIVANT /= 0  and then  LITTERAL_UTILE( E, NATURE_DE( SUIVANT ) )  then
	LITTERAL( E )         := TRUE;
	LITTERAL( SUIVANT )   := TRUE;
	NATURES( SUIVANT )    := NATURE_DE( SUIVANT );							--| un decalage redevient optimise
	GARDE( E )            := not ( NATURES( SUIVANT ) in RANGEMENT );					--| dessous, le sommet peut rester dans rax ;
												--| un rangement n'y touche pas
        elsif  N in COMPARAISON  and then  ( SUIVANTE = N_BT  or else  SUIVANTE = N_BF )  then
	FUSION( E )           := TRUE;
	FUSION( SUIVANT )     := TRUE;

        elsif  N in PRODUIT  then
	GARDE( E )            := SUIVANTE in OPTIMISEE;
        end if;

        NATURES( E ) := N;
        if  N /= NEUTRE  then
	SUIVANTE := N;
	SUIVANT  := E;
        end if;
      end if;
      E := E - 1;
    end loop;

    for  I in FROM .. TO  loop									--| 2. en avant : ou r10 est perdu (R2)
      if  PASSES.ACTIVE( I )  then
        if  NATURES( I ) = BARRIERE  then
	PERDU := TRUE;
        elsif  NATURES( I ) in OPTIMISEE  then
	R10_PERDU( I ) := PERDU;
	PERDU := FALSE;
        end if;
      end if;
    end loop;

    COMMENCER;

  end	ANALYSER;
	--------

			---------
  procedure		COMMENCER
  is			---------
  begin
    EN_RAX     := FALSE;
    NIVEAU_R10 := -1;

  end	COMMENCER;
	---------

			-------
  function		CHOISIE		( E :IR.ELT_ID )		return BOOLEAN
  is			-------
  begin
    return  NATURES( E ) in OPTIMISEE;

  end	CHOISIE;
	-------


  -------------------------------------------------------------------------------------------------------------------
  --			C O D A G E
  -------------------------------------------------------------------------------------------------------------------

			-----
  procedure		E_MEM		( SUR_64	:BOOLEAN;
					  OP1, OP2,
					  REG, BASE	:INTEGER;
					  DISP		:SYMBOLS.VALUE_TYPE )
  is			-----
	--| [REX] OP1 [OP2] ModRM [disp] : REG avec la memoire [BASE+DISP]. OP2 < 0 : absent.
	--| BASE : RAX, RBX ou R10 (ni rsp ni rbp, dont le ModRM differe).
    REX	: INTEGER	:= 0;
    RM	: INTEGER	:= BASE;
  begin
    if  SUR_64  then
      REX := 16#48#;										--| REX.W
    end if;
    if  BASE = R10  then										--| REX.B
      RM := 2;
      if  SUR_64  then  REX := 16#49#;  else  REX := 16#41#;  end if;
    end if;
    if  REX /= 0  then
      B( REX );
    end if;
    B( OP1 );
    if  OP2 >= 0  then
      B( OP2 );
    end if;
    E_MODRM_DISP( 8 * REG + RM, 16#40# + 8 * REG + RM, 16#80# + 8 * REG + RM, DISP );

  end	E_MEM;
	-----

			----------
  procedure		E_CHARGER		( N :NATURE; BASE :INTEGER; DISP :SYMBOLS.VALUE_TYPE )
  is			----------								--| rax := [BASE+DISP], etendu selon N
  begin
    case  N  is
      when N_LB  | N_LIB  => E_MEM( TRUE,  16#0F#, 16#BE#, RAX, BASE, DISP );					--| movsx rax, byte
      when N_LW  | N_LIW  => E_MEM( TRUE,  16#0F#, 16#BF#, RAX, BASE, DISP );					--| movsx rax, word
      when N_LD  | N_LID  => E_MEM( TRUE,  16#63#, -1,     RAX, BASE, DISP );					--| movsxd rax, dword
      when N_ULB | N_ULIB => E_MEM( FALSE, 16#0F#, 16#B6#, RAX, BASE, DISP );					--| movzx eax, byte
      when N_ULW | N_ULIW => E_MEM( FALSE, 16#0F#, 16#B7#, RAX, BASE, DISP );					--| movzx eax, word
      when N_ULD | N_ULID => E_MEM( FALSE, 16#8B#, -1,     RAX, BASE, DISP );					--| mov eax, dword
      when others         => E_MEM( TRUE,  16#8B#, -1,     RAX, BASE, DISP );					--| mov rax, qword
    end case;

  end	E_CHARGER;
	----------

			--------
  procedure		E_RANGER		( N :NATURE; BASE :INTEGER; DISP :SYMBOLS.VALUE_TYPE )
  is			--------								--| [BASE+DISP] := rax
  begin
    case  N  is
      when N_SB | N_SIB   => E_MEM( FALSE, 16#88#, -1, RAX, BASE, DISP );
      when N_SW | N_SIW   => B( 16#66# );  E_MEM( FALSE, 16#89#, -1, RAX, BASE, DISP );
      when N_SD | N_SID   => E_MEM( FALSE, 16#89#, -1, RAX, BASE, DISP );
      when others         => E_MEM( TRUE,  16#89#, -1, RAX, BASE, DISP );
    end case;

  end	E_RANGER;
	--------

			-----------------
  procedure		E_RANGER_IMMEDIAT	( N :NATURE; BASE :INTEGER; DISP :SYMBOLS.VALUE_TYPE )
  is			-----------------							--| [BASE+DISP] := IMMEDIAT
  begin
    case  N  is
      when N_SB           => E_MEM( FALSE, 16#C6#, -1, 0, BASE, DISP );
			B( INTEGER( IMMEDIAT mod 256 ) );
      when N_SW           => B( 16#66# );  E_MEM( FALSE, 16#C7#, -1, 0, BASE, DISP );
			W16( INTEGER( IMMEDIAT mod 65536 ) );
      when N_SD           => E_MEM( FALSE, 16#C7#, -1, 0, BASE, DISP );
			D32( INTEGER( IMMEDIAT ) );
      when others         => E_MEM( TRUE,  16#C7#, -1, 0, BASE, DISP );						--| immediat etendu en signe
			D32( INTEGER( IMMEDIAT ) );
    end case;

  end	E_RANGER_IMMEDIAT;
	-----------------

			-------
  procedure		E_CADRE		( LVL :SYMBOLS.VALUE_TYPE )					--| r10 := FP( LVL ), sauf s'il y est
  is			-------
  begin
    if  NIVEAU_R10 = INTEGER( LVL )  then
      return;
    end if;
    B( 16#4D# ); B( 16#8B# );										--| mov r10, [r15+8l]
    if  LVL = 0  then
      B( 16#17# );
    elsif  LVL <= 15  then
      B( 16#57# ); B( INTEGER( 8 * LVL ) );
    else
      B( 16#97# ); D32( INTEGER( 8 * LVL ) );
    end if;
    NIVEAU_R10 := INTEGER( LVL );

  end	E_CADRE;
	-------

			---------
  procedure		E_DEPILER									--| lea rbp, [rbp-8] : drapeaux intacts
  is			---------
  begin
    B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );

  end	E_DEPILER;
	---------

			------------
  procedure		E_DEBORDEMENT									--| jo ne_raise_ (R3)
  is			------------
  begin
    if  A_BLANC  then
      TOP := TOP + 6;
    else
      E_JCC_NE( 16#80# );
    end if;

  end	E_DEBORDEMENT;
	------------

			------
  procedure		E_SAUT		( E :IR.ELT_ID; JCC :INTEGER )					--| jcc rel32 vers l'operande de BT, BF
  is			------
    V	: SYMBOLS.VALUE_TYPE;
  begin
    B( 16#0F# ); B( JCC );
    if  A_BLANC  then
      TOP := TOP + 4;
    else
      V := DEBOGAGE.CIBLE_DE_LEVEE( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) ) ) );
      D32( INTEGER( V - ( ORG + SYMBOLS.VALUE_TYPE( TOP ) + 4 ) ) );
    end if;

  end	E_SAUT;
	------

			-----------
  procedure		E_CONSTANTE	( E :IR.ELT_ID; N :NATURE )						--| rax := constante
  is			-----------
    V	: SYMBOLS.VALUE_TYPE;
  begin
    if  N = N_LI  and then  IR.OP_TAG( E, 1 ) = IR.INT_OP  then
      V := IR.OP_INT( E, 1 );
      if  V = 0  then
        B( 16#31# ); B( 16#C0# );									--| xor eax, eax
      elsif  V > 0  and then  V <= 2147483647  then
        B( 16#B8# ); D32( INTEGER( V ) );								--| mov eax, imm32
      elsif  V < 0  and then  V > -2147483648  then
        B( 16#48# ); B( 16#C7# ); B( 16#C0# ); D32( INTEGER( V ) );						--| mov rax, imm32 etendu en signe
      else
        B( 16#48# ); B( 16#B8# ); Q64( V );								--| movabs rax, imm64
      end if;

    elsif  N = N_LI  then										--| nom ou expression : longueur fixe
      B( 16#48# ); B( 16#B8# );
      if  A_BLANC  then  TOP := TOP + 8;  else  Q64( OPV( E, 1, 0 ) );  end if;

    elsif  N = N_LIF  then
      B( 16#48# ); B( 16#B8# ); Q64F( IR.OP_FLT( E, 1 ) );

    else												--| LCA, LSPA : adresse de l'image, sous 2**31
      B( 16#B8# );
      if  A_BLANC  then
        TOP := TOP + 4;
      elsif  N = N_LSPA  then
        D32( INTEGER( ELAB_TARGET( E ) ) );
      else
        D32( INTEGER( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) ) ) + OPV( E, 2, 0 ) ) );
      end if;
    end if;

  end	E_CONSTANTE;
	-----------

			---------
  procedure		E_BINAIRE		( N :NATURE )							--| rax := A op B ; A est sous le sommet
  is			---------
  begin
    B( 16#48# );
    case  N  is
      when N_ADD	=> B( 16#03# );
      when N_ET	=> B( 16#23# );
      when N_OU	=> B( 16#0B# );
      when N_OUX	=> B( 16#33# );
      when N_MUL	=> B( 16#0F# ); B( 16#AF# );								--| imul rax, [rbp]
      when others	=> B( 16#89# ); B( 16#C1# );								--| SUB : mov rcx, rax
		   B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );						--|       mov rax, [rbp]
		   B( 16#48# ); B( 16#29# ); B( 16#C8# );							--|       sub rax, rcx
    end case;
    if  N /= N_SUB  then
      B( 16#45# ); B( 16#00# );									--| [rbp]
    end if;
    E_DEPILER;

  end	E_BINAIRE;
	---------

			------------------
  procedure		E_BINAIRE_IMMEDIAT	( N :NATURE )							--| rax := rax op IMMEDIAT
  is			------------------
  begin
    B( 16#48# );
    case  N  is
      when N_ADD	=> B( 16#05# );
      when N_SUB	=> B( 16#2D# );
      when N_ET	=> B( 16#25# );
      when N_OU	=> B( 16#0D# );
      when N_OUX	=> B( 16#35# );
      when others	=> B( 16#69# ); B( 16#C0# );								--| imul rax, rax, imm32
    end case;
    D32( INTEGER( IMMEDIAT ) );

  end	E_BINAIRE_IMMEDIAT;
	------------------

			-------
  function		JCC_DE		( N :COMPARAISON )		return INTEGER				--| setcc : 16 de plus
  is			-------
  begin
    case  N  is
      when N_CEQ	=> return  16#84#;
      when N_CNE	=> return  16#85#;
      when N_CGT	=> return  16#8F#;
      when N_CGE	=> return  16#8D#;
      when N_CLT	=> return  16#8C#;
      when N_CLE	=> return  16#8E#;
    end case;

  end	JCC_DE;
	-------

			-------------
  function		JCC_CONTRAIRE	( JCC :INTEGER )		return INTEGER					--| bit de poids faible inverse
  is			-------------
  begin
    if  JCC mod 2 = 0  then
      return  JCC + 1;
    end if;
    return  JCC - 1;

  end	JCC_CONTRAIRE;
	-------------

			-----
  procedure		CODER		( E :IR.ELT_ID )
  is			-----
    N		:constant NATURE	:= NATURES( E );
    LVL, DISP	: SYMBOLS.VALUE_TYPE;
    BASE		: INTEGER;

		-------------
    procedure	SOMMET_EN_RAX									--| l'instruction consomme le sommet : le voici
    is		-------------
    begin
      if  not EN_RAX  then
        E_POP_RAX;
      end if;
      EN_RAX := FALSE;

    end	SOMMET_EN_RAX;
	-------------

		-----------
    procedure	RAX_LIBRE										--| l'instruction empile : rendre ce qui est dans rax
    is		-----------
    begin
      if  EN_RAX  then
        E_PUSH_RAX;
      end if;
      EN_RAX := FALSE;

    end	RAX_LIBRE;
	-----------

  begin
    if  R10_PERDU( E )  then
      NIVEAU_R10 := -1;
    end if;

    if  N = N_LI  and then  LITTERAL( E )  then								--| aucun octet : la suivante le prendra
      IMMEDIAT := IR.OP_INT( E, 1 );
      if  not GARDE( E )  then
        RAX_LIBRE;
      end if;
      return;
    end if;

    case  N  is

      when N_LI .. N_LSPA =>
        RAX_LIBRE;
        E_CONSTANTE( E, N );

      when N_LVA .. N_ULID =>
        LVL  := OPV( E, 1, -1 );
        DISP := OPV( E, 2, 0 );
        if  LVL = -1  then										--| adresse au sommet
	SOMMET_EN_RAX;
	BASE := RAX;
        else
	RAX_LIBRE;
	E_CADRE( LVL );
	BASE := R10;
        end if;
        if  N = N_LVA  then
	if  BASE = R10  or else  DISP /= 0  then
	  E_MEM( TRUE, 16#8D#, -1, RAX, BASE, DISP );							--| lea rax, [base+disp]
	end if;
        elsif  N = N_LIVA  then
	E_CHARGER( N_LQ, BASE, DISP );
	if  OPV( E, 3, 0 ) /= 0  then
	  E_MEM( TRUE, 16#8D#, -1, RAX, RAX, OPV( E, 3, 0 ) );
	end if;
        elsif  N in N_LB .. N_ULD  then
	E_CHARGER( N, BASE, DISP );
        else											--| indirects
	E_CHARGER( N_LQ, BASE, DISP );
	E_CHARGER( N, RAX, OPV( E, 3, 0 ) );
        end if;

      when N_DUP =>
        if  EN_RAX  then
	E_PUSH_RAX;										--| un exemplaire en pile, l'autre dans rax
        else
	B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );						--| mov rax, [rbp]
        end if;

      when N_ADD .. N_OUX =>
        SOMMET_EN_RAX;
        if  LITTERAL( E )  then
	E_BINAIRE_IMMEDIAT( N );
        else
	E_BINAIRE( N );
        end if;
        if  N in N_ADD .. N_MUL  then
	E_DEBORDEMENT;
        end if;

      when N_SHL .. N_SAR =>										--| toujours d'un litteral, de 0 a 63
        SOMMET_EN_RAX;
        B( 16#48# ); B( 16#C1# );
        if  N = N_SHL  then  B( 16#E0# );  elsif  N = N_SHR  then  B( 16#E8# );  else  B( 16#F8# );  end if;
        B( INTEGER( IMMEDIAT ) );

      when N_INC .. N_NEG =>
        SOMMET_EN_RAX;
        B( 16#48# );
        if  N = N_INC  then  B( 16#FF# ); B( 16#C0# );
        elsif  N = N_DEC  then  B( 16#FF# ); B( 16#C8# );
        else  B( 16#F7# ); B( 16#D8# );
        end if;
        E_DEBORDEMENT;

      when N_NON =>
        SOMMET_EN_RAX;
        B( 16#48# ); B( 16#F7# ); B( 16#D0# );								--| not rax

      when N_CLAMP0 =>
        SOMMET_EN_RAX;
        B( 16#48# ); B( 16#89# ); B( 16#C1# );								--| mov rcx, rax
        B( 16#48# ); B( 16#C1# ); B( 16#F9# ); B( 16#3F# );							--| sar rcx, 63
        B( 16#48# ); B( 16#F7# ); B( 16#D1# );								--| not rcx
        B( 16#48# ); B( 16#21# ); B( 16#C8# );								--| and rax, rcx

      when N_CEQ .. N_CLE =>
        SOMMET_EN_RAX;
        if  LITTERAL( E )  then
	B( 16#48# ); B( 16#3D# ); D32( INTEGER( IMMEDIAT ) );						--| cmp rax, imm32
        else
	B( 16#48# ); B( 16#39# ); B( 16#45# ); B( 16#00# );						--| cmp [rbp], rax
	E_DEPILER;
        end if;
        if  FUSION( E )  then
	CONDITION := JCC_DE( N );
	return;
        end if;
        B( 16#0F# ); B( JCC_DE( N ) + 16#10# ); B( 16#C0# );						--| setcc al
        B( 16#0F# ); B( 16#B6# ); B( 16#C0# );								--| movzx eax, al

      when N_SB .. N_SQ =>
        LVL  := OPV( E, 1, -1 );
        DISP := OPV( E, 2, 0 );
        if  not LITTERAL( E )  then
	SOMMET_EN_RAX;
        end if;
        if  LVL = -1  then										--| adresse sous la valeur
	E_POP_RBX;
	BASE := RBX;
        else
	E_CADRE( LVL );
	BASE := R10;
        end if;
        if  LITTERAL( E )  then
	E_RANGER_IMMEDIAT( N, BASE, DISP );
        else
	E_RANGER( N, BASE, DISP );
        end if;
        return;

      when N_SIB .. N_SIQ =>
        LVL  := OPV( E, 1, -1 );
        DISP := OPV( E, 2, 0 );
        SOMMET_EN_RAX;
        if  LVL = -1  then
	E_POP_RBX;
	BASE := RBX;
        else
	E_CADRE( LVL );
	BASE := R10;
        end if;
        E_MEM( TRUE, 16#8B#, -1, RBX, BASE, DISP );								--| mov rbx, [base+disp]
        E_RANGER( N, RBX, OPV( E, 3, 0 ) );
        return;

      when N_DROP =>
        if  not EN_RAX  then
	E_DEPILER;
        end if;
        EN_RAX := FALSE;
        return;

      when N_BT | N_BF =>
        if  not FUSION( E )  then
	SOMMET_EN_RAX;
	B( 16#08# ); B( 16#C0# );									--| or al, al
	CONDITION := 16#85#;									--| jnz
        end if;
        if  N = N_BT  then
	E_SAUT( E, CONDITION );
        else
	E_SAUT( E, JCC_CONTRAIRE( CONDITION ) );
        end if;
        return;

      when others =>
        FAULT( "OPTIMISEUR : instruction inattendue " & LEX.IMAGE( IR.MNEMO_OF( E ) ) );
    end case;

    if  GARDE( E )  then										--| un resultat est dans rax : l'y laisser,
      EN_RAX := TRUE;
    else												--| ou l'empiler (R1)
      E_PUSH_RAX;
      EN_RAX := FALSE;
    end if;

  end	CODER;
	-----

			------
  function		TAILLE		( E :IR.ELT_ID )		return SYMBOLS.VALUE_TYPE
  is			------
	--| Codage a blanc : les octets vont dans le tampon, que P3 recouvrira.
    DEBUT	:constant INTEGER	:= TOP;
    LONG	: INTEGER;
  begin
    A_BLANC := TRUE;
    CODER( E );
    A_BLANC := FALSE;
    LONG := TOP - DEBUT;
    TOP  := DEBUT;
    return  SYMBOLS.VALUE_TYPE( LONG );

  end	TAILLE;
	------


	----------
end	OPTIMISEUR;
	----------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
