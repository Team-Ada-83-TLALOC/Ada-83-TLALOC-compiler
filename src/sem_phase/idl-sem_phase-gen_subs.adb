------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)

					--------
	package body			GEN_SUBS
					--------
is
  use NEWSNAM;
  use VIS_UTIL;
  use PRE_FCNS;


  type FICHE_CORPS;
  type ACCES_FICHE		is access FICHE_CORPS;
  type FICHE_CORPS		is record										--| UN CORPS GENERIQUE ANALYSE DANS CETTE COMPILATION
			  GENERIQUE	: TREE;
			  AST_DEB	: INTEGER;							--| NOEUDS SYNTAXIQUES : DU NOM DU CORPS AU NOEUD DU CORPS
			  AST_FIN	: INTEGER;
			  SEM_DEB	: INTEGER;							--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER;
			  AUTRES	: ACCES_INTERVALLE	:= null;					--| LOT 77 : COPIES DIFFEREES D'INSTANCIATIONS MODELES
			  SUIVANTE	: ACCES_FICHE;
			end record;
  FICHES			: ACCES_FICHE	:= null;

  type ATTENTE;
  type ACCES_ATTENTE		is access ATTENTE;
  type ATTENTE		is record										--| INSTANCIATION ANALYSEE AVANT LE CORPS DE SON GENERIQUE
			  UNIT_ID	: TREE;
			  GENERIQUE	: TREE;
			  NODE_HASH	: NODE_HASH_TYPE;							--| TABLE DE L'INSTANCIATION, SPECIFICATION COPIEE
			  H		: H_TYPE;
			  SUIVANTE	: ACCES_ATTENTE;
			end record;
  ATTENTES			: ACCES_ATTENTE	:= null;
  NOUVELLES			: ACCES_ATTENTE	:= null;						--| LOT 77 : COPIES D'INSTANCIATIONS MODELES EN ATTENTE

  type INSTANCE_COPIEE;
  type ACCES_INSTANCE		is access INSTANCE_COPIEE;
  type INSTANCE_COPIEE		is record										--| LOT 77 : INSTANCE DONT LE CORPS EST COPIE, ET SA TABLE
			  UNIT_ID	: TREE;
			  HASH		: ACCES_HASH;
			  SUIVANTE	: ACCES_INSTANCE;
			end record;
  INSTANCES			: ACCES_INSTANCE	:= null;

  type GREFFE;
  type ACCES_GREFFE		is access GREFFE;
  type GREFFE			is record										--| LOT 78 : CORPS PROPRE DE LA SOUS-UNITE D'UNE SOUCHE
			  PREMIER	: TREE;								--| DANS UN CORPS GENERIQUE (SM_FIRST DE SON NOM)
			  CORPS	: TREE;
			  SUIVANTE	: ACCES_GREFFE;
			end record;
  GREFFES			: ACCES_GREFFE	:= null;

  type SOUCHE_GENERIQUE;
  type ACCES_SOUCHE		is access SOUCHE_GENERIQUE;
  type SOUCHE_GENERIQUE		is record										--| LOT 78 : GENERIQUE DONT LE CORPS EST UNE SOUCHE
			  GENERIQUE	: TREE;								--| DE LA COMPILATION : IL A UN CORPS (EXIGE_UN_CORPS)
			  SUIVANTE	: ACCES_SOUCHE;
			end record;
  SOUCHES			: ACCES_SOUCHE	:= null;

  UNITES_LUES			: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LOT S2 : SPECIFICATIONS LUES EN BIBLIOTHEQUE (NOTER_INSTANCES_LUES)

  CONTROLE_COPIES		: constant BOOLEAN	:= FALSE;						--| MISE AU POINT : CONTROLE ET COMPTE CHAQUE COPIE




			--------------
	function		HASH_NODE_HASH		( NODE_HASH :NODE_HASH_TYPE;
						  NODE	  :TREE )
						return NATURAL
  is
    HASH_CODE	: NATURAL := abs( INTEGER( NODE.PG ) - 79 * INTEGER( NODE.LN ) );
  begin
    HASH_CODE := HASH_CODE mod NODE_HASH.A'LENGTH;
    return HASH_CODE;

  end	HASH_NODE_HASH;
	--------------



			--============--
	procedure		INSERT_NODE_HASH		( NODE_HASH :in out NODE_HASH_TYPE;
						  NEW_NODE  :TREE;
						  OLD_NODE  :TREE )
  is
    HASH_INDEX	: NATURAL := HASH_NODE_HASH( NODE_HASH, OLD_NODE );
    HASH_CHAIN	: TREE	:= NODE_HASH.A( HASH_INDEX );
    NEW_HASH_CHAIN  : TREE	:= MAKE( DN_LIB_INFO );
  begin
    D( XD_SHORT,	 NEW_HASH_CHAIN, HASH_CHAIN );
    D( XD_PRIMARY,	 NEW_HASH_CHAIN, OLD_NODE );
    D( XD_SECONDARY, NEW_HASH_CHAIN, NEW_NODE );
    NODE_HASH.A( HASH_INDEX ) := NEW_HASH_CHAIN;

  end	INSERT_NODE_HASH;
	--============--



			----------------
	procedure		SEARCH_NODE_HASH		( NODE_HASH :in out NODE_HASH_TYPE;
						  NODE	  :in out TREE )
  is
    HASH_INDEX	: NATURAL := HASH_NODE_HASH( NODE_HASH, NODE );
    HASH_CHAIN	: TREE	:= NODE_HASH.A( HASH_INDEX );
  begin
    while HASH_CHAIN /= TREE_VOID loop
      if D( XD_PRIMARY, HASH_CHAIN ) = NODE then
        NODE := D( XD_SECONDARY, HASH_CHAIN );
        exit;
      end if;
      HASH_CHAIN := D( XD_SHORT, HASH_CHAIN );
    end loop;

  end	SEARCH_NODE_HASH;
	----------------



			--========--
	procedure		REPLACE_NODE			( NODE	  :in out TREE;
							  NODE_HASH :in out NODE_HASH_TYPE )
  is
    OLD_NODE	: constant TREE	:= NODE;
  begin
    if NODE = TREE_VOID then									--| LOT 95 : TYPE EN ERREUR (b49007a)
      return;
    end if;
    NODE := COPY_NODE( NODE );
    REQ_UTIL.RECOPIER_MARQUE( OLD_NODE, NODE );							--| LOT 99 (LRM 12.3.2)
    INSERT_NODE_HASH( NODE_HASH, NODE, OLD_NODE );

  end	REPLACE_NODE;
	--========--



			--------
	function		TRADUIRE		( HASH :ACCES_HASH; NODE :TREE ) return TREE
  is
--|	LOT 77 : IMAGE D'UN NOEUD PAR LA TABLE D'UNE INSTANCE ET PAR CELLES DES INSTANCES DONT ELLE DESCEND (COPIE D'UN
--|	GENERIQUE DECLARE DANS UNE INSTANCE) : LA TABLE PROPRE D'ABORD ; SINON L'IMAGE PAR LE PARENT, REPRISE PAR LA TABLE
--|	PROPRE (UN FORMEL DU GENERIQUE D'ORIGINE A POUR IMAGE CELUI DE SA COPIE, QUI A POUR IMAGE L'ACTUEL)
    X		: TREE		:= NODE;
  begin
    if HASH = null then
      return NODE;
    end if;
    SEARCH_NODE_HASH( HASH.T, X );
    if X = NODE then
      X := TRADUIRE( HASH.T.PARENT, NODE );
      if X /= NODE then
	SEARCH_NODE_HASH( HASH.T, X );
      end if;
    end if;
    return X;

  end	TRADUIRE;
	--------



			-------
	function		GREFFON			( ITEM :TREE ) return TREE
  is
--|	LOT 78 : CORPS PROPRE DE LA SOUS-UNITE D'UNE SOUCHE (SOUS-PROGRAMME, PAQUETAGE) D'UN CORPS GENERIQUE, OU TREE_VOID.
--|	LE NOM DU CORPS DE LA SOUS-UNITE A POUR SM_FIRST LE PREMIER NOM DE L'UNITE, OU LE NOM DE LA SOUCHE
    NOM		: TREE;
    G		: ACCES_GREFFE	:= GREFFES;
  begin
    if ( ITEM.TY /= DN_SUBPROGRAM_BODY and then ITEM.TY /= DN_PACKAGE_BODY and then ITEM.TY /= DN_TASK_BODY )	--| TASKING E5 : AUSSI UN
      or else D( AS_BODY, ITEM ).TY /= DN_STUB									--| CORPS DE TACHE
    then
      return TREE_VOID;
    end if;
    NOM := D( AS_SOURCE_NAME, ITEM );
    while G /= null loop
      if G.PREMIER = NOM  or else  G.PREMIER = D( SM_FIRST, NOM ) then
	return G.CORPS;
      end if;
      G := G.SUIVANTE;
    end loop;
    return TREE_VOID;

  end	GREFFON;
	-------



			-------
	procedure		GREFFER			( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE; H :H_TYPE )
  is
--|	LOT 78 : COPIE D'UNE SOUCHE DONT LA SOUS-UNITE EST CONNUE (GREFFON) : LA SOUCHE EST COPIEE (NOM, EN-TETE), PUIS
--|	SON CORPS DN_STUB EST REMPLACE PAR LA COPIE DU BLOC DE LA SOUS-UNITE.  LE NOM ET LES PARAMETRES DE LA SOUS-UNITE
--|	ONT POUR IMAGES CEUX DE LA COPIE DE LA SOUCHE : L'EXPANSEUR CODE UN CORPS ORDINAIRE, DECLARE PAR LA SOUCHE
    SOUCHE		: constant TREE	:= NODE;
    G		: constant TREE	:= GREFFON( NODE );
    BLOC		: TREE		:= D( AS_BODY, G );
    PG, PS		: SEQ_TYPE;
    DG, DS		: TREE;
    IG, IS1		: SEQ_TYPE;
    XG, XS		: TREE;

    procedure	ASSOCIER	( VIEUX, NOEUD_SOUCHE :TREE )
    is
      IMAGE	: TREE	:= NOEUD_SOUCHE;
    begin
      SEARCH_NODE_HASH( NODE_HASH, IMAGE );
      INSERT_NODE_HASH( NODE_HASH, IMAGE, VIEUX );
    end	ASSOCIER;

  begin
    REPLACE_NODE( NODE, NODE_HASH );
    SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
    ASSOCIER( D( AS_SOURCE_NAME, G ), D( AS_SOURCE_NAME, SOUCHE ) );
    if SOUCHE.TY = DN_SUBPROGRAM_BODY then
      PG := LIST( D( AS_PARAM_S, D( AS_HEADER, G ) ) );
      PS := LIST( D( AS_PARAM_S, D( AS_HEADER, SOUCHE ) ) );
      while not IS_EMPTY( PG ) and then not IS_EMPTY( PS ) loop
	POP( PG, DG );
	POP( PS, DS );
	IG := LIST( D( AS_SOURCE_NAME_S, DG ) );
	IS1 := LIST( D( AS_SOURCE_NAME_S, DS ) );
	while not IS_EMPTY( IG ) and then not IS_EMPTY( IS1 ) loop
	  POP( IG, XG );
	  POP( IS1, XS );
	  ASSOCIER( XG, XS );
	end loop;
      end loop;
    end if;
    SUBSTITUTE( BLOC, NODE_HASH, H );
    D( AS_BODY, NODE, BLOC );

  end	GREFFER;
	-------



			---------------------
	function		BASE_SI_ATTRIBUT_BASE	( NODE :TREE; RANG :INTEGER; ANCIEN, VALEUR :TREE ) return TREE
  is
