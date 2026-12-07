------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with MACHINE_CODE;
use  MACHINE_CODE;
			-------
	package body	TASKING
			-------
is

			-- CONTEXTE : le bloc de CTX_SAVE / CTX_RESTORE (24 mots), suivi des deux cellules du
			-- niveau 0 propres a chaque tache, que le run-time echange a la commutation (V8, §7).

  PC		:constant	:=  0;									-- point de reprise
  DSP		:constant	:=  1;									-- sommet de la pile data
  RSP		:constant	:=  2;									-- sommet de la pile des retours
  CFP		:constant	:=  3;									-- frame de co-pile
  CSP		:constant	:=  4;									-- sommet de co-pile
  DR		:constant	:=  5;
  LIM_DSP		:constant	:=  6;
  LIM_RSP		:constant	:=  7;
  LIM_CSP		:constant	:=  8;
  DISPLAY		:constant	:=  9;									-- DISPLAY[0..14] : mots 9 a 23
  EXC_TOP		:constant	:= 24;									-- STANDARD.EXCEPTIONS_TOP_CTX de la tache
  EXC_CURRENT	:constant	:= 25;									-- STANDARD.EXCEPTIONS_CURRENT de la tache

  R_DSP		:constant	:= 1024;								-- reserves gelees par la V8 ([Q14])
  R_RSP		:constant	:=  256;
  R_CSP		:constant	:= 1024;

  type CONTEXTE		is array( 0 .. 25 ) of LONG_INTEGER;

  type BLOC		is array( NATURAL range <> ) of LONG_INTEGER;
  type ACCES_BLOC		is access BLOC;

  type DESCRIPTEUR		is record
			  CTX	: CONTEXTE;
			  MEMOIRE	: ACCES_BLOC;							-- piles et co-pile ; null pour le principal
			end record;

  COURANT		: POINT;


			-- CODE MACHINE (LLIR seulement)

		-------------
  procedure	PHOTOGRAPHIER	( BLK :SYSTEM.ADDRESS )						-- appelee par CREER seulement
  is		-------------
  begin
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -8 );							-- @BLK
    ASM_OP_0'( OPCODE=> SYS_CTX_SAVE );
    ASM_OP_0'( OPCODE=> DROP );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> 0, OFS=> 0 );						-- DISPLAY[1] de l'appelant de CREER : CREER et cette
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 80 );					-- procedure, de niveau 1, l'ont sauve tour a tour

  end	PHOTOGRAPHIER;
	-------------


		--------
  procedure	COMMUTER	( DE, VERS :SYSTEM.ADDRESS )						-- DE a -8, VERS a -16
  is		--------
  begin
    ASM_OP_S'( OPCODE=> LA, CELLULE=> EXCEPTIONS_TOP_CTX );						-- cellules du niveau 0 de la tache sortante
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 192 );
    ASM_OP_S'( OPCODE=> LA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 200 );
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -8 );
    ASM_OP_0'( OPCODE=> SYS_CTX_SAVE );								-- 0 : on vient de ranger ; 1 : on est repris
    ASM_OP_B'( OPCODE=> BT, CIBLE=> 0 );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> -16, OFS=> 192 );					-- cellules du niveau 0 de la tache entrante
    ASM_OP_S'( OPCODE=> SA, CELLULE=> EXCEPTIONS_TOP_CTX );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> -16, OFS=> 200 );
    ASM_OP_S'( OPCODE=> SA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -16 );
    ASM_OP_0'( OPCODE=> SYS_CTX_RESTORE );

  end	COMMUTER;
	--------


			-------------
  function		POINT_COURANT						return POINT
  is			-------------
  begin
    return  COURANT;
  end	POINT_COURANT;
	-------------


			--------
  procedure		BASCULER		( VERS :POINT )
  is			--------
    DE	: POINT	:= COURANT;
  begin
    if  VERS /= DE  then
      COURANT := VERS;
      COMMUTER( DE.CTX'ADDRESS, VERS.CTX'ADDRESS );
    end if;

  end	BASCULER;
	--------


			-----
  function		CREER		( ENTREE	:SYSTEM.ADDRESS;
				  TAILLE	:NATURAL	:= TAILLE_PAR_DEFAUT )	return POINT
  is			-----
    MOTS	:constant NATURAL	:= TAILLE / 8;
    HUIT	:constant NATURAL	:= MOTS / 8;							-- un huitieme du bloc, en mots
    P	: POINT		:= new DESCRIPTEUR;
    BASE	: LONG_INTEGER;
    COP	: LONG_INTEGER;
  begin
    P.MEMOIRE := new BLOC( 0 .. MOTS - 1 );
    BASE := LONG_INTEGER( P.MEMOIRE( 0 )'ADDRESS );
    COP  := BASE + LONG_INTEGER( 8 * 6 * HUIT );							-- co-pile : les deux derniers huitiemes

    PHOTOGRAPHIER( P.CTX'ADDRESS );									-- pour le display du createur

    P.CTX( PC )	 := LONG_INTEGER( ENTREE );
    P.CTX( DSP )	 := BASE;									-- cellule factice ; le premier push ecrit en BASE + 8
    P.CTX( RSP )	 := COP;									-- pile des retours : descend depuis la co-pile
    P.MEMOIRE( 6 * HUIT ) := COP;									-- cellule de chainage de la co-pile
    P.CTX( CFP )	 := COP;
    P.CTX( CSP )	 := COP + 8;
    P.CTX( DR )	 := 0;
    P.CTX( LIM_DSP ) := BASE + LONG_INTEGER( 8 * 5 * HUIT ) - R_DSP;				-- pile data : cinq huitiemes
    P.CTX( LIM_RSP ) := BASE + LONG_INTEGER( 8 * 5 * HUIT ) + R_RSP;				-- retours : un huitieme
    P.CTX( LIM_CSP ) := BASE + LONG_INTEGER( 8 * MOTS ) - R_CSP;
    P.CTX( EXC_TOP )	   := 0;								-- l'enveloppe d'une tache traite toute exception
    P.CTX( EXC_CURRENT ) := 0;
    return  P;

  end	CREER;
	-----


begin
  COURANT := new DESCRIPTEUR;										-- le point du programme principal

end	TASKING;
	-------
