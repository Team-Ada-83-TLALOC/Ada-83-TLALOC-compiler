------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( CATALOGUE )
					-------
package body				SOURCES
is					-------

		--| LOT 114. LES SOURCES CONNUS DE LA BIBLIOTHEQUE ET L'ORDRE DE LEUR COMPILATION.
		--|
		--| Un source connu est un fichier dont le releve a ete fait (ordre LOAD ou COMPILE) :
		--| les unites qu'il fournit, celles que nomment ses clauses WITH, les sous-unites
		--| qu'annoncent ses souches. Tout se raisonne sur les NOMS d'unites, pas sur les
		--| fichiers DIANA : le releve vient de l'analyse syntaxique seule.
		--|
		--| PREPARER calcule, pour un programme principal :
		--|   1. les sources UTILES : la fermeture du principal par les WITH, les corps,
		--|      les specifications, les parents et les sous-unites ;
		--|   2. les arcs entre sources. Arc DUR (obligatoire, LRM 10.3) : la specification
		--|      d'une unite nommee par WITH, la specification de son propre corps, le
		--|      parent d'une sous-unite, et _STANDRD. Arc MOU (souhaite) : le corps d'une
		--|      unite nommee par WITH et ses sous-unites. TLALOC instancie un generique par
		--|      copie de son corps, qui doit donc etre compile avant ; "le corps au plus tot"
		--|      l'assure sans avoir a savoir quelles unites sont generiques ;
		--|   3. un ordre : chaque source apres ses arcs durs, et apres ses arcs mous quand
		--|      cela ne fait pas de cycle.
		--| Un cycle d'arcs durs est une erreur. Deux sources qui fournissent la meme unite
		--| aussi.

  type TEXTE_T;
  type TEXTE		is access TEXTE_T;

  type ARC_T;
  type ARC		is access ARC_T;
  type ARC_T		is record
			  VERS		: TEXTE;							--| LE SOURCE A COMPILER AVANT
			  SUIVANT		: ARC;
			  RESERVE		: ARC;							--| LOT A1 : CHAINE DE TOUS LES ARCS
			end record;

  type MARQUE_T		is ( NEUVE, EN_COURS, EMISE );						--| PARCOURS DE L'ORDRE

  type TEXTE_T		is record									--| UN SOURCE CONNU
			  NOM		: CHAINE;							--| LIGNE P : TEL QUE DONNE, SANS "./" EN TETE
			  EMPREINTE	: CHAINE;							--| LIGNE H : EMPREINTE DU TEXTE AU MOMENT DU RELEVE
			  FOURNIES	: LISTE;							--| LIGNES O : FICHIER = NOM D'UNITE, EMPREINTE = NATURE S, C, U
			  BESOINS		: LISTE;							--| LIGNES W : UNITES NOMMEES PAR WITH
			  ATTENDUES	: LISTE;							--| LIGNES B : SOUS-UNITES ANNONCEES PAR UNE SOUCHE
			  UTILE		: BOOLEAN		:= FALSE;					--| DANS LA FERMETURE DU PRINCIPAL
			  DURS		: ARC;
			  MOUS		: ARC;
			  MARQUE		: MARQUE_T	:= NEUVE;
			  PASSAGE		: NATURAL		:= 0;					--| DERNIERE RECHERCHE QUI L'A VISITE
			  SUIVANT		: TEXTE;
			  RESERVE		: TEXTE;							--| LOT A1 : CHAINE DE TOUS LES SOURCES DE L'IMAGE
			end record;

  PREMIER			: TEXTE;									--| LES SOURCES, DANS L'ORDRE DU CATALOGUE
  DERNIER			: TEXTE;
  COURANT			: TEXTE;									--| CELUI DONT ON LIT OU FAIT LE RELEVE
  VERIFIES		: LISTE;									--| SOURCES DONT LE TEXTE A ETE COMPARE AU RELEVE (UN MAKE)
  CONSTRUCTION		: LISTE;									--| RESULTAT DE PREPARER : LES SOURCES UTILES, DANS L'ORDRE
  DERNIER_MOTIF		: CHAINE;									--| DU DERNIER EST_A_COMPILER VRAI
  PASSAGE			: NATURAL		:= 0;
  LONGUEUR_DE_LIGNE		:constant NATURAL	:= 255;							--| CELLE DU LECTEUR DE PAR_PHASE (LEX.MAX_STRING) : MEME EMPREINTE
  RESERVE_T		: TEXTE;									--| LOT A1 : LES SOURCES ET LES ARCS DE L'IMAGE SONT REPRIS
  LIBRE_T			: TEXTE;									--| D'UNE LECTURE DU CATALOGUE A L'AUTRE, COMME LES MAILLONS
  RESERVE_A		: ARC;									--| ET LES ENTREES (VOIR LE CORPS DE CATALOGUE). VIDER REMET
  LIBRE_A			: ARC;									--| LES CURSEURS EN TETE.


			------
  function		NORMAL		( SOURCE :STRING )			return STRING
  is			------
    K	: INTEGER		:= SOURCE'FIRST;								--| ./A/B.ADA ET A/B.ADA SONT LE MEME SOURCE
  begin
    while  K < SOURCE'LAST  and then  SOURCE( K ) = '.'  and then  SOURCE( K + 1 ) = '/'  loop
      K := K + 2;
    end loop;
    return SOURCE( K .. SOURCE'LAST );

  end	NORMAL;
	------


			--------
  function		TROUVER		( SOURCE :STRING )			return TEXTE
  is			--------
    T	: TEXTE		:= PREMIER;
    NOM	: constant STRING	:= NORMAL( SOURCE );
  begin
    while  T /= null  loop
      if  T.NOM.all = NOM  then
        return T;
      end if;
      T := T.SUIVANT;
    end loop;
    return null;

  end	TROUVER;
	--------


			-------
  function		FOURNIT		( T :TEXTE; NATURE :CHARACTER; NOM :STRING )	return BOOLEAN
  is			-------
    M	: LISTE		:= T.FOURNIES;
  begin
    while  M /= null  loop
      if  M.FICHIER.all = NOM  and then  M.EMPREINTE( 1 ) = NATURE  then
        return TRUE;
      end if;
      M := M.SUIVANT;
    end loop;
    return FALSE;

  end	FOURNIT;
	-------


			-----------
  function		FOURNISSEUR	( NATURE :CHARACTER; NOM :STRING )	return TEXTE
  is			-----------
    T	: TEXTE		:= PREMIER;								--| LE PREMIER SOURCE QUI FOURNIT CETTE UNITE
  begin
    while  T /= null  loop
      if  FOURNIT( T, NATURE, NOM )  then
        return T;
      end if;
      T := T.SUIVANT;
    end loop;
    return null;

  end	FOURNISSEUR;
	-----------


			-------------
  function		UNITE_DE_NOM	( NATURE :CHARACTER; NOM :STRING )	return ENTREE
  is			-------------
    E	: ENTREE		:= PREMIERE;								--| L'UNITE COMPILEE DE CE NOM ET DE CETTE NATURE ; UN CORPS DE
  begin												--| SOUS-PROGRAMME SANS SPECIFICATION EST "CR" DANS UN .DCL
    while  E /= null  loop
      if  E.NOM.all = NOM  and then  E.GENRE'LENGTH > 0  and then  E.GENRE( 1 ) = NATURE  then
        return E;
      end if;
      E := E.SUIVANTE;
    end loop;
    return null;

  end	UNITE_DE_NOM;
	-------------


			------
  function		PARENT		( NOM :STRING )			return STRING
  is			------
    K	: INTEGER		:= NOM'LAST;								--| A.B.C -> A.B
  begin
    while  K >= NOM'FIRST  and then  NOM( K ) /= '.'  loop
      K := K - 1;
    end loop;
    if  K < NOM'FIRST  then
      return "";
    end if;
    return NOM( NOM'FIRST .. K - 1 );

  end	PARENT;
	------


			-------------------
  function		FOURNISSEUR_DU_CORPS	( NOM :STRING )		return TEXTE
  is			-------------------
  begin												--| LE CORPS NOMME NOM : CORPS D'UNITE DE BIBLIOTHEQUE,
    if  PARENT( NOM ) = ""  then									--| OU SOUS-UNITE SI LE NOM EST COMPOSE
      return FOURNISSEUR( 'C', NOM );
    end if;
    return FOURNISSEUR( 'U', NOM );

  end	FOURNISSEUR_DU_CORPS;
	-------------------


			-------------------
  function		EMPREINTE_DU_TEXTE	( SOURCE :STRING )			return STRING
  is			-------------------
    F	: FILE_TYPE;										--| LIT LE FICHIER, MEME CALCUL QUE PENDANT UNE COMPILATION ;
    L	: STRING( 1 .. LONGUEUR_DE_LIGNE );								--| "" SI LE FICHIER NE S'OUVRE PAS
    N	: NATURAL;
  begin
    begin
      if  SOURCE( SOURCE'FIRST ) = '/'  then
        OPEN( F, IN_FILE, SOURCE );
      else											--| RELATIF AU PROJET, UN CRAN AU-DESSUS DE LA BIBLIOTHEQUE
        OPEN( F, IN_FILE, CHEMIN( 1 .. CHEMIN'LAST - NOM_DU_REPERTOIRE'LENGTH ) & SOURCE );
      end if;
    exception
      when NAME_ERROR =>
        return "";
    end;
    HACHAGE_1    := DEPART_1;
    HACHAGE_2    := DEPART_2;
    LIGNES_VIDES := 0;
    begin
      loop
        GET_LINE( F, L, N );
        HACHER_LIGNE( L( 1 .. N ) );
      end loop;
    exception
      when END_ERROR =>
        null;
    end;
    CLOSE( F );
    return EMPREINTE_DU_SOURCE;

  end	EMPREINTE_DU_TEXTE;
	-------------------


			-----
  procedure		VIDER
  is			-----
  begin
    PREMIER := null;
    DERNIER := null;
    COURANT := null;
    LIBRE_T := RESERVE_T;										--| LOT A1 : APPELEE PAR OUVRIR SEULEMENT
    LIBRE_A := RESERVE_A;

  end	VIDER;
	-----


			------------
  function		TEXTE_VIERGE				return TEXTE
  is			------------
    T	: TEXTE		:= LIBRE_T;								--| LOT A1 : UN SOURCE DE L'IMAGE, DANS L'ETAT OU LE REND NEW
  begin
    if  T = null  then
      T := new TEXTE_T;
      T.RESERVE := RESERVE_T;
      RESERVE_T := T;
    else
      LIBRE_T     := T.RESERVE;
      T.NOM       := null;
      T.EMPREINTE := null;
      T.FOURNIES  := null;
      T.BESOINS   := null;
      T.ATTENDUES := null;
      T.UTILE     := FALSE;
      T.DURS      := null;
      T.MOUS      := null;
      T.MARQUE    := NEUVE;
      T.PASSAGE   := 0;
      T.SUIVANT   := null;
    end if;
    return T;

  end	TEXTE_VIERGE;
	------------


			--------
  function		ARC_NEUF		( VERS :TEXTE; SUIVANT :ARC )		return ARC
  is			--------
    A	: ARC		:= LIBRE_A;								--| LOT A1 : UN ARC DE L'IMAGE
  begin
    if  A = null  then
      A := new ARC_T;
      A.RESERVE := RESERVE_A;
      RESERVE_A := A;
    else
      LIBRE_A := A.RESERVE;
    end if;
    A.VERS    := VERS;
    A.SUIVANT := SUIVANT;
    return A;

  end	ARC_NEUF;
	--------


			----
  function		NEUF		( NOM :STRING )			return TEXTE
  is			----
    T	: TEXTE		:= TEXTE_VIERGE;
  begin
    T.NOM       := COPIE( NOM );
    T.EMPREINTE := COPIE( "" );
    if  PREMIER = null  then
      PREMIER := T;
    else
      DERNIER.SUIVANT := T;
    end if;
    DERNIER := T;
    return T;

  end	NEUF;
	----


			----------
  procedure		LIRE_LIGNE	( LETTRE :CHARACTER; ARGUMENT :STRING )
  is			----------
  begin
    if  LETTRE = 'P'  then
      COURANT := NEUF( ARGUMENT );
    elsif  COURANT = null  then
      raise FORMAT_INCONNU;
    elsif  LETTRE = 'H'  then
      COURANT.EMPREINTE := COPIE( ARGUMENT );
    elsif  LETTRE = 'O'  then										--| O S NOM
      if  ARGUMENT'LENGTH < 3  then
        raise FORMAT_INCONNU;
      end if;
      COURANT.FOURNIES := AVEC( COURANT.FOURNIES, ARGUMENT( ARGUMENT'FIRST + 2 .. ARGUMENT'LAST ),
			  ARGUMENT( ARGUMENT'FIRST .. ARGUMENT'FIRST ) );
    elsif  LETTRE = 'W'  then
      COURANT.BESOINS := AVEC( COURANT.BESOINS, ARGUMENT, "" );
    elsif  LETTRE = 'B'  then
      COURANT.ATTENDUES := AVEC( COURANT.ATTENDUES, ARGUMENT, "" );
    end if;

  end	LIRE_LIGNE;
	----------


			--------------
  procedure		ECRIRE_SECTION
  is			--------------
    T	: TEXTE		:= PREMIER;								--| DANS LE FICHIER SORTIE, OUVERT PAR CATALOGUE.ECRIRE
    M	: LISTE;
  begin
    while  T /= null  loop
      if  T.FOURNIES /= null  then									--| UN SOURCE DONT LES UNITES SONT PASSEES AILLEURS S'OUBLIE
        PUT_LINE( SORTIE, "P " & T.NOM.all );
        PUT_LINE( SORTIE, "H " & T.EMPREINTE.all );
        M := T.FOURNIES;
        while  M /= null  loop
	PUT_LINE( SORTIE, "O " & M.EMPREINTE.all & ' ' & M.FICHIER.all );
	M := M.SUIVANT;
        end loop;
        M := T.BESOINS;
        while  M /= null  loop
	PUT_LINE( SORTIE, "W " & M.FICHIER.all );
	M := M.SUIVANT;
        end loop;
        M := T.ATTENDUES;
        while  M /= null  loop
	PUT_LINE( SORTIE, "B " & M.FICHIER.all );
	M := M.SUIVANT;
        end loop;
      end if;
      T := T.SUIVANT;
    end loop;

  end	ECRIRE_SECTION;
	--------------


			----------------
  procedure		COMMENCER_RELEVE
  is			----------------
  begin
    if  SOURCE_EN_COURS = null  then
      COURANT := null;
      return;
    end if;
    COURANT := TROUVER( SOURCE_EN_COURS( 1 .. SOURCE_EN_COURS'LAST ) );
    if  COURANT = null  then
      COURANT := NEUF( NORMAL( SOURCE_EN_COURS( 1 .. SOURCE_EN_COURS'LAST ) ) );
    end if;
    COURANT.EMPREINTE := COPIE( EMPREINTE_DU_SOURCE );						--| LE TEXTE VIENT D'ETRE LU EN ENTIER PAR PAR_PHASE
    COURANT.FOURNIES  := null;
    COURANT.BESOINS   := null;
    COURANT.ATTENDUES := null;
    if  not CONTIENT( VERIFIES, COURANT.NOM.all )  then
      VERIFIES := AVEC( VERIFIES, COURANT.NOM.all, "", DURABLE => TRUE );				--| LOT A1 : SURVIT A OUVRIR
    end if;

  end	COMMENCER_RELEVE;
	----------------


			-------------
  procedure		NOTER_FOURNIE	( NATURE :CHARACTER; NOM :STRING )
  is			-------------
    N	: constant STRING( 1 .. 1 )	:= ( 1 => NATURE );
    T	: TEXTE		:= PREMIER;
    M	: LISTE;
    PRECEDENT	: LISTE;
  begin
    if  COURANT = null  then
      return;
    end if;
    while  T /= null  loop										--| UNE UNITE N'A QU'UN SOURCE : LE DERNIER RELEVE L'EMPORTE,
      if  T /= COURANT  then										--| COMME UNE COMPILATION REMPLACE L'UNITE DE MEME NOM
        M := T.FOURNIES;
        PRECEDENT := null;
        while  M /= null  loop
	if  M.FICHIER.all = NOM  and then  M.EMPREINTE( 1 ) = NATURE  then
	  NEW_LINE;
	  PUT_LINE( "CATALOGUE : UNIT " & NOM & " WAS IN " & T.NOM.all & " - NOW IN " & COURANT.NOM.all );
	  if  PRECEDENT = null  then
	    T.FOURNIES := M.SUIVANT;
	  else
	    PRECEDENT.SUIVANT := M.SUIVANT;
	  end if;
	else
	  PRECEDENT := M;
	end if;
	M := M.SUIVANT;
        end loop;
      end if;
      T := T.SUIVANT;
    end loop;
    COURANT.FOURNIES := AVEC( COURANT.FOURNIES, NOM, N );

  end	NOTER_FOURNIE;
	-------------


			------------
  procedure		NOTER_BESOIN	( NOM :STRING )
  is			------------
  begin
    if  COURANT /= null  and then  not CONTIENT( COURANT.BESOINS, NOM )  then
      COURANT.BESOINS := AVEC( COURANT.BESOINS, NOM, "" );
    end if;

  end	NOTER_BESOIN;
	------------


			--------------
  procedure		NOTER_ATTENDUE	( NOM :STRING )
  is			--------------
  begin
    if  COURANT /= null  then
      COURANT.ATTENDUES := AVEC( COURANT.ATTENDUES, NOM, "" );
    end if;

  end	NOTER_ATTENDUE;
	--------------


			------
  function		NOMBRE			return NATURAL
  is			------
    T	: TEXTE		:= PREMIER;
    N	: NATURAL		:= 0;
  begin
    while  T /= null  loop
      if  T.FOURNIES /= null  then
        N := N + 1;
      end if;
      T := T.SUIVANT;
    end loop;
    return N;

  end	NOMBRE;
	------


			-------
  function		EST_CONNU		( SOURCE :STRING )		return BOOLEAN
  is			---------
  begin
    return TROUVER( SOURCE ) /= null;

  end	EST_CONNU;
	---------


			-----------
  function		EST_MODIFIE	( SOURCE :STRING )		return BOOLEAN
  is			-----------
    T	: TEXTE		:= TROUVER( SOURCE );
  begin
    if  T = null  then
      return TRUE;
    elsif  CONTIENT( VERIFIES, T.NOM.all )  then								--| DEJA COMPARE PENDANT CE MAKE
      return FALSE;
    elsif  EMPREINTE_DU_TEXTE( T.NOM.all ) /= T.EMPREINTE.all  then						--| TEXTE CHANGE, OU FICHIER DISPARU
      return TRUE;
    end if;
    VERIFIES := AVEC( VERIFIES, T.NOM.all, "", DURABLE => TRUE );					--| LOT A1 : SURVIT A OUVRIR
    return FALSE;

  end	EST_MODIFIE;
	-----------


			--------------
  function		EST_A_COMPILER	( SOURCE :STRING )		return BOOLEAN
  is			--------------
    T	: TEXTE		:= TROUVER( SOURCE );							--| D'APRES LE RELEVE ET LE CATALOGUE, SANS RELIRE LE TEXTE :
    M	: LISTE;											--| CHAQUE UNITE FOURNIE DOIT ETRE COMPILEE DEPUIS CE TEXTE
    E	: ENTREE;											--| ET A JOUR
  begin
    if  T = null  then
      DERNIER_MOTIF := COPIE( "NOT A LOADED SOURCE" );
      return TRUE;
    end if;
    M := T.FOURNIES;
    while  M /= null  loop
      E := UNITE_DE_NOM( M.EMPREINTE( 1 ), M.FICHIER.all );
      if  E = null  then
        DERNIER_MOTIF := COPIE( M.FICHIER.all & " WAS NEVER COMPILED" );
        return TRUE;
      elsif  NORMAL( E.SOURCE.all ) /= T.NOM.all  or else  E.EMP_SOURCE.all /= T.EMPREINTE.all  then
        DERNIER_MOTIF := COPIE( "THE SOURCE OF " & M.FICHIER.all & " HAS CHANGED" );
        return TRUE;
      elsif  EST_OBSOLETE( E.FICHIER.all )  then
        DERNIER_MOTIF := COPIE( CAUSE( E.FICHIER.all ) );
        return TRUE;
      end if;
      M := M.SUIVANT;
    end loop;
    return FALSE;

  end	EST_A_COMPILER;
	--------------


			-----
  function		MOTIF				return STRING
  is			-----
  begin
    if  DERNIER_MOTIF = null  then
      return "";
    end if;
    return DERNIER_MOTIF( 1 .. DERNIER_MOTIF'LAST );

  end	MOTIF;
	-----


			-------
  procedure		OUBLIER		( SOURCE :STRING )
  is			-------
    T		: TEXTE		:= PREMIER;
    PRECEDENT	: TEXTE;
    NOM		: constant STRING	:= NORMAL( SOURCE );
  begin
    while  T /= null  loop
      if  T.NOM.all = NOM  then
        if  PRECEDENT = null  then
	PREMIER := T.SUIVANT;
        else
	PRECEDENT.SUIVANT := T.SUIVANT;
        end if;
        if  DERNIER = T  then
	DERNIER := PRECEDENT;
        end if;
        ECRIRE;
        PUT_LINE( "Source oublie : " & NOM );
        return;
      end if;
      PRECEDENT := T;
      T := T.SUIVANT;
    end loop;
    PUT_LINE( "Aucun source " & NOM & " dans cette bibliotheque" );
    ORDRE_REFUSE := TRUE;

  end	OUBLIER;
	-------


			------
  procedure		LISTER
  is			------
    T	: TEXTE		:= PREMIER;
    M	: LISTE;
  begin
    PUT_LINE( "Bibliotheque " & CHEMIN.all & " : " & IMAGE( NOMBRE ) & " source(s)" );
    while  T /= null  loop
      if  T.FOURNIES /= null  then
        PUT( T.NOM.all & "  " );
        if  EST_A_COMPILER( T.NOM.all )  then
	PUT_LINE( "A COMPILER - " & MOTIF );
        else
	PUT_LINE( "a jour" );
        end if;
      end if;
      M := T.FOURNIES;
      while  M /= null  loop
        case M.EMPREINTE( 1 ) is
	when 'S'    => PUT( "     specification  " );
	when 'C'    => PUT( "     corps          " );
	when others => PUT( "     sous-unite     " );
        end case;
        PUT_LINE( M.FICHIER.all );
        M := M.SUIVANT;
      end loop;
      T := T.SUIVANT;
    end loop;

  end	LISTER;
	------


			----------------------
  procedure		COMMENCER_CONSTRUCTION
  is			----------------------
  begin
    VERIFIES     := null;										--| LES TEXTES SERONT RELUS UNE FOIS
    CONSTRUCTION := null;

  end	COMMENCER_CONSTRUCTION;
	----------------------


			--------
  function		PREPARER		( PRINCIPAL :STRING )		return BOOLEAN
  is			--------
    NOM_PRINCIPAL	: constant STRING	:= MAJUSCULES( PRINCIPAL );
    ERREUR	: BOOLEAN		:= FALSE;
    T		: TEXTE;
    M		: LISTE;

    procedure	REQUERIR		( T :TEXTE );

		--------
    procedure	SIGNALER		( MESSAGE :STRING )
    is		--------
    begin
      PUT_LINE( "MAKE : " & MESSAGE );
      ERREUR := TRUE;

    end	SIGNALER;
	--------

		--------------
    procedure	REQUERIR_UNITE	( NOM :STRING; POUR :STRING )
    is		--------------
      SPEC	: TEXTE		:= FOURNISSEUR( 'S', NOM );						--| UNE UNITE NOMMEE PAR WITH, OU LE PRINCIPAL
      CORPS	: TEXTE		:= FOURNISSEUR( 'C', NOM );
      E		: ENTREE;
    begin
      if  SPEC = null  and then  CORPS = null  then							--| AUCUN SOURCE : ELLE DOIT ETRE DEJA COMPILEE (PARENTE,
        E := UNITE_DE_NOM( 'S', NOM );									--| OU UNITE DONT LE SOURCE N'EST PAS CONNU)
        if  E = null  then
	E := UNITE_DE_NOM( 'C', NOM );
        end if;
        if  E = null  then
	SIGNALER( "UNIT " & NOM & " NEEDED BY " & POUR & " IS NEITHER IN A LOADED SOURCE NOR IN THE LIBRARY" );
        elsif  EST_OBSOLETE( E.FICHIER.all )  then
	if  E.LOCALE  then
	  SIGNALER( "UNIT " & NOM & " NEEDED BY " & POUR & " IS OBSOLETE AND ITS SOURCE IS NOT LOADED" );
	else
	  SIGNALER( "UNIT " & NOM & " NEEDED BY " & POUR & " IS OBSOLETE IN PARENT LIBRARY "
		    & E.BIBLIO.all & " - MAKE IT THERE" );
	end if;
        end if;
        return;
      end if;
      REQUERIR( SPEC );
      REQUERIR( CORPS );

    end	REQUERIR_UNITE;
	--------------

		--------
    procedure	REQUERIR		( T :TEXTE )
    is		--------
      M	: LISTE;
      P	: TEXTE;
    begin
      if  T = null  or else  T.UTILE  then
        return;
      end if;
      T.UTILE := TRUE;

      if  not FOURNIT( T, 'S', "_STANDRD" )  then								--| TOUTE UNITE DEPEND DE _STANDRD
        REQUERIR_UNITE( "_STANDRD", T.NOM.all );
      end if;
      M := T.BESOINS;
      while  M /= null  loop
        REQUERIR_UNITE( M.FICHIER.all, T.NOM.all );
        M := M.SUIVANT;
      end loop;

      M := T.FOURNIES;
      while  M /= null  loop
        case M.EMPREINTE( 1 ) is
	when 'S' =>										--| SON CORPS, S'IL Y EN A UN
	  REQUERIR( FOURNISSEUR( 'C', M.FICHIER.all ) );
	when 'C' =>										--| SA SPECIFICATION, S'IL Y EN A UNE
	  REQUERIR( FOURNISSEUR( 'S', M.FICHIER.all ) );
	when others =>										--| LE CORPS PARENT D'UNE SOUS-UNITE
	  P := FOURNISSEUR_DU_CORPS( PARENT( M.FICHIER.all ) );
	  if  P = null  then
	    SIGNALER( "THE PARENT OF SUBUNIT " & M.FICHIER.all & " (" & T.NOM.all & ") IS NOT IN A LOADED SOURCE" );
	  end if;
	  REQUERIR( P );
        end case;
        M := M.SUIVANT;
      end loop;

      M := T.ATTENDUES;										--| LES SOUS-UNITES DE SES SOUCHES
      while  M /= null  loop
        P := FOURNISSEUR( 'U', M.FICHIER.all );
        if  P = null  and then  UNITE_DE_NOM( 'U', M.FICHIER.all ) = null  then
	SIGNALER( "SUBUNIT " & M.FICHIER.all & " NEEDED BY " & T.NOM.all & " IS NOT IN A LOADED SOURCE" );
        end if;
        REQUERIR( P );
        M := M.SUIVANT;
      end loop;

    end	REQUERIR;
	--------

		-----
    function	RELIE		( A :ARC; VERS :TEXTE )		return BOOLEAN
    is		-----
      P	: ARC		:= A;
    begin
      while  P /= null  loop
        if  P.VERS = VERS  then
	return TRUE;
        end if;
        P := P.SUIVANT;
      end loop;
      return FALSE;

    end	RELIE;
	-----

		-------
    procedure	ARC_DUR		( DE, VERS :TEXTE )
    is		-------
    begin
      if  VERS /= null  and then  VERS /= DE  and then  not RELIE( DE.DURS, VERS )  then
        DE.DURS := ARC_NEUF( VERS, DE.DURS );								--| LOT A1
      end if;

    end	ARC_DUR;
	-------

		-------
    procedure	ARC_MOU		( DE, VERS :TEXTE )
    is		-------
      M	: LISTE;											--| LE CORPS, PUIS LES SOUS-UNITES DE SES SOUCHES
    begin
      if  VERS = null  or else  VERS = DE  or else  RELIE( DE.DURS, VERS )  or else  RELIE( DE.MOUS, VERS )  then
        return;
      end if;
      DE.MOUS := ARC_NEUF( VERS, DE.MOUS );								--| LOT A1
      M := VERS.ATTENDUES;
      while  M /= null  loop
        ARC_MOU( DE, FOURNISSEUR( 'U', M.FICHIER.all ) );
        M := M.SUIVANT;
      end loop;

    end	ARC_MOU;
	-------

		--------------
    procedure	ARCS_DU_BESOIN	( T :TEXTE; NOM :STRING )
    is		--------------
      SPEC	: TEXTE		:= FOURNISSEUR( 'S', NOM );
      CORPS	: TEXTE		:= FOURNISSEUR( 'C', NOM );
    begin
      if  SPEC /= null  then
        ARC_DUR( T, SPEC );
        ARC_MOU( T, CORPS );
      else											--| CORPS DE SOUS-PROGRAMME QUI TIENT LIEU DE SPECIFICATION
        ARC_DUR( T, CORPS );
      end if;

    end	ARCS_DU_BESOIN;
	--------------

		------
    procedure	RELIER		( T :TEXTE )
    is		------
      M	: LISTE;
    begin
      if  not FOURNIT( T, 'S', "_STANDRD" )  then
        ARC_DUR( T, FOURNISSEUR( 'S', "_STANDRD" ) );
        ARC_MOU( T, FOURNISSEUR( 'C', "_STANDRD" ) );
      end if;
      M := T.FOURNIES;
      while  M /= null  loop
        if  M.EMPREINTE( 1 ) = 'C'  then
	ARC_DUR( T, FOURNISSEUR( 'S', M.FICHIER.all ) );
        elsif  M.EMPREINTE( 1 ) = 'U'  then
	ARC_DUR( T, FOURNISSEUR_DU_CORPS( PARENT( M.FICHIER.all ) ) );
        end if;
        M := M.SUIVANT;
      end loop;
      M := T.BESOINS;
      while  M /= null  loop
        ARCS_DU_BESOIN( T, M.FICHIER.all );
        M := M.SUIVANT;
      end loop;

    end	RELIER;
	------

		------------------
    function	TIENT_A_UN_EN_COURS	( T :TEXTE )			return BOOLEAN
    is		-------------------
      A	: ARC		:= T.DURS;								--| T DEPEND-IL, PAR DES ARCS DURS, D'UN SOURCE EN COURS
    begin												--| D'EMISSION ? ALORS L'EMETTRE MAINTENANT FERAIT UN CYCLE
      if  T.MARQUE = EN_COURS  then
        return TRUE;
      elsif  T.MARQUE = EMISE  or else  T.PASSAGE = PASSAGE  then
        return FALSE;
      end if;
      T.PASSAGE := PASSAGE;
      while  A /= null  loop
        if  TIENT_A_UN_EN_COURS( A.VERS )  then
	return TRUE;
        end if;
        A := A.SUIVANT;
      end loop;
      return FALSE;

    end	TIENT_A_UN_EN_COURS;
	-------------------

		-------
    procedure	EMETTRE		( T :TEXTE )
    is		-------
      A	: ARC		:= T.DURS;
    begin
      T.MARQUE := EN_COURS;
      while  A /= null  loop										--| CE QUI DOIT PRECEDER
        if  A.VERS.MARQUE = EN_COURS  then
	SIGNALER( "CIRCULAR DEPENDENCY BETWEEN " & T.NOM.all & " AND " & A.VERS.NOM.all );
        elsif  A.VERS.MARQUE = NEUVE  then
	EMETTRE( A.VERS );
        end if;
        A := A.SUIVANT;
      end loop;
      A := T.MOUS;
      while  A /= null  loop										--| CE QU'IL VAUT MIEUX FAIRE PRECEDER
        if  A.VERS.MARQUE = NEUVE  then
	PASSAGE := PASSAGE + 1;
	if  not TIENT_A_UN_EN_COURS( A.VERS )  then
	  EMETTRE( A.VERS );
	end if;
        end if;
        A := A.SUIVANT;
      end loop;
      T.MARQUE := EMISE;
      CONSTRUCTION := AVEC( CONSTRUCTION, T.NOM.all, "", DURABLE => TRUE );				--| LOT A1 : SURVIT A OUVRIR

    end	EMETTRE;
	-------

  begin
    CONSTRUCTION := null;
    T := PREMIER;
    while  T /= null  loop
      T.UTILE  := FALSE;
      T.DURS   := null;
      T.MOUS   := null;
      T.MARQUE := NEUVE;
      M := T.FOURNIES;										--| UNE UNITE, UN SEUL SOURCE
      while  M /= null  loop
        if  FOURNISSEUR( M.EMPREINTE( 1 ), M.FICHIER.all ) /= T  then
	SIGNALER( "UNIT " & M.FICHIER.all & " IS IN TWO SOURCES : "
		  & FOURNISSEUR( M.EMPREINTE( 1 ), M.FICHIER.all ).NOM.all & " AND " & T.NOM.all );
        end if;
        M := M.SUIVANT;
      end loop;
      T := T.SUIVANT;
    end loop;
    if  ERREUR  then
      return FALSE;
    end if;

    if  NOM_PRINCIPAL = ""  then									--| 1. LES SOURCES UTILES : SANS PRINCIPAL, TOUS
      T := PREMIER;
      while  T /= null  loop
        if  T.FOURNIES /= null  then
	REQUERIR( T );
        end if;
        T := T.SUIVANT;
      end loop;
    elsif  FOURNISSEUR( 'S', NOM_PRINCIPAL ) = null  and then  FOURNISSEUR( 'C', NOM_PRINCIPAL ) = null  then
      SIGNALER( "UNIT " & NOM_PRINCIPAL & " IS NOT IN A LOADED SOURCE" );
      return FALSE;
    else
      REQUERIR_UNITE( NOM_PRINCIPAL, "MAKE" );
    end if;
    if  ERREUR  then
      return FALSE;
    end if;

    T := PREMIER;											--| 2. LES ARCS
    while  T /= null  loop
      if  T.UTILE  then
        RELIER( T );
      end if;
      T := T.SUIVANT;
    end loop;

    T := PREMIER;											--| 3. L'ORDRE
    while  T /= null  loop
      if  T.UTILE  and then  T.MARQUE = NEUVE  then
        EMETTRE( T );
      end if;
      T := T.SUIVANT;
    end loop;
    return not ERREUR;

  end	PREPARER;
	--------


			-------------------
  function		NOMBRE_A_CONSTRUIRE			return NATURAL
  is			-------------------
    M	: LISTE		:= CONSTRUCTION;
    N	: NATURAL		:= 0;
  begin
    while  M /= null  loop
      N := N + 1;
      M := M.SUIVANT;
    end loop;
    return N;

  end	NOMBRE_A_CONSTRUIRE;
	-------------------


			------------
  function		A_CONSTRUIRE	( RANG :POSITIVE )			return STRING
  is			------------
    M	: LISTE		:= CONSTRUCTION;
  begin
    for  I in 2 .. RANG  loop
      M := M.SUIVANT;
    end loop;
    return M.FICHIER( 1 .. M.FICHIER'LAST );

  end	A_CONSTRUIRE;
	------------

	-------
end	SOURCES;
	-------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