--|	UN TYPE FORMEL DE GENERIQUE LOCAL EST REMPLACE PAR LE SOUS-TYPE ACTUEL (FORMELS_TYPES_A_L_ACTUEL) ; LA OU IL
--|	SERVAIT DE TYPE DE BASE (ATTRIBUT SM_BASE_TYPE), C'EST LA BASE DE L'ACTUEL QU'IL FAUT.  (UNE COPIE EN COURS
--|	D'UN TYPE DE BASE DU CORPS A ENCORE POUR BASE L'ORIGINAL : ELLE N'EST PAS CONCERNEE)
    use IDL_TBL;
  begin
    if A_SPEC( N_SPEC( NODE.TY ).NS_FIRST_A + RANG - 1 ).ATTR = SM_BASE_TYPE
      and then  VALEUR.TY in CLASS_TYPE_SPEC  and then  VALEUR.TY /= DN_INCOMPLETE
      and then  A_ATTRIBUT( SM_BASE_TYPE, VALEUR )							--| TASKING E5 : PAS UN TYPE TACHE (cc1207b)
      and then  D( SM_BASE_TYPE, VALEUR ) /= TREE_VOID
      and then  D( SM_BASE_TYPE, VALEUR ) /= VALEUR
      and then  D( SM_BASE_TYPE, VALEUR ) /= ANCIEN
    then
      return D( SM_BASE_TYPE, VALEUR );
    end if;
    return VALEUR;

  end	BASE_SI_ATTRIBUT_BASE;
	---------------------



			--=================--
	procedure		SUBSTITUTE_ATTRIBUTES		( NODE	  :in out TREE;
							  NODE_HASH :in out NODE_HASH_TYPE;
							  H_IN	  :H_TYPE )
  is
    use IDL_TBL;
    H		: H_TYPE  renames H_IN;

    OLD_ATTRIBUTE	: TREE;
    ATTRIBUTE	: TREE;
  begin

    for I in 1 .. N_SPEC( NODE.TY ).NS_SIZE loop
      ATTRIBUTE	:= DABS( I, NODE );
      OLD_ATTRIBUTE := ATTRIBUTE;

      SUBSTITUTE( ATTRIBUTE, NODE_HASH, H );

      if ATTRIBUTE /= OLD_ATTRIBUTE then
        ATTRIBUTE := BASE_SI_ATTRIBUT_BASE( NODE, INTEGER( I ), OLD_ATTRIBUTE, ATTRIBUTE );
        DABS( I, NODE, ATTRIBUTE );
      end if;
    end loop;

  end	SUBSTITUTE_ATTRIBUTES;
	--=================--



			----------------------------------
	procedure		SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY	( NODE	  :in out TREE;
							  NODE_HASH :in out NODE_HASH_TYPE;
							  H	  :H_TYPE )
  is
    use IDL_TBL;

    OLD_NODE	: constant TREE	:= NODE;
    OLD_ATTRIBUTE	: TREE;
    ATTRIBUTE	: TREE;
  begin


    for I in 1 .. N_SPEC (NODE.TY).NS_SIZE loop
      ATTRIBUTE	:= DABS (I, NODE);
      OLD_ATTRIBUTE := ATTRIBUTE;

      SUBSTITUTE( ATTRIBUTE, NODE_HASH, H );

      if ATTRIBUTE /= OLD_ATTRIBUTE then
        ATTRIBUTE := BASE_SI_ATTRIBUT_BASE( NODE, INTEGER( I ), OLD_ATTRIBUTE, ATTRIBUTE );

        if NODE = OLD_NODE then
	NODE := COPY_NODE( NODE );
	REQ_UTIL.RECOPIER_MARQUE( OLD_NODE, NODE );						--| LOT 99 (LRM 12.3.2)
        end if;

        DABS( I, NODE, ATTRIBUTE );
      end if;

    end loop;

  end	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY;
	----------------------------------



			---
	function		CLE			( T :TREE ) return INTEGER
  is
  begin
    return INTEGER( T.PG ) * 129 + INTEGER( T.LN );									--| ORDRE D'ALLOCATION DU LIEU D'INSERTION 1 (CF. MARQUE_ALLOCATION)

  end	CLE;
	---



			--------
	function		COPIABLE			( NODE :TREE ) return BOOLEAN
  is
  begin
    case NODE.TY is
      when  DN_TXTREP		| DN_NUM_VAL		| DN_REAL_VAL		| DN_SYMBOL_REP
	| DN_HASH			| DN_LIB_INFO		| DN_DEF			| DN_SOURCELINE
	| DN_VIRGIN
	=>
	return FALSE;												--| VALEURS, SYMBOLES, TABLES : JAMAIS RECOPIES
      when others =>
	return TRUE;
    end case;

  end	COPIABLE;
	--------



			----------
	function		EST_PROPRE		( NODE_HASH :NODE_HASH_TYPE;
						  NODE	  :TREE )
						return BOOLEAN
  is
