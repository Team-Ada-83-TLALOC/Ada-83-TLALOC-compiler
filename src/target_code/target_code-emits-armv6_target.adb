------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2027 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--	Lot 8 : ARM 32 bits, architecture ARMv6 (ARM1176 du BCM2835, Raspberry Pi B+), etat ARM, VFPv2, Linux EABI.
--	Rien d'ARMv7 : ni MOVW, ni SDIV, ni UBFX.  Les processeurs suivants qui ont l'etat AArch32 l'executent aussi.
--
--	PROFIL P32.  Une cellule de pile, une adresse, un INTEGER, un FLOAT : 4 octets.  Il n'y a pas d'acces Q.
--
--	REGISTRES
--		r11	sommet de la pile de donnees, montante : [ r11 ] est le sommet
--		r10	display : FP( n ) au mot n ; mots 15, 16, 17 : LIM_CSP, LIM_DSP, LIM_RSP
--		r9	tas, pris du haut vers le bas
--		r8, r6	co-pile : cadre, sommet
--		sp	pile des retours : un mot par appel
--		r0 - r5, r12, lr, s0, s1 : travail ; r7 : numero de l'appel systeme
--
--	TAILLES.  SIZE_OF n'a pas de table : il execute ENCODE a blanc, ou DD compte au lieu d'ecrire.  Les adresses
--	n'etant pas toutes posees a ce moment, ADRESSE_DE rend alors 0, et aucune longueur n'en depend.
--
--	DIVISIONS.  L'amorcage porte deux sous-programmes, DIV_32 et DIV_64, appeles par bl.

separate ( TARGET_CODE.EMITS )
					------------
