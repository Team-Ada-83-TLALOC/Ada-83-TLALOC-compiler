------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				-----
	package body		FIXES
				-----
is

	-- Types fixes : valeurs statiques exactes, recadrages, multiplication, division et
	-- conversions de fixes (LRM 3.5.9, 4.5.5, 4.6).

  package CODI	renames EXPANDER.UTILS;
  use CODI;




			--------------------
		-------------
  function	NOM_OPERATEUR	( NOM :TREE )		return TREE
  is		-------------
	--| Lot 105 : le designateur d'un appel prefixe STANDARD."*" (X, Y) (c35a08b).
  begin
    if  NOM.TY = DN_SELECTED  then
      return D( AS_DESIGNATOR, NOM );
    end if;
    return NOM;
  end	NOM_OPERATEUR;
	-------------


  function		VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE
  is			--------------------
	--| Lot 42 : valeur statique reelle (rationnel exact du frontal, LRM 4.9) de EXP, a
	--| materialiser dans le fixe FIXED_TYPE par CODE_STATIC_FIXED_VALUE. TREE_VOID si
	--| FIXED_TYPE n'est pas un fixe, si le
	--| noeud ne porte pas SM_VALUE (classes de GET_STATIC_VALUE du frontal) ou si la
	--| valeur n'est pas un reel.
    VAL		: TREE;
  begin
    if  FIXED_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( FIXED_TYPE ).TY /= DN_FIXED  then
      return TREE_VOID;
    end if;
    if  EXP.TY not in CLASS_USED_OBJECT  and then  EXP.TY not in CLASS_NAME_VAL
      and then  EXP.TY not in CLASS_EXP_VAL
    then
      return TREE_VOID;
    end if;
    VAL := D( SM_VALUE, EXP );
    if  VAL = TREE_VOID  or else  VAL.PT = HI  or else  VAL.TY /= DN_REAL_VAL  then
      return TREE_VOID;
    end if;
    return VAL;
  end	VALEUR_FIXE_STATIQUE;
	--------------------


			-----------------------
  procedure		CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE )
  is			-----------------------
	--| Lot 42 (LRM 4.9, 4.6) : representation d'une valeur statique reelle dans le
	--| fixe FIXED_TYPE, calculee EXACTEMENT a la compilation :
	--|   rep = trunc( Nv.Ds / (Dv.Ns) )		(formule unique du pilier fixed, note v1.1 §1)
	--| avec ENTIERS_EXACTS (numerateurs et denominateurs au-dela de 64 bits : small de
	--| 2**-63, SAFE_LARGE ** 2...). rep hors de 64 bits, donc hors du type de base :
	--| CONSTRAINT_ERROR a l'execution (LRM 4.6 ; AI83-00387).  La pile recoit une valeur
	--| dans les deux cas (LI 0, mort, apres le BRA).
    use ENTIERS_EXACTS;
    SMALL		: TREE		:= D( CD_IMPL_SMALL, FIXED_TYPE );
    REP		: ENTIER_EXACT;
  begin
    REP := QUOTIENT( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, VALUE ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		 PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, VALUE ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) ) );
    if  TIENT_MOT( REP )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( REP ) );
    elsif  BORNE_DE_TYPE  and then  EGAL( REP, OPPOSE( EXACT( CODI.MOT_FIRST ) ) )  then			--| borne 2**63 . small (RANGE .. 1.0, small 2**-63) :
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( CODI.MOT_LAST ) ) );				--| a un small du dernier nombre modele (LRM 3.5.9)
    else
      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| valeur hors du type de base
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_STATIC_FIXED_VALUE : valeur statique de plus de 160 chiffres" );

  end	CODE_STATIC_FIXED_VALUE;
	-----------------------


		-----------
  function	TERME_SMALL	( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT
  is		-----------
	--| Lot 43 : numerateur ou denominateur exact d'un small (2**63 compris).
  begin
    if  NUMERATEUR  then
      return ENTIERS_EXACTS.LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) );
    else
      return ENTIERS_EXACTS.LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) );
    end if;
  end	TERME_SMALL;

		--------------------
  procedure	EMIT_DIVISEUR_EXACT	( DIVISEUR :ENTIERS_EXACTS.ENTIER_EXACT )
  is		--------------------
	--| Lot 43 : pile x -> trunc( x / DIVISEUR ), DIVISEUR > 0. Un diviseur de 2**63 ou plus
	--| est emis en facteurs (puissances de 2 d'abord) par l'identite
	--|   trunc( trunc( x / a ) / b ) = trunc( x / (a.b) )	(a, b > 0 entiers).
    use ENTIERS_EXACTS;
    RESTE_A_DIVISER	: ENTIER_EXACT	:= DIVISEUR;
    FACTEUR		: ENTIER_EXACT;
  begin
    while  not TIENT_MOT( RESTE_A_DIVISER )  loop
      FACTEUR := PGCD( RESTE_A_DIVISER, EXACT( CODI.PUISSANCE_MOT ) );
      if  EGAL( FACTEUR, EXACT( 1 ) )  then
        TROU( "EMIT_DIVISEUR_EXACT : diviseur de recadrage >= 2**63 sans facteur 2 (" & IMAGE_EXACTE( DIVISEUR ) & ")" );
      end if;
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( FACTEUR ) );
      PUT_LINE( tab & "DIV" );
      RESTE_A_DIVISER := QUOTIENT( RESTE_A_DIVISER, FACTEUR );
    end loop;
    if  not EGAL( RESTE_A_DIVISER, EXACT( 1 ) )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( RESTE_A_DIVISER ) );
      PUT_LINE( tab & "DIV" );
    end if;
  end	EMIT_DIVISEUR_EXACT;

		------------
  procedure	EMIT_RAPPORT	( MULT, DIV :ENTIERS_EXACTS.ENTIER_EXACT;  OPERATION :STRING )
  is		------------
	--| Lot 8 : pile x -> x * MULT / DIV par CVTIX ou CVTXI.  En P32, un terme peut valoir 2**31
	--| (small de 2**-31) : les deux sont alors changes de signe.  Au-dela : un multiplicateur
	--| ne laisse passer que 0 ; un diviseur est mis en facteurs (CVTIX), ou rend 0 (CVTXI, vers
	--| un entier : un small de moins de 2**-31 ne donne a aucun fixe une valeur de 0.5).
    use ENTIERS_EXACTS;
    LIMITE	: ENTIER_EXACT	:= OPPOSE( EXACT( CODI.MOT_FIRST ) );
    M_OK	: BOOLEAN		:= TIENT_MOT( MULT );
    D_OK	: BOOLEAN		:= TIENT_MOT( DIV );
  begin
    if  not IDL.PROFIL_32  or else  ( M_OK  and then  D_OK )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( MULT ) );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( DIV ) );
      PUT_LINE( tab & OPERATION );
    elsif  ( M_OK  or else  EGAL( MULT, LIMITE ) )  and then  ( D_OK  or else  EGAL( DIV, LIMITE ) )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( OPPOSE( MULT ) ) );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( OPPOSE( DIV ) ) );
      PUT_LINE( tab & OPERATION );
    elsif  D_OK  then
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LI" & tab & "0" );
    elsif  M_OK  and then  OPERATION = "CVTIX"  then
      LIMITE := PGCD( DIV, EXACT( CODI.PUISSANCE_MOT ) );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( MULT ) );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( LIMITE ) );
      PUT_LINE( tab & "CVTIX" );
      EMIT_DIVISEUR_EXACT( QUOTIENT( DIV, LIMITE ) );
    else
      PUT_LINE( tab & "DROP" );
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;
  end	EMIT_RAPPORT;
	------------

		-------------
  procedure	EMIT_FLOTTANT	( V :ENTIERS_EXACTS.ENTIER_EXACT )
  is		-------------
	--| Lot 8 : un terme de small, en flottant.
  begin
    if  ENTIERS_EXACTS.TIENT_MOT( V )  or else  not IDL.PROFIL_32  then
      PUT_LINE( tab & "LI" & tab & ENTIERS_EXACTS.IMAGE_EXACTE( V ) );
      PUT_LINE( tab & "CVTIF" );
    else
      PUT_LINE( tab & "LIF" & tab & ENTIERS_EXACTS.IMAGE_EXACTE( V ) & ".0" );
    end if;
  end	EMIT_FLOTTANT;
	-------------

		-----------------
  procedure	EMIT_FIXED_RESCALE  ( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT )
  is		-----------------
	-- Multiplie la representation au sommet de pile par le rationnel
	-- MULT/DIV, REDUIT ici. Identite si 1/1. CVTIX (I.D.N) fait le
	-- produit en 128 bits intermediaires puis la division (troncature
	-- vers zero -- Q3). FORMULE UNIQUE, note v1.1 §1.
	--| Lot 43 : MULT et DIV exacts (ENTIERS_EXACTS), plus de debordement des produits de
	--| smalls dans l'expanseur ; DIV >= 2**63 en facteurs (EMIT_DIVISEUR_EXACT).
    use ENTIERS_EXACTS;
    G	: ENTIER_EXACT	:= PGCD( MULT, DIV );
    M	: ENTIER_EXACT	:= QUOTIENT( MULT, G );
    DV	: ENTIER_EXACT	:= QUOTIENT( DIV, G );
  begin
    if  EGAL( M, EXACT( 1 ) )  and then  EGAL( DV, EXACT( 1 ) )  then
      return;								-- identite (cas TEQ)
    end if;
    if  IDL.PROFIL_32  and then  ( not TIENT_MOT( M )  or else  not TIENT_MOT( DV ) )  then			--| lot 8
      EMIT_RAPPORT( M, DV, "CVTIX" );
      return;
    end if;
    if  not TIENT_MOT( M )  then
      TROU( "EMIT_FIXED_RESCALE : multiplicateur de recadrage >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
    end if;
    if  TIENT_MOT( DV )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );			-- role DENOM = multiplicateur
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( DV ) );			-- role NUMER = diviseur
      PUT_LINE( tab & "CVTIX" );
    else
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "CVTIX" );
      EMIT_DIVISEUR_EXACT( DV );
    end if;
  end	EMIT_FIXED_RESCALE;

		------------------------------
  procedure	CODE_FIXED_MUL_DIV_CONVERSION ( CONVERSION : TREE )
  is		------------------------------
	-- F-D : T(X*Y) et T(X/Y). La conversion est le SEUL detenteur du
	-- SMALL cible (le DN_FUNCTION_CALL ne porte pas de SM_EXP_TYPE --
	-- dumps F-0/F-1). Elision FIX.INT integree (ex F-B) : l'idiome
	-- impose par sem est T( A * T(N) ) ; l'operande DN_CONVERSION->FIXED
	-- d'un INTEGER est code NU (rA * N exact, meme small, zero perte).

    TARGET_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, CONVERSION ) );
    FUNCTION_CALL	: TREE		:= D( AS_EXP, CONVERSION );
    OP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, NOM_OPERATEUR( D( AS_NAME, FUNCTION_CALL ) ) ) );
    PRM_S : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, FUNCTION_CALL ) );
    PRM_1, PRM_2	: TREE;

    use ENTIERS_EXACTS;
    TS	: TREE		:= D( CD_IMPL_SMALL, TARGET_TYPE );
    NT	: ENTIER_EXACT	:= TERME_SMALL( TS, NUMERATEUR => TRUE );			--| lot 43 : termes exacts
    DT	: ENTIER_EXACT	:= TERME_SMALL( TS, NUMERATEUR => FALSE );

    NX, DX, NY, DY  : ENTIER_EXACT;
    INT_1, INT_2	: TREE;

		---------------
    function	INTEGER_OPERAND	( PRM : TREE )	return TREE
    is		---------------
	-- Rend l'expression ENTIERE nue si PRM est la conversion-idiome
	-- FIXED( <entier> ), TREE_VOID sinon.
      INNER	: TREE;
    begin
      if  PRM.TY = DN_CONVERSION  then
        INNER := D( AS_EXP, PRM );
        if  D( SM_EXP_TYPE, INNER ) /= TREE_VOID
        and then  ( D( SM_EXP_TYPE, INNER ).TY = DN_INTEGER
	   or else  D( SM_EXP_TYPE, INNER ).TY = DN_UNIVERSAL_INTEGER )
        then
	return INNER;
        end if;
      end if;
      return TREE_VOID;
    end	INTEGER_OPERAND;

		-----------
    procedure	SMALL_OF  ( PRM : TREE;  N, D_OUT : out ENTIER_EXACT )
    is		-----------
      SP  : TREE	:= D( CD_IMPL_SMALL, FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM ) ) );
    begin
      N	  := TERME_SMALL( SP, NUMERATEUR => TRUE );
      D_OUT := TERME_SMALL( SP, NUMERATEUR => FALSE );
    end	SMALL_OF;

		---------------
    procedure	EMIT_ZERO_CHECK
    is		---------------
    begin
      if  CODI.CHECKS_ENABLED  then					-- idiome CHK_DIV0, Q7 : NUMERIC_ERROR
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ne_raise_" );
      end if;
    end	EMIT_ZERO_CHECK;

  begin
    POP( PRM_S, PRM_1 );
    POP( PRM_S, PRM_2 );
    INT_1 := INTEGER_OPERAND( PRM_1 );
    INT_2 := INTEGER_OPERAND( PRM_2 );

    if  OP_STR = """*"""  then

      if  INT_2 /= TREE_VOID  then					-- FIX * INT (elision)
        SMALL_OF( PRM_1, NX, DX );
        CODE_EXP( PRM_1 );						-- rX
        CODE_EXP( INT_2 );						-- K nu
        PUT_LINE( tab & "MUL" );					-- rX.K : exact en small source
        EMIT_FIXED_RESCALE( PRODUIT( NX, DT ), PRODUIT( DX, NT ) );	-- source -> cible (souvent identite)

      elsif  INT_1 /= TREE_VOID  then					-- INT * FIX (symetrie)
        SMALL_OF( PRM_2, NY, DY );
        CODE_EXP( PRM_2 );
        CODE_EXP( INT_1 );
        PUT_LINE( tab & "MUL" );
        EMIT_FIXED_RESCALE( PRODUIT( NY, DT ), PRODUIT( DY, NT ) );

      else								-- FIX * FIX
	--| Lot 43 (LRM 4.5.5) : rep = trunc( rX.rY.M / D ), M / D = NX.NY.DT / (DX.DY.NT)
	--| reduit exactement. Produit rX.M.rY sur 128 bits par CVTIX (plus de MUL 64 bits
	--| avant recadrage), puis D en facteurs si D >= 2**63.
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        declare
	NUM	: ENTIER_EXACT	:= PRODUIT( PRODUIT( NX, NY ), DT );
	DEN	: ENTIER_EXACT	:= PRODUIT( PRODUIT( DX, DY ), NT );
	G	: ENTIER_EXACT	:= PGCD( NUM, DEN );
	M	: ENTIER_EXACT	:= QUOTIENT( NUM, G );
	DV	: ENTIER_EXACT	:= QUOTIENT( DEN, G );
	D1	: ENTIER_EXACT	:= DV;
        begin
	if  not TIENT_MOT( M )  then
	  TROU( "FIX * FIX : multiplicateur >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
	end if;
	if  not TIENT_MOT( D1 )  then						-- premier facteur de D : sa part
	  D1 := PGCD( DV, EXACT( CODI.PUISSANCE_MOT ) );					-- en puissance de 2 (EMIT_DIVISEUR_EXACT
	end if;									-- fait le reste)
	CODE_EXP( PRM_1 );							-- rX
	if  not EGAL( M, EXACT( 1 ) )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
	  PUT_LINE( tab & "MUL" );						-- rX.M (M = 1 pour des smalls binaires)
	end if;
	CODE_EXP( PRM_2 );							-- rY
	if  IDL.PROFIL_32  and then  not TIENT_MOT( DV )
	  and then  EST_NUL( RESTE( DV, OPPOSE( EXACT( CODI.MOT_FIRST ) ) ) )		--| lot 8 : diviser d'abord par 2**31 (et
	then									--| non 2**30), sans quoi un produit dont le
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( CODI.MOT_FIRST ) ) );	--| resultat convient deborderait en route
	  PUT_LINE( tab & "CVTIX" );
	  PUT_LINE( tab & "NEG" );
	  EMIT_DIVISEUR_EXACT( QUOTIENT( DV, OPPOSE( EXACT( CODI.MOT_FIRST ) ) ) );
	  return;
	end if;
	PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( D1 ) );
	PUT_LINE( tab & "CVTIX" );						-- trunc( rX.M.rY / D1 ), 128 bits
	EMIT_DIVISEUR_EXACT( QUOTIENT( DV, D1 ) );
        end;
      end if;

    elsif  OP_STR = """/"""  then

      if  INT_2 /= TREE_VOID  then					-- FIX / INT (elision)
        SMALL_OF( PRM_1, NX, DX );
        CODE_EXP( PRM_1 );
        EMIT_FIXED_RESCALE( PRODUIT( NX, DT ), PRODUIT( DX, NT ) );	-- pre-scale : exact par l'identite
        CODE_EXP( INT_2 );						-- trunc( trunc( a/b ) / K ) = trunc( a/(b.K) )
        EMIT_ZERO_CHECK;
        PUT_LINE( tab & "DIV" );					-- troncature (Q3)

      else								-- FIX / FIX
	--| Lot 43 (LRM 4.5.5) : rep = trunc( rX.M / (rY.D) ), M / D = NX.DY.DT / (DX.NY.NT)
	--| reduit exactement : CVTIX( rX, M, rY ) = trunc( rX.M / rY ) sur 128 bits, puis
	--| division par D (meme identite). Plus de pre-troncature de rX.
        SMALL_OF( PRM_1, NX, DX );
        SMALL_OF( PRM_2, NY, DY );
        declare
	NUM	: ENTIER_EXACT	:= PRODUIT( PRODUIT( NX, DY ), DT );
	DEN	: ENTIER_EXACT	:= PRODUIT( PRODUIT( DX, NY ), NT );
	G	: ENTIER_EXACT	:= PGCD( NUM, DEN );
	M	: ENTIER_EXACT	:= QUOTIENT( NUM, G );
	DV	: ENTIER_EXACT	:= QUOTIENT( DEN, G );
        begin
	if  IDL.PROFIL_32  and then  not TIENT_MOT( M )  then				--| lot 8 : rX.2**K / rY, M = IMPAIR . 2**K, par
	  declare								--| une primitive de STANDARD propre a P32
	    IMPAIR	: ENTIER_EXACT	:= M;						--| (src/runtime/p32)
	    K	: NATURAL		:= 0;
	  begin
	    while  EST_NUL( RESTE( IMPAIR, EXACT( 2 ) ) )  loop
	      IMPAIR := QUOTIENT( IMPAIR, EXACT( 2 ) );
	      K := K + 1;
	    end loop;
	    PUT_LINE( tab & "LI" & tab & "0" );					-- lieu resultat
	    CODE_EXP( PRM_2 );							-- rY
	    EMIT_ZERO_CHECK;
	    PUT_LINE( tab & "LI" & tab & IMAGE( K ) );
	    CODE_EXP( PRM_1 );							-- rX
	    if  not EGAL( IMPAIR, EXACT( 1 ) )  then
	      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( IMPAIR ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,QUOTIENT_FIXE_L14" );
	  end;
	  EMIT_DIVISEUR_EXACT( DV );
	  return;
	end if;
	if  not TIENT_MOT( M )  then
	  TROU( "FIX / FIX : multiplicateur >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
	end if;
	CODE_EXP( PRM_1 );							-- rX
	PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
	CODE_EXP( PRM_2 );							-- rY
	EMIT_ZERO_CHECK;
	PUT_LINE( tab & "CVTIX" );						-- trunc( rX.M / rY ), 128 bits
	EMIT_DIVISEUR_EXACT( DV );
        end;
      end if;

    else
      PUT_LINE( "; ANOMALIE F-D : operateur " & OP_STR & " inattendu" );
      raise PROGRAM_ERROR;
    end if;

  end	CODE_FIXED_MUL_DIV_CONVERSION;
	-----------------------------


	-----

			------------------------
  procedure		CODE_VALEUR_FLOTTANTE	( VALUE :TREE )
  is			------------------------
	--| Lot 73 (LRM 4.9, 4.10) : valeur statique reelle (rationnel exact N/D du
	--| frontal) dans un flottant : double IEEE le plus proche (arrondi au pair),
	--| calcule EXACTEMENT par ENTIERS_EXACTS, emis en litteral de base 2
	--| ( LIF 2#1.bbb#E+e ), converti exactement par FLOAT_IO.GET (lot 7).
	--| On cherche s tel que q = N.2**s / D tienne dans 2**52 .. 2**53 - 1 ;
	--| la valeur est alors (q / 2**52) . 2**(52 - s).
	--| Lot 8 : en P32, IEEE simple, NB_BITS = 23 au lieu de 52.
    use ENTIERS_EXACTS;
    N		: ENTIER_EXACT	:= LIRE( PRINT_NUM( D( XD_NUMER, VALUE ) ) );
    DN		: ENTIER_EXACT	:= LIRE( PRINT_NUM( D( XD_DENOM, VALUE ) ) );
    NEGATIVE	: BOOLEAN		:= N.NEGATIF;
    NB_BITS	: INTEGER		:= 52;
    DEUX_NB	: LONG_INTEGER	:= 4_503_599_627_370_496;
    S		: INTEGER;
    NUM, DEN	: ENTIER_EXACT;
    Q, R2	: ENTIER_EXACT;
    QV		: LONG_INTEGER	:= 0;

		----------
    function	PUISSANCE_2	( K :NATURAL )	return ENTIER_EXACT
    is		----------
      P		: ENTIER_EXACT	:= EXACT( 1 );
      RESTE_K	: NATURAL		:= K;
    begin
      while  RESTE_K >= 30  loop
        P := PRODUIT( P, EXACT( 2 ** 30 ) );
        RESTE_K := RESTE_K - 30;
      end loop;
      return  PRODUIT( P, EXACT( 2 ** RESTE_K ) );
    end	PUISSANCE_2;
	----------

		-------
    procedure	FRACTION
    is		-------
    begin
      if  S >= 0  then
        NUM := PRODUIT( N, PUISSANCE_2( S ) );
        DEN := DN;
      else
        NUM := N;
        DEN := PRODUIT( DN, PUISSANCE_2( -S ) );
      end if;
      Q := QUOTIENT( NUM, DEN );
    end	FRACTION;
	--------

		-----
    function	EXPO	( E :INTEGER )	return STRING
    is		-----
    begin
      if  E < 0  then  return  "-" & IMAGE( -E );
      else  return  "+" & IMAGE( E );
      end if;
    end	EXPO;
	-----

  begin
    if  IDL.PROFIL_32  then
      NB_BITS := 23;
      DEUX_NB := 2 ** 23;
    end if;
    if  EST_NUL( N )  then
      PUT_LINE( tab & "LIF" & tab & "0.0" );
      return;
    end if;
    if  NEGATIVE  then  N := OPPOSE( N );  end if;
    if  DN.NEGATIF  then  DN := OPPOSE( DN );  NEGATIVE := not NEGATIVE;  end if;

    S := NB_BITS + ( IMAGE_EXACTE( DN )'LENGTH - IMAGE_EXACTE( N )'LENGTH ) * 3322 / 1000;
    for  ESSAI  in 1 .. 64  loop
      FRACTION;
      if  not TIENT_64( Q )  then
        S := S - 8;
      else
        QV := VALEUR_64( Q );
        if  QV >= 2 * DEUX_NB  then
	S := S - 1;
        elsif  QV = 0  then
	S := S + 8;
        elsif  QV < DEUX_NB  then
	S := S + 1;
        else
	exit;
        end if;
      end if;
    end loop;

    R2 := PRODUIT( RESTE( NUM, DEN ), EXACT( 2 ) );						--| arrondi au plus proche, au pair
    if  VALEUR_64( QUOTIENT( R2, DEN ) ) >= 1  then
      if  not EGAL( R2, DEN )  or else  QV mod 2 = 1  then
        QV := QV + 1;
      end if;
    end if;
    if  QV = 2 * DEUX_NB  then
      QV := DEUX_NB;
      S := S - 1;
    end if;

    if  IDL.PROFIL_32  and then  NB_BITS - S >= 128  then								--| lot 8 : hors de FLOAT (LRM 4.10)
      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LIF" & tab & "0.0" );
      return;
    end if;
    if  NB_BITS - S > 1023  or else  ( NB_BITS - S < -1022  and then  not IDL.PROFIL_32 )  then
      TROU( "CODE_VALEUR_FLOTTANTE : hors des doubles normalises" );
    end if;

    declare
      BITS	: STRING( 1 .. NB_BITS );
      M	: LONG_INTEGER	:= QV - DEUX_NB;
      DERNIER	: NATURAL		:= 1;
    begin
      for  K  in reverse BITS'RANGE  loop
        BITS( K ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + INTEGER( M mod 2 ) );
        M := M / 2;
      end loop;
      for  K  in BITS'RANGE  loop
        if  BITS( K ) = '1'  then  DERNIER := K;  end if;
      end loop;
      PUT_LINE( tab & "LIF" & tab & "2#1." & BITS( 1 .. DERNIER ) & "#E" & EXPO( NB_BITS - S ) );
    end;
    if  NEGATIVE  then
      PUT_LINE( tab & "FNEG" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_VALEUR_FLOTTANTE : valeur statique de plus de 160 chiffres" );

  end	CODE_VALEUR_FLOTTANTE;
	------------------------


			--------------------
  function		DANS_LE_TYPE_DE_BASE	( VALUE, CIBLE :TREE )	return BOOLEAN
  is			--------------------
	--| Lot 2 bis (extrait de CODE_VALEUR_STATIQUE) : la valeur entiere statique VALUE tient dans
	--| 64 bits et, si CIBLE est un type entier, dans l'intervalle (statique) de son type de BASE.
	--| Hors de celui-ci la conversion implicite leve CONSTRAINT_ERROR (2_147_483_648 in INTEGER).
    use ENTIERS_EXACTS;
    V		: ENTIER_EXACT	:= LIRE( PRINT_NUM( VALUE ) );
    T		: TREE		:= CIBLE;
    BASE		: TREE;
    R		: TREE;
    B1, B2	: ENTIER_EXACT;
  begin
    if  not TIENT_MOT( V )  then
      return  FALSE;
    end if;
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_INTEGER  then
      return  TRUE;
    end if;
    BASE := D( SM_BASE_TYPE, T );
    if  BASE = TREE_VOID  or else  BASE = TREE_NIL  then
      BASE := T;
    end if;
    R := D( SM_RANGE, BASE );
    if  R = TREE_VOID  or else  R.TY /= DN_RANGE
      or else  D( SM_VALUE, D( AS_EXP1, R ) ) = TREE_VOID  or else  D( SM_VALUE, D( AS_EXP2, R ) ) = TREE_VOID
    then
      return  TRUE;
    end if;
    B1 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP1, R ) ) ) );
    B2 := LIRE( PRINT_NUM( D( SM_VALUE, D( AS_EXP2, R ) ) ) );
    if  not TIENT_MOT( B1 )  or else  not TIENT_MOT( B2 )  then
      return  TRUE;
    end if;
    return  VALEUR_64( V ) >= VALEUR_64( B1 )  and then  VALEUR_64( V ) <= VALEUR_64( B2 );

  end	DANS_LE_TYPE_DE_BASE;
	--------------------


			--------------------
  procedure		CODE_VALEUR_STATIQUE	( VALUE, CIBLE :TREE )
  is			--------------------
	--| Lot 73 (LRM 4.9, 4.10) : point d'emission unique d'une valeur statique (SM_VALUE)
	--| dans le type CIBLE -- litteral, nombre nomme, constante statique :
	--|   . CIBLE fixe, valeur reelle : representation exacte (lot 42) ;
	--|   . valeur reelle sinon : double le plus proche (CODE_VALEUR_FLOTTANTE) ;
	--|   . valeur entiere : LI si elle tient dans 64 bits, sinon CONSTRAINT_ERROR
	--|     (hors du type de base, LRM 4.10, 11.1 ; NUMERIC_ERROR admis aussi).
    use ENTIERS_EXACTS;
    T		: TREE		:= CIBLE;
    E		: ENTIER_EXACT;

  begin
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  VALUE.PT /= HI  and then  VALUE.TY = DN_REAL_VAL  then
      if  T /= TREE_VOID  and then  T.TY = DN_FIXED  then
        CODE_STATIC_FIXED_VALUE( VALUE, T );
      else
        CODE_VALEUR_FLOTTANTE( VALUE );
      end if;
      return;
    end if;

    E := LIRE( PRINT_NUM( VALUE ) );
    if  DANS_LE_TYPE_DE_BASE( VALUE, T )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( E ) );
    else
      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| hors du type de base
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_VALEUR_STATIQUE : valeur statique de plus de 160 chiffres" );

  end	CODE_VALEUR_STATIQUE;
	--------------------

end	FIXES;
	-----