--|	UN NOEUD APPARTIENT EN PROPRE AU CORPS GENERIQUE EN COPIE S'IL A ETE FABRIQUE PAR L'ANALYSE SYNTAXIQUE
--|	DU CORPS, OU PENDANT SON ANALYSE SEMANTIQUE (HORS PAGES D'UNITES WITHEES CHARGEES AVANT SEM_PHASE)
    K		: constant INTEGER	:= CLE( NODE );
    AUTRE		: ACCES_INTERVALLE	:= NODE_HASH.AUTRES;
  begin
    if K >= NODE_HASH.AST_DEB and then K <= NODE_HASH.AST_FIN then
      return TRUE;
    end if;
    if K >= NODE_HASH.SEM_DEB and then K <= NODE_HASH.SEM_FIN then
      return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
    end if;
    while AUTRE /= null loop									--| LOT 77 : COPIES DIFFEREES D'INSTANCIATIONS MODELES
      if K >= AUTRE.DEB and then K <= AUTRE.FIN then
	return not AUTRE.SEM  or else  INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
      end if;
      AUTRE := AUTRE.SUIVANT;
    end loop;
    return FALSE;

  end	EST_PROPRE;
	----------



			------------------
	procedure		COMPLETER_SCALAIRE		( NODE :TREE )
  is			------------------
		--| LOT 67 : UN SOUS-TYPE SCALAIRE FAIT D'UN FORMEL (SUBTYPE S IS FIX DELTA
		--| 0.1 RANGE ..., FIX FORMEL DELTA <>) N'A PAS, A L'ANALYSE, CE QUE SEUL
		--| L'ACTUEL CONNAIT : TAILLE, SMALL, INTERVALLE.  LA COPIE LES PREND A SA
		--| BASE, SUBSTITUEE PAR CELLE DE L'ACTUEL (12.3) : c35904b.  (UN TYPE DERIVE
		--| D'UN FORMEL, TYPE D IS NEW FORM, A POUR PARENT LA BASE PREDEFINIE DANS
		--| DIANA, PAS LE FORMEL : NON TRAITE, cc1227a, c35003b, c38102e.)
    PARENT	: TREE;

    function  VIDE ( T :TREE ) return BOOLEAN is
    begin
      return  T = TREE_VOID  or else  T = TREE_NIL;
    end VIDE;

  begin
    if  NODE.TY /= DN_INTEGER  and then  NODE.TY /= DN_ENUMERATION
      and then  NODE.TY /= DN_FLOAT  and then  NODE.TY /= DN_FIXED
    then
      return;
    end if;
    PARENT := D( SM_DERIVED, NODE );
    if  VIDE( PARENT )  then
      PARENT := D( SM_BASE_TYPE, NODE );
      if  not VIDE( PARENT )  and then  PARENT /= NODE  and then  PARENT.TY = NODE.TY  then
        if  not VIDE( D( SM_DERIVED, PARENT ) )  then
	PARENT := D( SM_DERIVED, PARENT );							--| PREMIER SOUS-TYPE D'UN DERIVE : PARENT DE SA BASE
        end if;
      end if;
    end if;
    if  VIDE( PARENT )  or else  PARENT = NODE  or else  PARENT.TY /= NODE.TY  then
      return;
    end if;

    if  VIDE( D( SM_RANGE, NODE ) )  and then  not VIDE( D( SM_RANGE, PARENT ) )  then
      D( SM_RANGE, NODE, D( SM_RANGE, PARENT ) );
    end if;
    if  NODE.TY /= DN_ENUMERATION  then
      if  ( VIDE( D( CD_IMPL_SIZE, NODE ) )  or else  ( D( CD_IMPL_SIZE, NODE ).PT = HI  and then  DI( CD_IMPL_SIZE, NODE ) <= 0 ) )
        and then  D( CD_IMPL_SIZE, PARENT ).PT = HI  and then  DI( CD_IMPL_SIZE, PARENT ) > 0
      then
        DI( CD_IMPL_SIZE, NODE, DI( CD_IMPL_SIZE, PARENT ) );
      end if;
    end if;
    if  NODE.TY = DN_FIXED  and then  VIDE( D( CD_IMPL_SMALL, NODE ) )  then
      D( CD_IMPL_SMALL, NODE, D( CD_IMPL_SMALL, PARENT ) );
    end if;

  end	COMPLETER_SCALAIRE;
	------------------


			--------------------------
	procedure		COMPLETER_DERIVE_DE_FORMEL	( TYPE_DECL :TREE )
  is			--------------------------
		--| LOT 94 (LRM 3.4, 12.3, c38102e) : TYPE D IS NEW FORM, FORM FORMEL GENERIQUE
		--| DISCRET, FLOTTANT OU FIXE.  A L'ANALYSE, D N'A NI INTERVALLE, NI PRECISION,
		--| NI LITTERAUX, NI TAILLE : SEUL L'ACTUEL LES CONNAIT.  DANS LA COPIE, LE
		--| NOM DU PARENT DESIGNE L'ACTUEL : SES ATTRIBUTS COMPLETENT CE QUI MANQUE A
		--| D ET A SA BASE.  ENTIER : L'EXPANSEUR LIT LES BORNES DANS LE PATRON DU
		--| FORMEL (CODE_INTEGER_DECL), SEULES LES TAILLES SONT POSEES ICI.
    NOM		: TREE;
    SPEC	: TREE;
    PSPEC	: TREE;

    function  VIDE ( T :TREE ) return BOOLEAN is
    begin
      return  T = TREE_VOID  or else  T = TREE_NIL;
    end VIDE;

    procedure  COMPLETER ( N, P :TREE ) is
    begin
      if  VIDE( N )  or else  VIDE( P )  or else  N.TY /= P.TY  then
        return;
      end if;
      if  N.TY /= DN_INTEGER  and then  VIDE( D( SM_RANGE, N ) )  and then  not VIDE( D( SM_RANGE, P ) )  then
        D( SM_RANGE, N, D( SM_RANGE, P ) );
      end if;
      if  ( N.TY = DN_FLOAT  or else  N.TY = DN_FIXED )
        and then  VIDE( D( SM_ACCURACY, N ) )  and then  not VIDE( D( SM_ACCURACY, P ) )
      then
        D( SM_ACCURACY, N, D( SM_ACCURACY, P ) );
      end if;
      if  N.TY = DN_FIXED  and then  VIDE( D( CD_IMPL_SMALL, N ) )  and then  not VIDE( D( CD_IMPL_SMALL, P ) )  then
        D( CD_IMPL_SMALL, N, D( CD_IMPL_SMALL, P ) );
      end if;
      if  N.TY = DN_ENUMERATION  and then  not VIDE( D( SM_LITERAL_S, P ) )
        and then  ( VIDE( D( SM_LITERAL_S, N ) )  or else  IS_EMPTY( LIST( D( SM_LITERAL_S, N ) ) ) )
      then
        D( SM_LITERAL_S, N, D( SM_LITERAL_S, P ) );
      end if;
      if  ( VIDE( D( CD_IMPL_SIZE, N ) )  or else  ( D( CD_IMPL_SIZE, N ).PT = HI  and then  DI( CD_IMPL_SIZE, N ) <= 0 ) )
        and then  D( CD_IMPL_SIZE, P ).PT = HI  and then  DI( CD_IMPL_SIZE, P ) > 0
      then
        DI( CD_IMPL_SIZE, N, DI( CD_IMPL_SIZE, P ) );
      end if;
    end COMPLETER;

  begin
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY /= DN_DERIVED_DEF  then
      return;
    end if;
    SPEC := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, TYPE_DECL ) );
    if  not VIDE( SPEC )  and then  SPEC.TY = DN_INCOMPLETE  then					--| TYPE D ; ... TYPE D IS NEW FORM
      SPEC := D( XD_FULL_TYPE_SPEC, SPEC );
    end if;
    if  VIDE( SPEC )  or else  ( SPEC.TY /= DN_INTEGER  and then  SPEC.TY /= DN_ENUMERATION
			     and then  SPEC.TY /= DN_FLOAT  and then  SPEC.TY /= DN_FIXED )
    then
      return;
    end if;
    NOM := D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
    if  NOM.TY = DN_SUBTYPE_INDICATION  then
      NOM := D( AS_NAME, NOM );
    end if;
    if  NOM.TY = DN_SELECTED  then
      NOM := D( AS_DESIGNATOR, NOM );
    end if;
    if  NOM.TY /= DN_USED_NAME_ID  and then  NOM.TY /= DN_USED_OBJECT_ID  then
      return;
    end if;
    if  VIDE( D( SM_DEFN, NOM ) )  or else  D( SM_DEFN, NOM ).TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    PSPEC := D( SM_TYPE_SPEC, D( SM_DEFN, NOM ) );
    if  VIDE( PSPEC )  or else  PSPEC.TY /= SPEC.TY  then
      return;
    end if;
    COMPLETER( SPEC, PSPEC );
    if  D( SM_BASE_TYPE, SPEC ) /= SPEC  then
      COMPLETER( D( SM_BASE_TYPE, SPEC ), D( SM_BASE_TYPE, PSPEC ) );
    end if;
  end	COMPLETER_DERIVE_DE_FORMEL;
	--------------------------



			-----------------------
	procedure		RACCORDER_TYPE_INCOMPLET	( TYPE_DECL :TREE )
  is			-----------------------
		--| TYPE INCOMPLET DE LA PARTIE PRIVEE D'UN PAQUETAGE GENERIQUE, COMPLETE DANS LE CORPS
		--| (LRM 3.8.1 (3)).  LA COPIE DE LA SPECIFICATION A LAISSE LE TYPE INCOMPLET SANS TYPE
		--| COMPLET (NEWSNAM : LE LIEN EST REFAIT PAR LA DECLARATION COMPLETE).  DANS LA COPIE
		--| D'UN CORPS, LA DECLARATION COMPLETE EST UN NOEUD PROPRE, RECOPIE TEL QUEL SANS PASSER
		--| PAR NEWSNAM : LE LIEN EST REFAIT ICI, DU TYPE INCOMPLET COPIE AU TYPE COMPLET COPIE
    NOM		: constant TREE	:= D( AS_SOURCE_NAME, TYPE_DECL );
    PREMIER	: TREE;
    INCOMPLET	: TREE;

  begin
    if  NOM.PT /= P  or else  NOM.TY /= DN_TYPE_ID  then
      return;
    end if;
    PREMIER := D( SM_FIRST, NOM );
    if  PREMIER = NOM  or else  PREMIER.PT /= P  or else  PREMIER.TY /= DN_TYPE_ID  then
      return;
    end if;
    INCOMPLET := D( SM_TYPE_SPEC, PREMIER );
    if  INCOMPLET.PT = P  and then  INCOMPLET.TY = DN_INCOMPLETE
      and then  D( XD_FULL_TYPE_SPEC, INCOMPLET ) = TREE_VOID
    then
      D( XD_FULL_TYPE_SPEC, INCOMPLET, D( SM_TYPE_SPEC, NOM ) );
    end if;
  end	RACCORDER_TYPE_INCOMPLET;
	-----------------------


				--======--
	procedure			SUBSTITUTE		( NODE	  :in out TREE;
							  NODE_HASH :in out NODE_HASH_TYPE;
							  H_IN	  :H_TYPE )
  is
    OLD_NODE	: constant TREE	:= NODE;
    H		: H_TYPE		renames H_IN;
  begin

    if NODE_HASH.LIMIT > 0 then
      NODE_HASH.LIMIT := NODE_HASH.LIMIT - 1;
    else
      PUT_LINE( "!! RUNAWAY LOOP IN GENERIC SUBSTITUTION" );
      raise PROGRAM_ERROR;
    end if;

    if (NODE.PT = HI or NODE.PT = S) or else (NODE.PG = 0 or else DABS( 0, NODE ).NSIZ = 0) then
      return;
    end if;

    SEARCH_NODE_HASH( NODE_HASH, NODE );

    if NODE /= OLD_NODE then return; end if;

    if NODE_HASH.COPIE_CORPS  and then  COPIABLE( NODE )  and then  EST_PROPRE( NODE_HASH, NODE ) then	--| NOEUD PROPRE AU CORPS GENERIQUE : COPIE FORCEE
      if NODE.TY = DN_ENUMERATION  and then  D( SM_BASE_TYPE, NODE ) /= NODE then
        declare										--| SOUS-TYPE D'UN TYPE FORMEL DISCRET (<>) DONT L'ACTUEL
	BASE	: TREE	:= D( SM_BASE_TYPE, NODE );					--| EST ENTIER : LE SOUS-TYPE COPIE EST UN ENTIER
        begin
	SUBSTITUTE( BASE, NODE_HASH, H );
	if BASE.TY = DN_INTEGER then
	  NODE := COPY_NODE( BASE );
	  D ( SM_DERIVED,	  NODE, D ( SM_DERIVED,	    OLD_NODE ) );
	  DB( SM_IS_ANONYMOUS, NODE, DB( SM_IS_ANONYMOUS, OLD_NODE ) );
	  D ( SM_BASE_TYPE,	  NODE, D ( SM_BASE_TYPE,   OLD_NODE ) );
	  D ( SM_RANGE,	  NODE, D ( SM_RANGE,	    OLD_NODE ) );
	  D ( XD_SOURCE_NAME,  NODE, D ( XD_SOURCE_NAME, OLD_NODE ) );
	  DI( CD_LEVEL,	  NODE, 0 );
	  DB( CD_COMPILED,	  NODE, FALSE );
	  INSERT_NODE_HASH( NODE_HASH, NODE, OLD_NODE );
	  SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
	  return;
	end if;
        end;
      end if;
      if GREFFON( NODE ) /= TREE_VOID then								--| LOT 78 : SOUCHE D'UN CORPS GENERIQUE : LA COPIE
	GREFFER( NODE, NODE_HASH, H );								--| PORTE LE BLOC DE SA SOUS-UNITE, PROPRE LUI
	return;										--| AUSSI AU CORPS (INTERVALLES AUTRES)
      end if;
      REPLACE_NODE( NODE, NODE_HASH );									--| COPIE INSCRITE AVANT LES ATTRIBUTS (CYCLES, REFERENCES AVANT)
      SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
      COMPLETER_SCALAIRE( NODE );
      if  NODE.TY = DN_ATTRIBUTE  then									--| LOT 105 : ATTRIBUT D'UN FIXE ACTUEL
	ATT_WALK.REPLIER_ATTRIBUT( NODE );								--| STATIQUE, PLIE DANS LA COPIE
      end if;
      if  NODE.TY = DN_TYPE_DECL  then									--| LOT 94 : TYPE D IS NEW FORM
	COMPLETER_DERIVE_DE_FORMEL( NODE );
	RACCORDER_TYPE_INCOMPLET( NODE );							--| LRM 3.8.1 (3) : INCOMPLET DE LA SPECIFICATION
      end if;
      return;
    end if;

    if NODE_HASH.PARENT /= null then								--| LOT 77 : GENERIQUE DECLARE DANS UNE INSTANCE : CE QUE
      NODE := TRADUIRE( NODE_HASH.PARENT, NODE );						--| L'INSTANCE ENGLOBANTE A COPIE (SPECIFICATION, CORPS)
      if NODE /= OLD_NODE then
	SEARCH_NODE_HASH( NODE_HASH, NODE );							--| PUIS L'ACTUEL D'UN FORMEL DE LA COPIE DU GENERIQUE
	return;
      end if;
    end if;

    case NODE.TY is

      when  DN_LIST			| DN_BLOCK_MASTER		| CLASS_TYPE_DEF
	| CLASS_SEQUENCES		| CLASS_NAMED_ASSOC		| CLASS_NAMED_REP
	| DN_RECORD_REP		| DN_USE			| CLASS_VARIANT_ELEM
	| DN_ALIGNMENT		| DN_VARIANT_PART		| DN_COMP_LIST
	| DN_INDEX		| CLASS_USED_NAME		| CLASS_NAME_EXP
	| CLASS_EXP_EXP		| CLASS_CONSTRAINT		| CLASS_CHOICE
	| CLASS_HEADER		| CLASS_UNIT_DESC		| CLASS_MEMBERSHIP_OP
	| CLASS_SHORT_CIRCUIT_OP	| CLASS_COMP_REP_ELEM
	=>
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );

      when  DN_TYPE_DECL
	=>
        declare
	SOURCE_NAME	: TREE		:= D( AS_SOURCE_NAME, NODE );
	DERIVED_ID_LIST	: SEQ_TYPE;
	DERIVED_ID	: TREE;
        begin
	REPLACE_SOURCE_NAME	    ( SOURCE_NAME, NODE_HASH, H, NODE );
	GEN_PREDEFINED_OPERATORS( D( SM_TYPE_SPEC, SOURCE_NAME ), H );

	if D( AS_TYPE_DEF, NODE ).TY = DN_DERIVED_DEF then
	  DERIVED_ID_LIST := LIST( D( AS_TYPE_DEF, NODE ) );
	  while not IS_EMPTY( DERIVED_ID_LIST ) loop
	    POP( DERIVED_ID_LIST, DERIVED_ID );
	    REPLACE_SOURCE_NAME( DERIVED_ID, NODE_HASH, H );
	  end loop;
	end if;
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
	COMPLETER_DERIVE_DE_FORMEL( NODE );							--| LOT 94
        end;

      when  DN_SUBTYPE_DECL
	=>
        declare
	SOURCE_NAME	: TREE	:= D( AS_SOURCE_NAME, NODE );
        begin
	REPLACE_SOURCE_NAME( SOURCE_NAME, NODE_HASH, H );
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
        end;

      when CLASS_UNIT_DECL	| DN_TASK_DECL	| CLASS_SIMPLE_RENAME_DECL
	=>
        declare
	SOURCE_NAME	: TREE	:= D( AS_SOURCE_NAME, NODE );
        begin
	REPLACE_SOURCE_NAME( SOURCE_NAME, NODE_HASH, H, NODE );
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
        end;

      when CLASS_OBJECT_DECL
	=>
        declare
	SOURCE_NAME_S	: TREE		:= D( AS_SOURCE_NAME_S, NODE );
	SOURCE_NAME_LIST	: SEQ_TYPE	:= LIST( SOURCE_NAME_S );
	SOURCE_NAME	: TREE;
	TYPE_DEF_KIND	: NODE_NAME	:= D( AS_TYPE_DEF, NODE ).TY;
        begin

	while not IS_EMPTY( SOURCE_NAME_LIST ) loop
	  POP( SOURCE_NAME_LIST, SOURCE_NAME );

	  REPLACE_SOURCE_NAME( SOURCE_NAME, NODE_HASH, H, NODE );
	  if TYPE_DEF_KIND = DN_CONSTRAINED_ARRAY_DEF then
	    GEN_PREDEFINED_OPERATORS( D( SM_OBJ_TYPE, SOURCE_NAME ), H );
	  end if;
	end loop;

	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
        end;

      when CLASS_USED_OBJECT =>
        declare
	OLD_DEFN : constant TREE := D( SM_DEFN, NODE );
	DEFN     : TREE	     := OLD_DEFN;
	EXP_TYPE : TREE	     := D( SM_EXP_TYPE, NODE );
        begin
	SUBSTITUTE( DEFN, NODE_HASH, H );
	if DEFN /= OLD_DEFN then
	  SUBSTITUTE( EXP_TYPE, NODE_HASH, H );
	  NODE := COPY_NODE( NODE );
	  D( SM_DEFN, NODE, DEFN );
	  D( SM_EXP_TYPE, NODE, EXP_TYPE );
	end if;
        end;

      when  CLASS_DSCRMT_PARAM_DECL	| DN_NUMBER_DECL		| DN_EXCEPTION_DECL
	| DN_DEFERRED_CONSTANT_DECL
	=>
        declare
	SOURCE_NAME_S	: TREE		:= D( AS_SOURCE_NAME_S, NODE );
	SOURCE_NAME_LIST	: SEQ_TYPE	:= LIST( SOURCE_NAME_S );
	SOURCE_NAME	: TREE;
        begin

	while not IS_EMPTY( SOURCE_NAME_LIST ) loop
	  POP( SOURCE_NAME_LIST, SOURCE_NAME );
	  REPLACE_SOURCE_NAME( SOURCE_NAME, NODE_HASH, H, NODE );
	end loop;

	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
        end;

      when DN_PRAGMA =>
        declare
	USED_NAME_ID	: TREE	:= D( AS_USED_NAME_ID, NODE );
        begin
	USED_NAME_ID := COPY_NODE( USED_NAME_ID );
	if D( SM_DEFN, USED_NAME_ID ) /= TREE_VOID then
	  SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
	end if;
        end;

      when CLASS_NON_TASK =>
        if D( SM_BASE_TYPE, NODE ) /= NODE then
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
	if NODE /= OLD_NODE then
	  COMPLETER_SCALAIRE( NODE );								--| LOT 67 : SOUS-TYPE D'UN FORMEL
	end if;
        end if;

      when  DN_ROOT			| CLASS_BOOLEAN		| DN_NIL
	| DN_SOURCELINE		| DN_ERROR		| DN_HASH
	| DN_VOID			| DN_SUBPROGRAM_BODY	| DN_PACKAGE_BODY
	| DN_TASK_BODY		| DN_SUBUNIT		| CLASS_STM_ELEM
	| CLASS_TEST_CLAUSE_ELEM	| CLASS_ITERATION		| CLASS_ALTERNATIVE_ELEM
	| CLASS_CONTEXT_ELEM	| DN_COMPILATION		| DN_COMPILATION_UNIT
	| DN_UNIVERSAL_INTEGER	| DN_UNIVERSAL_FIXED	| DN_UNIVERSAL_REAL
	| DN_USER_ROOT		| DN_TRANS_WITH .. DN_NULLARY_CALL
	=>
	if DI( XD_ERR_COUNT, TREE_ROOT ) > 0 then						--| LOT 95 : PROGRAMME DEJA EN ERREUR
	  return;									--| (INSTANCIATION CIRCULAIRE, bc3009a) : PAS DE COPIE
	end if;
	PUT_LINE( "GEN_SUBS.SUBSTITUTE : NOEUD INVALIDE EN COPIE GENERIQUE " & NODE_NAME'IMAGE( NODE.TY ) );
	raise PROGRAM_ERROR;

      when  DN_TXTREP		| DN_NUM_VAL		| DN_SYMBOL_REP
	| CLASS_DEF_NAME		| DN_NULL_COMP_DECL		| DN_TASK_SPEC
	| CLASS_PRIVATE_SPEC	| DN_INCOMPLETE		| DN_REAL_VAL
	=>
	null;

      when DN_VIRGIN
	=>
	PUT_LINE ("GEN_SUBS.SUBSTITUTE : UN NOEUD NON INITIALISE");
	raise PROGRAM_ERROR;

    end case;

    if NODE /= OLD_NODE then
      INSERT_NODE_HASH( NODE_HASH, NODE, OLD_NODE );
    end if;

  end	SUBSTITUTE;
	--======--



			---------------
	procedure		CONTROLER_COPIE		( COPIE	  :TREE;
						  GENERIC_ID :TREE;
						  SEM_FIN	  :INTEGER;
						  NODE_HASH  :NODE_HASH_TYPE )
  is
--|	MISE AU POINT : AUCUN NOEUD ATTEINT DEPUIS LA COPIE NE DOIT ETRE UN NOEUD PROPRE AU CORPS D'ORIGINE,
--|	NI UNE ENTITE DECLAREE DANS LE GENERIQUE (FORMEL OU SPECIFICATION NON REMPLACE)
    VUS		: NODE_HASH_TYPE;
    NB		: INTEGER	:= 0;
    FUITES	: INTEGER	:= 0;

    procedure PARCOURIR ( T :TREE ) is
      use IDL_TBL;
      X		: TREE	:= T;
    begin
      if (T.PT = HI or T.PT = S) or else (T.PG = 0 or else DABS( 0, T ).NSIZ = 0) or else not COPIABLE( T ) then
        return;
      end if;
      if EST_PROPRE( NODE_HASH, T ) then
        FUITES := FUITES + 1;
        PUT_LINE( "!! COPIE GENERIQUE : NOEUD DU CORPS D'ORIGINE " & NODE_REP( T ) );
        return;
      end if;
      if CLE( T ) <= SEM_FIN then										--| NOEUD EXTERIEUR A LA COPIE
        if T.TY in CLASS_SOURCE_NAME and then D( XD_REGION, T ) = GENERIC_ID then
	FUITES := FUITES + 1;
	PUT_LINE( "!! COPIE GENERIQUE : ENTITE DU GENERIQUE " & NODE_REP( T ) & ' ' & PRINT_NAME( D( LX_SYMREP, T ) ) );
        end if;
        return;
      end if;
      SEARCH_NODE_HASH( VUS, X );
      if X /= T then
        return;
      end if;
      INSERT_NODE_HASH( VUS, TREE_TRUE, T );
      NB := NB + 1;
      for I in 1 .. N_SPEC( T.TY ).NS_SIZE loop
        PARCOURIR( DABS( I, T ) );
      end loop;
    end PARCOURIR;

  begin
    PARCOURIR( COPIE );
    PUT_LINE( "!! COPIE GENERIQUE " & PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) ) & INTEGER'IMAGE( NB ) & " NOEUDS,"
	    & INTEGER'IMAGE( FUITES ) & " FUITES" );

  end	CONTROLER_COPIE;
	---------------



			----------------------
	procedure		FORMELS_TYPES_A_L_ACTUEL	( DECL_S	  :TREE;
						  NODE_HASH :in out NODE_HASH_TYPE )
  is
