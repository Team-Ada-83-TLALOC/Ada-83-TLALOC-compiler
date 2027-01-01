------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
		--------------------------------------------------------------------------------
		--	C A T A L O G U E   D E   B I B L I O T H E Q U E
		--
		--	Le catalogue decrit les unites d'une bibliotheque ADA__LIB : une entree
		--	par unite ecrite par WRITE_LIB. Il vit dans le fichier texte ADA__LIB.CAT
		--	du repertoire de la bibliotheque, une information par ligne, une lettre
		--	en premiere colonne. LE CATALOGUE FAIT FOI : un fichier DIANA sans entree
		--	n'est pas dans la bibliotheque.
		--
		--	V 4			version du format (premiere ligne) ; V 3 se lit encore
		--	L chemin		bibliotheque parente, en lecture seule (0 a n lignes) :
		--				repertoire de son projet, absolu ou relatif au projet courant
		--	U fichier		ouvre une entree ; cle : nom du fichier DIANA
		--	N nom			nom complet de l'unite (PARENT.S1.S2 pour une sous-unite)
		--	G genre		deux lettres : nature S spec, C corps, U sous-unite ;
		--			sorte P paquetage, R sous-programme, G generique,
		--			I instanciation, T tache
		--	F source		fichier source, tel que donne a COMPILE
		--	H empreinte	empreinte du texte source (fichier entier)
		--	E empreinte	empreinte de l'unite : hachage du fichier DIANA ecrit
		--	T numero		estampille : numero d'ordre de la compilation (information)
		--	A etat		J compilee, N jamais compilee (etape 3)
		--	D fichier empreinte	dependance directe et l'empreinte qu'elle avait
		--	S fichier		souche : sous-unite attendue par ce corps
		--	X C			la specification exige un corps
		--
		--	Lot 114, apres les unites, une section par source connu (releve) :
		--	P source		ouvre la section ; le fichier source, relatif au projet
		--	H empreinte	empreinte de son texte au moment du releve
		--	O nature nom	unite qu'il fournit : S specification, C corps, U sous-unite
		--	W nom		unite nommee par une clause WITH
		--	B nom		sous-unite annoncee par une souche
		--
		--	Une lettre inconnue est ignoree a la lecture. Le paquetage ne depend
		--	que de TEXT_IO : il s'emploie sans fichier d'arbre DIANA.
		--
		--	PARENTES (LOT 112). Une unite est cherchee dans la bibliotheque courante,
		--	puis dans ses parentes dans l'ordre des lignes L, en profondeur. On n'ecrit
		--	que dans la courante ; une unite d'une parente ne peut pas y etre masquee.
		--
		--	VALIDITE (LOT 110). Une unite est A JOUR si chacune de ses dependances
		--	directes est au catalogue, porte encore l'empreinte notee, n'est pas en
		--	cours de compilation, et est elle-meme a jour. Sinon elle est OBSOLETE.
		--	L'etat est calcule a la demande, jamais range.
		--
		--	Emploi par une compilation :
		--	  OUVRIR, NOTER_SOURCE			(pilote)
		--	  HACHER_LIGNE par ligne lue			(PAR_PHASE)
		--	  NOTER_EN_COURS, NOTER_DEPENDANCE,
		--	  CLORE_DEPENDANCES, par unite		(LIB_PHASE)
		--	  NOTER_UNITE, NOTER_SOUCHE, par unite,
		--	  puis COMMENCER_EMPREINTE, HACHER_MOT,
		--	  FIXER_EMPREINTE par unite ecrite, ECRIRE	(WRITE_LIB)
		---------------------------------------------------------------------------------

					---------
