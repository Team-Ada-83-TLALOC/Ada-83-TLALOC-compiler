------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

--|     Quelques explications sont nécessaires sur cette procédure qui n'est pas très longue mais
--| dont le fonctionnement par changement de signe des références de page dans la version d'origine
--| de Peregrine Systems n'est pas très clair.
--|     Lors de l'analyse syntaxique (PAR_PHASE) des pages virtuelles d'arbre sont allouées pour
--| l'arbre DIANA.
--|     Dans la phase librairie où l'on charge les arbres d'unités "withées", des pages
--| supplémentaires ultérieures sont allouées, pages "withées" qui ne seront pas à sauver lors de
--| l'écriture de l'unité après analyse sémantique.
--|     La phase de vérification sémantique (SEM_PHASE) ajoute derrières les pages "withées" des pages
--| qui devront, elles, être sauvegardées à la phase WRITE_PHASE. Ainsi les pages "withées" coupent en deux
--| la plage des pages à sauvegarder :
--|     Pages AST | Pages withées | Pages SEM
--|     Une translation de recompaction avant sauvegarde est ainsi nécessaire et procède en deux temps :
--|     - On marque d'abord toutes les pages à ne pas toucher dans la compaction (les pages au delà
--|	de la dernière utilisée en SEM_PHASE) et toutes les pages d'unités withées
--|     - On fait une recopie des pages de l'unité à sauvegarder afin de former une seule plage de
--| pages à sauvegarder dans le fichier de compilation de l'unité

------------------------------------------------------------------------------------------------------------------------
--	Vincent MORIN	Universite de Bretagne Occidentale	janvier 2025
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2


with SEQUENTIAL_IO;
separate( IDL )

				---------
procedure				WRITE_LIB
				---------
is

  DONT_MOVE		: array( VPG_IDX ) of BOOLEAN;						--| INDIQUE SI UNE PAGE N EST PAS L OBJET DE DEPLACEMENTS DE TRANSLATION
  PREMIERE_PAGE_UNITE	: VPG_IDX;								--| LOT 68 : PREMIERE PAGE DE LA RECOPIE DE L UNITE EN COURS
  NEW_UNIT_SEQ		: SEQ_TYPE;								--| LA NOUVELLE LISTE D UNITES APRES COMPACTION


				--------------------
  procedure			MARK_DONT_MOVE_PAGES		( COMP_UNIT :TREE )
				--------------------
  is
    TRANS_WITH_SEQ		: SEQ_TYPE	:= LIST( COMP_UNIT);					--| LISTE FERMETURE TRANSITIVE DES WITH
    HIGH_BLOCK		: PAGE_IDX	:= LAST_BLOCK;
  begin
--|
--|		TOUTES LES PAGES JUSQU A HIGH_BLOCK PEUVENT A PRIORI ETRE OBJET DE TRANSLATION DE COMPACTION
--|		LES AUTRES AU DESSUS N ONT PAS A ETRE AFFECTEES
--|
    DONT_MOVE( 1 .. HIGH_BLOCK )	   := (others=>FALSE);
    DONT_MOVE( HIGH_BLOCK + 1 .. MAX_VPG ) := (others=>TRUE);
