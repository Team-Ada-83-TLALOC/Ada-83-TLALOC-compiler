------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--	Lot 7, CODE /DEBUG : reperes de ligne lus dans les .FINC.
--
--	Un repere vaut pour tous les elements qui suivent, jusqu'au repere suivant ; la table est donc croissante
--	en numero d'element, et un curseur suffit aux passes, qui avancent dans le meme ordre.

separate ( TARGET_CODE )
				-------
package body			MARQUES
is				-------

  use IR;												--| operateurs d'ELT_ID

  MARQUES_MAX		:constant		:= 1_000_000;
  FICHIERS_MAX		:constant		:= 10_000;

  type MARQUE		is record
			  ELT		: ELT_ID		:= 0;					--| premier element concerne
			  LIGNE		: NATURAL		:= 0;
			  FICHIER		: NATURAL		:= 0;
			  RELANCE		: BOOLEAN		:= FALSE;
			end record;

  TABLE			: array ( 1 .. MARQUES_MAX ) of MARQUE;
  NB			: NATURAL		:= 0;
  CURSEUR			: NATURAL		:= 0;							--| repere en vigueur pendant un parcours

  FICHIERS		: array ( 1 .. FICHIERS_MAX ) of LEX.SLICE;
  NB_FICHIERS		: NATURAL		:= 0;
  EN_LECTURE		: NATURAL		:= 0;

		--  lot 7 bis : lignes ;@V, ;@T... (pas de valeurs initiales : sans /DEBUG, ces pages ne sont pas touchees)

  SYMBOLES_MAX		:constant		:= 1_500_000;
  TEXTES_MAX		:constant		:= 60_000_000;
  TEXTES			: STRING( 1 .. TEXTES_MAX );
  FINS			: array ( 1 .. SYMBOLES_MAX ) of NATURAL;						--| le texte de I va de FINS( I - 1 ) + 1 a FINS( I )
  PORTEES			: array ( 1 .. SYMBOLES_MAX ) of SYMBOLS.SCOPE_ID;
  LECTURES		: array ( 1 .. SYMBOLES_MAX ) of NATURAL;
  DECLARES		: array ( 1 .. SYMBOLES_MAX ) of NATURAL;						--| le repere de ligne en vigueur, rang dans TABLE
  NB_SYMBOLES		: NATURAL		:= 0;
  TEXTES_TOP		: NATURAL		:= 0;


			---------
  function		SIMPLIFIE		( CHEMIN :STRING )		return STRING				--| retire "./" et "rep/../"
  is			---------
    R	: STRING( 1 .. CHEMIN'LENGTH + 1 )	:= CHEMIN & '/';
    N	: NATURAL				:= 0;						--| R( 1 .. N ) : deja simplifie
    D, F	: NATURAL;									--| composant en cours, '/' compris
    P	: NATURAL;									--| debut du dernier composant garde
  begin
    D := 1;
    while  D <= R'LAST  loop
      F := D;
      while  R( F ) /= '/'  loop
        F := F + 1;
      end loop;

      P := N;
      while  P > 1  and then  R( P - 1 ) /= '/'  loop
        P := P - 1;
      end loop;

      if  R( D .. F ) = "./"  then
        null;
      elsif  R( D .. F ) = "../"  and then  N > 0  and then  R( P .. N ) /= "../"  and then  R( P .. N ) /= "/"  then
        N := P - 1;
      else
        R( N + 1 .. N + F - D + 1 ) := R( D .. F );
        N := N + F - D + 1;
      end if;
      D := F + 1;
    end loop;

    if  N = 0  then
      return  CHEMIN;
    end if;
    return  R( 1 .. N - 1 );										--| sans le '/' ajoute

  end	SIMPLIFIE;
	---------


			-------
  procedure		AJOUTER		( LIGNE :NATURAL; RELANCE :BOOLEAN )
  is			-------
    SUIVANT	:constant ELT_ID	:= ELT_ID( IR.ELT_COUNT + 1 );
  begin
    if  NB = 0  or else  TABLE( NB ).ELT /= SUIVANT  then							--| sinon le repere precedent n'a servi a rien
      if  NB = MARQUES_MAX  then
        PUT_LINE( "TARGET_CODE.MARQUES : table des lignes pleine (MARQUES_MAX)" );
        raise  LEX.LEX_FAULT;
      end if;
      NB := NB + 1;
    end if;
    TABLE( NB ).ELT     := SUIVANT;
    TABLE( NB ).LIGNE   := LIGNE;
    TABLE( NB ).FICHIER := EN_LECTURE;
    TABLE( NB ).RELANCE := RELANCE;

  end	AJOUTER;
	-------


			-------------
  procedure		NOTER_FICHIER	( NOM :STRING )
  is			-------------
    S	:constant STRING	:= SIMPLIFIE( NOM );
  begin
    for  I in reverse 1 .. NB_FICHIERS  loop
      if  LEX.IMAGE( FICHIERS( I ) ) = S  then
        EN_LECTURE := I;
        return;
      end if;
    end loop;
    if  NB_FICHIERS = FICHIERS_MAX  then
      PUT_LINE( "TARGET_CODE.MARQUES : table des sources pleine (FICHIERS_MAX)" );
      raise  LEX.LEX_FAULT;
    end if;
    NB_FICHIERS := NB_FICHIERS + 1;
    FICHIERS( NB_FICHIERS ) := LEX.POOL_STRING( S );
    EN_LECTURE := NB_FICHIERS;

  end	NOTER_FICHIER;
	-------------


			-----------
  procedure		NOTER_LIGNE	( N :NATURAL )
  is			-----------
  begin
    AJOUTER( N, RELANCE => FALSE );
  end	NOTER_LIGNE;
	-----------


			-------------
  procedure		NOTER_RELANCE
  is			-------------
  begin
    if  NB = 0  then
      AJOUTER( 0, RELANCE => TRUE );
    else
      AJOUTER( TABLE( NB ).LIGNE, RELANCE => TRUE );
    end if;
  end	NOTER_RELANCE;
	-------------


			-------------
  procedure		NOTER_SYMBOLE	( TEXTE :STRING; LECTURE :NATURAL )
  is			-------------
  begin
    if  NB_SYMBOLES = SYMBOLES_MAX  or else  TEXTES_TOP + TEXTE'LENGTH > TEXTES_MAX  then
      PUT_LINE( "TARGET_CODE.MARQUES : table des symboles pleine (SYMBOLES_MAX, TEXTES_MAX)" );
      raise  LEX.LEX_FAULT;
    end if;
    NB_SYMBOLES := NB_SYMBOLES + 1;
    TEXTES( TEXTES_TOP + 1 .. TEXTES_TOP + TEXTE'LENGTH ) := TEXTE;
    TEXTES_TOP := TEXTES_TOP + TEXTE'LENGTH;
    FINS( NB_SYMBOLES )     := TEXTES_TOP;
    PORTEES( NB_SYMBOLES )  := SYMBOLS.CURRENT_SCOPE;
    LECTURES( NB_SYMBOLES ) := LECTURE;
    DECLARES( NB_SYMBOLES ) := NB;

  end	NOTER_SYMBOLE;
	-------------


			------------------
  function		NOMBRE_DE_SYMBOLES					return NATURAL
  is			------------------
  begin
    return  NB_SYMBOLES;
  end	NOMBRE_DE_SYMBOLES;
	------------------


			-------
  function		SYMBOLE		( T :POSITIVE )			return STRING
  is			-------
    DEBUT	: POSITIVE	:= 1;
  begin
    if  T > 1  then
      DEBUT := FINS( T - 1 ) + 1;
    end if;
    return  TEXTES( DEBUT .. FINS( T ) );
  end	SYMBOLE;
	-------


			-----------------
  function		PORTEE_DU_SYMBOLE	( T :POSITIVE )			return SYMBOLS.SCOPE_ID
  is			-----------------
  begin
    return  PORTEES( T );
  end	PORTEE_DU_SYMBOLE;
	-----------------


			------------------
  function		LECTURE_DU_SYMBOLE	( T :POSITIVE )			return NATURAL
  is			------------------
  begin
    return  LECTURES( T );
  end	LECTURE_DU_SYMBOLE;
	------------------


			----------------
  function		LIGNE_DU_SYMBOLE	( T :POSITIVE )			return NATURAL
  is			----------------
  begin
    if  DECLARES( T ) = 0  then
      return  0;
    end if;
    return  TABLE( DECLARES( T ) ).LIGNE;
  end	LIGNE_DU_SYMBOLE;
	----------------


			------------------
  function		FICHIER_DU_SYMBOLE	( T :POSITIVE )			return NATURAL
  is			------------------
  begin
    if  DECLARES( T ) = 0  then
      return  0;
    end if;
    return  TABLE( DECLARES( T ) ).FICHIER;
  end	FICHIER_DU_SYMBOLE;
	------------------


			------------------
  function		FICHIER_EN_LECTURE				return NATURAL
  is			------------------
  begin
    return  EN_LECTURE;
  end	FICHIER_EN_LECTURE;
	------------------


			---------
  procedure		REPRENDRE		( FICHIER :NATURAL )							--| fin d'un include : la ligne en vigueur etait celle
  is			---------								--| du fichier inclus
  begin
    EN_LECTURE := FICHIER;
    AJOUTER( 0, RELANCE => FALSE );
  end	REPRENDRE;
	---------


			-------
  procedure		REVENIR
  is			-------
  begin
    CURSEUR := 0;
  end	REVENIR;
	-------


			------
  procedure		SITUER		( E :IR.ELT_ID )
  is			------
  begin
    while  CURSEUR < NB  and then  TABLE( CURSEUR + 1 ).ELT <= E  loop
      CURSEUR := CURSEUR + 1;
    end loop;
  end	SITUER;
	------


			-----
  function		LIGNE						return NATURAL
  is			-----
  begin
    if  CURSEUR = 0  or else  TABLE( CURSEUR ).FICHIER = 0  then
      return  0;
    end if;
    return  TABLE( CURSEUR ).LIGNE;
  end	LIGNE;
	-----


			-------
  function		FICHIER						return NATURAL
  is			-------
  begin
    if  CURSEUR = 0  then
      return  0;
    end if;
    return  TABLE( CURSEUR ).FICHIER;
  end	FICHIER;
	-------


			-------
  function		RELANCE						return BOOLEAN
  is			-------
  begin
    return  CURSEUR > 0  and then  TABLE( CURSEUR ).RELANCE;
  end	RELANCE;
	-------


			-----------------
  function		NOMBRE_DE_MARQUES					return NATURAL
  is			-----------------
  begin
    return  NB;
  end	NOMBRE_DE_MARQUES;
	-----------------


			------------------
  function		NOMBRE_DE_FICHIERS					return NATURAL
  is			------------------
  begin
    return  NB_FICHIERS;
  end	NOMBRE_DE_FICHIERS;
	------------------


			--------------
  function		NOM_DU_FICHIER	( F :POSITIVE )			return STRING
  is			--------------
  begin
    return  LEX.IMAGE( FICHIERS( F ) );
  end	NOM_DU_FICHIER;
	--------------


	-------
end	MARQUES;
	-------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