--|	DANS LE CORPS COPIE, UN TYPE FORMEL DESIGNE LE SOUS-TYPE ACTUEL LUI-MEME (LRM 12.3) : LA TABLE, QUI L'ASSOCIE AU
--|	SOUS-TYPE "SUBTYPE T IS ACTUEL" DE SM_DECL_S (UTILE AU MODELE PARTAGE), RECOIT UNE ENTREE PLUS RECENTE, FORMEL ->
--|	ID DE L'ACTUEL ; LA DECLARATION DU SOUS-TYPE N'A ALORS RIEN A ELABORER
    DECLS		: SEQ_TYPE	:= LIST( DECL_S );
    DECL		: TREE;
    NOUVEAU	: TREE;
    ACTUEL	: TREE;
    MAILLON	: TREE;

    procedure	DISCRIMINANTS_A_L_ACTUEL	( FORMEL, ACTUEL :TREE )
    is
--|	LOT 78 : LES DISCRIMINANTS D'UN TYPE FORMEL PRIVE DESIGNENT CEUX DE L'ACTUEL, PAR POSITION (LRM 12.3.2 ; cc1204a)
      FS	: constant TREE	:= D( SM_TYPE_SPEC, FORMEL );
      AS1	: constant TREE	:= REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, ACTUEL ) );
      LF, LA	: SEQ_TYPE;
      DF, DA	: TREE;
      IF1, IA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if FS.TY not in CLASS_PRIVATE_SPEC
        or else ( AS1.TY /= DN_RECORD and then AS1.TY not in CLASS_PRIVATE_SPEC )
      then
        return;
      end if;
      LF := LIST( D( SM_DISCRIMINANT_S, FS ) );
      LA := LIST( D( SM_DISCRIMINANT_S, AS1 ) );
      while not IS_EMPTY( LF ) and then not IS_EMPTY( LA ) loop
        POP( LF, DF );
        POP( LA, DA );
        IF1 := LIST( D( AS_SOURCE_NAME_S, DF ) );
        IA  := LIST( D( AS_SOURCE_NAME_S, DA ) );
        while not IS_EMPTY( IF1 ) loop
	  POP( IF1, XF );
	  if IS_EMPTY( IA ) then								--| DECLARATION SUIVANTE DE L'ACTUEL
	    exit when IS_EMPTY( LA );
	    POP( LA, DA );
	    IA := LIST( D( AS_SOURCE_NAME_S, DA ) );
	  end if;
	  POP( IA, XA );
	  INSERT_NODE_HASH( NODE_HASH, XA, XF );
        end loop;
      end loop;
    end	DISCRIMINANTS_A_L_ACTUEL;

  begin
    while not IS_EMPTY( DECLS ) loop
      POP( DECLS, DECL );
      if DECL.TY = DN_SUBTYPE_DECL then
        NOUVEAU := D( AS_SOURCE_NAME, DECL );
        ACTUEL  := D( AS_SUBTYPE_INDICATION, DECL );
        while ACTUEL.TY = DN_SELECTED loop
	ACTUEL := D( AS_DESIGNATOR, ACTUEL );
        end loop;
        if ( ACTUEL.TY = DN_USED_NAME_ID or else ACTUEL.TY = DN_USED_OBJECT_ID )
	  and then D( SM_DEFN, ACTUEL ).TY in CLASS_TYPE_NAME					--| LOT 95 : ACTUEL EN ERREUR (bc3001d)
        then
	ACTUEL := D( SM_DEFN, ACTUEL );
	for I in NODE_HASH.A'RANGE loop									--| RETROUVER LE FORMEL : L'ENTREE FORMEL -> NOUVEAU
	  MAILLON := NODE_HASH.A( I );
	  while MAILLON /= TREE_VOID loop
	    if D( XD_SECONDARY, MAILLON ) = NOUVEAU then
	      INSERT_NODE_HASH( NODE_HASH, ACTUEL, D( XD_PRIMARY, MAILLON ) );
	      INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ),					--| LE TYPE DU FORMEL : LE SOUS-TYPE ACTUEL,
			    REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) ) );	--| CONTRAINTES COMPRISES (LRM 12.3.2)
	      if D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ).TY = DN_CONSTRAINED_ARRAY			--| LOT 101 : TABLEAU FORMEL CONTRAINT :
		and then D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) )					--| SON SOUS-TYPE CONTRAINT DESIGNE
		     /= REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) )		--| AUSSI LE SOUS-TYPE ACTUEL (LRM
	      then											--| 12.3.4 ; RETURN A (1), genq)
		INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ), D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) );
	      end if;
	      if D( XD_PRIMARY, MAILLON ).TY = DN_TYPE_ID or else D( XD_PRIMARY, MAILLON ).TY = DN_PRIVATE_TYPE_ID
		or else D( XD_PRIMARY, MAILLON ).TY = DN_L_PRIVATE_TYPE_ID
	      then
		DISCRIMINANTS_A_L_ACTUEL( D( XD_PRIMARY, MAILLON ), ACTUEL );			--| LOT 78
	      end if;
	    end if;
	    MAILLON := D( XD_SHORT, MAILLON );
	  end loop;
	end loop;
        end if;
      end if;
    end loop;

  end	FORMELS_TYPES_A_L_ACTUEL;
	----------------------



			---------------
	function		GENERIQUE_LOCAL		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	UN GENERIQUE DECLARE DANS UN CORPS (SOUS-PROGRAMME, TACHE, BLOC ; AU TRAVERS DE PAQUETAGES) N'EST INSTANCIABLE
