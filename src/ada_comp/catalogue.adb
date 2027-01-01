------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with TEXT_IO;
use  TEXT_IO;
					---------
package body				CATALOGUE
is					---------

  type CHAINE		is access STRING;

  type MAILLON;
  type LISTE		is access MAILLON;
  type MAILLON		is record									--| DEPENDANCE, SOUCHE, PARENTE, OU NOM EN COURS
			  UNITE		: CHAINE;							--| DEPENDANCE EN ATTENTE : FICHIER DE L'UNITE DEPENDANTE (NUL TANT QUE NON CLOSE)
			  FICHIER		: CHAINE;							--| FICHIER DESIGNE (PARENTE : SON CHEMIN)
			  EMPREINTE	: CHAINE;							--| DEPENDANCE : EMPREINTE VUE A LA COMPILATION
			  SUIVANT		: LISTE;
			  RESERVE		: LISTE;							--| LOT A1 : CHAINE DE TOUS LES MAILLONS DE L'IMAGE
			end record;

  type VERDICT_T		is ( INCONNU, EN_VISITE, BON, MAUVAIS );					--| VALIDITE CALCULEE D'UNE ENTREE

  type ENTREE_T;
  type ENTREE		is access ENTREE_T;
  type ENTREE_T		is record									--| UNE UNITE DE LA BIBLIOTHEQUE
			  FICHIER		: CHAINE;							--| LIGNE U
			  NOM		: CHAINE;							--| LIGNE N
			  GENRE		: CHAINE;							--| LIGNE G
			  SOURCE		: CHAINE;							--| LIGNE F
			  EMP_SOURCE	: CHAINE;							--| LIGNE H
			  EMP_UNITE	: CHAINE;							--| LIGNE E
			  ORDRE		: NATURAL		:= 0;					--| LIGNE T
			  ETAT		: CHAINE;							--| LIGNE A
			  DEPENDANCES	: LISTE;							--| LIGNES D
			  SOUCHES		: LISTE;							--| LIGNES S
			  EXIGE_UN_CORPS	: BOOLEAN		:= FALSE;					--| LIGNE X C
			  VERDICT		: VERDICT_T	:= INCONNU;				--| CALCULE, JAMAIS ECRIT
			  CAUSE		: CHAINE;							--| D'UN VERDICT MAUVAIS
			  VISITEE		: BOOLEAN		:= FALSE;					--| PARCOURS DE FERMETURE_A_JOUR
			  LOCALE		: BOOLEAN		:= TRUE;					--| LOT 112 : DE LA BIBLIOTHEQUE COURANTE, SINON D'UNE PARENTE
			  BIBLIO		: CHAINE;							--| REPERTOIRE DE SA BIBLIOTHEQUE, POUR LIRE SES FICHIERS
			  PREFIXE		: CHAINE;							--| LE MEME VU DU REPERTOIRE COURANT, POUR UN INCLUDE ("" SI LOCALE)
			  SUIVANTE	: ENTREE;
			  RESERVE		: ENTREE;							--| LOT A1 : CHAINE DE TOUTES LES ENTREES DE L'IMAGE
			end record;

  MODULE_1		:constant INTEGER	:= 33_554_393;						--| DEUX NOMBRES PREMIERS SOUS 2**25 : LES PRODUITS
  MODULE_2		:constant INTEGER	:= 33_554_383;						--| RESTENT SOUS 2**31 (MEME CALCUL PAR GNAT ET TLALOC)
  DEPART_1		:constant INTEGER	:= 5381;
  DEPART_2		:constant INTEGER	:= 1;
  LARGEUR_MAXIMALE		:constant NATURAL	:= 40;							--| COLONNE DES FICHIERS DANS LISTER
  NOM_DU_REPERTOIRE		:constant STRING	:= "ADA__LIB/";						--| LOT 112 : SOUS LE REPERTOIRE DU PROJET D'UNE PARENTE

  CHEMIN			: CHAINE;									--| REPERTOIRE DE LA BIBLIOTHEQUE COURANTE
  PREMIERE		: ENTREE;									--| LES ENTREES, DANS L'ORDRE DU FICHIER
  DERNIERE		: ENTREE;
  DERNIERE_LOCALE		: ENTREE;									--| LOT 112 : LES ENTREES LOCALES PRECEDENT CELLES DES PARENTES
  PARENTES		: LISTE;									--| LIGNES L DU CATALOGUE COURANT, DANS L'ORDRE DE RECHERCHE
  ATTENTE			: LISTE;									--| DEPENDANCES NOTEES PAR LIB_PHASE
  EN_COURS		: LISTE;									--| UNITES DE LA COMPILATION EN COURS
  INCLUSIONS		: LISTE;									--| RESULTAT DE ORDONNER
  DERNIER_ORDRE		: NATURAL		:= 0;							--| PLUS GRANDE ESTAMPILLE DU CATALOGUE
  SOURCE_EN_COURS		: CHAINE;
  HACHAGE_1		: INTEGER		:= DEPART_1;						--| EMPREINTE DU SOURCE
  HACHAGE_2		: INTEGER		:= DEPART_2;
  LIGNES_VIDES		: NATURAL		:= 0;							--| LIGNES VIDES LUES, PAS ENCORE HACHEES
  UNITE_1			: INTEGER		:= DEPART_1;						--| EMPREINTE D'UNE UNITE
  UNITE_2			: INTEGER		:= DEPART_2;
  SORTIE			: FILE_TYPE;								--| LOT 114 : LE CATALOGUE EN COURS D'ECRITURE (ECRIRE, SOURCES)

		--| LOT A1. LE TAS D'UN PROGRAMME TLALOC NE REND RIEN (UNCHECKED_DEALLOCATION NE LIBERE PAS) ET LE
		--| PILOTE RELIT LE CATALOGUE A CHAQUE ORDRE : UNE SESSION LONGUE SUR UN GROS CATALOGUE EPUISAIT
		--| LE TAS (1 002 LOAD : STORAGE_ERROR AU 470E). L'IMAGE DU CATALOGUE EST DONC TENUE DANS DES
		--| ARTICLES REPRIS D'UNE LECTURE A L'AUTRE :
		--|  - CHAQUE MAILLON ET CHAQUE ENTREE ALLOUES POUR L'IMAGE SONT CHAINES PAR LEUR CHAMP RESERVE ;
		--|    OUVRIR REMET LE CURSEUR LIBRE_x EN TETE DE CHAINE, ET x_NEUF REND L'ARTICLE SUIVANT DE LA
		--|    CHAINE, REMIS A SES VALEURS INITIALES, AVANT D'EN ALLOUER UN ;
		--|  - TOUT CE QUI EST PRIS ENTRE DEUX OUVRIR MEURT DONC AU SECOND. UNE LISTE QUI DOIT LUI SURVIVRE
		--|    (SOURCES : VERIFIES, CONSTRUCTION) SE CONSTRUIT PAR AVEC( ..., DURABLE => TRUE ) ;
		--|  - LES CHAINES NE SONT JAMAIS MODIFIEES UNE FOIS COPIEES : COPIE REND LA MEME POUR UN MEME
		--|    TEXTE (TABLE DE HACHAGE), ET RELIRE LE MEME CATALOGUE N'ALLOUE PLUS RIEN.

  RESERVE_M		: LISTE;									--| TOUS LES MAILLONS DE L'IMAGE
  LIBRE_M			: LISTE;									--| LE PROCHAIN A REPRENDRE ; NUL : EN ALLOUER UN
  RESERVE_E		: ENTREE;									--| DE MEME POUR LES ENTREES
  LIBRE_E			: ENTREE;

  NOMBRE_DE_CASES		:constant INTEGER	:= 4093;							--| PREMIER ; 4093 * 31 + 255 TIENT DANS UN ENTIER
  type CELLULE_T;
  type CELLULE		is access CELLULE_T;
  type CELLULE_T		is record									--| UNE CHAINE DEJA COPIEE
			  TEXTE		: CHAINE;
			  SUIVANTE	: CELLULE;
			end record;
  type TABLE_T		is array( 0 .. NOMBRE_DE_CASES - 1 ) of CELLULE;
  TABLE_DES_CHAINES	: TABLE_T;


			-----
  function		COPIE		( S :STRING )		return CHAINE
  is			-----
    H	: INTEGER		:= 0;									--| LOT A1 : UNE SEULE COPIE PAR TEXTE
    C	: CELLULE;
    R	: CHAINE;
  begin
    for  I in S'RANGE  loop
      H := ( H * 31 + CHARACTER'POS( S( I ) ) ) mod NOMBRE_DE_CASES;
    end loop;
    C := TABLE_DES_CHAINES( H );
    while  C /= null  loop
      if  C.TEXTE.all = S  then
        return C.TEXTE;
      end if;
      C := C.SUIVANTE;
    end loop;
    R := new STRING( 1 .. S'LENGTH );								--| BORNES RAMENEES A 1
    R.all := S;
    C := new CELLULE_T;
    C.TEXTE    := R;
    C.SUIVANTE := TABLE_DES_CHAINES( H );
    TABLE_DES_CHAINES( H ) := C;
    return R;

  end	COPIE;
	-----


			------------
  function		MAILLON_NEUF				return LISTE
  is			------------
    M	: LISTE		:= LIBRE_M;								--| LOT A1 : UN MAILLON DE L'IMAGE, CHAMPS NULS
  begin
    if  M = null  then
      M := new MAILLON;
      M.RESERVE := RESERVE_M;
      RESERVE_M := M;
    else
      LIBRE_M     := M.RESERVE;
      M.UNITE     := null;
      M.FICHIER   := null;
      M.EMPREINTE := null;
      M.SUIVANT   := null;
    end if;
    return M;

  end	MAILLON_NEUF;
	------------


			-------------
  function		ENTREE_VIERGE				return ENTREE
  is			-------------
    E	: ENTREE		:= LIBRE_E;								--| LOT A1 : UNE ENTREE DE L'IMAGE, DANS L'ETAT OU LA REND NEW
  begin
    if  E = null  then
      E := new ENTREE_T;
      E.RESERVE := RESERVE_E;
      RESERVE_E := E;
    else
      LIBRE_E          := E.RESERVE;
      E.FICHIER        := null;
      E.NOM            := null;
      E.GENRE          := null;
      E.SOURCE         := null;
      E.EMP_SOURCE     := null;
      E.EMP_UNITE      := null;
      E.ORDRE          := 0;
      E.ETAT           := null;
      E.DEPENDANCES    := null;
      E.SOUCHES        := null;
      E.EXIGE_UN_CORPS := FALSE;
      E.VERDICT        := INCONNU;
      E.CAUSE          := null;
      E.VISITEE        := FALSE;
      E.LOCALE         := TRUE;
      E.BIBLIO         := null;
      E.PREFIXE        := null;
      E.SUIVANTE       := null;
    end if;
    return E;

  end	ENTREE_VIERGE;
	-------------


			-----
  function		IMAGE		( N :INTEGER )		return STRING
  is			-----
    S	:constant STRING	:= INTEGER'IMAGE( N );
  begin
    if  N >= 0  then
      return S( S'FIRST + 1 .. S'LAST );
    end if;
    return S;

  end	IMAGE;
	-----


			----------
  function		MAJUSCULES	( S :STRING )		return STRING
  is			----------
    R	: STRING( 1 .. S'LENGTH )	:= S;
  begin
    for  I in R'RANGE  loop
      if  R( I ) in 'a' .. 'z'  then
        R( I ) := CHARACTER'VAL( CHARACTER'POS( R( I ) ) - 32 );
      end if;
    end loop;
    return R;

  end	MAJUSCULES;
	----------


			-------
  function		BASE_32		( N :INTEGER )		return STRING
  is			-------
    CHIFFRES	:constant STRING( 1 .. 32 )	:= "0123456789ABCDEFGHIJKLMNOPQRSTUV";
    R		: STRING( 1 .. 5 );
    V		: INTEGER			:= N;
  begin
    for  I in reverse R'RANGE  loop
      R( I ) := CHIFFRES( V mod 32 + 1 );
      V := V / 32;
    end loop;
    return R;

  end	BASE_32;
	-------


			--------------
  function		SANS_EXTENSION	( FICHIER :STRING )			return STRING
  is			--------------
    K	: INTEGER		:= FICHIER'LAST;								--| P.DCL -> P ; P-S.SUB -> P-S
  begin
    while  K >= FICHIER'FIRST  and then  FICHIER( K ) /= '.'  loop
      K := K - 1;
    end loop;
    if  K < FICHIER'FIRST  then
      return FICHIER;
    end if;
    return FICHIER( FICHIER'FIRST .. K - 1 );

  end	SANS_EXTENSION;
	--------------


			----
  function		AVEC		( L :LISTE; FICHIER, EMPREINTE :STRING;
				  DURABLE :BOOLEAN := FALSE )		return LISTE
  is			----
    NEUF	: LISTE;											--| L AUGMENTEE D'UN MAILLON EN QUEUE
    M	: LISTE		:= L;
  begin
    if  DURABLE  then										--| LOT A1 : LA LISTE SURVIT AU PROCHAIN OUVRIR
      NEUF := new MAILLON;
    else
      NEUF := MAILLON_NEUF;
    end if;
    NEUF.FICHIER   := COPIE( FICHIER );
    NEUF.EMPREINTE := COPIE( EMPREINTE );
    if  L = null  then
      return NEUF;
    end if;
    while  M.SUIVANT /= null  loop
      M := M.SUIVANT;
    end loop;
    M.SUIVANT := NEUF;
    return L;

  end	AVEC;
	----


			--------
  function		CONTIENT		( L :LISTE; FICHIER :STRING )		return BOOLEAN
  is			--------
    M	: LISTE		:= L;
  begin
    while  M /= null  loop
      if  M.FICHIER.all = FICHIER  then
        return TRUE;
      end if;
      M := M.SUIVANT;
    end loop;
    return FALSE;

  end	CONTIENT;
	--------


			--------
  function		CHERCHER		( FICHIER :STRING )			return ENTREE
  is			--------
    E	: ENTREE		:= PREMIERE;								--| LA PREMIERE DANS L'ORDRE DE RECHERCHE : COURANTE, PUIS PARENTES
  begin
    while  E /= null  loop
      if  E.FICHIER.all = FICHIER  then
        return E;
      end if;
      E := E.SUIVANTE;
    end loop;
    return null;

  end	CHERCHER;
	--------


			---------------
  function		CHERCHER_LOCALE	( FICHIER :STRING )			return ENTREE
  is			---------------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E /= null  and then  E.LOCALE  then								--| LES LOCALES SONT EN TETE
      return E;
    end if;
    return null;

  end	CHERCHER_LOCALE;
	---------------


			------------
  function		ENTREE_NEUVE	( FICHIER :STRING; LOCALE :BOOLEAN := TRUE )	return ENTREE
  is			------------
    E	: ENTREE		:= ENTREE_VIERGE;								--| CHAMPS VIDES ; LOCALE : APRES LA DERNIERE LOCALE,
  begin												--| SINON EN QUEUE
    E.FICHIER    := COPIE( FICHIER );
    E.NOM        := COPIE( "" );
    E.GENRE      := COPIE( "" );
    E.SOURCE     := COPIE( "" );
    E.EMP_SOURCE := COPIE( "" );
    E.EMP_UNITE  := COPIE( "" );
    E.ETAT       := COPIE( "J" );
    E.CAUSE      := COPIE( "" );
    E.LOCALE     := LOCALE;
    E.BIBLIO     := CHEMIN;
    E.PREFIXE    := COPIE( "" );
    if  LOCALE  then
      if  DERNIERE_LOCALE = null  then
        E.SUIVANTE := PREMIERE;
        PREMIERE   := E;
      else
        E.SUIVANTE := DERNIERE_LOCALE.SUIVANTE;
        DERNIERE_LOCALE.SUIVANTE := E;
      end if;
      if  E.SUIVANTE = null  then
        DERNIERE := E;
      end if;
      DERNIERE_LOCALE := E;
    else
      if  PREMIERE = null  then
        PREMIERE := E;
      else
        DERNIERE.SUIVANTE := E;
      end if;
      DERNIERE := E;
    end if;
    return E;

  end	ENTREE_NEUVE;
	------------


			--------------
  procedure		RETIRER_ENTREE	( FICHIER :STRING )
  is			--------------
    E		: ENTREE		:= PREMIERE;							--| UNE ENTREE LOCALE SEULEMENT
    PRECEDENTE	: ENTREE;
  begin
    while  E /= null  and then  E.LOCALE  loop
      if  E.FICHIER.all = FICHIER  then
        if  PRECEDENTE = null  then
	PREMIERE := E.SUIVANTE;
        else
	PRECEDENTE.SUIVANTE := E.SUIVANTE;
        end if;
        if  DERNIERE = E  then
	DERNIERE := PRECEDENTE;
        end if;
        if  DERNIERE_LOCALE = E  then
	DERNIERE_LOCALE := PRECEDENTE;
        end if;
        return;
      end if;
      PRECEDENTE := E;
      E := E.SUIVANTE;
    end loop;

  end	RETIRER_ENTREE;
	--------------


			----------------
  procedure		OUBLIER_VERDICTS
  is			----------------
    E	: ENTREE		:= PREMIERE;								--| A CHAQUE CHANGEMENT DU CATALOGUE EN MEMOIRE
  begin
    while  E /= null  loop
      E.VERDICT := INCONNU;
      E := E.SUIVANTE;
    end loop;

  end	OUBLIER_VERDICTS;
	----------------


			-------
  procedure		EVALUER		( E :ENTREE )
  is			-------
    M	: LISTE		:= E.DEPENDANCES;								--| LA REGLE DE VALIDITE ; POSE E.VERDICT ET E.CAUSE
    D	: ENTREE;
  begin
    E.VERDICT := EN_VISITE;										--| GARDE CONTRE UN CYCLE DE DEPENDANCES
    while  M /= null  loop
      D := CHERCHER( M.FICHIER.all );
      if  CONTIENT( EN_COURS, M.FICHIER.all )  then
        E.VERDICT := MAUVAIS;
        E.CAUSE   := COPIE( M.FICHIER.all & " IS BEING RECOMPILED" );
        return;
      elsif  D = null  then
        E.VERDICT := MAUVAIS;
        E.CAUSE   := COPIE( M.FICHIER.all & " IS NOT IN THE LIBRARY" );
        return;
      elsif  D.EMP_UNITE.all /= M.EMPREINTE.all  then
        E.VERDICT := MAUVAIS;
        E.CAUSE   := COPIE( M.FICHIER.all & " WAS RECOMPILED" );
        return;
      end if;
      if  D.VERDICT = INCONNU  then
        EVALUER( D );
      end if;
      if  D.VERDICT = MAUVAIS  then									--| OBSOLETE PAR UNE DEPENDANCE OBSOLETE : MEME CAUSE
        E.VERDICT := MAUVAIS;
        E.CAUSE   := D.CAUSE;
        return;
      end if;
      M := M.SUIVANT;
    end loop;
    E.VERDICT := BON;

  end	EVALUER;
	-------


			----------
  function		AVEC_BARRE	( S :STRING )		return STRING
  is			----------
  begin
    if  S'LENGTH > 0  and then  S( S'LAST ) /= '/'  then
      return S & '/';
    end if;
    return S;

  end	AVEC_BARRE;
	-----------


			-------
  package body		SOURCES		is separate;						--| LOT 114 : CATALOGUE-SOURCES.ADB
			-------


			------
  procedure		OUVRIR		( CHEMIN_BIBLIO :STRING )
  is			------
    DEJA_LUS	: LISTE;										--| REPERTOIRES DEJA LUS : UNE PARENTE NOMMEE DEUX FOIS, UN CYCLE

		----
    procedure	LIRE	( REPERTOIRE, PREFIXE :STRING; LOCALE :BOOLEAN )
    is		----
      F			: FILE_TYPE;
      LIGNE		: STRING( 1 .. 1024 );
      LONG		: NATURAL;
      COURANTE		: ENTREE;
      VERSION_LUE		: BOOLEAN		:= FALSE;
      DANS_UN_SOURCE	: BOOLEAN		:= FALSE;							--| LOT 114 : DANS UNE SECTION P
      LIENS		: LISTE;									--| LIGNES L DE CE CATALOGUE
      M			: LISTE;

		--------
      function	ARGUMENT		return STRING
      is		--------
      begin
        if  LONG < 3  then
	return "";
        end if;
        return LIGNE( 3 .. LONG );

      end	ARGUMENT;
	--------

		----------
      procedure	DEPENDANCE	( A :STRING )
      is		----------
        K	: NATURAL		:= 0;									--| DERNIER BLANC : SEPARE LE FICHIER DE L'EMPREINTE
      begin
        for  I in A'RANGE  loop
	if  A( I ) = ' '  then
	  K := I;
	end if;
        end loop;
        if  K = 0  then
	raise FORMAT_INCONNU;
        end if;
        COURANTE.DEPENDANCES := AVEC( COURANTE.DEPENDANCES, A( A'FIRST .. K - 1 ), A( K + 1 .. A'LAST ) );

      end	DEPENDANCE;
	----------

    begin
      if  CONTIENT( DEJA_LUS, REPERTOIRE )  then
        return;
      end if;
      DEJA_LUS := AVEC( DEJA_LUS, REPERTOIRE, "" );

      begin
        OPEN( F, IN_FILE, REPERTOIRE & NOM_DU_FICHIER );
      exception
        when NAME_ERROR =>										--| COURANTE : PAS ENCORE DE CATALOGUE, BIBLIOTHEQUE VIDE
	if  not LOCALE  then
	  PUT_LINE( "CATALOGUE : PARENT LIBRARY " & REPERTOIRE & " HAS NO CATALOGUE" );
	end if;
	return;
      end;

      begin
        while  not END_OF_FILE( F )  loop
	GET_LINE( F, LIGNE, LONG );
	if  LONG >= 1  then

	  if  not VERSION_LUE  then									--| LA PREMIERE LIGNE DIT LA VERSION
	    if  LIGNE( 1 ) /= 'V'
	      or else  ( ARGUMENT /= VERSION_DU_FORMAT  and then  ARGUMENT /= VERSION_PRECEDENTE )
	    then
	      raise FORMAT_INCONNU;
	    end if;
	    VERSION_LUE := TRUE;

	  elsif  LIGNE( 1 ) = 'L'  then
	    LIENS := AVEC( LIENS, AVEC_BARRE( ARGUMENT ), "" );
	    if  LOCALE  then
	      PARENTES := AVEC( PARENTES, AVEC_BARRE( ARGUMENT ), "" );
	    end if;

	  elsif  LIGNE( 1 ) = 'P'  or else  ( DANS_UN_SOURCE  and then  LIGNE( 1 ) /= 'U' )  then			--| LOT 114 : UN SOURCE CONNU ; CEUX
	    DANS_UN_SOURCE := TRUE;									--| D'UNE PARENTE NE SERVENT PAS ICI
	    if  LOCALE  then
	      SOURCES.LIRE_LIGNE( LIGNE( 1 ), ARGUMENT );
	    end if;

	  elsif  LIGNE( 1 ) = 'U'  then
	    DANS_UN_SOURCE   := FALSE;
	    COURANTE         := ENTREE_NEUVE( ARGUMENT, LOCALE );
	    COURANTE.BIBLIO  := COPIE( REPERTOIRE );
	    COURANTE.PREFIXE := COPIE( PREFIXE );

	  elsif  LIGNE( 1 ) = 'N'  or else  LIGNE( 1 ) = 'G'  or else  LIGNE( 1 ) = 'F'
	    or else  LIGNE( 1 ) = 'H'  or else  LIGNE( 1 ) = 'E'  or else  LIGNE( 1 ) = 'A'
	    or else  LIGNE( 1 ) = 'T'  or else  LIGNE( 1 ) = 'S'  or else  LIGNE( 1 ) = 'D'
	    or else  LIGNE( 1 ) = 'X'
	  then
	    if  COURANTE = null  then									--| INFORMATION D'UNITE AVANT TOUTE LIGNE U
	      raise FORMAT_INCONNU;
	    end if;
	    case LIGNE( 1 ) is
	      when 'N'    => COURANTE.NOM        := COPIE( ARGUMENT );
	      when 'G'    => COURANTE.GENRE      := COPIE( ARGUMENT );
	      when 'F'    => COURANTE.SOURCE     := COPIE( ARGUMENT );
	      when 'H'    => COURANTE.EMP_SOURCE := COPIE( ARGUMENT );
	      when 'E'    => COURANTE.EMP_UNITE  := COPIE( ARGUMENT );
	      when 'A'    => COURANTE.ETAT       := COPIE( ARGUMENT );
	      when 'S'    => COURANTE.SOUCHES    := AVEC( COURANTE.SOUCHES, ARGUMENT, "" );
	      when 'X'    => COURANTE.EXIGE_UN_CORPS := ARGUMENT = "C";
	      when 'T'    =>
	        COURANTE.ORDRE := INTEGER'VALUE( ARGUMENT );
	        if  LOCALE  and then  COURANTE.ORDRE > DERNIER_ORDRE  then
		DERNIER_ORDRE := COURANTE.ORDRE;
	        end if;
	      when others => DEPENDANCE( ARGUMENT );
	    end case;

	  end if;											--| AUTRE LETTRE : IGNOREE
	end if;
        end loop;
      exception
        when FORMAT_INCONNU | CONSTRAINT_ERROR =>
	CLOSE( F );
	PUT_LINE( "CATALOGUE : " & REPERTOIRE & NOM_DU_FICHIER & " ILLISIBLE, BIBLIOTHEQUE A RECONSTRUIRE" );
	raise FORMAT_INCONNU;
      end;
      CLOSE( F );

      M := LIENS;											--| LES PARENTES DE CE CATALOGUE, DANS L'ORDRE, EN PROFONDEUR
      while  M /= null  loop
        if  M.FICHIER'LENGTH > 0  and then  M.FICHIER( 1 ) = '/'  then					--| CHEMIN ABSOLU DU PROJET PARENT
	LIRE( M.FICHIER.all & NOM_DU_REPERTOIRE,
	      M.FICHIER.all & NOM_DU_REPERTOIRE, FALSE );
        else											--| RELATIF AU REPERTOIRE DU PROJET, UN CRAN AU-DESSUS
	LIRE( REPERTOIRE & "../" & M.FICHIER.all & NOM_DU_REPERTOIRE,
	      PREFIXE    & "../" & M.FICHIER.all & NOM_DU_REPERTOIRE, FALSE );
        end if;
        M := M.SUIVANT;
      end loop;

    end	LIRE;
	----

  begin
    LIBRE_M         := RESERVE_M;									--| LOT A1 : L'IMAGE PRECEDENTE EST MORTE, SES ARTICLES
    LIBRE_E         := RESERVE_E;									--| SONT REPRIS PAR CELLE-CI
    CHEMIN          := COPIE( CHEMIN_BIBLIO );
    PREMIERE        := null;
    DERNIERE        := null;
    DERNIERE_LOCALE := null;
    PARENTES        := null;
    ATTENTE         := null;
    EN_COURS        := null;
    INCLUSIONS      := null;
    DERNIER_ORDRE   := 0;
    SOURCES.VIDER;
    LIRE( CHEMIN_BIBLIO, "", TRUE );

  end	OUVRIR;
	------


			------
  procedure		ECRIRE
  is			------
    E	: ENTREE		:= PREMIERE;
    M	: LISTE		:= PARENTES;
  begin
    if  CHEMIN = null  then										--| CATALOGUE JAMAIS OUVERT
      return;
    end if;
    CREATE( SORTIE, OUT_FILE, CHEMIN.all & NOM_DU_FICHIER );
    PUT_LINE( SORTIE, "V " & VERSION_DU_FORMAT );
    while  M /= null  loop
      PUT_LINE( SORTIE, "L " & M.FICHIER.all );
      M := M.SUIVANT;
    end loop;
    while  E /= null  and then  E.LOCALE  loop								--| LOT 112 : LES UNITES DES PARENTES SONT DANS LEUR CATALOGUE
      PUT_LINE( SORTIE, "U " & E.FICHIER.all );
      PUT_LINE( SORTIE, "N " & E.NOM.all );
      PUT_LINE( SORTIE, "G " & E.GENRE.all );
      PUT_LINE( SORTIE, "F " & E.SOURCE.all );
      PUT_LINE( SORTIE, "H " & E.EMP_SOURCE.all );
      PUT_LINE( SORTIE, "E " & E.EMP_UNITE.all );
      PUT_LINE( SORTIE, "T " & IMAGE( E.ORDRE ) );
      PUT_LINE( SORTIE, "A " & E.ETAT.all );
      M := E.DEPENDANCES;
      while  M /= null  loop
        PUT_LINE( SORTIE, "D " & M.FICHIER.all & ' ' & M.EMPREINTE.all );
        M := M.SUIVANT;
      end loop;
      M := E.SOUCHES;
      while  M /= null  loop
        PUT_LINE( SORTIE, "S " & M.FICHIER.all );
        M := M.SUIVANT;
      end loop;
      if  E.EXIGE_UN_CORPS  then
        PUT_LINE( SORTIE, "X C" );
      end if;
      E := E.SUIVANTE;
    end loop;
    SOURCES.ECRIRE_SECTION;										--| LOT 114 : LES SOURCES CONNUS
    CLOSE( SORTIE );

  end	ECRIRE;
	------


			------------
  procedure		NOTER_SOURCE	( SOURCE :STRING )
  is			------------
  begin
    SOURCE_EN_COURS := COPIE( SOURCE );
    HACHAGE_1 := DEPART_1;
    HACHAGE_2 := DEPART_2;
    LIGNES_VIDES := 0;

  end	NOTER_SOURCE;
	------------


			--------------
  function		TEXTE_EN_COURS				return STRING					--| LOT 7
  is			--------------
  begin
    if  SOURCE_EN_COURS = null  then
      return "";
    elsif  SOURCE_EN_COURS( 1 ) = '/'  then
      return SOURCE_EN_COURS( 1 .. SOURCE_EN_COURS'LAST );
    end if;
    return "../" & SOURCE_EN_COURS( 1 .. SOURCE_EN_COURS'LAST );							--| NOTE PAR RAPPORT AU PROJET

  end	TEXTE_EN_COURS;
	--------------


			------------
  procedure		HACHER_LIGNE	( LIGNE :STRING )
  is			------------
    DERNIER	: INTEGER		:= LIGNE'LAST;

		------
    procedure	HACHER		( C :INTEGER )
    is		------
    begin
      HACHAGE_1 := ( HACHAGE_1 * 33 + C )     mod MODULE_1;
      HACHAGE_2 := ( HACHAGE_2 * 61 + C + 1 ) mod MODULE_2;

    end	HACHER;
	------

  begin
    if  LIGNE'LENGTH > 0  and then  LIGNE( LIGNE'LAST ) = ASCII.CR  then					--| CR LF ET LF DONNENT LA MEME EMPREINTE
      DERNIER := DERNIER - 1;										--| (TEXT_IO DE GNAT REND LE CR, CELUI DE TLALOC NON)
    end if;
    if  DERNIER < LIGNE'FIRST  then									--| LIGNE VIDE : COMPTEE SI UNE LIGNE PLEINE LA SUIT,
      LIGNES_VIDES := LIGNES_VIDES + 1;									--| LES LIGNES VIDES DE FIN DE FICHIER NE COMPTENT PAS
      return;
    end if;
    for  I in 1 .. LIGNES_VIDES  loop
      HACHER( 10 );
    end loop;
    LIGNES_VIDES := 0;
    for  I in LIGNE'FIRST .. DERNIER  loop
      HACHER( CHARACTER'POS( LIGNE( I ) ) );
    end loop;
    HACHER( 10 );											--| FIN DE LIGNE

  end	HACHER_LIGNE;
	------------


			-------------------
  function		EMPREINTE_DU_SOURCE			return STRING
  is			-------------------
  begin
    return BASE_32( HACHAGE_1 ) & BASE_32( HACHAGE_2 );

  end	EMPREINTE_DU_SOURCE;
	-------------------


			-------------------
  procedure		COMMENCER_EMPREINTE
  is			-------------------
  begin
    UNITE_1 := DEPART_1;
    UNITE_2 := DEPART_2;

  end	COMMENCER_EMPREINTE;
	-------------------


			----------
  procedure		HACHER_MOT	( MOT :NATURAL )
  is			----------
  begin
    UNITE_1 := ( UNITE_1 * 33 + MOT )     mod MODULE_1;							--| 33 * 2**25 + 2**16 < 2**31
    UNITE_2 := ( UNITE_2 * 61 + MOT + 1 ) mod MODULE_2;							--| 61 * 2**25 + 2**16 < 2**31

  end	HACHER_MOT;
	----------


			------------------
  function		EMPREINTE_CALCULEE			return STRING
  is			------------------
  begin
    return BASE_32( UNITE_1 ) & BASE_32( UNITE_2 );

  end	EMPREINTE_CALCULEE;
	------------------


			--------------
  procedure		NOTER_EN_COURS	( FICHIER :STRING )
  is			--------------
  begin
    if  not CONTIENT( EN_COURS, FICHIER )  then
      EN_COURS := AVEC( EN_COURS, FICHIER, "" );
      OUBLIER_VERDICTS;
    end if;

  end	NOTER_EN_COURS;
	--------------


			----------------
  procedure		NOTER_DEPENDANCE	( DE :STRING )
  is			----------------
    M	: LISTE		:= ATTENTE;
  begin
    while  M /= null  loop										--| DEJA NOTEE POUR L'UNITE EN COURS ?
      if  M.UNITE = null  and then  M.FICHIER.all = DE  then
        return;
      end if;
      M := M.SUIVANT;
    end loop;
    ATTENTE := AVEC( ATTENTE, DE, "" );

  end	NOTER_DEPENDANCE;
	----------------


			-----------------
  procedure		CLORE_DEPENDANCES	( FICHIER :STRING )
  is			-----------------
    M	: LISTE		:= ATTENTE;
  begin
    while  M /= null  loop
      if  M.UNITE = null  then
        M.UNITE := COPIE( FICHIER );
      end if;
      M := M.SUIVANT;
    end loop;

  end	CLORE_DEPENDANCES;
	-----------------


			-----------
  procedure		NOTER_UNITE	( FICHIER, NOM, GENRE :STRING )
  is			-----------
    E	: ENTREE		:= CHERCHER_LOCALE( FICHIER );
    M	: LISTE		:= ATTENTE;
  begin
    if  E = null  then
      E := ENTREE_NEUVE( FICHIER );
    end if;
    E.NOM        := COPIE( NOM );
    E.GENRE      := COPIE( GENRE );
    E.EMP_UNITE  := COPIE( "" );									--| CONNUE A L'ECRITURE : FIXER_EMPREINTE
    E.ETAT       := COPIE( "J" );
    E.EMP_SOURCE := COPIE( EMPREINTE_DU_SOURCE );
    if  SOURCE_EN_COURS = null  then
      E.SOURCE := COPIE( "" );
    else
      E.SOURCE := COPIE( SOURCE_EN_COURS.all );
    end if;
    DERNIER_ORDRE := DERNIER_ORDRE + 1;									--| ESTAMPILLE : ORDRE DES COMPILATIONS
    E.ORDRE       := DERNIER_ORDRE;

    E.SOUCHES     := null;
    E.EXIGE_UN_CORPS := FALSE;
    E.DEPENDANCES := null;										--| CELLES QUE LIB_PHASE A CLOSES POUR CE FICHIER
    while  M /= null  loop
      if  M.UNITE /= null  and then  M.UNITE.all = FICHIER  then
        E.DEPENDANCES := AVEC( E.DEPENDANCES, M.FICHIER.all, "" );
      end if;
      M := M.SUIVANT;
    end loop;

    OUBLIER_VERDICTS;

  end	NOTER_UNITE;
	-----------


			-----------------
  procedure		NOTER_CORPS_EXIGE	( FICHIER :STRING )
  is			-----------------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E /= null  then
      E.EXIGE_UN_CORPS := TRUE;
    end if;

  end	NOTER_CORPS_EXIGE;
	-----------------


			------------
  procedure		NOTER_SOUCHE	( FICHIER, SOUCHE :STRING )
  is			------------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E /= null  and then  not CONTIENT( E.SOUCHES, SOUCHE )  then
      E.SOUCHES := AVEC( E.SOUCHES, SOUCHE, "" );
    end if;

  end	NOTER_SOUCHE;
	------------


			---------------
  procedure		FIXER_EMPREINTE	( FICHIER, EMPREINTE :STRING )
  is			---------------
    E	: ENTREE		:= CHERCHER( FICHIER );
    M	: LISTE;
    D	: ENTREE;
  begin
    if  E = null  then
      return;
    end if;
    E.EMP_UNITE := COPIE( EMPREINTE );
    M := E.DEPENDANCES;										--| L'EMPREINTE QUE PORTE CHAQUE DEPENDANCE EN CE MOMENT
    while  M /= null  loop										--| (UNE UNITE DE LA MEME COMPILATION EST ECRITE AVANT)
      D := CHERCHER( M.FICHIER.all );
      if  D = null  then
        M.EMPREINTE := COPIE( "" );
      else
        M.EMPREINTE := D.EMP_UNITE;
      end if;
      M := M.SUIVANT;
    end loop;
    OUBLIER_VERDICTS;

  end	FIXER_EMPREINTE;
	---------------


			----
  function		ETAT		( FICHIER :STRING )			return ETAT_D_UNITE
  is			----
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  CONTIENT( EN_COURS, FICHIER )  then								--| UNITE DE LA COMPILATION : ELLE EST EN MEMOIRE
      return A_JOUR;
    elsif  E = null  then
      return ABSENTE;
    end if;
    if  E.VERDICT = INCONNU  then
      EVALUER( E );
    end if;
    if  E.VERDICT = MAUVAIS  then
      return OBSOLETE;
    end if;
    return A_JOUR;

  end	ETAT;
	----


			----------
  function		EST_A_JOUR	( FICHIER :STRING )		return BOOLEAN
  is			----------
  begin
    return ETAT( FICHIER ) = A_JOUR;

  end	EST_A_JOUR;
	----------


			------------
  function		EST_OBSOLETE	( FICHIER :STRING )		return BOOLEAN
  is			------------
  begin
    return ETAT( FICHIER ) = OBSOLETE;

  end	EST_OBSOLETE;
	------------


			-----
  function		CAUSE		( FICHIER :STRING )		return STRING
  is			-----
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  ETAT( FICHIER ) /= OBSOLETE  then
      return "";
    end if;
    return E.CAUSE( 1 .. E.CAUSE'LAST );

  end	CAUSE;
	-----


			-----
  function		GENRE		( FICHIER :STRING )		return STRING
  is			-----
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E = null  then
      return "";
    end if;
    return E.GENRE( 1 .. E.GENRE'LAST );

  end	GENRE;
	-----


			---------
  function		CHEMIN_DE		( FICHIER :STRING )		return STRING
  is			---------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  CHEMIN = null  then
      return "";
    elsif  E = null  then
      return CHEMIN( 1 .. CHEMIN'LAST );
    end if;
    return E.BIBLIO( 1 .. E.BIBLIO'LAST );								--| LOT 112 : LE REPERTOIRE DE SA BIBLIOTHEQUE

  end	CHEMIN_DE;
	---------


			----------
  function		PREFIXE_DE	( FICHIER :STRING )		return STRING
  is			----------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E = null  then
      return "";
    end if;
    return E.PREFIXE( 1 .. E.PREFIXE'LAST );

  end	PREFIXE_DE;
	----------


			---------
  function		SOURCE_DE		( FICHIER :STRING )		return STRING
  is			---------
    E	: ENTREE		:= CHERCHER( FICHIER );
  begin
    if  E = null  or else  E.SOURCE = null  then
      return "";
    elsif  E.SOURCE( 1 ) = '/'  then
      return E.SOURCE( 1 .. E.SOURCE'LAST );
    end if;
    return E.PREFIXE( 1 .. E.PREFIXE'LAST ) & "../" & E.SOURCE( 1 .. E.SOURCE'LAST );				--| LE SOURCE EST NOTE PAR RAPPORT A SON PROJET

  end	SOURCE_DE;
	---------


			----------
  function		PARENTE_DE	( FICHIER :STRING )		return STRING
  is			----------
    E	: ENTREE		:= PREMIERE;
  begin
    while  E /= null  loop
      if  not E.LOCALE  and then  E.FICHIER.all = FICHIER  then
        return E.BIBLIO( 1 .. E.BIBLIO'LAST );
      end if;
      E := E.SUIVANTE;
    end loop;
    return "";

  end	PARENTE_DE;
	----------


			----------------
  function		NOMBRE_D_UNITES				return NATURAL
  is			----------------
    E	: ENTREE		:= PREMIERE;
    N	: NATURAL		:= 0;
  begin
    while  E /= null  and then  E.LOCALE  loop
      N := N + 1;
      E := E.SUIVANTE;
    end loop;
    return N;

  end	NOMBRE_D_UNITES;
	---------------


			----------------
  function		FERMETURE_A_JOUR	( PRINCIPAL :STRING )	return BOOLEAN
  is			----------------
    CORRECTE	: BOOLEAN		:= TRUE;
    E		: ENTREE		:= PREMIERE;

		-------
    procedure	VISITER		( FICHIER :STRING; DEMANDEUR :STRING )
    is		-------
      E	: ENTREE		:= CHERCHER( FICHIER );
      M	: LISTE;
      S	: ENTREE;
    begin
      if  E = null  then
        if  DEMANDEUR = ""  then
	PUT_LINE( "BIND : " & FICHIER & " IS NOT IN THE LIBRARY" );
        else
	PUT_LINE( "BIND : " & FICHIER & " IS NOT IN THE LIBRARY - NEEDED BY " & DEMANDEUR );
        end if;
        CORRECTE := FALSE;
        return;
      elsif  E.VISITEE  then
        return;
      end if;
      E.VISITEE := TRUE;
      if  ETAT( FICHIER ) = OBSOLETE  then
        PUT_LINE( "BIND : " & FICHIER & " IS OBSOLETE - " & CAUSE( FICHIER ) );
        CORRECTE := FALSE;
        return;
      end if;

      M := E.DEPENDANCES;										--| CE QUE L'UNITE NOMME
      while  M /= null  loop
        VISITER( M.FICHIER.all, FICHIER );
        M := M.SUIVANT;
      end loop;

      M := E.SOUCHES;										--| LES SOUS-UNITES QU'ELLE ATTEND
      while  M /= null  loop
        VISITER( M.FICHIER.all, FICHIER );
        M := M.SUIVANT;
      end loop;

      if  E.GENRE'LENGTH > 0  and then  E.GENRE( 1 ) = 'S'  then						--| LE CORPS D'UNE SPECIFICATION
        if  E.EXIGE_UN_CORPS  then									--| EXIGE : IL DOIT ETRE LA ET A JOUR
	VISITER( SANS_EXTENSION( FICHIER ) & ".BDY", FICHIER );
        elsif  ETAT( SANS_EXTENSION( FICHIER ) & ".BDY" ) = A_JOUR  then					--| FACULTATIF : PRIS S'IL EST A JOUR, ECARTE SINON
	VISITER( SANS_EXTENSION( FICHIER ) & ".BDY", FICHIER );						--| (LRM 10.3 ; ca3006d)
        end if;
      end if;

    end	VISITER;
	-------

  begin
    while  E /= null  loop
      E.VISITEE := FALSE;
      E := E.SUIVANTE;
    end loop;
    VISITER( PRINCIPAL, "" );
    return CORRECTE;

  end	FERMETURE_A_JOUR;
	----------------


			--------
  procedure		ORDONNER		( PRINCIPAL :STRING )
  is			--------
    E		: ENTREE		:= PREMIERE;

    procedure	EMETTRE_UNITE	( FICHIER :STRING );

		--------------
    procedure	DEPENDANCES_DE	( E :ENTREE )
    is		--------------
      M	: LISTE		:= E.DEPENDANCES;								--| CE QUE L'UNITE NOMME, PUIS CE QUE NOMMENT SES SOUS-UNITES
      S	: ENTREE;
    begin
      while  M /= null  loop
        EMETTRE_UNITE( M.FICHIER.all );
        M := M.SUIVANT;
      end loop;
      M := E.SOUCHES;
      while  M /= null  loop
        S := CHERCHER( M.FICHIER.all );
        if  S /= null  and then  not S.VISITEE  then							--| UNE SOUS-UNITE EST CODEE DANS SON PARENT : PAS DE FICHIER A ELLE
	  S.VISITEE := TRUE;
	  DEPENDANCES_DE( S );
        end if;
        M := M.SUIVANT;
      end loop;

    end	DEPENDANCES_DE;
	--------------

		-------
    procedure	EMETTRE		( FICHIER :STRING )
    is		-------
      E	: ENTREE		:= CHERCHER( FICHIER );
      SPEC	: ENTREE;
    begin
      if  E = null  or else  E.VISITEE  then								--| DEJA EMISE, OU EN COURS (CORPS QUI SE NOMMENT L'UN L'AUTRE)
        return;
      end if;
      E.VISITEE := TRUE;
      DEPENDANCES_DE( E );
      if  SANS_EXTENSION( FICHIER ) = "_STANDRD"  then							--| INCLUS PAR LE FICHIER PRINCIPAL LUI-MEME
        return;
      elsif  FICHIER'LENGTH > 4  and then  FICHIER( FICHIER'LAST - 3 .. FICHIER'LAST ) = ".BDY"  then
        SPEC := CHERCHER( SANS_EXTENSION( FICHIER ) & ".DCL" );
        if  SPEC = null  or else  SPEC.GENRE.all /= "SG"  then						--| UN CORPS GENERIQUE N'A PAS DE CODE
	  INCLUSIONS := AVEC( INCLUSIONS, E.PREFIXE.all & FICHIER & ".FINC", "" );				--| <UNITE>.BDY.FINC
        end if;
      else
        INCLUSIONS := AVEC( INCLUSIONS, E.PREFIXE.all & SANS_EXTENSION( FICHIER ) & ".FINC", "" );
      end if;

    end	EMETTRE;
	-------

		-------------
    procedure	EMETTRE_UNITE	( FICHIER :STRING )
    is		-------------
      E	: ENTREE		:= CHERCHER( FICHIER );							--| UNE SPECIFICATION, PUIS SON CORPS AU PLUS TOT
    begin
      EMETTRE( FICHIER );
      if  E /= null  and then  E.GENRE'LENGTH > 0  and then  E.GENRE( 1 ) = 'S'
        and then  ETAT( SANS_EXTENSION( FICHIER ) & ".BDY" ) = A_JOUR						--| UN CORPS FACULTATIF OBSOLETE EST ECARTE
      then
        EMETTRE( SANS_EXTENSION( FICHIER ) & ".BDY" );
      end if;

    end	EMETTRE_UNITE;
	-------------

  begin
    INCLUSIONS := null;
    while  E /= null  loop
      E.VISITEE := FALSE;
      E := E.SUIVANTE;
    end loop;
    EMETTRE_UNITE( PRINCIPAL );

  end	ORDONNER;
	--------


			----------------
  function		NOMBRE_A_INCLURE				return NATURAL
  is			----------------
    M	: LISTE		:= INCLUSIONS;
    N	: NATURAL		:= 0;
  begin
    while  M /= null  loop
      N := N + 1;
      M := M.SUIVANT;
    end loop;
    return N;

  end	NOMBRE_A_INCLURE;
	----------------


			---------
  function		A_INCLURE		( RANG :POSITIVE )		return STRING
  is			---------
    M	: LISTE		:= INCLUSIONS;
  begin
    for  I in 2 .. RANG  loop
      M := M.SUIVANT;
    end loop;
    return M.FICHIER( 1 .. M.FICHIER'LAST );

  end	A_INCLURE;
	---------


			---------------
  procedure		AJOUTER_PARENTE	( PROJET :STRING )
  is			---------------
    P	: constant STRING	:= AVEC_BARRE( PROJET );
    F	: FILE_TYPE;
  begin
    if  CHEMIN = null  or else  P = ""  then
      return;
    elsif  CONTIENT( PARENTES, P )  then
      PUT_LINE( "PARENT LIBRARY " & P & " ALREADY DECLARED" );
      return;
    end if;
    begin												--| SON CATALOGUE DOIT EXISTER
      if  P( 1 ) = '/'  then
        OPEN( F, IN_FILE, P & NOM_DU_REPERTOIRE & NOM_DU_FICHIER );
      else
        OPEN( F, IN_FILE, CHEMIN.all & "../" & P & NOM_DU_REPERTOIRE & NOM_DU_FICHIER );
      end if;
      CLOSE( F );
    exception
      when NAME_ERROR =>
        PUT_LINE( "PARENT LIBRARY " & P & " HAS NO CATALOGUE - NOT ADDED" );
        ORDRE_REFUSE := TRUE;
        return;
    end;
    PARENTES := AVEC( PARENTES, P, "" );
    ECRIRE;
    PUT_LINE( "Parente ajoutee : " & P );

  end	AJOUTER_PARENTE;
	---------------


			---------------
  procedure		RETIRER_PARENTE	( PROJET :STRING )
  is			---------------
    P	: constant STRING	:= AVEC_BARRE( PROJET );
    M	: LISTE		:= PARENTES;
    RESTE	: LISTE;
  begin
    if  CHEMIN = null  or else  not CONTIENT( PARENTES, P )  then
      PUT_LINE( "PARENT LIBRARY " & P & " NOT DECLARED" );
      ORDRE_REFUSE := TRUE;
      return;
    end if;
    while  M /= null  loop
      if  M.FICHIER.all /= P  then
        RESTE := AVEC( RESTE, M.FICHIER.all, "" );
      end if;
      M := M.SUIVANT;
    end loop;
    PARENTES := RESTE;
    ECRIRE;
    PUT_LINE( "Parente retiree : " & P );

  end	RETIRER_PARENTE;
	---------------


			------
  procedure		LISTER		( MOTIF :STRING := ""; DEPENDANCES :BOOLEAN := FALSE; TOUTES :BOOLEAN := FALSE )
  is			------
    CHERCHE	: constant STRING	:= MAJUSCULES( MOTIF );
    E		: ENTREE		:= PREMIERE;
    M		: LISTE		:= PARENTES;
    LARGEUR	: NATURAL		:= 0;
    NOMBRE	: NATURAL		:= 0;

		---------
    function	CONVIENT		( E :ENTREE )		return BOOLEAN
    is		---------
    begin
      if  not E.LOCALE  and then  not TOUTES  then							--| LOT 112 : LES PARENTES SUR DEMANDE
        return FALSE;
      end if;
      return CHERCHE = ""
	or else  CHERCHE = MAJUSCULES( E.NOM.all )
	or else  CHERCHE = E.FICHIER.all
	or else  CHERCHE = SANS_EXTENSION( E.FICHIER.all );

    end	CONVIENT;
	--------

		-------
    function	LIBELLE		( GENRE :STRING )		return STRING
    is		-------

		------
      function	NATURE				return STRING
      is		------
      begin
        case GENRE( GENRE'FIRST ) is
	when 'S'    => return "specification";
	when 'C'    => return "corps";
	when 'U'    => return "sous-unite";
	when others => return "?";
        end case;

      end	NATURE;
	------

		-----
      function	SORTE			return STRING
      is		-----
      begin
        case GENRE( GENRE'LAST ) is
	when 'P'    => return "paquetage";
	when 'R'    => return "sous-programme";
	when 'G'    => return "generique";
	when 'I'    => return "instance";
	when 'T'    => return "tache";
	when others => return "?";
        end case;

      end	SORTE;
	-----

    begin
      if  GENRE'LENGTH /= 2  then
        return GENRE;
      end if;
      return NATURE & ' ' & SORTE;

    end	LIBELLE;
	-------

		-----
    procedure	CADRE		( S :STRING; SUR :NATURAL )
    is		-----
    begin
      PUT( S );
      for  I in 1 .. SUR - S'LENGTH  loop								--| RIEN SI S DEPASSE
        PUT( ' ' );
      end loop;
      PUT( "  " );

    end	CADRE;
	-----

  begin
    if  CHEMIN = null  then
      PUT_LINE( "CATALOGUE NON OUVERT" );
      return;
    end if;

    while  E /= null  loop										--| LARGEUR DE LA COLONNE DES FICHIERS
      if  CONVIENT( E )  then
        NOMBRE := NOMBRE + 1;
        if  E.FICHIER'LENGTH > LARGEUR  then
	LARGEUR := E.FICHIER'LENGTH;
        end if;
      end if;
      E := E.SUIVANTE;
    end loop;
    if  LARGEUR > LARGEUR_MAXIMALE  then
      LARGEUR := LARGEUR_MAXIMALE;
    end if;

    PUT_LINE( "Bibliotheque " & CHEMIN.all & " :" & INTEGER'IMAGE( NOMBRE_D_UNITES ) & " unite(s)" );
    while  M /= null  loop
      PUT_LINE( "Parente      " & M.FICHIER.all );
      M := M.SUIVANT;
    end loop;

    E := PREMIERE;
    while  E /= null  loop
      if  CONVIENT( E )  then
        CADRE( E.FICHIER.all, LARGEUR );
        CADRE( IMAGE( E.ORDRE ), 5 );									--| ESTAMPILLE
        if  ETAT( E.FICHIER.all ) = OBSOLETE  then
	CADRE( "OBSOLETE", 8 );
        else
	CADRE( "a jour", 8 );
        end if;
        CADRE( LIBELLE( E.GENRE.all ), 28 );
        if  E.LOCALE  then
	PUT_LINE( E.SOURCE.all );
        else
	PUT_LINE( E.SOURCE.all & "  [" & E.BIBLIO.all & "]" );
        end if;
        if  ETAT( E.FICHIER.all ) = OBSOLETE  then
	PUT_LINE( "     obsolete : " & CAUSE( E.FICHIER.all ) );
        end if;
        if  DEPENDANCES  then
	M := E.DEPENDANCES;
	while  M /= null  loop
	  PUT_LINE( "     depend de  " & M.FICHIER.all );
	  M := M.SUIVANT;
	end loop;
	M := E.SOUCHES;
	while  M /= null  loop
	  PUT_LINE( "     attend     " & M.FICHIER.all );
	  M := M.SUIVANT;
	end loop;
        end if;
      end if;
      E := E.SUIVANTE;
    end loop;

    if  CHERCHE /= ""  and then  NOMBRE = 0  then
      PUT_LINE( "Aucune unite " & CHERCHE & " dans cette bibliotheque" );
    end if;

  end	LISTER;
	------


			-------
  procedure		RETIRER		( NOM :STRING )
  is			-------
    CHERCHE	:constant STRING	:= MAJUSCULES( NOM );
    E		: ENTREE		:= PREMIERE;
    SUIVANTE	: ENTREE;
    NOMBRE	: NATURAL		:= 0;

		---------
    function	CONCERNEE		( E :ENTREE )			return BOOLEAN
    is		---------
      N	: constant STRING	:= MAJUSCULES( E.NOM.all );							--| L'UNITE ELLE-MEME, OU UNE DE SES SOUS-UNITES
    begin
      return N = CHERCHE
	or else  ( N'LENGTH > CHERCHE'LENGTH
		 and then  N( 1 .. CHERCHE'LENGTH ) = CHERCHE
		 and then  N( CHERCHE'LENGTH + 1 ) = '.' );

    end	CONCERNEE;
	---------

		---------
    procedure	SUPPRIMER		( FICHIER :STRING )
    is		---------
      F	: FILE_TYPE;
    begin
      OPEN( F, IN_FILE, CHEMIN.all & FICHIER );
      DELETE( F );
    exception
      when others =>										--| FICHIER ABSENT : RIEN A FAIRE
        null;

    end	SUPPRIMER;
	---------

  begin
    if  CHEMIN = null  or else  CHERCHE = ""  then
      return;
    end if;
    while  E /= null  loop
      SUIVANTE := E.SUIVANTE;
      if  E.LOCALE  and then  CONCERNEE( E )  then
        NOMBRE := NOMBRE + 1;
        PUT_LINE( "Retiree : " & E.FICHIER.all );
        SUPPRIMER( E.FICHIER.all );
        SUPPRIMER( SANS_EXTENSION( E.FICHIER.all ) & ".FINC" );
        SUPPRIMER( SANS_EXTENSION( E.FICHIER.all ) & ".BDY.FINC" );
        SUPPRIMER( SANS_EXTENSION( E.FICHIER.all ) & ".WFINC" );
        RETIRER_ENTREE( E.FICHIER.all );
      end if;
      E := SUIVANTE;
    end loop;
    if  NOMBRE = 0  then
      PUT_LINE( "Aucune unite " & CHERCHE & " dans cette bibliotheque" );
      ORDRE_REFUSE := TRUE;
    else
      OUBLIER_VERDICTS;
      ECRIRE;
    end if;

  end	RETIRER;
	-------

	---------
end	CATALOGUE;
	---------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
