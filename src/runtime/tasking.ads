------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with SYSTEM;
			-------
	package		TASKING
			-------
is
			-- Noyau des taches Ada 83, d'apres le modele de J.-P. Rosen (these ENST, 1986).
			-- Le code engendre pour les taches est de l'Ada sequentiel qui appelle ce paquetage.
			-- Rien ici ne depend de la machine : tout passe par la LLIR (services CTX_SAVE et
			-- CTX_RESTORE de LLIR_hardware_support V8).
			--
			-- Lot N1 : creation, activation, maitres, terminaison, delay, appel d'entree et accept.
			-- Lot N2 : attente selective, appels conditionnels et temporises, priorites.
			-- Lot N3 : alternative TERMINATE, avortement, exception dans un corps d'accept.
			-- Lot E1 : parametres scalaires seulement (les appels sont emis par l'expanseur).

  TAILLE_MINIMALE	:constant		:= 32_768;							-- plancher de 'STORAGE_SIZE
  TAILLE_PAR_DEFAUT		:constant	:= 131_072;						-- octets : piles et co-pile d'une tache


			-- 1. LES TACHES

  type TACHE		is private;								-- valeur d'un objet tache
  subtype LISTE_D_ACTIVATION	is TACHE;								-- taches creees ensemble, activees ensemble

  type PATRON_DE_TACHE	is record									-- elabore avec le type tache
			  CORPS	: SYSTEM.ADDRESS;							-- procedure sans parametre, qui finit par ACHEVER
			  ENTREES	: NATURAL;							-- nombre d'entrees, familles deployees
			  PRIORITE	: SYSTEM.PRIORITY;
			  TAILLE	: NATURAL;							-- octets ; 0 : TAILLE_PAR_DEFAUT
			end record;

  SANS_FIN		:constant DURATION	:= DURATION'LAST;

			-- Appelee par le programme lie (BIND), apres le retour du programme principal : attend
			-- les taches des paquetages de bibliotheque. Doit rester le PREMIER sous-programme
			-- declare ici : BIND l'appelle par son etiquette, FIN_DU_PROGRAMME_L1.
  procedure FIN_DU_PROGRAMME;

  function  MOI								return TACHE;		-- la tache qui s'execute

			-- Creation et activation (LRM 9.3). CREER_TACHE doit etre appelee directement par le
			-- code du createur : c'est son display que recoit la tache.
  procedure CREER_TACHE	( T	:out TACHE;
			  PATRON	:PATRON_DE_TACHE;
			  LISTE	:in out LISTE_D_ACTIVATION );
			-- Les memes pour l'expanseur : la tache creee est aussi la nouvelle tete de la liste.
			-- NOUVELLE_TACHE_DE : tache creee par un allocateur, dont le maitre est celui du type
			-- acces (LRM 9.4), releve a l'elaboration de ce type par MOI et NIVEAU_DE_MAITRE.
  function  NOUVELLE_TACHE	( PATRON	:PATRON_DE_TACHE;
			  LISTE	:LISTE_D_ACTIVATION )			return TACHE;
  function  NOUVELLE_TACHE_DE	( PATRON	:PATRON_DE_TACHE;
			  LISTE	:LISTE_D_ACTIVATION;
			  MAITRE	:TACHE;
			  NIVEAU	:NATURAL )			return TACHE;
  function  NIVEAU_DE_MAITRE						return NATURAL;
  procedure ACTIVER		( LISTE	:in out LISTE_D_ACTIVATION );					-- leve TASKING_ERROR si une activation echoue

			-- Enveloppe d'un corps de tache : apres ses declarations, sur exception non traitee, a la fin.
  procedure FIN_D_ACTIVATION	( REUSSIE	:BOOLEAN );
  procedure EXCEPTION_NON_TRAITEE;
  procedure ACHEVER;										-- attend les dependantes, termine ; ne revient pas

			-- Constructions maitresses (LRM 9.4) : bloc ou sous-programme qui peut avoir des dependantes.
  procedure ENTRER_MAITRE;
  procedure QUITTER_MAITRE;										-- attend les dependantes de la construction

			-- Rendez-vous (LRM 9.5). L'appelant donne l'adresse du bloc de ses parametres.
  procedure APPELER		( T		:TACHE;
			  ENTREE		:POSITIVE;
			  PARAMETRES	:SYSTEM.ADDRESS );
  procedure ACCEPTER		( ENTREE		:POSITIVE;
			  PARAMETRES	:out SYSTEM.ADDRESS );
  procedure FIN_DE_RENDEZ_VOUS;
  procedure FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;								-- dans le traite-exception OTHERS qui enveloppe le
												-- corps d'un accept ; suivie de RAISE (LRM 11.5)
			-- Appel conditionnel ou temporise (LRM 9.7.2, 9.7.3). DELAI <= 0.0 : appel conditionnel.
  procedure APPELER_AVANT	( T		:TACHE;
			  ENTREE		:POSITIVE;
			  PARAMETRES	:SYSTEM.ADDRESS;
			  DELAI		:DURATION;
			  ACCEPTEE	:out BOOLEAN );						-- FALSE : l'appel est annule

			-- Attente selective (LRM 9.7.1). D'abord OUVRIR pour chaque alternative ACCEPT dont la
			-- garde est vraie, RANG etant son rang dans l'instruction ; puis SELECTIONNER.
			-- DELAI : SANS_FIN s'il n'y a ni DELAY ouvert ni ELSE ; 0.0 pour ELSE ; sinon le plus
			-- court des DELAY ouverts. TERMINAISON : une alternative TERMINATE est ouverte (la
			-- tache peut alors terminer, et SELECTIONNER ne revient pas). CHOISIE : rang de
			-- l'alternative acceptee, ou 0 si c'est le DELAY ou le ELSE. PROGRAM_ERROR si rien
			-- n'est ouvert.
  procedure OUVRIR		( RANG		:POSITIVE;
			  ENTREE		:POSITIVE );
  procedure SELECTIONNER	( DELAI		:DURATION;
			  TERMINAISON	:BOOLEAN;
			  CHOISIE		:out NATURAL;
			  PARAMETRES	:out SYSTEM.ADDRESS );

			-- Avortement (LRM 9.10) : DESIGNER pour chaque tache nommee, puis AVORTER.
  procedure DESIGNER	( T	:TACHE );
  procedure AVORTER;

  procedure ATTENDRE		( DELAI	:DURATION );							-- delay (LRM 9.6)
  function  SANS_DELAI						return DURATION;		-- SANS_FIN, pour l'expanseur
  procedure FIXER_PRIORITE	( PRIORITE :SYSTEM.PRIORITY );					-- pragma PRIORITY du programme principal

			-- Attributs (LRM 9.9)
  function  APPELABLE	( T	:TACHE )				return BOOLEAN;		-- T'CALLABLE
  function  TERMINEE		( T	:TACHE )				return BOOLEAN;		-- T'TERMINATED
  function  NOMBRE_D_APPELANTS	( ENTREE	:POSITIVE )			return NATURAL;		-- E'COUNT, dans le corps de la tache


			-- 2. LES POINTS D'EXECUTION (couche basse, lot T1 ; temoin points1)

  type POINT		is private;

  function  POINT_COURANT						return POINT;

  function  CREER		( ENTREE	:SYSTEM.ADDRESS;					-- P'ADDRESS d'une procedure sans parametre,
			  TAILLE	:NATURAL	:= TAILLE_PAR_DEFAUT )	return POINT;		-- qui ne doit jamais revenir

  procedure BASCULER	( VERS	:POINT );							-- quitte le point courant, reprend VERS ;
												-- revient quand un autre point bascule vers lui
private

  type DESCRIPTEUR;
  type POINT		is access DESCRIPTEUR;

  type BLOC_DE_CONTROLE;
  type TACHE		is access BLOC_DE_CONTROLE;


end	TASKING;
	-------