package body				ARMV6_TARGET
is					------------

  use IR;

  subtype VALEUR		is SYMBOLS.VALUE_TYPE;

  A_BLANC			: BOOLEAN			:= FALSE;					--| SIZE_OF : compter, ne rien ecrire
  COMPTE			: VALEUR			:= 0;

		--  registres

  RA			:constant			:= 0;						--| r0 : operande, resultat
  RB			:constant			:= 1;
  RC			:constant			:= 2;
  RD			:constant			:= 3;
  RS			:constant			:= 4;						--| adresse d'une source
  RT			:constant			:= 5;						--| adresse d'une destination
  CSP			:constant			:= 6;
  NR			:constant			:= 7;
  CSP_CADRE		:constant			:= 8;
  TAS			:constant			:= 9;
  DISPLAY			:constant			:= 10;
  PILE			:constant			:= 11;
  IP			:constant			:= 12;
  SP			:constant			:= 13;
  LR			:constant			:= 14;
  PC			:constant			:= 15;

		--  conditions

  type CONDITION		is ( EQ, NE, CS, CC, MI, PL, VS, VC, HI, LS, GE, LT, GT, LE, TOUJOURS );

		--  operations a deux operandes

  type OPERATION		is ( O_AND, O_EOR, O_SUB, O_RSB, O_ADD, O_ADC, O_SBC, O_RSC,
			     O_TST, O_TEQ, O_CMP, O_CMN, O_ORR, O_MOV, O_BIC, O_MVN );
  type DECALAGE		is ( LSL, LSR, ASR, RROT );

  type ACCES		is ( MOT, OCTET, DEMI, OCTET_SIGNE, DEMI_SIGNE );

  LIM_CSP			:constant			:= 15 * 4;
  LIM_DSP			:constant			:= 16 * 4;
  LIM_RSP			:constant			:= 17 * 4;

		--  tailles de la memoire, sans rapport avec celles des cibles 64 bits : 512 Mo sur la carte visee

  BITS_TAS		:constant			:= 26;						--| 64 Mio, alignes sur 64 Mio (HEAP_ALLOC)
  TAILLE_RETOURS		:constant			:= 8 * 1024 * 1024;
  TAILLE_DATA		:constant			:= 32 * 1024 * 1024;
  TAILLE_ZONE		:constant			:= 256 * 1024 * 1024;				--| retours, donnees, co-pile

  P_DIV_32, P_DIV_64	: VALEUR			:= 0;						--| adresses, posees par SOUS_PROGRAMMES
  TAILLE_DIV_32		:constant			:= 44;
  TAILLE_DIV_64		:constant			:= 36;


  -------------------------------------------------------------------------------------------------------------------
  --			assembleur
  -------------------------------------------------------------------------------------------------------------------

			--
  procedure		DD		( V :VALEUR )							--| un mot de 32 bits
  is			--
    U	: VALEUR		:= V;
  begin
    if  A_BLANC  then
      COMPTE := COMPTE + 4;
      return;
    end if;
    for  I in 1 .. 4  loop
      B( INTEGER( U mod 256 ) );
      U := ( U - ( U mod 256 ) ) / 256;
    end loop;

  end	DD;
	--


		---
  function	ICI						return VALEUR
  is		---
  begin
    return  ORG + VALEUR( TOP );
  end	ICI;
	---


		----
  function	COND		( C :CONDITION )		return VALEUR						--| les 4 bits de tete
  is		----
  begin
    return  VALEUR( CONDITION'POS( C ) ) * 2 ** 28;
  end	COND;
	----


			--------
  procedure		IMMEDIAT		( V :VALEUR; CODE :out VALEUR; POSSIBLE :out BOOLEAN )				--| 8 bits, tournes d'un nombre pair de bits
  is			--------
    U	: VALEUR		:= V mod 2 ** 32;
  begin
    CODE := 0;
    POSSIBLE := FALSE;
    for  ROT in 0 .. 15  loop
      if  U <= 255  then
        CODE := 2 ** 25 + VALEUR( ROT ) * 256 + U;
        POSSIBLE := TRUE;
        return;
      end if;
      U := ( U * 4 ) mod 2 ** 32 + U / 2 ** 30;								--| rotation a gauche de 2
    end loop;

  end	IMMEDIAT;
	--------


			--
  procedure		OP		( O :OPERATION; D, N :NATURAL; OPERANDE :VALEUR; C :CONDITION := TOUJOURS;
					  DRAPEAUX :BOOLEAN := FALSE )
  is			--
    S	: VALEUR		:= 0;
  begin
    if  DRAPEAUX  or else  O in O_TST .. O_CMN  then
      S := 2 ** 20;
    end if;
    DD( COND( C ) + VALEUR( OPERATION'POS( O ) ) * 2 ** 21 + S + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 + OPERANDE );

  end	OP;
	--


		--
  function	RG		( M :NATURAL; DEC :DECALAGE := LSL; N :NATURAL := 0 )	return VALEUR				--| registre decale de N bits
  is		--
  begin
    return  VALEUR( N ) * 128 + VALEUR( DECALAGE'POS( DEC ) ) * 32 + VALEUR( M );
  end	RG;
	--


		--
  function	RR		( M :NATURAL; DEC :DECALAGE; N :NATURAL )		return VALEUR				--| registre decale du nombre qui est dans rN
  is		--
  begin
    return  VALEUR( N ) * 256 + VALEUR( DECALAGE'POS( DEC ) ) * 32 + 16 + VALEUR( M );
  end	RR;
	--


		---
  function	IMM		( V :VALEUR )			return VALEUR					--| immediat dont on sait qu'il se code
  is		---
    CODE	: VALEUR;
    OK	: BOOLEAN;
  begin
    IMMEDIAT( V, CODE, OK );
    if  not OK  then
      FAULT( "immediat ARM impossible :" & VALEUR'IMAGE( V ) );
    end if;
    return  CODE;

  end	IMM;
	---


			---------
  procedure		CONSTANTE		( D :NATURAL; V :VALEUR; C :CONDITION := TOUJOURS )				--| 1 a 4 instructions, selon V
  is			---------
    CODE	: VALEUR;
    OK	: BOOLEAN;
    U	: VALEUR;
    BIT	: VALEUR		:= 1;
    PARTIE: VALEUR;
    PREMIER	: BOOLEAN	:= TRUE;
  begin
    if  V < - 2 ** 31  or else  V >= 2 ** 32  then
      FAULT( "valeur de plus de 32 bits :" & VALEUR'IMAGE( V ) );
    end if;
    IMMEDIAT( V, CODE, OK );
    if  OK  then
      OP( O_MOV, D, 0, CODE, C );
      return;
    end if;
    IMMEDIAT( - V - 1, CODE, OK );
    if  OK  then
      OP( O_MVN, D, 0, CODE, C );
      return;
    end if;

    U := V mod 2 ** 32;
    while  U /= 0  loop										--| tranches de 8 bits, a partir du bit pair le plus bas
      while  U mod 4 = 0  loop
        U := U / 4;
        BIT := BIT * 4;
      end loop;
      PARTIE := ( U mod 256 ) * BIT;
      if  PREMIER  then
        OP( O_MOV, D, 0, IMM( PARTIE ), C );
      else
        OP( O_ORR, D, D, IMM( PARTIE ), C );
      end if;
      PREMIER := FALSE;
      U := U / 256;
      BIT := BIT * 256;
    end loop;

  end	CONSTANTE;
	---------


			-------
  procedure		ADRESSE		( D :NATURAL; V :VALEUR )							--| longueur fixe : 3 mots
  is			-------
  begin
    DD( 16#E59F0000# + VALEUR( D ) * 4096 );								--| ldr rD, [ pc ]	le mot qui suit le saut
    DD( 16#EA000000# );										--| b .+8
    DD( V );

  end	ADRESSE;
	-------


			---
  procedure		MEM		( LIRE :BOOLEAN; A :ACCES; D, N :NATURAL; DEPL :VALEUR )			--| ldr / str rD, [ rN, #DEPL ]
  is			---
    U, L	: VALEUR	:= 0;
    ABSOLU	: VALEUR	:= abs DEPL;
    SH	: VALEUR;
  begin
    if  DEPL >= 0  then  U := 2 ** 23;  end if;
    if  LIRE  then  L := 2 ** 20;  end if;

    if  A = MOT  or else  A = OCTET  then
      SH := 0;
      if  A = OCTET  then  SH := 2 ** 22;  end if;
      if  ABSOLU <= 4095  then
        DD( 16#E5000000# + U + SH + L + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 + ABSOLU );
      else
        CONSTANTE( IP, DEPL );
        DD( 16#E7800000# + SH + L + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 + IP );
      end if;

    else
      case  A  is
      when OCTET_SIGNE	=> SH := 16#D0#;
      when DEMI_SIGNE	=> SH := 16#F0#;
      when others		=> SH := 16#B0#;
      end case;
      if  ABSOLU <= 255  then
        DD( 16#E1400000# + U + L + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 + ( ABSOLU / 16 ) * 256 + SH + ABSOLU mod 16 );
      else
        CONSTANTE( IP, DEPL );
        DD( 16#E1800000# + L + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 + SH + IP );
      end if;
    end if;

  end	MEM;
	---


			---
  procedure		LDR		( D, N :NATURAL; DEPL :VALEUR := 0 )
  is			---
  begin
    MEM( TRUE, MOT, D, N, DEPL );
  end	LDR;
	---


			---
  procedure		STR		( D, N :NATURAL; DEPL :VALEUR := 0 )
  is			---
  begin
    MEM( FALSE, MOT, D, N, DEPL );
  end	STR;
	---


			------
  procedure		SAUTER		( CIBLE :VALEUR; C :CONDITION := TOUJOURS; LIEN :BOOLEAN := FALSE )		--| b, bl : 24 bits de mots, +- 32 Mo
  is			------
    DISP	: VALEUR;
    L	: VALEUR		:= 0;
  begin
    if  A_BLANC  then
      COMPTE := COMPTE + 4;
      return;
    end if;
    if  LIEN  then  L := 2 ** 24;  end if;
    DISP := ( DEBOGAGE.CIBLE_DE_LEVEE( CIBLE ) - ICI - 8 ) / 4;
    if  DISP not in - 2 ** 23 .. 2 ** 23 - 1  then
      FAULT( "saut ARM au-dela de 32 Mo" );
    end if;
    DD( COND( C ) + 16#0A000000# + L + DISP mod 2 ** 24 );

  end	SAUTER;
	------


			---------
  procedure		PLUS_LOIN	( MOTS :VALEUR; C :CONDITION := TOUJOURS )						--| b vers le mot a MOTS mots d'ici
  is			---------
  begin
    DD( COND( C ) + 16#0A000000# + ( MOTS - 2 ) mod 2 ** 24 );
  end	PLUS_LOIN;
	---------


		----------
  function	ADRESSE_DE	( NOM :STRING )			return VALEUR					--| 0 a blanc
  is		----------
  begin
    if  A_BLANC  then
      return  0;
    end if;
    return  SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( NOM ) );

  end	ADRESSE_DE;
	----------


			-----
  procedure		LEVER		( NOM :STRING; C :CONDITION := TOUJOURS )					--| "ne", "se" : STANDARD.xx_raise_
  is			-----
  begin
    SAUTER( ADRESSE_DE( "STANDARD." & NOM & "_raise_" ), C );
  end	LEVER;
	-----


			-------
  procedure		SYSTEME		( NUMERO :VALEUR )								--| resultat dans r0
  is			-------
  begin
    CONSTANTE( NR, NUMERO );
    DD( 16#EF000000# );										--| svc 0
  end	SYSTEME;
	-------


  -------------------------------------------------------------------------------------------------------------------
  --			pile de donnees, cadres
  -------------------------------------------------------------------------------------------------------------------

			-------
  procedure		EMPILER		( D :NATURAL := RA )
  is			-------
  begin
    DD( 16#E5AB0004# + VALEUR( D ) * 4096 );								--| str rD, [ r11, #4 ]!
  end	EMPILER;
	-------


			-------
  procedure		DEPILER		( D :NATURAL )
  is			-------
  begin
    DD( 16#E41B0004# + VALEUR( D ) * 4096 );								--| ldr rD, [ r11 ], #-4
  end	DEPILER;
	-------


			-------
  procedure		FP_DANS		( D :NATURAL; LVL :VALEUR )
  is			-------
  begin
    if  LVL < 0  or else  LVL > 14  then
      FAULT( "niveau de frame hors 0..14" );
    end if;
    LDR( D, DISPLAY, 4 * LVL );
  end	FP_DANS;
	-------


			----
  procedure		BASE		( E :IR.ELT_ID )								--| r0 : cadre du niveau, ou adresse depilee
  is			----
    LVL	:constant VALEUR	:= OPV( E, 1, -1 );
  begin
    if  LVL = -1  then  DEPILER( RA );  else  FP_DANS( RA, LVL );  end if;
  end	BASE;
	----


			-------
  procedure		AJOUTER		( D :NATURAL; V :VALEUR )							--| rD := rD + V
  is			-------
    CODE	: VALEUR;
    OK	: BOOLEAN;
  begin
    if  V = 0  then
      return;
    end if;
    IMMEDIAT( abs V, CODE, OK );
    if  not OK  then
      CONSTANTE( IP, abs V );
      CODE := RG( IP );
    end if;
    if  V > 0  then  OP( O_ADD, D, D, CODE );  else  OP( O_SUB, D, D, CODE );  end if;

  end	AJOUTER;
	-------


			------
  procedure		ENTRER		( LVL, ALLOC :VALEUR )							--| LINK
  is			------
    A	:constant VALEUR	:= 4 * ( ( ALLOC + 3 ) / 4 );
  begin
    if  ALLOC < 0  then
      FAULT( "LINK : alloc negatif" );
    end if;
    CONSTANTE( IP, A + 4 );										--| lot 4 : les deux piles ont-elles la place ?
    OP( O_ADD, IP, PILE, RG( IP ) );
    LDR( RB, DISPLAY, LIM_DSP );
    OP( O_CMP, 0, IP, RG( RB ) );
    LEVER( "se", HI );
    LDR( RB, DISPLAY, LIM_RSP );
    OP( O_CMP, 0, SP, RG( RB ) );
    LEVER( "se", CC );

    if  LVL > 0  then
      FP_DANS( RA, LVL );
      EMPILER;
      STR( PILE, DISPLAY, 4 * LVL );
    end if;
    AJOUTER( PILE, A );
    STR( CSP_CADRE, CSP );										--| cadre de la co-pile
    OP( O_MOV, CSP_CADRE, 0, RG( CSP ) );
    AJOUTER( CSP, 8 );										--| un mot perdu : la co-pile reste alignee sur 8

  end	ENTRER;
	------


			------
  procedure		SORTIR		( LVL :VALEUR; RENDRE :BOOLEAN )						--| UNLINK ; UNLINKR rend aussi la co-pile
  is			------
  begin
    LDR( PILE, DISPLAY, 4 * LVL );
    DEPILER( RA );
    STR( RA, DISPLAY, 4 * LVL );
    if  RENDRE  then
      OP( O_MOV, CSP, 0, RG( CSP_CADRE ) );
    end if;
    LDR( CSP_CADRE, CSP_CADRE );

  end	SORTIR;
	------


			----------
  procedure		APPELER_EN								--| empile l'adresse qui suit le saut, a venir
  is			----------
  begin
    OP( O_ADD, LR, PC, IMM( 4 ) );
    DD( 16#E52DE004# );										--| str lr, [ sp, #-4 ]!
  end	APPELER_EN;
	----------


  -------------------------------------------------------------------------------------------------------------------
  --			divisions
  -------------------------------------------------------------------------------------------------------------------

			---------------
  procedure		SOUS_PROGRAMMES
  is			---------------
  begin
    --  DIV_32 : r0 / r1, non signes, r1 non nul ; quotient r2, reste r0 ; detruit r3
    P_DIV_32 := ICI;
    DD( 16#E16F3F11# );										--| clz r3, r1
    DD( 16#E16F2F10# );										--| clz r2, r0
    OP( O_SUB, RD, RD, RG( RC ), DRAPEAUX => TRUE );							--| decalage de depart
    OP( O_MOV, RC, 0, IMM( 0 ) );
    DD( 16#412FFF1E# );										--| bxmi lr	diviseur plus long : quotient nul
    OP( O_CMP, 0, RA, RR( RB, LSL, RD ) );								--| A :
    OP( O_SUB, RA, RA, RR( RB, LSL, RD ), CS );
    OP( O_ADC, RC, RC, RG( RC ) );									--| la retenue est le bit du quotient
    OP( O_SUB, RD, RD, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -4, PL );
    DD( 16#E12FFF1E# );										--| bx lr
    if  ICI - P_DIV_32 /= TAILLE_DIV_32  then
      FAULT( "DIV_32 : longueur inattendue" );
    end if;

    --  DIV_64 : r3:r0 / r1, non signes, r3 < r1 ; quotient r0, reste r3 ; detruit r2
    P_DIV_64 := ICI;
    OP( O_MOV, RC, 0, IMM( 32 ) );
    OP( O_ADD, RA, RA, RG( RA ), DRAPEAUX => TRUE );							--| A : un bit de plus
    OP( O_ADC, RD, RD, RG( RD ), DRAPEAUX => TRUE );
    OP( O_CMP, 0, RD, RG( RB ), CC );									--| bit 32 du reste, ou reste >= diviseur
    OP( O_SUB, RD, RD, RG( RB ), CS );
    OP( O_ADD, RA, RA, IMM( 1 ), CS );
    OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -6, NE );
    DD( 16#E12FFF1E# );
    if  ICI - P_DIV_64 /= TAILLE_DIV_64  then
      FAULT( "DIV_64 : longueur inattendue" );
    end if;

  end	SOUS_PROGRAMMES;
	---------------


			--------------
  procedure		VALEUR_ABSOLUE	( D :NATURAL )								--| -2**31 devient 2**31, non signe
  is			--------------
  begin
    OP( O_CMP, 0, D, IMM( 0 ) );
    OP( O_RSB, D, D, IMM( 0 ), LT );
  end	VALEUR_ABSOLUE;
	--------------


			---------------
  procedure		SIGNER_QUOTIENT	( D, SIGNE :NATURAL )						--| rSIGNE < 0 : changer de signe ; NUMERIC_ERROR si hors de 32 bits
  is			---------------
  begin
    OP( O_CMP, 0, SIGNE, IMM( 0 ) );
    OP( O_RSB, D, D, IMM( 0 ), LT );									--| -2**31 : bon
    OP( O_TEQ, 0, D, RG( SIGNE ) );									--| meme signe que celui attendu
    PLUS_LOIN( 3, PL );
    OP( O_CMP, 0, D, IMM( 0 ) );									--| quotient nul d'un rapport negatif : bon
    LEVER( "ne", NE );

  end	SIGNER_QUOTIENT;
	---------------


			--------
  procedure		DIVISION		( M :STRING )								--| DIV, REMI, MODI
  is			--------
  begin
    DEPILER( RB );
    DEPILER( RA );
    OP( O_CMP, 0, RB, IMM( 0 ) );
    LEVER( "ne", EQ );
    if  M = "DIV"  then
      OP( O_EOR, RS, RA, RG( RB ) );									--| signe du quotient
    else
      OP( O_MOV, RS, 0, RG( RA ) );									--| signe du reste
      OP( O_MOV, RT, 0, RG( RB ) );
    end if;
    VALEUR_ABSOLUE( RA );
    VALEUR_ABSOLUE( RB );
    SAUTER( P_DIV_32, LIEN => TRUE );

    if  M = "DIV"  then
      SIGNER_QUOTIENT( RC, RS );
      EMPILER( RC );
    else
      OP( O_CMP, 0, RS, IMM( 0 ) );
      OP( O_RSB, RA, RA, IMM( 0 ), LT );
      if  M = "MODI"  then										--| reste non nul, du signe contraire : + diviseur
        OP( O_CMP, 0, RA, IMM( 0 ) );
        OP( O_EOR, RC, RS, RG( RT ), NE );
        OP( O_MOV, RC, 0, IMM( 0 ), EQ );
        OP( O_CMP, 0, RC, IMM( 0 ) );
        OP( O_ADD, RA, RA, RG( RT ), LT );
      end if;
      EMPILER( RA );
    end if;

  end	DIVISION;
	--------


			-------
  procedure		RAPPORT		( ARRONDI :BOOLEAN )							--| CVTIX, CVTXI : A * C / B, produit exact
  is			-------
  begin
    DEPILER( RB );
    DEPILER( RC );
    DEPILER( RA );
    OP( O_CMP, 0, RB, IMM( 0 ) );
    LEVER( "ne", EQ );
    OP( O_EOR, RS, RA, RG( RC ) );
    OP( O_EOR, RS, RS, RG( RB ) );
    VALEUR_ABSOLUE( RA );
    VALEUR_ABSOLUE( RB );
    VALEUR_ABSOLUE( RC );
    OP( O_MOV, RT, 0, RG( RA ) );
    DD( 16#E0830295# );										--| umull r0, r3, r5, r2
    OP( O_CMP, 0, RD, RG( RB ) );
    LEVER( "ne", CS );										--| le quotient ne tient pas
    SAUTER( P_DIV_64, LIEN => TRUE );
    if  ARRONDI  then										--| au plus pres, la moitie s'eloigne de zero
      OP( O_SUB, RC, RB, RG( RD ) );
      OP( O_CMP, 0, RD, RG( RC ) );
      OP( O_ADD, RA, RA, IMM( 1 ), CS, DRAPEAUX => TRUE );							--| retenue seulement si 2**32
      PLUS_LOIN( 3, CC );
      OP( O_CMP, 0, RA, IMM( 0 ) );
      LEVER( "ne", EQ );
    end if;
    SIGNER_QUOTIENT( RA, RS );
    EMPILER;

  end	RAPPORT;
	-------


  -------------------------------------------------------------------------------------------------------------------
  --			familles
  -------------------------------------------------------------------------------------------------------------------

			----
  procedure		DEUX		( O :OPERATION; CONTROLE :BOOLEAN )						--| A op B ; r1 a la place de A
  is			----
  begin
    DEPILER( RA );
    LDR( RB, PILE );
    OP( O, RB, RB, RG( RA ), DRAPEAUX => CONTROLE );
    if  CONTROLE  then
      LEVER( "ne", VS );
    end if;
    STR( RB, PILE );

  end	DEUX;
	----


			--------
  procedure		LONGUEUR									--| SUB, INC, CLAMP0 : ( haut - bas + 1 ) ou 0
  is			--------
		--| Les 64 bits d'une cellule P64 font que la longueur d'un intervalle INTEGER ne deborde jamais avant
		--| CLAMP0, meme si l'intervalle est nul (INTEGER'LAST .. INTEGER'FIRST).  Ici la suite est codee d'un bloc,
		--| et NUMERIC_ERROR n'est levee que si la longueur elle-meme ne tient pas.
  begin
    DEPILER( RA );
    LDR( RB, PILE );
    OP( O_SUB, RB, RB, RG( RA ), DRAPEAUX => TRUE );
    OP( O_MOV, RB, 0, IMM( 0 ), LT );
    PLUS_LOIN( 4, LT );
    OP( O_ADD, RB, RB, IMM( 1 ), DRAPEAUX => TRUE );
    LEVER( "ne", MI );
    LEVER( "ne", EQ );
    STR( RB, PILE );

  end	LONGUEUR;
	--------


			-------
  procedure		DECALER		( D :DECALAGE )
  is			-------
  begin
    DEPILER( RC );
    LDR( RA, PILE );
    OP( O_MOV, RA, 0, RR( RA, D, RC ) );
    STR( RA, PILE );
  end	DECALER;
	-------


			--------
  procedure		COMPARER		( C :CONDITION; FLOTTANT :BOOLEAN )						--| rend 0 ou 1
  is			--------
  begin
    if  FLOTTANT  then
      DD( 16#ED5B0A00# );										--| vldr s1, [ r11 ]
      AJOUTER( PILE, -4 );
      DD( 16#ED9B0A00# );										--| vldr s0, [ r11 ]
      DD( 16#EEB40A60# );										--| vcmp.f32 s0, s1
      DD( 16#EEF1FA10# );										--| vmrs apsr, fpscr
    else
      DEPILER( RB );
      LDR( RA, PILE );
      OP( O_CMP, 0, RA, RG( RB ) );
    end if;
    OP( O_MOV, RA, 0, IMM( 0 ) );
    OP( O_MOV, RA, 0, IMM( 1 ), C );
    STR( RA, PILE );

  end	COMPARER;
	--------


			----------
  procedure		FLOTTANT_2	( INSTRUCTION :VALEUR )							--| s0 := s0 op s1
  is			----------
  begin
    DD( 16#ED5B0A00# );										--| vldr s1, [ r11 ]
    AJOUTER( PILE, -4 );
    DD( 16#ED9B0A00# );										--| vldr s0, [ r11 ]
    DD( INSTRUCTION );
    DD( 16#ED8B0A00# );										--| vstr s0, [ r11 ]
  end	FLOTTANT_2;
	----------


			----------
  procedure		FLOTTANT_1	( INSTRUCTION :VALEUR )							--| s0 := op s0
  is			----------
  begin
    DD( 16#ED9B0A00# );
    DD( INSTRUCTION );
    DD( 16#ED8B0A00# );
  end	FLOTTANT_1;
	----------


		-----------
  function	SIMPLE_BITS	( V :LONG_FLOAT )		return VALEUR						--| motif IEEE simple, arrondi au plus pres, pair
  is		-----------
    A	: LONG_FLOAT	:= abs V;
    EXP	: INTEGER		:= 0;
    M	: VALEUR		:= 0;									--| 24 bits, celui de tete compris
    S	: VALEUR		:= 0;
  begin
    if  V = 0.0  then
      return  0;
    end if;
    if  V < 0.0  then  S := 2 ** 31;  end if;
    while  A >= 2.0  loop
      A := A / 2.0;  EXP := EXP + 1;
    end loop;
    while  A < 1.0  and then  EXP > -126  loop								--| au-dela : denormalise
      A := A * 2.0;  EXP := EXP - 1;
    end loop;
    for  I in 1 .. 24  loop
      M := M * 2;
      if  A >= 1.0  then
        M := M + 1;
        A := A - 1.0;
      end if;
      A := A * 2.0;
    end loop;
    if  A > 1.0  or else  ( A = 1.0  and then  M mod 2 = 1 )  then
      M := M + 1;
    end if;
    if  M < 2 ** 23  then										--| denormalise
      return  S + M;
    end if;
    M := M - 2 ** 23 + VALEUR( EXP + 127 ) * 2 ** 23;							--| une retenue passe a l'exposant
    if  M >= 255 * 2 ** 23  then
      FAULT( "litteral flottant hors de FLOAT" );
    end if;
    return  S + M;

  end	SIMPLE_BITS;
	-----------


			-------
  procedure		CHARGER		( A :ACCES; E :IR.ELT_ID; INDIRECT :BOOLEAN )
  is			-------
  begin
    BASE( E );
    if  INDIRECT  then
      LDR( RA, RA, OPV( E, 2, 0 ) );
      MEM( TRUE, A, RA, RA, OPV( E, 3, 0 ) );
    else
      MEM( TRUE, A, RA, RA, OPV( E, 2, 0 ) );
    end if;
    EMPILER;

  end	CHARGER;
	-------


			------
  procedure		RANGER		( A :ACCES; E :IR.ELT_ID; INDIRECT :BOOLEAN )
  is			------
  begin
    DEPILER( RB );
    BASE( E );
    if  INDIRECT  then
      LDR( RA, RA, OPV( E, 2, 0 ) );
      MEM( FALSE, A, RB, RA, OPV( E, 3, 0 ) );
    else
      MEM( FALSE, A, RB, RA, OPV( E, 2, 0 ) );
    end if;

  end	RANGER;
	------


			-------------
  procedure		OCTET_SUIVANT	( LIRE :BOOLEAN; D, N :NATURAL )						--| ldrb / strb rD, [ rN ], #1
  is			-------------
    L	: VALEUR		:= 0;
  begin
    if  LIRE  then  L := 2 ** 20;  end if;
    DD( 16#E4C00001# + L + VALEUR( N ) * 2 ** 16 + VALEUR( D ) * 2 ** 12 );
  end	OCTET_SUIVANT;
	-------------


			------------
  procedure		BLOC_LOGIQUE	( O :OPERATION )								--| source, longueur, destination
  is			------------
  begin
    DEPILER( RS );
    DEPILER( RC );
    DEPILER( RT );
    OP( O_CMP, 0, RC, IMM( 0 ) );
    PLUS_LOIN( 7, EQ );
    OCTET_SUIVANT( TRUE, RA, RS );									--| A :
    MEM( TRUE, OCTET, RB, RT, 0 );
    OP( O, RB, RB, RG( RA ) );
    OCTET_SUIVANT( FALSE, RB, RT );
    OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -5, NE );

  end	BLOC_LOGIQUE;
	------------


			----------------
  procedure		COMPARER_LEXICAL	( TAILLE, SIGNE :VALEUR )						--| gauche r5, longueur r2 ; droite r4, longueur r3
  is			----------------
    A	: ACCES;
    SUP	: CONDITION	:= GT;
  begin
    if     TAILLE = 1  and then  SIGNE = 1  then  A := OCTET_SIGNE;
    elsif  TAILLE = 1  then  A := OCTET;
    elsif  TAILLE = 2  and then  SIGNE = 1  then  A := DEMI_SIGNE;
    elsif  TAILLE = 2  then  A := DEMI;
    elsif  TAILLE = 4  then  A := MOT;
    else
      A := MOT;
      FAULT( "LEXCMP : taille de composant non supportee" );
    end if;
    if  TAILLE = 4  and then  SIGNE /= 1  then
      SUP := HI;
    end if;
    DEPILER( RD );
    DEPILER( RS );
    DEPILER( RC );
    DEPILER( RT );
    OP( O_CMP, 0, RC, IMM( 0 ) );									--| A : l'un des deux est-il fini ?
    OP( O_CMP, 0, RD, IMM( 0 ), NE );
    PLUS_LOIN( 10, EQ );
    MEM( TRUE, A, RA, RT, 0 );
    MEM( TRUE, A, RB, RS, 0 );
    OP( O_ADD, RT, RT, IMM( TAILLE ) );
    OP( O_ADD, RS, RS, IMM( TAILLE ) );
    OP( O_SUB, RC, RC, IMM( TAILLE ) );
    OP( O_SUB, RD, RD, IMM( TAILLE ) );
    OP( O_CMP, 0, RA, RG( RB ) );
    PLUS_LOIN( -10, EQ );
    PLUS_LOIN( 2 );
    OP( O_CMP, 0, RC, RG( RD ) );									--| B : le plus court est devant (longueurs positives)
    OP( O_MVN, RA, 0, IMM( 0 ) );									--| C : -1 ; 0 ; 1
    OP( O_MOV, RA, 0, IMM( 0 ), EQ );
    OP( O_MOV, RA, 0, IMM( 1 ), SUP );
    EMPILER;

  end	COMPARER_LEXICAL;
	----------------


			---------
  procedure		CHAINE_DE	( AVEC_NUL :BOOLEAN )								--| doublet depile : r1 caracteres, r2 longueur ;
  is			---------									--| AVEC_NUL : recopiee apres le sommet, r0 la designe
  begin
    DEPILER( RS );
    LDR( RA, RS, 4 );										--| bornes
    LDR( RC, RA, 12 );										--| LST
    LDR( RB, RA, 8 );										--| FST
    OP( O_ADD, RC, RC, IMM( 1 ) );
    OP( O_SUB, RC, RC, RG( RB ), DRAPEAUX => TRUE );
    LDR( RB, RS );
    if  AVEC_NUL  then
      OP( O_ADD, RT, PILE, IMM( 4 ) );
      PLUS_LOIN( 5, LE );
      OCTET_SUIVANT( TRUE, RA, RB );
      OCTET_SUIVANT( FALSE, RA, RT );
      OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
      PLUS_LOIN( -3, NE );
      OP( O_MOV, RA, 0, IMM( 0 ) );
      MEM( FALSE, OCTET, RA, RT, 0 );
      OP( O_ADD, RA, PILE, IMM( 4 ) );
    end if;

  end	CHAINE_DE;
	---------


			-------
  procedure		TERMIOS		( NUMERO :VALEUR )								--| ioctl( 0, NUMERO, sp )
  is			-------
  begin
    OP( O_MOV, RA, 0, IMM( 0 ) );
    CONSTANTE( RB, NUMERO );
    OP( O_MOV, RC, 0, RG( SP ) );
    SYSTEME( 54 );
  end	TERMIOS;
	-------


  -------------------------------------------------------------------------------------------------------------------
  --			exceptions, taches
  -------------------------------------------------------------------------------------------------------------------

			-----------------
  procedure		NOTER_LE_CONTEXTE	( LVL, CTX :VALEUR )						--| EXC_MACH : mots 2 a 6, puis FP( 0 .. LVL )
  is			-----------------
  begin
    FP_DANS( RA, LVL );
    AJOUTER( RA, CTX );
    STR( PILE, RA, 4 * 2 );
    STR( SP, RA, 4 * 3 );
    STR( CSP_CADRE, RA, 4 * 4 );
    STR( CSP, RA, 4 * 5 );
    CONSTANTE( RB, LVL + 1 );
    STR( RB, RA, 4 * 6 );
    for  I in 0 .. LVL  loop
      LDR( RB, DISPLAY, 4 * I );
      STR( RB, RA, 4 * ( 7 + I ) );
    end loop;

  end	NOTER_LE_CONTEXTE;
	-----------------


			---------------------
  procedure		REPRENDRE_LE_CONTEXTE	( SOMMET :VALEUR )						--| EXC_RAISE
  is			---------------------
  begin
    FP_DANS( RB, 0 );
    LDR( RA, RB, SOMMET );										--| le contexte a reprendre
    LDR( RC, RA );										--| son precedent devient le sommet
    STR( RC, RB, SOMMET );
    LDR( CSP_CADRE, RA, 4 * 4 );
    LDR( CSP, RA, 4 * 5 );
    LDR( SP, RA, 4 * 3 );
    LDR( RC, RA, 4 * 6 );
    OP( O_ADD, RS, RA, IMM( 4 * 7 ) );
    OP( O_MOV, RT, 0, RG( DISPLAY ) );
    DD( 16#E4943004# );										--| ldr r3, [ r4 ], #4
    DD( 16#E4853004# );										--| str r3, [ r5 ], #4
    OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -3, NE );
    LDR( PILE, RA, 4 * 2 );
    LDR( PC, RA, 4 * 1 );										--| DISPATCH

  end	REPRENDRE_LE_CONTEXTE;
	---------------------


			---------------
  procedure		SAUVER_LA_TACHE									--| bloc de 24 mots : voir SYS_CTX_SAVE, LLIR V8
  is			---------------
  begin
    DEPILER( RA );
    OP( O_ADD, RB, PC, IMM( 4 * 21 ) );									--| reprise : apres l'EMPILER final
    STR( RB, RA, 4 * 0 );
    STR( PILE, RA, 4 * 1 );
    STR( SP, RA, 4 * 2 );
    STR( CSP_CADRE, RA, 4 * 3 );
    STR( CSP, RA, 4 * 4 );
    LDR( RB, DISPLAY, LIM_DSP );
    STR( RB, RA, 4 * 6 );
    LDR( RB, DISPLAY, LIM_RSP );
    STR( RB, RA, 4 * 7 );
    LDR( RB, DISPLAY, LIM_CSP );
    STR( RB, RA, 4 * 8 );
    OP( O_ADD, RS, RA, IMM( 4 * 9 ) );
    OP( O_MOV, RT, 0, RG( DISPLAY ) );
    OP( O_MOV, RC, 0, IMM( 15 ) );
    DD( 16#E4953004# );										--| ldr r3, [ r5 ], #4
    DD( 16#E4843004# );										--| str r3, [ r4 ], #4
    OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -3, NE );
    OP( O_MOV, RA, 0, IMM( 0 ) );
    STR( RA, PILE, 4 );										--| 0 : retour direct ; la reprise empile 1
    AJOUTER( PILE, 4 );

  end	SAUVER_LA_TACHE;
	---------------


			------------------
  procedure		REPRENDRE_LA_TACHE
  is			------------------
  begin
    DEPILER( RA );
    OP( O_ADD, RS, RA, IMM( 4 * 9 ) );
    OP( O_MOV, RT, 0, RG( DISPLAY ) );
    OP( O_MOV, RC, 0, IMM( 15 ) );
    DD( 16#E4943004# );										--| ldr r3, [ r4 ], #4
    DD( 16#E4853004# );										--| str r3, [ r5 ], #4
    OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
    PLUS_LOIN( -3, NE );
    LDR( RB, RA, 4 * 6 );
    STR( RB, DISPLAY, LIM_DSP );
    LDR( RB, RA, 4 * 7 );
    STR( RB, DISPLAY, LIM_RSP );
    LDR( RB, RA, 4 * 8 );
    STR( RB, DISPLAY, LIM_CSP );
    LDR( PILE, RA, 4 * 1 );
    LDR( SP, RA, 4 * 2 );
    LDR( CSP_CADRE, RA, 4 * 3 );
    LDR( CSP, RA, 4 * 4 );
    OP( O_MOV, RB, 0, IMM( 1 ) );
    EMPILER( RB );
    LDR( PC, RA, 4 * 0 );

  end	REPRENDRE_LA_TACHE;
	------------------


			------
  procedure		RELAIS		( CHAINE, CIBLE :SYMBOLS.VALUE_TYPE )						--| TRAITS.RELAIS_SIZE octets
  is			------
  begin
    ADRESSE( RA, CHAINE );
    EMPILER;
    APPELER_EN;
    SAUTER( CIBLE );
  end	RELAIS;
	------


  -------------------------------------------------------------------------------------------------------------------
  --			la table
  -------------------------------------------------------------------------------------------------------------------

			------
  procedure		ENCODE		( E :IR.ELT_ID )
  is			------

    M	:constant STRING	:= LEX.IMAGE( IR.MNEMO_OF( E ) );

		-----
    function	CIBLE	( QUI :STRING )		return VALEUR						--| etiquette, operande 1
    is		-----
    begin
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.NAME_OP  then
        FAULT( QUI & " : etiquette attendue" );
      end if;
      return  ADRESSE_DE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) );
    end	CIBLE;
	-----

		-----
    function	SUIVI_DE	( N :INTEGER; QUOI :STRING )	return BOOLEAN						--| l'instruction a N d'ici (N < 0 : avant)
    is		--------
      RANG	:constant INTEGER	:= INTEGER( E ) + N;
    begin
      return  RANG in 1 .. INTEGER( IR.ELT_COUNT )
	and then  IR.KIND_OF( IR.ELT_ID( RANG ) ) = IR.MACRO_CALL  and then  LEX.IMAGE( IR.MNEMO_OF( IR.ELT_ID( RANG ) ) ) = QUOI;
    end	SUIVI_DE;
	--------

		------
    function	ENTREE						return VALEUR						--| du sous-programme nomme par CALL, LSPA
    is		------
    begin
      if  A_BLANC  then
        return  0;
      end if;
      return  ELAB_TARGET( E );
    end	ENTREE;
	------

  begin
		--	constantes, adresses

    if     M = "DROP"  then  AJOUTER( PILE, -4 );
    elsif  M = "DUP"  then  LDR( RA, PILE );  EMPILER;
    elsif  M = "LI"  then
      if  IR.N_OPS( E ) < 1  then
        FAULT( "LI : operande attendu" );
      end if;
      CONSTANTE( RA, OPV( E, 1, 0 ) );
      EMPILER;
    elsif  M = "LIF"  then
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.FLT_OP  then
        FAULT( "LIF : litteral flottant attendu" );
      end if;
      CONSTANTE( RA, SIMPLE_BITS( IR.OP_FLT( E, 1 ) ) );
      EMPILER;
    elsif  M = "LCA"  then  ADRESSE( RA, CIBLE( M ) + OPV( E, 2, 0 ) );  EMPILER;
    elsif  M = "LSPA"  then  ADRESSE( RA, ENTREE );  EMPILER;
    elsif  M = "LVA"  then  BASE( E );  AJOUTER( RA, OPV( E, 2, 0 ) );  EMPILER;
    elsif  M = "LIVA"  then  BASE( E );  LDR( RA, RA, OPV( E, 2, 0 ) );  AJOUTER( RA, OPV( E, 3, 0 ) );  EMPILER;

		--	lectures

    elsif  M = "LD"  or else  M = "LA"  or else  M = "ULD"  then  CHARGER( MOT, E, INDIRECT => FALSE );
    elsif  M = "LID"  or else  M = "LIA"  or else  M = "ULID"  then  CHARGER( MOT, E, INDIRECT => TRUE );
    elsif  M = "LW"  then  CHARGER( DEMI_SIGNE, E, INDIRECT => FALSE );
    elsif  M = "ULW"  then  CHARGER( DEMI, E, INDIRECT => FALSE );
    elsif  M = "LIW"  then  CHARGER( DEMI_SIGNE, E, INDIRECT => TRUE );
    elsif  M = "ULIW"  then  CHARGER( DEMI, E, INDIRECT => TRUE );
    elsif  M = "LB"  then  CHARGER( OCTET_SIGNE, E, INDIRECT => FALSE );
    elsif  M = "ULB"  then  CHARGER( OCTET, E, INDIRECT => FALSE );
    elsif  M = "LIB"  then  CHARGER( OCTET_SIGNE, E, INDIRECT => TRUE );
    elsif  M = "ULIB"  then  CHARGER( OCTET, E, INDIRECT => TRUE );

		--	rangements

    elsif  M = "SD"  or else  M = "SA"  then  RANGER( MOT, E, INDIRECT => FALSE );
    elsif  M = "SID"  or else  M = "SIA"  then  RANGER( MOT, E, INDIRECT => TRUE );
    elsif  M = "SW"  then  RANGER( DEMI, E, INDIRECT => FALSE );
    elsif  M = "SIW"  then  RANGER( DEMI, E, INDIRECT => TRUE );
    elsif  M = "SB"  then  RANGER( OCTET, E, INDIRECT => FALSE );
    elsif  M = "SIB"  then  RANGER( OCTET, E, INDIRECT => TRUE );

		--	entiers

    elsif  M = "ADD"  then  DEUX( O_ADD, CONTROLE => TRUE );
    elsif  M = "SUB"  then
      if  SUIVI_DE( 1, "INC" )  and then  SUIVI_DE( 2, "CLAMP0" )  then  LONGUEUR;  else  DEUX( O_SUB, CONTROLE => TRUE );  end if;
    elsif  M = "INC"  and then  SUIVI_DE( -1, "SUB" )  and then  SUIVI_DE( 1, "CLAMP0" )  then  null;
    elsif  M = "CLAMP0"  and then  SUIVI_DE( -1, "INC" )  and then  SUIVI_DE( -2, "SUB" )  then  null;
    elsif  M = "ET"  then  DEUX( O_AND, CONTROLE => FALSE );
    elsif  M = "OU"  then  DEUX( O_ORR, CONTROLE => FALSE );
    elsif  M = "OUX"  then  DEUX( O_EOR, CONTROLE => FALSE );
    elsif  M = "NON"  then  LDR( RA, PILE );  OP( O_MVN, RA, 0, RG( RA ) );  STR( RA, PILE );
    elsif  M = "INC"  or else  M = "DEC"  then
      LDR( RA, PILE );
      if  M = "INC"  then  OP( O_ADD, RA, RA, IMM( 1 ), DRAPEAUX => TRUE );
      else  OP( O_SUB, RA, RA, IMM( 1 ), DRAPEAUX => TRUE );
      end if;
      LEVER( "ne", VS );
      STR( RA, PILE );
    elsif  M = "NEG"  then
      LDR( RA, PILE );  OP( O_RSB, RA, RA, IMM( 0 ), DRAPEAUX => TRUE );  LEVER( "ne", VS );  STR( RA, PILE );
    elsif  M = "ABS"  then
      LDR( RA, PILE );
      OP( O_CMP, 0, RA, IMM( 0 ) );
      OP( O_RSB, RA, RA, IMM( 0 ), LT, DRAPEAUX => TRUE );
      LEVER( "ne", VS );
      STR( RA, PILE );
    elsif  M = "CLAMP0"  then
      LDR( RA, PILE );  OP( O_BIC, RA, RA, RG( RA, ASR, 31 ) );  STR( RA, PILE );
    elsif  M = "MUL"  then
      DEPILER( RA );
      LDR( RB, PILE );
      DD( 16#E0C32190# );										--| smull r2, r3, r0, r1
      OP( O_CMP, 0, RD, RG( RC, ASR, 31 ) );								--| mot haut : le signe du bas ?
      LEVER( "ne", NE );
      STR( RC, PILE );
    elsif  M = "DIV"  or else  M = "REMI"  or else  M = "MODI"  then  DIVISION( M );
    elsif  M = "CVTIX"  then  RAPPORT( ARRONDI => FALSE );
    elsif  M = "CVTXI"  then  RAPPORT( ARRONDI => TRUE );

		--	bits

    elsif  M = "SHL"  then  DECALER( LSL );
    elsif  M = "SHR"  then  DECALER( LSR );
    elsif  M = "SAR"  then  DECALER( ASR );
    elsif  M = "UBFX"  or else  M = "SBFX"  then								--| mot, position, largeur
      DEPILER( RD );
      DEPILER( RC );
      LDR( RA, PILE );
      OP( O_ADD, RC, RC, RG( RD ) );
      OP( O_RSB, RC, RC, IMM( 32 ) );									--| le champ en haut du mot, puis en bas
      OP( O_RSB, RD, RD, IMM( 32 ) );
      OP( O_MOV, RA, 0, RR( RA, LSL, RC ) );
      if  M = "UBFX"  then  OP( O_MOV, RA, 0, RR( RA, LSR, RD ) );
      else  OP( O_MOV, RA, 0, RR( RA, ASR, RD ) );
      end if;
      STR( RA, PILE );
    elsif  M = "BFI"  then										--| mot, valeur, largeur, position
      DEPILER( RC );
      DEPILER( RD );
      DEPILER( RA );
      OP( O_MVN, RB, 0, IMM( 0 ) );
      OP( O_MVN, RB, 0, RR( RB, LSL, RD ) );								--| largeur bits a 1
      OP( O_AND, RA, RA, RG( RB ) );
      LDR( IP, PILE );
      OP( O_BIC, IP, IP, RR( RB, LSL, RC ) );
      OP( O_ORR, IP, IP, RR( RA, LSL, RC ) );
      STR( IP, PILE );

		--	flottants

    elsif  M = "FADD"  then  FLOTTANT_2( 16#EE300A20# );								--| vadd.f32 s0, s0, s1
    elsif  M = "FSUB"  then  FLOTTANT_2( 16#EE300A60# );								--| vsub.f32
    elsif  M = "FMUL"  then  FLOTTANT_2( 16#EE200A20# );								--| vmul.f32
    elsif  M = "FDIV"  then  FLOTTANT_2( 16#EE800A20# );								--| vdiv.f32
    elsif  M = "FNEG"  then  FLOTTANT_1( 16#EEB10A40# );								--| vneg.f32 s0, s0
    elsif  M = "FABS"  then  FLOTTANT_1( 16#EEB00AC0# );								--| vabs.f32
    elsif  M = "CVTIF"  then  FLOTTANT_1( 16#EEB80AC0# );								--| vcvt.f32.s32
    elsif  M = "CVTFI"  then  FLOTTANT_1( 16#EEBD0AC0# );								--| vcvt.s32.f32	vers zero
    elsif  M = "CVTFIR"  then  FLOTTANT_1( 16#EEBD0A40# );								--| vcvtr.s32.f32	au plus pres
    elsif  M = "FEXP"  then
      DEPILER( RC );
      DD( 16#ED9B0A00# );
      CONSTANTE( RA, 16#3F800000# );									--| 1.0
      DD( 16#EE000A90# );										--| vmov s1, r0
      OP( O_CMP, 0, RC, IMM( 0 ) );
      PLUS_LOIN( 4, EQ );
      DD( 16#EE600A80# );										--| vmul.f32 s1, s1, s0
      OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
      PLUS_LOIN( -2, NE );
      DD( 16#ED4B0A00# );										--| vstr s1, [ r11 ]

		--	comparaisons ; les flottantes rendent faux sur NaN, sauf FCNE

    elsif  M = "CEQ"  then  COMPARER( EQ, FLOTTANT => FALSE );
    elsif  M = "CNE"  then  COMPARER( NE, FLOTTANT => FALSE );
    elsif  M = "CGT"  then  COMPARER( GT, FLOTTANT => FALSE );
    elsif  M = "CGE"  then  COMPARER( GE, FLOTTANT => FALSE );
    elsif  M = "CLT"  then  COMPARER( LT, FLOTTANT => FALSE );
    elsif  M = "CLE"  then  COMPARER( LE, FLOTTANT => FALSE );
    elsif  M = "FCEQ"  then  COMPARER( EQ, FLOTTANT => TRUE );
    elsif  M = "FCNE"  then  COMPARER( NE, FLOTTANT => TRUE );
    elsif  M = "FCGT"  then  COMPARER( GT, FLOTTANT => TRUE );
    elsif  M = "FCGE"  then  COMPARER( GE, FLOTTANT => TRUE );
    elsif  M = "FCLT"  then  COMPARER( MI, FLOTTANT => TRUE );
    elsif  M = "FCLE"  then  COMPARER( LS, FLOTTANT => TRUE );

		--	branchements, appels

    elsif  M = "BRA"  then  SAUTER( CIBLE( M ) );
    elsif  M = "BEGIN_BLOC_DEF"  then  SAUTER( ADRESSE_DE( "IMAGES.skip" ) );
    elsif  M = "PRO"  then  SAUTER( ADRESSE_DE( "post" ) );
    elsif  M = "BT"  or else  M = "BF"  then
      DEPILER( RA );
      OP( O_CMP, 0, RA, IMM( 0 ) );
      if  M = "BT"  then  SAUTER( CIBLE( M ), NE );  else  SAUTER( CIBLE( M ), EQ );  end if;
    elsif  M = "CALL"  then  APPELER_EN;  SAUTER( ENTREE );
    elsif  M = "CALLI"  then  DEPILER( RA );  APPELER_EN;  OP( O_MOV, PC, 0, RG( RA ) );
    elsif  M = "RTD"  then
      if  OPV( E, 1, 0 ) < 0  then
        FAULT( "RTD : prm_size negatif" );
      end if;
      AJOUTER( PILE, - OPV( E, 1, 0 ) );
      DD( 16#E49DF004# );										--| ldr pc, [ sp ], #4

		--	cadres

    elsif  M = "LINK"  then  ENTRER( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );
    elsif  M = "ELB"  then  ENTRER( OPV( E, 1, 0 ), SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "loc_siz" ) ) );
    elsif  M = "UNLINK"  then  SORTIR( OPV( E, 1, 0 ), RENDRE => FALSE );
    elsif  M = "UNLINKR"  then  SORTIR( OPV( E, 1, 0 ), RENDRE => TRUE );

		--	co-pile, tas

    elsif  M = "CO_VAR"  then										--| taille -> adresse ; faute si LIM_CSP est passee
      LDR( RA, PILE );
      LDR( RB, DISPLAY, LIM_CSP );
      OP( O_SUB, RB, RB, RG( CSP ), DRAPEAUX => TRUE );
      LEVER( "se", CC );
      OP( O_CMP, 0, RA, RG( RB ) );
      LEVER( "se", HI );
      OP( O_ADD, RA, RA, IMM( 7 ) );
      OP( O_BIC, RA, RA, IMM( 7 ) );
      STR( CSP, PILE );
      OP( O_ADD, CSP, CSP, RG( RA ) );
    elsif  M = "HEAP_ALLOC"  then									--| le tas est aligne sur sa taille : la place qui reste
      LDR( RA, PILE );										--| est l'adresse modulo cette taille
      OP( O_SUB, RB, TAS, IMM( 8 ) );
      OP( O_MOV, RB, 0, RG( RB, LSL, 32 - BITS_TAS ) );
      OP( O_CMP, 0, RA, RG( RB, LSR, 32 - BITS_TAS ) );
      LEVER( "se", HI );
      OP( O_ADD, RA, RA, IMM( 7 ) );
      OP( O_BIC, RA, RA, IMM( 7 ) );
      OP( O_SUB, TAS, TAS, RG( RA ) );
      STR( TAS, PILE );

		--	blocs

    elsif  M = "BLKMOV"  then										--| source, longueur, destination
      DEPILER( RS );
      DEPILER( RC );
      DEPILER( RT );
      OP( O_ORR, RA, RS, RG( RT ) );									--| tout est multiple de 4 : mot a mot
      OP( O_ORR, RA, RA, RG( RC ) );
      OP( O_TST, 0, RA, IMM( 3 ) );
      PLUS_LOIN( 7, NE );
      OP( O_SUB, RC, RC, IMM( 4 ), DRAPEAUX => TRUE );							--| A :
      DD( 16#24943004# );										--| ldrcs r3, [ r4 ], #4
      DD( 16#24853004# );										--| strcs r3, [ r5 ], #4
      PLUS_LOIN( -3, HI );
      PLUS_LOIN( 7 );
      DD( 16#E1A00000# );										--| nop
      OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );							--| B :
      DD( 16#24D43001# );										--| ldrbcs r3, [ r4 ], #1
      DD( 16#24C53001# );										--| strbcs r3, [ r5 ], #1
      PLUS_LOIN( -3, HI );
      DD( 16#E1A00000# );
    elsif  M = "BLKAND"  then  BLOC_LOGIQUE( O_AND );
    elsif  M = "BLKOU"  then  BLOC_LOGIQUE( O_ORR );
    elsif  M = "BLKOUX"  then  BLOC_LOGIQUE( O_EOR );
    elsif  M = "BLKNOT"  then										--| longueur, adresse : des booleens
      DEPILER( RC );
      DEPILER( RT );
      OP( O_CMP, 0, RC, IMM( 0 ) );
      PLUS_LOIN( 6, EQ );
      MEM( TRUE, OCTET, RA, RT, 0 );									--| A :
      OP( O_EOR, RA, RA, IMM( 1 ) );
      OCTET_SUIVANT( FALSE, RA, RT );
      OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
      PLUS_LOIN( -4, NE );
    elsif  M = "BLKCMP"  then										--| 1 si les deux blocs sont egaux
      DEPILER( RS );
      DEPILER( RC );
      DEPILER( RT );
      OP( O_CMP, 0, RC, IMM( 0 ) );
      PLUS_LOIN( 7, EQ );
      OCTET_SUIVANT( TRUE, RA, RS );									--| A :
      OCTET_SUIVANT( TRUE, RB, RT );
      OP( O_CMP, 0, RA, RG( RB ) );
      PLUS_LOIN( 3, NE );
      OP( O_SUB, RC, RC, IMM( 1 ), DRAPEAUX => TRUE );
      PLUS_LOIN( -5, NE );
      OP( O_MOV, RA, 0, IMM( 0 ) );									--| B : EQ si tout a ete parcouru
      OP( O_MOV, RA, 0, IMM( 1 ), EQ );
      EMPILER;
    elsif  M = "LEXCMP"  then  COMPARER_LEXICAL( OPV( E, 1, 4 ), OPV( E, 2, 0 ) );

		--	exceptions, taches

    elsif  M = "EXC_MACH"  then  NOTER_LE_CONTEXTE( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );
    elsif  M = "EXC_RAISE"  then  REPRENDRE_LE_CONTEXTE( OPV( E, 1, 0 ) );
    elsif  M = "SYS_CTX_SAVE"  then  SAUVER_LA_TACHE;
    elsif  M = "SYS_CTX_RESTORE"  then  REPRENDRE_LA_TACHE;

		--	systeme

    elsif  M = "SYS_EXIT"  then
      CONSTANTE( RA, OPV( E, 1, 0 ) );
      SYSTEME( 248 );										--| exit_group
    elsif  M = "SYS_CLOCK_GETTIME"  then
      DEPILER( RB );										--| secondes, nanosecondes : deux mots
      OP( O_MOV, RA, 0, IMM( 0 ) );
      SYSTEME( 263 );
    elsif  M = "SYS_PUT_CHAR"  then
      OP( O_MOV, RA, 0, IMM( 1 ) );
      OP( O_MOV, RB, 0, RG( PILE ) );
      OP( O_MOV, RC, 0, IMM( 1 ) );
      SYSTEME( 4 );
      AJOUTER( PILE, -4 );
    elsif  M = "SYS_PUT_STR"  then
      CHAINE_DE( AVEC_NUL => FALSE );
      OP( O_MOV, RA, 0, IMM( 1 ) );
      SYSTEME( 4 );
    elsif  M = "SYS_GET_CHAR"  then									--| terminal sans echo ni attente de fin de ligne
      AJOUTER( SP, -64 );
      TERMIOS( 16#5401# );										--| TCGETS
      LDR( RA, SP, 12 );
      OP( O_BIC, RA, RA, IMM( 10 ) );									--| ICANON, ECHO
      STR( RA, SP, 12 );
      TERMIOS( 16#5402# );										--| TCSETS
      DEPILER( RB );
      OP( O_MOV, RA, 0, IMM( 0 ) );
      OP( O_MOV, RC, 0, IMM( 1 ) );
      SYSTEME( 3 );
      LDR( RA, SP, 12 );
      OP( O_ORR, RA, RA, IMM( 10 ) );
      STR( RA, SP, 12 );
      TERMIOS( 16#5402# );
      AJOUTER( SP, 64 );
    elsif  M = "SYS_GET_STR"  then									--| chaine, adresse du nombre de caracteres
      CHAINE_DE( AVEC_NUL => FALSE );
      OP( O_MOV, RA, 0, IMM( 0 ) );
      SYSTEME( 3 );
      DEPILER( RS );
      OP( O_SUB, RA, RA, IMM( 1 ) );									--| sans la fin de ligne
      STR( RA, RS );
    elsif  M = "SYS_FILE_CREATE"  then
      CHAINE_DE( AVEC_NUL => TRUE );
      CONSTANTE( RB, 16#242# );									--| O_RDWR, O_CREAT, O_TRUNC
      CONSTANTE( RC, 16#1C0# );
      SYSTEME( 5 );
      EMPILER;
    elsif  M = "SYS_FILE_OPEN"  then
      CHAINE_DE( AVEC_NUL => TRUE );
      OP( O_MOV, RS, 0, RG( RA ) );
      OP( O_MOV, RB, 0, IMM( 2 ) );									--| O_RDWR
      OP( O_MOV, RC, 0, IMM( 0 ) );
      SYSTEME( 5 );
      OP( O_CMP, 0, RA, IMM( 0 ) );
      PLUS_LOIN( 4, GE );
      OP( O_MOV, RA, 0, RG( RS ) );									--| sinon, en lecture seule
      OP( O_MOV, RB, 0, IMM( 0 ) );
      DD( 16#EF000000# );
      EMPILER;
    elsif  M = "SYS_FILE_DELETE"  then  CHAINE_DE( AVEC_NUL => TRUE );  SYSTEME( 10 );  EMPILER;
    elsif  M = "SYS_FILE_CLOSE"  then  DEPILER( RA );  SYSTEME( 6 );  EMPILER;
    elsif  M = "SYS_FILE_READ"  or else  M = "SYS_FILE_WRITE"  then
      DEPILER( RA );
      DEPILER( RB );
      DEPILER( RC );
      if  M = "SYS_FILE_READ"  then  SYSTEME( 3 );  else  SYSTEME( 4 );  end if;
      EMPILER;
    elsif  M = "SYS_FILE_SET_POS"  then
      DEPILER( RA );
      DEPILER( RB );
      OP( O_MOV, RC, 0, IMM( 0 ) );
      SYSTEME( 19 );
      EMPILER;
    elsif  M = "SYS_FILE_GET_POS"  then
      DEPILER( RA );
      OP( O_MOV, RB, 0, IMM( 0 ) );
      OP( O_MOV, RC, 0, IMM( 1 ) );
      SYSTEME( 19 );
      EMPILER;
    elsif  M = "SYS_FILE_GET_SIZE"  then
      DEPILER( RT );
      OP( O_MOV, RA, 0, RG( RT ) );
      OP( O_MOV, RB, 0, IMM( 0 ) );
      OP( O_MOV, RC, 0, IMM( 1 ) );
      SYSTEME( 19 );
      OP( O_MOV, RS, 0, RG( RA ) );									--| position courante
      OP( O_MOV, RA, 0, RG( RT ) );
      OP( O_MOV, RB, 0, IMM( 0 ) );
      OP( O_MOV, RC, 0, IMM( 2 ) );
      DD( 16#EF000000# );
      EMPILER;
      OP( O_MOV, RA, 0, RG( RT ) );
      OP( O_MOV, RB, 0, RG( RS ) );
      OP( O_MOV, RC, 0, IMM( 0 ) );
      DD( 16#EF000000# );

    elsif  M( M'LAST ) = 'Q'  then
      FAULT( M & " : acces de 64 bits dans le profil P32" );
    else
      FAULT( "instruction inconnue : " & M );
    end if;

  end	ENCODE;
	------


			-------
  function		SIZE_OF		( E :IR.ELT_ID )		return SYMBOLS.VALUE_TYPE
  is			-------
  begin
    if  IR.KIND_OF( E ) /= IR.MACRO_CALL  then
      return  0;
    end if;
    A_BLANC := TRUE;
    COMPTE  := 0;
    ENCODE( E );
    A_BLANC := FALSE;
    return  COMPTE;

  end	SIZE_OF;
	-------


			----
  procedure		MMAP		( TAILLE, DRAPEAUX :VALEUR )							--| anonyme, lecture et ecriture ; adresse dans r0
  is			----
  begin
    OP( O_MOV, RA, 0, IMM( 0 ) );
    CONSTANTE( RB, TAILLE );
    OP( O_MOV, RC, 0, IMM( 3 ) );
    CONSTANTE( RD, DRAPEAUX );
    OP( O_MVN, RS, 0, IMM( 0 ) );
    OP( O_MOV, RT, 0, IMM( 0 ) );
    SYSTEME( 192 );											--| mmap2
  end	MMAP;
	----


			--------
  procedure		PROLOGUE
  is			--------
    T0	:constant INTEGER	:= TOP;
  begin
    PLUS_LOIN( 1 + ( TAILLE_DIV_32 + TAILLE_DIV_64 ) / 4 );
    SOUS_PROGRAMMES;
		--  tas : deux fois sa taille, dont on garde le bloc aligne
    MMAP( 2 ** ( BITS_TAS + 1 ), 16#4022# );								--| MAP_PRIVATE, MAP_ANONYMOUS, MAP_NORESERVE
    OP( O_ADD, TAS, RA, IMM( 2 ** ( BITS_TAS + 1 ) ) );
    OP( O_MOV, TAS, 0, RG( TAS, LSR, BITS_TAS ) );
    OP( O_MOV, TAS, 0, RG( TAS, LSL, BITS_TAS ) );
		--  pile des retours, pile de donnees, co-pile
    MMAP( TAILLE_ZONE, 16#4022# );
    OP( O_ADD, SP, RA, IMM( TAILLE_RETOURS ) );
    OP( O_MOV, DISPLAY, 0, RG( SP ) );
    OP( O_ADD, PILE, DISPLAY, IMM( 256 ) );								--| FP( 0 )
    STR( PILE, DISPLAY );
    OP( O_ADD, CSP, SP, IMM( TAILLE_DATA ) );
    OP( O_SUB, RB, CSP, IMM( R_DSP ) );
    STR( RB, DISPLAY, LIM_DSP );
    OP( O_ADD, RB, RA, IMM( R_RSP ) );
    STR( RB, DISPLAY, LIM_RSP );
    OP( O_ADD, RB, RA, IMM( TAILLE_ZONE ) );
    OP( O_SUB, RB, RB, IMM( 4 * 1024 * 1024 ) );
    STR( RB, DISPLAY, LIM_CSP );
    STR( CSP, CSP );
    OP( O_MOV, CSP_CADRE, 0, RG( CSP ) );
    OP( O_ADD, CSP, CSP, IMM( 8 ) );
    if  TOP - T0 /= TRAITS.PROLOGUE_SIZE  then
      FAULT( "amorcage armv6 : longueur" & INTEGER'IMAGE( TOP - T0 ) );
    end if;

  end	PROLOGUE;
	--------


	------------
end	ARMV6_TARGET;
	------------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