--|
--|		PARMI LES PAGES SOUS HIGH_BLOCK, LES PAGES WITHEES N ONT PAS A ETRE AFFECTEES PAR DE LA RECOPIE DE COMPACTION
--|
		---------------
		MARK_TRANS_WITH:
    declare
      TRANS_WITH		: TREE;
    begin
      while  not IS_EMPTY( TRANS_WITH_SEQ )  loop								--| POUR TOUTE LA LISTE TRANSITIVE DES UNITES WITHEES
        POP( TRANS_WITH_SEQ, TRANS_WITH );								--| SORTIR UN POINTEUR DE BLOC INFO D UNITE WITHEE (AVEC ENTETE SPECIALE NON HI)
					----------------------------
					MARK_DONT_MOVE_PAGES_WITHEES:
        declare
	WITHED_UNIT	: TREE		:= D( TW_COMP_UNIT, TRANS_WITH );				--| POINTEUR VERS NOEUD UNITE WITHEE
	FIRST_PAGE	: PAGE_IDX	:= WITHED_UNIT.PG;
	NBR_PAGES_WITHED	: PAGE_IDX;--	:= PAGE_IDX( DI( XD_NBR_PAGES, WITHED_UNIT ) );
        begin

	NBR_PAGES_WITHED := PAGE_IDX( DI( XD_NBR_PAGES, WITHED_UNIT ) );

	for  I in FIRST_PAGE .. FIRST_PAGE + NBR_PAGES_WITHED - 1  loop
	  DONT_MOVE( I ) := TRUE;									--| LES PAGES DES UNITES WITHEES SONT DECLAREES HORS TRANSLATION
	end loop;
        end	MARK_DONT_MOVE_PAGES_WITHEES;
		----------------------------
      end loop;

    end	MARK_TRANS_WITH;
	---------------

  end	MARK_DONT_MOVE_PAGES;
	--------------------


				----------
  procedure			WRITE_UNIT		( COMP_UNIT_ARG : TREE)

  is
    package SEQ_IO is new SEQUENTIAL_IO( SECTOR );
    COMP_UNIT		: TREE;
    LIB_FILE		: SEQ_IO.FILE_TYPE;


				--------------------
    function			DECLARE_UN_GENERIQUE	( SPEC : TREE ) return BOOLEAN
				--------------------
    is
--|	LA SPECIFICATION DE PAQUETAGE SPEC DECLARE UN GENERIQUE, DIRECTEMENT OU DANS UN PAQUETAGE QU'ELLE DECLARE
      TROUVE		: BOOLEAN	:= FALSE;

		--------
      procedure	CHERCHER	( DECL_S : TREE;  TROUVE : in out BOOLEAN )
      is		--------
	RESTE		: SEQ_TYPE;
	DECL		: TREE;
      begin
	if  TROUVE  or else  DECL_S.PT /= P  or else  DECL_S.PG = 0  then
	  return;
	end if;
	RESTE := LIST( DECL_S );
	while  not IS_EMPTY( RESTE )  loop
	  POP( RESTE, DECL );
	  if  DECL.TY = DN_GENERIC_DECL  then
	    TROUVE := TRUE;
	    return;
	  elsif  DECL.TY = DN_PACKAGE_DECL  then
	    TROUVE := DECLARE_UN_GENERIQUE( D( SM_SPEC, D( AS_SOURCE_NAME, DECL ) ) );
	    if  TROUVE  then
	      return;
	    end if;
	  end if;
	end loop;

      end	CHERCHER;
	--------

    begin
      if  SPEC.PT /= P  or else  SPEC.PG = 0  or else  SPEC.TY /= DN_PACKAGE_SPEC  then
        return FALSE;
      end if;
      CHERCHER( D( AS_DECL_S1, SPEC ), TROUVE );
      CHERCHER( D( AS_DECL_S2, SPEC ), TROUVE );
      return TROUVE;

    end	DECLARE_UN_GENERIQUE;
	--------------------



				---------------
    function			INSTANCE_MODELE		( T : TREE ) return BOOLEAN
				---------------
    is
--|	INSTANCES DONT LE CORPS D'INSTANCE (XD_BODY, COPIE DU CORPS DU GENERIQUE INSTANCIE) S'ECRIT AVEC L'UNITE QUI LES
--|	DECLARE, POUR ETRE RELU PAR UNE AUTRE COMPILATION :
--|	  - INSTANCE FAITE DANS UN GENERIQUE (SPECIFICATION OU CORPS) : C'EST UN MODELE, RECOPIE AVEC LE GENERIQUE
--|	    ENGLOBANT A CHACUNE DE SES INSTANCIATIONS (LOT A3 ; SPECIFICATION : LOT S1).  ON LA RECONNAIT A SES REGIONS
--|	    ENGLOBANTES : L'UNE EST UN GENERIQUE ;
--|	  - INSTANCE DE PAQUETAGE DECLAREE DANS UNE SPECIFICATION ET DONT LE GENERIQUE DECLARE UN GENERIQUE (LOT S1) :
--|	    LE CORPS DE CE GENERIQUE INTERNE EST DANS LE CORPS DE L'INSTANCE, ET UN CLIENT PEUT L'INSTANCIER
      UNITE		: constant TREE	:= D( AS_ALL_DECL, COMP_UNIT_ARG );
      EN_CORPS		: constant BOOLEAN	:= UNITE.TY = DN_SUBPROGRAM_BODY  or else  UNITE.TY = DN_PACKAGE_BODY
					   or else  UNITE.TY = DN_SUBUNIT;
      REGION		: TREE;
    begin
      if  T.TY not in CLASS_SUBPROG_PACK_NAME  or else  D( SM_UNIT_DESC, T ).TY /= DN_INSTANTIATION  then
        return FALSE;
      end if;
      REGION := D( XD_REGION, T );
      while  REGION.PT = P  and then  REGION.PG /= 0  and then  REGION.TY in CLASS_NON_TASK_NAME  loop
        if  REGION.TY = DN_GENERIC_ID  then
	  return TRUE;
        end if;
        REGION := D( XD_REGION, REGION );
      end loop;
      return  not EN_CORPS  and then  T.TY = DN_PACKAGE_ID  and then  DECLARE_UN_GENERIQUE( D( SM_SPEC, T ) );

    end	INSTANCE_MODELE;
	---------------



				-----------------------
    function			RECOPIE_POUR_COMPACTION	( T : TREE ) return TREE
				-----------------------
    is
    begin