--|	QUE DANS LA COMPILATION QUI L'ANALYSE : SES INSTANCES SONT DES COPIES COMPILEES COMME DU CODE ORDINAIRE (MEME
--|	CRITERE QUE EXPANDER.STRUCTURES.EST_GENERIQUE_LOCAL)
    REGION	: TREE	:= D( XD_REGION, GENERIC_ID );
  begin
    while REGION /= TREE_VOID and then REGION /= TREE_NIL loop
      case REGION.TY is
        when DN_PROCEDURE_ID | DN_FUNCTION_ID | DN_OPERATOR_ID | DN_TASK_BODY_ID | DN_BLOCK_LOOP_ID =>
	return TRUE;
        when DN_PACKAGE_ID =>
	REGION := D( XD_REGION, REGION );
        when others =>
	return FALSE;
      end case;
    end loop;
    return FALSE;

  end	GENERIQUE_LOCAL;
	---------------



			-------------------------
	function		GENERIQUE_DE_BIBLIOTHEQUE	( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LOT 68 : UNITE GENERIQUE DE BIBLIOTHEQUE, HORS RUNTIME (SEQUENTIAL_IO, DIRECT_IO, UNCHECKED_*) : SES INSTANCES
--|	SONT DES COPIES, MEME SANS CORPS (PAQUETAGE GENERIQUE QUI N'EN DEMANDE PAS).  LOT 69 : AUSSI UN GENERIQUE
--|	DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE (TEXT_IO.INTEGER_IO), ET SEQUENTIAL_IO, DIRECT_IO ; RESTENT AU
--|	MODELE PARTAGE TEXT_IO.ENUMERATION_IO (CODE MACHINE SUR LE GFP, LOT 70) ET UNCHECKED_*.  MEME CRITERE QUE
--|	EXPANDER.UTILS.EST_GENERIQUE_DE_BIBLIOTHEQUE
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );

    function	EST_STANDARD	( R :TREE ) return BOOLEAN is
    begin
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
      and then  NOM /= "UNCHECKED_CONVERSION"	and then  NOM /= "UNCHECKED_DEALLOCATION";

  end	GENERIQUE_DE_BIBLIOTHEQUE;
	-------------------------



			-------------------------
	procedure		SUIVRE_MODELES_EN_ATTENTE	( NODE_HASH :in out NODE_HASH_TYPE; H :H_TYPE )
  is
--|	LOT 77 : UNE INSTANCIATION MODELE QUI ATTEND ENCORE LE CORPS DE SON GENERIQUE, CONTENUE DANS LE CORPS QU'ON VIENT
--|	DE COPIER, Y A UNE COPIE QUI L'ATTEND AUSSI.  SA TABLE EST CELLE DU MODELE, DONT CHAQUE IMAGE EST REPRISE PAR LA
--|	TABLE DE LA COPIE (L'ACTUEL D'UN FORMEL, LES NOEUDS DE LA SPECIFICATION COPIEE DEVIENNENT LEURS IMAGES DANS LA
--|	COPIE).  LES NOUVELLES ATTENTES S'AJOUTENT A LA LISTE APRES LE PARCOURS EN COURS (VERSER_NOUVELLES)
    COUR		: ACCES_ATTENTE	:= ATTENTES;
    ATT		: ACCES_ATTENTE;

    function	IMAGE	( X :TREE ) return TREE
    is
      Y		: TREE		:= X;
    begin
      SEARCH_NODE_HASH( NODE_HASH, Y );
      if Y = X and then NODE_HASH.PARENT /= null then
	Y := TRADUIRE( NODE_HASH.PARENT, X );
	if Y /= X then
	  SEARCH_NODE_HASH( NODE_HASH, Y );
	end if;
      end if;
      return Y;
    end	IMAGE;

    procedure	REPRENDRE	( MAILLON :TREE )						--| LA PLUS ANCIENNE ENTREE D'ABORD : L'ORDRE
    is											--| DES CHAINES EST GARDE (FORMELS_TYPES_A_L_ACTUEL)
    begin
      if MAILLON /= TREE_VOID then
	REPRENDRE( D( XD_SHORT, MAILLON ) );
	INSERT_NODE_HASH( ATT.NODE_HASH, IMAGE( D( XD_SECONDARY, MAILLON ) ), D( XD_PRIMARY, MAILLON ) );
      end if;
    end	REPRENDRE;

  begin
    while COUR /= null loop
      if EST_PROPRE( NODE_HASH, COUR.UNIT_ID ) and then IMAGE( COUR.UNIT_ID ) /= COUR.UNIT_ID then
	ATT := new ATTENTE;
	ATT.UNIT_ID   := IMAGE( COUR.UNIT_ID );
	ATT.GENERIQUE := IMAGE( COUR.GENERIQUE );
	ATT.H	    := H;
	ATT.NODE_HASH.PARENT := COUR.NODE_HASH.PARENT;
	for I in COUR.NODE_HASH.A'RANGE loop
	  REPRENDRE( COUR.NODE_HASH.A( I ) );
	end loop;
	ATT.SUIVANTE  := NOUVELLES;
	NOUVELLES := ATT;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;

  end	SUIVRE_MODELES_EN_ATTENTE;
	-------------------------



			---------------
	procedure		VERSER_NOUVELLES
  is
    DERNIERE		: ACCES_ATTENTE	:= NOUVELLES;
  begin
    if DERNIERE /= null then
      while DERNIERE.SUIVANTE /= null loop
	DERNIERE := DERNIERE.SUIVANTE;
      end loop;
      DERNIERE.SUIVANTE := ATTENTES;
      ATTENTES  := NOUVELLES;
      NOUVELLES := null;
    end if;

  end	VERSER_NOUVELLES;
	---------------



			-----------
	procedure		FAIRE_COPIE		( UNIT_ID	  :TREE;
						  FICHE	  :ACCES_FICHE;
						  NODE_HASH :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
    CORPS		: TREE	:= D( SM_BODY, FICHE.GENERIQUE );
    CELLULE		: ACCES_HASH;
  begin
    NODE_HASH.COPIE_CORPS := TRUE;										--| LES NOEUDS PROPRES AU CORPS SONT TOUS RECOPIES
    NODE_HASH.AST_DEB	  := FICHE.AST_DEB;
    NODE_HASH.AST_FIN	  := FICHE.AST_FIN;
    NODE_HASH.SEM_DEB	  := FICHE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := FICHE.SEM_FIN;
    NODE_HASH.AUTRES	  := FICHE.AUTRES;
    if D( SM_UNIT_DESC, UNIT_ID ).TY = DN_INSTANTIATION then
      FORMELS_TYPES_A_L_ACTUEL( D( SM_DECL_S, D( SM_UNIT_DESC, UNIT_ID ) ), NODE_HASH );
    end if;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;
    SUIVRE_MODELES_EN_ATTENTE( NODE_HASH, H );							--| LOT 77

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, UNIT_ID ) );						--| QUI PORTE LE NOM DE L'INSTANCE
    CELLULE := new CELLULE_HASH;										--| LOT 77 : SA TABLE, POUR LES
    CELLULE.T := NODE_HASH;										--| GENERIQUES QU'ELLE DECLARE
    INSTANCES := new INSTANCE_COPIEE'( UNIT_ID, CELLULE, INSTANCES );

    if CONTROLE_COPIES then
      CONTROLER_COPIE( CORPS, FICHE.GENERIQUE, FICHE.SEM_FIN, NODE_HASH );
    end if;

  end	FAIRE_COPIE;
	-----------



			-----------------------
	function		DANS_UN_CORPS_GENERIQUE	( NODE :TREE ) return BOOLEAN
  is
--|	UNE INSTANCIATION SITUEE DANS UN CORPS GENERIQUE DEJA ANALYSE N'EST QU'UN MODELE : SES COPIES SONT FAITES AVEC
--|	CE CORPS, ET LA COPIE DIFFEREE DE SON PROPRE CORPS N'APPARTIENDRAIT PAS AU CORPS ENGLOBANT
    FICHE		: ACCES_FICHE	:= FICHES;
    HASH		: NODE_HASH_TYPE;
  begin
    while FICHE /= null loop
      HASH.AST_DEB := FICHE.AST_DEB;
      HASH.AST_FIN := FICHE.AST_FIN;
      HASH.SEM_DEB := FICHE.SEM_DEB;
      HASH.SEM_FIN := FICHE.SEM_FIN;
      HASH.AUTRES  := FICHE.AUTRES;
      if EST_PROPRE( HASH, NODE ) then
        return TRUE;
      end if;
      FICHE := FICHE.SUIVANTE;
    end loop;
    return FALSE;

  end	DANS_UN_CORPS_GENERIQUE;
	-----------------------



			-------------
	procedure		COPIER_MODELE		( ATT :ACCES_ATTENTE; FICHE :ACCES_FICHE )
  is
--|	LOT 77 : UNE INSTANCIATION MODELE (DANS UN CORPS GENERIQUE DEJA ANALYSE) DONT LE GENERIQUE A SON CORPS PLUS LOIN
--|	EST COPIEE QUAND CE CORPS ARRIVE ; LES NOEUDS DE LA COPIE SONT DECLARES PROPRES AUX CORPS GENERIQUES QUI CONTIENNENT
--|	L'INSTANCIATION : LEURS COPIES EMPORTENT CELLE DE L'INSTANCE, COMME SI LE CORPS AVAIT PRECEDE (cc1305b)
    DEB		: constant INTEGER	:= MARQUE_ALLOCATION;
    AUTRE		: ACCES_FICHE	:= FICHES;
    HASH		: NODE_HASH_TYPE;
  begin
    FAIRE_COPIE( ATT.UNIT_ID, FICHE, ATT.NODE_HASH, ATT.H );
    while AUTRE /= null loop
      if AUTRE /= FICHE then
	HASH.AST_DEB := AUTRE.AST_DEB;
	HASH.AST_FIN := AUTRE.AST_FIN;
	HASH.SEM_DEB := AUTRE.SEM_DEB;
	HASH.SEM_FIN := AUTRE.SEM_FIN;
	HASH.AUTRES  := AUTRE.AUTRES;
	if EST_PROPRE( HASH, ATT.UNIT_ID ) then
	  AUTRE.AUTRES := new INTERVALLE'( DEB, MARQUE_ALLOCATION - 1, TRUE, AUTRE.AUTRES );
	end if;
      end if;
      AUTRE := AUTRE.SUIVANTE;
    end loop;

  end	COPIER_MODELE;
	-------------



			------------------
	function		SOUCHES_MANQUANTES	( CORPS :TREE ) return BOOLEAN
  is
--|	LOT 78 : LE CORPS GENERIQUE (OU UNE SOUS-UNITE GREFFEE) A-T-IL UNE SOUCHE DONT LA SOUS-UNITE N'EST PAS ENCORE
--|	CONNUE ?  LES SOUCHES NE SONT QUE DANS LA PARTIE DECLARATIVE EXTERNE ; CELLES D'UN GENERIQUE ONT LEUR FICHE
    BLOC		: TREE;
    RESTE		: SEQ_TYPE;
    ITEM		: TREE;
  begin
    if CORPS.TY /= DN_SUBPROGRAM_BODY and then CORPS.TY /= DN_PACKAGE_BODY then
      return FALSE;
    end if;
    BLOC := D( AS_BODY, CORPS );
    if BLOC.TY /= DN_BLOCK_BODY then
      return FALSE;
    end if;
    RESTE := LIST( D( AS_ITEM_S, BLOC ) );
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, ITEM );
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY )
	and then D( AS_BODY, ITEM ).TY = DN_STUB
	and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY /= DN_GENERIC_ID
      then
	if GREFFON( ITEM ) = TREE_VOID or else SOUCHES_MANQUANTES( GREFFON( ITEM ) ) then
	  return TRUE;
	end if;
      end if;
    end loop;
    return FALSE;

  end	SOUCHES_MANQUANTES;
	------------------



			------------------
	procedure		AJOUTER_AUX_FICHES	( PREMIER :TREE; DEB, FIN :INTEGER; SEM :BOOLEAN; TROUVE :out BOOLEAN )
  is
--|	LOT 78 : LES NOEUDS DEB .. FIN (D'UNE SOUS-UNITE) SONT PROPRES AUX CORPS DES GENERIQUES QUI ENGLOBENT LA
--|	DECLARATION PREMIER (REGIONS DE PROCHE EN PROCHE).  TROUVE : AU MOINS UNE FICHE
    R		: TREE		:= D( XD_REGION, PREMIER );
    G		: TREE;
    F		: ACCES_FICHE;
  begin
    TROUVE := FALSE;
    while R /= TREE_VOID and then R.TY in CLASS_DEF_NAME loop
      G := R;
      if ( G.TY = DN_PROCEDURE_ID or else G.TY = DN_FUNCTION_ID or else G.TY = DN_PACKAGE_ID )
	and then D( SM_FIRST, G ).TY = DN_GENERIC_ID
      then
	G := D( SM_FIRST, G );
      end if;
      if G.TY = DN_GENERIC_ID then
	F := FICHES;
	while F /= null loop
	  if F.GENERIQUE = G then
	    F.AUTRES := new INTERVALLE'( DEB, FIN, SEM, F.AUTRES );
	    TROUVE := TRUE;
	  end if;
	  F := F.SUIVANTE;
	end loop;
      end if;
      R := D( XD_REGION, R );
    end loop;

  end	AJOUTER_AUX_FICHES;
	------------------



	procedure		TRAITER_ATTENTES	( FICHE :ACCES_FICHE );						--| LOT 78



			--==================--
	function		CHARGEE_POUR_COPIE	( UNITE :TREE ) return BOOLEAN
  is
--|	LOT 78 : SOUS-UNITE CHARGEE PAR LIB_PHASE (CHARGER_SOUS_UNITES) SEULEMENT POUR ETRE COPIEE OU GREFFEE : NI
--|	VISIBILITE NI DEFS A LUI FAIRE (FIX_WITH_CLAUSES, CANCEL_TRANS_WITHS)
    RESTE		: SEQ_TYPE	:= CORPS_GENERIQUES_CHARGES;
    U		: TREE;
  begin
    if D( AS_ALL_DECL, UNITE ).TY /= DN_SUBUNIT then
      return FALSE;
    end if;
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, U );
      if U = UNITE then
	return TRUE;
      end if;
    end loop;
    return FALSE;

  end	CHARGEE_POUR_COPIE;
	--==================--

			--=================--
	procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER )
  is
    FICHE		: ACCES_FICHE	:= new FICHE_CORPS;
  begin
    FICHE.GENERIQUE := GENERIC_ID;
    FICHE.AST_DEB   := CLE( D( AS_SOURCE_NAME, CORPS ) );							--| PREMIER NOEUD SYNTAXIQUE DU CORPS
    FICHE.AST_FIN   := CLE( CORPS );									--| DERNIER : LE CORPS LUI-MEME
    FICHE.SEM_DEB   := SEM_DEB;
    FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
    FICHE.SUIVANTE  := FICHES;
    FICHES := FICHE;
    if not SOUCHES_MANQUANTES( CORPS ) then								--| LOT 78 : SOUS-UNITES A VENIR : ATTENDRE
      TRAITER_ATTENTES( FICHE );
    end if;

  end	NOTER_CORPS_GENERIQUE;
	--=================--



			----------------
	procedure		TRAITER_ATTENTES	( FICHE :ACCES_FICHE )
  is
