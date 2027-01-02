------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--	Lot 7 bis : les objets et leurs types, decrits dans le .FINC pour CODE /DEBUG.  Comme les reperes de ligne
--	(UTILS.MARQUER), ce sont des commentaires : le code ne depend pas de l'option.
--
--	OBJET		;@V forme type symbole nom
--		V	la valeur est a <symbole> (niveau du cadre + deplacement)
--		I	l'adresse de l'objet est a <symbole> : record, renommage, clause d'adresse
--		T	tableau : <symbole> est le doublet (donnees, bornes)
--		v i r t	parametre, dans sa cellule : valeur, adresse de l'objet, adresse du doublet d'un record,
--			d'un tableau
--
--	TYPE		;@T numero genre ...		( numero : propre a ce .FINC ; "-" : sans nom )
--		I octets S|U nom			entier signe ou non
--		B nom		C nom		BOOLEAN, CHARACTER de STANDARD
--		E octets nom			enumeration ; puis ;@E litteral litteral ...	( 'n : le caractere de code n )
--		F octets nom			flottant
--		X octets numerateur denominateur nom	fixe, et son small
--		P nom				acces ; puis ;@P type
--		R chemin nom			record ; ses symboles sont chemin.composant, chemin.size ; puis
--			;@C type N nom			composant, a chemin.nom
--			;@C type D nom			composant record dynamique, a son descripteur (lot 31)
--			;@C type B nom bit largeur	composant d'une clause de representation
--			;@( nom				partie variante, gouvernee par ce discriminant
--			;@| bas haut bas haut ...		une variante et ses choix (aucun : others)
--			;@)				fin de la partie variante
--		A forme dimensions ... nom		tableau ; puis ;@A type des elements, ;@I type d'indice (un par dimension)
--			D				doublet a l'adresse de l'objet
--			H				designe non contraint : ses bornes sont devant ses donnees
--			S bas haut bas haut ...		bornes statiques
--			R chemin.composant			composant dynamique d'un record : descripteur (option B)
--
--	Un type est decrit par son type de BASE : le nom est celui de la declaration, les bornes d'un sous-type scalaire
--	n'y sont pas.  Ce qui n'est pas decrit (tache, composant a bornes sans place connue) porte le numero 0.

separate ( EXPANDER )
				----------
package body			SYMBOLIQUE
is				----------

  type TYPE_CELL		is record
			  T		: TREE		:= TREE_VOID;
			  FORME		: CHARACTER	:= ' ';					--| des tableaux : D H S R ; U, plus bas
			  COMPOSANT	: TREE		:= TREE_VOID;				--| forme R
			  NUMERO		: NATURAL		:= 0;
			end record;
  TYPES_MAX		:constant			:= 2_000;
  TYPES			: array ( 1 .. TYPES_MAX ) of TYPE_CELL;
  NB_TYPES		: NATURAL			:= 0;
  DECRITS			: NATURAL			:= 0;						--| les premiers sont deja ecrits
  DERNIER_NUMERO		: NATURAL			:= 0;						--| jamais repris : une annexe se lit dans le .FINC
  SORTIE			: NATURAL			:= 0;						--| la sortie ou ils sont ecrits

  LARGEUR			:constant			:= 200;						--| des lignes ;@E


		----
  function	BASE		( T :TREE )		return TREE						--| vue pleine, puis type de base
  is		----
    V	: TREE	:= CODI.FULL_TYPE_VIEW( T );
    B	: TREE;
  begin
    if  V.TY in CLASS_SCALAR  or else  V.TY = DN_CONSTRAINED_ARRAY  or else  V.TY = DN_CONSTRAINED_RECORD  then
      B := D( SM_BASE_TYPE, V );
      if  B /= TREE_VOID  and then  B /= TREE_NIL  then
        V := CODI.FULL_TYPE_VIEW( B );
      end if;
    end if;
    return  V;

  end	BASE;
	----


			------
  procedure		ENTIER		( E :TREE; V :out INTEGER; CONNU :out BOOLEAN )				--| valeur statique, sur 32 bits
  is			------
    SV	: TREE;
  begin
    V := 0;
    CONNU := FALSE;
    SV := CODI.VALEUR_OU_VIDE( E );
    if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
      V := DI( SM_VALUE, E );
      CONNU := TRUE;
    elsif  SV.TY = DN_NUM_VAL  then
      V := INTEGER'VALUE( PRINT_NUM( SV ) );
      CONNU := TRUE;
    end if;
  exception
    when  CONSTRAINT_ERROR | NUMERIC_ERROR =>								--| au-dela de 32 bits
      V := 0;
      CONNU := FALSE;
  end	ENTIER;
	------


			------
  procedure		BORNES		( INDICE :TREE; BAS, HAUT :out INTEGER; CONNUES :out BOOLEAN )
  is			------
    V		:constant TREE	:= CODI.FULL_TYPE_VIEW( INDICE );
    RNG		: TREE;
    OK		: BOOLEAN;
  begin
    BAS := 0;
    HAUT := 0;
    CONNUES := FALSE;
    if  V.TY not in CLASS_SCALAR  then
      return;
    end if;
    RNG := D( SM_RANGE, V );
    if  RNG.TY = DN_RANGE  then
      ENTIER( D( AS_EXP1, RNG ), BAS, OK );
      if  OK  then
        ENTIER( D( AS_EXP2, RNG ), HAUT, OK );
        CONNUES := OK;
      end if;
    end if;

  end	BORNES;
	------


		--------
  function	STATIQUE		( T :TREE )		return BOOLEAN						--| tableau contraint : toutes ses bornes
  is		--------
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    IDX		: TREE;
    BAS, HAUT	: INTEGER;
    CONNUES	: BOOLEAN;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      BORNES( IDX, BAS, HAUT, CONNUES );
      if  not CONNUES  then
        return  FALSE;
      end if;
    end loop;
    return  TRUE;

  end	STATIQUE;
	--------


			---------
  function		REFERENCE		( T_BRUT :TREE; FORME :CHARACTER := ' '; COMPOSANT :TREE := TREE_VOID )	return NATURAL
  is			---------
	--| Le numero du type, a decrire plus tard s'il est nouveau ; 0 s'il n'est pas de ceux qu'on decrit.
    T	: TREE;
    F	: CHARACTER	:= ' ';
  begin
    if  T_BRUT = TREE_VOID  or else  T_BRUT = TREE_NIL  then
      return  0;
    end if;
    T := CODI.FULL_TYPE_VIEW( T_BRUT );

    if  T.TY = DN_ARRAY  or else  T.TY = DN_CONSTRAINED_ARRAY  then
      F := FORME;
      if  F = 'S'  then
        if  T.TY /= DN_CONSTRAINED_ARRAY  or else  not STATIQUE( T )  then
	return  0;
        end if;
      elsif  F = ' '  then
        return  0;
      else
        T := BASE( T );
      end if;
    else
      T := BASE( T );
      if  FORME = 'U'  and then  T.TY = DN_INTEGER  and then  not CODI.IS_UNSIGNED_TYPE( T )  then
        F := 'U';
      end if;
    end if;
    if  T.TY not in CLASS_SCALAR  and then  T.TY /= DN_ACCESS  and then  T.TY /= DN_RECORD
      and then  T.TY /= DN_ARRAY  and then  T.TY /= DN_CONSTRAINED_ARRAY
    then
      return  0;
    end if;

    for  I in reverse 1 .. NB_TYPES  loop
      if  TYPES( I ).T = T  and then  TYPES( I ).FORME = F  and then  TYPES( I ).COMPOSANT = COMPOSANT  then
        return  TYPES( I ).NUMERO;
      end if;
    end loop;
    if  NB_TYPES = TYPES_MAX  then
      return  0;
    end if;
    NB_TYPES := NB_TYPES + 1;
    DERNIER_NUMERO := DERNIER_NUMERO + 1;
    TYPES( NB_TYPES ).T         := T;
    TYPES( NB_TYPES ).FORME     := F;
    TYPES( NB_TYPES ).COMPOSANT := COMPOSANT;
    TYPES( NB_TYPES ).NUMERO    := DERNIER_NUMERO;
    return  DERNIER_NUMERO;

  end	REFERENCE;
	---------


			----------
  function		DE_MEMOIRE	( T_BRUT :TREE )	return NATURAL						--| element, composant ou designe : pas de doublet
  is			----------
    T	:constant TREE	:= CODI.FULL_TYPE_VIEW( T_BRUT );
  begin
    if  T.TY = DN_CONSTRAINED_ARRAY  then
      return  REFERENCE( T, 'S' );
    end if;
    return  REFERENCE( T );
  end	DE_MEMOIRE;
	----------


		---
  function	NOM		( ID :TREE )		return STRING
  is		---
  begin
    return  PRINT_NAME( D( LX_SYMREP, ID ) );
  end	NOM;
	---


			-------------
  procedure		METTRE_LE_NOM	( T :TREE; SUFFIXE :STRING := "" )					--| et la fin de la ligne
  is			-------------
    SRC	:constant TREE	:= D( XD_SOURCE_NAME, T );
  begin
    PUT( ' ' );
    if  SRC.TY in CLASS_TYPE_NAME  then
      CODI.REGIONS_PATH( SRC );
      PUT_LINE( NOM( SRC ) & SUFFIXE );
    else
      PUT_LINE( "-" );										--| type d'un objet : X : ARRAY ...
    end if;
  end	METTRE_LE_NOM;
	-------------


			-------------
  procedure		METTRE_CHEMIN	( REC :TREE )							--| le namespace de ses symboles
  is			-------------
  begin
    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, REC ) );
    PUT( CODI.TYPE_INFO_STR( REC ) );
  end	METTRE_CHEMIN;
	-------------


		------
  function	OCTETS		( T :TREE )		return CHARACTER
  is		------
  begin
    case  CODI.OPER_SIZ_CHAR( T )  is
    when 'B'	=> return  '1';
    when 'W'	=> return  '2';
    when 'D'	=> return  '4';
    when others	=> return  '8';
    end case;
  end	OCTETS;
	------


			---------------------
  procedure		DECRIRE_LES_LITTERAUX	( T :TREE )
  is			---------------------
    LIT_S		: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, T ) );
    LIT		: TREE;
    COLONNE	: NATURAL		:= 0;

		------
    procedure	METTRE	( S :STRING )
    is		------
    begin
      if  COLONNE > 0  and then  COLONNE + S'LENGTH > LARGEUR  then
        NEW_LINE;
        COLONNE := 0;
      end if;
      if  COLONNE = 0  then
        PUT( ";@E" );
        COLONNE := 3;
      end if;
      PUT( ' ' & S );
      COLONNE := COLONNE + 1 + S'LENGTH;

    end	METTRE;
	------

  begin
    while  not IS_EMPTY( LIT_S )  loop
      POP( LIT_S, LIT );
      declare
        S	:constant STRING	:= NOM( LIT );
      begin
        if  S( S'FIRST ) = '''  and then  S'LENGTH >= 3  then						--| un caractere peut etre un blanc
	METTRE( ''' & CODI.IMAGE( CHARACTER'POS( S( S'FIRST + 1 ) ) ) );
        else
	METTRE( S );
        end if;
      end;
    end loop;
    if  COLONNE > 0  then
      NEW_LINE;
    end if;

  end	DECRIRE_LES_LITTERAUX;
	---------------------


			-----------------
  procedure		DECRIRE_COMPOSANT	( ID :TREE )
  is			-----------------
    T	:constant TREE	:= CODI.TYPE_DU_COMPOSANT( ID );
    OCTET, PREMIER, DERNIER, BITS	: INTEGER;
    BAS, HAUT			: INTEGER;
    CONNUES			: BOOLEAN;
    NUMERO			: NATURAL;
  begin
    if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( ID )  then
      REPRESENTED_ITEMS.GET_COMPONENT_REP( ID, OCTET, PREMIER, DERNIER, BITS );
      NUMERO := DE_MEMOIRE( T );
      BORNES( T, BAS, HAUT, CONNUES );
      if  CONNUES  and then  BAS >= 0  then								--| A : INTEGER range 0 .. 7 sur 3 bits : 7, et non -1
        NUMERO := REFERENCE( T, 'U' );
      end if;
      PUT_LINE( ";@C " & CODI.IMAGE( NUMERO ) & " B " & NOM( ID )
	      & INTEGER'IMAGE( 8 * OCTET + PREMIER ) & INTEGER'IMAGE( BITS ) );
    elsif  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  then
      PUT_LINE( ";@C " & CODI.IMAGE( REFERENCE( T, 'R', ID ) ) & " N " & NOM( ID ) );
    elsif  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
      PUT_LINE( ";@C " & CODI.IMAGE( REFERENCE( T ) ) & " D " & NOM( ID ) );
    else
      PUT_LINE( ";@C " & CODI.IMAGE( DE_MEMOIRE( T ) ) & " N " & NOM( ID ) );
    end if;

  end	DECRIRE_COMPOSANT;
	-----------------


			----------------
  procedure		DECRIRE_LES_NOMS	( DECL_S :SEQ_TYPE )
  is			----------------
    DECLS		: SEQ_TYPE	:= DECL_S;
    DECL, ID	: TREE;
    ID_S		: SEQ_TYPE;
  begin
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_VARIABLE_DECL  or else  DECL.TY = DN_DSCRMT_DECL  then
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, ID );
	DECRIRE_COMPOSANT( ID );
        end loop;
      end if;
    end loop;

  end	DECRIRE_LES_NOMS;
	----------------


			----------------------
  procedure		DECRIRE_LES_COMPOSANTS	( LISTE :TREE )
  is			----------------------
    PARTIE	: TREE;
    VAR_S, CHOIX_S	: SEQ_TYPE;
    V, CH		: TREE;
    BAS, HAUT	: INTEGER;
    CONNU		: BOOLEAN;
  begin
    if  LISTE = TREE_VOID  or else  LISTE = TREE_NIL  then
      return;
    end if;
    DECRIRE_LES_NOMS( LIST( D( AS_DECL_S, LISTE ) ) );

    PARTIE := D( AS_VARIANT_PART, LISTE );
    if  PARTIE = TREE_VOID  or else  PARTIE = TREE_NIL  then
      return;
    end if;
    PUT_LINE( ";@( " & NOM( D( SM_DEFN, D( AS_NAME, PARTIE ) ) ) );
    VAR_S := LIST( D( AS_VARIANT_S, PARTIE ) );
    while  not IS_EMPTY( VAR_S )  loop
      POP( VAR_S, V );
      if  V.TY = DN_VARIANT  then
        PUT( ";@|" );
        CHOIX_S := LIST( D( AS_CHOICE_S, V ) );
        while  not IS_EMPTY( CHOIX_S )  loop
	POP( CHOIX_S, CH );
	if  CH.TY /= DN_CHOICE_OTHERS  then
	  EXPRESSIONS.BORNES_CHOIX( CH, BAS, HAUT, CONNU );
	  if  CONNU  then
	    PUT( ' ' & INTEGER'IMAGE( BAS ) & ' ' & INTEGER'IMAGE( HAUT ) );
	  end if;
	end if;
        end loop;
        NEW_LINE;
        DECRIRE_LES_COMPOSANTS( D( AS_COMP_LIST, V ) );
      end if;
    end loop;
    PUT_LINE( ";@)" );

  end	DECRIRE_LES_COMPOSANTS;
	----------------------


			------------------
  procedure		DECRIRE_UN_TABLEAU	( C :TYPE_CELL )
  is			------------------
    B		:constant TREE	:= BASE( C.T );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, B ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
    BAS, HAUT	: INTEGER;
    CONNUES	: BOOLEAN;
    ELEMENT	: TREE		:= D( SM_COMP_TYPE, B );
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    PUT( " A " & C.FORME & NATURAL'IMAGE( N ) );

    if  C.FORME = 'S'  then
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, C.T ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        BORNES( IDX, BAS, HAUT, CONNUES );
        PUT( ' ' & INTEGER'IMAGE( BAS ) & ' ' & INTEGER'IMAGE( HAUT ) );
      end loop;
    elsif  C.FORME = 'R'  then
      PUT( ' ' );
      METTRE_CHEMIN( BASE( D( SM_TYPE_SPEC, D( XD_REGION, C.COMPOSANT ) ) ) );
      PUT( '.' & NOM( C.COMPOSANT ) );
    end if;
    METTRE_LE_NOM( B );

    if  CODI.EST_RECORD_DYNAMIQUE( ELEMENT )  then							--| le pas n'est pas la taille du type
      PUT_LINE( ";@A 0" );
    else
      PUT_LINE( ";@A " & CODI.IMAGE( DE_MEMOIRE( ELEMENT ) ) );
    end if;
    IDX_S := LIST( D( SM_INDEX_S, B ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      PUT_LINE( ";@I " & CODI.IMAGE( REFERENCE( D( SM_TYPE_SPEC, IDX ) ) ) );
    end loop;

  end	DECRIRE_UN_TABLEAU;
	------------------


			-------
  procedure		DECRIRE		( C :TYPE_CELL )
  is			-------
    SRC	: TREE;
    SMALL	: TREE;
    DES	: TREE;
  begin
    PUT( ";@T " & CODI.IMAGE( C.NUMERO ) );

    if  C.T.TY = DN_INTEGER  then
      PUT( " I " & OCTETS( C.T ) );
      if  C.FORME = 'U'  then
        PUT( " U" );
        METTRE_LE_NOM( C.T, "_UNSIGNED" );								--| champ de bits dont le sous-type n'a pas de negatif
      else
        if  CODI.IS_UNSIGNED_TYPE( C.T )  then  PUT( " U" );  else  PUT( " S" );  end if;
        METTRE_LE_NOM( C.T );
      end if;

    elsif  C.T.TY = DN_FLOAT  then
      PUT( " F " & OCTETS( C.T ) );
      METTRE_LE_NOM( C.T );

    elsif  C.T.TY = DN_FIXED  then
      SMALL := D( CD_IMPL_SMALL, C.T );
      PUT( " X " & OCTETS( C.T ) & ' ' & PRINT_NUM( D( XD_NUMER, SMALL ) ) & ' ' & PRINT_NUM( D( XD_DENOM, SMALL ) ) );
      METTRE_LE_NOM( C.T );

    elsif  C.T.TY = DN_ENUMERATION  then
      SRC := D( XD_SOURCE_NAME, C.T );
      if  SRC.TY in CLASS_TYPE_NAME  and then  CODI.EST_STANDARD_PREDEFINI( D( XD_REGION, SRC ) )
        and then  ( NOM( SRC ) = "BOOLEAN"  or else  NOM( SRC ) = "CHARACTER" )
      then
        if  NOM( SRC ) = "BOOLEAN"  then  PUT( " B" );  else  PUT( " C" );  end if;
        METTRE_LE_NOM( C.T );
      else
        PUT( " E " & OCTETS( C.T ) );
        METTRE_LE_NOM( C.T );
        DECRIRE_LES_LITTERAUX( C.T );
      end if;

    elsif  C.T.TY = DN_ACCESS  then
      PUT( " P" );
      METTRE_LE_NOM( C.T );
      DES := D( SM_DESIG_TYPE, C.T );
      if  CODI.EST_ACCES_TABLEAU_NC( C.T )  then
        PUT_LINE( ";@P " & CODI.IMAGE( REFERENCE( DES, 'H' ) ) );
      elsif  DES = TREE_VOID  or else  DES = TREE_NIL  then
        PUT_LINE( ";@P 0" );
      else
        PUT_LINE( ";@P " & CODI.IMAGE( DE_MEMOIRE( DES ) ) );
      end if;

    elsif  C.T.TY = DN_RECORD  then
      PUT( " R " );
      METTRE_CHEMIN( C.T );
      METTRE_LE_NOM( C.T );
      DECRIRE_LES_NOMS( LIST( D( SM_DISCRIMINANT_S, C.T ) ) );
      DECRIRE_LES_COMPOSANTS( D( SM_COMP_LIST, C.T ) );

    else
      DECRIRE_UN_TABLEAU( C );
    end if;

  end	DECRIRE;
	-------


			-------
  procedure		ACHEVER									--| decrire les types cites, qui en citent d'autres
  is			-------
  begin
    while  DECRITS < NB_TYPES  loop
      DECRITS := DECRITS + 1;
      DECRIRE( TYPES( DECRITS ) );
    end loop;
  end	ACHEVER;
	-------


			--------
  procedure		DECLARER		( FORME :CHARACTER; NUMERO :NATURAL; SYMBOLE, NOM_ADA :STRING )
  is			--------
  begin
    if  NUMERO /= 0  then
      PUT_LINE( ";@V " & FORME & ' ' & CODI.IMAGE( NUMERO ) & ' ' & SYMBOLE & ' ' & NOM_ADA );
      ACHEVER;
    end if;
  end	DECLARER;
	--------


			------------------
  procedure		VERIFIER_LA_SORTIE
  is			------------------
  begin
    if  SORTIE /= CODI.NUMERO_DE_SORTIE  then								--| un autre fichier : rien n'y est encore decrit
      SORTIE   := CODI.NUMERO_DE_SORTIE;
      NB_TYPES := 0;
      DECRITS  := 0;
    end if;
  end	VERIFIER_LA_SORTIE;
	------------------


			-----
  procedure		OBJET		( ID :TREE )
  is			-----
    T		:constant TREE	:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
    SYMBOLE	:constant STRING	:= NOM( ID ) & "_disp";
  begin
    if  not CODI.OUTPUT_CODE  then
      return;
    end if;
    VERIFIER_LA_SORTIE;
    if  T.TY = DN_ARRAY  or else  T.TY = DN_CONSTRAINED_ARRAY  then
      DECLARER( 'T', REFERENCE( T, 'D' ), SYMBOLE, NOM( ID ) );
    elsif  T.TY = DN_RECORD  or else  T.TY = DN_CONSTRAINED_RECORD  or else  CODI.EST_INDIRECT( ID )  then
      DECLARER( 'I', REFERENCE( T ), SYMBOLE, NOM( ID ) );
    else
      DECLARER( 'V', REFERENCE( T ), SYMBOLE, NOM( ID ) );
    end if;

  end	OBJET;
	-----


			------
  procedure		INDICE		( ID :TREE; SYMBOLE :STRING )						--| parametre de boucle
  is			------
  begin
    VERIFIER_LA_SORTIE;
    DECLARER( 'V', REFERENCE( D( SM_OBJ_TYPE, ID ) ), SYMBOLE, NOM( ID ) );
  end	INDICE;
	------


			----------
  procedure		PARAMETRES	( PARAM_S :TREE )
  is			----------
    GRP_S		: SEQ_TYPE	:= LIST( PARAM_S );
    GRP, ID, T	: TREE;
    ID_S		: SEQ_TYPE;
  begin
    VERIFIER_LA_SORTIE;
    while  not IS_EMPTY( GRP_S )  loop
      POP( GRP_S, GRP );
      ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, ID );
        T := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
        if  T.TY = DN_ARRAY  or else  T.TY = DN_CONSTRAINED_ARRAY  then
	DECLARER( 't', REFERENCE( T, 'D' ), NOM( ID ) & "_ofs", NOM( ID ) );
        elsif  T.TY = DN_RECORD  or else  T.TY = DN_CONSTRAINED_RECORD  then
	DECLARER( 'r', REFERENCE( T ), NOM( ID ) & "_ofs", NOM( ID ) );
        elsif  GRP.TY = DN_IN  then
	DECLARER( 'v', REFERENCE( T ), NOM( ID ) & "_ofs", NOM( ID ) );
        else
	DECLARER( 'i', REFERENCE( T ), NOM( ID ) & "_ofs", NOM( ID ) );
        end if;
      end loop;
    end loop;

  end	PARAMETRES;
	----------


	----------
end	SYMBOLIQUE;
	----------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
