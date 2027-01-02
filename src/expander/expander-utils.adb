------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( EXPANDER )

					-----
	package body			UTILS
is					-----

  INT_LABEL	: LABEL_TYPE	:= 1;
  NUM_TAILLE	: NATURAL		:= 0;									--| lot Booch A22 : etiquettes __TZn de CONTROLE_TAILLE, hors de INT_LABEL
  NUM_RESERVE	: NATURAL		:= 0;									--| lot 4 : cellules __RESn de CODE_RESERVER, de meme
  FICHIER_MARQUE		: STRING( 1 .. 1024 );								--| lot 7 : derniers reperes emis, cf. MARQUER
  FICHIER_MARQUE_LEN	: NATURAL		:= 0;
  LIGNE_MARQUEE		: INTEGER		:= 0;
  FS		: FILE_TYPE;
  FA		: FILE_TYPE;										--| lot 73 : fichier annexe (OUVRIR_ANNEXE)
  FN		: FILE_TYPE;										--| lot 111 : fichier perdu (COUPER_SORTIE)
  NOM_UNITE	: STRING( 1 .. 512 );									--| lot 73 : nom du FINC sans .FINC
  NOM_UNITE_LEN	: NATURAL		:= 0;
  MAX_CORPS_NOTES	: constant	:= 256;									--| lot 65 : cf. NOTER_CORPS_GENERIQUE
  CORPS_GENERIQUES_NOTES	: array( 1 .. MAX_CORPS_NOTES ) of TREE;
  NB_CORPS_NOTES		: NATURAL	:= 0;

			--| Tasking E5. Le cadre d'un accept est un namespace ACCEPT__<n> que l'arbre ne connait
			--| pas : un bloc declare directement dans le corps d'un accept est note ici, avec le
			--| prefixe a inserer devant son nom (des accept peuvent s'emboiter sans bloc).

  type BLOC_D_ACCEPT	is record
			  BLOCK_ID	: TREE;
			  PREFIXE		: STRING( 1 .. 96 );
			  LONGUEUR	: NATURAL;
			end record;
  MAX_BLOCS_D_ACCEPT	:constant		:= 256;
  BLOCS_D_ACCEPT	: array( 1 .. MAX_BLOCS_D_ACCEPT ) of BLOC_D_ACCEPT;
  NB_BLOCS_D_ACCEPT	: NATURAL		:= 0;

  MAX_ANONYMES		: constant	:= 4096;									--| lot 66 : cf. NOTER_SOUS_TYPE_ANONYME
  ANONYMES_SPEC		: array( 1 .. MAX_ANONYMES ) of TREE;
  ANONYMES_OBJET		: array( 1 .. MAX_ANONYMES ) of TREE;
  NB_ANONYMES		: NATURAL	:= 0;
  MAX_PARTAGES		: constant	:= 1024;									--| lot 66 : cf. NOTER_NIVEAU_SOUS_TYPE
  PARTAGES_ID		: array( 1 .. MAX_PARTAGES ) of TREE;
  PARTAGES_NIVEAU		: array( 1 .. MAX_PARTAGES ) of INTEGER;
  NB_PARTAGES		: NATURAL	:= 0;
  SANS_TEST		: array( 1 .. 8192 ) of TREE;							--| lot 87 : declarations sans drapeau
  NB_SANS_TEST		: NATURAL	:= 0;								--| d'elaboration (ELABORATION_SANS_TEST)


			-------------
  function		  NOYAU_PRESENT					return BOOLEAN
  is			-------------
    TW_SEQ	: SEQ_TYPE	:= LIST( UNITE_COURANTE );
    TW		: TREE;
    DECL		: TREE;
  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );
      DECL := D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) );
      if  DECL.TY = DN_PACKAGE_DECL
	and then  PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, DECL ) ) ) = "TASKING"
      then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;

  end	  NOYAU_PRESENT;
	-------------


		-- REPERES DE LIGNE (lot 7).  Le .FINC dit d'ou vient son code, par des commentaires que seul
		-- CODE /DEBUG lit (TARGET_CODE.MARQUES) :
		--	;@F chemin	fichier source des lignes qui suivent, vu du repertoire ADA__LIB
		--	;@n		ce qui suit est le code de la ligne n de ce fichier
		--	;@R		l'instruction qui suit relance une exception : son site est deja connu
		--	;@D ...		ligne de LLIR qui ne compte que pour CODE /DEBUG
		--	;@V ;@T ...	les objets et leurs types (lot 7 bis : EXPANDER.SYMBOLIQUE)
		-- Le .FINC ne depend pas de l'option : rien n'est a recompiler pour deboguer.

			-------
  procedure		MARQUER		( NOEUD :TREE )
  is			-------
    SITE		: TREE		:= D( LX_SRCPOS, NOEUD );
    LIGNE		: INTEGER;
    TW_SEQ	: SEQ_TYPE;
    TW, U		: TREE;

		-----
    procedure	POSER	( FICHIER :STRING )
    is		-----
    begin
      if  FICHIER'LENGTH > FICHIER_MARQUE'LENGTH  then
        return;
      end if;
      if  FICHIER /= FICHIER_MARQUE( 1 .. FICHIER_MARQUE_LEN )  then
        PUT_LINE( ";@F " & FICHIER );
        FICHIER_MARQUE_LEN := FICHIER'LENGTH;
        FICHIER_MARQUE( 1 .. FICHIER_MARQUE_LEN ) := FICHIER;
        LIGNE_MARQUEE := 0;
      end if;
      if  LIGNE /= LIGNE_MARQUEE  then
        PUT_LINE( ";@" & IMAGE( LIGNE ) );
        LIGNE_MARQUEE := LIGNE;
      end if;

    end	POSER;
	-----

  begin
    if  SITE.PT /= S  then										--| noeud fabrique, sans place dans un source
      return;
    end if;
    LIGNE := DI( XD_NUMBER, ( P, TY=> DN_SOURCELINE, PG=> SITE.SPG, LN=> SITE.SLN ) );

			-- Une instance de generique est une copie : ses lignes sont celles du source du generique, dans les
			-- pages d'une unite chargee.  Sinon, le source est celui de la compilation.
    TW_SEQ := LIST( UNITE_COURANTE );
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );
      U := D( TW_COMP_UNIT, TW );
      if  SITE.SPG >= U.PG  and then  INTEGER( SITE.SPG ) < INTEGER( U.PG ) + DI( XD_NBR_PAGES, U )  then
        POSER( CATALOGUE.SOURCE_DE( PRINT_NAME( D( XD_LIB_NAME, U ) ) ) );
        return;
      end if;
    end loop;
    POSER( CATALOGUE.TEXTE_EN_COURS );

  end	MARQUER;
	-------


			-------------------
  procedure		OUBLIER_LES_MARQUES								--| la sortie change de fichier
  is			-------------------
  begin
    FICHIER_MARQUE_LEN := 0;
    LIGNE_MARQUEE      := 0;
    NUMERO_DE_SORTIE   := NUMERO_DE_SORTIE + 1;								--| lot 7 bis (SYMBOLIQUE)
  end	OUBLIER_LES_MARQUES;
	-------------------


			---------------
  procedure		MARQUER_RELANCE
  is			---------------
  begin
    PUT_LINE( ";@R" );
    LIGNE_MARQUEE := 0;
  end	MARQUER_RELANCE;
	---------------


			-------------
  procedure		CODE_RESERVER
  is			-------------
	--| Lot 4 : ( octets -- @bloc ).  Appel de la primitive cachee STANDARD.RESERVER (_standrd.adb), qui tient le
	--| tas et leve STORAGE_ERROR.  Le lieu resultat passe sous la taille par une cellule, comme pour 'VALUE.
    CELLULE	:constant STRING	:= "__RES" & IMAGE( NUM_RESERVE + 1 );
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    NUM_RESERVE := NUM_RESERVE + 1;
    PUT_LINE( "VAR " & CELLULE & ", " & T_MOT );
    PUT_LINE( tab & "S" & T_MOT & tab & LVL & ", " & CELLULE );
    PUT_LINE( tab & "LI" & tab & '0' );								-- lieu resultat
    PUT_LINE( tab & "L" & T_MOT & tab & LVL & ", " & CELLULE );
    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,RESERVER_L12" );					-- ATTENTION : synchro avec STANDARD
  end	CODE_RESERVER;
	-------------


			-----------
  procedure		  APPEL_NOYAU		( NOM :STRING )
  is			-----------

	-- Tasking E1. Emet "CALL STANDARD.TASKING. ,<NOM>_<Ln>". Le paquetage TASKING est dans
	-- la fermeture des with de l'unite (with implicite pose par LIB_PHASE) ; l'etiquette
	-- est lue sur le sous-programme, dans l'arbre de sa specification : rien n'est cable
	-- ici. Les sous-programmes visibles de TASKING ne sont pas surcharges.

    TW_SEQ	: SEQ_TYPE	:= LIST( UNITE_COURANTE );
    TW		: TREE;
    DECL_SEQ	: SEQ_TYPE;
    DECL		: TREE;
    ID		: TREE;
  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );
      DECL := D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) );
      if  DECL.TY = DN_PACKAGE_DECL
	and then  PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, DECL ) ) ) = "TASKING"
      then
        DECL_SEQ := LIST( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) );
        while  not IS_EMPTY( DECL_SEQ )  loop
	POP( DECL_SEQ, DECL );
	if  DECL.TY = DN_SUBPROG_ENTRY_DECL  then
	  ID := D( AS_SOURCE_NAME, DECL );
	  if  PRINT_NAME( D( LX_SYMREP, ID ) ) = NOM  then
	    PUT( tab & "CALL" & tab );
	    REGIONS_PATH( ID );
	    PUT_LINE( " ," & NOM & '_' & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, ID ) ) ) );
	    return;
	  end if;
	end if;
        end loop;
      end if;
    end loop;
    TROU( "APPEL_NOYAU : TASKING." & NOM & " introuvable" );

  end	  APPEL_NOYAU;
	-----------


			--^^^^--
  procedure		  TROU			( SITE :STRING; NOEUD :TREE := TREE_VOID )
  is			--------

	-- Signal maison des manques de capacite. Ecrit "; !! TROU ..."
	-- dans le FINC (traçabilite : grep TROU = inventaire vivant)
	-- ET le meme message sur la console (lecon n 96 : un
	-- commentaire FINC n'est vu par personne), puis leve
	-- PROGRAM_ERROR -- mode STRICT, defaut. En RECENSEMENT :
	-- compte, logue, continue.
	-- HYPOTHESE : la sortie courante est le FINC (vrai de tous les
	-- sites CODE_*). Si FS est ferme (hors expansion d'unite), on
	-- ecrit seulement sur la console.

    function	MSG		return STRING
    is
    begin
      if  NOEUD = TREE_VOID  then
        return  "!! TROU " & SITE;
      else
        return  "!! TROU " & SITE & " : " & NODE_NAME'IMAGE( NOEUD.TY );
      end if;
    end MSG;

  begin
    TROU_COUNT := TROU_COUNT + 1;

    if  IS_OPEN( FS )  then
      PUT_LINE( "; " & MSG );									-- dans le FINC (sortie courante)
      SET_OUTPUT( STANDARD_OUTPUT );
      NEW_LINE;
      PUT_LINE( MSG );									-- sur la console
      SET_OUTPUT( FS );									-- retour au FINC
    else
      NEW_LINE;
      PUT_LINE( MSG );									-- deja sur la console
    end if;

    if  not TROU_RECENSEMENT  then
      raise PROGRAM_ERROR;
    end if;

  end	TROU;
	----


			--^^^^^^^^^^^^^^^^--
  procedure		  OPEN_OUTPUT_FILE		( FILE_NAME :STRING )
  is			--------------------

  begin
    CORPS_SEPARE := FILE_NAME( FILE_NAME'LAST-3 .. FILE_NAME'LAST ) = ".BDY"					--| lot 111 : un corps a son fichier, <unite>.BDY.FINC ;
		    and then  ( FILE_NAME'LENGTH < 12							--| STANDARD garde un seul fichier (le fichier principal
			        or else  FILE_NAME( FILE_NAME'LAST-11 .. FILE_NAME'LAST ) /= "_STANDRD.BDY" );	--| l'inclut par son nom)
    if  CORPS_SEPARE  then
      CREATE ( FS, OUT_FILE, FILE_NAME & ".FINC" );
    else
      CREATE ( FS, OUT_FILE, FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 ) & ".FINC" );				-- FASM INCLUDE
    end if;
    NOM_UNITE_LEN := FILE_NAME'LENGTH - 4;
    NOM_UNITE( 1 .. NOM_UNITE_LEN ) := FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 );
    SET_OUTPUT ( FS );										-- CODAGE SUR SORTIE STANDARD
    OUBLIER_LES_MARQUES;
    INT_LABEL := 1;
    NUM_TAILLE := 0;										--| lot Booch A22

    TROU_COUNT := 0;										-- RAZ COMPTAGE DES TROUS D'IMPLEMENTATION PAR UNITE

  end	OPEN_OUTPUT_FILE;
	----------------


			--^^^^^^^^^^^^^^^^^--
  procedure		  CLOSE_OUTPUT_FILE
  is			---------------------

  begin
    SET_OUTPUT ( STANDARD_OUTPUT );

    if  TROU_COUNT > 0  then
      PUT_LINE( "!!" & NATURAL'IMAGE( TROU_COUNT ) & " TROU(s) traverses -- FINC SUSPECT" );
    end if;

    CLOSE ( FS );

  end	CLOSE_OUTPUT_FILE;
	-----------------


			--^^^^^^^^^^^^^--
  procedure		  COUPER_SORTIE
  is			-----------------
		--| Lot 111 : la sortie va dans un fichier perdu jusqu'a RETABLIR_SORTIE. Le codage se
		--| fait tout de meme : etiquettes, niveaux et attributs CD_* restent ceux du .FINC.
  begin
    CREATE( FN, OUT_FILE, GET_LIB_PREFIX & "$$$.NUL" );
    SET_OUTPUT( FN );
    OUBLIER_LES_MARQUES;
  end	COUPER_SORTIE;
	-------------


			--^^^^^^^^^^^^^^^--
  procedure		  RETABLIR_SORTIE
  is			-------------------
  begin
    SET_OUTPUT( FS );
    DELETE( FN );
    OUBLIER_LES_MARQUES;
  end	RETABLIR_SORTIE;
	---------------


			--^^^^^^^^^^^^^--
  procedure		  OUVRIR_ANNEXE		( SUFFIXE :STRING )
  is			-----------------
		--| Lot 73 : fichier annexe de l'unite en cours, <unite><SUFFIXE>, a cote de son
		--| FINC ; la sortie y est dirigee jusqu'a FERMER_ANNEXE.
  begin
    CREATE( FA, OUT_FILE, NOM_UNITE( 1 .. NOM_UNITE_LEN ) & SUFFIXE );
    SET_OUTPUT( FA );
    OUBLIER_LES_MARQUES;
  end	OUVRIR_ANNEXE;
	-------------


			--^^^^^^^^^^^^^--
  procedure		  FERMER_ANNEXE
  is			-----------------
  begin
    SET_OUTPUT( FS );
    CLOSE( FA );
    OUBLIER_LES_MARQUES;
  end	FERMER_ANNEXE;
	-------------


  package INT_IO	is new INTEGER_IO ( INTEGER ); use INT_IO;
  package LBL_IO	is new INTEGER_IO ( LABEL_TYPE ); use LBL_IO;


			--^^^^^^^^^--
  function		  NEW_LABEL						return LABEL_TYPE
  is			-------------

    LBL	: LABEL_TYPE	:= INT_LABEL;

  begin
    INT_LABEL := INT_LABEL + 1;
    return LBL;

  end	NEW_LABEL;
	---------


			--^^^^^^^^^--
  function		  NEW_LABEL						return STRING
  is			-------------

    LSTR  :constant STRING	:= LABEL_TYPE'IMAGE( INT_LABEL );

  begin
    INT_LABEL := INT_LABEL + 1;
    return 'L' & LSTR( LSTR'FIRST+1 .. LSTR'LAST );

  end	NEW_LABEL;
	---------


			--^^^^^^^^^--
  function		  LABEL_STR			( LBL : LABEL_TYPE )	return STRING
  is			-------------

    LSTR  :constant STRING	:= LABEL_TYPE'IMAGE( LBL );

  begin
    return 'L' & LSTR( LSTR'FIRST+1 .. LSTR'LAST );

  end	LABEL_STR;
	---------


			--^^^^^^^^^--
  procedure		  INC_LEVEL
  is			-------------
  begin
    CUR_LEVEL := CUR_LEVEL + 1;
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := 0;

  end	INC_LEVEL;
	---------


			--^^^^^^^^^--
  procedure		  DEC_LEVEL
  is			-------------

  begin
    CUR_LEVEL := CUR_LEVEL - 1;

  end	DEC_LEVEL;
	---------


			--^^^^^^^^^^^^^^^^--
  procedure		  OUVRIR_PAQUETAGE
  is			----------------
  begin
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := PAQUETAGES_OUVERTS( CUR_LEVEL ) + 1;
  end	OUVRIR_PAQUETAGE;
	----------------


			--^^^^^^^^^^^^^^^^--
  procedure		  FERMER_PAQUETAGE
  is			----------------
  begin
    PAQUETAGES_OUVERTS( CUR_LEVEL ) := PAQUETAGES_OUVERTS( CUR_LEVEL ) - 1;
  end	FERMER_PAQUETAGE;
	----------------


			--^^^^^^^^^^^^^^--
  function		  DANS_PAQUETAGE	return BOOLEAN
  is			--------------
  begin
    return  PAQUETAGES_OUVERTS( CUR_LEVEL ) > 0;
  end	DANS_PAQUETAGE;
	--------------


			--^^^^^^^^^--
  function		  TYPE_SIZE		( TYPE_SPEC :TREE )		return NATURAL
  is			-------------

  begin
    case TYPE_SPEC.TY is
    when DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_TASK_SPEC	=> return ADDR_SIZE;				--| tasking E2
    when DN_RECORD
	=> return ( DI( CD_IMPL_SIZE, TYPE_SPEC ) + STORAGE_UNIT - 1 ) / STORAGE_UNIT;
    when DN_CONSTRAINED_RECORD
	=> return TYPE_SIZE( D( SM_BASE_TYPE, TYPE_SPEC ) );
    when DN_ARRAY			=> return 2 * ADDR_SIZE;
    when DN_ENUMERATION | DN_INTEGER	=> return INTG_SIZE;
    when DN_FLOAT			=> return STACK_ELEMENT_SIZE;			-- 8 octets = 64 bits IEEE 754 double
    when DN_L_PRIVATE		=> return TYPE_SIZE( D( SM_TYPE_SPEC, TYPE_SPEC ) );
    when others =>
      TROU( "TYPE_SIZE type illicite", TYPE_SPEC );
    end case;
    return 0;

  end	TYPE_SIZE;
	---------


		--^^^^^^^^^^^^^--
  function	  TYPE_INFO_STR	( TYPE_SPEC :TREE ) return STRING
  is		-----------------
	-- Nom du namespace d'info d'un type dans le FINC. Convention
	-- UNIQUE (piege n 99) : type nomme -> '_' & nom_du_type ;
	-- type ANONYME (XD_SOURCE_NAME = l'OBJET, espece CLASS_VC_NAME,
	-- cf n 80/95c) -> '_' & nom_de_l_objet & "__type", comme au site
	-- de declaration. Toute fabrication manuelle de ce nom est un
	-- bug en attente.
    SRC		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
    NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SRC ) );
    PORTEUR	:constant STRING	:= SUFFIXE_PORTEUR( TYPE_SPEC );				--| lot 82
  begin
    if  SRC.TY in CLASS_VC_NAME  then
      return  NAME_STR & "__type";
    elsif  PORTEUR'LENGTH > 0  then								--| lot 82 : sous-type anonyme nomme
      return  NAME_STR & PORTEUR;								--| d'apres son porteur (_A__desig, _T__comp)
    elsif  TYPE_SPEC.TY = DN_ENUMERATION							--| base ANONYME d'une enumeration derivee
      and then  ( SRC.TY = DN_TYPE_ID  or else  SRC.TY = DN_PRIVATE_TYPE_ID				--| contrainte (TYPE T IS NEW P RANGE A .. B) :
	        or else  SRC.TY = DN_L_PRIVATE_TYPE_ID )						--| lot 108 : aussi un prive complete (a74106a)
      and then  VUE_COMPLETE( D( SM_TYPE_SPEC, SRC ) ) /= TYPE_SPEC				--| le nom T designe le sous-type, la base a
      and then  D( SM_BASE_TYPE, VUE_COMPLETE( D( SM_TYPE_SPEC, SRC ) ) ) = TYPE_SPEC		--| son propre espace _T__base (table des
    then											--| litteraux) -- note conception_derives_
      return  NAME_STR & "__base";							--| contraints
    else
      return  NAME_STR;
    end if;

  end	TYPE_INFO_STR;
	-------------


			----------------------
  function		  EST_STANDARD_PREDEFINI	( R : TREE )	return BOOLEAN
  is			----------------------
	--| Lot 86 : un paquetage nomme STANDARD declare par l'utilisateur (c86003a) n'est pas la
	--| racine : le STANDARD predefini est sans region (fix_pre : REGION => TREE_VOID), ou a pour
	--| region _STANDRD, lui-meme sans region.
    function	NOM_STANDARD	( X : TREE )	return BOOLEAN
    is
    begin
      return  X /= TREE_VOID  and then  X.TY = DN_PACKAGE_ID
        and then  ( PRINT_NAME( D( LX_SYMREP, X ) ) = "STANDARD"  or else  PRINT_NAME( D( LX_SYMREP, X ) ) = "_STANDRD" );
    end	NOM_STANDARD;
  begin
    if  not NOM_STANDARD( R )  then
      return  FALSE;
    end if;
    return  D( XD_REGION, R ) = TREE_VOID
      or else  ( NOM_STANDARD( D( XD_REGION, R ) )  and then  D( XD_REGION, D( XD_REGION, R ) ) = TREE_VOID );
  end	  EST_STANDARD_PREDEFINI;
	----------------------


			---------------------
  procedure		  ELABORATION_SANS_TEST	( ITEM_S : TREE )
  is			---------------------
	--| Lot 87 (LRM 3.9, conception_lot87.md) : dans une liste d'elements declaratifs, une
	--| declaration de sous-programme suivie de son corps, sans rien d'elaborable entre les
	--| deux qui puisse appeler (seulement d'autres declarations ou corps de sous-programmes,
	--| des generiques, des pragmas, des clauses use), n'a pas besoin de drapeau : aucun appel
	--| ne peut preceder l'elaboration du corps.  DRAPEAU_ELABORATION rend alors "".
    SEQ		: SEQ_TYPE	:= LIST( ITEM_S );
    ITEM		: TREE;

    function	INERTE	( X :TREE )	return BOOLEAN
    is
    begin
      return  X.TY = DN_SUBPROGRAM_BODY  or else  X.TY = DN_SUBPROG_ENTRY_DECL
        or else  X.TY = DN_PRAGMA  or else  X.TY = DN_USE  or else  X.TY = DN_GENERIC_DECL;
    end	INERTE;

  begin
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ITEM );
      if  ITEM.TY = DN_SUBPROG_ENTRY_DECL
        and then  D( AS_UNIT_KIND, ITEM ).TY /= DN_INSTANTIATION
        and then  D( AS_UNIT_KIND, ITEM ).TY /= DN_RENAMES_UNIT
        and then  NB_SANS_TEST < SANS_TEST'LAST
      then
        declare
	DECL	: TREE		:= D( AS_SOURCE_NAME, ITEM );
	SUITE	: SEQ_TYPE	:= SEQ;
	X	: TREE;
        begin
	while  not IS_EMPTY( SUITE )  loop
	  POP( SUITE, X );
	  if  X.TY = DN_SUBPROGRAM_BODY
	    and then  D( SM_FIRST, D( AS_SOURCE_NAME, X ) ) = DECL
	  then
	    NB_SANS_TEST := NB_SANS_TEST + 1;
	    SANS_TEST( NB_SANS_TEST ) := DECL;
	    exit;
	  end if;
	  exit when  not INERTE( X );
	end loop;
        end;
      end if;
    end loop;
  end	  ELABORATION_SANS_TEST;
	---------------------


			-----------------------
  function		  DRAPEAU_ELABORATION		( DECL : TREE )	return STRING
  is			-----------------------
	--| Lot 85 (LRM 3.9, conception_lot85.md) : un sous-programme dont la declaration precede le
	--| corps, hors unite de bibliotheque, a un drapeau d'elaboration : cellule pose a 0 a la
	--| declaration, a 1 a l'elaboration du corps, testee a l'entree du corps (PROGRAM_ERROR si 0).
	--| Rend son nom, sinon "".  Meme regle a la declaration et au corps.
    REGION	: TREE;
  begin
    if  DECL = TREE_VOID  or else  DECL.TY not in CLASS_SUBPROG_NAME
      or else  ( D( CD_LABEL, DECL ).PT = P  and then  D( CD_LABEL, DECL ).TY = DN_VIRGIN )
    then
      return  "";
    end if;
    for  I in 1 .. NB_SANS_TEST  loop								--| lot 87 : aucun appel ne peut preceder
      if  SANS_TEST( I ) = DECL  then								--| le corps (ELABORATION_SANS_TEST)
        return  "";
      end if;
    end loop;
    if  D( SM_UNIT_DESC, DECL ).TY = DN_INSTANTIATION						--| instance (corps copie, sans declaration
      or else  D( SM_UNIT_DESC, DECL ).TY = DN_RENAMES_UNIT						--| codee) ; renommage (pas de corps)
    then
      return  "";
    end if;
    REGION := D( XD_REGION, DECL );
    if  REGION = TREE_VOID  or else  EST_STANDARD_PREDEFINI( REGION )
    then
      return  "";											--| sous-programme de bibliotheque
    end if;
    return  LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, DECL ) ) ) & '_'
	  & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, DECL ) ) ) & "__elab";
  end	  DRAPEAU_ELABORATION;
	-----------------------


			--^^^^^^^^^^^^^^^^--
  function		  SUFFIXE_PORTEUR		( T : TREE )	return STRING
  is			-------------------
	--| Lot 82 (conception_lot82.md) : un sous-type tableau ANONYME contraint, ecrit dans une definition
	--| de type, est nomme par le frontal d'apres son PORTEUR (XD_SOURCE_NAME = le type id, noeud neuf
	--| de la contrainte) : designe d'un type d'acces A -> "__desig" ; composant d'un type tableau T
	--| -> "__comp".  Le patron _A__desig / _T__comp est elabore a la declaration du porteur.  Tout
	--| autre noeud : "" (nom ordinaire).
    SRC		: TREE;
    S		: TREE;
  begin
    if  T.TY /= DN_CONSTRAINED_ARRAY								--| lot 83 : aussi le composant scalaire
      and then  T.TY /= DN_INTEGER  and then  T.TY /= DN_FLOAT  and then  T.TY /= DN_FIXED		--| a intervalle ecrit (frontal, GET_SUBSTRUCT)
      and then  T.TY /= DN_ENUMERATION									--| lot 84 : enumerations, designes scalaires
    then
      return  "";
    end if;
    SRC := D( XD_SOURCE_NAME, T );
    if  SRC = TREE_VOID  or else  SRC.TY /= DN_TYPE_ID  or else  D( SM_TYPE_SPEC, SRC ) = T  then
      return  "";
    end if;
    S := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, SRC ) );
    if  ( S.TY = DN_ACCESS  or else  S.TY = DN_CONSTRAINED_ACCESS )  and then  D( SM_DESIG_TYPE, S ) = T  then
      return  "__desig";
    end if;
    if  S.TY = DN_CONSTRAINED_ARRAY  then
      S := D( SM_BASE_TYPE, S );
    end if;
    if  S.TY = DN_ARRAY  and then  D( SM_COMP_TYPE, S ) = T  then
      return  "__comp";
    end if;
    return  "";

  end	SUFFIXE_PORTEUR;
	---------------

			--^^^^^^^^^^^^^^--
  function		  FULL_TYPE_VIEW		( T : TREE )	return TREE
  is			------------------
    R : TREE := T;
  begin
    loop
      if R.TY = DN_PRIVATE or else R.TY = DN_L_PRIVATE then
        if  D( SM_TYPE_SPEC, R ) /= TREE_VOID  then
          R := D( SM_TYPE_SPEC, R );

        elsif  D( SM_DERIVED, R ) /= TREE_VOID  then
			--| Seconde saveur DIANA de `private`/`l_private` (grammaire
			--| diana_NODES : SM_DERIVED en tete d'attributs) : type DERIVE
			--| d'un type prive, declare HORS du paquetage -- SM_TYPE_SPEC
			--| est VOID et aucune completion ne viendra.  La vue pleine est
			--| celle du PARENT : representation identique (LRM 3.4, meme
			--| doctrine que C1).  Precedent maison : ROOT_RECORD suit deja
			--| SM_DERIVED (n 120b).  Decouverte temoin CONV_DER1 30/07
			--| (ERREUR CODE_VC_NAME TYPE_SPEC.TY = DN_VOID sur DS : DSET).
          R := D( SM_DERIVED, R );

        else
          return R;								-- ni completion ni parent : anomalie, bruyante en aval
        end if;

      elsif R.TY = DN_INCOMPLETE then
        R := D( XD_FULL_TYPE_SPEC, R );

      elsif R.TY = DN_CONSTRAINED_ACCESS then
			--| Sous-type d'acces contraint (LRM 3.8) : representation du
			--| type de base.  La contrainte ne sert qu'aux CONTROLES, lus sur
			--| la vue brute (CODE_RANGE_CHECK -> CODE_ACCESS_CONSTRAINT_CHECK).
        R := D( SM_BASE_TYPE, R );

      else
        return R;
      end if;
    end loop;

  end	FULL_TYPE_VIEW;
	--------------


			--^^^^^^^^^^^^^--
  function		  VUE_COMPLETE		( T : TREE )	return TREE
  is			----------------
	--| Lot 79 : la vue complete d'une vue PARTIELLE -- prive ou prive limite (SM_TYPE_SPEC), type
	--| d'abord incomplet (XD_FULL_TYPE_SPEC : X.ALL, P.C, parametre ou resultat du type, nomme avant
	--| sa declaration complete).  Remplace les boucles � tant que prive � de l'expanseur, qui
	--| laissaient passer DN_INCOMPLETE (pas de doublet, STORE_VAL illicite, lieu-resultat absent).
	--| S'arrete comme elles sur TREE_VOID (prive derive hors paquetage, incomplet jamais complete) ;
	--| ne suit ni SM_DERIVED ni le sous-type d'acces contraint (FULL_TYPE_VIEW le fait).
    R : TREE := T;
  begin
    loop
      if  R.TY = DN_PRIVATE  or else  R.TY = DN_L_PRIVATE  then
        R := D( SM_TYPE_SPEC, R );
      elsif  R.TY = DN_INCOMPLETE  then
        R := D( XD_FULL_TYPE_SPEC, R );
      else
        return R;
      end if;
    end loop;

  end	VUE_COMPLETE;
	------------


			--^^^^^^^^^^^--
  function		  AGREGAT_NU		( E : TREE )	return TREE
  is			--------------
	--| Lot 80 : un agregat entre parentheses (X := ((1, 2, 3)), RETURN ((E3, V)), composant
	--| ((5, 10, 15)) d'un agregat) est l'agregat lui-meme (LRM 4.4 : la valeur de l'expression
	--| parenthesee est celle de l'expression) ; il doit etre code comme un agregat nu, avec son
	--| type de contexte et sa destination.  Toute autre expression est rendue inchangee.
    R : TREE := E;
  begin
    while  R /= TREE_VOID  and then  R.TY = DN_PARENTHESIZED  loop
      R := D( AS_EXP, R );
    end loop;
    if  R /= TREE_VOID  and then  R.TY = DN_AGGREGATE  then
      return R;
    end if;
    return E;

  end	AGREGAT_NU;
	----------


			--^^^^^^^^^^^^^^^--
  function		  VALEUR_OU_VIDE		( E : TREE )	return TREE
  is			------------------
	--| Lot 81 : SM_VALUE (valeur statique) n'existe que sur certains noeuds d'expression (diana_NODES :
	--| used_char, used_object_id, attribute, selected, function_call, short_circuit, numeric_literal,
	--| null_access, range_membership, type_membership, conversion, qualified, parenthesized).  Pour un
	--| autre noeud (indexed, slice, all, agregat, litteral chaine, allocateur...), D leverait
	--| PROGRAM_ERROR : TREE_VOID, la valeur n'est pas statique.
  begin
    case  E.TY  is
    when  DN_USED_CHAR | DN_USED_OBJECT_ID | DN_ATTRIBUTE | DN_SELECTED | DN_FUNCTION_CALL
	| DN_SHORT_CIRCUIT | DN_NUMERIC_LITERAL | DN_NULL_ACCESS | DN_RANGE_MEMBERSHIP
	| DN_TYPE_MEMBERSHIP | DN_CONVERSION | DN_QUALIFIED | DN_PARENTHESIZED =>
      return  D( SM_VALUE, E );
    when  others =>
      return  TREE_VOID;
    end case;

  end	VALEUR_OU_VIDE;
	--------------


			--^^^^^^^^^^^^^^^--
  function		  MODELE_FLOTTANT		( T : TREE; QUOI : CHARACTER )	return INTEGER
  is			-------------------
    --| Grandeurs entieres du MODELE d'un type flottant T (LRM 3.5.7, 3.5.8), connues a la compilation :
    --|   'D' : DIGITS ;
    --|   'B' : MANTISSA = k + 1, k plus petit entier tel que 2**k >= 10**DIGITS (D * log2 10 n'est jamais entier) ;
    --|   'S' : SAFE_EMAX, celui de la base : 125 pour FLOAT (IEEE simple), 1021 pour LONG_FLOAT (IEEE double),
    --|         pour que SAFE_SMALL = 2**(-SAFE_EMAX-1) reste un nombre normal IEEE ;
    --|   'd', 'b' : DIGITS et MANTISSA du type de base (FLOAT ou LONG_FLOAT, choisi par le frontal).
    --| Precision absente (type derive d'un formel) : 0.
    BASE		: TREE		:= D( SM_BASE_TYPE, T );
    PREC		: INTEGER;
    PREC_BASE	: INTEGER;

			---------
    function		PRECISION		( S : TREE )	return INTEGER
    is			---------
      ACC	: TREE	:= D( SM_ACCURACY, S );
    begin
      if  ACC = TREE_VOID  then  return 0;
      elsif  ACC.PT = HI  then  return INTEGER( ACC.ABSS );
      else  return INTEGER'VALUE( PRINT_NUM( ACC ) );
      end if;
    end	PRECISION;
	---------

			--------
    function		MANTISSE		( P : INTEGER )	return INTEGER
    is			--------
      DIX	: LONG_INTEGER	:= 1;
      PUIS	: LONG_INTEGER	:= 1;
      K	: INTEGER		:= 0;
    begin
      if  P <= 0  then  return 0;  end if;
      for  I in 1 .. P  loop
        DIX := DIX * 10;
      end loop;
      while  PUIS < DIX  loop
        PUIS := PUIS * 2;
        K := K + 1;
      end loop;
      return  K + 1;
    end	MANTISSE;
	--------

  begin
    if  BASE = TREE_VOID  then  BASE := T;  end if;
    PREC      := PRECISION( T );
    PREC_BASE := PRECISION( BASE );
    case  QUOI  is
    when 'D' =>  return  PREC;
    when 'B' =>  return  MANTISSE( PREC );
    when 'd' =>  return  PREC_BASE;
    when 'b' =>  return  MANTISSE( PREC_BASE );
    when 'S' =>
      if  PREC_BASE = 0  then  return 0;
      elsif  PREC_BASE <= 6  then  return 125;
      else  return 1021;
      end if;
    when others =>
      PUT_LINE( "; ANOMALIE MODELE_FLOTTANT : " & QUOI );
      raise PROGRAM_ERROR;
    end case;
  end	MODELE_FLOTTANT;
	---------------


			--^^^^^^^^^--
  function		  EST_ACCES		( T : TREE )	return BOOLEAN
  is			-----------
	-- Type d'acces, ou SOUS-TYPE d'acces contraint (meme representation :
	-- une adresse).  Les attributs de representation (CD_LEVEL, CD_IMPL_SIZE)
	-- vivent sur la base : passer par FULL_TYPE_VIEW pour les lire.
  begin
    return  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS
	    or else  T.TY = DN_TASK_SPEC;								--| tasking E2 : un objet tache est un mot,
  end	EST_ACCES;
	---------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  TABLEAU_DESIGNE		( ACC_TYPE : TREE )	return TREE
  is			----------------------
	-- Q1b : designe du TYPE DE BASE d'un acces (vue complete), ou TREE_VOID
	-- si ACC_TYPE n'est pas un acces.
    A		: TREE	:= FULL_TYPE_VIEW( ACC_TYPE );
  begin
    if  A = TREE_VOID  or else  not EST_ACCES( A )  then
      return TREE_VOID;
    end if;
    return FULL_TYPE_VIEW( D( SM_DESIG_TYPE, A ) );
  end	TABLEAU_DESIGNE;
	---------------


		--^^^^^^^^^^^^--
  function	  EST_INDIRECT		( DEFN : TREE )	return BOOLEAN
  is		--------------
		--| Lot 72 (LRM 8.5, 13.5) : objet designe par une CELLULE-ADRESSE --
		--| son _disp porte l'adresse de la donnee, lue par LIx, ecrite par
		--| SIx.  Renommant d'objet, ou objet a clause d'adresse (SM_ADDRESS,
		--| ecrit dans la bibliotheque : vrai aussi depuis une autre unite).
		--| Pour un composite, le _disp est de toute facon le data_ptr.
  begin
    return  DEFN.TY in CLASS_VC_NAME
	and then  ( DB( SM_RENAMES_OBJ, DEFN )  or else  D( SM_ADDRESS, DEFN ) /= TREE_VOID );
  end	EST_INDIRECT;
	------------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )	return BOOLEAN
  is			----------------------
	-- Q1b : l'objet designe porte ses bornes dans un EN-TETE place devant
	-- ses donnees (bloc info ordinaire), la valeur d'acces restant l'@donnees.
	-- Decide par le designe du TYPE DE BASE : un sous-type contraint d'un tel
	-- acces garde l'en-tete ; un acces a tableau contraint n'en a pas.
    DES		: TREE	:= TABLEAU_DESIGNE( ACC_TYPE );
  begin
    return  DES /= TREE_VOID  and then  DES.TY = DN_ARRAY;
  end	EST_ACCES_TABLEAU_NC;
	--------------------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  TAILLE_INFO_TABLEAU	( ARR : TREE )		return NATURAL
  is			----------------------
	-- Bloc info a n dimensions : SIZ, puis COMP_SIZ FST_n LST_n, puis
	-- SIZ_k FST_k LST_k pour k = n-1 .. 1 (USEINFO_OFFSETS) : 4 + 12 n.
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, ARR ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return 4 + 12 * N;
  end	TAILLE_INFO_TABLEAU;
	-------------------


			--^^^^^^^^^^^^^^--
  function		  TAILLE_EN_TETE	( ARR : TREE )		return NATURAL
  is			----------------
  begin
    return ( ( TAILLE_INFO_TABLEAU( ARR ) + 7 ) / 8 ) * 8;					-- 16, 32, 40 ...
  end	TAILLE_EN_TETE;
	--------------


			--^^^^^^^^^^^^^^^^^--
  function		  CODE_DATA_TYPE_OF		( EXP_OR_TYPE_SPEC :TREE )	return CHARACTER
  is			---------------------

  begin
    if  EXP_OR_TYPE_SPEC.TY in CLASS_EXP  then
      declare
        EXP	: TREE	renames EXP_OR_TYPE_SPEC;

      begin
        case EXP.TY is
        when DN_FUNCTION_CALL | DN_PARENTHESIZED | DN_USED_OBJECT_ID =>
	return CODE_DATA_TYPE_OF( D( SM_EXP_TYPE, EXP ) );

        when others =>
	PUT_LINE( "ERREUR CODE_DATA_TYPE_OF : EXP.TY ILLICITE " & NODE_NAME'IMAGE( EXP.TY ) );
	raise PROGRAM_ERROR;
        end case;

      end;

    elsif  EXP_OR_TYPE_SPEC.TY in CLASS_TYPE_SPEC  then
      declare
        TYPE_SPEC	: TREE	renames EXP_OR_TYPE_SPEC;

      begin
        case TYPE_SPEC.TY is
        when DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_TASK_SPEC =>						--| tasking E2
	return 'A';

        when DN_ENUMERATION =>
	declare
	  TYPE_SOURCE_NAME  : TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_SYMREP	: TREE		:= D( LX_SYMREP, TYPE_SOURCE_NAME );
	  NAME		: constant STRING	:= PRINT_NAME( TYPE_SYMREP );

	begin
	  if NAME = "BOOLEAN" then
	    return 'B';
	  elsif NAME = "CHARACTER" then
	    return 'B';
	  else
	    return 'I';
	  end if;
	end;

        when DN_INTEGER | DN_NUMERIC_LITERAL =>
	return 'I';

        when others =>
	PUT_LINE( "ERREUR CODE_DATA_TYPE_OF : TYPE_SPEC.TY ILLICITE " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
	raise PROGRAM_ERROR;
        end case;
      end;

    else
      PUT_LINE ( "!!! CODE_DATA_TYPE_OF : EXP_OR_TYPE_SPEC.TY ILLICITE " & NODE_NAME'IMAGE ( EXP_OR_TYPE_SPEC.TY ) );
      raise PROGRAM_ERROR;
    end if;

  end	CODE_DATA_TYPE_OF;
	-----------------


			--====================--
  function		  NUMBER_OF_DIMENSIONS	( EXP :TREE )	return NATURAL
  is			--====================--

  begin
    if  EXP.TY in CLASS_CONSTRAINED  then
      return NUMBER_OF_DIMENSIONS( D( SM_BASE_TYPE, EXP ) );

    elsif  EXP.TY = DN_FUNCTION_CALL or EXP.TY = DN_USED_OBJECT_ID  then
      return NUMBER_OF_DIMENSIONS( D( SM_EXP_TYPE, EXP ) );

    elsif  EXP.TY = DN_ARRAY  then
      return DI( CD_DIMENSIONS, EXP );

    else
      PUT_LINE( "ERREUR NUMBER_OF_DIMENSIONS : TYPE EXPRESSION ILLICITE" & NODE_NAME'IMAGE( EXP.TY ) );
      raise PROGRAM_ERROR;
    end if;

  end	  NUMBER_OF_DIMENSIONS;
	--====================--


			--===========--
  function		  CONSTRAINED		( TYPE_SPEC :TREE )		return BOOLEAN
  is			--===========--

  begin
    return not ( TYPE_SPEC.TY in CLASS_UNCONSTRAINED );

  end	  CONSTRAINED;
	--===========--



			--==============--
  procedure		  LOAD_TYPE_SIZE		( TYPE_SPEC :TREE )
  is			--==============--

  begin
    if  CONSTRAINED( TYPE_SPEC )  then
      PUT_LINE( ASCII.HT & "LI" & ASCII.HT &  INTEGER'IMAGE( TYPE_SIZE( TYPE_SPEC ) ) );

    else
      TROU( "LOAD_TYPE_SIZE type non contraint", TYPE_SPEC );
    end if;

  end	  LOAD_TYPE_SIZE;
	--==============--


			--=============--
  function		  OPER_SIZ_CHAR		( DEFN :TREE )		return CHARACTER
  is			--=============--

    VUE		:constant TREE	:= FULL_TYPE_VIEW( DEFN );						--| taille de la vue PLEINE : un type prive
												--| (ou incomplet) n'a pas de CD_IMPL_SIZE
  begin
    if  EST_ACCES( VUE )  then return  T_ADR; end if;
    if  VUE.TY = DN_FLOAT  then return  T_MOT; end if;

    declare
      TS		: TREE		:= VUE;
      SIZ		: NATURAL;
    begin
      if  TS.TY = DN_INTEGER  or else  TS.TY = DN_ENUMERATION  then						-- la representation vit sur la BASE (RM83) ;
        declare											-- un sous-type suit sa base, toujours
	BASE	: TREE	:= D( SM_BASE_TYPE, TS );
        begin
	if  BASE /= TREE_VOID  and then  BASE /= TREE_NIL  then
	  TS := BASE;
	end if;
        end;
      end if;
      SIZ := DI( CD_IMPL_SIZE, TS );

      if  SIZ <= 0  then PUT_LINE( "'; EXPANDER.UTILS.OPER_SIZ_CHAR SIZ = 0 ! "
	& NODE_NAME'IMAGE( DEFN.TY )
	& ' ' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DEFN ) ) )
	);
      raise  PROGRAM_ERROR;
      end if;
      if	 SIZ <= 8		then return 'B';
      elsif SIZ <= 16	then return 'W';
      elsif SIZ <= 32	then return 'D';
      elsif SIZ <= 64	then return 'Q';
      else
        PUT_LINE( "'; EXPANDER.UTILS.OPER_SIZ_CHAR : taille > 64 bits -- operande non scalaire ? "
	  & NODE_NAME'IMAGE( DEFN.TY ) );
        raise  PROGRAM_ERROR;										-- n 96 : un S'v'/L'v' est TOUJOURS un bug amont
      end if;
    end;

  end	  OPER_SIZ_CHAR;
	--=============--


			--^^^^^^^^^^^^^--
  function		  EXP_TYPE_CHAR		( EXP :TREE )	return CHARACTER
  is			-----------------

    EXP_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, EXP ) );

  begin
    -- Les flottants sont toujours en double IEEE 754 = 64 bits = qword
    if  EST_ACCES( EXP_TYPE )  then return  T_ADR; end if;
    if  EXP_TYPE.TY = DN_FLOAT  then return  T_MOT; end if;
    declare
      SIZ		: NATURAL		:= DI( CD_IMPL_SIZE, EXP_TYPE );
    begin
    if	 SIZ <= 8		then return 'B';
    elsif  SIZ <= 16	then return 'W';
    elsif  SIZ <= 32	then return 'D';
    elsif  SIZ <= 64	then return 'Q';
    else return 'V';
    end if;
    end;

  end	EXP_TYPE_CHAR;
	-------------


			--^^^^^^^^^^^^^^^^--
  function		  IS_UNSIGNED_TYPE		( DEFN :TREE )		return BOOLEAN
  is			--------------------
  -- Non signe ssi la borne basse STATIQUE du type de BASE est >= 0 : c'est le
  -- type de base qui porte la representation du conteneur (CD_IMPL_SIZE).
  -- CONSERVATEUR : tout cas non prouvable statiquement rend FALSE (load signe,
  -- toujours correct aujourd'hui). Enumere : 'POS >= 0, donc TRUE, SAUF clause
  -- de representation (codes internes negatifs possibles, RM83 13.3) -> FALSE.

    TS	: TREE	:= FULL_TYPE_VIEW( DEFN );

  begin
    if  TS = TREE_VOID  or else  TS = TREE_NIL  then
      PUT_LINE( "; UTILS.IS_UNSIGNED_TYPE TS VOID" );
      raise PROGRAM_ERROR;
    end if;

    if  TS.TY = DN_ENUMERATION  then
	-- Lot 60 : le conteneur porte les POSITIONS (SM_POS), clause de
	-- representation ou non (modele des positions) : toujours >= 0.  Pas de sm_representation sur dn_enumeration
	-- dans diana.idl (D stricte, piege 95a) : on lit SM_LITERAL_S,
	-- qui couvre les deux cas.
      declare
	BASE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
	LITS	: SEQ_TYPE;
	FIRST_LIT : TREE;
      begin
	if  BASE = TREE_VOID  or else  BASE = TREE_NIL  then
	  BASE := TS;
	end if;

	LITS := LIST( D( SM_LITERAL_S, BASE ) );
	if  IS_EMPTY( LITS )  then
	  return FALSE;							-- conservateur : load signe
	end if;
	POP( LITS, FIRST_LIT );
	return  DI( SM_POS, FIRST_LIT ) >= 0;
      end;
    end if;

    if  TS.TY /= DN_INTEGER  then									-- FLOAT/ACCESS : chemin qword, hors sujet
      return FALSE;
    end if;

    declare
      BASE	: TREE	:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      NAMED	: TREE;
      RNG		: TREE;
      FST		: TREE;
    begin
      if  BASE = TREE_VOID  or else  BASE = TREE_NIL  then
        BASE := TS;
      end if;

      -- Gamme decisive : celle du PREMIER SOUS-TYPE NOMME, pas celle de la
      -- base anonyme (RM83 3.5.4 : la base herite de la gamme du predéfini
      -- parent — temoin DIANA du 18/07, SM_RANGE de la base en region STANDRD).
      -- Aucun objet n'est du type de base, et tout sous-type nommable est
      -- contraint dans la gamme du premier nomme : le conteneur ne recoit
      -- jamais d'autre valeur.
      NAMED := BASE;
      if	     D( XD_SOURCE_NAME, BASE ) /= TREE_VOID
      and then D( XD_SOURCE_NAME, BASE ) /= TREE_NIL  then
        declare
	SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, BASE ) ) );
        begin
	if  SPEC /= TREE_VOID  and then  SPEC /= TREE_NIL  then
	  NAMED := SPEC;
	end if;
        end;
      end if;

      RNG := D( SM_RANGE, NAMED );
      if  RNG = TREE_VOID  or else  RNG = TREE_NIL  then
        RNG := D( SM_RANGE, TS );									-- repli : gamme du spec recu
      end if;

      if  RNG = TREE_VOID  or else  RNG = TREE_NIL  then
        return FALSE;
      end if;

      FST := D( AS_EXP1, RNG );

      while  FST.TY = DN_PARENTHESIZED  or else  FST.TY = DN_CONVERSION  loop					-- meme deshabillage que STATIC_BOUND_VALUE
        FST := D( AS_EXP, FST );
      end loop;

      if  FST.TY = DN_NUMERIC_LITERAL  then
        return  DI( SM_VALUE, FST ) >= 0;								-- -32768 arrive en NEG( literal ), donc PAS
      end if;											-- DN_NUMERIC_LITERAL ici : tombe en FALSE

      return FALSE;

    end;

  end	IS_UNSIGNED_TYPE;
	----------------


			--^^^^^^^^^^^^^--
  function		  OPER_LOAD_STR	( DEFN :TREE )		return STRING
  is			-----------------
    C	: CHARACTER	:= OPER_SIZ_CHAR( DEFN );
  begin
    if  C /= T_MOT  and then  IS_UNSIGNED_TYPE( DEFN )  then
      return "UL" & C;
    else
      return "L" & C;
    end if;

  end	OPER_LOAD_STR;
	-------------


			--^^^^^^^^^^^^^^--
  function		  OPER_LOADI_STR	( DEFN :TREE )		return STRING
  is			------------------
    C	: CHARACTER	:= OPER_SIZ_CHAR( DEFN );
  begin
    if  C /= T_MOT  and then  IS_UNSIGNED_TYPE( DEFN )  then
      return "ULI" & C;
    else
      return "LI" & C;
    end if;

  end	OPER_LOADI_STR;
	--------------


			--^^^^^^^^--
  procedure		  LOAD_MEM			( DEFN :TREE )
  is			------------

  begin
    if  DEFN.TY in CLASS_PARAM_NAME  then								-- in_id in_out_id out_id
      if  (DEFN.TY = DN_IN_ID) and (D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
			or else EST_ACCES( D( SM_OBJ_TYPE, DEFN ) ))	then

				-------------------
				SCALAR_IN_PARAMETER:
        begin
	PUT( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
	PUT( tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );						-- ATTENTION signe offset de params opposé aux vars
	PUT_LINE( "_ofs" );										-- offset de parametre scalaire

        end		SCALAR_IN_PARAMETER;
			-------------------

      elsif  ( D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR  or else  EST_ACCES( D( SM_OBJ_TYPE, DEFN ) ) )
	or else  ( DEFN.TY /= DN_IN_ID								--| lot 50 : vue pleine d'un formel
		 and then  ( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY in CLASS_SCALAR		--| out / in out de type prive
			     or else  EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) ) )	--| scalaire (c61010a)
      then
												-- out/in_out SCALAIRE lu en expression :

				--------------------							-- le slot contient l'ADRESSE, dereferencer
				SCALAR_REF_PARAMETER:							-- (meme geste que la re-passe out->in de
        begin
	PUT( tab & OPER_LOADI_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
	PUT( tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
	PUT_LINE( "_ofs" );

        end		SCALAR_REF_PARAMETER;
			--------------------

      else											-- pas scalaire ou out in/out
        PUT( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
        PUT( '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );							-- ATTENTION signe offset de params opposé aux vars
        PUT_LINE( "_ofs" );										-- offset de parametre adresse

      end if;

    else												-- NON PARAM
      declare
        OBJ_TYPE	:TREE	:= D( SM_OBJ_TYPE, DEFN );
      begin
        OBJ_TYPE := FULL_TYPE_VIEW( OBJ_TYPE );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)

        if  EST_INDIRECT( DEFN )  then								--| lot 72 : renommant ou clause d'adresse
				---------------
				MANAGE_RENAMING:
	declare
	  OBJ_LEVEL	: LEVEL_NUM	:= DI( CD_LEVEL, DEFN );
	  OBJ_STR		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	begin

	  if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
	    PUT( tab & OPER_LOADI_STR( OBJ_TYPE ) & tab & IMAGE( OBJ_LEVEL ) & ", " );
	    REGIONS_PATH( DEFN );
	    PUT_LINE( OBJ_STR & "_disp, 0" );
	  else
	    PUT( tab & "LVA" & tab & IMAGE( OBJ_LEVEL ) & ", " );					--| lot 67 : chemin (renames d'un formel in out
	    REGIONS_PATH( DEFN );									--| composite, dans <instance>__A : cc1111a)
	    PUT_LINE( OBJ_STR & "_disp" );
	  end if;

	  return;

	end		MANAGE_RENAMING;
			---------------
        end if;

        if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );

	begin
	  PUT( tab & OPER_LOAD_STR( OBJ_TYPE ) & ' ' & IMAGE( DEFN_LVL ) & ',' & tab );
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE
	    or else  ( ( D( XD_REGION, DEFN ).TY = DN_PROCEDURE_ID  or else  D( XD_REGION, DEFN ).TY = DN_FUNCTION_ID )
		     and then  EST_DECLARATION_D_INSTANCE( DEFN, D( XD_REGION, DEFN ) ) )		--| lot 77 : formel copie dans <instance>__A,
	  then										--| lu par un defaut a l'appel (c83025c)
	    REGIONS_PATH( DEFN );
	  end if;
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_disp" );
	end;

        else											-- variable non scalaire
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	begin
	  PUT( tab & "LVA " & IMAGE( DEFN_LVL ) & ',' & tab );
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE
	    or else  ( ( D( XD_REGION, DEFN ).TY = DN_PROCEDURE_ID  or else  D( XD_REGION, DEFN ).TY = DN_FUNCTION_ID )
		     and then  EST_DECLARATION_D_INSTANCE( DEFN, D( XD_REGION, DEFN ) ) )		--| lot 77 : formel copie dans <instance>__A,
	  then										--| lu par un defaut a l'appel (c83025c)
	    REGIONS_PATH( DEFN );
	  end if;
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_disp" );
	end;

        end if;
      end;
    end if;

  end	LOAD_MEM;
	--------


			--^^^^^--
  procedure		  STORE			( DEST_DEFN	:TREE )
  is			---------
    TYPE_SPEC	: TREE		:= D( SM_OBJ_TYPE, DEST_DEFN );
    SIZ_CHAR	: CHARACTER;
    STORE_LEVEL	: INTEGER;
    DEST_DEFN_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEST_DEFN ) );

  begin

    TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)

    SIZ_CHAR := OPER_SIZ_CHAR( TYPE_SPEC );

    if  DEST_DEFN.TY = DN_COMPONENT_ID  then
      declare
        PARENT_TYPE : TREE	:= D( SM_TYPE_SPEC, D( XD_REGION, DEST_DEFN ) );
      begin
        STORE_LEVEL := DI( CD_LEVEL, PARENT_TYPE );
      end;
    else
      STORE_LEVEL := DI( CD_LEVEL, DEST_DEFN );
    end if;

    if  DEST_DEFN.TY = DN_OUT_ID  or  DEST_DEFN.TY = DN_IN_OUT_ID  then
      PUT_LINE( tab & "SI" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL )
	& ',' & tab & '-' & DEST_DEFN_STR & "_ofs" );

    elsif  EST_INDIRECT( DEST_DEFN )  then								--| lot 72 : la cellule porte l'ADRESSE
      PUT( tab & "SI" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL ) & ',' & tab );		--| de la donnee (clause d'adresse,
      REGIONS_PATH( DEST_DEFN );										--| renommant) : ecriture a travers
      PUT_LINE( DEST_DEFN_STR & "_disp, 0" );

    else
      PUT( tab & "S" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL ) & ',' & tab );
      if  STORE_LEVEL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEST_DEFN ).TY = DN_PACKAGE_ID  or else  DANS_PAQUETAGE  then
        REGIONS_PATH( DEST_DEFN );
      end if;
      PUT_LINE( DEST_DEFN_STR & "_disp" );

    end if;

  end	STORE;
	-----


		--^^^^^^^^^^^^^^^^^--
  function	  SUBPROGRAM_ORIGIN		( DEFN :TREE )	return TREE
  is		---------------------
		-- LRM 8.5 : un renames de sous-programme ne declare pas un
		-- nouveau corps -- l'appel vise l'ORIGINE.  On suit la chaine
		-- SM_UNIT_DESC = DN_RENAMES_UNIT jusqu'au premier id porteur
		-- d'un vrai corps.  Meme prudence que EXCEPTION_ID_OF : la
		-- representation reelle est a confirmer au dump.
		-- LRM 3.4 : un sous-programme DERIVE (SM_UNIT_DESC =
		-- DN_DERIVED_SUBPROG) est une copie sans corps de l'id parent
		-- (SM_DERIVABLE) ; son appel equivaut a celui du parent, avec
		-- conversions des parametres et du resultat entre type derive et
		-- type parent.  Representation partagee : conversions sans effet,
		-- on appelle le parent.  Sauf changement de representation
		-- (LRM 13.6) : TROU, plutot qu'un code faux en silence.
    RESULT	: TREE	:= DEFN;

		------------------------
    function	CHANGE_DE_REPRESENTATION	( T :TREE )	return BOOLEAN
    is		------------------------
		--| VRAI si le type T (vue pleine, ramenee a sa base) est un
		--| record ou une enumeration DERIVE(E) dont la representation
		--| differe de celle de son parent : clause de record propre, ou
		--| codes de litteraux propres.
      F		: TREE	:= FULL_TYPE_VIEW( T );
      P		: TREE;
      LF, LP	: SEQ_TYPE;
      XF, XP	: TREE;
    begin
      if  F.TY = DN_CONSTRAINED_RECORD  or else  F.TY = DN_ENUMERATION  then
        if  D( SM_BASE_TYPE, F ) /= TREE_VOID  and then  D( SM_BASE_TYPE, F ) /= TREE_NIL  then
	F := FULL_TYPE_VIEW( D( SM_BASE_TYPE, F ) );
        end if;
      end if;
      if  F.TY /= DN_RECORD  and then  F.TY /= DN_ENUMERATION  then
        return FALSE;
      end if;
      P := D( SM_DERIVED, F );
      if  P = TREE_VOID  or else  P = TREE_NIL  then
        return FALSE;
      end if;
      P := FULL_TYPE_VIEW( P );
      if  ( P.TY = DN_CONSTRAINED_RECORD  or else  P.TY = DN_ENUMERATION )
        and then  D( SM_BASE_TYPE, P ) /= TREE_VOID  and then  D( SM_BASE_TYPE, P ) /= TREE_NIL
      then
        P := FULL_TYPE_VIEW( D( SM_BASE_TYPE, P ) );
      end if;
      if  P.TY /= F.TY  then
        return FALSE;
      end if;

      if  F.TY = DN_RECORD  then
        return  D( SM_REPRESENTATION, F ) /= D( SM_REPRESENTATION, P );
      end if;

      LF := LIST( D( SM_LITERAL_S, F ) );
      LP := LIST( D( SM_LITERAL_S, P ) );
      while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LP )  loop
        POP( LF, XF );
        POP( LP, XP );
        if  DI( SM_POS, XF ) /= DI( SM_POS, XP )  then
	return TRUE;
        end if;
      end loop;
      return FALSE;

    end	CHANGE_DE_REPRESENTATION;
	------------------------

		--------------------
    procedure	GARDE_REPRESENTATION	( DERIVE :TREE )
    is		--------------------
		--| Types des parametres et du resultat du sous-programme derive.
      SPEC	: TREE		:= D( SM_SPEC, DERIVE );
      DECL_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, SPEC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      MARQUE	: TREE;
    begin
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, ID );
	if  CHANGE_DE_REPRESENTATION( D( SM_OBJ_TYPE, ID ) )  then
	  TROU( "appel de sous-programme derive avec changement de representation (LRM 13.6)", DERIVE );
	end if;
        end loop;
      end loop;

      if  SPEC.TY = DN_FUNCTION_SPEC  then
        MARQUE := D( AS_NAME, SPEC );
        if  MARQUE.TY = DN_USED_NAME_ID
	and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	and then  CHANGE_DE_REPRESENTATION( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) )
        then
	TROU( "appel de fonction derivee avec changement de representation (LRM 13.6)", DERIVE );
        end if;
      end if;

    end	GARDE_REPRESENTATION;
	--------------------

  begin
    loop
      exit when  RESULT.TY not in CLASS_SUBPROG_NAME;							--| lot 64 : predefini ou litteral renomme (actuel
      declare											--| d'un sous-programme formel) : pas de SM_UNIT_DESC
        UD	: TREE	:= D( SM_UNIT_DESC, RESULT );
      begin
        exit when  UD = TREE_VOID  or else  UD = TREE_NIL
	or else  ( UD.TY /= DN_RENAMES_UNIT  and then  UD.TY /= DN_DERIVED_SUBPROG );

        if  UD.TY = DN_DERIVED_SUBPROG  then
	GARDE_REPRESENTATION( RESULT );
	RESULT := D( SM_DERIVABLE, UD );								--| le parent (lui-meme derive ou renomme : on boucle)

        else
	declare
	  NAME	: TREE	:= D( AS_NAME, UD );
	begin
	  if  NAME.TY = DN_INDEXED  then								--| tasking E5 : entree d'une famille, T.F (I)
	    NAME := D( AS_NAME, NAME );
	  end if;
	  while  NAME.TY = DN_SELECTED  loop
	    NAME := D( AS_DESIGNATOR, NAME );
	  end loop;
	  exit when  NAME.TY = DN_ATTRIBUTE;							--| lot 67 : actuel attribut (ATTRIBUT_RENOMME)
	  RESULT := D( SM_DEFN, NAME );
	end;
        end if;
      end;
    end loop;
    return  RESULT;

end	SUBPROGRAM_ORIGIN;
	-----------------


		--^^^^^^^^^^^^^^^--
  function	  ORIGINE_EGALITE		( DEFN :TREE )	return TREE
  is		-----------------
		-- LRM 6.7 : le "/=" implicite qui accompagne un "=" declare
		-- par l'utilisateur (SM_UNIT_DESC = DN_IMPLICIT_NOT_EQ) n'a
		-- pas de corps ; il vaut NOT ( "=" ).  Rend l'origine de ce
		-- "=" (SM_EQUAL) ; DEFN inchange dans tout autre cas.  A
		-- l'appelant d'emettre la negation.
    UD	: TREE;

  begin
    if  DEFN.TY not in CLASS_SUBPROG_NAME  then								--| tasking E2 : une entree n'a pas de
      return  DEFN;											--| SM_UNIT_DESC
    end if;
    UD := D( SM_UNIT_DESC, DEFN );
    if  UD /= TREE_VOID  and then  UD /= TREE_NIL  and then  UD.TY = DN_IMPLICIT_NOT_EQ  then
      return  SUBPROGRAM_ORIGIN( D( SM_EQUAL, UD ) );
    end if;
    return  DEFN;

  end	ORIGINE_EGALITE;
	---------------


			--^^^--
  procedure		EXC_POP
  is			-------									-- PILIER 11 : EXC_TOP := EXC_TOP.PREV_CTX
  begin
    PUT_LINE( tab & "LA 0," & tab & "STANDARD.EXCEPTIONS_TOP_CTX_disp" );
    PUT_LINE( tab & "LA , 0" );									-- PREV_CTX (offset 0)
    PUT_LINE( tab & "SA 0," & tab & "STANDARD.EXCEPTIONS_TOP_CTX_disp" );

  end	EXC_POP;
	-------


			--^^^^^^^^^^^^^^^--
  function		  EXCEPTION_ID_OF	( NAME :TREE )	return TREE
  is			-------------------
		-- Descend un nom eventuellement qualifie (DN_SELECTED) jusqu'au
		-- USED_NAME_ID, prend son SM_DEFN, puis suit la chaine des
		-- renommages.  LRM 8.5 : un renames ne declare pas une nouvelle
		-- exception -- l'identite est celle de l'ORIGINE.
		-- REPRESENTATION REELLE (dump exc_ren0, 7/7, contra diana_NODES) :
		-- SM_RENAMES_EXC porte DIRECTEMENT l'EXCEPTION_ID cible, pas le
		-- nom.  On accepte les deux formes -- foi au dump, pas a la
		-- grammaire.
    N		: TREE	:= NAME;
    RESULT	: TREE	:= NAME;
  begin
    loop
      while  N.TY = DN_SELECTED  loop
        N := D( AS_DESIGNATOR, N );
      end loop;

      if	 N.TY = DN_USED_NAME_ID  then  RESULT := D( SM_DEFN, N );
      elsif  N.TY = DN_EXCEPTION_ID  then  RESULT := N;							-- forme constatee : l'ID directement
      else	 exit;										-- nom non modelise : rendre le dernier resolu
      end if;

      N := D( SM_RENAMES_EXC, RESULT );
      exit when  N.TY /= DN_USED_NAME_ID
        and then  N.TY /= DN_SELECTED
        and then  N.TY /= DN_EXCEPTION_ID;								-- vierge/void : pas (plus) un renommage
    end loop;
    return  RESULT;

  end	EXCEPTION_ID_OF;
	---------------


			--^^^^^^^^^^^^^^^^--
  function		  GOTO_LABEL_ENTRY		( LABEL_ID :TREE )  return GOTO_LBL_IDX
  is			--------------------
  begin
    for  I in GOTO_BODY_BASE + 1 .. GOTO_LBL_TOP  loop
      if  GOTO_LABELS( I ).ID = LABEL_ID  then
        return I;
      end if;
    end loop;

    if  GOTO_LBL_TOP = MAX_GOTO_LABELS  then						-- refus bruyant (piege n 53)
      PUT_LINE( "; !!! GOTO_LABEL_ENTRY : table pleine (MAX_GOTO_LABELS)" );
      raise PROGRAM_ERROR;
    end if;

    GOTO_LBL_TOP := GOTO_LBL_TOP + 1;
    GOTO_LABELS( GOTO_LBL_TOP ) := ( ID => LABEL_ID,
			         LBL	=> NEW_LABEL,
			         DEFINED	=> FALSE,
			         LEVEL	=> 0 );
    return GOTO_LBL_TOP;

  end	GOTO_LABEL_ENTRY;
	----------------


			--^^^^^^^^^^^^^^^^^^^--
  procedure		  GOTO_CHECK_BODY_END
  is			-----------------------
  begin
    for  I in GOTO_PEND_BASE + 1 .. GOTO_PEND_TOP  loop
      if  GOTO_PENDING( I ).TARGET /= TREE_VOID  then					-- un goto en avant a ete emis, son raccord
        PUT_LINE( "; !!! GOTO : etiquette jamais emise dans ce corps" );			-- jamais pose : sem le garantit,
        raise PROGRAM_ERROR;							-- ceinture bruyante (piege n 53)
      end if;
    end loop;

  end	GOTO_CHECK_BODY_END;
	-------------------


			--^^^^^--
  function		  TAB50			return STRING
  is			---------

    NTABS		: INTEGER		:= (50 - NATURAL(TEXT_IO.COL) ) / 10;

  begin
    if  NTABS < 0  then  NTABS := 1;  else  NTABS := NTABS + 1;  end if;
    declare
      ESPACEMENT	: STRING( 1.. NATURAL(NTABS) )	:= (others => tab );

    begin
      return ESPACEMENT;
    end;

  end	TAB50;
	-----


			--^--
  function		IMAGE			( I : NATURAL )	return STRING
  is			-----

    STR	:constant STRING	:= NATURAL'IMAGE( I );

  begin
    return STR( STR'FIRST+1 .. STR'LAST );

  end	  IMAGE;
	--=====--


			-------------------
  procedure		NOTER_BLOC_D_ACCEPT	( BLOCK_ID :TREE; PREFIXE :STRING )
  is			-------------------
  begin
    if  NB_BLOCS_D_ACCEPT = MAX_BLOCS_D_ACCEPT  or else  PREFIXE'LENGTH > 96  then
      TROU( "NOTER_BLOC_D_ACCEPT : trop de blocs dans des accept, ou d'accept emboites", BLOCK_ID );
    end if;
    NB_BLOCS_D_ACCEPT := NB_BLOCS_D_ACCEPT + 1;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).BLOCK_ID := BLOCK_ID;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).LONGUEUR := PREFIXE'LENGTH;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).PREFIXE( 1 .. PREFIXE'LENGTH ) := PREFIXE;

  end	NOTER_BLOC_D_ACCEPT;
	-------------------


			----------------------
  procedure		OUBLIER_BLOCS_D_ACCEPT
  is			----------------------
  begin
    NB_BLOCS_D_ACCEPT := 0;

  end	OUBLIER_BLOCS_D_ACCEPT;
	----------------------


			--^^^^^^^^^^^^--
  procedure		  REGIONS_PATH		( ID : TREE; WITH_DOT :BOOLEAN := TRUE )
  is			----------------

    REGION	: TREE		:= D( XD_REGION, ID );
    RGN_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, REGION ) ) );

  begin
    if  EST_STANDARD_PREDEFINI( REGION )  then							--| lot 86 : pas un STANDARD utilisateur
      PUT( "STANDARD." );

    else
      REGIONS_PATH( REGION );

      if  REGION.TY = DN_TYPE_ID
      or else REGION.TY = DN_SUBTYPE_ID
      or else REGION.TY = DN_PRIVATE_TYPE_ID
      or else REGION.TY = DN_L_PRIVATE_TYPE_ID
      then
        PUT( '_' );
      end if;

      if  REGION.TY = DN_BLOCK_LOOP_ID  then								--| tasking E5 : un bloc du corps d'un accept
        for  I in reverse 1 .. NB_BLOCS_D_ACCEPT  loop							--| est dans le namespace du cadre de l'accept
	if  BLOCS_D_ACCEPT( I ).BLOCK_ID = REGION  then
	  PUT( BLOCS_D_ACCEPT( I ).PREFIXE( 1 .. BLOCS_D_ACCEPT( I ).LONGUEUR ) );
	  exit;
	end if;
        end loop;
      end if;

      PUT( RGN_NAME );

      if  REGION.TY = DN_PROCEDURE_ID  or  REGION.TY = DN_FUNCTION_ID  or  REGION.TY = DN_OPERATOR_ID  then
        PUT( '_' & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, REGION ) ) ) );
        if  EST_DECLARATION_D_INSTANCE( ID, REGION )  then
	PUT( "__A" );									--| lot 64 : namespace frere du PRO de l'instance
        end if;

      elsif  REGION.TY = DN_GENERIC_ID  and then
		( D( SM_SPEC, REGION ).TY = DN_PROCEDURE_SPEC  or  D( SM_SPEC, REGION ).TY = DN_FUNCTION_SPEC )
      then
		-- Region = generique de SOUS-PROGRAMME : le namespace physique
		-- est le PRO du corps, au nom etiquete, mais generic_id ne porte
		-- pas CD_LABEL (schema DIANA).  Le label est sur l'AS_SOURCE_NAME
		-- du corps -- pose par CODE_SUBPROGRAM_BODY.  Lien verifie au
		-- dump (MINIG) : XD_BODY, et non SM_BODY (absent du dump).
		-- Les generiques de PACKAGE gardent leur namespace NON etiquete.
        PUT( '_' & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, D( AS_SOURCE_NAME, D( XD_BODY, REGION ) ) ) ) ) );

      end if;
      if  WITH_DOT  then PUT( '.' ); end if;

    end if;

  end	  REGIONS_PATH;
	--============--


			---------------------
  procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE )
  is			---------------------
		--| Lot 65 (LRM 3.9) : le corps d'un generique local n'est pas code (lot 64), mais son point
		--| d'elaboration compte : une instanciation de la meme partie declarative qui le precede leve
		--| PROGRAM_ERROR.  Liste des generiques dont le corps a ete atteint.
  begin
    if  NB_CORPS_NOTES < MAX_CORPS_NOTES  then
      NB_CORPS_NOTES := NB_CORPS_NOTES + 1;
      CORPS_GENERIQUES_NOTES( NB_CORPS_NOTES ) := GENERIC_ID;
    end if;

  end	NOTER_CORPS_GENERIQUE;
	---------------------


			--------------------
  function		CORPS_GENERIQUE_NOTE	( GENERIC_ID :TREE )	return BOOLEAN
  is			--------------------
  begin
    for  K in 1 .. NB_CORPS_NOTES  loop
      if  CORPS_GENERIQUES_NOTES( K ) = GENERIC_ID  then
        return TRUE;
      end if;
    end loop;
    return NB_CORPS_NOTES = MAX_CORPS_NOTES;							--| table pleine : ne pas lever a tort

  end	CORPS_GENERIQUE_NOTE;
	--------------------


			-----------------------
  procedure		NOTER_SOUS_TYPE_ANONYME	( TYPE_SPEC, OBJET :TREE )
  is			-----------------------
		--| Lot 66 (LRM 3.3.1, 3.3.2) : X : T RANGE A .. B -- la contrainte anonyme
		--| est evaluee a l'elaboration de X, ses bornes rangees dans _X__sta
		--| (DECLARATIONS.CODE_VC_NAME).  Le controle de gamme y retrouve le
		--| sous-type par son noeud.  Table pleine : pas de note, pas de controle.
		--| Noeud deja note (A, B : T RANGE ..) : la note passe au dernier objet.
  begin
    for  K in 1 .. NB_ANONYMES  loop
      if  ANONYMES_SPEC( K ) = TYPE_SPEC  then
        ANONYMES_OBJET( K ) := OBJET;
        return;
      end if;
    end loop;
    if  NB_ANONYMES < MAX_ANONYMES  then
      NB_ANONYMES := NB_ANONYMES + 1;
      ANONYMES_SPEC( NB_ANONYMES ) := TYPE_SPEC;
      ANONYMES_OBJET( NB_ANONYMES ) := OBJET;
    end if;

  end	NOTER_SOUS_TYPE_ANONYME;
	-----------------------


			--------------------------
  function		OBJET_DU_SOUS_TYPE_ANONYME	( TYPE_SPEC :TREE )	return TREE
  is			--------------------------
  begin
    for  K in 1 .. NB_ANONYMES  loop
      if  ANONYMES_SPEC( K ) = TYPE_SPEC  then
        return ANONYMES_OBJET( K );
      end if;
    end loop;
    return TREE_VOID;

  end	OBJET_DU_SOUS_TYPE_ANONYME;
	--------------------------


			----------------------
  procedure		NOTER_NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE; NIVEAU :INTEGER )
  is			----------------------
		--| Lot 66 : SUBTYPE S IS T (scalaire, sans contrainte) -- S'FIRST lit le
		--| patron _S, elabore au niveau de la declaration de S, alors que le noeud
		--| de sous-type est celui de T et garde le niveau de T.  subtype_id n'a pas
		--| d'attribut CD_LEVEL : le niveau de S est note ici.
  begin
    if  NB_PARTAGES < MAX_PARTAGES  then
      NB_PARTAGES := NB_PARTAGES + 1;
      PARTAGES_ID( NB_PARTAGES ) := SUBTYPE_ID;
      PARTAGES_NIVEAU( NB_PARTAGES ) := NIVEAU;
    end if;

  end	NOTER_NIVEAU_SOUS_TYPE;
	----------------------


			----------------
  function		NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE )	return INTEGER
  is			----------------
  begin
    for  K in 1 .. NB_PARTAGES  loop
      if  PARTAGES_ID( K ) = SUBTYPE_ID  then
        return PARTAGES_NIVEAU( K );
      end if;
    end loop;
    return -1;

  end	NIVEAU_SOUS_TYPE;
	----------------


			-------------------
  function		EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )	return BOOLEAN
  is			-------------------
		--| Lot 64 : un generique declare dans un corps (sous-programme, tache,
		--| bloc ; au travers de paquetages) n'est instanciable que dans la
		--| compilation qui l'analyse : toutes ses instances y ont leur corps
		--| copie par le frontal (lot 63), son corps partage n'a pas a etre code.
		--| Un generique de paquetage de bibliotheque garde son corps partage
		--| (instanciations depuis d'autres unites).
    REGION	: TREE	:= D( XD_REGION, GENERIC_ID );
  begin
    while  REGION /= TREE_VOID  and then  REGION /= TREE_NIL  loop
      case  REGION.TY  is
      when  DN_PROCEDURE_ID | DN_FUNCTION_ID | DN_OPERATOR_ID | DN_TASK_BODY_ID | DN_BLOCK_LOOP_ID =>
        return TRUE;
      when  DN_PACKAGE_ID =>
        REGION := D( XD_REGION, REGION );
      when  others =>
        return FALSE;										--| generique englobant : corps partage (inchange)
      end case;
    end loop;
    return FALSE;

  end	EST_GENERIQUE_LOCAL;
	-------------------



			-----------------------------
  function		EST_GENERIQUE_DE_BIBLIOTHEQUE	( GENERIC_ID :TREE )	return BOOLEAN
  is			-----------------------------
		--| Lot 68 (temps 2 des generiques) : une unite generique de bibliotheque, hors
		--| runtime (SEQUENTIAL_IO, DIRECT_IO, UNCHECKED_*), est instanciee par copie de son
		--| corps : dans la compilation qui l'analyse, ou chargee de son .BDY par LIB_PHASE
		--| (frontal, GEN_SUBS.NOTER_CORPS_CHARGES).  Son corps partage n'a pas a etre code.
		--| Un generique declare dans un paquetage de bibliotheque garde son corps partage.
		--| Lot 69 : aussi un generique declare dans un paquetage de bibliotheque (TEXT_IO.INTEGER_IO),
		--| et SEQUENTIAL_IO, DIRECT_IO ; restent au modele partage TEXT_IO.ENUMERATION_IO (code
		--| machine sur le GFP, lot 70) et UNCHECKED_*.
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );

    function	EST_STANDARD	( R :TREE ) return BOOLEAN is
    begin
      return  EST_STANDARD_PREDEFINI( R );								--| lot 86
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
      and then  NOM /= "UNCHECKED_CONVERSION"	and then  NOM /= "UNCHECKED_DEALLOCATION";

  end	EST_GENERIQUE_DE_BIBLIOTHEQUE;
	-----------------------------


			--^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function		  EST_DECLARATION_D_INSTANCE	( ID :TREE; REGION :TREE )	return BOOLEAN
  is			------------------------------
		--| Lot 64 : ID est-il declare par SM_DECL_S de l'instance copiee REGION (formels -> actuels) ?
		--| Ces declarations sont elaborees au point d'instanciation, dans le cadre englobant, sous le
		--| namespace <instance>_L<n>__A : pas dans <instance>_L<n>, namespace du PRO de l'instance, ou
		--| fasmg resoudrait la VARzone du VAR sur celle du PRO (definie par son ELB).
    UNIT_DESC	: TREE;
    DECLS		: SEQ_TYPE;
    DECL		: TREE;
    NOMS		: SEQ_TYPE;
    NOM		: TREE;
  begin
    if  D( XD_BODY, REGION ).TY /= DN_SUBPROGRAM_BODY  then
      return FALSE;
    end if;
    UNIT_DESC := D( SM_UNIT_DESC, REGION );
    if  UNIT_DESC.TY /= DN_INSTANTIATION  then
      return FALSE;
    end if;
    DECLS := LIST( D( SM_DECL_S, UNIT_DESC ) );
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_CONSTANT_DECL  or else  DECL.TY = DN_VARIABLE_DECL  then
        NOMS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( NOMS )  loop
	POP( NOMS, NOM );
	if  NOM = ID  then
	  return TRUE;
	end if;
        end loop;
      elsif  D( AS_SOURCE_NAME, DECL ) = ID  then
        return TRUE;
      end if;
    end loop;
    return FALSE;

  end	  EST_DECLARATION_D_INSTANCE;
	--------------------------


			--^^^^^^^^^^^^^^^^--
  function		  LETTERED_SUBNAME			( SUB_NAME : STRING )	return STRING
  is			--------------------
  begin
    if  SUB_NAME( SUB_NAME'FIRST ) = '"'  then
      if SUB_NAME = """>="""  then return "_GE_";
      elsif SUB_NAME = """>"""  then return "_GT_";
      elsif SUB_NAME = """<="""  then return "_LE_";
      elsif SUB_NAME = """<"""  then return "_LT_";
      elsif SUB_NAME = """+"""  then return "_PLUS_";
      elsif SUB_NAME = """-"""  then return "_MINUS_";
      elsif SUB_NAME = """&"""  then return "_CONC_";
      elsif SUB_NAME = """="""   then return "_EQ_";
      elsif SUB_NAME = """AND"""  then return "_AND_";
      elsif SUB_NAME = """OR"""   then return "_OR_";
      elsif SUB_NAME = """XOR"""  then return "_XOR_";
      elsif SUB_NAME = """NOT"""  then return "_NOT_";
      elsif SUB_NAME = """*"""    then return "_MUL_";
      elsif SUB_NAME = """/"""    then return "_DIV_";
      elsif SUB_NAME = """**"""   then return "_POW_";
      elsif SUB_NAME = """MOD"""  then return "_MOD_";
      elsif SUB_NAME = """REM"""  then return "_REM_";
      elsif SUB_NAME = """ABS"""  then return "_ABS_";
      end if;
      PUT_LINE( "'; LETTERED_SUBNAME : operateur non mappe " & SUB_NAME );
      raise  PROGRAM_ERROR;					-- n 96 : plus JAMAIS de guillemets en sortie	 end if;
      return  SUB_NAME;
    else
      return  SUB_NAME;
    end if;

  end	  LETTERED_SUBNAME;
	--================--


		--^^^^^^^^^^^^--
  function	LAST_OF_SELECTED	( NAME_ID :TREE )	return TREE
  is		----------------
    TEMP_NAME	: TREE	:= NAME_ID;

  begin
    while  TEMP_NAME.TY = DN_SELECTED  loop
      TEMP_NAME := D( AS_DESIGNATOR, TEMP_NAME );
    end loop;
    return  TEMP_NAME;

  end	LAST_OF_SELECTED;
	----------------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  EXIT_UNLINK_MNEMONIC	( HEADER :TREE )	return STRING
  is			------------------------
		-- Chantier co-pile (n 109/147/163) : mnemonique de l'epilogue d'un
		-- frame de sous-programme (ret_lbl des corps, wrappers d'instanciation).
		-- UNLINKR rend la co-pile (r14 := r13) : procedures, fonctions a
		-- resultat scalaire / access / record -- le resultat est COPIE chez
		-- l'appelant avant l'epilogue.  UNLINK garde : fonctions a resultat
		-- TABLEAU (CODE_RETURN copie le data_ptr, PAS les donnees : contrat
		-- d'evasion, gardien STRRET_TEST) et toute sorte non prouvee sure
		-- (formel generique en corps partage, vue privee non percee) :
		-- le comportement historique est toujours le repli.
    RESULT_TS	: TREE;
  begin
    if  HEADER = TREE_VOID  or else  HEADER.TY /= DN_FUNCTION_SPEC  then
      return "UNLINKR";										-- procedure : rien n'evade
    end if;

    RESULT_TS := D( SM_TYPE_SPEC, D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, HEADER ) ) ) );
    if  RESULT_TS = TREE_VOID  or else  RESULT_TS = TREE_NIL  then
      return "UNLINK";										-- non prouvable : garder
    end if;
    RESULT_TS := FULL_TYPE_VIEW( RESULT_TS );

    if  EST_RECORD_DYNAMIQUE( RESULT_TS )  then							-- option B, etape 3 : l'appele alloue le
      return "UNLINK";										-- resultat sur SA co-pile (contrat d'evasion)
    end if;

    if  RESULT_TS.TY in CLASS_SCALAR
    or else  EST_ACCES( RESULT_TS )
    or else  RESULT_TS.TY = DN_RECORD
    or else  RESULT_TS.TY = DN_CONSTRAINED_RECORD
    then
      return "UNLINKR";
    else
      return "UNLINK";										-- DN_ARRAY / DN_CONSTRAINED_ARRAY / autre : contrat d'evasion
    end if;

  end	EXIT_UNLINK_MNEMONIC;
	--------------------


		--^^^^^^^^^^^^^^^^^^^^^--
  function	  CONTIENT_DISCRIMINANT	( EXP :TREE )	return BOOLEAN
  is		-------------------------
	-- Parcours des formes d'expression d'une borne de contrainte de composant.
	-- Forme non prevue : FALSE (le composant reste statique ; le chemin
	-- historique levera bruyamment au site de lecture si c'etait faux).
    SEQ		: SEQ_TYPE;
    E		: TREE;
  begin
    if  EXP = TREE_VOID  then
      return  FALSE;
    end if;

    case  EXP.TY  is
    when DN_USED_OBJECT_ID		=> return  D( SM_DEFN, EXP ).TY = DN_DISCRIMINANT_ID;
    when DN_PARENTHESIZED
       | DN_QUALIFIED
       | DN_CONVERSION		=> return  CONTIENT_DISCRIMINANT( D( AS_EXP, EXP ) );
    when DN_RANGE			=> return  CONTIENT_DISCRIMINANT( D( AS_EXP1, EXP ) )
					   or else  CONTIENT_DISCRIMINANT( D( AS_EXP2, EXP ) );
    when DN_FUNCTION_CALL		=>
      SEQ := LIST( D( SM_NORMALIZED_PARAM_S, EXP ) );
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, E );
        if  CONTIENT_DISCRIMINANT( E )  then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    when others			=> return  FALSE;
    end case;

  end	CONTIENT_DISCRIMINANT;
	---------------------


		--^^^^^^^^^^^^^^^^^--
  function	  TYPE_DU_COMPOSANT	( COMP_ID :TREE )	return TREE
  is		-----------------
	-- Lot Booch A9 (LRM 7.4.1) : le sous-type d'un composant, tel que la
	-- representation de l'article doit le voir.  Un composant d'un type PRIVE
	-- dont la vue complete est un tableau contraint (C : P.MAP, MAP prive)
	-- est range comme ce tableau : memes bornes, meme patron _MAP.  Tout
	-- autre sous-type est rendu tel quel.
    T		: TREE	:= D( SM_OBJ_TYPE, COMP_ID );
    V		: TREE;
  begin
    if  T.TY = DN_PRIVATE  or else  T.TY = DN_L_PRIVATE  then
      V := FULL_TYPE_VIEW( T );
      if  V.TY = DN_CONSTRAINED_ARRAY  then
        return  V;
      end if;
    end if;
    return  T;
  end	TYPE_DU_COMPOSANT;
	-----------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )	return BOOLEAN
  is		----------------------
	-- Composant tableau dont les bornes, NON statiques, ne dependent d'aucun
	-- discriminant : evaluees UNE fois a l'elaboration du sous-type nomme ou
	-- du type record (bloc info _<comp>__type).  Marque posee par
	-- CODE_RECORD_DECL : CD_ALIGNMENT( sous-type ) = 2.  Traite comme un
	-- composant dynamique de l'option B (descripteur dans l'objet).
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := TYPE_DU_COMPOSANT( COMP_ID );								--| lot Booch A9
    return  T.TY = DN_CONSTRAINED_ARRAY  and then  MARQUE_ALIGNEMENT( T ) = 2;
  end	EST_COMPOSANT_REGULIER;
	----------------------


		--^^^^^^^^^^^^^^^^^--
  function	  MARQUE_ALIGNEMENT	( T :TREE )	return INTEGER
  is		-----------------
	-- CD_ALIGNMENT sert de MARQUE a l'expanseur (inutilise sinon) : 1 =
	-- contrainte de discriminants elaboree, 2 = composant regulier.  Jamais
	-- pose sur certains noeuds : valeur vierge (pas un entier) -> -1.
    V		: TREE	:= D( CD_ALIGNMENT, T );
  begin
    if  V.PT = HI  and then  V.NOTY = DN_NUM_VAL  then
      return  DI( CD_ALIGNMENT, T );
    end if;
    return  -1;
  end	MARQUE_ALIGNEMENT;
	-----------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		---------------------------
  begin
    return  EST_COMPOSANT_DISCR( COMP_ID )  or else  EST_COMPOSANT_REGULIER( COMP_ID );
  end	EST_COMPOSANT_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^--
  function	  BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return BOOLEAN
  is		----------------
	-- Lot 34 (LRM 3.7, 3.6.1) : composant tableau dependant d'un discriminant
	-- (C : T (F .. D)) -- une borne qui ne reference PAS de discriminant est evaluee
	-- UNE fois, a l'elaboration du type record, et rangee dans <record>.__BF_C
	-- (__BL_C pour la borne haute) ; un litteral reste re-emis.
    T		: TREE;
    IDX_S	: SEQ_TYPE;
    IDX		: TREE;
    RNG		: TREE;
    EXP		: TREE;
  begin
    if  not EST_COMPOSANT_DISCR( COMP_ID )  then
      return  FALSE;
    end if;
    T := D( SM_OBJ_TYPE, COMP_ID );
    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    for  J  in  1 .. K  loop									--| lot 55 : dimension K
      POP( IDX_S, IDX );
    end loop;
    RNG := D( SM_RANGE, VUE_COMPLETE( IDX ) );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return  FALSE;
    end if;
    if  IS_LAST  then  EXP := D( AS_EXP2, RNG );  else  EXP := D( AS_EXP1, RNG );  end if;
    return  EXP.TY /= DN_NUMERIC_LITERAL  and then  not CONTIENT_DISCRIMINANT( EXP );

  end	BORNE_ELABOREE;
	--------------


		--^^^^^^^^^^^^^^^^^^--
  function	  NOM_BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return STRING
  is		------------------
	-- Lot 55 : cellule de la borne elaboree au type -- __BF_C / __BL_C pour la
	-- dimension 1 (noms du lot 34), __BF<K>_C / __BL<K>_C au-dela.
    C		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
    KS		:constant STRING	:= INTEGER'IMAGE( K );
  begin
    if  K = 1  and then  IS_LAST  then
      return  "__BL_" & C;
    elsif  K = 1  then
      return  "__BF_" & C;
    elsif  IS_LAST  then
      return  "__BL" & KS( 2 .. KS'LAST ) & '_' & C;
    end if;
    return  "__BF" & KS( 2 .. KS'LAST ) & '_' & C;
  end	NOM_BORNE_ELABOREE;
	------------------


		--^^^^^^^^^--
  function	  DESC_DIMS	( COMP_ID :TREE )	return NATURAL
  is		---------
	-- Lot 55 : nombre de dimensions du sous-type tableau d'un composant dynamique.
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_DU_COMPOSANT( COMP_ID ) ) );			--| lot Booch A9
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return  N;
  end	DESC_DIMS;
	---------

		--^^^^^^^^--
  function	  DESC_FST	( K, N :NATURAL )	return NATURAL
  is		--------
	-- Lot 55 : descripteur a N dimensions = patron d'un type tableau a N dimensions
	-- (SIZ | COMP_SIZ | FST_N | LST_N | SIZ_(N-1) | FST_(N-1) | LST_(N-1) | ... |
	-- SIZ_1 | FST_1 | LST_1) suivi de OFS ; 8 + 12 N octets (20 pour N = 1).
  begin
    if  K = N  then
      return  DESC_FST_1;
    end if;
    return  16 + 12 * ( N - 1 - K ) + 4;
  end	DESC_FST;
	--------

		--^^^^^^^^--
  function	  DESC_LST	( K, N :NATURAL )	return NATURAL
  is		--------
  begin
    return  DESC_FST( K, N ) + 4;
  end	DESC_LST;
	--------

		--^^^^^^^^^^--
  function	  DESC_SIZ_K	( K, N :NATURAL )	return NATURAL
  is		----------
	-- Lot 55 : taille (bits) d'une tranche de la dimension K < N.
  begin
    return  16 + 12 * ( N - 1 - K );
  end	DESC_SIZ_K;
	----------

		--^^^^^^^^^^--
  function	  DESC_OFS_N	( N :NATURAL )	return NATURAL
  is		----------
  begin
    return  DESC_OFS + 12 * ( N - 1 );
  end	DESC_OFS_N;
	----------

		--^^^^^^^^^^^^^--
  function	  DESC_TAILLE_N	( N :NATURAL )	return NATURAL
  is		-------------
  begin
    return  DESC_TAILLE + 12 * ( N - 1 );
  end	DESC_TAILLE_N;
	-------------




		--^^^^^^^^^^^^^--
  function	  DISCR_ELABORE	( COMP_ID, EXP :TREE )	return BOOLEAN
  is		---------------
	-- Lot 34 (LRM 3.7) : expression de la contrainte de discriminants d'un composant
	-- record dynamique (C : R (D, F)) qui ne reference pas de discriminant : evaluee
	-- UNE fois a l'elaboration du type englobant, rangee dans <record>.__DC_C_<discr>.
  begin
    return  COMP_ID.TY = DN_COMPONENT_ID
      and then  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ).TY = DN_CONSTRAINED_RECORD
      and then  MARQUE_ALIGNEMENT( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) ) /= 1
      and then  EXP.TY /= DN_NUMERIC_LITERAL
      and then  not CONTIENT_DISCRIMINANT( EXP );

  end	DISCR_ELABORE;
	-------------


		--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_RECORD_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		--------------------------------
	-- Lot 31 : composant dont le sous-type est un record DYNAMIQUE (option B) CONTRAINT
	-- (C : T (D), C : T (1)) : descripteur OFS | TAILLE dans la partie statique de
	-- l'englobant, objet composant auto-relatif a objet + OFS (zone dynamique).
	-- Lot 32 : aussi le composant NON contraint (C : R, discriminants par defaut) --
	-- MUTABLE : place de taille maximale, __MUTABLE = 1 dans l'objet composant.
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    return  ( T.TY = DN_CONSTRAINED_RECORD  or else  T.TY = DN_RECORD )
      and then  EST_RECORD_DYNAMIQUE( T );

  end	EST_COMPOSANT_RECORD_DYNAMIQUE;
	------------------------------


		--^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_DISCR	( COMP_ID :TREE )	return BOOLEAN
  is		-------------------
	-- Composant de sous-type tableau dont une borne d'indice (SM_RANGE des
	-- sous-types d'indice, la ou CODE_EXP butait) reference un discriminant.
    T		: TREE;
    IDX_S	: SEQ_TYPE;
    IDX		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;

    T := D( SM_OBJ_TYPE, COMP_ID );
    if  T.TY /= DN_CONSTRAINED_ARRAY  then
      return  FALSE;
    end if;

    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      if  ( IDX.TY = DN_INTEGER  or else  IDX.TY = DN_ENUMERATION )
      and then  CONTIENT_DISCRIMINANT( D( SM_RANGE, VUE_COMPLETE( IDX ) ) )
      then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;

  end	EST_COMPOSANT_DISCR;
	-------------------


		--^^^^^^^^^^^^^^^^^^^^--
  function	  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )	return BOOLEAN
  is		------------------------
    R		: TREE		:= REC_TYPE;

		------------------
    function	COMP_LIST_DYNAMIQUE	( CL :TREE )	return BOOLEAN
    is		------------------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
        return  FALSE;
      end if;

      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY /= DN_NULL_COMP_DECL  then
	ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  if  EST_COMPOSANT_DYNAMIQUE( ID )  or else  EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
	    return  TRUE;
	  end if;
	end loop;
        end if;
      end loop;

      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
        VAR_S := LIST( D( AS_VARIANT_S, VP ) );
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
	if  VAR_E.TY = DN_VARIANT  and then  COMP_LIST_DYNAMIQUE( D( AS_COMP_LIST, VAR_E ) )  then
	  return  TRUE;
	end if;
        end loop;
      end if;
      return  FALSE;

    end	COMP_LIST_DYNAMIQUE;
	------------------

  begin
    R := FULL_TYPE_VIEW( R );
    if  R.TY = DN_CONSTRAINED_RECORD  then
      R := FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end if;
    if  R.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    return  COMP_LIST_DYNAMIQUE( D( SM_COMP_LIST, R ) );

  end	EST_RECORD_DYNAMIQUE;
	--------------------


		--^^^^^^^^^^^^^^^^^--
  procedure	  DESC_VERS_DONNEES	( COMP_ID :TREE )
  is		---------------------
	-- @desc = objet + COMP ; donnees = objet + [@desc + OFS]
	--	  = @desc + [@desc + OFS] - COMP		(aucune reevaluation du prefixe)
  begin
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_OFS_N( DESC_DIMS( COMP_ID ) ) ) );	--| lot 55
    PUT_LINE( tab & "ADD" );
    PUT( tab & "LI" & tab );
    REGIONS_PATH( COMP_ID );
    PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
    PUT_LINE( tab & "SUB" );

  end	DESC_VERS_DONNEES;
	-----------------


		--^^^^^^^^^^^^^^^^^^^--
  procedure	  DESC_REC_VERS_OBJET	( COMP_ID :TREE )
  is		---------------------
	-- Lot 31 : @desc = objet + COMP ; objet composant = objet + [@desc + OFS]
	--        = @desc + [@desc + OFS] - COMP
  begin
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_REC_OFS ) );
    PUT_LINE( tab & "ADD" );
    PUT( tab & "LI" & tab );
    REGIONS_PATH( COMP_ID );
    PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
    PUT_LINE( tab & "SUB" );

  end	DESC_REC_VERS_OBJET;
	-------------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_SELECTION_DYNAMIQUE	( NAME :TREE )	return BOOLEAN
  is		---------------------------
  begin
    return  NAME /= TREE_VOID
	and then  NAME.TY = DN_SELECTED
	and then  EST_COMPOSANT_DYNAMIQUE( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );

  end	EST_SELECTION_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  A_DISCRIMINANTS_PAR_DEFAUT	( REC_TYPE :TREE )	return BOOLEAN
  is		-----------------------------
	-- RM83 3.7.1 : tous les discriminants ont un defaut, ou aucun ; on regarde
	-- le premier.
    R		: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID		: TREE;
  begin
    if  R.TY = DN_CONSTRAINED_RECORD  then
      R := FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end if;
    if  R.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    DECL_S := LIST( D( SM_DISCRIMINANT_S, R ) );
    if  IS_EMPTY( DECL_S )  then
      return  FALSE;
    end if;
    POP( DECL_S, DECL );
    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
    POP( ID_S, ID );
    return  D( SM_INIT_EXP, ID ) /= TREE_VOID  and then  D( SM_INIT_EXP, ID ) /= TREE_NIL;

  end	A_DISCRIMINANTS_PAR_DEFAUT;
	--------------------------


		--^^^^^^^^^^^^^^^^^--
  procedure	  POSER_REC_COURANT	( LVL :LEVEL_NUM; NOM :STRING )
  is		---------------------
  begin
    REC_COURANT_NOM( 1 .. NOM'LENGTH ) := NOM;
    REC_COURANT_LEN := NOM'LENGTH;
    REC_COURANT_LVL := LVL;

  end	POSER_REC_COURANT;
	-----------------


		--^^^^^^^^^^^^^^^--
  procedure	  OTER_REC_COURANT
  is		-------------------
  begin
    REC_COURANT_LEN := 0;

  end	OTER_REC_COURANT;
	----------------


			--=============================================================--
			--  ENTIERS EXACTS (lot 42) : chiffres de base 10 000, C(1)     --
			--  poids faible, chiffres au-dela de LONG toujours nuls.       --
			--=============================================================--

		--^^^^^^^^^^^^^^--
	package body	ENTIERS_EXACTS
	is	--------------

		---
    function	NUL		return ENTIER_EXACT
    is		---
      R		: ENTIER_EXACT;
    begin
      R.NEGATIF := FALSE;
      R.LONG := 0;
      for  I in R.C'RANGE  loop
        R.C( I ) := 0;
      end loop;
      return R;
    end	NUL;

		-------------
    function	COMPARER_ABS	( A, B :ENTIER_EXACT )	return INTEGER				--| -1, 0, 1 sur |A| et |B|
    is		-------------
    begin
      if  A.LONG /= B.LONG  then
        if  A.LONG < B.LONG  then  return -1;  else  return 1;  end if;
      end if;
      for  I in reverse 1 .. A.LONG  loop
        if  A.C( I ) /= B.C( I )  then
	if  A.C( I ) < B.C( I )  then  return -1;  else  return 1;  end if;
        end if;
      end loop;
      return 0;
    end	COMPARER_ABS;

		----------
    procedure	NORMALISER	( E :in out ENTIER_EXACT )						--| retire les chiffres de tete nuls ; zero non signe
    is		----------
    begin
      while  E.LONG > 0  and then  E.C( E.LONG ) = 0  loop
        E.LONG := E.LONG - 1;
      end loop;
      if  E.LONG = 0  then
        E.NEGATIF := FALSE;
      end if;
    end	NORMALISER;

		--------------
    function	DIFFERENCE_ABS	( A, B :ENTIER_EXACT )	return ENTIER_EXACT			--| |A| - |B|, avec |A| >= |B|
    is		--------------
      R		: ENTIER_EXACT	:= NUL;
      EMPRUNT	: INTEGER		:= 0;
      V		: INTEGER;
    begin
      for  I in 1 .. A.LONG  loop
        V := A.C( I ) - B.C( I ) - EMPRUNT;
        if  V < 0  then
	V := V + BASE;  EMPRUNT := 1;
        else
	EMPRUNT := 0;
        end if;
        R.C( I ) := V;
      end loop;
      R.LONG := A.LONG;
      NORMALISER( R );
      return R;
    end	DIFFERENCE_ABS;

		-------------
    function	PRODUIT_PETIT	( A :ENTIER_EXACT; K :INTEGER )	return ENTIER_EXACT		--| |A| * K, 0 <= K < BASE
    is		-------------
      R		: ENTIER_EXACT	:= NUL;
      RETENUE	: INTEGER		:= 0;
    begin
      if  K = 0  or else  A.LONG = 0  then
        return R;
      end if;
      for  I in 1 .. A.LONG  loop
        RETENUE := RETENUE + A.C( I ) * K;
        R.C( I ) := RETENUE mod BASE;
        RETENUE := RETENUE / BASE;
      end loop;
      R.LONG := A.LONG;
      if  RETENUE /= 0  then
        if  R.LONG = MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
        R.LONG := R.LONG + 1;
        R.C( R.LONG ) := RETENUE;
      end if;
      return R;
    end	PRODUIT_PETIT;

		-----------
    procedure	DIVISER_ABS	( A, B :ENTIER_EXACT; Q, R :out ENTIER_EXACT )			--| |A| / |B| et |A| rem |B|, B non nul
    is		-----------
      QL, RL	: ENTIER_EXACT	:= NUL;
      BAS, HAUT, MIL	: INTEGER;
    begin
      for  I in reverse 1 .. A.LONG  loop
        if  RL.LONG > 0  then									--| RL := RL * BASE + A.C( I )
	if  RL.LONG = MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
	for  J in reverse 1 .. RL.LONG  loop
	  RL.C( J + 1 ) := RL.C( J );
	end loop;
	RL.LONG := RL.LONG + 1;
        else
	RL.LONG := 1;
        end if;
        RL.C( 1 ) := A.C( I );
        NORMALISER( RL );

        BAS := 0;  HAUT := BASE - 1;							--| plus grand chiffre K : |B| * K <= RL
        while  BAS < HAUT  loop
	MIL := ( BAS + HAUT + 1 ) / 2;
	if  COMPARER_ABS( PRODUIT_PETIT( B, MIL ), RL ) <= 0  then
	  BAS := MIL;
	else
	  HAUT := MIL - 1;
	end if;
        end loop;
        if  BAS > 0  then
	RL := DIFFERENCE_ABS( RL, PRODUIT_PETIT( B, BAS ) );
        end if;
        QL.C( I ) := BAS;
      end loop;
      QL.LONG := A.LONG;
      NORMALISER( QL );
      Q := QL;
      R := RL;
    end	DIVISER_ABS;

		----------
    function	AVEC_SIGNE	( E :ENTIER_EXACT; NEGATIF :BOOLEAN )	return ENTIER_EXACT
    is		----------
      R		: ENTIER_EXACT	:= E;
    begin
      R.NEGATIF := NEGATIF;
      NORMALISER( R );
      return R;
    end	AVEC_SIGNE;

		----
    function	LIRE	( S :STRING )	return ENTIER_EXACT
    is		----
      R		: ENTIER_EXACT	:= NUL;
      NEGATIF	: BOOLEAN		:= FALSE;
      POIDS	: INTEGER		:= 1;
      RANG	: NATURAL		:= 1;
    begin
      for  I in S'RANGE  loop
        if  S( I ) = '-'  then
	NEGATIF := TRUE;
        end if;
      end loop;
      for  I in reverse S'RANGE  loop
        if  S( I ) in '0' .. '9'  then
	if  RANG > MAX_CHIFFRES  then
	  if  S( I ) /= '0'  then  raise TROP_GRAND;  end if;
	else
	  R.C( RANG ) := R.C( RANG ) + ( CHARACTER'POS( S( I ) ) - CHARACTER'POS( '0' ) ) * POIDS;
	  if  POIDS = 1_000  then
	    POIDS := 1;  RANG := RANG + 1;
	  else
	    POIDS := POIDS * 10;
	  end if;
	end if;
        end if;
      end loop;
      R.LONG := RANG;
      if  R.LONG > MAX_CHIFFRES  then
        R.LONG := MAX_CHIFFRES;
      end if;
      return AVEC_SIGNE( R, NEGATIF );
    end	LIRE;

		-----
    function	EXACT	( I :LONG_INTEGER )	return ENTIER_EXACT
    is		-----
      R		: ENTIER_EXACT	:= NUL;
      V		: LONG_INTEGER	:= I;
    begin
      while  V /= 0  loop									--| reste et quotient tronques : LONG_INTEGER'FIRST compris
        R.LONG := R.LONG + 1;
        R.C( R.LONG ) := INTEGER( abs ( V rem LONG_INTEGER( BASE ) ) );
        V := V / LONG_INTEGER( BASE );
      end loop;
      return AVEC_SIGNE( R, I < 0 );
    end	EXACT;

		------------
    function	IMAGE_EXACTE	( E :ENTIER_EXACT )	return STRING
    is		------------
      BUF		: STRING( 1 .. 4 * MAX_CHIFFRES + 1 );
      P		: NATURAL		:= 0;
      V		: INTEGER;
    begin
      if  E.LONG = 0  then
        return "0";
      end if;
      if  E.NEGATIF  then
        P := 1;  BUF( 1 ) := '-';
      end if;
      declare
        IM		:constant STRING	:= INTEGER'IMAGE( E.C( E.LONG ) );
      begin
        BUF( P + 1 .. P + IM'LENGTH - 1 ) := IM( IM'FIRST + 1 .. IM'LAST );
        P := P + IM'LENGTH - 1;
      end;
      for  I in reverse 1 .. E.LONG - 1  loop
        V := E.C( I );
        for  K in reverse 1 .. 4  loop
	BUF( P + K ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + V mod 10 );
	V := V / 10;
        end loop;
        P := P + 4;
      end loop;
      return BUF( 1 .. P );
    end	IMAGE_EXACTE;

		-------
    function	EST_NUL	( E :ENTIER_EXACT )	return BOOLEAN
    is		-------
    begin
      return E.LONG = 0;
    end	EST_NUL;

		----
    function	EGAL	( A, B :ENTIER_EXACT )	return BOOLEAN
    is		----
    begin
      return A.NEGATIF = B.NEGATIF  and then  COMPARER_ABS( A, B ) = 0;
    end	EGAL;

		------
    function	OPPOSE	( A :ENTIER_EXACT )	return ENTIER_EXACT
    is		------
    begin
      return AVEC_SIGNE( A, not A.NEGATIF );
    end	OPPOSE;

		-------
    function	PRODUIT	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		-------
      R		: ENTIER_EXACT	:= NUL;
      RETENUE	: INTEGER;
      V		: INTEGER;
      K		: INTEGER;
    begin
      if  A.LONG = 0  or else  B.LONG = 0  then
        return R;
      end if;
      if  A.LONG + B.LONG - 1 > MAX_CHIFFRES  then
        raise TROP_GRAND;
      end if;
      for  I in 1 .. A.LONG  loop
        RETENUE := 0;
        for  J in 1 .. B.LONG  loop
	V := R.C( I + J - 1 ) + A.C( I ) * B.C( J ) + RETENUE;
	R.C( I + J - 1 ) := V mod BASE;
	RETENUE := V / BASE;
        end loop;
        K := I + B.LONG;
        while  RETENUE /= 0  loop
	if  K > MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
	V := R.C( K ) + RETENUE;
	R.C( K ) := V mod BASE;
	RETENUE := V / BASE;
	K := K + 1;
        end loop;
      end loop;
      R.LONG := A.LONG + B.LONG;
      if  R.LONG > MAX_CHIFFRES  then
        R.LONG := MAX_CHIFFRES;
      end if;
      return AVEC_SIGNE( R, A.NEGATIF /= B.NEGATIF );
    end	PRODUIT;

		--------
    function	QUOTIENT	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		--------
      Q, R		: ENTIER_EXACT;
    begin
      if  B.LONG = 0  then
        raise CONSTRAINT_ERROR;
      end if;
      DIVISER_ABS( A, B, Q, R );
      return AVEC_SIGNE( Q, A.NEGATIF /= B.NEGATIF );
    end	QUOTIENT;

		-----
    function	RESTE	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		-----
      Q, R		: ENTIER_EXACT;
    begin
      if  B.LONG = 0  then
        raise CONSTRAINT_ERROR;
      end if;
      DIVISER_ABS( A, B, Q, R );
      return AVEC_SIGNE( R, A.NEGATIF );
    end	RESTE;

		----
    function	PGCD	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		----
      X		: ENTIER_EXACT	:= AVEC_SIGNE( A, FALSE );
      Y		: ENTIER_EXACT	:= AVEC_SIGNE( B, FALSE );
      T		: ENTIER_EXACT;
    begin
      while  Y.LONG /= 0  loop
        T := RESTE( X, Y );
        X := Y;
        Y := T;
      end loop;
      return X;
    end	PGCD;

		---------
    function	TIENT_MOT	( E :ENTIER_EXACT )	return BOOLEAN						--| lot 8
    is		---------
    begin
      if  E.NEGATIF  then
        return COMPARER_ABS( E, EXACT( MOT_FIRST ) ) <= 0;
      else
        return COMPARER_ABS( E, EXACT( MOT_LAST ) ) <= 0;
      end if;
    end	TIENT_MOT;

		--------
    function	TIENT_64	( E :ENTIER_EXACT )	return BOOLEAN
    is		--------
    begin
      if  E.NEGATIF  then
        return COMPARER_ABS( E, EXACT( LONG_INTEGER'FIRST ) ) <= 0;
      else
        return COMPARER_ABS( E, EXACT( LONG_INTEGER'LAST ) ) <= 0;
      end if;
    end	TIENT_64;

		---------
    function	VALEUR_64	( E :ENTIER_EXACT )	return LONG_INTEGER
    is		---------
      V		: LONG_INTEGER	:= 0;
    begin
      for  I in reverse 1 .. E.LONG  loop							--| cumul negatif : LONG_INTEGER'FIRST compris
        V := V * LONG_INTEGER( BASE ) - LONG_INTEGER( E.C( I ) );
      end loop;
      if  E.NEGATIF  then
        return V;
      else
        return -V;
      end if;
    end	VALEUR_64;

	end	ENTIERS_EXACTS;
	------------------


				-----------------
  procedure			CHOISIR_LE_PROFIL							--| lot 8
  is				-----------------
  begin
    if  not IDL.PROFIL_32  then
      return;											--| P64 : les valeurs initiales
    end if;
    STACK_ELEMENT_SIZE := 4;
    ADDR_SIZE	   := 4;
    INTG_SIZE	   := 4;
    T_ADR		   := 'D';
    T_MOT		   := 'D';
    OFS_INFO	   := "4";
    OFS_IMAGES	   := "12";
    OFS_IMAGES_INFO	   := "16";
    MOT_FIRST	   := - 2 ** 31;
    MOT_LAST	   := 2 ** 31 - 1;
    PUISSANCE_MOT	   := 2 ** 30;

  end	CHOISIR_LE_PROFIL;
	-----------------


				-----------------
  procedure			PRODUIT_DE_TAILLE
  is				-----------------
	--| Lot 8. ( longueur taille -- produit ).  En P64 le produit est fait sur 64 bits et CONTROLE_TAILLE le juge.
	--| En P32 il leverait la faute de la machine, NUMERIC_ERROR, la ou un type trop grand est permis et un objet
	--| trop grand doit STORAGE_ERROR : au-dela d'un mot, le produit est TAILLE_SENTINELLE.
  begin
    if  not IDL.PROFIL_32  then
      PUT_LINE( tab & "MUL" );
      return;
    end if;
    declare
      IMG		:constant STRING	:= NATURAL'IMAGE( NUM_TAILLE );
      NOM		:constant STRING	:= "__PT" & IMG( 2 .. IMG'LAST );
      LVL		:constant STRING	:= IMAGE( CUR_LEVEL ) & ", " & NOM;
    begin
      NUM_TAILLE := NUM_TAILLE + 1;
      PUT_LINE( "VAR " & NOM & "A, D" );
      PUT_LINE( "VAR " & NOM & "B, D" );
      PUT_LINE( tab & "SD" & tab & LVL & 'B' );
      PUT_LINE( tab & "SD" & tab & LVL & 'A' );
      PUT_LINE( tab & "LD" & tab & LVL & 'B' );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BF" & tab & NOM & 'M' );								--| composant vide, ou de taille inconnue (-1)
      PUT_LINE( tab & "LD" & tab & LVL & 'A' );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_MAX_BITS ) );
      PUT_LINE( tab & "LD" & tab & LVL & 'B' );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & NOM & 'G' );
      PUT_LINE( tab & "LD" & tab & LVL & 'A' );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_SENTINELLE ) );						--| dimension precedente deja trop grande
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & NOM & 'M' );
      PUT_LINE( NOM & "G:" );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_SENTINELLE ) );
      PUT_LINE( tab & "BRA" & tab & NOM & 'F' );
      PUT_LINE( NOM & "M:" );
      PUT_LINE( tab & "LD" & tab & LVL & 'A' );
      PUT_LINE( tab & "LD" & tab & LVL & 'B' );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( NOM & "F:" );
    end;
  end	PRODUIT_DE_TAILLE;
	-----------------


				---------------
  procedure			CONTROLE_TAILLE		( EN_BITS :BOOLEAN := TRUE; PATRON :BOOLEAN := FALSE )
  is				---------------
	--| Lot Booch A22. Les tailles (SIZ__ des blocs d'information, DESC_SIZ, __ASIZ : bits ; __TAILLE : octets)
	--| sont rangees sur 32 bits. Valide : -1 (marque d'un type non contraint) et 0 .. TAILLE_MAX. Une taille
	--| hors de la (trop grande, ou negative parce qu'elle derive d'une sentinelle) :
	--|  - valeur ou objet (PATRON = FALSE) : STORAGE_ERROR (LRM 11.1) ;
	--|  - type ou sous-type (PATRON = TRUE) : rien n'est alloue (LRM 3.3.2), on range TAILLE_SENTINELLE, que
	--|    CO_VAR et HEAP_ALLOC refuseront (lots A20, A21) si un objet de ce type est cree.
	--| La valeur au sommet de pile est gardee (ou remplacee par la sentinelle).
	--| Les etiquettes ne prennent pas sur INT_LABEL : la numerotation des sous-programmes de STANDARD est
	--| figee (appel STANDARD. ,INTEGER_IMAGE_L4 dans ATTRIBUTS) et un type de STANDARD passe ici.
  begin
    PUT_LINE( tab & "DUP" );
    if  EN_BITS  then
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_MAX_BITS ) );
    else
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_MAX_OCTETS ) );
    end if;
    PUT_LINE( tab & "CGT" );
    if  not PATRON  then
      PUT_LINE( tab & "BT" & tab & "STANDARD.se_raise_" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "-1" );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.se_raise_" );
    else
      declare
        IMG	:constant STRING	:= NATURAL'IMAGE( NUM_TAILLE );
        HORS	:constant STRING	:= "__TZ" & IMG( 2 .. IMG'LAST ) & 'H';
        BON	:constant STRING	:= "__TZ" & IMG( 2 .. IMG'LAST ) & 'B';
      begin
        NUM_TAILLE := NUM_TAILLE + 1;
        PUT_LINE( tab & "BT" & tab & HORS );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & "-1" );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BF" & tab & BON );
        PUT_LINE( HORS & ':' );
        PUT_LINE( tab & "DROP" );
        PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_SENTINELLE ) );
        PUT_LINE( BON & ':' );
      end;
    end if;
  end	CONTROLE_TAILLE;
	---------------



	-----
end	UTILS;
	-----

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