--|	INSTANCIATIONS QUI ATTENDAIENT LE CORPS DE FICHE.GENERIQUE (LOT 78 : TIRE DE NOTER_CORPS_GENERIQUE, AUSSI APPELE
--|	QUAND LA DERNIERE SOUS-UNITE DU CORPS ARRIVE)
    GENERIC_ID	: constant TREE	:= FICHE.GENERIQUE;
    PREC		: ACCES_ATTENTE	:= null;
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
    while COUR /= null loop											--| INSTANCIATIONS QUI ATTENDAIENT CE CORPS
      if COUR.GENERIQUE = GENERIC_ID then
        if not DANS_UN_CORPS_GENERIQUE( COUR.UNIT_ID ) then
	FAIRE_COPIE( COUR.UNIT_ID, FICHE, COUR.NODE_HASH, COUR.H );
        else
	COPIER_MODELE( COUR, FICHE );								--| LOT 77
        end if;
        if PREC = null then
	ATTENTES := COUR.SUIVANTE;
        else
	PREC.SUIVANTE := COUR.SUIVANTE;
        end if;
      else
        PREC := COUR;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;
    VERSER_NOUVELLES;										--| LOT 77

  end	TRAITER_ATTENTES;
	----------------



			--================--
	procedure		NOTER_SOUS_UNITE	( CORPS :TREE; SEM_DEB :INTEGER )
  is
--|	LOT 78 : SOUS-UNITE (CORPS PROPRE) COMPILEE APRES LE CORPS GENERIQUE QUI EN PORTE LA SOUCHE, DANS LA MEME
--|	COMPILATION : SES NOEUDS (SYNTAXIQUES, PUIS SEMANTIQUES) DEVIENNENT PROPRES AUX CORPS GENERIQUES ENGLOBANTS, ET
--|	ELLE EST GREFFEE A LA PLACE DE SA SOUCHE DANS LEURS COPIES.  LES INSTANCIATIONS QUI ATTENDAIENT UN CORPS DEVENU
--|	COMPLET SONT COPIEES (ca3011a)
    PREMIER		: constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) );
    TROUVE		: BOOLEAN;
    F		: ACCES_FICHE;
  begin
    if PREMIER.TY = DN_GENERIC_ID then								--| LOT 77 : CORPS DU GENERIQUE LUI-MEME
      return;
    end if;
    AJOUTER_AUX_FICHES( PREMIER, CLE( D( AS_SOURCE_NAME, CORPS ) ), CLE( CORPS ), FALSE, TROUVE );
    if TROUVE then
      AJOUTER_AUX_FICHES( PREMIER, SEM_DEB, MARQUE_ALLOCATION - 1, TRUE, TROUVE );
      GREFFES := new GREFFE'( PREMIER, CORPS, GREFFES );
      F := FICHES;
      while F /= null loop
	if not SOUCHES_MANQUANTES( D( SM_BODY, F.GENERIQUE ) ) then
	  TRAITER_ATTENTES( F );
	end if;
	F := F.SUIVANTE;
      end loop;
    end if;

  end	NOTER_SOUS_UNITE;
	--================--



			--======================--
	procedure		NOTER_SOUCHE_GENERIQUE	( GENERIC_ID :TREE )
  is
  begin
    SOUCHES := new SOUCHE_GENERIQUE'( GENERIC_ID, SOUCHES );						--| LOT 78

  end	NOTER_SOUCHE_GENERIQUE;
	--======================--



			-----------
	function		CORPS_CONNU		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LE CORPS DU GENERIQUE EST DEJA ANALYSE DANS CETTE COMPILATION, OU CHARGE DE SON .BDY (LOT 68) : L'INSTANCE
--|	EN SERA UNE COPIE, DES LA SPECIFICATION (FORMELS_TYPES_A_L_ACTUEL)
    FICHE		: ACCES_FICHE	:= FICHES;
  begin
    while FICHE /= null loop
      if FICHE.GENERIQUE = GENERIC_ID then
        return TRUE;
      end if;
      FICHE := FICHE.SUIVANTE;
    end loop;
    return FALSE;

  end	CORPS_CONNU;
	-----------



			-------------------------
	procedure		REMETTRE_A_ZERO_LE_CODAGE	( UNITE :TREE; CLE_DEB, CLE_FIN :INTEGER )
  is
--|	LES NOEUDS D'UN .BDY PORTENT LES ATTRIBUTS QUE L'EXPANSEUR LEUR A DONNES EN COMPILANT LE CORPS PARTAGE (DEJA
--|	COMPILE, ETIQUETTE, NIVEAU, MARQUES DE CD_ALIGNMENT).  LES COPIES DOIVENT PARTIR DE L'ETAT LAISSE PAR LE
--|	FRONTAL, COMME CELLES D'UN CORPS ANALYSE DANS LA COMPILATION : ON LE REND AUX NOEUDS DU CORPS CHARGE (CLES
--|	CLE_DEB .. CLE_FIN), QUE RIEN D'AUTRE NE LIT DANS CETTE COMPILATION (L'ANCETRE D'UNE SOUS-UNITE N'EST PAS
--|	DANS LA LISTE, LIB_PHASE).  LOT 69 : SEULEMENT LE SOUS-ARBRE DU CORPS D'UN GENERIQUE DECLARE DANS UN
--|	PAQUETAGE : LE RESTE DU CORPS DU PAQUETAGE (SOUS-PROGRAMMES APPELES PAR LA COPIE) GARDE SES ETIQUETTES.
--|	CD_IMPL_SIZE ET CD_IMPL_SMALL, CALCULES PAR LE FRONTAL, SONT GARDES
    use IDL_TBL;
    PNTR		: TREE	:= UNITE;
    WORD_ZERO	: TREE;
  begin
    for I in 1 .. DI( XD_NBR_PAGES, UNITE ) loop
      PNTR.LN := LINE_IDX'FIRST;
      loop
        WORD_ZERO := DABS( 0, PNTR );
        exit when WORD_ZERO = TREE_VIRGIN;									--| FIN DE LA PARTIE REMPLIE DE LA PAGE
        PNTR.TY := WORD_ZERO.NOTY;
        if PNTR.TY /= DN_TXTREP and then PNTR.TY /= DN_NUM_VAL
	and then CLE( PNTR ) >= CLE_DEB and then CLE( PNTR ) <= CLE_FIN
        then
	for K in 1 .. N_SPEC( PNTR.TY ).NS_SIZE loop
	  if DABS( K, PNTR ).PT = HI then
	    case A_SPEC( N_SPEC( PNTR.TY ).NS_FIRST_A + INTEGER( K ) - 1 ).ATTR is
	    when CD_COMPILED =>
	      DB( CD_COMPILED, PNTR, FALSE );
	    when CD_LEVEL =>
	      DI( CD_LEVEL, PNTR, 0 );
	    when CD_LABEL =>
	      DI( CD_LABEL, PNTR, 0 );
	    when CD_ALIGNMENT =>
	      DI( CD_ALIGNMENT, PNTR, -1 );
	    when others =>
	      null;
	    end case;
	  end if;
	end loop;
        end if;
        exit when PNTR.LN >= LINE_IDX'LAST - WORD_ZERO.NSIZ;
        PNTR.LN := PNTR.LN + WORD_ZERO.NSIZ + 1;
      end loop;
      PNTR.PG := PNTR.PG + 1;
    end loop;

  end	REMETTRE_A_ZERO_LE_CODAGE;
	-------------------------



			-----------------
	function		FIN_DU_SOUS_ARBRE		( UNITE, CORPS :TREE ) return INTEGER
  is
--|	LOT 69 : CORPS D'UN GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, DANS LE .BDY DU PAQUETAGE.  WRITE_LIB
--|	ECRIT L'UNITE PAR RECOPIE EN PROFONDEUR, CHAQUE NOEUD ALLOUE A SA PREMIERE VISITE, AVANT SES FILS : LES NOEUDS
--|	VISITES POUR LA PREMIERE FOIS SOUS LE CORPS FORMENT L'INTERVALLE DE CLES CLE( CORPS ) .. FIN.  CE QUE LE CORPS
--|	DESIGNE ET QUI LUI EST EXTERIEUR (DECLARATIONS DU PAQUETAGE QUI LE PRECEDENT) A ETE VISITE AVANT LUI, DONC A
--|	UNE CLE INFERIEURE ; CE QUI LE SUIT N'EST PAS ATTEINT DEPUIS LUI.  ON RETROUVE FIN EN PARCOURANT DEPUIS LE
--|	CORPS LES NOEUDS DES PAGES DE L'UNITE DE CLE AU MOINS CLE( CORPS )
    PREMIERE	:constant INTEGER	:= INTEGER( UNITE.PG );
    NB_PAGES	:constant INTEGER	:= DI( XD_NBR_PAGES, UNITE );
    DEB		:constant INTEGER	:= CLE( CORPS );
    type VUS_TYPE	is array( 0 .. NB_PAGES * 129 - 1 ) of BOOLEAN;
    VUS		: VUS_TYPE;
    FIN		: INTEGER	:= DEB;

    procedure	PARCOURIR	( T :TREE )
    is
      K		: INTEGER;
      W		: TREE;
    begin
      if T.PT = S or else T.PT = HI or else T.PG = 0 then						--| POSITION SOURCE, VALEUR, NIL
        return;
      end if;
      if INTEGER( T.PG ) < PREMIERE or else INTEGER( T.PG ) >= PREMIERE + NB_PAGES then			--| HORS DE L'UNITE
        return;
      end if;
      K := CLE( T );
      if K < DEB or else VUS( K - PREMIERE * 129 ) then							--| VISITE AVANT LE CORPS, OU DEJA VU
        return;
      end if;
      VUS( K - PREMIERE * 129 ) := TRUE;
      if K > FIN then
        FIN := K;
      end if;
      if T.TY = DN_TXTREP or else T.TY = DN_NUM_VAL then
        return;
      end if;
      W := DABS( 0, T );
      for I in 1 .. W.NSIZ loop
        PARCOURIR( DABS( I, T ) );
      end loop;
    end	PARCOURIR;

  begin
    for I in VUS'RANGE loop
      VUS( I ) := FALSE;
    end loop;
    PARCOURIR( CORPS );
    return FIN;

  end	FIN_DU_SOUS_ARBRE;
	-----------------



			-------------
	procedure		NOTER_UN_CORPS		( UNITE, CORPS :TREE; CLE_DEB, CLE_FIN :INTEGER )
  is
--|	SM_BODY DU GENERIQUE ET FICHE DE PROPRIETE D'UN CORPS CHARGE : LES NOEUDS DE CLES CLE_DEB .. CLE_FIN, SANS
--|	INTERVALLE SEMANTIQUE
    GENERIQUE	:constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) );
    FICHE		: ACCES_FICHE;
  begin
    if GENERIQUE.TY = DN_GENERIC_ID and then not CORPS_CONNU( GENERIQUE )
      and then GENERIQUE_DE_BIBLIOTHEQUE( GENERIQUE )							--| PAS TEXT_IO.ENUMERATION_IO (MODELE PARTAGE)
    then
      REMETTRE_A_ZERO_LE_CODAGE( UNITE, CLE_DEB, CLE_FIN );
      D( SM_BODY, GENERIQUE, CORPS );
      FICHE := new FICHE_CORPS;
      FICHE.GENERIQUE := GENERIQUE;
      FICHE.AST_DEB   := CLE_DEB;
      FICHE.AST_FIN   := CLE_FIN;
      FICHE.SEM_DEB   := MARQUE_ALLOCATION;								--| INTERVALLE SEMANTIQUE VIDE ; LE CONTROLE DES
      FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;							--| COPIES TIENT POUR EXTERIEUR CE QUI PRECEDE
      FICHE.SUIVANTE  := FICHES;
      FICHES := FICHE;
    end if;

  end	NOTER_UN_CORPS;
	-------------



			------------------------
	procedure		NOTER_GENERIQUES_INTERNES	( UNITE, CORPS :TREE; REMISE :BOOLEAN := FALSE )
  is
