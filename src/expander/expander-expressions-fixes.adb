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

  DEUX_PUISSANCE_62	: constant LONG_INTEGER	:= 4_611_686_018_427_387_904;		--| lot 43 : facteur de 2**62 (diviseurs >= 2**63)



			--------------------
  function		VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE
  is			--------------------
	--| Lot 42 : valeur statique reelle (rationnel exact du frontal, LRM 4.9) de EXP, a
	--| materialiser dans le fixe FIXED_TYPE par CODE_STATIC_FIXED_VALUE. TREE_VOID si
	--| FIXED_TYPE n'est pas un fixe, s'il est formel generique (small inconnu), si le
	--| noeud ne porte pas SM_VALUE (classes de GET_STATIC_VALUE du frontal) ou si la
	--| valeur n'est pas un reel.
    VAL		: TREE;
  begin
    if  FIXED_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( FIXED_TYPE ).TY /= DN_FIXED  then
      return TREE_VOID;
    end if;
    if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, FULL_TYPE_VIEW( FIXED_TYPE ) ) )  then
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
    if  TIENT_64( REP )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( REP ) );
    elsif  BORNE_DE_TYPE  and then  EGAL( REP, OPPOSE( EXACT( LONG_INTEGER'FIRST ) ) )  then			--| borne 2**63 . small (RANGE .. 1.0, small 2**-63) :
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( LONG_INTEGER'LAST ) ) );				--| a un small du dernier nombre modele (LRM 3.5.9)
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
    while  not TIENT_64( RESTE_A_DIVISER )  loop
      FACTEUR := PGCD( RESTE_A_DIVISER, EXACT( DEUX_PUISSANCE_62 ) );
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
    if  not TIENT_64( M )  then
      TROU( "EMIT_FIXED_RESCALE : multiplicateur de recadrage >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
    end if;
    if  TIENT_64( DV )  then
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
    OP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, FUNCTION_CALL ) ) );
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
    if  CODI.IN_GENERIC_BODY
    and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TARGET_TYPE ) )
    then
      PUT_LINE( "; ANOMALIE F-D : T(X*Y) sur formel generique -- F-4/Q2" );
      raise PROGRAM_ERROR;						-- bruyant, jamais silencieux
    end if;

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
	if  not TIENT_64( M )  then
	  TROU( "FIX * FIX : multiplicateur >= 2**63 (" & IMAGE_EXACTE( M ) & ")" );
	end if;
	if  not TIENT_64( D1 )  then						-- premier facteur de D : sa part
	  D1 := PGCD( DV, EXACT( DEUX_PUISSANCE_62 ) );					-- en puissance de 2 (EMIT_DIVISEUR_EXACT
	end if;									-- fait le reste)
	CODE_EXP( PRM_1 );							-- rX
	if  not EGAL( M, EXACT( 1 ) )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( M ) );
	  PUT_LINE( tab & "MUL" );						-- rX.M (M = 1 pour des smalls binaires)
	end if;
	CODE_EXP( PRM_2 );							-- rY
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
	if  not TIENT_64( M )  then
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
end	FIXES;
	-----