--|
--|		UN SOURCE_POSITION N EST PAS A RECOPIER EN LUI MEME MAIS EXIGE DE RECOPIER LE SOURCE LINE ASSOCIE
--|
      if  T.PT = S  then										--| SOURCE_POSITION
        return MAKE_SOURCE_POSITION(									--| RECONSTRUIRE UNE POSITION SOURCE
		RECOPIE_POUR_COMPACTION( GET_SOURCE_LINE( T ) ), GET_SOURCE_COL( T ) );			--| AVEC UN DN_SOURCELINE TRANSLATE
--|
--|		TOUS LES ELEMENTS TERMINAUX (PAS D ATTRIBUT PAS DE REF DE PAGE) SONT RENDUS TELS QUELS
--|
      elsif  T.PT = HI  or else  T.PG = 0  then								--| NUM_VAL COURTE OU NIL OU NON INITIALISE OU TERMINAL STYLE DN_UNIVERSAL_INTEGER
        return T;											--| JUSTE RETOURNER L ARGUMENT
--|
--|		UN SYMBOL_REP N EST PAS A RECOPIER EN LUI MEME MAIS EXIGE DE RECOPIER LE TXT_REP ASSOCIE
--|
      elsif T.TY = DN_SYMBOL_REP then									--| POINTEUR A DN_SYMBOL_REP
        return RECOPIE_POUR_COMPACTION( D( XD_TEXT , T ) );							--| TRANSLATER LE TEXTE (UN TXTREP REMPLACE UN SYMREP (!!)
--|
--|		UN POINTEUR SUR PAGE A NE PAS TOUCHER EST A RETOURNER TEL QUEL
--|
      elsif  DONT_MOVE( T.PG )  then									--| PAGE A NE PAS TRANSLATER
        return T;											--| NE RIEN FAIRE
--|
--|		UN POINTEUR P/L FAISANT L OBJET DE RECOPIE POUR COMPACTION
--|
      else


        declare
	WORD_ZERO		: TREE	:= DABS( 0, T );							--| ENTETE DU NOEUD POINTE PAR T
        begin
--|
--|		CAS OU L ENTETE DU NOEUD DONNE POUR RECOPIE EST DENATUREE EN POINTEUR L CE QUI INDIQUE UNE RECOPIE DEJA FAITE DE CE NOEUD
--|
	if  WORD_ZERO.PT = L  then									--| ENTETE DE NOEUD DEJA RECOPIE CONTENANT UN POINTEUR L PG|LN AU REMPLACANT
	  if  ( T.TY = DN_TXTREP  or  T.TY = DN_NUM_VAL )  and then  WORD_ZERO.PG < PREMIERE_PAGE_UNITE  then
--|
--|		LOT 68 : TEXTE OU VALEUR RECOPIE PAR UNE UNITE PRECEDENTE DE LA COMPILATION (UN MEME SYMBOLE NOMME DES
--|		ENTITES DE DEUX UNITES, OU DEUX INSTANCES D UN MEME GENERIQUE) : CETTE UNITE N EST PAS DANS LA FERMETURE
--|		DES WITH DE L UNITE EN COURS, LE POINTEUR NE SERAIT PAS TRANSLATE AU CHARGEMENT ; ON EN FAIT UNE COPIE PROPRE
--|
	    declare
	      ANCIENNE	: constant TREE	:= (P, TY=> T.TY, PG=> WORD_ZERO.PG, LN=> WORD_ZERO.LN );
	      LENGTH	: constant ATTR_NBR	:= DABS( 0, ANCIENNE ).NSIZ;
	      COPIE		: constant TREE	:= MAKE( T.TY, LENGTH );
	    begin
	      if  T.TY = DN_NUM_VAL  then
	        DABS( 0, COPIE, DABS( 0, ANCIENNE ) );							--| L ENTETE PORTE LE SIGNE
	      end if;
	      for  I in 1 .. LENGTH  loop
	        DABS( I, COPIE, DABS( I, ANCIENNE ) );
	      end loop;
	      return COPIE;
	    end;
	  end if;
	    return (P, TY=> WORD_ZERO.TY, PG=> WORD_ZERO.PG, LN=> WORD_ZERO.LN );				--| RETOURNER LE POINTEUR P RECONSTITUE AU REMPLAÇANT
--|
--|		CAS OU L ENTETE DU NOEUD POINTE DONNE POUR RECOPIE EST NORMALE (HI VALU NSIZ)
--|
	else											--| CAS NORMAL D'UNE ENTETE DE NOEUD

	  case  T.TY  is										--| QUELQUES AJUSTEMENTS SUIVANT TYPE DE NOEUD
	  when CLASS_NON_TASK_NAME | DN_TASK_SPEC =>
	    D( XD_STUB, T, TREE_VOID );
	    if  not INSTANCE_MODELE( T )  then								--| LE CORPS COPIE DE CERTAINES INSTANCES
	      D( XD_BODY, T, TREE_VOID );								--| S'ECRIT AVEC L'UNITE QUI LES DECLARE
	    end if;
	    if  T.TY = DN_GENERIC_ID  then
	      D( SM_BODY, T, TREE_VOID );								--| CORPS GENERIQUE : LIEN PROPRE A LA COMPILATION
	    end if;
	  when DN_INCOMPLETE =>
	    D( XD_FULL_TYPE_SPEC, T, TREE_VOID );
	  when others =>
	    null;
	  end case;
			-------------------
			RECOPIE_ET_MARQUAGE:
	  declare
	    LENGTH		: ATTR_NBR	:= WORD_ZERO.NSIZ;
	    COPIED_T		: TREE		:= MAKE( T.TY, LENGTH );
	    LPTR_TO_COPIED_T	: TREE		:= (L, TY=> COPIED_T.TY, PG=> COPIED_T.PG, LN=> COPIED_T.LN );
	    INUTILE		: TREE;
	  begin

	    if  T.TY = DN_NUM_VAL  then								--| POUR UNE VALEUR NUMERIQUE
	      DABS( 0, COPIED_T, DABS( 0, T ) );							--| NE PAS OUBLIER L ENTETE QUI CONTIENT LE SIGNE DANS ABSS !!
	    end if;

	    DABS( 0, T, LPTR_TO_COPIED_T );								--| ENSUITE REMPLACE L'ENTETE DU RECOPIE PAR UN POINTEUR L AU TRANSLATE INDIQUE QUE LA TRANSLATION A EU LIEU

	    if  T.TY = DN_TXTREP  or  T.TY = DN_NUM_VAL  then						--| TEXTE OU VALEUR NUMERIQUE
	      for  I in 1 .. LENGTH  loop								--| RECOPIER LE CONTENU
	        DABS( I, COPIED_T, DABS( I, T ) );
	      end loop;
	    else											--| TOUS AUTRES NOEUDS
	      if  T.TY = DN_COMPILATION_UNIT  then							--| POUR UNE UNITE DE COMPILATION
	        INUTILE := RECOPIE_POUR_COMPACTION( D( XD_LIB_NAME, T ) );					--| TRANSLATER LE NOM EN LE CONVERTISSANT EN TXTREP (CONDUIT A DEUX RECOPIES AVEC CI-DESSOUS ! )
	      end if;
				----------------
				PROPAGER_RECOPIE:
	      for I in 1 .. LENGTH loop								--| POUR LES ATTRIBUTS
	        DABS( I, COPIED_T, RECOPIE_POUR_COMPACTION( DABS( I, T ) ) );					--| METTRE LES ATTRIBUTS TRANSLATES
	      end loop	PROPAGER_RECOPIE;
			----------------
	    end if;
	    return COPIED_T;

	  end	RECOPIE_ET_MARQUAGE;
		-------------------
	end if;
        end;
      end if;

    end	RECOPIE_POUR_COMPACTION;
	-----------------------

  begin
    PREMIERE_PAGE_UNITE := LAST_BLOCK + 1;								--| NEW_BLOCK FAIT : LA RECOPIE COMMENCE A LA PAGE SUIVANTE
    COMP_UNIT := RECOPIE_POUR_COMPACTION ( COMP_UNIT_ARG );							--| FAIRE UNE RECOPIE COMPACTEE

CREER_LE_FICHIER_UNITE:
    declare
      SYM		:constant TREE	:= D( XD_LIB_NAME, COMP_UNIT );					--| PRENDRE LE SYMBOLE DU NOM DE L'UNITE DANS LA LIBRAIRIE
      FILE_NAM	:constant STRING	:= IDL.LIB_PATH( 1..LIB_PATH_LENGTH ) & PRINT_NAME( SYM );			--| CHAINE DU NOM PREFIXEE
    begin
      SEQ_IO.CREATE( LIB_FILE, SEQ_IO.OUT_FILE, FILE_NAM );							--| CREER LE FICHIER LIBRAIRIE
    end CREER_LE_FICHIER_UNITE;

			-----------------------------
			PREPARER_ECRITURE_PAGES_UNITE:
    declare
      FIRST_PAGE	: VPG_IDX		:= COMP_UNIT.PG;							--| PREMIÈRE PAGE DE LA RECOPIE COMPACTEE
      NBR_PAGES	: NATURAL		:= NATURAL( LAST_BLOCK - FIRST_PAGE + 1 );				--| NOMBRE DE PAGES DE LA RECOPIE COMPACTEE
      POINTER	: TREE		:= (P, TY=> DN_VOID, PG=> FIRST_PAGE, LN=> 0);				--| FABRIQUER UN POINTEUR NON TYPE POUR TOUCHER LES PAGES
      INUTILE	: TREE;
      PAGE	: A_SECTOR;									--| LOT 110 : EMPREINTE DE L'UNITE, SUR CE QUI EST ECRIT
      type DOUBLET	is array( 1 .. 2 ) of SHORT;
      DEUX	: DOUBLET;
      function TO_DOUBLET	is new UNCHECKED_CONVERSION( TREE, DOUBLET );
    begin
      CATALOGUE.COMMENCER_EMPREINTE;
      DI( XD_NBR_PAGES, COMP_UNIT, NBR_PAGES );								--| PORTER LE NOMBRE DE PAGES DANS LE NOEUD RACINE (DN_COMPILATION_UNIT) DE LA RECOPIE

		------------------------
		ECRIRE_LES_PAGES_D_UNITE:								--| DES OPERATIONS D'ECRITURE A CONFINER DANS LE PAGE_MANAGER
      for  I in 1 .. NBR_PAGES  loop									--| STOCKER LES PAGES
        INUTILE := DABS( 0, POINTER );									--| TOUCHER LA PAGE POUR LA FORCER DANS UNE PAGE PHYSIQUE
        SEQ_IO.WRITE( LIB_FILE, PAG( ASSOC_PAGE( POINTER.PG ) ).DATA.all );					--| ECRIRE LA PAGE
        PAGE := PAG( ASSOC_PAGE( POINTER.PG ) ).DATA;							--| LOT 110 : ET LA HACHER, DEUX MOTS DE 16 BITS PAR TREE
        for  L in LINE_IDX  loop
	  DEUX := TO_DOUBLET( PAGE( L ) );
	  CATALOGUE.HACHER_MOT( ( INTEGER( DEUX( 1 ) ) + 65536 ) mod 65536 );
	  CATALOGUE.HACHER_MOT( ( INTEGER( DEUX( 2 ) ) + 65536 ) mod 65536 );
        end loop;
        POINTER.PG := POINTER.PG + 1;									--| PAGE SUIVANTE
      end loop	ECRIRE_LES_PAGES_D_UNITE;
		------------------------

    end	PREPARER_ECRITURE_PAGES_UNITE;
	-----------------------------

    SEQ_IO.CLOSE( LIB_FILE );
    CATALOGUE.FIXER_EMPREINTE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ), CATALOGUE.EMPREINTE_CALCULEE );		--| LOT 110
    NEW_UNIT_SEQ := APPEND( NEW_UNIT_SEQ, COMP_UNIT );							--| AJOUTER A LA LISTE DES UNITES

  end	WRITE_UNIT;
	----------


				------------------
  procedure			NOTER_AU_CATALOGUE	( COMP_UNIT :TREE )					--| LOT 109 : L'ENTREE D'UNE UNITE A ECRIRE
				------------------
  is
    UNITE			: constant TREE	:= D( AS_ALL_DECL, COMP_UNIT );
    GENRE			: STRING( 1 .. 2 )	:= "??";

			-----------
    function		NOM_COMPLET	( NOM :TREE )		return STRING
    is			-----------
    begin
      if  NOM.TY = DN_SELECTED  then									--| SEPARATE( A.B.C )
        return NOM_COMPLET( D( AS_NAME, NOM ) ) & '.' & NOM_COMPLET( D( AS_DESIGNATOR, NOM ) );
      elsif  A_ATTRIBUT( LX_SYMREP, NOM )  then
        return PRINT_NAME( D( LX_SYMREP, NOM ) );
      end if;
      return "?";

    end	NOM_COMPLET;
	-----------

			-----
    function		SORTE		( DECL :TREE; USUELLE :CHARACTER )	return CHARACTER
    is			-----
    begin
      if  D( AS_UNIT_KIND, DECL ).TY = DN_INSTANTIATION  then
        return 'I';
      end if;
      return USUELLE;

    end	SORTE;
	-----

			-----------------
    procedure		NOTER_LES_SOUCHES	( CORPS :TREE )						--| LOT 110 : LES SOUS-UNITES QUE CE CORPS ATTEND (LRM 10.2)
    is			-----------------
      FICHIER		:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) );
      PREFIXE		:constant STRING	:= FICHIER( FICHIER'FIRST .. FICHIER'LAST - 4 );
      ITEM_SEQ		: SEQ_TYPE;
      ITEM		: TREE;
    begin
      if  CORPS.TY /= DN_SUBPROGRAM_BODY  and then  CORPS.TY /= DN_PACKAGE_BODY  and then  CORPS.TY /= DN_TASK_BODY  then
        return;
      elsif  D( AS_BODY, CORPS ).TY /= DN_BLOCK_BODY  then
        return;
      end if;
      ITEM_SEQ := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
      while  not IS_EMPTY( ITEM_SEQ )  loop
        POP( ITEM_SEQ, ITEM );
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY  or else  ITEM.TY = DN_TASK_BODY )
	  and then  D( AS_BODY, ITEM ).TY = DN_STUB
        then
	  CATALOGUE.NOTER_SOUCHE( FICHIER,
				  NOM_DE_FICHIER( PREFIXE & '-' & PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) ) )
				  & ".SUB" );
        end if;
      end loop;

    end	NOTER_LES_SOUCHES;
	-----------------

  begin
    case UNITE.TY is
      when DN_PACKAGE_DECL		=> GENRE := 'S' & SORTE( UNITE, 'P' );
      when DN_SUBPROG_ENTRY_DECL	=> GENRE := 'S' & SORTE( UNITE, 'R' );
      when DN_GENERIC_DECL		=> GENRE := "SG";
      when DN_PACKAGE_BODY		=> GENRE := "CP";
      when DN_SUBPROGRAM_BODY		=> GENRE := "CR";
      when DN_SUBUNIT		=>
        case D( AS_SUBUNIT_BODY, UNITE ).TY is
	  when DN_PACKAGE_BODY	=> GENRE := "UP";
	  when DN_SUBPROGRAM_BODY	=> GENRE := "UR";
	  when DN_TASK_BODY		=> GENRE := "UT";
	  when others		=> null;
        end case;
      when others			=> null;
    end case;

    if  UNITE.TY = DN_SUBUNIT  then
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_NAME, UNITE ) ) & '.'
					& NOM_COMPLET( D( AS_SOURCE_NAME, D( AS_SUBUNIT_BODY, UNITE ) ) ),
			 GENRE     => GENRE );
      NOTER_LES_SOUCHES( D( AS_SUBUNIT_BODY, UNITE ) );
    else
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ),
			 GENRE     => GENRE );
      NOTER_LES_SOUCHES( UNITE );
      if  GENRE = "SR"										--| LOT 111 : CORPS EXIGE (LRM 7.1)
        or else  ( GENRE = "SP"  and then  D( AS_HEADER, UNITE ).TY = DN_PACKAGE_SPEC
		   and then  ( DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, UNITE ) ) )
			       or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, UNITE ) ) ) ) )
      then
        CATALOGUE.NOTER_CORPS_EXIGE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) );
      end if;
    end if;

  end	NOTER_AU_CATALOGUE;
	------------------