--|	GENERIQUES DECLARES DANS UN GENERIQUE DE BIBLIOTHEQUE (ITERATE D'UN COMPOSANT), DONT LE CORPS EST DANS LE CORPS
--|	CHARGE.  UNE INSTANCE DU GENERIQUE ENGLOBANT RECOPIE LE GENERIQUE INTERNE ; POUR INSTANCIER CETTE COPIE,
--|	CHERCHER_FICHE REMONTE A L'ORIGINAL (LOT 77), QUI DOIT DONC AVOIR SA FICHE, COMME DANS UNE COMPILATION UNIQUE :
--|	SM_BODY, ET L'INTERVALLE DE SON SOUS-ARBRE (FIN_DU_SOUS_ARBRE, LOT 69).  ON DESCEND DANS LES CORPS DE PAQUETAGES,
--|	GENERIQUES OU NON ; UN GENERIQUE DECLARE DANS UN SOUS-PROGRAMME N'EST INSTANCIABLE QUE LA (GENERIQUE_LOCAL)
    ITEMS		: SEQ_TYPE;
    ITEM		: TREE;
    GENERIQUE	: TREE;
    FICHE		: ACCES_FICHE;
  begin
    if CORPS.TY /= DN_PACKAGE_BODY or else D( AS_BODY, CORPS ).TY /= DN_BLOCK_BODY then
      return;
    end if;
    ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
    while not IS_EMPTY( ITEMS ) loop
      POP( ITEMS, ITEM );
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	and then D( AS_BODY, ITEM ).TY /= DN_STUB
      then
	GENERIQUE := D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) );
	if GENERIQUE.TY = DN_GENERIC_ID and then not CORPS_CONNU( GENERIQUE ) then
	  D( SM_BODY, GENERIQUE, ITEM );
	  FICHE := new FICHE_CORPS;
	  FICHE.GENERIQUE := GENERIQUE;
	  FICHE.AST_DEB   := CLE( ITEM );
	  FICHE.AST_FIN   := FIN_DU_SOUS_ARBRE( UNITE, ITEM );
	  FICHE.SEM_DEB   := MARQUE_ALLOCATION;
	  FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
	  FICHE.SUIVANTE  := FICHES;
	  FICHES := FICHE;
	  if REMISE then									--| LOT S1 : LE SEUL SOUS-ARBRE DU CORPS GENERIQUE ;
	    REMETTRE_A_ZERO_LE_CODAGE( UNITE, FICHE.AST_DEB, FICHE.AST_FIN );			--| LE RESTE DU CORPS DE L'INSTANCE GARDE SON CODAGE
	  end if;
	end if;
	NOTER_GENERIQUES_INTERNES( UNITE, ITEM, REMISE );
      end if;
    end loop;

  end	NOTER_GENERIQUES_INTERNES;
	------------------------



			--=================--
	procedure		NOTER_INSTANCES_LUES	( COMPLTN_UNIT :TREE )
  is
--|	LOT S1 : INSTANCES DECLAREES DANS LES SPECIFICATIONS LUES EN BIBLIOTHEQUE (FERMETURE DES WITH DE COMPLTN_UNIT).
--|	WRITE_LIB A ECRIT AVEC LA SPECIFICATION LE CORPS D'INSTANCE (XD_BODY) DE CELLES QUI EN ONT L'USAGE
--|	(INSTANCE_MODELE).  LES GENERIQUES DONT LE CORPS EST DANS CE CORPS D'INSTANCE RECOIVENT LEUR FICHE, COMME CEUX D'UN
--|	CORPS GENERIQUE CHARGE (NOTER_GENERIQUES_INTERNES) : ILS DEVIENNENT INSTANCIABLES DEPUIS CETTE COMPILATION.  UNE
--|	UNITE DE LA COMPILATION EN COURS (XD_NBR_PAGES NUL) N'EST PAS CONCERNEE : SES INSTANCES ONT LEUR TABLE (INSTANCES)
    RESTE		: SEQ_TYPE	:= LIST( COMPLTN_UNIT );
    TW		: TREE;
    UNITE		: TREE;
    DECL		: TREE;

    procedure	PARCOURIR	( DECL :TREE );

    procedure	PARCOURIR_LISTE	( DECL_S :TREE )
    is
      ITEMS		: SEQ_TYPE;
      ITEM		: TREE;
    begin
      if DECL_S.PT /= P or else DECL_S.PG = 0 then
	return;
      end if;
      ITEMS := LIST( DECL_S );
      while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ITEM.TY = DN_PACKAGE_DECL or else ITEM.TY = DN_GENERIC_DECL then
	  PARCOURIR( ITEM );
	end if;
      end loop;
    end	PARCOURIR_LISTE;

    procedure	PARCOURIR	( DECL :TREE )
    is
      NOM		: constant TREE	:= D( AS_SOURCE_NAME, DECL );
      SPEC		: TREE;
      CORPS		: TREE;
    begin
      if DECL.TY = DN_PACKAGE_DECL then
	if NOM.TY /= DN_PACKAGE_ID then
	  return;
	end if;
	CORPS := D( XD_BODY, NOM );
	if D( SM_UNIT_DESC, NOM ).TY = DN_INSTANTIATION and then CORPS.PT = P and then CORPS.TY = DN_PACKAGE_BODY then
	  NOTER_GENERIQUES_INTERNES( UNITE, CORPS, REMISE => TRUE );
	end if;
	SPEC := D( SM_SPEC, NOM );
      else
	SPEC := D( AS_HEADER, DECL );
      end if;
      if SPEC.PT = P and then SPEC.TY = DN_PACKAGE_SPEC then
	PARCOURIR_LISTE( D( AS_DECL_S1, SPEC ) );
	PARCOURIR_LISTE( D( AS_DECL_S2, SPEC ) );
      end if;
    end	PARCOURIR;

  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, TW );
      UNITE := D( TW_COMP_UNIT, TW );
      if UNITE /= COMPLTN_UNIT and then DI( XD_NBR_PAGES, UNITE ) > 0 then
	DECL := D( AS_ALL_DECL, UNITE );
	if DECL.TY = DN_PACKAGE_DECL or else DECL.TY = DN_GENERIC_DECL then
	  UNITES_LUES := APPEND( UNITES_LUES, UNITE );						--| LOT S2
	  PARCOURIR( DECL );
	end if;
      end if;
    end loop;

  end	NOTER_INSTANCES_LUES;
	--=================--



			--===============--
	procedure		NOTER_CORPS_CHARGES
  is
--|	LOT 68 (TEMPS 2) : LES CORPS DES GENERIQUES DE BIBLIOTHEQUE CHARGES PAR LIB_PHASE (IDL.CORPS_GENERIQUES_CHARGES)
--|	SONT COPIES A L'INSTANCIATION COMME CEUX DES GENERIQUES LOCAUX.  L'UNITE .BDY CHARGEE EST UN BLOC DE PAGES
--|	CONTIGUES ; WRITE_LIB Y A RECOPIE LES NOEUDS ATTEINTS DEPUIS LE CORPS ET FABRIQUES PAR SA COMPILATION.  CORPS
--|	D'UNE UNITE GENERIQUE : TOUS SES NOEUDS SONT PROPRES AU CORPS, LA FICHE DESIGNE L'INTERVALLE DES PAGES.
--|	LOT 69 : CORPS D'UN PAQUETAGE DE BIBLIOTHEQUE QUI DECLARE DES GENERIQUES (TEXT_IO) : UNE FICHE PAR CORPS
--|	GENERIQUE DE SA PARTIE DECLARATIVE, SUR L'INTERVALLE DE SON SOUS-ARBRE (FIN_DU_SOUS_ARBRE)
    RESTE		: SEQ_TYPE	:= CORPS_GENERIQUES_CHARGES;
    UNITE		: TREE;
    CORPS		: TREE;
    ITEMS		: SEQ_TYPE;
    ITEM		: TREE;
  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, UNITE );
      CORPS := D( AS_ALL_DECL, UNITE );
      if ( CORPS.TY = DN_SUBPROGRAM_BODY or else CORPS.TY = DN_PACKAGE_BODY )
        and then D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) ).TY = DN_GENERIC_ID
      then
        NOTER_UN_CORPS( UNITE, CORPS, INTEGER( UNITE.PG ) * 129,
		    ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
        NOTER_GENERIQUES_INTERNES( UNITE, CORPS );
      elsif CORPS.TY = DN_SUBUNIT then								--| LOT 77 : SOUS-UNITE CORPS D'UN GENERIQUE
        ITEM := D( AS_SUBUNIT_BODY, CORPS );							--| (IDL-LIB_PHASE.CHARGER_SOUS_UNITES) : TOUTES
        if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )				--| SES PAGES LUI SONT PROPRES
          and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
        then
	  NOTER_UN_CORPS( UNITE, ITEM, INTEGER( UNITE.PG ) * 129,
			  ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
	elsif ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY				--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE,
	  or else ITEM.TY = DN_TASK_BODY								--| TASKING E5 : CORPS DE TACHE COMPRIS
	then
	  declare										--| GREFFEE A LA PLACE DE SA SOUCHE
	    PREMIER	: constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) );
	    DEB	: constant INTEGER	:= INTEGER( UNITE.PG ) * 129;
	    FIN	: constant INTEGER	:= ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1;
	    TROUVE	: BOOLEAN;
	  begin
	    AJOUTER_AUX_FICHES( PREMIER, DEB, FIN, FALSE, TROUVE );
	    if TROUVE then
	      REMETTRE_A_ZERO_LE_CODAGE( UNITE, DEB, FIN );
	      GREFFES := new GREFFE'( PREMIER, ITEM, GREFFES );
	    end if;
	  end;
	end if;
      elsif CORPS.TY = DN_PACKAGE_BODY and then D( AS_BODY, CORPS ).TY = DN_BLOCK_BODY then
        ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
        while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	  and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
	  and then D( AS_BODY, ITEM ).TY /= DN_STUB							--| LOT 77 : LE CORPS EST DANS LE .SUB
	then
	  NOTER_UN_CORPS( UNITE, ITEM, CLE( ITEM ), FIN_DU_SOUS_ARBRE( UNITE, ITEM ) );
	end if;
        end loop;
      end if;
    end loop;

  end	NOTER_CORPS_CHARGES;
	--===============--


			--------------
	procedure		CHERCHER_FICHE		( GENERIC_ID :TREE; FICHE :out ACCES_FICHE; PARENT :out ACCES_HASH )
  is
--|	LOT 77 : FICHE DU CORPS A COPIER POUR INSTANCIER GENERIC_ID.  UN GENERIQUE DECLARE DANS LA SPECIFICATION D'UN
--|	PAQUETAGE GENERIQUE EST RECOPIE AVEC ELLE PAR CHAQUE INSTANCE DU PAQUETAGE, ET SA COPIE N'A PAS DE FICHE.  ON
--|	REMONTE A L'ORIGINAL PAR LA TABLE DE L'INSTANCE (ORIGINAL -> COPIE), DE PROCHE EN PROCHE ; LE CORPS A COPIER EST
--|	CELUI DE L'ORIGINAL, ET LA TABLE DE L'INSTANCE DEVIENT LE PARENT DE CELLE DE LA NOUVELLE (cc3019a, c83051a)
    F		: ACCES_FICHE	:= FICHES;
    INST		: ACCES_INSTANCE	:= INSTANCES;
    TABLE		: ACCES_HASH;								--| PAS DE INST.HASH.A( I ) : X.ACCES.TABLEAU( I )
    MAILLON		: TREE;								--| EST MAL CODE PAR LE T2 DU LOT 76
    P		: ACCES_HASH;
  begin
    FICHE  := null;
    PARENT := null;
    while F /= null loop
      if F.GENERIQUE = GENERIC_ID then
	FICHE := F;
	return;
      end if;
      F := F.SUIVANTE;
    end loop;
    while INST /= null loop
      TABLE := INST.HASH;
      for I in NODE_ARRAY_TYPE'RANGE loop
	MAILLON := TABLE.T.A( I );
	while MAILLON /= TREE_VOID loop
	  if D( XD_SECONDARY, MAILLON ) = GENERIC_ID  and then  D( XD_PRIMARY, MAILLON ).TY = DN_GENERIC_ID  then
	    CHERCHER_FICHE( D( XD_PRIMARY, MAILLON ), F, P );
	    if F /= null then
	      FICHE  := F;
	      PARENT := TABLE;
	    end if;
	    return;
	  end if;
	  MAILLON := D( XD_SHORT, MAILLON );
	end loop;
      end loop;
      INST := INST.SUIVANTE;
    end loop;

  end	CHERCHER_FICHE;
	--------------



			--==================--
	procedure		COPIER_CORPS_GENERIQUE	( UNIT_ID	  :TREE;
						  GENERIC_ID :TREE;
						  NODE_HASH  :in out NODE_HASH_TYPE;
						  H_IN	  :H_TYPE )
  is
    FICHE		: ACCES_FICHE;
    PARENT		: ACCES_HASH;
    ATT		: ACCES_ATTENTE;
  begin
    CHERCHER_FICHE( GENERIC_ID, FICHE, PARENT );							--| LOT 77 : AUSSI LA COPIE D'UN GENERIQUE
    NODE_HASH.PARENT := PARENT;									--| DECLARE DANS UNE INSTANCE

    if FICHE /= null											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
      and then not SOUCHES_MANQUANTES( D( SM_BODY, FICHE.GENERIQUE ) )					--| LOT 78 : ET COMPLET
    then
      FAIRE_COPIE( UNIT_ID, FICHE, NODE_HASH, H_IN );
    else													--| CORPS A VENIR (OU HORS COMPILATION) : ATTENTE
      ATT := new ATTENTE;
      ATT.UNIT_ID   := UNIT_ID;
      ATT.GENERIQUE := GENERIC_ID;
      ATT.NODE_HASH := NODE_HASH;
      ATT.H	    := H_IN;
      ATT.SUIVANTE  := ATTENTES;
      ATTENTES := ATT;
    end if;
    VERSER_NOUVELLES;										--| LOT 77

  end	COPIER_CORPS_GENERIQUE;
	--==================--



			--==================--
	function		INSTANCE_A_RECOPIER	( ANCIEN :TREE; NODE_HASH :NODE_HASH_TYPE ) return BOOLEAN
  is