package					CATALOGUE
is					---------

  NOM_DU_FICHIER		: constant STRING	:= "ADA__LIB.CAT";
  VERSION_DU_FORMAT		: constant STRING	:= "4";							--| LOT 114 : SECTIONS P
  VERSION_PRECEDENTE	: constant STRING	:= "3";							--| LUE AUSSI : LE MEME FORMAT SANS SECTION P

  FORMAT_INCONNU		: exception;								--| VERSION OU LIGNE ILLISIBLE : BIBLIOTHEQUE A RECONSTRUIRE

  type ETAT_D_UNITE		is ( ABSENTE, A_JOUR, OBSOLETE );

  ORDRE_REFUSE		: BOOLEAN		:= FALSE;							--| UN REMOVE, PARENT OU LOAD /REMOVE N'A RIEN PU FAIRE :
												--| LE PILOTE LE LIT A LA FIN (CODE DE RETOUR 2)


  procedure OUVRIR			( CHEMIN_BIBLIO :STRING );						--| LIT LE CATALOGUE (ABSENT : CATALOGUE VIDE)
  procedure ECRIRE;											--| RECRIT LE CATALOGUE


			-- EMPREINTE DU TEXTE SOURCE

  procedure NOTER_SOURCE		( SOURCE :STRING );							--| SOURCE DE LA COMPILATION, EMPREINTE REMISE A ZERO
  procedure HACHER_LIGNE		( LIGNE :STRING );							--| UNE LIGNE DU SOURCE, DANS L'ORDRE DE LECTURE
  function  TEXTE_EN_COURS					return STRING;			--| LOT 7 : LE MEME, VU DU REPERTOIRE ADA__LIB
  function  EMPREINTE_DU_SOURCE					return STRING;			--| DIX CHIFFRES DE BASE 32


			-- EMPREINTE D'UNE UNITE : LES MOTS DE 16 BITS DE SON FICHIER DIANA

  procedure COMMENCER_EMPREINTE;
  procedure HACHER_MOT		( MOT :NATURAL );							--| 0 .. 65535
  function  EMPREINTE_CALCULEE					return STRING;			--| DIX CHIFFRES DE BASE 32


			-- UNE COMPILATION

  procedure NOTER_EN_COURS		( FICHIER :STRING );						--| UNITE DE LA COMPILATION : SES DEPENDANTS SONT OBSOLETES
  procedure NOTER_DEPENDANCE		( DE :STRING );							--| DEPENDANCE DIRECTE DE L'UNITE EN COURS D'ANALYSE
  procedure CLORE_DEPENDANCES		( FICHIER :STRING );						--| LES DEPENDANCES NOTEES SONT CELLES DE FICHIER
  procedure NOTER_UNITE		( FICHIER, NOM, GENRE :STRING );					--| CREE OU REMPLACE L'ENTREE D'UNE UNITE A ECRIRE
  procedure NOTER_CORPS_EXIGE		( FICHIER :STRING );						--| LA SPECIFICATION FICHIER DEMANDE UN CORPS (LRM 7.1)
  procedure NOTER_SOUCHE		( FICHIER, SOUCHE :STRING );						--| SOUS-UNITE ATTENDUE PAR LE CORPS FICHIER
  procedure FIXER_EMPREINTE		( FICHIER, EMPREINTE :STRING );					--| UNITE ECRITE : SON EMPREINTE, CELLES DE SES DEPENDANCES


			-- INTERROGATION

  function  ETAT			( FICHIER :STRING )			return ETAT_D_UNITE;
  function  EST_A_JOUR		( FICHIER :STRING )			return BOOLEAN;			--| ETAT = A_JOUR, SANS OPERATEUR A RENDRE VISIBLE
  function  EST_OBSOLETE		( FICHIER :STRING )			return BOOLEAN;
  function  CAUSE			( FICHIER :STRING )			return STRING;			--| D'UNE UNITE OBSOLETE : "Q.DCL WAS RECOMPILED"
  function  GENRE			( FICHIER :STRING )			return STRING;			--| "" SI ABSENTE
  function  CHEMIN_DE		( FICHIER :STRING )			return STRING;			--| REPERTOIRE OU LIRE CE FICHIER DE BIBLIOTHEQUE
  function  PREFIXE_DE		( FICHIER :STRING )			return STRING;			--| LE MEME VU DU REPERTOIRE COURANT ("" SI LOCALE)
  function  SOURCE_DE		( FICHIER :STRING )			return STRING;			--| LOT 7 : SON TEXTE SOURCE, VU DU REPERTOIRE ADA__LIB COURANT
  function  PARENTE_DE		( FICHIER :STRING )			return STRING;			--| LA PARENTE QUI A DEJA CETTE UNITE, "" SINON
  function  NOMBRE_D_UNITES						return NATURAL;
  function  FERMETURE_A_JOUR		( PRINCIPAL :STRING )		return BOOLEAN;			--| BIND : PARCOURT LA FERMETURE DU FICHIER PRINCIPAL,
												--| SIGNALE CE QUI MANQUE OU EST OBSOLETE
  procedure ORDONNER		( PRINCIPAL :STRING );						--| BIND : LES .FINC DE LA FERMETURE, DANS L'ORDRE D'ELABORATION
  function  NOMBRE_A_INCLURE						return NATURAL;
  function  A_INCLURE		( RANG :POSITIVE )			return STRING;


			-- COMMANDES

  procedure LISTER			( MOTIF :STRING := ""; DEPENDANCES :BOOLEAN := FALSE;			--| MOTIF : NOM D'UNITE OU DE FICHIER, VIDE = TOUT
				  TOUTES :BOOLEAN := FALSE );						--| TOUTES : AUSSI LES UNITES DES PARENTES
  procedure AJOUTER_PARENTE		( PROJET :STRING );							--| REPERTOIRE D'UN PROJET (CELUI QUI CONTIENT ADA__LIB),
  procedure RETIRER_PARENTE		( PROJET :STRING );							--| ABSOLU OU RELATIF AU REPERTOIRE DU PROJET COURANT
  procedure RETIRER			( NOM :STRING );							--| L'UNITE NOM : SPEC, CORPS, SOUS-UNITES, ET LEURS FICHIERS

  function  IMAGE			( N :INTEGER )			return STRING;			--| SANS LE BLANC DE TETE


			-------
  package			SOURCES
  is			-------
		--| LOT 114. LES SOURCES CONNUS DE LA BIBLIOTHEQUE COURANTE ET L'ORDRE DE LEUR
		--| COMPILATION (ORDRES LOAD ET MAKE). VOIR LE CORPS, CATALOGUE-SOURCES.ADB.


			-- RELEVE D'UN SOURCE, APRES NOTER_SOURCE ET L'ANALYSE SYNTAXIQUE (SRC_PHASE)

    procedure COMMENCER_RELEVE;									--| CREE OU REMPLACE LE RELEVE DU SOURCE EN COURS
    procedure NOTER_FOURNIE		( NATURE :CHARACTER; NOM :STRING );					--| UNITE DU SOURCE : 'S', 'C' OU 'U' ET SON NOM COMPLET
    procedure NOTER_BESOIN		( NOM :STRING );							--| UNITE NOMMEE PAR UNE CLAUSE WITH
    procedure NOTER_ATTENDUE		( NOM :STRING );							--| SOUS-UNITE ANNONCEE PAR UNE SOUCHE (NOM COMPLET)


			-- INTERROGATION

    function  NOMBRE						return NATURAL;
    function  EST_CONNU		( SOURCE :STRING )			return BOOLEAN;
    function  EST_MODIFIE		( SOURCE :STRING )			return BOOLEAN;			--| LE TEXTE N'EST PLUS CELUI DU RELEVE (IL EST RELU)
    function  EST_A_COMPILER		( SOURCE :STRING )			return BOOLEAN;			--| UNE DE SES UNITES N'EST PAS COMPILEE DEPUIS CE TEXTE,
    function  MOTIF							return STRING;			--| OU EST OBSOLETE ; MOTIF DIT POURQUOI


			-- ORDRE MAKE

    procedure COMMENCER_CONSTRUCTION;									--| LES TEXTES SERONT RELUS, UNE FOIS CHACUN
    function  PREPARER		( PRINCIPAL :STRING )		return BOOLEAN;			--| SOURCES UTILES AU PRINCIPAL, ORDONNES ; FAUX : ERREUR DITE
    function  NOMBRE_A_CONSTRUIRE					return NATURAL;
    function  A_CONSTRUIRE		( RANG :POSITIVE )			return STRING;			--| LE RESULTAT SURVIT A OUVRIR


			-- COMMANDES

    procedure LISTER;										--| LES SOURCES, LEURS UNITES, CE QUI EST A COMPILER
    procedure OUBLIER		( SOURCE :STRING );							--| RETIRE UN SOURCE CONNU (SES UNITES COMPILEES RESTENT)


			-- RESERVE AU CATALOGUE : LECTURE ET ECRITURE DES SECTIONS P

    procedure VIDER;
    procedure LIRE_LIGNE		( LETTRE :CHARACTER; ARGUMENT :STRING );
    procedure ECRIRE_SECTION;

	-------
  end	SOURCES;
	-------

	---------
end	CATALOGUE;
	---------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
