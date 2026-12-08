------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with SYSTEM, UNCHECKED_CONVERSION;
with TEXT_IO;
use  TEXT_IO;
with CATALOGUE;										--| LOT 109 : CATALOGUE DE BIBLIOTHEQUE, VU DES SOUS-UNITES
					---
	package body			IDL
is					---

  DEBUG_IDL	: BOOLEAN		:= FALSE;								--| POSITIONNE PAR LE "PRAGMA DEBUG;" (VOIR PRA_WALK)

  CORPS_GENERIQUES_CHARGES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LOT 68 : UNITES .BDY DE GENERIQUES DE BIBLIOTHEQUE, CHARGEES
												--| PAR LIB_PHASE POUR LA COPIE A L'INSTANCIATION (GEN_SUBS)

  package INT_IO	is new INTEGER_IO ( INTEGER );							--| POUR L'IO D'ENTIERS



		--------
  package		PAGE_MAN
  is		--------

    MAX_VPG			: constant PAGE_IDX := PAGE_IDX'LAST;					--| PAGES VIRTUELLES (N° DE PAGES PHYSIQUES)
    subtype VPG_IDX			is PAGE_IDX range 0 .. MAX_VPG;
    subtype VPG_NUM			is VPG_IDX  range 1 .. MAX_VPG;

    MAX_RPG			: constant	:= 16_384;					--| PAGES PHYSIQUES (REELLES)
    type RPG_IDX			is new INTEGER range 0 .. MAX_RPG;					--|
    subtype RPG_NUM			is RPG_IDX     range 1 .. MAX_RPG;

    MAX_AREA			: constant	:= 10;						--| POINTS D'INSERTION
    type AREA_IDX			is new INTEGER range 0 .. MAX_AREA;
    subtype AREA_NUM		is AREA_IDX    range 1 .. MAX_AREA;

    ASSOC_PAGE			: array( VPG_NUM ) of RPG_IDX		:= (others=> 0);			--| TABLE DES N° DE PAGES PHYSIQUES (OU LEUR NEGATIF SI PHYSIQUE FLOTTANTE) ASSOCIEES AUX VIRTUELLES
    CUR_VP			: VPG_NUM;							--| PAGE VIRTUELLE COURANTE
    CUR_RP			: RPG_NUM;							--| PAGE PHYSIQUE COURANTE
    HIGH_VPG			: VPG_IDX;							--| DERNIERE PAGE VIRTUELLE

    procedure CREATE_PAGE_MANAGER	( PAGE_FILE_NAME :STRING );						--| CREATION D'UN FICHIER DE PAGINATION
    procedure OPEN_PAGE_MANAGER	( PAGE_FILE_NAME :STRING );						--| OUVERTURE D'UN FICHIER DE PAGINATION EXISTANT
    function  READ_PAGE		( VP :VPG_NUM )			return RPG_NUM;			--| DONNE LA PAGE PHYSIQUE D'UNE VIRTUELLE
    procedure NEW_BLOCK;										--| FORCERA L ALLOCATION D UN NOUVEAU BLOC
    procedure ALLOC_PAGE		( AR :AREA_IDX; REQUESTED_SIZE :LINE_NBR );
    procedure CLOSE_PAGE_MANAGER;									--| FERMETURE DU FICHIER DE PAGINATION
    procedure DELETE_PAGE_MANAGER;


    type SECTOR		is array( LINE_IDX ) of TREE;							--| TREE DE 0 A 127
    type A_SECTOR		is access SECTOR;

    type RPG_DATA		is record									--| DONNEES GESTION PAGE REELLE
			  VP		: VPG_IDX;						--| PAGE VIRTUELLE ASSOCIEE (0 SI PAS ASSOCIEE)
			  AREA		: AREA_IDX;
			  CHANGED		: BOOLEAN;
			  RECUPERABLE	: BOOLEAN;
			  DATA		: A_SECTOR;
			end record;
    PAG			: array( RPG_NUM ) of RPG_DATA;						--| TABLE DE PAGES REELLES

    type AREA_DATA		is record									--| MARQUE DE POINT D'INSERTION
			  VP		: VPG_IDX;						--| PAGE VIRTUELLE D'INSERTION
			  FREE_LINE	: LINE_NBR;						--| LIGNE D'INSERTION
			end record;

    AREA			: array (AREA_NUM) of AREA_DATA
			:= (others=> (	VP		=> 0,
					FREE_LINE		=> LINE_NBR'LAST				--| INITIALISE AINSI POUR FORCER UNE ALLOC AU DEPART
				   )
			   );

	--------
  end	PAGE_MAN;
	--------
  use PAGE_MAN;



		-------
  package		IDL_MAN
  is		-------

    type ARITIES		is (NULLARY, UNARY, BINARY, TERNARY, ARBITRARY);

    TREE_FALSE		: constant TREE	:= (HI, NOTY => DN_FALSE, ABSS => 0, NSIZ=> 0);
    TREE_TRUE		: constant TREE	:= (HI, NOTY => DN_TRUE,  ABSS => 1, NSIZ=> 0);

    TREE_BINARY_ZERO	: constant TREE	:= (P, TY => NODE_NAME'VAL(0), PG => 0, LN => 0);

    PRAGMA_CONTEXT		: TREE		:= TREE_VOID;

    function  ARITY			( T :TREE )			return ARITIES;
    function  SON_1			( T :TREE )			return TREE;
    procedure SON_1			( T :TREE; V :TREE );
    function  SON_2			( T :TREE )			return TREE;
    procedure SON_2			( T :TREE; V :TREE );
    function  SON_3			( T :TREE )			return TREE;
    procedure SON_3			( T :TREE; V :TREE );

    function  HEAD			( S :SEQ_TYPE )			return TREE;
    function  TAIL			( S :SEQ_TYPE )			return SEQ_TYPE;
    function  INSERT		( S :SEQ_TYPE; T :TREE )		return SEQ_TYPE;
    function  APPEND		( S :SEQ_TYPE; T :TREE )		return SEQ_TYPE;
    function  SINGLETON		( T :TREE )			return SEQ_TYPE;

    procedure LIST			( T :TREE; S :SEQ_TYPE );

    procedure DABS			( RANG :ATTR_NBR; T :TREE; VAL :TREE );					--| ACCES ATTRIBUT PAR RANG
    function  DABS			( RANG :ATTR_NBR; T :TREE )		return TREE;

    function  STORE_TEXT		( S :STRING )			return TREE;			--| REND UN TXTREP
    function  STORE_SYM		( S :STRING )			return TREE;
    function  FIND_SYM		( S :STRING )			return TREE;			--| REND TREE_VOID SI ABSENT

    function  MAKE_SOURCE_POSITION	( T :TREE; COL :SRCCOL_IDX )		return TREE;
    function  GET_SOURCE_LINE		( T :TREE )			return TREE;
    function  GET_SOURCE_COL		( T :TREE )			return SRCCOL_IDX;
    procedure ERROR			( T :TREE; MSG : STRING );
    procedure WARNING		( T :TREE; MSG : STRING );

    function  MAKE			( NN :NODE_NAME; NB_ATTR :ATTR_NBR;
				  AR :AREA_IDX )			return TREE;
    function  MAKE			( NN :NODE_NAME; NB_ATTR: ATTR_NBR )	return TREE;			--| POUR LE LIEU D'INSERTION 1
    function  LAST_BLOCK						return VPG_IDX;			--| DERNIERE PAGE VIRTUELLE
    function  MARQUE_ALLOCATION					return INTEGER;			--| POSITION COURANTE DU LIEU D'INSERTION 1 (PAGE * 129 + LIGNE)

    function  PRINT_NAME		( PG :VPG_IDX; LN :LINE_IDX )		return STRING;
    function  NODE_REP		( T :TREE )			return STRING;

	-------
  end	IDL_MAN;
	-------
  use IDL_MAN;



		-------
  package		IDL_TBL
  is		-------

    MAX_NODE_ATTR		: constant	:= 1024;							--| NOMBRE MAX DE MENTIONS D'ATRIBUTS DANS TOUS LES NOEUDS

    type NODE_SPECIF	is record									--| SPECIF DE NOEUD
			  NS_SIZE		: ATTR_NBR;						--| NOMBRE D'ATTRIBUTS
			  NS_FIRST_A	: INTEGER;
			  NS_ARITY	: ARITIES;						--| ARITE DU NOEUD
			end record;
    type NODE_SPECIF_TABLE	is array (NODE_NAME) of NODE_SPECIF;						--| TABLE DES SPECIFS DE NOEUDS

    type ATTR_SPECIF	is record
			  ATTR		: ATTRIBUTE_NAME;
			  IS_LIST		: BOOLEAN;
			end record;
    type ATTR_ID_TABLE	is array (1 .. MAX_NODE_ATTR) of ATTR_SPECIF;					--| TABLE DE TOUS LES N° D'ATTRIBUTS DE TOUS LES NOEUDS

    type DIANA_TABLE_TYPE	is record
			  TB_LAST_NODE		: INTEGER;
			  TB_LAST_ATTR		: INTEGER;
			  TB_LAST_NODE_ATTR		: INTEGER;
			  TB_N_SPEC		: NODE_SPECIF_TABLE;				--| TABLE DES SPECIFS NOEUD
			  TB_A_SPEC		: ATTR_ID_TABLE;					--| TABLE DES N° DE TOUS LES ATTRIBUTS DE TOUS LES NOUEDS
			end record;

    DIANA_TABLE_AREA	: DIANA_TABLE_TYPE;

    LAST_NODE		: INTEGER			renames DIANA_TABLE_AREA.TB_LAST_NODE;
    LAST_ATTR		: INTEGER			renames DIANA_TABLE_AREA.TB_LAST_ATTR;
    LAST_NODE_ATTR		: INTEGER			renames DIANA_TABLE_AREA.TB_LAST_NODE_ATTR;
    N_SPEC		: NODE_SPECIF_TABLE		renames DIANA_TABLE_AREA.TB_N_SPEC;
    A_SPEC		: ATTR_ID_TABLE		renames DIANA_TABLE_AREA.TB_A_SPEC;

    procedure INIT_SPEC	( SPEC_FILE :STRING );							--| LECTURE DE LA TABLE À PARTIR DU FICHIER SPEC_FILE.TBL
    procedure WRITE_SPEC	( SPEC_FILE :STRING );							--| ECRITURE DE LA TABLE EN BINAIRE DANS LE FICHIER SPEC_FILE.BIN
    procedure READ_SPEC	( SPEC_FILE :STRING );							--| LECTRE DE LA TABLE À PARTIR D'UN FICHIER SPEC_FILE.BIN

	-------
  end	IDL_TBL;
	-------
  use IDL_TBL;

			--------------------------------------------------------
			-- Rangs des attributs pre-calcules : ATTR_RANK( NN )( AN )
			-- est le rang de l'attribut AN dans un noeud NN (0 si absent),
			-- LIST_RANK( NN ) le rang du premier attribut liste (0 si
			-- aucun). Remplace le balayage lineaire de A_SPEC a chaque
			-- acces (D, DABS, LIST) : construit une fois, au premier acces.
			--------------------------------------------------------

  type ATTR_RANKS		is array( ATTRIBUTE_NAME ) of ATTR_NBR;
  ATTR_RANK		: array( NODE_NAME ) of ATTR_RANKS;
  LIST_RANK		: array( NODE_NAME ) of ATTR_NBR;
  ATTR_RANK_READY		: BOOLEAN		:= FALSE;


			---------------
  procedure		BUILD_ATTR_RANK
  is			---------------

    APOS		: INTEGER;
  begin
    for NN in NODE_NAME loop
      for AN in ATTRIBUTE_NAME loop
        ATTR_RANK( NN )( AN ) := 0;
      end loop;
      LIST_RANK( NN ) := 0;
      APOS := N_SPEC( NN ).NS_FIRST_A;
      for I in 1 .. N_SPEC( NN ).NS_SIZE loop								--| MEME PARCOURS QUE L'ANCIEN D
        if ATTR_RANK( NN )( A_SPEC( APOS ).ATTR ) = 0 then						--| PREMIER RANG CONSERVE (COMME LE BALAYAGE)
          ATTR_RANK( NN )( A_SPEC( APOS ).ATTR ) := I;
        end if;
        if A_SPEC( APOS ).IS_LIST and then LIST_RANK( NN ) = 0 then
          LIST_RANK( NN ) := I;
        end if;
        APOS := APOS + 1;
      end loop;
    end loop;
    ATTR_RANK_READY := TRUE;

  end	BUILD_ATTR_RANK;
	---------------


  package body PAGE_MAN		is separate;
  package body IDL_TBL		is separate;
  package body IDL_MAN		is separate;


			--------------------
  procedure		CREATE_IDL_TREE_FILE		( PAGE_FILE_NAME :STRING )
  is			--------------------
  begin

    begin
      READ_SPEC( "diana" );
    exception
      when NAME_ERROR =>										--| OUVERTURE DU FICHIER .TBL
        INIT_SPEC ( "diana" );
        WRITE_SPEC( "diana" );									--| ECRITURE DU .BIN
    end;

    PAGE_MAN.CREATE_PAGE_MANAGER( PAGE_FILE_NAME );
		--|
		--|		INSTALLATION NOEUD RACINE
		--|
    declare
      ROOT	: TREE	:= MAKE( DN_ROOT, NB_ATTR=>5, AR=> 1 );
    begin
      DI( XD_HIGH_PAGE,   ROOT, 1 );									--| xd_high_page : DERNIERE PAGE VIRTUELLE
      D ( XD_SOURCE_LIST, ROOT, TREE_NIL );								--| xd_source_list : LISTE DE SOURCES
      DI( XD_ERR_COUNT,   ROOT, 0 );									--| xd_err_count : NOMBRE D'ERREURS
    end;
		--|
		--|		INSTALLATION LISTE DE HACHAGE
		--|
    declare
      NB		: LINE_IDX	:= LINE_IDX'LAST;
      T		: TREE		:= MAKE( DN_HASH, NB_ATTR=> NB, AR=> 2 );				--| LISTE DE HACHAGE
    begin
      for I in 1 .. LINE_IDX'LAST loop
        DABS( I, T, TREE_NIL );									--| INITIALISER AVEC DES NIL
      end loop;
    end;

  --| IL FAUT QUE CECI SOIT AU DEBUT AU MEME LIEU ET EN MEME PLACE QUE DANS LE GENERATEUR DE TABLE PARSE

    declare
      DUMMY	: TREE;
    begin
      DUMMY := STORE_SYM( """AND""" );
      DUMMY := STORE_SYM( """OR"""  );
      DUMMY := STORE_SYM( """XOR""" );
      DUMMY := STORE_SYM( """="""   );
      DUMMY := STORE_SYM( """/="""  );
      DUMMY := STORE_SYM( """<"""   );
      DUMMY := STORE_SYM( """<="""  );
      DUMMY := STORE_SYM( """>"""   );
      DUMMY := STORE_SYM( """>="""  );
      DUMMY := STORE_SYM( """+"""   );
      DUMMY := STORE_SYM( """-"""   );
      DUMMY := STORE_SYM( """&"""   );
      DUMMY := STORE_SYM( """/"""   );
      DUMMY := STORE_SYM( """*"""   );
      DUMMY := STORE_SYM( """MOD""" );
      DUMMY := STORE_SYM( """REM""" );
      DUMMY := STORE_SYM( """**"""  );
      DUMMY := STORE_SYM( """ABS""" );
      DUMMY := STORE_SYM( """NOT""" );
    end;

  end	CREATE_IDL_TREE_FILE;
	--------------------


			------------------
  procedure		OPEN_IDL_TREE_FILE		( PAGE_FILE_NAME :STRING )
  is			------------------
  begin
    PAGE_MAN.OPEN_PAGE_MANAGER( PAGE_FILE_NAME );
    begin
      READ_SPEC( "diana" );										--| OUVERTURE DU FICHIER .BIN
    exception
      when NAME_ERROR =>	PUT_LINE( "diana.bin FILE MISSING" );
			raise PROGRAM_ERROR;
    end;
  end	OPEN_IDL_TREE_FILE;
	------------------


			-------------------
  procedure		CLOSE_IDL_TREE_FILE
  is			-------------------
  begin
    PAGE_MAN.CLOSE_PAGE_MANAGER;
  end	CLOSE_IDL_TREE_FILE;
	-------------------


			--------------------
  procedure		DELETE_IDL_TREE_FILE
  is
  begin
    PAGE_MAN.DELETE_PAGE_MANAGER;

  end	DELETE_IDL_TREE_FILE;
	--------------------


			----
  function		MAKE		( NN :NODE_NAME )	return TREE
  is			----
  begin
    if IDL_TBL.N_SPEC( NN ).NS_SIZE = 0 then								--| TYPE DE NOEUD SANS ATTRIBUT
      return (P, TY=> NN, PG=> 0, LN=> 0 );								--| TY 0 1 : FORMAT DU NOEUD SANS ATTRIBUT
    else												--| NOEUD AVEC ATTRIBUTS EN NOMBRE NS_SIZE
      return MAKE( NN, N_SPEC( NN ).NS_SIZE, 1 );								--| TYP TAILLE LIGNE
    end if;
  end	MAKE;
	----


			---
  procedure		 D		( AN :ATTRIBUTE_NAME; T :TREE; V :TREE )
  is			---

    RANG		: ATTR_NBR;
    RN		: RPG_IDX;									-- DABS INLINE

  begin
    if  not ATTR_RANK_READY  then BUILD_ATTR_RANK; end if;
    RANG := ATTR_RANK( T.TY )( AN );									--| RANG DE L'ATTRIBUT DANS CE TYPE DE NOEUD (0 : ABSENT)
    if  RANG /= 0  then

--      DABS( RANG, T, V );										--| REMPLIR LE CHAMP
-- DABS INLINE
  if T.PG /= CUR_VP then										--| LA PAGE QUI NOUS INTERESSE N'EST PAS COURANTE
    CUR_VP := T.PG;											--| LA MENTIONNER COMME COURANTE
    RN := ASSOC_PAGE( CUR_VP );									--| SON ASSOCIEE PHYSIQUE EST LA RN
    if RN = 0 then											--| SI HORS MEMOIRE
      CUR_RP := READ_PAGE ( CUR_VP );									--| ASSURER LA PAGE PHYSIQUE
    else												--| NON FLOTTANTE
      CUR_RP := RN;											--| PAGE REELLE COURANTE
    end if;
  end if;

  PAG( CUR_RP ).DATA.all( T.LN + RANG ) := V;								--| ECRIRE
  PAG( CUR_RP ).CHANGED := TRUE;									--| MENTIONNEE CHANGEE (ON Y A ECRIT ! )
--
     return;
    end if;
    PUT_LINE( "; !! PROCEDURE D : PAS D ATTRIBUT " & ATTR_IMAGE( AN ) & " DANS " & NODE_REP( T ) );			--| L'ATTRIBUT N'A PAS ETE TROUVE POUR LE NOEUD
    raise  PROGRAM_ERROR;										--| ERREUR
  end	D;
	---


			---
  function		 D		( AN :ATTRIBUTE_NAME; T :TREE ) return TREE
  is			---

    RANG		: ATTR_NBR;
    RN		: RPG_IDX;		-- DABS INLINE
  begin
    if  not ATTR_RANK_READY  then BUILD_ATTR_RANK; end if;
    RANG := ATTR_RANK( T.TY )( AN );									--| RANG DE L'ATTRIBUT DANS CE TYPE DE NOEUD (0 : ABSENT)
    if  RANG /= 0  then

--      return  DABS( RANG, T );									--| RENDRE LE CHAMP
-- DABS INLINE
  if T.PG /= CUR_VP then										--| LA PAGE DE T N'EST PAS LA COURANTE
    CUR_VP := T.PG;											--| LA MENTIONNER COMME COURANTE
    RN := ASSOC_PAGE( CUR_VP );									--| PAGE REELLE ASSOCIEE : RN
    if RN = 0 then											--| SI HORS MEMOIRE
      CUR_RP := READ_PAGE( CUR_VP );									--| ASSURER LA PAGE PHYSIQUE
    else												--| NON FLOTTANTE
      CUR_RP := RN;											--| PAGE REELLE COURANTE
    end if;
  end if;
  return PAG( CUR_RP ).DATA.all( T.LN + RANG );								--| LIRE
--
    end if;
    PUT_LINE( "; !! FUNCTION D : PAS D ATTRIBUT " & ATTR_IMAGE( AN ) & " DANS " & NODE_REP( T ) );			--| L'ATTRIBUT N'A PAS ETE TROUVE POUR LE NOEUD
    raise  PROGRAM_ERROR;										--| ERREUR

  end	 D;
	---


			----------
  function		 A_ATTRIBUT	( AN :ATTRIBUTE_NAME; T :TREE ) return BOOLEAN
  is			----------								--| LOT 95 : GARDES DU FRONTAL APRES ERREUR
  begin
    if  T.PT /= P  then
      return  FALSE;
    end if;
    if  not ATTR_RANK_READY  then BUILD_ATTR_RANK; end if;
    return  ATTR_RANK( T.TY )( AN ) /= 0;
  end	 A_ATTRIBUT;
	----------

			--
  procedure		DB		( AN :ATTRIBUTE_NAME; T :TREE; V :BOOLEAN )
  is			--

    VAL		: TREE		:= TREE_FALSE;							--| VALEUR ARBRE À PLACER (INITIALISEE À FAUX)
  begin
    if V then
      VAL := TREE_TRUE;										--| SI VALEUR VRAI À PLACER, CHANGER VAL À VALEUR VRAIE
    end if;
    D( AN, T, VAL );										--| PLACER VAL DANS L'ATTRIBUT
  end	DB;
	--

			--
  function		DB		( AN :ATTRIBUTE_NAME; T :TREE ) return BOOLEAN
  is			--
    A	: TREE	:= D( AN, T );
  begin
    if A = TREE_TRUE then return TRUE;
    elsif A = TREE_FALSE then return FALSE;
    else
      PUT_LINE( "; !! L ATTRIBUT " & ATTR_IMAGE( AN ) & " DU NOEUD " & NODE_REP( T ) & " N EST PAS UN BOOLEEN");
      raise PROGRAM_ERROR;
    end if;
  end	DB;
	--


			--
  procedure		DI		( AN :ATTRIBUTE_NAME; T :TREE; V :INTEGER )
  is			--

    VAL_POS		: POSITIVE_SHORT;
    COMPLEMENT_DEUX		: ATTR_NBR;

  begin
    if  INTEGER( abs( V ) ) <=  INTEGER( POSITIVE_SHORT'LAST )  then
      if  V < 0  then
        VAL_POS := POSITIVE_SHORT( abs( V+1 ) ); COMPLEMENT_DEUX := 1;
      else
        VAL_POS := POSITIVE_SHORT( V ); COMPLEMENT_DEUX := 0;
      end if;
      D( AN, T, (HI, NOTY=> DN_NUM_VAL, ABSS=> VAL_POS, NSIZ=> COMPLEMENT_DEUX) );

    else
			------------------
			INTEGER_OVER_SHORT:
      declare
        type DOUBLET	is array( 1..2 ) of SHORT;							-- 1 doublet par TREE
        function TO_TREE	is new UNCHECKED_CONVERSION( DOUBLET, TREE );
        NB_UDIGITS		:constant		:= 3;							-- 3 UDIGITS base 10_000 suffisent pour INTEGER 32 bits (5 pour 64 bits)
        NB_DOUBLETS		: ATTR_NBR	:= (NB_UDIGITS+1)/2;					-- 2 doublets de 16 bits
        NUM_VAL		: TREE		:= MAKE( DN_NUM_VAL, NB_DOUBLETS );
        ENTETE		: TREE		:= DABS( 0, NUM_VAL );
        Q			: INTEGER		:= V;
        R			: INTEGER;
        DD		: DOUBLET;
      begin
        if  V < 0  then Q := - Q; ENTETE.ABSS := 1; DABS( 0, NUM_VAL, ENTETE ); end if;
        for  N in 1 .. NB_DOUBLETS  loop
	DD( 1 ) := SHORT( Q mod 10_000 );
	Q := Q / 10_000;
	DD( 2 ) := SHORT( Q mod 10_000 );
	Q := Q / 10_000;
	DABS( N, NUM_VAL, TO_TREE( DD ) );
        end loop;
        D( AN, T, NUM_VAL );

      end INTEGER_OVER_SHORT;
	------------------
    end if;

  end	DI;
	--


			--
  function		DI		( AN :ATTRIBUTE_NAME; T :TREE) return INTEGER
  is			--

    ATTR		: TREE		:= D( AN, T );

  begin
    if  ATTR.PT = HI  and then  ATTR.NOTY = DN_NUM_VAL  then
      if  ATTR.NSIZ = 0  then
        return  INTEGER( ATTR.ABSS );
      elsif  ATTR.NSIZ = 1  then
        return  INTEGER( -ATTR.ABSS - 1 );
      end if;

    elsif  ATTR.PT = P  and then  ATTR.TY = DN_NUM_VAL  then
      return  INTEGER'VALUE( PRINT_NUM( ATTR ) );
    end if;

    PUT_LINE( "!! L ATTRIBUT " & ATTR_IMAGE( AN ) & " DU NOEUD " & NODE_REP( T ) & " N EST PAS UN ENTIER");
    raise PROGRAM_ERROR;

  end	DI;
	--


			----
  function		LIST		( T :TREE )	return SEQ_TYPE
  is			----

    RANG		: ATTR_NBR;
  begin
    if  not ATTR_RANK_READY  then BUILD_ATTR_RANK; end if;
    RANG := LIST_RANK( T.TY );										--| RANG DU PREMIER ATTRIBUT LISTE (0 : AUCUN)
    if  RANG /= 0  then
      return  (FIRST=> DABS ( RANG, T ) , NEXT=> TREE_NIL );
    end if;

    PUT_LINE( "!! IL N Y A PAS DE LISTE ASSOCIEE AU NOEUD " & NODE_REP( T ) );
    raise PROGRAM_ERROR;

  end	LIST;
	----


			--------
  function		IS_EMPTY		( S :SEQ_TYPE )	return BOOLEAN
  is			--------
  begin
    return S.FIRST = TREE_NIL  or  S.FIRST = TREE_VOID  or  S.FIRST = TREE_VIRGIN;

  end	IS_EMPTY;
	--------


			---
  procedure		POP		( S :in out SEQ_TYPE; T :out TREE )
  is			---
  begin
    T := HEAD( S );
    S := TAIL( S );

  end	POP;
	---

			----------
  function		PRINT_NAME	( T :TREE ) return STRING					--| POUR TXTREP OR SYMBOL_REP
  is			----------

    TR		: TREE	:= T;
  begin
    if TR.TY = DN_SYMBOL_REP then									--| POUR UN SYMBOL_REP
      TR := DABS( 1, TR );										--| PRENDRE LE TXTREP CORRRESPONDANT
    end if;

   if TR.TY = DN_TXTREP then										--| SI CE N'EST PAS UN TXTREP
    declare
      TXT_HDR		: TREE		:= DABS( 0, TR );						--| PRENDRE L'ENTETE DU BLOC DE CHAINE
      use SYSTEM;
      START		: LINE_IDX	:= TR.LN+1;						--| EMPLACEMENT DU PREMIER TREE COMPRENANT LE NOM
      NB_TREES		: LINE_IDX	:= LINE_IDX( TXT_HDR.NSIZ );					--| NOMBRE DE TREES COMPRENANT LE NOM
      NB_CARS		: NATURAL		:= NATURAL( NB_TREES )
					   *(TREE'SIZE+STORAGE_UNIT-1)/STORAGE_UNIT;
      type SUITE_TREES	is array( START .. START-1+NB_TREES ) of TREE;
      subtype CHN		is STRING( 1 .. NB_CARS );
      function TO_CHN	is new UNCHECKED_CONVERSION( SUITE_TREES, CHN );
      THE_CHN		: CHN;
    begin
      THE_CHN := TO_CHN( SUITE_TREES( PAG( CUR_RP ).DATA.all( START..START-1+NB_TREES ) ) );
      return THE_CHN( 2..1+NATURAL( CHARACTER'POS( THE_CHN( 1 ) ) ) );
    end;
    end if;

    PUT_LINE( "; PAS UN TXTREP/NUM_VAL PAS DE CHAINE ! " & NODE_NAME'IMAGE( TR.TY ) );				--| CHAINE PAS DE NOM
    raise PROGRAM_ERROR;

  end	PRINT_NAME;
	----------


			---------
  function		PRINT_NUM		( T :TREE ) return STRING					--| POUR DN_NUMVAL
  is			---------
  begin

    if  T.PT = HI  then										--| VALEUR COURTE 16 BITS
      if  T.NOTY /= DN_NUM_VAL  then									--| SI CE N'EST PAS UN NUMVAL
        PUT_LINE( "; IDL.PRINT_NUM : LE HI N EST PAS UN DN_NUM_VAL ("& NODE_NAME'IMAGE( T.NOTY ) & " PAS DE CHAINE !" );--| CHAINE PAS DE NOM
        raise PROGRAM_ERROR;
      end if;

      if  T.NSIZ = 1  then										--| VALEUR NEGATIVE
        return POSITIVE_SHORT'IMAGE( -T.ABSS - 1 );
      else											--| VALEUR POSITIVE
        return POSITIVE_SHORT'IMAGE( T.ABSS );
      end if;

    elsif  T.PT = P then

      if  T.TY = DN_REAL_VAL  then
        return  PRINT_NUM( D( XD_NUMER, T ) ) & '/' & PRINT_NUM( D( XD_DENOM, T ) );
      end if;

      if  T.TY /= DN_NUM_VAL  then									--| SI CE N'EST PAS UN NUMVAL
        PUT_LINE( "; IDL.PRINT_NUM : LE HI N EST PAS UN DN_NUM_VAL ("& NODE_NAME'IMAGE( T.TY ) & " PAS DE CHAINE !" );  --| CHAINE PAS DE NOM
        raise PROGRAM_ERROR;
      end if;

      declare											--| UN VRAI DN_NUM_VAL
        ENTETE		: TREE		:= DABS( 0, T );						--| ENTETE CONTENANT LE NOMBRE DE DIGITS
        type DOUBLET	is array( 1..2 ) of SHORT;
        subtype QUAD_DIG_STR  is STRING( 1 .. 4 );
        ID		: ATTR_NBR	:= 1;
        function TO_DOUBLET	is new UNCHECKED_CONVERSION( TREE, DOUBLET );

        function TO_QUAD_DIGITS	( S :SHORT )	return STRING
        is
	IMAG	:constant STRING	:= SHORT'IMAGE( S );
	COMPL	: NATURAL := 4 - (IMAG'LENGTH - 1);
        begin
	return STRING'(1 .. COMPL=>'0') & IMAG( IMAG'FIRST+1 .. IMAG'LAST );
        end;

		----------------
        function	RECURSE_DOUBLETS		return STRING
        is
	DD	: DOUBLET		:= TO_DOUBLET( DABS( ID, T ) );
	DD2	: SHORT		:= DD(2) mod 10_000;
	DD1	: SHORT		:= DD(1) mod 10_000;
	STR2	:constant STRING	:= TO_QUAD_DIGITS( DD2 );
	STR1	:constant STRING	:= TO_QUAD_DIGITS( DD1 );
        begin
	if  ID = ENTETE.NSIZ  then
	  if  DD2 = 0  then
	    return STR1( STR1'FIRST .. STR1'LAST );
	  else
	    return STR2( STR2'FIRST .. STR2'LAST ) & STR1( STR1'FIRST .. STR1'LAST );
	  end if;
	else
	  ID := ID + 1;
	  return RECURSE_DOUBLETS & STR2( STR2'FIRST .. STR2'LAST ) & STR1( STR1'FIRST .. STR1'LAST );
	end if;
        end	RECURSE_DOUBLETS;
		----------------

      begin
        if  ENTETE.ABSS = 1  then									--| ABSS 1 POUR NB NEGATIF
	return '-' & RECURSE_DOUBLETS;								--| CHIFFRE NEGATIF
        else
	return RECURSE_DOUBLETS;
        end if;
      end;
    end if;

    PUT_LINE( "IDL.PRINT_NUM T.PT INCORRECT ???" );
    raise PROGRAM_ERROR;

  end	PRINT_NUM;
	---------


			----------
  function		NODE_IMAGE	( NN :NODE_NAME ) return STRING
  is			----------
  begin
    return NODE_NAME'IMAGE( NN );

  end	NODE_IMAGE;
	----------


		----------
  function	ATTR_IMAGE	( AN :ATTRIBUTE_NAME ) return STRING
  is		----------
  begin
    return ATTRIBUTE_NAME'IMAGE( AN );

  end	ATTR_IMAGE;
	----------


  use PRINT_NOD;
  package body PRINT_NOD is separate;


		--------------
  function	GET_LIB_PREFIX		return STRING						--| UTILISEE PAR LIB_PHASE ET WRITE_LIB
  is		--------------
  begin
    return LIB_PATH( 1 .. LIB_PATH_LENGTH );

  end	GET_LIB_PREFIX;
	--------------


		----------------------
  function	DECLS_EXIGENT_UN_CORPS	( DECL_S :TREE )		return BOOLEAN
  is		----------------------
		--| LOT 111 (DE GEN_SUBS.EXIGE_UN_CORPS, LOTS 70 ET 99) : UNE SUITE DE DECLARATIONS DEMANDE UN CORPS SI ELLE
		--| DECLARE UN SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN SOUS-PROGRAMME GENERIQUE, OU UN
		--| PAQUETAGE, GENERIQUE OU NON, QUI EN DEMANDE UN (LRM 7.1)
    RESTE	: SEQ_TYPE;
    DECL	: TREE;
  begin
    if  DECL_S.TY /= DN_DECL_S  then
      return FALSE;
    end if;
    RESTE := LIST( DECL_S );
    while  not IS_EMPTY( RESTE )  loop
      POP( RESTE, DECL );
      case DECL.TY is
      when DN_SUBPROG_ENTRY_DECL =>
        if  D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT  then
	  return TRUE;
        end if;
      when DN_TASK_DECL =>
        return TRUE;
      when DN_GENERIC_DECL =>									--| LOT 99 : PAQUETAGE GENERIQUE
        if  D( AS_HEADER, DECL ).TY /= DN_PACKAGE_SPEC						--| SANS CORPS EXIGE (bc3205f)
	  or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
	  or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) )
        then
	  return TRUE;
        end if;
      when DN_PACKAGE_DECL =>
        if  D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT
	  and then  D( AS_HEADER, DECL ).TY = DN_PACKAGE_SPEC
	  and then  ( DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
		      or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) ) )
        then
	  return TRUE;
        end if;
      when others =>
        null;
      end case;
    end loop;
    return FALSE;

  end	DECLS_EXIGENT_UN_CORPS;
	----------------------


		--------------
  function	NOM_DE_FICHIER		( NOM :STRING )		return STRING
  is		--------------
		--| LOT 76 : UN NOM DE FICHIER LINUX NE DEPASSE PAS 255 OCTETS.  UN NOM (D'UNITE, OU CHEMIN
		--| P-S1-S2 D'UNE SOUS-UNITE) DE PLUS DE 240 CARACTERES EST REDUIT A SES 234 PREMIERS, UN '~'
		--| (ABSENT DES IDENTIFICATEURS) ET 5 CHIFFRES DE BASE 32 D'UN HACHAGE DU NOM ENTIER : 240
		--| CARACTERES, PLUS L'EXTENSION (11 AU PLUS : .X86_64LFAS).  IDEMPOTENTE.  PRODUITS SOUS 2**31 :
		--| MEME RESULTAT AVEC GNAT ET TLALOC
    CHIFFRES		:constant STRING( 1 .. 32 )	:= "0123456789ABCDEFGHIJKLMNOPQRSTUV";
    H			: INTEGER			:= 0;
    SUFFIXE		: STRING( 1 .. 5 );
  begin
    if  NOM'LENGTH <= 240  then
      return NOM;
    end if;
    for  I in NOM'RANGE  loop
      H := ( H * 33 + CHARACTER'POS( NOM( I ) ) ) mod 33_554_393;
    end loop;
    for  I in reverse SUFFIXE'RANGE  loop
      SUFFIXE( I ) := CHIFFRES( H mod 32 + 1 );
      H := H / 32;
    end loop;
    return NOM( NOM'FIRST .. NOM'FIRST + 233 ) & '~' & SUFFIXE;

  end	NOM_DE_FICHIER;
	--------------


			--^^^^^^^^^^^^^--
  function		ANONYMOUS_NAME_AT	( T :TREE; CUSTOM_PREFIX :STRING := "" )	return STRING
  is			-----------------

    SPOS		: TREE		:= D( LX_SRCPOS, T );
    IML		:constant STRING	:= INTEGER'IMAGE( DI( XD_NUMBER, GET_SOURCE_LINE( SPOS ) ) );
    IMC		:constant STRING	:= SRCCOL_IDX'IMAGE( GET_SOURCE_COL( SPOS ) );

  begin
    if  CUSTOM_PREFIX = ""  then
      return  "ANON_" & IML( 2 .. IML'LENGTH ) & '_' & IMC( 2 .. IMC'LENGTH );
    else
      return  CUSTOM_PREFIX & '_' & IML( 2 .. IML'LENGTH ) & '_' & IMC( 2 .. IMC'LENGTH );
    end if;
  end	ANONYMOUS_NAME_AT;
	-----------------


		----------
  procedure	DEBUG_STOP is begin null; end;

		---------
  procedure	PAR_PHASE		( PATH_TEXTE, NOM_TEXTE, LIB_PATH :STRING ) is separate;

		---------
  procedure	SRC_PHASE		is separate;

		---------
  procedure	LIB_PHASE		is separate;

		---------
  procedure	SEM_PHASE		is separate;

		---------
  procedure	ERR_PHASE		( ACCES_TEXTE :STRING ) is separate;

		---------
  procedure	WRITE_LIB		is separate;

		------------
  procedure	PRETTY_DIANA	( OPTION :CHARACTER := 'U' ) is separate;


	---
end	IDL;
	---

--	1	2	3	4	5	6	7	8	9	0	1
------------------------------------------------------------------------------------------------------------------------