--|	LOT 90 : INSTANCE DECLAREE DANS LA SPECIFICATION D'UN PAQUETAGE GENERIQUE (cd3014f, cd3015e) : SON CORPS
--|	D'INSTANCE (XD_BODY) N'EST PAS UN NOEUD PROPRE AU CORPS EN COPIE ; LA COPIE DE LA SPECIFICATION LE REFAIT
--|	(RECOPIER_INSTANCE).  CELUI D'UNE INSTANCE DU CORPS GENERIQUE ENGLOBANT EST COPIE AVEC LUI (NOEUDS PROPRES)
    CORPS		: constant TREE	:= D( XD_BODY, ANCIEN );
  begin
    return  ( CORPS.TY = DN_SUBPROGRAM_BODY  or else  CORPS.TY = DN_PACKAGE_BODY )
      and then  not ( NODE_HASH.COPIE_CORPS  and then  EST_PROPRE( NODE_HASH, CORPS ) );

  end	INSTANCE_A_RECOPIER;
	--==================--



			-----------------
	procedure		RECOPIER_CORPS_LU	( ANCIEN, NOUVEAU :TREE;
						  NODE_HASH	  :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
--|	LOT S2 : L'INSTANCE ANCIEN, DECLAREE DANS UNE SPECIFICATION GENERIQUE, VIENT D'UNE UNITE LUE EN BIBLIOTHEQUE : SA
--|	TABLE (INSTANCES) N'EXISTE PLUS, MAIS SON CORPS D'INSTANCE A ETE ECRIT AVEC LA SPECIFICATION (WRITE_LIB,
--|	INSTANCE_MODELE).  CE CORPS EST RECOPIE POUR NOUVEAU PAR LA COPIE EN COURS, COMME UN TEXTE PROPRE : SES NOEUDS (LE
--|	SOUS-ARBRE DU CORPS DANS LES PAGES DE L'UNITE) SONT RECOPIES A NEUF ; LA SPECIFICATION DE L'INSTANCE ET LES FORMELS
--|	DU GENERIQUE ENGLOBANT ONT DEJA LEUR IMAGE DANS LA TABLE.  LA TABLE EST GARDEE POUR NOUVEAU : LES GENERIQUES QUE
--|	L'INSTANCE DECLARE Y TROUVENT LE CHEMIN DE LEUR FICHE (CHERCHER_FICHE, NOTER_INSTANCES_LUES)
    CORPS		: TREE		:= D( XD_BODY, ANCIEN );
    RESTE		: SEQ_TYPE	:= UNITES_LUES;
    UNITE		: TREE		:= TREE_VOID;
    U		: TREE;
    SAUVE		: constant NODE_HASH_TYPE	:= NODE_HASH;
    CELLULE		: ACCES_HASH;
  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, U );
      if INTEGER( CORPS.PG ) >= INTEGER( U.PG ) and then INTEGER( CORPS.PG ) < INTEGER( U.PG ) + DI( XD_NBR_PAGES, U ) then
	UNITE := U;
	exit;
      end if;
    end loop;
    if UNITE = TREE_VOID then
      return;
    end if;
    NODE_HASH.COPIE_CORPS := TRUE;
    NODE_HASH.AST_DEB	  := CLE( CORPS );
    NODE_HASH.AST_FIN	  := FIN_DU_SOUS_ARBRE( UNITE, CORPS );
    NODE_HASH.SEM_DEB	  := MARQUE_ALLOCATION;
    NODE_HASH.SEM_FIN	  := MARQUE_ALLOCATION - 1;
    NODE_HASH.AUTRES	  := null;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := SAUVE.COPIE_CORPS;
    NODE_HASH.AST_DEB	  := SAUVE.AST_DEB;
    NODE_HASH.AST_FIN	  := SAUVE.AST_FIN;
    NODE_HASH.SEM_DEB	  := SAUVE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := SAUVE.SEM_FIN;
    NODE_HASH.AUTRES	  := SAUVE.AUTRES;

    D( XD_BODY, NOUVEAU, CORPS );
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, NOUVEAU ) );
    CELLULE := new CELLULE_HASH;
    CELLULE.T := NODE_HASH;
    INSTANCES := new INSTANCE_COPIEE'( NOUVEAU, CELLULE, INSTANCES );

  end	RECOPIER_CORPS_LU;
	-----------------



			--==================--
	procedure		RECOPIER_INSTANCE	( ANCIEN, NOUVEAU :TREE;
						  NODE_HASH	  :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
--|	LOT 90 : COPIE DU CORPS DE L'INSTANCE NOUVEAU, IMAGE DE L'INSTANCE ANCIEN PAR LA COPIE EN COURS.  SA TABLE EST
--|	CELLE DE L'INSTANCE ANCIEN (INSTANCES), SANS LES NOEUDS PROPRES AU CORPS DU GENERIQUE (ILS SERONT RECOPIES),
--|	CHAQUE IMAGE REPRISE PAR LA TABLE DE LA COPIE EN COURS : L'ACTUEL D'UN FORMEL DEVIENT SA COPIE (P.HUE), LES
--|	NOEUDS DE LA SPECIFICATION D'INSTANCE LEURS COPIES, LE GENERIQUE A POUR IMAGE NOUVEAU
    INST		: ACCES_INSTANCE	:= INSTANCES;
    TABLE		: ACCES_HASH;
    GENERIQUE	: TREE		:= TREE_VOID;
    FICHE		: ACCES_FICHE;
    PARENT		: ACCES_HASH;
    NH		: NODE_HASH_TYPE;
    MAILLON		: TREE;

    function	IMAGE	( X :TREE ) return TREE
    is
      Y		: TREE		:= X;
    begin
      SEARCH_NODE_HASH( NODE_HASH, Y );
      if Y = X and then NODE_HASH.PARENT /= null then
	Y := TRADUIRE( NODE_HASH.PARENT, X );
	if Y /= X then
	  SEARCH_NODE_HASH( NODE_HASH, Y );
	end if;
      end if;
      return Y;
    end	IMAGE;

    procedure	REPRENDRE	( M :TREE )							--| LA PLUS ANCIENNE ENTREE D'ABORD
    is
    begin
      if M /= TREE_VOID then
	REPRENDRE( D( XD_SHORT, M ) );
	if not EST_PROPRE( NH, D( XD_PRIMARY, M ) ) then
	  INSERT_NODE_HASH( NH, IMAGE( D( XD_SECONDARY, M ) ), D( XD_PRIMARY, M ) );
	end if;
      end if;
    end	REPRENDRE;

  begin
    while INST /= null and then INST.UNIT_ID /= ANCIEN loop
      INST := INST.SUIVANTE;
    end loop;
    if INST = null then
      RECOPIER_CORPS_LU( ANCIEN, NOUVEAU, NODE_HASH, H );						--| LOT S2 : INSTANCE LUE EN BIBLIOTHEQUE
      return;
    end if;
    TABLE := INST.HASH;
    for I in NODE_ARRAY_TYPE'RANGE loop
      MAILLON := TABLE.T.A( I );
      while MAILLON /= TREE_VOID loop
	if D( XD_SECONDARY, MAILLON ) = ANCIEN  and then  D( XD_PRIMARY, MAILLON ).TY = DN_GENERIC_ID  then
	  GENERIQUE := D( XD_PRIMARY, MAILLON );
	end if;
	MAILLON := D( XD_SHORT, MAILLON );
      end loop;
    end loop;
    if GENERIQUE = TREE_VOID then
      return;
    end if;
    CHERCHER_FICHE( GENERIQUE, FICHE, PARENT );
    if FICHE = null then
      return;
    end if;
    NH.AST_DEB := FICHE.AST_DEB;
    NH.AST_FIN := FICHE.AST_FIN;
    NH.SEM_DEB := FICHE.SEM_DEB;
    NH.SEM_FIN := FICHE.SEM_FIN;
    NH.AUTRES  := FICHE.AUTRES;
    NH.PARENT  := PARENT;
    for I in NODE_ARRAY_TYPE'RANGE loop
      REPRENDRE( TABLE.T.A( I ) );
    end loop;
    FAIRE_COPIE( NOUVEAU, FICHE, NH, H );

  end	RECOPIER_INSTANCE;
	--==================--



			--------------
	function		EXIGE_UN_CORPS		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LOT 70 : UN SOUS-PROGRAMME GENERIQUE A TOUJOURS UN CORPS ; UN PAQUETAGE GENERIQUE EN DEMANDE UN S'IL DECLARE UN
--|	SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN GENERIQUE, OU UN PAQUETAGE QUI EN DEMANDE UN (LRM 7.1)
    SPEC		: constant TREE	:= D( SM_SPEC, GENERIC_ID );
    SOUCHE		: ACCES_SOUCHE	:= SOUCHES;

  begin
    if SPEC.TY /= DN_PACKAGE_SPEC then
      return TRUE;
    end if;
    while SOUCHE /= null loop									--| LOT 78 : CORPS FACULTATIF MAIS DECLARE
      if SOUCHE.GENERIQUE = GENERIC_ID then							--| (IS SEPARATE) : IL FAUT L'ATTENDRE
	return TRUE;										--| (ca2009c)
      end if;
      SOUCHE := SOUCHE.SUIVANTE;
    end loop;
    return DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, SPEC ) )						--| LOT 111 : LA REGLE EST DANS IDL, PARTAGEE AVEC WRITE_LIB
	   or else DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, SPEC ) );

  end	EXIGE_UN_CORPS;
	--------------



			--==================--
	procedure		SIGNALER_CORPS_ABSENTS
  is
--|	LOT 70 (TEMPS 2C, PLUS DE MODELE PARTAGE) : TOUTE INSTANCE EST UNE COPIE DU CORPS GENERIQUE.  UNE INSTANCIATION
--|	ENCORE EN ATTENTE A LA FIN DE LA COMPILATION N'A PAS DE CORPS A COPIER : CORPS NON ENCORE COMPILE, OU HORS DE
--|	PORTEE DE LA COPIE (GENERIQUE IMBRIQUE DANS UNE INSTANCE, SOUS-UNITE) : REFUS, COMME LE PERMET LE LRM 10.3.
--|	RESTENT HORS DU REFUS : UNE INSTANCIATION MODELE D'UN CORPS GENERIQUE, UNCHECKED_CONVERSION ET
--|	UNCHECKED_DEALLOCATION (INTRINSEQUES DE L'EXPANSEUR), UN PAQUETAGE GENERIQUE QUI N'EXIGE PAS DE CORPS.
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
    while COUR /= null loop
      declare
        NOM	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, COUR.GENERIQUE ) );
      begin
        if not DANS_UN_CORPS_GENERIQUE( COUR.UNIT_ID )
	and then NOM /= "UNCHECKED_CONVERSION" and then NOM /= "UNCHECKED_DEALLOCATION"
	and then EXIGE_UN_CORPS( COUR.GENERIQUE )
        then
	ERROR( D( LX_SRCPOS, COUR.UNIT_ID ), "CORPS DU GENERIQUE " & NOM
					   & " NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)" );
        end if;
      end;
      COUR := COUR.SUIVANTE;
    end loop;
    ATTENTES := null;

  end	SIGNALER_CORPS_ABSENTS;
	--==================--


	--------
end	GEN_SUBS;
	--------