begin
  OPEN_IDL_TREE_FILE( IDL.LIB_PATH( 1.. LIB_PATH_LENGTH ) & "$$$.TMP" );

  if  DI( XD_ERR_COUNT, TREE_ROOT ) /= 0  then
    CLOSE_IDL_TREE_FILE;
    return;
  end if;

  NEW_UNIT_SEQ := (TREE_NIL,TREE_NIL);
  declare
    USER_ROOT		: TREE		:= D( XD_USER_ROOT, TREE_ROOT );				--| RETIRER LA RACINE UTILISATEUR
    COMPILATION		: TREE		:= D( XD_STRUCTURE, USER_ROOT );				--| EN EXTRAIRE LA COMPILATION
    COMP_UNIT_SEQ		: SEQ_TYPE	:= LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ) );			--| PUIS LA LISTE D UNITES DE COMPILATION
    COMP_UNIT		: TREE;
  begin
				---------------------------
				NOTE_LES_UNITES_AU_CATALOGUE:						--| LOT 109 : AVANT TOUTE RECOPIE, QUI MARQUE LES NOEUDS D'ORIGINE
    declare											--| (SYMBOLES PARTAGES ENTRE LES UNITES D'UNE COMPILATION COMPRIS)
      A_NOTER		: SEQ_TYPE	:= COMP_UNIT_SEQ;
    begin
      while  not IS_EMPTY( A_NOTER )  loop
        POP( A_NOTER, COMP_UNIT );
        if  D( AS_ALL_DECL, COMP_UNIT ).TY /= DN_VOID  then
	  NOTER_AU_CATALOGUE( COMP_UNIT );
        end if;
      end loop;
    end	NOTE_LES_UNITES_AU_CATALOGUE;
	---------------------------

				--------------------------------
				TRAITE_LES_UNITES_DE_COMPILATION:

    while  not IS_EMPTY( COMP_UNIT_SEQ )  loop
      POP( COMP_UNIT_SEQ, COMP_UNIT );
      if  D( AS_ALL_DECL, COMP_UNIT ).TY = DN_VOID  then							--| UNITE A PRAGMAS SEULEMENT
        NEW_UNIT_SEQ := APPEND( NEW_UNIT_SEQ, COMP_UNIT );							--| JUSTE LA RECHAINER DANS LA LISTE MISE A JOUR
      else											--| UNITE USUELLE
        MARK_DONT_MOVE_PAGES( COMP_UNIT );
        NEW_BLOCK;											--| FORCE A SE METTRE AU DEBUT D'UN NOUVEAU BLOC POUR ALIGNER LA RECOPIE COMPACTEE
        WRITE_UNIT( COMP_UNIT );									--| COMPACTER ET ECRIRE L UNITE DE COMPILATION
      end if;

    end loop	TRAITE_LES_UNITES_DE_COMPILATION;
		--------------------------------

    LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ), NEW_UNIT_SEQ );						--| REMPLACER LA LISTE DES UNITES PAR CELLE DES COMPACTEES, SERA ECRIT A LA FERMETURE DU FICHIER ARBRE
  end;

  CATALOGUE.ECRIRE;											--| LOT 109 : LES UNITES ECRITES SONT AU CATALOGUE
  DELETE_IDL_TREE_FILE;										--| LE FICHIER $$$.TMP EST ABIME PAR LE PROCESSUS DE MARQUAGE

end	WRITE_LIB;
	---------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
