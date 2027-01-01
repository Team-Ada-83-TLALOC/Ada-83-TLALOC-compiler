------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( TARGET_CODE.EMITS )

					--------------
package body				RISCV64_TARGET
is					--------------

  use IR;												--| operateurs ELT_KIND / OPERAND_TAG (LRM 8.4)

  --|  Transcription MOT DE 32 BITS PAR MOT de codi_riscv64.finc v2 (28-29 aout 2026),
  --|  la table entiere en une livraison : les sequences fixes sont transcrites
  --|  MECANIQUEMENT (gen_ada.py : lecture du codi, expansion des sous-macros,
  --|  resolution des branchements B-type, desassemblage capstone de controle) ;
  --|  les macros parametrees (QUAD_CONST, acces [a0+disp], LINK, RTD, EXC_*, LEXCMP)
  --|  sont ecrites a la main sur le modele d'ARM64_TARGET et confrontees a
  --|  l'emulateur du codi par un programme gnat (tst_rv.adb).
  --|  Contrat SIZE_OF = ENCODE : aucune taille ne depend d'une adresse.
  --|  LI/LIF : QC_LEN(val) ; LCA/LSPA : QUAD_ADDR taille fixe (lui + addiw) ;
  --|  BRA : auipc + jalr (8) ; CALL : 24 fixes (adresse de retour auipc-relative,
  --|  micro-pile sp de 16 octets par appel, deroulee par EXC_RAISE).

  --|  Registres (codi tete) : s0 = x8 sommet de pile de travail, sp = x2 micro-pile
  --|  des retours (16 par appel), s1 = x9 display, s2 = x18 haut de co-pile,
  --|  s3 = x19 frame de co-pile, s4 = x20 haut du tas ; a0..a5 = x10..x15 ;
  --|  t0..t2 = x5..x7 scratch. Une instruction = un mot de 32 bits (DD).
  --|  Ada 83 n'a pas d'operateurs de bits : les champs d'un mot sont COMPOSES
  --|  PAR ADDITION (rd bits 7-11 = * 128, rs1 bits 15-19 = * 32768, rs2 et imm12
  --|  bits 20-31 = * 1048576, hi20 bits 12-31 = * 4096, imm[11:5] de S-type
  --|  bits 25-31 = * 33554432). 'and 0xFFF' = mod 4096 (complement a deux) ;
  --|  'shr 12' de fasmg est ARITHMETIQUE (plancher) : ( V - V mod 4096 ) / 4096.

			--
  procedure		DD		( V :SYMBOLS.VALUE_TYPE )					--| un mot d'instruction
  is			--
    U			: SYMBOLS.VALUE_TYPE	:= V;
  begin
    for  I in 1 .. 4  loop
      B( INTEGER( U mod 256 ) );
      U := ( U - ( U mod 256 ) ) / 256;
    end loop;

  end	DD;
	--

  --|  Immediat 12 bits signe (addi/ld) : lo12s dans -2048..2047 et hi20 compense
  --|  (lui/auipc) tels que hi20 * 4096 + lo12s = V (codi : lo12 = V and 0xFFF,
  --|  bit 11 -> lo12 - 0x1000 et hi20 = (V - lo12s) shr 12).

			-----
  function		LO12S		( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			-----
    L			: constant SYMBOLS.VALUE_TYPE	:= V mod 4096;
  begin
    if  L >= 2048  then
      return  L - 4096;
    end if;
    return  L;
  end	LO12S;
	-----

			----
  function		HI20		( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			----
  begin
    return  ( ( V - LO12S( V ) ) / 4096 ) mod 1048576;						--| and 0xFFFFF
  end	HI20;
	----

			-----
  function		IMM12		( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			-----										--| (V and 0xFFF) shl 20 : I-type
  begin
    return  ( V mod 4096 ) * 1048576;
  end	IMM12;
	-----

			----
  function		SIMM		( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			----										--| S-type : imm[11:5] bits 25-31, imm[4:0] bits 7-11
    I			: constant SYMBOLS.VALUE_TYPE	:= V mod 4096;
  begin
    return  ( I / 32 ) * 33554432 + ( I mod 32 ) * 128;
  end	SIMM;
	----

  --|  QUAD_CONST rd, val (codi) : addi (12 bits) ; lui + addiw si lo12 /= 0
  --|  (32 bits) ; sinon 32 bits hauts (addi, ou lui + addi si lo12 /= 0) puis
  --|  trois slli 11/11/10 chacun suivi d'un addi si le chunk est non nul.
  --|  Taille = fonction de val SEULE (contrat SIZE_OF : val est un immediat ou
  --|  un offset de P2, jamais une adresse - les adresses passent par QUAD_ADDR).

			------
  function		QC_LEN		( V :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			------
    N			: SYMBOLS.VALUE_TYPE;
    LO32		: SYMBOLS.VALUE_TYPE;
    HI32		: SYMBOLS.VALUE_TYPE;
  begin
    if  V >= -2048  and then  V <= 2047  then
      return  4;
    elsif  V >= -2147483648  and then  V <= 2147483647  then
      if  LO12S( V ) = 0  then
        return  4;
      end if;
      return  8;
    end if;
    LO32 := V mod 4294967296;
    HI32 := ( V - LO32 ) / 4294967296;								--| hi32s (signe, plancher)
    if  HI32 >= -2048  and then  HI32 <= 2047  then
      N := 4;
    elsif  LO12S( HI32 ) = 0  then
      N := 4;
    else
      N := 8;
    end if;
    N := N + 12;											--| trois slli
    if  LO32 / 2097152 /= 0  then									--| ca = lo32 shr 21 (11 bits)
      N := N + 4;
    end if;
    if  ( LO32 / 1024 ) mod 2048 /= 0  then								--| cb
      N := N + 4;
    end if;
    if  LO32 mod 1024 /= 0  then									--| cc
      N := N + 4;
    end if;
    return  N;

  end	QC_LEN;
	------

			------------
  procedure		E_QUAD_CONST	( RD, V :SYMBOLS.VALUE_TYPE )
  is			------------
    RDF			: constant SYMBOLS.VALUE_TYPE	:= RD * 128 + RD * 32768;				--| rd et rs1 = rd
    LO32		: SYMBOLS.VALUE_TYPE;
    HI32		: SYMBOLS.VALUE_TYPE;
    C			: SYMBOLS.VALUE_TYPE;
  begin
    if  V >= -2048  and then  V <= 2047  then
      DD( 16#13# + IMM12( V ) + RD * 128 );								--| addi rd, x0, val
      return;
    elsif  V >= -2147483648  and then  V <= 2147483647  then
      DD( 16#37# + HI20( V ) * 4096 + RD * 128 );							--| lui rd, hi20
      if  LO12S( V ) /= 0  then
        DD( 16#1B# + IMM12( LO12S( V ) ) + RDF );							--| addiw rd, rd, lo12s
      end if;
      return;
    end if;
    LO32 := V mod 4294967296;
    HI32 := ( V - LO32 ) / 4294967296;
    if  HI32 >= -2048  and then  HI32 <= 2047  then
      DD( 16#13# + IMM12( HI32 ) + RD * 128 );								--| addi rd, x0, hi32s
    else
      DD( 16#37# + HI20( HI32 ) * 4096 + RD * 128 );							--| lui rd, hi20h
      if  LO12S( HI32 ) /= 0  then
        DD( 16#13# + IMM12( LO12S( HI32 ) ) + RDF );							--| addi rd, rd, lo12hs
      end if;
    end if;
    DD( 16#1013# + 11 * 1048576 + RDF );								--| slli rd, rd, 11
    C := LO32 / 2097152;
    if  C /= 0  then
      DD( 16#13# + C * 1048576 + RDF );									--| addi rd, rd, ca
    end if;
    DD( 16#1013# + 11 * 1048576 + RDF );								--| slli rd, rd, 11
    C := ( LO32 / 1024 ) mod 2048;
    if  C /= 0  then
      DD( 16#13# + C * 1048576 + RDF );									--| addi rd, rd, cb
    end if;
    DD( 16#1013# + 10 * 1048576 + RDF );								--| slli rd, rd, 10
    C := LO32 mod 1024;
    if  C /= 0  then
      DD( 16#13# + C * 1048576 + RDF );									--| addi rd, rd, cc
    end if;

  end	E_QUAD_CONST;
	------------

			-----------
  procedure		E_QUAD_ADDR	( RD, V :SYMBOLS.VALUE_TYPE )					--| adresse : TAILLE FIXE 8 (lui + addiw)
  is			-----------
  begin
    if  V < 0  or else  V > 16#7FFFFFFF#  then
      FAULT( "QUAD_ADDR : adresse hors 31 bits" );							--| assert du codi
    end if;
    DD( 16#37# + HI20( V ) * 4096 + RD * 128 );								--| lui rd, hi20
    DD( 16#1B# + IMM12( LO12S( V ) ) + RD * 128 + RD * 32768 );						--| addiw rd, rd, lo12
  end	E_QUAD_ADDR;
	-----------

			---
  procedure		E_B		( TARGET :SYMBOLS.VALUE_TYPE )					--| BRA : auipc t0, hi20 ; jalr x0, lo12(t0)
  is			---
    REL			: constant SYMBOLS.VALUE_TYPE	:= DEBOGAGE.CIBLE_DE_LEVEE( TARGET ) - ( ORG + SYMBOLS.VALUE_TYPE( TOP ) );	--| codi : lbl - $ + 8 = cible - adresse de l'auipc
  begin
    if  REL mod 4 /= 0  or else  REL < -2147483648  or else  REL > 2147483647  then
      FAULT( "BRA : deplacement hors plage" );								--| assert du codi
    end if;
    DD( 16#297# + HI20( REL ) * 4096 );									--| auipc t0, hi20
    DD( 16#28067# + IMM12( LO12S( REL ) ) );								--| jalr x0, lo12(t0)
  end	E_B;
	---

			----------
  procedure		E_PUSH_RAX									--| 8 octets
  is			----------
  begin
    DD( 16#00A43423# );											--| sd a0, 8(s0)
    DD( 16#00840413# );											--| addi s0, s0, 8
  end	E_PUSH_RAX;
	----------

			---------
  procedure		E_POP_RAX									--| 8 octets
  is			---------
  begin
    DD( 16#00043503# );											--| ld a0, 0(s0)
    DD( 16#FF840413# );											--| addi s0, s0, -8
  end	E_POP_RAX;
	---------

			---------
  procedure		E_POP_RBX									--| a1
  is			---------
  begin
    DD( 16#00043583# );											--| ld a1, 0(s0)
    DD( 16#FF840413# );
  end	E_POP_RBX;
	---------

			---------
  procedure		E_POP_RCX									--| a2
  is			---------
  begin
    DD( 16#00043603# );											--| ld a2, 0(s0)
    DD( 16#FF840413# );
  end	E_POP_RCX;
	---------

			---------
  procedure		E_POP_RDX									--| a3
  is			---------
  begin
    DD( 16#00043683# );											--| ld a3, 0(s0)
    DD( 16#FF840413# );
  end	E_POP_RDX;
	---------

			---------
  procedure		E_POP_RSI									--| a4
  is			---------
  begin
    DD( 16#00043703# );											--| ld a4, 0(s0)
    DD( 16#FF840413# );
  end	E_POP_RSI;
	---------

			---------
  procedure		E_POP_RDI									--| a5
  is			---------
  begin
    DD( 16#00043783# );											--| ld a5, 0(s0)
    DD( 16#FF840413# );
  end	E_POP_RDI;
	---------

  --|  LOAD_QUAD ofs, Ra, Rd / STORE_QUAD ofs, Ra, Rs du codi : ld/sd imm12
  --|  (-2048..2047) ; sinon QUAD_CONST 5, ofs ; add t0, Ra, t0 ; ld/sd 0(t0).

			-----
  function		M_LEN		( D :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			-----
  begin
    if  D >= -2048  and then  D <= 2047  then
      return  4;
    end if;
    return  QC_LEN( D ) + 8;
  end	M_LEN;
	-----

			----
  procedure		E_LQ		( OFS, RA, RD :SYMBOLS.VALUE_TYPE )				--| ld Rd, ofs(Ra)
  is			----
  begin
    if  OFS >= -2048  and then  OFS <= 2047  then
      DD( 16#3003# + IMM12( OFS ) + RA * 32768 + RD * 128 );
    else
      E_QUAD_CONST( 5, OFS );										--| t0 = ofs
      DD( 16#005002B3# + RA * 32768 );									--| add t0, Ra, t0
      DD( 16#0002B003# + RD * 128 );									--| ld Rd, 0(t0)
    end if;
  end	E_LQ;
	----

			----
  procedure		E_SQ		( OFS, RA, RS :SYMBOLS.VALUE_TYPE )				--| sd Rs, ofs(Ra)
  is			----
  begin
    if  OFS >= -2048  and then  OFS <= 2047  then
      DD( 16#3023# + SIMM( OFS ) + RS * 1048576 + RA * 32768 );
    else
      E_QUAD_CONST( 5, OFS );
      DD( 16#005002B3# + RA * 32768 );									--| add t0, Ra, t0
      DD( 16#0002B023# + RS * 1048576 );								--| sd Rs, 0(t0)
    end if;
  end	E_SQ;
	----

  --|  Display (codi FP_IN_RAX / RAX_IN_FP / FP_IN_RBP) : ld/sd 8*lvl(s1), lvl 0..31.

			-----
  procedure		E_FPA		( LVL :SYMBOLS.VALUE_TYPE )					--| ld a0, 8*lvl(s1)
  is			-----
  begin
    if  LVL < 0  or else  LVL > 31  then
      FAULT( "niveau de frame hors 0..31" );
    end if;
    E_LQ( 8 * LVL, 9, 10 );
  end	E_FPA;
	-----

			--------
  procedure		E_RAX_FP	( LVL :SYMBOLS.VALUE_TYPE )						--| sd a0, 8*lvl(s1)
  is			--------
  begin
    E_SQ( 8 * LVL, 9, 10 );
  end	E_RAX_FP;
	--------

			--------
  procedure		E_FP_RBP	( LVL :SYMBOLS.VALUE_TYPE )						--| ld s0, 8*lvl(s1)
  is			--------
  begin
    E_LQ( 8 * LVL, 9, 8 );
  end	E_FP_RBP;
	--------

			------
  function		S_BASE		( LVL :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			------
  begin
    if  LVL = -1  then
      return  8;											--| POP_RAX : adresse empilee
    end if;
    return  4;												--| FP_IN_RAX
  end	S_BASE;
	------

			------
  procedure		E_BASE		( LVL :SYMBOLS.VALUE_TYPE )					--| BASE_IN_RAX
  is			------
  begin
    if  LVL = -1  then
      E_POP_RAX;
    else
      E_FPA( LVL );
    end if;
  end	E_BASE;
	------

  --|  Acces [a0 + disp] (FETCH_* / STORE_* du codi) : imm12 (-2048..2047) ;
  --|  sinon QUAD_CONST 5, disp ; add a0, a0, t0 ; acces a 0(a0). OP = le mot
  --|  de l'acces avec imm = 0 (rs1 = a0, rd = a0 ou rs2 = a1).
  --|  FETCH_QWORD / STORE_QWORD passent par LOAD_QUAD / STORE_QUAD (t0 base).

			------
  procedure		E_LOAD		( D, OP :SYMBOLS.VALUE_TYPE )
  is			------
  begin
    if  D >= -2048  and then  D <= 2047  then
      DD( OP + IMM12( D ) );
    else
      E_QUAD_CONST( 5, D );
      DD( 16#00550533# );										--| add a0, a0, t0
      DD( OP );
    end if;
  end	E_LOAD;
	------

			-------
  procedure		E_STORE		( D, OP :SYMBOLS.VALUE_TYPE )
  is			-------
  begin
    if  D >= -2048  and then  D <= 2047  then
      DD( OP + SIMM( D ) );
    else
      E_QUAD_CONST( 5, D );
      DD( 16#00550533# );										--| add a0, a0, t0
      DD( OP );
    end if;
  end	E_STORE;
	-------

  procedure E_FETCH_UB	( D :SYMBOLS.VALUE_TYPE )							--| lbu a0
  is begin  E_LOAD( D, 16#00054503# );  end E_FETCH_UB;
  procedure E_FETCH_UW	( D :SYMBOLS.VALUE_TYPE )							--| lhu a0
  is begin  E_LOAD( D, 16#00055503# );  end E_FETCH_UW;
  procedure E_FETCH_UD	( D :SYMBOLS.VALUE_TYPE )							--| lwu a0
  is begin  E_LOAD( D, 16#00056503# );  end E_FETCH_UD;
  procedure E_FETCH_B	( D :SYMBOLS.VALUE_TYPE )							--| lb a0
  is begin  E_LOAD( D, 16#00050503# );  end E_FETCH_B;
  procedure E_FETCH_W	( D :SYMBOLS.VALUE_TYPE )							--| lh a0
  is begin  E_LOAD( D, 16#00051503# );  end E_FETCH_W;
  procedure E_FETCH_D	( D :SYMBOLS.VALUE_TYPE )							--| lw a0
  is begin  E_LOAD( D, 16#00052503# );  end E_FETCH_D;
  procedure E_FETCH_Q	( D :SYMBOLS.VALUE_TYPE )							--| ld a0 (LOAD_QUAD d, 10, 10)
  is begin  E_LQ( D, 10, 10 );  end E_FETCH_Q;
  procedure E_STORE_B	( D :SYMBOLS.VALUE_TYPE )							--| sb a1
  is begin  E_STORE( D, 16#00B50023# );  end E_STORE_B;
  procedure E_STORE_W	( D :SYMBOLS.VALUE_TYPE )							--| sh a1
  is begin  E_STORE( D, 16#00B51023# );  end E_STORE_W;
  procedure E_STORE_D	( D :SYMBOLS.VALUE_TYPE )							--| sw a1
  is begin  E_STORE( D, 16#00B52023# );  end E_STORE_D;
  procedure E_STORE_Q	( D :SYMBOLS.VALUE_TYPE )							--| sd a1 (STORE_QUAD d, 10, 11)
  is begin  E_SQ( D, 10, 11 );  end E_STORE_Q;

			-------
  procedure		E_IBASE		( LVL, D :SYMBOLS.VALUE_TYPE )					--| INDIRECT_BASE_IN_RAX
  is			-------
  begin
    E_BASE( LVL );
    E_FETCH_Q( D );
  end	E_IBASE;
	-------

  --|  Ajout d'un deplacement a a0 (LVA / LIVA) : rien si 0 ; addi imm12 ;
  --|  sinon QUAD_CONST 5 puis add a0, a0, t0.

			-----
  function		A_LEN		( D :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			-----
  begin
    if  D = 0  then
      return  0;
    elsif  D >= -2048  and then  D <= 2047  then
      return  4;
    end if;
    return  QC_LEN( D ) + 4;
  end	A_LEN;
	-----

			-----
  procedure		E_ADD		( D :SYMBOLS.VALUE_TYPE )
  is			-----
  begin
    if  D = 0  then
      null;
    elsif  D >= -2048  and then  D <= 2047  then
      DD( 16#00050513# + IMM12( D ) );									--| addi a0, a0, disp
    else
      E_QUAD_CONST( 5, D );
      DD( 16#00550533# );										--| add a0, a0, t0
    end if;
  end	E_ADD;
	-----

  --|  LINK lvl, alloc (codi) : partage par LINK et ELB (alloc = loc_siz).
  --|  12 (co-pile) + 16 si lvl > 0 + selon alloc8 = 8*((alloc+7)/8) :
  --|  0 / 4 (addi) / QC_LEN + 4 (t0).

			--------
  function		LINK_LEN	( LVL, ALLOC :SYMBOLS.VALUE_TYPE )	return SYMBOLS.VALUE_TYPE
  is			--------

    A8			: constant SYMBOLS.VALUE_TYPE	:= 8 * ( ( ALLOC + 7 ) / 8 );
    N			: SYMBOLS.VALUE_TYPE		:= 12 + QC_LEN( A8 + 8 ) + 28;			--| lot 4 : controle des piles

  begin
    if  LVL > 0  then
      N := N + 16;
    end if;
    if  A8 /= 0  then
      if  A8 <= 2047  then
        N := N + 4;
      else
        N := N + QC_LEN( A8 ) + 4;
      end if;
    end if;
    return  N;

  end	LINK_LEN;
	--------

			----------------
  procedure		E_CONTROLE_PILES		( A8 :SYMBOLS.VALUE_TYPE )
  is			----------------
	--| Lot 4 : le cadre tient sous LIM_DSP, la pile des retours n'est pas sous LIM_RSP ; sinon STORAGE_ERROR
	--| (fautes 133 et 134 de LLIR V8), rien n'etant modifie.  Limites aux mots 16 et 17 de la zone du display.
  begin
    E_QUAD_CONST( 5, A8 + 8 );
    DD( 16#008282B3# );										--| add t0,t0,s0	sommet apres le cadre (ancien FP + alloc)
    DD( 16#0804B303# );										--| ld t1,128(s1)	LIM_DSP
    DD( 16#00536663# );										--| bltu t1, t0, +12	-> se_raise_
    DD( 16#0884B303# );										--| ld t1,136(s1)	LIM_RSP
    DD( 16#00617663# );										--| bgeu sp, t1, +12	assez de place : enjambe le saut
    E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) ) );
  end	E_CONTROLE_PILES;
	----------------


			------
  procedure		E_LINK		( LVL, ALLOC :SYMBOLS.VALUE_TYPE )
  is			------
    A8			: constant SYMBOLS.VALUE_TYPE	:= 8 * ( ( ALLOC + 7 ) / 8 );
  begin
    if  ALLOC < 0  then
      FAULT( "LINK : alloc negatif" );									--| assert du codi
    end if;
    E_CONTROLE_PILES( A8 );										--| lot 4
    if  LVL > 0  then
      E_FPA( LVL );											--| a0 = ancien FP du niveau
      E_PUSH_RAX;
      E_SQ( 8 * LVL, 9, 8 );										--| sd s0, 8*lvl(s1)
    end if;
    if  A8 /= 0  then
      if  A8 <= 2047  then
        DD( 16#00040413# + IMM12( A8 ) );								--| addi s0, s0, alloc8
      else
        E_QUAD_CONST( 5, A8 );
        DD( 16#00540433# );										--| add s0, s0, t0
      end if;
    end if;
    DD( 16#01393023# );											--| sd s3, 0(s2)
    DD( 16#00090993# );											--| mv s3, s2
    DD( 16#00890913# );											--| addi s2, s2, 8

  end	E_LINK;
	------

			-------
  procedure		E_RTD		( P :SYMBOLS.VALUE_TYPE )
  is			-------
  begin
    if  P < 0  then
      FAULT( "RTD : prm_size negatif" );								--| assert du codi
    end if;
    if  P /= 0  then
      if  P <= 2047  then
        DD( 16#00040413# + IMM12( -P ) );								--| addi s0, s0, -prm_size
      else
        E_QUAD_CONST( 5, P );
        DD( 16#40540433# );										--| sub s0, s0, t0
      end if;
    end if;
    DD( 16#00013283# );											--| ld t0, 0(sp)
    DD( 16#01010113# );											--| addi sp, sp, 16
    DD( 16#00028067# );											--| jalr x0, 0(t0)
  end	E_RTD;
	-------

			-------
  function		RTD_LEN		( P :SYMBOLS.VALUE_TYPE )		return SYMBOLS.VALUE_TYPE
  is			-------
  begin
    if  P = 0  then
      return  12;
    elsif  P <= 2047  then
      return  16;
    end if;
    return  QC_LEN( P ) + 16;
  end	RTD_LEN;
	-------

			----------
  procedure		E_EXC_MACH	( LVL, CTX :SYMBOLS.VALUE_TYPE )				--| photographie de l'etat machine a [FP(lvl) + ctx]
  is			----------
  begin
    if  LVL < 0  or else  LVL > 31  then
      FAULT( "EXC_MACH : lvl hors 0..31 (assert du codi)" );
    end if;
    E_FPA( LVL );											--| a0 := FP(lvl)
    E_SQ( CTX + 16, 10, 8 );										--| pile de travail s0
    E_SQ( CTX + 24, 10, 2 );										--| micro-pile sp
    E_SQ( CTX + 32, 10, 19 );										--| frame co-pile s3
    E_SQ( CTX + 40, 10, 18 );										--| sommet co-pile s2
    E_QUAD_CONST( 6, LVL + 1 );										--| t1 = nlvl
    E_SQ( CTX + 48, 10, 6 );
    for  I in 0 .. INTEGER( LVL )  loop									--| prefixe du display FP(0..lvl)
      E_LQ( 8 * SYMBOLS.VALUE_TYPE( I ), 9, 6 );
      E_SQ( CTX + 56 + 8 * SYMBOLS.VALUE_TYPE( I ), 10, 6 );
    end loop;
  end	E_EXC_MACH;
	----------

			------------
  function		EXC_MACH_LEN	( LVL, CTX :SYMBOLS.VALUE_TYPE )	return SYMBOLS.VALUE_TYPE
  is			------------
    N			: SYMBOLS.VALUE_TYPE	:= 4 + QC_LEN( LVL + 1 );					--| FP_IN_RAX + QUAD_CONST 6, lvl+1
  begin
    N := N + M_LEN( CTX + 16 ) + M_LEN( CTX + 24 ) + M_LEN( CTX + 32 ) + M_LEN( CTX + 40 ) + M_LEN( CTX + 48 );
    for  I in 0 .. INTEGER( LVL )  loop
      N := N + M_LEN( 8 * SYMBOLS.VALUE_TYPE( I ) ) + M_LEN( CTX + 56 + 8 * SYMBOLS.VALUE_TYPE( I ) );
    end loop;
    return  N;
  end	EXC_MACH_LEN;
	------------

			-----------
  procedure		E_EXC_RAISE	( TOPD :SYMBOLS.VALUE_TYPE )					--| deroulage : POP avant dispatch
  is			-----------
  begin
    E_LQ( 0, 9, 11 );											--| a1 := FP(0)
    E_LQ( TOPD, 11, 10 );										--| a0 := contexte sommet
    DD( 16#00050693# );											--| mv a3, a0
    E_LQ( 0, 13, 12 );											--| a2 := PREV_CTX
    E_SQ( TOPD, 11, 12 );										--| POP avant dispatch
    E_LQ( 32, 13, 19 );											--| frame co-pile s3
    E_LQ( 40, 13, 18 );											--| sommet co-pile s2
    E_LQ( 24, 13, 6 );											--| t1 := sp sauvegarde
    DD( 16#00030113# );											--| mv sp, t1
    E_LQ( 48, 13, 12 );											--| a2 := NXT_LVL
    DD( 16#03868713# );											--| addi a4, a3, 56
    DD( 16#00048793# );											--| mv a5, s1
    DD( 16#00073283# );											--| boucle: ld t0, 0(a4)
    DD( 16#0057B023# );											--| sd t0, 0(a5)
    DD( 16#00870713# );											--| addi a4, a4, 8
    DD( 16#00878793# );											--| addi a5, a5, 8
    DD( 16#FFF60613# );											--| addi a2, a2, -1
    DD( 16#FE0616E3# );											--| bne a2, x0, boucle (-20)
    E_LQ( 16, 13, 8 );											--| pile de travail s0
    E_LQ( 8, 13, 5 );											--| t0 := DISPATCH
    DD( 16#00028067# );											--| jalr x0, 0(t0)
  end	E_EXC_RAISE;
	-----------

			------
  procedure		E_B_NE
  is			------
	--| Lot 5 : saut a STANDARD.ne_raise_ (NUMERIC_ERROR), fautes 128 (diviseur nul) et 129 (resultat signe hors de
	--| 64 bits) de LLIR V8, comme en x86-64 (lot 46).  8 octets, t0 detruit ; le branchement conditionnel qui precede l'enjambe.
  begin
    E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.ne_raise_" ) ) );
  end	E_B_NE;
	------

			------------------
  procedure		E_DIVISEUR_NON_NUL
  is			------------------
	--| 12 octets (lot 5).  a1 = diviseur : nul -> NUMERIC_ERROR (faute 128)
  begin
    DD( 16#00059663# );										--| bne a1, zero, +12
    E_B_NE;
  end	E_DIVISEUR_NON_NUL;
	------------------

			-----------------
  procedure		E_DIVISION_EXACTE
  is			-----------------
	--| 124 octets (lot 5 ; remplace SDIV128_64_POS, qui supposait le diviseur positif et ne controlait rien).
	--| a3:a0 = dividende sur 128 bits, a1 = diviseur non nul.  |quotient| dans a0, |reste| dans a3, |diviseur| dans a1,
	--| signe du quotient dans le bit 63 de a4.  Quotient de 2**64 ou plus -> NUMERIC_ERROR (faute 129).
  begin
    DD( 16#00B6C733# );										--| xor a4, a3, a1
    DD( 16#0006DA63# );										--| bge a3, zero, +20
    DD( 16#40A00533# );										--| sub a0, zero, a0
    DD( 16#00A032B3# );										--| sltu t0, zero, a0
    DD( 16#40D006B3# );										--| sub a3, zero, a3
    DD( 16#405686B3# );										--| sub a3, a3, t0
    DD( 16#0005D463# );										--| bge a1, zero, +8
    DD( 16#40B005B3# );										--| sub a1, zero, a1
    DD( 16#00B6E663# );										--| bltu a3, a1, +12
    E_B_NE;
    DD( 16#00069A63# );										--| bne a3, zero, +20
    DD( 16#02B55633# );										--| divu a2, a0, a1
    DD( 16#02B576B3# );										--| remu a3, a0, a1
    DD( 16#00060513# );										--| addi a0, a2, 0
    DD( 16#04000063# );										--| beq zero, zero, +64
    DD( 16#00050613# );										--| addi a2, a0, 0
    DD( 16#00000513# );										--| addi a0, zero, 0
    DD( 16#04000313# );										--| addi t1, zero, 64
    DD( 16#03F6D293# );										--| srli t0, a3, 0x3f
    DD( 16#03F65393# );										--| srli t2, a2, 0x3f
    DD( 16#00169693# );										--| slli a3, a3, 0x1
    DD( 16#0076E6B3# );										--| or a3, a3, t2
    DD( 16#00161613# );										--| slli a2, a2, 0x1
    DD( 16#00151513# );										--| slli a0, a0, 0x1
    DD( 16#00029463# );										--| bne t0, zero, +8
    DD( 16#00B6E663# );										--| bltu a3, a1, +12
    DD( 16#40B686B3# );										--| sub a3, a3, a1
    DD( 16#00156513# );										--| ori a0, a0, 1
    DD( 16#FFF30313# );										--| addi t1, t1, -1
    DD( 16#FC031AE3# );										--| bne t1, zero, -44
  end	E_DIVISION_EXACTE;
	-----------------

			----------------
  procedure		E_SIGNE_QUOTIENT
  is			----------------
	--| 24 octets (lot 5).  a0 = |quotient|, signe dans le bit 63 de a4 : a0 := quotient signe, NUMERIC_ERROR
	--| s'il sort de [-2**63, 2**63).
  begin
    DD( 16#00074863# );										--| blt a4, zero, +16
    DD( 16#00055A63# );										--| bge a0, zero, +20
    E_B_NE;
    DD( 16#40A00533# );										--| sub a0, zero, a0
    DD( 16#FEA04AE3# );										--| blt zero, a0, -12
  end	E_SIGNE_QUOTIENT;
	----------------



			------
  procedure		RELAIS		( CHAINE, CIBLE :SYMBOLS.VALUE_TYPE )					--| lot 7, CODE /DEBUG
  is			------
  begin
    E_QUAD_ADDR( 10, CHAINE );
    E_PUSH_RAX;
    DD( 16#00000297# );										--| auipc t0, 0	comme CALL
    DD( 16#01828293# );										--| addi t0, t0, 24
    DD( 16#FF010113# );										--| addi sp, sp, -16
    DD( 16#00513023# );										--| sd t0, 0(sp)
    E_B( CIBLE );
  end	RELAIS;
	------


			-------
  function		SIZE_OF		( E :IR.ELT_ID )		return SYMBOLS.VALUE_TYPE
  is			-------

    M	:constant STRING	:= LEX.IMAGE( IR.MNEMO_OF( E ) );

  begin
    if  IR.KIND_OF( E ) /= IR.MACRO_CALL  then  return 0;							--| labels, virtual, map : zero octet
    end if;

    if  M = "DROP"  then return  4;
    elsif  M = "DUP"  then return  12;

--			L O A D	C O N S T A N T E S	  I M M E D I A T E S
    elsif  M = "LI"  then return  QC_LEN( OPV( E, 1, 0 ) ) + 8;						--| QUAD_CONST (1..8 mots) + PUSH_RAX
    elsif  M = "LIF"  then
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.FLT_OP  then
        FAULT( "LIF : litteral flottant attendu" );
      end if;
      return  QC_LEN( DOUBLE_BITS( IR.OP_FLT( E, 1 ) ) ) + 8;

--			L O A D	C O N S T A N T  /  V A R I A B L E   A D R E S S E
    elsif  M = "LCA"  then return  16;									--| QUAD_ADDR (8) + PUSH_RAX (8)
    elsif  M = "LSPA"  then return  16;
    elsif  M = "LVA"  then return  S_BASE( OPV( E, 1, -1 ) ) + A_LEN( OPV( E, 2, 0 ) ) + 8;
    elsif  M = "LIVA"  then return  S_BASE( OPV( E, 1, -1 ) ) + M_LEN( OPV( E, 2, 0 ) )
					+ A_LEN( OPV( E, 3, 0 ) ) + 8;

--				L O A D	D A T A		(unsigned/signed) : memes plages pour toutes les largeurs
    elsif  M = "ULB"  or else  M = "LB"  or else  M = "ULW"  or else  M = "LW"  or else  M = "ULD"  or else  M = "LD"
       or else  M = "LQ"  or else  M = "LA"  then
      return  S_BASE( OPV( E, 1, -1 ) ) + M_LEN( OPV( E, 2, 0 ) ) + 8;
    elsif  M = "ULIB"  or else  M = "LIB"  or else  M = "ULIW"  or else  M = "LIW"  or else  M = "ULID"  or else  M = "LID"
       or else  M = "LIQ"  or else  M = "LIA"  then
      return  S_BASE( OPV( E, 1, -1 ) ) + M_LEN( OPV( E, 2, 0 ) ) + M_LEN( OPV( E, 3, 0 ) ) + 8;

--				S T O R E	  D A T A
    elsif  M = "SB"  or else  M = "SW"  or else  M = "SD"  or else  M = "SQ"  or else  M = "SA"  then
      return  8 + S_BASE( OPV( E, 1, -1 ) ) + M_LEN( OPV( E, 2, 0 ) );
    elsif  M = "SIB"  or else  M = "SIW"  or else  M = "SID"  or else  M = "SIQ"  or else  M = "SIA"  then
      return  8 + S_BASE( OPV( E, 1, -1 ) ) + M_LEN( OPV( E, 2, 0 ) ) + M_LEN( OPV( E, 3, 0 ) );

--		O P E R A T I O N S	  L O G I Q U E S ,  B I T   F I E L D S ,  A R I T H M E T I Q U E
    elsif  M = "ET"  then return  20;
    elsif  M = "OU"  then return  20;
    elsif  M = "OUX"  then return  20;
    elsif  M = "SHL"  then return  20;
    elsif  M = "SHR"  then return  20;
    elsif  M = "SAR"  then return  20;
    elsif  M = "NON"  then return  12;
    elsif  M = "UBFX"  then return  48;
    elsif  M = "SBFX"  then return  48;
    elsif  M = "BFI"  then return  72;
    elsif  M = "DEC"  then return  24;
    elsif  M = "INC"  then return  24;
    elsif  M = "NEG"  then return  28;
    elsif  M = "ABS"  then return  28;
    elsif  M = "CLAMP0"  then return  20;
    elsif  M = "ADD"  then return  40;
    elsif  M = "SUB"  then return  40;
    elsif  M = "MUL"  then return  40;
    elsif  M = "DIV"  then return  68;
    elsif  M = "REMI"  then return  40;
    elsif  M = "MODI"  then return  56;

--	F L O T T A N T ,  C O N V E R S I O N S
    elsif  M = "FADD"  then return  20;
    elsif  M = "FSUB"  then return  20;
    elsif  M = "FMUL"  then return  20;
    elsif  M = "FDIV"  then return  20;
    elsif  M = "FNEG"  then return  12;
    elsif  M = "FABS"  then return  12;
    elsif  M = "FEXP"  then return  52;
    elsif  M = "CVTIF"  then return  12;
    elsif  M = "CVTFI"  then return  12;
    elsif  M = "CVTFIR"  then return  12;
    elsif  M = "CVTIX"  then return  200;
    elsif  M = "CVTXI"  then return  224;

--				C O M P A R A I S O N S
    elsif  M = "CEQ"  then return  24;
    elsif  M = "CNE"  then return  24;
    elsif  M = "CGT"  then return  20;
    elsif  M = "CGE"  then return  24;
    elsif  M = "CLT"  then return  20;
    elsif  M = "CLE"  then return  24;
    elsif  M = "FCEQ"  then return  20;
    elsif  M = "FCNE"  then return  24;
    elsif  M = "FCGT"  then return  20;
    elsif  M = "FCGE"  then return  20;
    elsif  M = "FCLT"  then return  20;
    elsif  M = "FCLE"  then return  20;

--			O P E R A T I O N S	  C O N T R O L E	D E   F L O T
    elsif  M = "BRA"  then return  8;									--| auipc + jalr, taille FIXE (TRAITS.BRA_SIZE)
    elsif  M = "BT"  or else  M = "BF"  then return  20;							--| POP_RAX + beq/bne +12 + BRA (forme longue)
    elsif  M = "CALL"  then return  24;									--| auipc, addi, addi sp, sd, BRA .elab (taille FIXE)
    elsif  M = "CALLI"  then return  28;								--| POP_RAX + auipc, addi, addi sp, sd, jalr a0
    elsif  M = "RTD"  then return  RTD_LEN( OPV( E, 1, 0 ) );

--			O P E R A T I O N S	  G E S T I O N   D E   P I L E
    elsif  M = "LINK"  then return  LINK_LEN( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );
    elsif  M = "UNLINK"  then return  20;								--| FP_IN_RBP + POP_RAX + RAX_IN_FP + ld s3
    elsif  M = "UNLINKR"  then return  24;								--| ... + mv s2, s3
    elsif  M = "PRO"  then return  8;									--| BRA post
    elsif  M = "ELB"  then										--| LINK lvl, loc_siz (elab deja adresse en P2B)
      return  LINK_LEN( OPV( E, 1, 0 ), SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "loc_siz" ) ) );
    elsif  M = "BEGIN_BLOC_DEF"  then return  8;								--| BRA IMAGES.skip (TRAITS.BRA_SIZE)
    elsif  M = "CO_VAR"  then return  44;								--| lot 4 : controle de LIM_CSP
    elsif  M = "HEAP_ALLOC"  then return  44;
    elsif  M = "EXC_MACH"  then return  EXC_MACH_LEN( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );
    elsif  M = "EXC_RAISE"  then return  76 + 2 * M_LEN( OPV( E, 1, 0 ) );					--| 19 mots fixes (boucle comprise) ; top lu et ecrit

--		O P E R A T I O N S	  L O G I Q U E S	D E   B L O C   (LRM 4.5.1)
    elsif  M = "BLKAND"  then return  60;
    elsif  M = "BLKOU"  then return  60;
    elsif  M = "BLKOUX"  then return  60;
    elsif  M = "BLKNOT"  then return  44;
    elsif  M = "BLKMOV"  then return  52;
    elsif  M = "BLKCMP"  then return  80;
    elsif  M = "LEXCMP"  then
      declare
	SIZC	:constant SYMBOLS.VALUE_TYPE	:= OPV( E, 1, 8 );
      begin
	if  SIZC /= 1  and then  SIZC /= 2  and then  SIZC /= 4  and then  SIZC /= 8  then
	  FAULT( "LEXCMP : taille de composant non supportee" );						--| err du codi
	end if;
	return  136;										--| 4 POP + 24 mots + PUSH, quelle que soit la paire de charges
      end;

--				SPECIFIQUE  L I N U X   RISC-V64
    elsif  M = "SYS_CTX_SAVE"  then return  112;								--| lot 5
    elsif  M = "SYS_CTX_RESTORE"  then return  104;
    elsif  M = "SYS_CLOCK_GETTIME"  then return  24;
    elsif  M = "SYS_PUT_CHAR"  then return  24;
    elsif  M = "SYS_PUT_STR"  then return  44;
    elsif  M = "SYS_GET_CHAR"  then return  132;
    elsif  M = "SYS_GET_STR"  then return  60;
    elsif  M = "SYS_FILE_CREATE"  then return  100;
    elsif  M = "SYS_FILE_OPEN"  then return  116;						--| lot RO : + second essai en lecture seule (16)
    elsif  M = "SYS_FILE_SET_POS"  then return  40;
    elsif  M = "SYS_FILE_GET_POS"  then return  32;
    elsif  M = "SYS_FILE_GET_SIZE"  then return  80;
    elsif  M = "SYS_FILE_WRITE"  then return  48;
    elsif  M = "SYS_FILE_READ"  then return  48;
    elsif  M = "SYS_FILE_CLOSE"  then return  24;
    elsif  M = "SYS_FILE_DELETE"  then return  96;
    elsif  M = "SYS_EXIT"  then
      if  IR.N_OPS( E ) >= 1  and then  IR.OP_TAG( E, 1 ) = IR.INT_OP  and then  IR.OP_INT( E, 1 ) /= 0  then
        return  QC_LEN( IR.OP_INT( E, 1 ) ) + 8;
      end if;
      return  12;											--| addi a0, x0, 0 ; addi a7, x0, 93 ; ecall

    else
      FAULT( "hors table riscv64 : " & M );
      return 0;
    end if;

  end	SIZE_OF;
	-------


			------
  procedure		ENCODE		( E :IR.ELT_ID )
  is			------

    M			: constant STRING		:= LEX.IMAGE( IR.MNEMO_OF( E ) );
    V			: SYMBOLS.VALUE_TYPE;

  begin
    if  M = "DROP"  then
      DD( 16#FF840413# );								--| addi s0, s0, -8

    elsif  M = "DUP"  then
      DD( 16#00043503# );								--| ld  a0, 0(s0)  amener le TOS dans a0
      DD( 16#00A43423# );								--| sd  a0, 8(s0)  dupliquer
      DD( 16#00840413# );								--| addi s0, s0, 8

    elsif  M = "LI"  then
      if  IR.N_OPS( E ) < 1  then
        FAULT( "LI : operande attendu" );
      end if;
      E_QUAD_CONST( 10, OPV( E, 1, 0 ) );								--| litteral, nom ou EXPR (corpus : LI size*8)
      E_PUSH_RAX;

    elsif  M = "LIF"  then
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.FLT_OP  then
        FAULT( "LIF : litteral flottant attendu" );
      end if;
      E_QUAD_CONST( 10, DOUBLE_BITS( IR.OP_FLT( E, 1 ) ) );							--| motif IEEE 754 par QUAD_CONST
      E_PUSH_RAX;

    elsif  M = "LCA"  then
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.NAME_OP  then
        FAULT( "LCA : nom attendu" );
      end if;
      SYMBOLS.USE_SCOPE( IR.SCOPE_OF( E ) );
      V := SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) ) );
      if  IR.N_OPS( E ) >= 2  and then  IR.OP_TAG( E, 2 ) = IR.INT_OP  then
	V := V + IR.OP_INT( E, 2 );
      elsif  IR.N_OPS( E ) >= 2  and then  IR.OP_TAG( E, 2 ) = IR.EXPR_OP  then
	V := V + LEX.EVAL( IR.OP_TXT( E, 2 ) );
      end if;
      E_QUAD_ADDR( 10, V );										--| ptr + disp
      E_PUSH_RAX;

    elsif  M = "LSPA"  then
      V := ELAB_TARGET( E );
      E_QUAD_ADDR( 10, V );										--| .elab (forme canonique)
      E_PUSH_RAX;

    elsif  M = "LVA"  then
      E_BASE( OPV( E, 1, -1 ) );
      E_ADD( OPV( E, 2, 0 ) );
      E_PUSH_RAX;

    elsif  M = "LIVA"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );
      E_ADD( OPV( E, 3, 0 ) );
      E_PUSH_RAX;

--			L O A D	D A T A
    elsif  M = "ULB"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_UB( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "ULW"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_UW( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "ULD"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_UD( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "LB"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_B( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "LW"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_W( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "LD"  then
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_D( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "LQ"  or else  M = "LA"  then								--| LA = LQ (alias du codi)
      E_BASE( OPV( E, 1, -1 ) );  E_FETCH_Q( OPV( E, 2, 0 ) );  E_PUSH_RAX;
    elsif  M = "ULIB"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_UB( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "ULIW"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_UW( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "ULID"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_UD( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "LIB"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_B( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "LIW"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_W( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "LID"  then
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_D( OPV( E, 3, 0 ) );  E_PUSH_RAX;
    elsif  M = "LIQ"  or else  M = "LIA"  then								--| LIA = LIQ (alias du codi)
      E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_FETCH_Q( OPV( E, 3, 0 ) );  E_PUSH_RAX;

--			S T O R E	D A T A
    elsif  M = "SB"  then
      E_POP_RBX;  E_BASE( OPV( E, 1, -1 ) );  E_STORE_B( OPV( E, 2, 0 ) );
    elsif  M = "SW"  then
      E_POP_RBX;  E_BASE( OPV( E, 1, -1 ) );  E_STORE_W( OPV( E, 2, 0 ) );
    elsif  M = "SD"  then
      E_POP_RBX;  E_BASE( OPV( E, 1, -1 ) );  E_STORE_D( OPV( E, 2, 0 ) );
    elsif  M = "SQ"  or else  M = "SA"  then								--| SA = SQ (alias du codi)
      E_POP_RBX;  E_BASE( OPV( E, 1, -1 ) );  E_STORE_Q( OPV( E, 2, 0 ) );
    elsif  M = "SIB"  then
      E_POP_RBX;  E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_STORE_B( OPV( E, 3, 0 ) );
    elsif  M = "SIW"  then
      E_POP_RBX;  E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_STORE_W( OPV( E, 3, 0 ) );
    elsif  M = "SID"  then
      E_POP_RBX;  E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_STORE_D( OPV( E, 3, 0 ) );
    elsif  M = "SIQ"  or else  M = "SIA"  then								--| SIA = SIQ (alias du codi)
      E_POP_RBX;  E_IBASE( OPV( E, 1, -1 ), OPV( E, 2, 0 ) );  E_STORE_Q( OPV( E, 3, 0 ) );

--			L O G I Q U E ,  B I T S ,  A R I T H M E T I Q U E ,  F L O T T A N T ,  C O M P A R A I S O N S
    elsif  M = "ET"  then
      E_POP_RAX;									--| POP_RAX
      DD( 16#00043583# );								--| ld a1, 0(s0) a1 = A
      DD( 16#00A5F5B3# );								--| and a1, a1, a0 a1 = A and B
      DD( 16#00B43023# );								--| sd a1, 0(s0)

    elsif  M = "OU"  then
      E_POP_RAX;									--| POP_RAX
      DD( 16#00043583# );								--| ld a1, 0(s0)
      DD( 16#00A5E5B3# );								--| or a1, a1, a0
      DD( 16#00B43023# );								--| sd a1, 0(s0)

    elsif  M = "NON"  then
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#FFF54513# );								--| xori a0, a0, -1 (NOT bitwise)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "OUX"  then
      E_POP_RAX;									--| POP_RAX
      DD( 16#00043583# );								--| ld a1, 0(s0)
      DD( 16#00A5C5B3# );								--| xor a1, a1, a0
      DD( 16#00B43023# );								--| sd a1, 0(s0)

    elsif  M = "SHL"  then
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00C51533# );								--| sll a0, a0, a2
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "SHR"  then
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043503# );								--| ld  a0, 0(s0)
      DD( 16#00C55533# );								--| srl a0, a0, a2
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SAR"  then
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#40C55533# );								--| sra a0, a0, a2
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "UBFX"  then
      E_POP_RDX;									--| POP_RDX
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043503# );								--| ld  a0, 0(s0)  valeur source
      DD( 16#04000293# );								--| addi t0, x0, 64
      DD( 16#40C28333# );								--| sub  t1, t0, a2  t1 = 64 - LSB
      DD( 16#40D30333# );								--| sub  t1, t1, a3  t1 = 64 - LSB - Width
      DD( 16#00651533# );								--| sll  a0, a0, t1
      DD( 16#40D282B3# );								--| sub  t0, t0, a3  t0 = 64 - Width
      DD( 16#00555533# );								--| srl  a0, a0, t0
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SBFX"  then
      E_POP_RDX;									--| POP_RDX
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043503# );								--| ld  a0, 0(s0)  valeur source
      DD( 16#04000293# );								--| addi t0, x0, 64
      DD( 16#40C28333# );								--| sub  t1, t0, a2  t1 = 64 - LSB
      DD( 16#40D30333# );								--| sub  t1, t1, a3  t1 = 64 - LSB - Width
      DD( 16#00651533# );								--| sll  a0, a0, t1
      DD( 16#40D282B3# );								--| sub  t0, t0, a3  t0 = 64 - Width
      DD( 16#40555533# );								--| sra  a0, a0, t0  extension de signe
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "BFI"  then
      E_POP_RCX;									--| POP_RCX
      E_POP_RDX;									--| POP_RDX
      E_POP_RAX;									--| POP_RAX
      DD( 16#FFF00293# );								--| addi t0, x0, -1  t0 = -1
      DD( 16#04000313# );								--| addi t1, x0, 64
      DD( 16#40C30333# );								--| sub  t1, t1, a2  t1 = 64 - Width
      DD( 16#0062D2B3# );								--| srl  t0, t0, t1  mask = low Width bits
      DD( 16#00557533# );								--| and  a0, a0, t0  inserted &= mask
      DD( 16#00D51533# );								--| sll  a0, a0, a3  inserted <<= LSB
      DD( 16#00D292B3# );								--| sll  t0, t0, a3  mask <<= LSB
      DD( 16#FFF2C293# );								--| xori t0, t0, -1  ~shifted_mask
      DD( 16#00043583# );								--| ld  a1, 0(s0)  old_quad
      DD( 16#0055F5B3# );								--| and  a1, a1, t0  clear field in old_quad
      DD( 16#00A5E5B3# );								--| or  a1, a1, a0  insert field
      DD( 16#00B43023# );								--| sd  a1, 0(s0)

    elsif  M = "DEC"  then
      DD( 16#00043503# );										--| ld a0, 0(s0)
      DD( 16#FFF50313# );										--| addi t1, a0, -1
      DD( 16#00655663# );										--| bge a0, t1, +12
      E_B_NE;
      DD( 16#00643023# );										--| sd t1, 0(s0)

    elsif  M = "INC"  then
      DD( 16#00043503# );										--| ld a0, 0(s0)
      DD( 16#00150313# );										--| addi t1, a0, 1
      DD( 16#00A35663# );										--| bge t1, a0, +12
      E_B_NE;
      DD( 16#00643023# );										--| sd t1, 0(s0)

    elsif  M = "NEG"  then
      DD( 16#00043503# );										--| ld a0, 0(s0)
      DD( 16#40A00333# );										--| sub t1, zero, a0
      DD( 16#00A373B3# );										--| and t2, t1, a0
      DD( 16#0003D663# );										--| bge t2, zero, +12
      E_B_NE;
      DD( 16#00643023# );										--| sd t1, 0(s0)

    elsif  M = "ABS"  then
      DD( 16#00043503# );										--| ld a0, 0(s0)
      DD( 16#00055A63# );										--| bge a0, zero, +20
      DD( 16#40A00533# );										--| sub a0, zero, a0
      DD( 16#00055663# );										--| bge a0, zero, +12
      E_B_NE;
      DD( 16#00A43023# );										--| sd a0, 0(s0)

    elsif  M = "CLAMP0"  then
      DD( 16#00043503# );								--| ld  a0, 0(s0)
      DD( 16#43F55293# );								--| srai t0, a0, 63
      DD( 16#FFF2C293# );								--| xori t0, t0, -1
      DD( 16#00557533# );								--| and  a0, a0, t0
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "ADD"  then
      E_POP_RAX;										--| B
      DD( 16#00043583# );										--| ld a1, 0(s0)
      DD( 16#00A58333# );										--| add t1, a1, a0
      DD( 16#00B323B3# );										--| slt t2, t1, a1
      DD( 16#00052E13# );										--| slti t3, a0, 0
      DD( 16#01C38663# );										--| beq t2, t3, +12
      E_B_NE;
      DD( 16#00643023# );										--| sd t1, 0(s0)

    elsif  M = "SUB"  then
      E_POP_RAX;										--| B
      DD( 16#00043583# );										--| ld a1, 0(s0)
      DD( 16#40A58333# );										--| sub t1, a1, a0
      DD( 16#00B323B3# );										--| slt t2, t1, a1
      DD( 16#00A02E33# );										--| slt t3, zero, a0
      DD( 16#01C38663# );										--| beq t2, t3, +12
      E_B_NE;
      DD( 16#00643023# );										--| sd t1, 0(s0)

    elsif  M = "MUL"  then
      E_POP_RAX;										--| B
      DD( 16#00043583# );										--| ld a1, 0(s0)
      DD( 16#02A593B3# );										--| mulh t2, a1, a0
      DD( 16#02A585B3# );										--| mul a1, a1, a0
      DD( 16#43F5D313# );										--| srai t1, a1, 0x3f
      DD( 16#00730663# );										--| beq t1, t2, +12
      E_B_NE;
      DD( 16#00B43023# );										--| sd a1, 0(s0)

    elsif  M = "DIV"  then
      E_POP_RBX;
      E_POP_RAX;
      E_DIVISEUR_NON_NUL;
      DD( 16#02B54333# );										--| div t1, a0, a1
      DD( 16#00158393# );										--| addi t2, a1, 1
      DD( 16#00039A63# );										--| bne t2, zero, +20
      DD( 16#00A373B3# );										--| and t2, t1, a0
      DD( 16#0003D663# );										--| bge t2, zero, +12
      E_B_NE;
      DD( 16#00030513# );										--| addi a0, t1, 0
      E_PUSH_RAX;

    elsif  M = "REMI"  then
      E_POP_RBX;									--| POP_RBX
      E_POP_RAX;									--| POP_RAX
      E_DIVISEUR_NON_NUL;									--| lot 5 : faute 128
      DD( 16#02B56533# );								--| rem a0, a0, a1 (reste division signee, signe dividende)
      E_PUSH_RAX;									--| PUSH_RAX

    elsif  M = "MODI"  then
      E_POP_RBX;									--| POP_RBX
      E_POP_RAX;									--| POP_RAX
      E_DIVISEUR_NON_NUL;									--| lot 5 : faute 128
      DD( 16#02B56533# );								--| rem a0, a0, a1
      DD( 16#00050863# );								--| beq a0, x0, .end (saut +16 octets = 4 instr)
      DD( 16#00B542B3# );								--| xor t0, a0, a1
      DD( 16#0002D463# );								--| bge t0, x0, .end (saut +8 octets = 2 instr)
      DD( 16#00B50533# );								--| add a0, a0, a1
      E_PUSH_RAX;									--| PUSH_RAX

    elsif  M = "FADD"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0) (B = TOS dans fa1)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0) (A = nouveau TOS dans fa0)
      DD( 16#02B57553# );								--| fadd.d fa0, fa0, fa1 (fa0 = A + B, rm=dyn)
      DD( 16#00A43027# );								--| fsd fa0, 0(s0) (ecraser A par le resultat)

    elsif  M = "FSUB"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#0AB57553# );								--| fsub.d fa0, fa0, fa1
      DD( 16#00A43027# );								--| fsd fa0, 0(s0)

    elsif  M = "FMUL"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#12B57553# );								--| fmul.d fa0, fa0, fa1
      DD( 16#00A43027# );								--| fsd fa0, 0(s0)

    elsif  M = "FDIV"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0) (B = diviseur)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0) (A = dividende)
      DD( 16#1AB57553# );								--| fdiv.d fa0, fa0, fa1
      DD( 16#00A43027# );								--| fsd fa0, 0(s0)

    elsif  M = "FNEG"  then
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#22A51553# );								--| fneg.d fa0, fa0  (fsgnjn.d fa0, fa0, fa0)
      DD( 16#00A43027# );								--| fsd fa0, 0(s0)

    elsif  M = "FABS"  then
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#22A52553# );								--| fabs.d fa0, fa0  (fsgnjx.d fa0, fa0, fa0)
      DD( 16#00A43027# );								--| fsd fa0, 0(s0)

    elsif  M = "FEXP"  then
      E_POP_RCX;									--| POP_RCX
      DD( 16#00043507# );								--| fld fa0, 0(s0) (fa0 = base)
      DD( 16#3FF00537# );								--| lui rd, hi20h
      DD( 16#00B51513# );								--| slli rd, rd, 11
      DD( 16#00B51513# );								--| slli rd, rd, 11
      DD( 16#00A51513# );								--| slli rd, rd, 10
      DD( 16#F20505D3# );								--| fmv.d.x fa1, a0 (fa1 = 1.0 accumulateur)
      DD( 16#00060863# );								--| beq a2, x0, .end (saut +16 octets = 4 instr)
      DD( 16#12A5F5D3# );								--| fmul.d fa1, fa1, fa0, dyn (accum *= base)
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE061CE3# );								--| bne a2, x0, .loop (saut -8 octets = retour sur fmul.d)
      DD( 16#00B43027# );								--| fsd fa1, 0(s0) (ecraser TOS par le resultat)

    elsif  M = "CVTIF"  then
      DD( 16#00043503# );								--| ld a0, 0(s0)  (entier signe depuis la pile)
      DD( 16#D2257553# );								--| fcvt.d.l fa0, a0 (convertir entier signe -> double, funct7=0x69, rs2=2)
      DD( 16#00A43027# );								--| fsd fa0, 0(s0) (ecraser l'entier par le double)

    elsif  M = "CVTFI"  then
      DD( 16#00043507# );								--| fld fa0, 0(s0) (double depuis la pile dans fa0)
      DD( 16#C2251553# );								--| fcvt.l.d a0, fa0, rtz (funct7=0x61, rs2=2, funct3=1=rtz, rs1=10, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)  (ecraser le double par l'entier)

    elsif  M = "CVTFIR"  then
      DD( 16#00043507# );								--| fld fa0, 0(s0) (double depuis la pile dans fa0)
      DD( 16#C2250553# );								--| fcvt.l.d a0, fa0, rne (arrondi au plus proche, mode RNE)
      DD( 16#00A43023# );								--| sd a0, 0(s0)  (ecraser le double par l'entier)

    elsif  M = "CVTIX"  then
      E_POP_RBX;										--| diviseur
      E_POP_RCX;
      E_POP_RAX;
      E_DIVISEUR_NON_NUL;
      DD( 16#02C516B3# );										--| mulh a3, a0, a2	produit sur 128 bits
      DD( 16#02C50533# );										--| mul a0, a0, a2
      E_DIVISION_EXACTE;									--| quotient tronque
      E_SIGNE_QUOTIENT;
      E_PUSH_RAX;

    elsif  M = "CVTXI"  then
      E_POP_RBX;										--| diviseur
      E_POP_RCX;
      E_POP_RAX;
      E_DIVISEUR_NON_NUL;
      DD( 16#02C516B3# );										--| mulh a3, a0, a2	produit sur 128 bits
      DD( 16#02C50533# );										--| mul a0, a0, a2
      E_DIVISION_EXACTE;
		--| arrondi au plus pres, moitie a l'ecart de zero : 2.|r| >= |diviseur|
      DD( 16#40D58333# );										--| sub t1, a1, a3
      DD( 16#0066EA63# );										--| bltu a3, t1, +20
      DD( 16#00150513# );										--| addi a0, a0, 1
      DD( 16#00051663# );										--| bne a0, zero, +12
      E_B_NE;
      E_SIGNE_QUOTIENT;
      E_PUSH_RAX;

    elsif  M = "CEQ"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)  a0 = A
      DD( 16#00B54533# );								--| xor a0, a0, a1
      DD( 16#00153513# );								--| sltiu a0, a0, 1 (a0 = (a0 == 0) ? 1 : 0)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "CNE"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00B54533# );								--| xor a0, a0, a1
      DD( 16#00A03533# );								--| sltu a0, x0, a0 (funct3=3, rs1=0, rs2=10, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "CGT"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00A5A533# );								--| slt a0, a1, a0 (funct3=2, rs1=11, rs2=10, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "CGE"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00B52533# );								--| slt a0, a0, a1 (a0 = A < B ? 1 : 0)
      DD( 16#00154513# );								--| xori a0, a0, 1 (a0 = NOT (A<B) = A>=B)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "CLT"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00B52533# );								--| slt a0, a0, a1
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "CLE"  then
      E_POP_RBX;									--| POP_RBX
      DD( 16#00043503# );								--| ld a0, 0(s0)
      DD( 16#00A5A533# );								--| slt a0, a1, a0 (a0 = B < A ? 1 : 0)
      DD( 16#00154513# );								--| xori a0, a0, 1 (a0 = NOT (B<A) = A<=B)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCEQ"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0) (B = TOS)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0) (A)
      DD( 16#A2B52553# );								--| feq.d a0, fa0, fa1 (funct7=0x51, rs1=10, rs2=11, funct3=2, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCNE"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#A2B52553# );								--| feq.d a0, fa0, fa1
      DD( 16#00154513# );								--| xori a0, a0, 1 (NOT egal = different)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCGT"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#A2A59553# );								--| flt.d a0, fa1, fa0 (funct7=0x51, rs1=11, rs2=10, funct3=1, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCGE"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#A2A58553# );								--| fle.d a0, fa1, fa0 (funct7=0x51, rs1=11, rs2=10, funct3=0, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCLT"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#A2B51553# );								--| flt.d a0, fa0, fa1 (funct7=0x51, rs1=10, rs2=11, funct3=1, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

    elsif  M = "FCLE"  then
      DD( 16#00043587# );								--| fld fa1, 0(s0)
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8
      DD( 16#00043507# );								--| fld fa0, 0(s0)
      DD( 16#A2B50553# );								--| fle.d a0, fa0, fa1 (funct7=0x51, rs1=10, rs2=11, funct3=0, rd=10)
      DD( 16#00A43023# );								--| sd a0, 0(s0)

--			C O N T R O L E	D E   F L O T
    elsif  M = "BRA"  then
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.NAME_OP  then
        FAULT( "BRA : label attendu" );
      end if;
      SYMBOLS.USE_SCOPE( IR.SCOPE_OF( E ) );
      V := SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) ) );
      E_B( V );

    elsif  M = "BEGIN_BLOC_DEF"  then								--| BRA IMAGES.skip (resolution posee a P2B)
      V := SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "IMAGES.skip" ) );
      E_B( V );

    elsif  M = "BT"  or else  M = "BF"  then								--| forme longue systematique (pieges 82, 88, 157)
      if  IR.N_OPS( E ) < 1  or else  IR.OP_TAG( E, 1 ) /= IR.NAME_OP  then
        FAULT( M & " : label attendu" );
      end if;
      V := SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( LEX.IMAGE( IR.OP_TXT( E, 1 ) ) ) );
      E_POP_RAX;
      if  M = "BT"  then
        DD( 16#00050663# );										--| beq a0, x0, +12  (a0 = 0 : enjambe le BRA)
      else
        DD( 16#00051663# );										--| bne a0, x0, +12  (a0 /= 0 : enjambe le BRA)
      end if;
      E_B( V );

    elsif  M = "PRO"  then
      V := SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "post" ) );							--| contournement d'elaboration
      E_B( V );

    elsif  M = "CALL"  then								--| micro-pile de retours par sp (16 par appel)
      V := ELAB_TARGET( E );
      DD( 16#00000297# );										--| auipc t0, 0
      DD( 16#01828293# );										--| addi t0, t0, 24  (retour = apres le BRA)
      DD( 16#FF010113# );										--| addi sp, sp, -16
      DD( 16#00513023# );										--| sd t0, 0(sp)
      E_B( V );											--| BRA .elab (lazy reel)

    elsif  M = "CALLI"  then
      E_POP_RAX;									--| POP_RAX
      DD( 16#00000297# );								--| auipc t0, 0  (t0 = adresse de cet auipc)
      DD( 16#01428293# );								--| addi t0, t0, 20 (adresse de retour = apres le jalr)
      DD( 16#FF010113# );								--| addi sp, sp, -16
      DD( 16#00513023# );								--| sd t0, 0(sp)
      DD( 16#00050067# );								--| jalr x0, 0(a0)

    elsif  M = "RTD"  then
      E_RTD( OPV( E, 1, 0 ) );

--			F R A M E S ,  E X C E P T I O N S
    elsif  M = "LINK"  then
      E_LINK( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );

    elsif  M = "ELB"  then								--| LINK lvl, loc_siz
      E_LINK( OPV( E, 1, 0 ), SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "loc_siz" ) ) );

    elsif  M = "UNLINK"  or else  M = "UNLINKR"  then
      declare
        LVL	: constant SYMBOLS.VALUE_TYPE		:= OPV( E, 1, 0 );
      begin
        E_FP_RBP( LVL );										--| s0 = FP(lvl)
        E_POP_RAX;
        E_RAX_FP( LVL );										--| restaurer le display
        if  M = "UNLINKR"  then
          DD( 16#00098913# );									--| mv s2, s3  (rendre la co-pile, n 163)
        end if;
        DD( 16#0009B983# );										--| ld s3, 0(s3)
      end;

    elsif  M = "CO_VAR"  then
      DD( 16#00043503# );										--| ld a0,0(s0)	taille demandee (non signee), laissee au sommet
      DD( 16#0784B583# );										--| ld a1,120(s1)	LIM_CSP
      DD( 16#0125E663# );										--| bltu a1, s2, +12
      DD( 16#412585B3# );										--| sub a1,a1,s2	place restante
      DD( 16#00A5F663# );										--| bgeu a1, a0, +12	assez de place : enjambe le saut
      E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) ) );				--| faute 135 : STORAGE_ERROR (lot Booch A21, porte au lot 4)
      DD( 16#00750513# );										--| addi a0,a0,7
      DD( 16#FF857513# );										--| andi a0,a0,-8
      DD( 16#01243023# );										--| sd s2,0(s0)	adresse du bloc a la place de la taille
      DD( 16#00A90933# );										--| add s2,s2,a0

    elsif  M = "HEAP_ALLOC"  then
      DD( 16#00043503# );								--| ld   a0, 0(s0)  taille demandee (non signee), laissee au sommet
      DD( 16#FF8A0593# );								--| addi a1, s4, -8  lot Booch A20 : le tas est un bloc aligne
      DD( 16#02559593# );								--| slli a1, a1, 37
      DD( 16#0255D593# );								--| srli a1, a1, 37  a1 = place restante (27 bits de poids faible)
      DD( 16#00A5F663# );								--| bgeu a1, a0, +12  (assez de place : enjambe le saut)
      E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) ) );		--| faute 136 : STORAGE_ERROR, s4 inchange
      DD( 16#00750513# );								--| addi a0, a0, 7
      DD( 16#FF857513# );								--| andi a0, a0, -8  taille alignee en octets
      DD( 16#40AA0A33# );								--| sub  s4, s4, a0  tas descendant depuis le haut reserve
      DD( 16#01443023# );								--| sd   s4, 0(s0)  adresse du bloc a la place de la taille

    elsif  M = "EXC_MACH"  then
      E_EXC_MACH( OPV( E, 1, 0 ), OPV( E, 2, 0 ) );

    elsif  M = "EXC_RAISE"  then
      E_EXC_RAISE( OPV( E, 1, 0 ) );

--			B L O C S
    elsif  M = "BLKAND"  or else  M = "BLKOU"  or else  M = "BLKOUX"  then								--| [DST] op= [SRC] octet a octet
      DD( 16#00043703# );								--| BLK_OP_OCTET : ld  a4, 0(s0)  (RSI -> a4)
      DD( 16#FF840413# );								--| BLK_OP_OCTET : addi s0, s0, -8
      DD( 16#00043603# );								--| BLK_OP_OCTET : ld  a2, 0(s0)
      DD( 16#FF840413# );								--| BLK_OP_OCTET : addi s0, s0, -8
      DD( 16#00043783# );								--| BLK_OP_OCTET : ld  a5, 0(s0)  (RDI -> a5)
      DD( 16#FF840413# );								--| BLK_OP_OCTET : addi s0, s0, -8
      DD( 16#02060263# );								--| RV_BRANCH : beqz a2, +0x24
      DD( 16#00074283# );								--| lbu t0, 0(a4)
      DD( 16#0007C303# );								--| lbu t1, 0(a5)
      if  M = "BLKAND"  then  DD( 16#00537333# );				--| and t1, t1, t0
      elsif  M = "BLKOU"  then  DD( 16#00536333# );				--| or t1, t1, t0
      else  DD( 16#00534333# );						--| xor t1, t1, t0
      end if;
      DD( 16#00678023# );								--| sb t1, 0(a5)
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0612E3# );								--| RV_BRANCH : bnez a2, -0x1c

    elsif  M = "BLKNOT"  then
      E_POP_RCX;									--| POP_RCX
      E_POP_RDI;									--| POP_RDI
      DD( 16#00060E63# );								--| RV_BRANCH : beqz a2, +0x1c
      DD( 16#0007C283# );								--| lbu t0, 0(a5)
      DD( 16#0012C293# );								--| xori t0, t0, 1
      DD( 16#00578023# );								--| sb t0, 0(a5)
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0616E3# );								--| RV_BRANCH : bnez a2, -0x14

    elsif  M = "BLKMOV"  then
      E_POP_RSI;									--| POP_RSI
      E_POP_RCX;									--| POP_RCX
      E_POP_RDI;									--| POP_RDI
      DD( 16#00060E63# );								--| beq  a2, x0, +28  : saut vers .end (saute 6 instr de boucle)
      DD( 16#00070283# );								--| lb  t0, 0(a4)
      DD( 16#00578023# );								--| sb  t0, 0(a5)
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0616E3# );								--| bne  a2, x0, -20  : retour au lb (.loop)

    elsif  M = "BLKCMP"  then
      E_POP_RSI;									--| POP_RSI
      E_POP_RCX;									--| POP_RCX
      E_POP_RDI;									--| POP_RDI
      DD( 16#00100513# );								--| li a0, 1
      DD( 16#02060663# );								--| RV_BRANCH : beqz a2, +0x2c
      DD( 16#00074283# );								--| lbu t0, 0(a4)
      DD( 16#0007C303# );								--| lbu t1, 0(a5)
      DD( 16#00629E63# );								--| RV_BRANCH : bne t0, t1, +0x1c
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0614E3# );								--| RV_BRANCH : bnez a2, -0x18
      DD( 16#00000297# );								--| BRA : auipc t0, 0
      DD( 16#00C28067# );								--| BRA : jalr zero, t0, +0xc
      DD( 16#00000513# );								--| li a0, 0
      E_PUSH_RAX;									--| PUSH_RAX

    elsif  M = "LEXCMP"  then								--| comparaison lexicographique (LRM 4.5.2) : -1 / 0 / +1
      declare
        SIZC	:constant SYMBOLS.VALUE_TYPE	:= OPV( E, 1, 8 );
        SGN	:constant SYMBOLS.VALUE_TYPE	:= OPV( E, 2, 0 );
      begin
        E_POP_RDX;									--| POP_RDX
        E_POP_RSI;									--| POP_RSI
        E_POP_RCX;									--| POP_RCX
        E_POP_RDI;									--| POP_RDI
        DD( 16#02060663# );								--| RV_BRANCH : beqz a2, +0x2c
        DD( 16#02068463# );								--| RV_BRANCH : beqz a3, +0x28
        if  SIZC = 1  then
          if  SGN = 1  then  DD( 16#00078503# );  DD( 16#00070583# );			--| lb a0, 0(a5) ; lb a1, 0(a4)
          else  DD( 16#0007C503# );  DD( 16#00074583# );					--| lbu a0 ; lbu a1
          end if;
        elsif  SIZC = 2  then
          if  SGN = 1  then  DD( 16#00079503# );  DD( 16#00071583# );			--| lh a0 ; lh a1
          else  DD( 16#0007D503# );  DD( 16#00075583# );					--| lhu a0 ; lhu a1
          end if;
        elsif  SIZC = 4  then
          if  SGN = 1  then  DD( 16#0007A503# );  DD( 16#00072583# );			--| lw a0 ; lw a1
          else  DD( 16#0007E503# );  DD( 16#00076583# );					--| lwu a0 ; lwu a1
          end if;
        elsif  SIZC = 8  then
          DD( 16#0007B503# );  DD( 16#00073583# );						--| ld a0 ; ld a1
        else
          FAULT( "LEXCMP : taille de composant non supportee" );
        end if;
        DD( 16#02B51A63# );								--| RV_BRANCH : bne a0, a1, +0x34
        DD( 16#00078793# + IMM12( SIZC ) );						--| addi a5, a5, siz
        DD( 16#00070713# + IMM12( SIZC ) );						--| addi a4, a4, siz
        DD( 16#00060613# + IMM12( -SIZC ) );						--| addi a2, a2, -siz
        DD( 16#00068693# + IMM12( -SIZC ) );						--| addi a3, a3, -siz
        DD( 16#00000297# );								--| BRA : auipc t0, 0
        DD( 16#FDC28067# );								--| BRA : jalr zero, t0, -0x24
        DD( 16#40D602B3# );								--| sub t0, a2, a3
        DD( 16#02028063# );								--| RV_BRANCH : beqz t0, +0x20
        DD( 16#0202C463# );								--| RV_BRANCH : bltz t0, +0x28
        DD( 16#00100513# );								--| li a0, 1
        DD( 16#00000297# );								--| BRA : auipc t0, 0
        DD( 16#02428067# );								--| BRA : jalr zero, t0, +0x24
        DD( 16#00B54C63# );								--| RV_BRANCH : blt a0, a1, +0x18
        DD( 16#00000297# );								--| BRA : auipc t0, 0
        DD( 16#FF028067# );								--| BRA : jalr zero, t0, -0x10
        DD( 16#00000513# );								--| li a0, 0
        DD( 16#00000297# );								--| BRA : auipc t0, 0
        DD( 16#00C28067# );								--| BRA : jalr zero, t0, +0xc
        DD( 16#FFF00513# );								--| li a0, -1
        E_PUSH_RAX;									--| PUSH_RAX
      end;

--			S Y S T E M E
    elsif  M = "SYS_CLOCK_GETTIME"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00070593# );								--| addi a1, a4, 0  arg1 = @timespec
      DD( 16#00000513# );								--| addi a0, x0, 0  arg0 = CLOCK_REALTIME
      DD( 16#07100893# );								--| addi a7, x0, 113  sys_clock_gettime
      DD( 16#00000073# );								--| ecall

    elsif  M = "SYS_CTX_SAVE"  then									--| service machine 16 (LLIR V8) : ( @blk -- 0 ) ; lot 5
      E_POP_RAX;										--| @blk
      DD( 16#00000597# );										--| auipc a1, 0x0	PC de reprise : apres le service
      DD( 16#06858593# );										--| addi a1, a1, 104
      DD( 16#00B53023# );										--| sd a1, 0(a0)
      DD( 16#00853423# );										--| sd s0, 8(a0)	DSP
      DD( 16#00253823# );										--| sd sp, 16(a0)	RSP
      DD( 16#01353C23# );										--| sd s3, 24(a0)	CFP
      DD( 16#03253023# );										--| sd s2, 32(a0)	CSP
      DD( 16#02053423# );										--| sd zero, 40(a0)	DR
      DD( 16#0804B583# );										--| ld a1, 128(s1)
      DD( 16#02B53823# );										--| sd a1, 48(a0)	LIM_DSP
      DD( 16#0884B583# );										--| ld a1, 136(s1)
      DD( 16#02B53C23# );										--| sd a1, 56(a0)	LIM_RSP
      DD( 16#0784B583# );										--| ld a1, 120(s1)
      DD( 16#04B53023# );										--| sd a1, 64(a0)	LIM_CSP
      DD( 16#04850613# );										--| addi a2, a0, 72
      DD( 16#00048693# );										--| addi a3, s1, 0
      DD( 16#00F00713# );										--| addi a4, zero, 15
      DD( 16#0006B583# );										--| ld a1, 0(a3)
      DD( 16#00B63023# );										--| sd a1, 0(a2)
      DD( 16#00868693# );										--| addi a3, a3, 8
      DD( 16#00860613# );										--| addi a2, a2, 8
      DD( 16#FFF70713# );										--| addi a4, a4, -1
      DD( 16#FE0716E3# );										--| bne a4, zero, -20
      DD( 16#00000513# );										--| addi a0, zero, 0
      E_PUSH_RAX;

    elsif  M = "SYS_CTX_RESTORE"  then									--| service machine 17 (LLIR V8) : ( @blk -- ) puis 1 ; lot 5
      E_POP_RAX;										--| @blk
      DD( 16#04850613# );										--| addi a2, a0, 72
      DD( 16#00048693# );										--| addi a3, s1, 0
      DD( 16#00F00713# );										--| addi a4, zero, 15
      DD( 16#00063583# );										--| ld a1, 0(a2)
      DD( 16#00B6B023# );										--| sd a1, 0(a3)
      DD( 16#00868693# );										--| addi a3, a3, 8
      DD( 16#00860613# );										--| addi a2, a2, 8
      DD( 16#FFF70713# );										--| addi a4, a4, -1
      DD( 16#FE0716E3# );										--| bne a4, zero, -20
      DD( 16#03053583# );										--| ld a1, 48(a0)
      DD( 16#08B4B023# );										--| sd a1, 128(s1)
      DD( 16#03853583# );										--| ld a1, 56(a0)
      DD( 16#08B4B423# );										--| sd a1, 136(s1)
      DD( 16#04053583# );										--| ld a1, 64(a0)
      DD( 16#06B4BC23# );										--| sd a1, 120(s1)
      DD( 16#00853403# );										--| ld s0, 8(a0)
      DD( 16#01053103# );										--| ld sp, 16(a0)
      DD( 16#01853983# );										--| ld s3, 24(a0)
      DD( 16#02053903# );										--| ld s2, 32(a0)
      DD( 16#00053283# );										--| ld t0, 0(a0)
      DD( 16#00100513# );										--| addi a0, zero, 1
      E_PUSH_RAX;										--| r = 1, sur la pile data restauree
      DD( 16#00028067# );										--| jalr zero, 0(t0)

    elsif  M = "SYS_PUT_CHAR"  then
      DD( 16#00040593# );								--| addi a1, s0, 0 (adresse du caractere = sommet de pile)
      DD( 16#00100513# );								--| addi a0, x0, 1 (fd = stdout)
      DD( 16#00100613# );								--| addi a2, x0, 1 (count = 1)
      DD( 16#04000893# );								--| addi a7, x0, 64 (sys_write)
      DD( 16#00000073# );								--| ecall
      DD( 16#FF840413# );								--| DROP : addi s0, s0, -8

    elsif  M = "SYS_PUT_STR"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00873503# );								--| ld  a0, 8(a4)  (a0 = adresse info)
      DD( 16#00C52603# );								--| lw  a2, 12(a0)  (a2 = LST)
      DD( 16#00160613# );								--| addi a2, a2, 1
      DD( 16#00852303# );								--| lw  t1, 8(a0)  (t1 = FST)
      DD( 16#40660633# );								--| sub  a2, a2, t1  (a2 = longueur)
      DD( 16#00073583# );								--| ld  a1, 0(a4)  (a1 = adresse caracteres)
      DD( 16#00100513# );								--| addi a0, x0, 1  (fd = stdout)
      DD( 16#04000893# );								--| addi a7, x0, 64  (sys_write)
      DD( 16#00000073# );								--| ecall

    elsif  M = "SYS_GET_CHAR"  then
      DD( 16#FC010113# );								--| addi sp, sp, -64
      DD( 16#00000513# );								--| addi a0, x0, 0 (fd = stdin)
      DD( 16#000055B7# );								--| lui  a1, 0x5
      DD( 16#40158593# );								--| addi a1, a1, 0x401 (a1 = 0x5401, TCGETS)
      DD( 16#00010613# );								--| addi a2, sp, 0 (adresse du termios temporaire = sp)
      DD( 16#01D00893# );								--| addi a7, x0, 29 (sys_ioctl)
      DD( 16#00000073# );								--| ecall
      DD( 16#00C12503# );								--| lw  a0, 12(sp) (charger c_lflag)
      DD( 16#FF557513# );								--| andi a0, a0, -11 (masquer ICANON et ECHO)
      DD( 16#00A12623# );								--| sw  a0, 12(sp) (remettre c_lflag)
      DD( 16#00000513# );								--| addi a0, x0, 0 (fd = stdin)
      DD( 16#000055B7# );								--| lui  a1, 0x5
      DD( 16#40258593# );								--| addi a1, a1, 0x402 (a1 = 0x5402, TCSETS)
      DD( 16#00010613# );								--| addi a2, sp, 0
      DD( 16#01D00893# );								--| addi a7, x0, 29 (sys_ioctl)
      DD( 16#00000073# );								--| ecall
      E_POP_RDI;									--| POP_RDI
      DD( 16#00078593# );								--| addi a1, a5, 0 (buf)
      DD( 16#00000513# );								--| addi a0, x0, 0 (fd = stdin)
      DD( 16#00100613# );								--| addi a2, x0, 1 (count = 1)
      DD( 16#03F00893# );								--| addi a7, x0, 63 (sys_read)
      DD( 16#00000073# );								--| ecall
      DD( 16#00C12503# );								--| lw  a0, 12(sp)
      DD( 16#00A56513# );								--| ori  a0, a0, 0xA (remettre ICANON et ECHO)
      DD( 16#00A12623# );								--| sw  a0, 12(sp)
      DD( 16#00000513# );								--| addi a0, x0, 0
      DD( 16#000055B7# );								--| lui  a1, 0x5
      DD( 16#40258593# );								--| addi a1, a1, 0x402
      DD( 16#00010613# );								--| addi a2, sp, 0
      DD( 16#01D00893# );								--| addi a7, x0, 29
      DD( 16#00000073# );								--| ecall
      DD( 16#04010113# );								--| addi sp, sp, 64

    elsif  M = "SYS_GET_STR"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00873503# );								--| ld  a0, 8(a4)  (a0 = adresse info)
      DD( 16#00C52603# );								--| lw  a2, 12(a0)  (a2 = LST)
      DD( 16#00160613# );								--| addi a2, a2, 1
      DD( 16#00852303# );								--| lw  t1, 8(a0)  (t1 = FST)
      DD( 16#40660633# );								--| sub  a2, a2, t1  (a2 = count)
      DD( 16#00073583# );								--| ld  a1, 0(a4)  (a1 = adresse buffer)
      DD( 16#00000513# );								--| addi a0, x0, 0  (fd = stdin)
      DD( 16#03F00893# );								--| addi a7, x0, 63  (sys_read)
      DD( 16#00000073# );								--| ecall
      E_POP_RSI;									--| POP_RSI
      DD( 16#FFF50513# );								--| addi a0, a0, -1
      DD( 16#00A72023# );								--| sw  a0, 0(a4)

    elsif  M = "SYS_FILE_CREATE"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00873503# );								--| ld  a0, 8(a4) (adresse info)
      DD( 16#00C52603# );								--| lw  a2, 12(a0) (LST)
      DD( 16#00160613# );								--| addi a2, a2, 1
      DD( 16#00852303# );								--| lw  t1, 8(a0) (FST)
      DD( 16#40660633# );								--| sub  a2, a2, t1 (count)
      DD( 16#00073703# );								--| ld  a4, 0(a4) (adresse caracteres source)
      DD( 16#00840793# );								--| addi a5, s0, 8 (destination)
      DD( 16#00060E63# );								--| beq  a2, x0, +28 (saute la boucle si count=0)
      DD( 16#00070283# );								--| lb  t0, 0(a4)
      DD( 16#00578023# );								--| sb  t0, 0(a5)
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0616E3# );								--| bne  a2, x0, -20 (retour au lb)
      DD( 16#00078023# );								--| sb  x0, 0(a5) (NUL final)
      DD( 16#00840793# );								--| addi a5, s0, 8 (remettre a5 au debut de la copie)
      DD( 16#F9C00513# );								--| addi a0, x0, -100  (a0 = AT_FDCWD)
      DD( 16#00078593# );								--| addi a1, a5, 0  (path)
      DD( 16#24200613# );								--| addi a2, x0, 0x242 (O_CREAT | O_RDWR | O_TRUNC : CODI-01, comme la reference)
      DD( 16#1C000693# );								--| addi a3, x0, 0x1C0 (mode = 0700)
      DD( 16#03800893# );								--| addi a7, x0, 56  (sys_openat)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)  (ATTENTION PAS PUSH ! ID rendu sur le lieu result de la fonction)

    elsif  M = "SYS_FILE_OPEN"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00873503# );								--| ld  a0, 8(a4) (adresse info)
      DD( 16#00C52603# );								--| lw  a2, 12(a0) (LST)
      DD( 16#00160613# );								--| addi a2, a2, 1
      DD( 16#00852303# );								--| lw  t1, 8(a0) (FST)
      DD( 16#40660633# );								--| sub  a2, a2, t1 (count)
      DD( 16#00073703# );								--| ld  a4, 0(a4) (adresse caracteres source)
      DD( 16#00840793# );								--| addi a5, s0, 8 (destination)
      DD( 16#00060E63# );								--| beq  a2, x0, +28 (saute la boucle si count=0)
      DD( 16#00070283# );								--| lb  t0, 0(a4)
      DD( 16#00578023# );								--| sb  t0, 0(a5)
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0616E3# );								--| bne  a2, x0, -20 (retour au lb)
      DD( 16#00078023# );								--| sb  x0, 0(a5) (NUL final)
      DD( 16#00840793# );								--| addi a5, s0, 8 (remettre a5 au debut de la copie)
      DD( 16#F9C00513# );								--| addi a0, x0, -100 (AT_FDCWD)
      DD( 16#00078593# );								--| addi a1, a5, 0
      DD( 16#00200613# );								--| addi a2, x0, 2 (O_RDWR)
      DD( 16#00000693# );								--| addi a3, x0, 0 (mode = 0)
      DD( 16#03800893# );								--| addi a7, x0, 56 (sys_openat)
      DD( 16#00000073# );								--| ecall
      DD( 16#00055863# );								--| lot RO : bge a0, x0, +16 (ouvert en lecture-ecriture)
      DD( 16#F9C00513# );								--|   addi a0, x0, -100 (AT_FDCWD ; a1, a3, a7 sont intacts)
      DD( 16#00000613# );								--|   addi a2, x0, 0 (O_RDONLY)
      DD( 16#00000073# );								--|   ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_SET_POS"  then
      E_POP_RDI;									--| POP_RDI
      E_POP_RSI;									--| POP_RSI
      DD( 16#00078513# );								--| addi a0, a5, 0 (fd)
      DD( 16#00070593# );								--| addi a1, a4, 0 (offset)
      DD( 16#00000613# );								--| addi a2, x0, 0 (SEEK_SET)
      DD( 16#03E00893# );								--| addi a7, x0, 62 (sys_lseek)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_GET_POS"  then
      E_POP_RDI;									--| POP_RDI
      DD( 16#00078513# );								--| addi a0, a5, 0 (fd)
      DD( 16#00000593# );								--| addi a1, x0, 0 (offset = 0)
      DD( 16#00100613# );								--| addi a2, x0, 1 (SEEK_CUR)
      DD( 16#03E00893# );								--| addi a7, x0, 62
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_GET_SIZE"  then
      E_POP_RDI;									--| POP_RDI
      DD( 16#00078513# );								--| addi a0, a5, 0
      DD( 16#00000593# );								--| addi a1, x0, 0
      DD( 16#00100613# );								--| addi a2, x0, 1 (SEEK_CUR)
      DD( 16#03E00893# );								--| addi a7, x0, 62
      DD( 16#00000073# );								--| ecall
      DD( 16#00050B13# );								--| addi s6, a0, 0 (s6 = position courante a restaurer)
      DD( 16#00078513# );								--| addi a0, a5, 0
      DD( 16#00000593# );								--| addi a1, x0, 0
      DD( 16#00200613# );								--| addi a2, x0, 2 (SEEK_END)
      DD( 16#03E00893# );								--| addi a7, x0, 62
      DD( 16#00000073# );								--| ecall
      DD( 16#00050B93# );								--| addi s7, a0, 0 (s7 = taille du fichier)
      DD( 16#00078513# );								--| addi a0, a5, 0
      DD( 16#000B0593# );								--| addi a1, s6, 0
      DD( 16#00000613# );								--| addi a2, x0, 0 (SEEK_SET)
      DD( 16#03E00893# );								--| addi a7, x0, 62
      DD( 16#00000073# );								--| ecall
      DD( 16#01743023# );								--| sd  s7, 0(s0)

    elsif  M = "SYS_FILE_WRITE"  then
      E_POP_RDI;									--| POP_RDI
      E_POP_RSI;									--| POP_RSI
      E_POP_RDX;									--| POP_RDX
      DD( 16#00078513# );								--| addi a0, a5, 0 (fd)
      DD( 16#00070593# );								--| addi a1, a4, 0 (buf)
      DD( 16#00068613# );								--| addi a2, a3, 0 (count)
      DD( 16#04000893# );								--| addi a7, x0, 64 (sys_write)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_READ"  then
      E_POP_RDI;									--| POP_RDI
      E_POP_RSI;									--| POP_RSI
      E_POP_RDX;									--| POP_RDX
      DD( 16#00078513# );								--| addi a0, a5, 0
      DD( 16#00070593# );								--| addi a1, a4, 0
      DD( 16#00068613# );								--| addi a2, a3, 0
      DD( 16#03F00893# );								--| addi a7, x0, 63 (sys_read)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_CLOSE"  then
      E_POP_RDI;									--| POP_RDI
      DD( 16#00078513# );								--| addi a0, a5, 0
      DD( 16#03900893# );								--| addi a7, x0, 57 (sys_close)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_FILE_DELETE"  then
      E_POP_RSI;									--| POP_RSI
      DD( 16#00873503# );								--| ld  a0, 8(a4) (adresse info)
      DD( 16#00C52603# );								--| lw  a2, 12(a0) (LST)
      DD( 16#00160613# );								--| addi a2, a2, 1
      DD( 16#00852303# );								--| lw  t1, 8(a0) (FST)
      DD( 16#40660633# );								--| sub  a2, a2, t1 (count)
      DD( 16#00073703# );								--| ld  a4, 0(a4) (adresse caracteres source)
      DD( 16#00840793# );								--| addi a5, s0, 8 (destination)
      DD( 16#00060E63# );								--| beq  a2, x0, +28 (saute la boucle si count=0)
      DD( 16#00070283# );								--| lb  t0, 0(a4)
      DD( 16#00578023# );								--| sb  t0, 0(a5)
      DD( 16#00170713# );								--| addi a4, a4, 1
      DD( 16#00178793# );								--| addi a5, a5, 1
      DD( 16#FFF60613# );								--| addi a2, a2, -1
      DD( 16#FE0616E3# );								--| bne  a2, x0, -20 (retour au lb)
      DD( 16#00078023# );								--| sb  x0, 0(a5) (NUL final)
      DD( 16#00840793# );								--| addi a5, s0, 8 (remettre a5 au debut de la copie)
      DD( 16#F9C00513# );								--| addi a0, x0, -100 (AT_FDCWD)
      DD( 16#00078593# );								--| addi a1, a5, 0 (path)
      DD( 16#00000613# );								--| addi a2, x0, 0 (flag)
      DD( 16#02300893# );								--| addi a7, x0, 35 (sys_unlinkat)
      DD( 16#00000073# );								--| ecall
      DD( 16#00A43023# );								--| sd  a0, 0(s0)

    elsif  M = "SYS_EXIT"  then
      if  IR.N_OPS( E ) >= 1  and then  IR.OP_TAG( E, 1 ) = IR.INT_OP  and then  IR.OP_INT( E, 1 ) /= 0  then
        E_QUAD_CONST( 10, IR.OP_INT( E, 1 ) );								--| a0 = code
      else
        DD( 16#00000513# );										--| addi a0, x0, 0
      end if;
      DD( 16#05D00893# );										--| addi a7, x0, 93 (sys_exit)
      DD( 16#00000073# );										--| ecall

    else
      FAULT( "hors table riscv64 : " & M );
    end if;

  end	ENCODE;
	------


			--------
  procedure		PROLOGUE
  is			--------

    T0			: constant INTEGER := TOP;

	--| Les constantes PILE_RETOURS, PILE_DATA, R_DSP, R_RSP et HEAP_SIZE d'EMITS sont ici en dur dans les
	--| immediats : les changer ensemble.
  begin
    --  tas : mmap anonyme de 2 x TAILLE_TAS, dont on garde le bloc aligne sur TAILLE_TAS (lot Booch A20)
    DD( 16#00000513# );										--| addi a0,zero,0
    DD( 16#100005B7# );										--| lui a1,0x10000
    DD( 16#00300613# );										--| addi a2,zero,3
    DD( 16#02200693# );										--| addi a3,zero,34
    DD( 16#FFF00713# );										--| addi a4,zero,-1
    DD( 16#00000793# );										--| addi a5,zero,0
    DD( 16#0DE00893# );										--| addi a7,zero,222
    DD( 16#00000073# );										--| ecall
    DD( 16#00B50A33# );										--| add s4,a0,a1
    DD( 16#F80002B7# );										--| lui t0,0xf8000
    DD( 16#005A7A33# );										--| and s4,s4,t0
    --  zone des piles et de la co-pile : mmap anonyme de 4 Gio, MAP_NORESERVE (lot 4)
    DD( 16#00000513# );										--| addi a0,zero,0
    DD( 16#00100593# );										--| addi a1,zero,1
    DD( 16#02059593# );										--| slli a1,a1,0x20
    DD( 16#000046B7# );										--| lui a3,0x4
    DD( 16#02268693# );										--| addi a3,a3,34
    DD( 16#00000073# );										--| ecall
    --  pile des retours, display, pile data ; LIM_DSP, LIM_RSP, LIM_CSP
    DD( 16#040002B7# );										--| lui t0,0x4000
    DD( 16#00550133# );										--| add sp,a0,t0
    DD( 16#00010493# );										--| addi s1,sp,0
    DD( 16#10048413# );										--| addi s0,s1,256
    DD( 16#0084B023# );										--| sd s0,0(s1)
    DD( 16#00510933# );										--| add s2,sp,t0
    DD( 16#00010337# );										--| lui t1,0x10
    DD( 16#40690333# );										--| sub t1,s2,t1
    DD( 16#0864B023# );										--| sd t1,128(s1)
    DD( 16#00001337# );										--| lui t1,0x1
    DD( 16#00650333# );										--| add t1,a0,t1
    DD( 16#0864B423# );										--| sd t1,136(s1)
    DD( 16#00B50333# );										--| add t1,a0,a1
    DD( 16#C0030313# );										--| addi t1,t1,-1024
    DD( 16#0664BC23# );										--| sd t1,120(s1)
    --  co-pile
    DD( 16#01293023# );										--| sd s2,0(s2)
    DD( 16#00090993# );										--| addi s3,s2,0
    DD( 16#00890913# );										--| addi s2,s2,8
    if  TOP - T0 /= TRAITS.PROLOGUE_SIZE  then
      FAULT( "amorcage riscv64 : longueur inattendue" );
    end if;

  end	PROLOGUE;
	--------


	--------------
end	RISCV64_TARGET;
	--------------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
