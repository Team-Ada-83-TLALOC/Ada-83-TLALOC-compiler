------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS )

				-----------
	package body		ALLOCATEURS
				-----------
is

	-- Allocateurs : NEW T'(...) et NEW T, en-tetes des tableaux non contraints (Q1b).

  package CODI	renames EXPANDER.UTILS;
  use CODI;

  COLLECTION	: TREE	:= TREE_VOID;						--| lot 90 : type d'acces de l'allocateur en cours


			-------
  procedure		ALLOUER
  is			-------
	--| Lot 90 (LRM 13.2, 4.8) : la taille (octets) est au sommet de pile.  Collection a
	--| clause T'STORAGE_SIZE (type d'acces ou ancetre, collection partagee par derivation) :
	--| le compteur COLL__ de son espace cumule les tailles allouees ; au-dela de la valeur
	--| de la clause (evaluee a l'emploi, comme 'STORAGE_SIZE) : STORAGE_ERROR (cd7205c).
    TS		: TREE	:= TREE_VOID;
    PRECEDENT	: TREE	:= TREE_VOID;
  begin
    if  COLLECTION /= TREE_VOID  then
      TS := FULL_TYPE_VIEW( COLLECTION );
    end if;
    while  TS /= TREE_VOID  and then  TS /= PRECEDENT
      and then  not ( TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID )
    loop
      PRECEDENT := TS;
      if  D( SM_BASE_TYPE, TS ) /= TREE_VOID  and then  D( SM_BASE_TYPE, TS ) /= TS  then
        TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      elsif  TS.TY = DN_ACCESS  and then  D( SM_DERIVED, TS ) /= TREE_VOID  then
        TS := FULL_TYPE_VIEW( D( SM_DERIVED, TS ) );
      end if;
    end loop;

    if  TS /= TREE_VOID  and then  TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID
      and then  D( XD_SOURCE_NAME, TS ).TY = DN_TYPE_ID
    then
      declare
        OK	:constant STRING	:= LABEL_STR( NEW_LABEL );
        NOM	: TREE		:= D( XD_SOURCE_NAME, TS );
        LVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, TS ) );
      begin
        PUT_LINE( tab & "DUP" );
        PUT( tab & "L" & CODI.T_MOT & tab & LVL & ", " );
        REGIONS_PATH( NOM );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & ".COLL__" );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "DUP" );
        PUT( tab & "S" & CODI.T_MOT & tab & LVL & ", " );
        REGIONS_PATH( NOM );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & ".COLL__" );
        CODE_EXP( D( SM_STORAGE_SIZE, TS ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & OK );
        PUT_LINE( tab & "LCA" & tab & "STANDARD.STORAGE_ERROR__exc.data_ptr" );
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
        PUT_LINE( OK & ':' );
      end;
    end if;
    if  COLLECTION /= TREE_VOID									--| lot 4 : _tas et _carte, dans _standrd.adb,
      and then  D( XD_SOURCE_NAME, FULL_TYPE_VIEW( COLLECTION ) ) /= TREE_VOID			--| sont les deux blocs dont le run-time fait
    then												--| le tas ; tout le reste passe par lui
      declare
        NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, FULL_TYPE_VIEW( COLLECTION ) ) ) );
      begin
        if  NOM( NOM'FIRST ) = '_'  then
	PUT_LINE( tab & "HEAP_ALLOC" );
	return;
        end if;
      end;
    end if;
    CODI.CODE_RESERVER;
  end	ALLOUER;
	-------




			----------------
  procedure		CONTROLE_DESIGNE	( ALLOUE :TREE; NOM_LOCAL :STRING; ACCES :TREE )
  is			----------------
	--| Lot 84 (LRM 4.8) : l'objet alloue doit satisfaire le sous-type designe du type d'acces.
	--| Tableau contraint : memes bornes, dimension par dimension (LRM 3.6.1), lues dans les deux
	--| patrons.  ALLOUE : sous-type de l'objet ; NOM_LOCAL : son patron local (NEW T (c), lot 82),
	--| sinon "".  Sans patron d'un cote ou de l'autre : rien (comme avant).
    CIBLE		: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( ACCES ) ) );
    K		: NATURAL		:= 0;
    IDX_S		: SEQ_TYPE;
    IDX		: TREE;

    function	A_PATRON	( S :TREE )	return BOOLEAN
    is
    begin
      if  S.TY /= DN_CONSTRAINED_ARRAY
        or else  ( D( CD_LEVEL, S ).PT = P  and then  D( CD_LEVEL, S ).TY = DN_VIRGIN )
      then
        return  FALSE;
      end if;
      return  SUFFIXE_PORTEUR( S )'LENGTH > 0
	or else  ( D( XD_SOURCE_NAME, S ).TY in CLASS_TYPE_NAME
		 and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) ) = S );
    end	A_PATRON;

    procedure	BORNE	( S :TREE; NOM :STRING; IS_LAST :BOOLEAN )
    is
    begin
      if  NOM'LENGTH > 0  then
        PUT( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM );
      else
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, S ) ) & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, S ) );
        PUT( TYPE_INFO_STR( S ) );
      end if;
      if  IS_LAST  then  PUT( "._LST_" );  else  PUT( "._FST_" );  end if;
      PUT_LINE( IMAGE( K ) );
    end	BORNE;

  begin
    if  not CODI.CHECKS_ENABLED  or else  CIBLE = ALLOUE  or else  not A_PATRON( CIBLE )
      or else  ALLOUE.TY /= DN_CONSTRAINED_ARRAY
      or else  ( NOM_LOCAL'LENGTH = 0  and then  not A_PATRON( ALLOUE ) )
    then
      return;
    end if;
    IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CIBLE ) ) ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      BORNE( ALLOUE, NOM_LOCAL, IS_LAST => FALSE );
      BORNE( CIBLE, "", IS_LAST => FALSE );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      BORNE( ALLOUE, NOM_LOCAL, IS_LAST => TRUE );
      BORNE( CIBLE, "", IS_LAST => TRUE );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end loop;
  end	CONTROLE_DESIGNE;
	----------------



			----------------------
  procedure		COMPATIBILITE_INDICES	( ARR :TREE; K :NATURAL; INFO :STRING; FST, LST :STRING := "" )
  is			----------------------
	-- LRM 3.6.1 : intervalle NON vide de la dimension K -> ses bornes dans
	-- le sous-type d'indice de ARR, sinon CONSTRAINT_ERROR.  Bornes lues
	-- soit dans un bloc info pointe par la variable INFO (FST_k / LST_k du
	-- type ARR), soit, INFO = "", dans les variables D nommees FST et LST.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, ARR ) );
    IDX		: TREE;
    VIDE		:constant STRING	:= LABEL_STR( NEW_LABEL );

    procedure	BORNE	( IS_LAST :BOOLEAN )
    is
    begin
      if  INFO = ""  then
        if  IS_LAST  then  PUT_LINE( tab & "LD" & tab & LVL & ", " & LST );
        else  PUT_LINE( tab & "LD" & tab & LVL & ", " & FST );  end if;
      else
        PUT( tab & "LID" & tab & LVL & ", " & INFO & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        if  IS_LAST  then  PUT_LINE( TYPE_INFO_STR( ARR ) & ".LST_" & IMAGE( K ) );
        else  PUT_LINE( TYPE_INFO_STR( ARR ) & ".FST_" & IMAGE( K ) );  end if;
      end if;
    end	BORNE;

  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;
    for  I in 1 .. K  loop
      POP( IDX_S, IDX );
    end loop;
    BORNE( TRUE );
    BORNE( FALSE );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BT" & tab & VIDE );
    BORNE( FALSE );
    DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => FALSE );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    BORNE( TRUE );
    DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => TRUE );
    PUT_LINE( tab & "CGT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    PUT_LINE( VIDE & ':' );
  end	COMPATIBILITE_INDICES;
	---------------------


			---------------------
  procedure		ECRIRE_EN_TETE		( BASE :STRING; ARR :TREE; CHAMP :STRING; VALEUR :STRING )
  is			---------------------
	-- Q1b : [__AB<n> + deplacement(CHAMP)] := valeur D.  VALEUR est une ligne
	-- LLIR complete qui empile la valeur (LD lvl, var | LI n).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    if  CHAMP /= "SIZ"  then
      PUT( tab & "LVA" & tab & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
    end if;
    PUT_LINE( VALEUR );
    PUT_LINE( tab & "SD" );
  end	ECRIRE_EN_TETE;
	--------------


			----------------------------
  procedure		ALLOUER_EN_TETE_CONTRAINT	( DESIG :TREE; ARR :TREE )
  is			----------------------------
	-- Q1b : new T (L1 .. H1, ...) / new S (S sous-type contraint de T non
	-- contraint).  Bornes evaluees UNE fois, pas des dimensions, en-tete
	-- ecrit, donnees laissees a zero (tas neuf : acces null).  Laisse
	-- l'@donnees = valeur d'acces.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE		:constant STRING	:= "__AB" & N;
    H		: NATURAL		:= TAILLE_EN_TETE( ARR );
    COMP_BITS	: INTEGER		:= COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG ) );
    IDX		: TREE;
    NB		: NATURAL		:= 0;
    COMP_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, ARR ) );
    ARTICLES_DYN	: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( ARR );			--| lot Booch A18 : element de taille non
    TABLEAUX_DYN	: BOOLEAN		:= COMP_BITS = 0  and then  not ARTICLES_DYN			--| statique -- article dynamique (option B)
				   and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY			--| ou tableau a bornes non statiques.  Le
				   and then  not ( D( CD_LEVEL, COMP_TYPE ).PT = P			--| pas de la compilation vaut alors 0 : on
					         and then  D( CD_LEVEL, COMP_TYPE ).TY = DN_VIRGIN );	--| allouait l'en-tete seul, COMP_SIZ = 0
    PAS		:constant STRING	:= "__APAS" & N;						--| pas en bits, lu une fois

    function	V	( NOM :STRING; K :NATURAL )	return STRING
    is
    begin
      return "__A" & NOM & N & '_' & IMAGE( K );
    end	V;

    function	LE_PAS	return STRING								-- ligne LLIR qui empile le pas (bits)
    is
    begin
      if  ARTICLES_DYN  or else  TABLEAUX_DYN  then
        return tab & "LD" & tab & LVL & ", " & PAS;
      else
        return tab & "LI" & tab & IMAGE( COMP_BITS );
      end if;
    end	LE_PAS;

  begin
    PUT_LINE( "VAR " & BASE & ", " & CODI.T_ADR );
    PUT_LINE( "VAR __ASIZ" & N & ", D" );
    if  ARTICLES_DYN  then									--| _PAS du type tableau, fabrique avec lui
      PUT_LINE( "VAR " & PAS & ", D" );								--| (lot 54, GABARIT_ET_PAS)
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, ARR ) ) & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "._PAS" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & PAS );
    elsif  TABLEAUX_DYN  then									--| taille du patron de l'element (lot 82)
      PUT_LINE( "VAR " & PAS & ", D" );
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
      PUT_LINE( TYPE_INFO_STR( COMP_TYPE ) & ".SIZ__" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & PAS );
    elsif  COMP_BITS = 0  then
      CODI.TROU( "ALLOUER_EN_TETE_CONTRAINT : element de taille inconnue", DESIG );
    end if;
    while  not IS_EMPTY( IDX_S )  loop								-- bornes, une evaluation
      POP( IDX_S, IDX );
      NB := NB + 1;
      PUT_LINE( "VAR " & V( "F", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "L", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "S", NB ) & ", D" );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "F", NB ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "L", NB ) );
      COMPATIBILITE_INDICES( ARR, NB, "", V( "F", NB ), V( "L", NB ) );
    end loop;

    PUT_LINE( LE_PAS );										-- pas de la derniere dimension
    for  K in reverse 1 .. NB  loop
      if  K < NB  then
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "S", K ) );					-- SIZ_k = pas de la dimension k
      end if;
      PUT_LINE( tab & "LD" & tab & LVL & ", " & V( "L", K ) );
      PUT_LINE( tab & "LD" & tab & LVL & ", " & V( "F", K ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "MUL" );
    end loop;
    PUT_LINE( tab & "DUP" );
    CODI.CONTROLE_TAILLE;										--| lot Booch A22
    PUT_LINE( tab & "SD" & tab & LVL & ", __ASIZ" & N );						-- SIZ (bits)
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    ALLOUER;
    PUT_LINE( tab & "SA" & tab & LVL & ", " & BASE );

    ECRIRE_EN_TETE( BASE, ARR, "SIZ", tab & "LD" & tab & LVL & ", __ASIZ" & N );
    ECRIRE_EN_TETE( BASE, ARR, "COMP_SIZ", LE_PAS );
    for  K in 1 .. NB  loop
      ECRIRE_EN_TETE( BASE, ARR, "FST_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "F", K ) );
      ECRIRE_EN_TETE( BASE, ARR, "LST_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "L", K ) );
      if  K < NB  then
        ECRIRE_EN_TETE( BASE, ARR, "SIZ_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "S", K ) );
      end if;
    end loop;

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );									-- @donnees

    if  TACHES.CONTIENT_DES_TACHES( DESIG )  and then  not DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG )  then	--| tasking E5 (LRM 4.8, c85006e) :
      declare											--| new T (1 .. N), composants taches
        OBJ	:constant STRING	:= "__INI" & NEW_LABEL;						--| crees (les autres restent a zero)
        LEN	:constant STRING	:= OBJ & "_L";
      begin
        PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
        PUT_LINE( tab & "LD" & tab & LVL & ", __ASIZ" & N );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
        DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG, OBJ, LEN );
      end;
    elsif  ARTICLES_DYN  then									--| lot Booch A18 (LRM 4.8) : chaque element
      declare											--| recoit une copie du gabarit (descripteurs
        OBJ	:constant STRING	:= "__INI" & NEW_LABEL;						--| poses) puis ses valeurs implicites, comme
        LEN	:constant STRING	:= OBJ & "_L";							--| pour new S, S contraint nomme (lot 27)
        PASO	:constant STRING	:= OBJ & "_P";
        GAB	:constant STRING	:= OBJ & "_G";
      begin
        PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & PASO & ", " & CODI.T_ADR );
        PUT_LINE( "VAR " & GAB & ", " & CODI.T_ADR );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
        PUT_LINE( tab & "LD" & tab & LVL & ", __ASIZ" & N );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
        PUT_LINE( tab & "LD" & tab & LVL & ", " & PAS );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PASO );
        if  DECLARATIONS.ELEMENT_TABLEAU( ARR ).TY = DN_CONSTRAINED_RECORD  then
	PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, ARR ) ) & ", " );				-- gabarit du type
	REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	PUT_LINE( TYPE_INFO_STR( ARR ) & "._GABARIT" );
        else
	DECLARATIONS.CODE_OBJET_DYNAMIQUE( DECLARATIONS.ELEMENT_TABLEAU( ARR ), ( TREE_NIL, TREE_NIL ),
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );	-- gabarit aux defauts
        end if;
        PUT_LINE( tab & "SA" & tab & LVL & ", " & GAB );
        DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG, OBJ, LEN, PASO, GAB );
      end;
    end if;

  end	ALLOUER_EN_TETE_CONTRAINT;
	-------------------------


			-------------------------
  procedure		ALLOUER_EN_TETE_COPIE	( QUALIFIED :TREE; ARR :TREE )
  is			-------------------------
	-- Q1b : new T'( expression ) -- litteral, agregat, objet, tranche, appel,
	-- concatenation : doublet de la source, copie de son bloc info (bornes de
	-- la source, LRM 4.8) puis de ses donnees.  T'(...) sous-type contraint :
	-- bornes de la source egales aux siennes (LRM 4.7), sinon CONSTRAINT_ERROR.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE		:constant STRING	:= "__AB" & N;
    SRC_D		:constant STRING	:= "__ASD" & N;
    SRC_I		:constant STRING	:= "__ASI" & N;
    H		: NATURAL		:= TAILLE_EN_TETE( ARR );
    QUAL_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) );
    EXP		: TREE		:= D( AS_EXP, QUALIFIED );

    procedure	CHAMP_SOURCE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_SOURCE;

  begin
    PUT_LINE( "VAR " & BASE & ", " & CODI.T_ADR );
    PUT_LINE( "VAR " & SRC_D & ", " & CODI.T_ADR );
    PUT_LINE( "VAR " & SRC_I & ", " & CODI.T_ADR );
    while  EXP.TY = DN_PARENTHESIZED  loop
      EXP := D( AS_EXP, EXP );
    end loop;
    CODE_ARRAY_OPERAND( EXP, "ALQ_" & N, QUAL_TYPE,
		    CONTRAINTE_APPLICABLE => QUAL_TYPE.TY = DN_CONSTRAINED_ARRAY );		-- @doublet
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "-1, 0" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

    if  CODI.CHECKS_ENABLED  and then  QUAL_TYPE.TY = DN_CONSTRAINED_ARRAY  then
      declare
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, QUAL_TYPE ) );
        IDX	: TREE;
        K	: NATURAL		:= 0;
      begin
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	CHAMP_SOURCE( "FST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end;
    end if;

    for  K in 1 .. ( TAILLE_INFO_TABLEAU( ARR ) - 4 ) / 12  loop					-- LRM 3.6.1 / 4.8 : bornes
      COMPATIBILITE_INDICES( ARR, K, SRC_I );							-- de la source
    end loop;

    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    ALLOUER;
    PUT_LINE( tab & "SA" & tab & LVL & ", " & BASE );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );						-- bloc info
    PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_INFO_TABLEAU( ARR ) ) );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_I );
    PUT_LINE( tab & "BLKMOV" );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );						-- donnees
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );									-- @donnees

  end	ALLOUER_EN_TETE_COPIE;
	---------------------


			-----------------------
  procedure		ALLOUER_CONTRAINT_COPIE	( QUALIFIED :TREE; DESIG_C :TREE )
  is			-----------------------
	-- Acces a tableau CONTRAINT (pas d'en-tete), new T'( X ) avec T non
	-- contraint : bornes de X egales a celles du designe (LRM 4.8), sinon
	-- CONSTRAINT_ERROR ; bloc de SIZ(X) / 8 octets, copie.  @donnees.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SRC_D		:constant STRING	:= "__ACD" & N;
    SRC_I		:constant STRING	:= "__ACI" & N;
    ARR		: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_C ) );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG_C ) );
    IDX		: TREE;
    K		: NATURAL		:= 0;
    EXP		: TREE		:= D( AS_EXP, QUALIFIED );

    procedure	CHAMP_SOURCE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_SOURCE;

  begin
    PUT_LINE( "VAR " & SRC_D & ", " & CODI.T_ADR );
    PUT_LINE( "VAR " & SRC_I & ", " & CODI.T_ADR );
    while  EXP.TY = DN_PARENTHESIZED  loop
      EXP := D( AS_EXP, EXP );
    end loop;
    CODE_ARRAY_OPERAND( EXP, "ACQ_" & N, FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) ) );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "-1, 0" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "LA" & tab & "-1, " & CODI.OFS_INFO );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );
    if  CODI.CHECKS_ENABLED  then
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        K := K + 1;
        CHAMP_SOURCE( "FST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => FALSE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => TRUE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end if;
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    ALLOUER;
    PUT_LINE( tab & "DUP" );									-- @DST (reste : valeur d'acces)
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );
  end	ALLOUER_CONTRAINT_COPIE;
	-----------------------


				------------------------
  procedure			QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
  is				------------------------

    QUALIFIED	: TREE		:= D( AS_QUALIFIED, QUALIFIED_ALLOCATOR );
    DESIG_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) );
    ANON		:constant STRING	:= "NEW_" & NEW_LABEL;

    DESIG_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
    CONTROLE_QUALIFICATION_AGREGAT( QUALIFIED );							--| lot 89 : NEW T'(L .. R => X) (LRM 4.7)
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_COPIE( QUALIFIED, TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) );
      return;
    end if;

    if  TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) /= TREE_VOID
      and then  TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ).TY = DN_CONSTRAINED_ARRAY
      and then  DESIG_TYPE.TY = DN_ARRAY
    then												--| acces a tableau contraint, T'( X ) non
      ALLOUER_CONTRAINT_COPIE( QUALIFIED, TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) );	--| contraint : bornes de X controlees (4.8)
      return;
    end if;

    CONTROLE_DESIGNE( DESIG_TYPE, "", D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) );				--| lot 84 : NEW T'(X), T contraint

    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then
			--| Option B : new R'( agregat ) -> objet neuf sur le TAS (discriminants
			--| de l'agregat), puis remplissage ; new R'( X ) -> copie integrale de
			--| __TAILLE(X) octets.  Laisse l'@objet = valeur d'acces.
      if  D( AS_EXP, QUALIFIED ).TY = DN_AGGREGATE  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_COMP_S, D( AS_EXP, QUALIFIED ) ) ),
				     SUR_LE_TAS => TRUE );
        PUT_LINE( tab & "DUP" );
        CODE_AGGREGATE( D( AS_EXP, QUALIFIED ), DESIG_TYPE );					-- consomme une copie
      else
        declare
	SRC	:constant STRING	:= "__SRC" & NEW_LABEL;
	LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	BASE_REC	: TREE		:= DESIG_TYPE;
        begin
	if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	  BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	end if;
	PUT_LINE( "VAR " & SRC & ", " & CODI.T_ADR );
	CODE_COMPOSITE_DATA_ADDRESS( D( AS_EXP, QUALIFIED ) );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
	PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	ALLOUER;
	PUT_LINE( tab & "DUP" );								-- @DST (reste : @objet)
	PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );					-- LEN
	PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC (une seule evaluation)
	PUT_LINE( tab & "BLKMOV" );
        end;
      end if;
      return;
    end if;

    if  DESIG_TYPE.TY = DN_RECORD  then
      PUT( tab & "LI" & tab );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".size" );
    elsif  DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE )  then
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STACK_ELEMENT_SIZE ) );							-- scalaire ou acces : un mot au plus
    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
    end if;
    ALLOUER;

    if  D( AS_EXP, QUALIFIED ).TY = DN_AGGREGATE  then
      PUT_LINE( "VAR " & ANON & "_ptr, " & CODI.T_ADR );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & ANON & "_ptr" );
      CODE_AGGREGATE( D( AS_EXP, QUALIFIED ), DESIG_TYPE );
      PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & ANON & "_ptr" );

    elsif  D( AS_EXP, QUALIFIED ).TY = DN_STRING_LITERAL  then
			--| FIX 30/07 (paye par SLICE1, new LIN'("ABCDEFGH")) : l'init
			--| NON-agregat etait IGNOREE en silence -- HEAP_ALLOC puis rien,
			--| tas non initialise.  Litteral : copie en place, l'@alloc reste
			--| en sommet comme valeur d'acces ([ptr] DUP -> [ptr,ptr] + LEN +
			--| @SRC, BLKMOV en consomme 3).  LEN = longueur du litteral
			--| (LX_SYMREP avec guillemets : 'LENGTH - 2).  Les autres formes
			--| d'init restent a faire : TROU ci-dessous, bruyant desormais.
      declare
        LIT_LEN	:constant INTEGER	:= PRINT_NAME( D( LX_SYMREP, D( AS_EXP, QUALIFIED ) ) )'LENGTH - 2;
        LIT_STR	:constant STRING	:= "NEWLIT_" & NEW_LABEL;
      begin
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & IMAGE( LIT_LEN ) );
        CODE_STRING_LITERAL( D( AS_EXP, QUALIFIED ), LIT_STR );
        PUT_LINE( tab & "LCA" & tab & LIT_STR & ".data_ptr" );
        PUT_LINE( tab & "LA" );
        PUT_LINE( tab & "BLKMOV" );
      end;

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID
      and then  ( DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE ) )
    then
			--| new T'( expression ), T scalaire ou acces : valeur controlee
			--| contre le sous-type qualifie (4.7), rangee dans le bloc.
      PUT_LINE( tab & "DUP" );									-- @objet (reste : valeur d'acces)
      CODE_EXP( D( AS_EXP, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) ) );	-- LRM 4.8 : et le sous-type DESIGNE
      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DESIG_TYPE ) );

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID
      and then  ( DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
	        or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD )						--| lot 100 : sous-type record contraint
    then
			--| new T'( objet ), T composite statique : copie du bloc.  Record :
			--| .size octets ; tableau contraint : SIZ du sous-type.  Sous-type
			--| record contraint : discriminants de la source controles (4.7).
      PUT_LINE( tab & "DUP" );									-- @DST
      if  DESIG_TYPE.TY = DN_RECORD  then
        PUT( tab & "LI" & tab );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".size" );
      elsif  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then						--| lot 100 : statique (le dynamique
        declare											--| est traite plus haut) : taille
	BASE_REC	: constant TREE	:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_TYPE ) );		--| du record de base
        begin
	PUT( tab & "LI" & tab );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
        end;
      else
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".SIZ__" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
      end if;
      CODE_COMPOSITE_DATA_ADDRESS( D( AS_EXP, QUALIFIED ) );					-- @SRC
      PUT_LINE( tab & "BLKMOV" );

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID  then
      TROU( "CODE_QUALIFIED_ALLOCATOR init non faite (etait IGNOREE en silence)", D( AS_EXP, QUALIFIED ) );
    end if;

  end	QUALIFIED_ALLOCATOR;
	------------------------


				----------------------
  procedure			SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE )
  is				----------------------
    DESIG_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) );
    DESIG_NAME	: TREE	:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING := TYPE_INFO_STR( DESIG_TYPE );

  begin
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_CONTRAINT( DESIG_TYPE, TABLEAU_DESIGNE( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) ) );
      return;
    end if;

    CONTROLE_DESIGNE( DESIG_TYPE, "", D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );				--| lot 84 : NEW T, T contraint nomme
    if  D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ).TY = DN_CONSTRAINED_ACCESS  then			--| lot 88 : NEW ACC (E) -- contrainte du
      DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ),			--| designe acces (LRM 4.8, c37211e)
					  ANONYME_SEUL => TRUE );
    end if;

    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then
			--| Option B : new R ( D ) -> objet neuf sur le TAS ; new R (type a
			--| defauts) -> discriminants par defaut (liste vide), puis valeurs
			--| implicites des composants (lot 25).
      if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) ),
				     SUR_LE_TAS => TRUE );
      else
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => TRUE );
      end if;
      if  DECLARATIONS.A_INIT_IMPLICITE( DESIG_TYPE )  then					--| lot 25 : valeurs implicites (LRM 4.8)
        declare
          OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
        begin
          PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
          PUT_LINE( tab & "DUP" );								-- @objet (reste : valeur d'acces)
          PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
          DECLARATIONS.CODE_INIT_IMPLICITE( DESIG_TYPE, OBJ );
        end;
      end if;
      return;
    end if;

    if  DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Record statique : bloc de .size (base), puis DISCRIMINANTS
			--| (LRM 4.8) : ceux de la contrainte (new R (3)), sinon les
			--| defauts (new R), puis valeurs implicites des composants (lot 25).
      declare
        BASE_REC	: TREE		:= DESIG_TYPE;
        EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
        USE_NORM	: BOOLEAN		:= FALSE;
        EXP	: TREE;
        DECL_S	: SEQ_TYPE;
        DECL	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
      begin
        if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
	BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_TYPE ) );
	EXP_S    := LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) );
	USE_NORM := TRUE;
        end if;
        PUT( tab & "LI" & tab );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
        PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
        ALLOUER;							-- @objet (valeur d'acces)

        if  BASE_REC.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
	DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    EXP := TREE_VOID;
	    if  USE_NORM  then
	      if  not IS_EMPTY( EXP_S )  then  POP( EXP_S, EXP );  end if;
	    else
	      EXP := D( SM_INIT_EXP, ID );
	    end if;
	    if  EXP /= TREE_VOID  and then  EXP /= TREE_NIL  then
	      PUT_LINE( tab & "DUP" );
	      PUT( tab & "LVA" & tab & ", " );						-- @objet + deplacement
	      REGIONS_PATH( ID );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	      CODE_VALEUR_DISCRIMINANT( DESIG_TYPE, TREE_VOID, ID, EXP );
	      CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
	      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
	    end if;
	  end loop;
	end loop;
	if  DECLARATIONS.A_INIT_IMPLICITE( DESIG_TYPE )  then					--| lot 25 : valeurs implicites (LRM 4.8)
	  declare
	    OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
	    PUT_LINE( tab & "DUP" );								-- @objet (reste : valeur d'acces)
	    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	    DECLARATIONS.CODE_INIT_IMPLICITE( DESIG_TYPE, OBJ );
	  end;
	end if;
        end if;
      end;

    elsif  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
      and then  D( CD_LEVEL, DESIG_TYPE ).PT = P  and then  D( CD_LEVEL, DESIG_TYPE ).TY = DN_VIRGIN
    then
		--| Lot 82 (conception_lot82.md) : NEW T (c), sous-type ANONYME de l'allocateur, sans
		--| patron : elabore ici, a l'evaluation de l'allocateur (LRM 4.8), dans un patron local ;
		--| la taille de l'objet est la sienne (c38201a, c48009h).
      declare
        NOM	:constant STRING	:= "__ALC" & NEW_LABEL;
      begin
        DECLARATIONS.ELABORER_PATRON( NOM, DESIG_TYPE );
        CONTROLE_DESIGNE( DESIG_TYPE, NOM, D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );			--| lot 84 : NEW T (c)
        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM & ".SIZ__" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        ALLOUER;
        if  TACHES.CONTIENT_DES_TACHES( DESIG_TYPE )							--| tasking E5 (LRM 4.8) : les taches composantes
	and then  not DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG_TYPE )				--| sont creees
        then
	declare
	  OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  LEN	:constant STRING	:= OBJ & "_L";
	begin
	  PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
	  PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
	  PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	  PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM & ".SIZ__" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & LEN );
	  DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN );
	end;
        end if;
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

    elsif  DESIG_TYPE.TY = DN_ENUMERATION  then							--| tasking E5 (c87b41a) : NEW CHARACTER, NEW E :
												--| un type enumere n'a pas de cellule SIZ__ ;
												--| taille d'un composant
      PUT_LINE( tab & "LI" & tab & IMAGE( ( COMP_SIZE_BITS( DESIG_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
      ALLOUER;

    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      ALLOUER;
      if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG_TYPE )  then					--| lot 27 : composants records dynamiques
        declare
	OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	LEN	:constant STRING	:= OBJ & "_L";
	PAS	:constant STRING	:= OBJ & "_P";
	GAB	:constant STRING	:= OBJ & "_G";
	NIV	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	TNIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, DESIG_TYPE ) );
        begin
	PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & PAS & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & GAB & ", " & CODI.T_ADR );
	PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	PUT_LINE( tab & "SA" & tab & NIV & ", " & OBJ );
	PUT( tab & "LD" & tab & TNIV & ", " );							-- longueur : SIZ / 8
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & ".SIZ__" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & NIV & ", " & LEN );
	PUT( tab & "LD" & tab & TNIV & ", " );							-- pas : COMP_SIZ / 8
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & "._COMP_SIZ" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & NIV & ", " & PAS );
	if  DECLARATIONS.ELEMENT_TABLEAU( DESIG_TYPE ).TY = DN_CONSTRAINED_RECORD  then
	  PUT( tab & "LA" & tab & TNIV & ", " );						-- gabarit du type
	  REGIONS_PATH( DESIG_NAME );
	  PUT_LINE( DESIG_STR & "._GABARIT" );
	else
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DECLARATIONS.ELEMENT_TABLEAU( DESIG_TYPE ), ( TREE_NIL, TREE_NIL ),
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );	-- gabarit aux defauts
	end if;
	PUT_LINE( tab & "SA" & tab & NIV & ", " & GAB );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN, PAS, GAB );
        end;
      elsif  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  DECLARATIONS.A_INIT_IMPLICITE_TYPE( DESIG_TYPE )  then
        declare										--| lot 26 : composants records (LRM 4.8)
	OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	LEN	:constant STRING	:= OBJ & "_L";
        begin
	PUT_LINE( "VAR " & OBJ & ", " & CODI.T_ADR );
	PUT_LINE( "VAR " & LEN & ", " & CODI.T_ADR );
	PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & ".SIZ__" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & LEN );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN );
        end;
      end if;
    end if;

  end	SUBTYPE_ALLOCATOR;
	----------------------


	-----------
			------------------------
  procedure			CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
  is				------------------------
    SAUVE	: constant TREE	:= COLLECTION;						--| lot 90 : allocateurs emboites
  begin
    COLLECTION := D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR );
    ALLOCATEURS.QUALIFIED_ALLOCATOR( QUALIFIED_ALLOCATOR );
    COLLECTION := SAUVE;
  end	CODE_QUALIFIED_ALLOCATOR;
	------------------------


			----------------------
  procedure			CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE )
  is				----------------------
    SAUVE	: constant TREE	:= COLLECTION;
  begin
    COLLECTION := D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR );
    if  TACHES.CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) )  then			--| tasking E4 : les taches de l'objet alloue
      TACHES.DEBUT_D_ALLOCATEUR( SUBTYPE_ALLOCATOR );							--| sont creees puis activees (LRM 9.3(6))
      ALLOCATEURS.SUBTYPE_ALLOCATOR( SUBTYPE_ALLOCATOR );
      TACHES.FIN_D_ALLOCATEUR( SUBTYPE_ALLOCATOR );
      return;
    end if;
    ALLOCATEURS.SUBTYPE_ALLOCATOR( SUBTYPE_ALLOCATOR );
    COLLECTION := SAUVE;
  end	CODE_SUBTYPE_ALLOCATOR;
	----------------------


end	ALLOCATEURS;
	-----------
