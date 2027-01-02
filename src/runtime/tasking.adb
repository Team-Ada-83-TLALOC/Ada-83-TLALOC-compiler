------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with MACHINE_CODE, CALENDAR, APPELS_SYSTEME;
use  MACHINE_CODE;
			-------
	package body	TASKING
			-------
is

			-- CONTEXTE : le bloc de CTX_SAVE / CTX_RESTORE (24 mots), suivi des deux cellules du
			-- niveau 0 propres a chaque tache, que le run-time echange a la commutation (V8, §7).

  PC		:constant	:=  0;									-- point de reprise
  DSP		:constant	:=  1;									-- sommet de la pile data
  RSP		:constant	:=  2;									-- sommet de la pile des retours
  CFP		:constant	:=  3;									-- frame de co-pile
  CSP		:constant	:=  4;									-- sommet de co-pile
  DR		:constant	:=  5;
  LIM_DSP		:constant	:=  6;
  LIM_RSP		:constant	:=  7;
  LIM_CSP		:constant	:=  8;
  DISPLAY		:constant	:=  9;									-- DISPLAY[0..14] : mots 9 a 23
  EXC_TOP		:constant	:= 24;									-- STANDARD.EXCEPTIONS_TOP_CTX de la tache
  EXC_CURRENT	:constant	:= 25;									-- STANDARD.EXCEPTIONS_CURRENT de la tache

  R_DSP		:constant	:= 1024;								-- reserves gelees par la V8 ([Q14])
  R_RSP		:constant	:=  256;
  R_CSP		:constant	:= 1024;

  OCTETS_PAR_MOT	:constant	:= 8;									-- lot 8 : comp_PREDEFS_P32 met 4

  type CONTEXTE		is array( 0 .. 25 ) of LONG_INTEGER;

  type BLOC		is array( NATURAL range <> ) of LONG_INTEGER;
  type ACCES_BLOC		is access BLOC;

  type DESCRIPTEUR		is record
			  CTX	: CONTEXTE;
			  MEMOIRE	: ACCES_BLOC;							-- piles et co-pile ; null pour le principal
			  TAILLE	: NATURAL;							-- octets de MEMOIRE
			  SUIVANT	: POINT;								-- liste des blocs libres, ou a rendre
			end record;

  COURANT		: POINT;
  LIBRES		: POINT;										-- points de taches terminees, a reemployer
  A_RENDRE		: POINT;										-- points dont la tache vient de terminer


			-- LES TACHES

  type STATUT_DE_TACHE	is ( NON_ACTIVEE,								-- creee, pas encore activee
			     EN_ACTIVATION,								-- elabore la partie declarative de son corps
			     ACTIVE,
			     ATTEND_ACTIVATIONS,							-- a active des taches, attend qu'elles aient fini
			     APPELANTE,								-- a appele une entree
			     EN_SELECTION,								-- attend un appel sur une entree ouverte
			     EN_SELECTION_TERMINATE,							-- de meme, avec une alternative TERMINATE ouverte
			     EN_DELAI,
			     ATTEND_DEPENDANTES,							-- quitte une construction maitresse
			     ACHEVEE,									-- corps fini, attend ses dependantes
			     ANORMALE,									-- avortee, pas encore terminee
			     TERMINEE );

  type EVENEMENT_DE_TACHE	is ( AUCUN, ACTIVATIONS_FINIES, APPEL_RECU, FIN_DU_RENDEZ_VOUS, ERREUR_DE_TACHE,
			     ECHEANCE_ATTEINTE, DEPENDANTES_FINIES );

  type FILE_D_ENTREE	is record
			  PREMIER	: TACHE;
			  DERNIER	: TACHE;
			  OUVERTE	: BOOLEAN;							-- la tache attend un appel sur cette entree
			  RANG	: NATURAL;							-- de son alternative dans l'attente selective
												-- en preparation ; 0 : elle n'y figure pas
			end record;
  type TABLE_D_ENTREES	is array( POSITIVE range <> ) of FILE_D_ENTREE;
  type ACCES_ENTREES	is access TABLE_D_ENTREES;

  type BLOC_DE_CONTROLE	is record
			  PT		: POINT;
			  STATUT		: STATUT_DE_TACHE;
			  EVENEMENT	: EVENEMENT_DE_TACHE;					-- pourquoi elle a ete rechauffee
			  FROIDE		: BOOLEAN;						-- ni chaude ni prise
			  SUIVANT		: TACHE;							-- file chaude, ou file d'une entree
			  PRIORITE	: NATURAL;						-- courante : relevee pendant un rendez-vous
			  PRIORITE_AVANT	: NATURAL;						-- appelant servi : celle du serveur avant le rendez-vous
			  ATTENDUS	: NATURAL;						-- evenements encore attendus (activations)
			  ECHEC		: BOOLEAN;						-- une activation attendue a echoue

			  MAITRE		: TACHE;							-- tache maitresse
			  NIVEAU_MAITRE	: NATURAL;						-- rang de la construction maitresse dans MAITRE
			  FRERE		: TACHE;							-- dependante suivante du meme maitre
			  FILLES		: TACHE;							-- premiere dependante
			  PROFONDEUR	: NATURAL;						-- constructions maitresses ouvertes
			  ACTIVATRICE	: TACHE;							-- celle qui attend la fin de l'activation
			  A_ACTIVER	: TACHE;							-- suivante de la liste d'activation

			  NB_ENTREES	: NATURAL;
			  ENTREES		: ACCES_ENTREES;
			  SERVIS		: TACHE;							-- pile des appelants en cours de service
			  SERVI_SUIVANT	: TACHE;
			  PARAMETRES	: SYSTEM.ADDRESS;					-- bloc des parametres de l'appel en cours
			  SERVEUR		: TACHE;							-- appelante en file : la tache et l'entree appelees
			  ENTREE_APPELEE	: NATURAL;
			  ERREUR		: BOOLEAN;						-- TASKING_ERROR a lever au reveil
			  EN_SERVICE	: BOOLEAN;						-- appelante : son rendez-vous est en cours
			  EXCEPTION_RECUE	: SYSTEM.ADDRESS;					-- exception du corps d'accept, a lever au reveil
			  PATRON		: SYSTEM.ADDRESS;					-- le patron de son type : l'adresse de son corps
												-- n'y est lue qu'a l'activation (LRM 3.9)
			  DESIGNEES	: TACHE;							-- taches nommees par son ABORT en preparation
			  DESIGNEE_SUIVANTE	: TACHE;

			  ECHEANCE	: DURATION;
			  EN_HORLOGE	: BOOLEAN;
			  HORLOGE_SUIVANTE	: TACHE;
			end record;

  PRIORITE_PAR_DEFAUT	:constant	:= 5;
  subtype RANG_DE_PRIORITE	is NATURAL range 0 .. 10;

  type FILES_CHAUDES	is array( RANG_DE_PRIORITE ) of TACHE;

  COURANTE		: TACHE;										-- [N] par processeur
  PREMIERE_CHAUDE	: FILES_CHAUDES;
  DERNIERE_CHAUDE	: FILES_CHAUDES;
  HORLOGE		: TACHE;										-- echeances, la plus proche en tete
  DEBUT		: CALENDAR.TIME;
  DEBUT_PRIS	: BOOLEAN	:= FALSE;
  CEDER		: BOOLEAN	:= FALSE;									-- une tache plus prioritaire a ete rechauffee


			-- CODE MACHINE (LLIR seulement)

		-------------
  procedure	PHOTOGRAPHIER	( BLK :SYSTEM.ADDRESS )						-- appelee par CREER et CREER_TACHE seulement
  is		-------------
  begin
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -8 );							-- @BLK
    ASM_OP_0'( OPCODE=> SYS_CTX_SAVE );
    ASM_OP_0'( OPCODE=> DROP );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> 0, OFS=> 0 );						-- DISPLAY[1] du createur : l'appelante et cette
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 80 );					-- procedure, de niveau 1, l'ont sauve tour a tour

  end	PHOTOGRAPHIER;
	-------------


		--------
  procedure	COMMUTER	( DE, VERS :SYSTEM.ADDRESS )						-- DE a -8, VERS a -16
  is		--------
  begin
    ASM_OP_S'( OPCODE=> LA, CELLULE=> EXCEPTIONS_TOP_CTX );						-- cellules du niveau 0 de la tache sortante
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 192 );
    ASM_OP_S'( OPCODE=> LA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 200 );
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -8 );
    ASM_OP_0'( OPCODE=> SYS_CTX_SAVE );								-- 0 : on vient de ranger ; 1 : on est repris
    ASM_OP_B'( OPCODE=> BT, CIBLE=> 0 );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> -16, OFS=> 192 );					-- cellules du niveau 0 de la tache entrante
    ASM_OP_S'( OPCODE=> SA, CELLULE=> EXCEPTIONS_TOP_CTX );
    ASM_OP_3'( OPCODE=> LIA, LVL=> 1, DISP=> -16, OFS=> 200 );
    ASM_OP_S'( OPCODE=> SA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -16 );
    ASM_OP_0'( OPCODE=> SYS_CTX_RESTORE );

  end	COMMUTER;
	--------


		--------------
  procedure	LIRE_EXCEPTION	( DANS :SYSTEM.ADDRESS )						-- identite de l'exception en cours de la tache
  is		--------------
  begin
    ASM_OP_S'( OPCODE=> LA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_3'( OPCODE=> SIA, LVL=> 1, DISP=> -8, OFS=> 0 );

  end	LIRE_EXCEPTION;
	--------------


		-----
  procedure	LEVER	( IDENTITE :SYSTEM.ADDRESS )							-- RAISE d'une exception connue par son identite
  is		-----
  begin
    ASM_OP_2'( OPCODE=> LA, LVL=> 1, OFS=> -8 );
    ASM_OP_S'( OPCODE=> SA, CELLULE=> EXCEPTIONS_CURRENT );
    ASM_OP_R'( OPCODE=> BRA, ETIQUETTE=> EXC_RAISE );

  end	LEVER;
	-----


		-----
  procedure	SORTIR	( CODE :INTEGER )								-- fin du programme
  is		-----
  begin
    ASM_OP_1'( OPCODE=> SYS_EXIT, VAL=> 1 );

  end	SORTIR;
	-----



			-- ========================================================================================
			-- 2. LES POINTS D'EXECUTION
			-- ========================================================================================

			-------------
  function		POINT_COURANT						return POINT
  is			-------------
  begin
    return  COURANT;
  end	POINT_COURANT;
	-------------


			--------
  procedure		BASCULER		( VERS :POINT )
  is			--------
    DE	: POINT	:= COURANT;
  begin
    if  VERS /= DE  then
      COURANT := VERS;
      COMMUTER( DE.CTX'ADDRESS, VERS.CTX'ADDRESS );
    end if;

  end	BASCULER;
	--------


			-------------
  function		NOUVEAU_POINT	( TAILLE :NATURAL )			return POINT		-- un point libre de cette taille, ou un neuf
  is			-------------
    P, AVANT	: POINT;
  begin
    P := LIBRES;
    while  P /= null  loop
      if  P.TAILLE = TAILLE  then
        if  AVANT = null  then  LIBRES := P.SUIVANT;  else  AVANT.SUIVANT := P.SUIVANT;  end if;
        P.SUIVANT := null;
        return  P;
      end if;
      AVANT := P;
      P     := P.SUIVANT;
    end loop;

    P := new DESCRIPTEUR;
    P.MEMOIRE := new BLOC( 0 .. TAILLE / OCTETS_PAR_MOT - 1 );
    P.TAILLE  := TAILLE;
    P.SUIVANT := null;
    return  P;

  end	NOUVEAU_POINT;
	-------------


			--------
  procedure		PREPARER		( P :POINT; ENTREE :SYSTEM.ADDRESS )				-- apres PHOTOGRAPHIER, qui a pris le display
  is			--------
    MOTS	:constant NATURAL	:= P.TAILLE / OCTETS_PAR_MOT;
    HUIT	:constant NATURAL	:= MOTS / 8;							-- un huitieme du bloc, en mots
    M	: ACCES_BLOC	:= P.MEMOIRE;
    BASE	: LONG_INTEGER;
    COP	: LONG_INTEGER;
  begin
    BASE := LONG_INTEGER( M( 0 )'ADDRESS );
    COP  := BASE + LONG_INTEGER( OCTETS_PAR_MOT * 6 * HUIT );							-- co-pile : les deux derniers huitiemes

    P.CTX( PC )	 := LONG_INTEGER( ENTREE );
    P.CTX( DSP )	 := BASE;									-- cellule factice ; le premier push ecrit en BASE + 8
    P.CTX( RSP )	 := COP - COP mod 16;								-- pile des retours : descend depuis la co-pile ;
												-- multiple de 16 : sp d'ARM64 l'exige (lot 5)
    M( 6 * HUIT )	 := COP;									-- cellule de chainage de la co-pile
    P.CTX( CFP )	 := COP;
    P.CTX( CSP )	 := COP + 8;
    P.CTX( DR )	 := 0;
    P.CTX( LIM_DSP ) := BASE + LONG_INTEGER( OCTETS_PAR_MOT * 5 * HUIT ) - R_DSP;				-- pile data : cinq huitiemes
    P.CTX( LIM_RSP ) := BASE + LONG_INTEGER( OCTETS_PAR_MOT * 5 * HUIT ) + R_RSP;				-- retours : un huitieme
    P.CTX( LIM_CSP ) := BASE + LONG_INTEGER( OCTETS_PAR_MOT * MOTS ) - R_CSP;
    P.CTX( EXC_TOP )	   := 0;								-- l'enveloppe d'une tache traite toute exception
    P.CTX( EXC_CURRENT ) := 0;

  end	PREPARER;
	--------


			-----
  function		CREER		( ENTREE	:SYSTEM.ADDRESS;
				  TAILLE	:NATURAL	:= TAILLE_PAR_DEFAUT )	return POINT
  is			-----
    P	: POINT		:= NOUVEAU_POINT( TAILLE );
  begin
    PHOTOGRAPHIER( P.CTX'ADDRESS );									-- le display du createur
    PREPARER( P, ENTREE );
    return  P;

  end	CREER;
	-----


			-- ========================================================================================
			-- 1. LES TACHES
			-- ========================================================================================

			-- 1.1 HORLOGE

			-----
  function		HEURE							return DURATION		-- secondes depuis le premier appel
  is			-----
  begin
    if  not DEBUT_PRIS  then
      DEBUT      := CALENDAR.CLOCK;
      DEBUT_PRIS := TRUE;
    end if;
    return  CALENDAR."-"( CALENDAR.CLOCK, DEBUT );

  end	HEURE;
	-----


			---------------
  procedure		RETIRER_HORLOGE	( T :TACHE )
  is			---------------
    H, AVANT	: TACHE;
  begin
    if  T.EN_HORLOGE  then
      H := HORLOGE;
      while  H /= T  loop
        AVANT := H;
        H     := H.HORLOGE_SUIVANTE;
      end loop;
      if  AVANT = null  then  HORLOGE := T.HORLOGE_SUIVANTE;  else  AVANT.HORLOGE_SUIVANTE := T.HORLOGE_SUIVANTE;  end if;
      T.HORLOGE_SUIVANTE := null;
      T.EN_HORLOGE       := FALSE;
    end if;

  end	RETIRER_HORLOGE;
	---------------


			------------
  procedure		METTRE_HORLOGE	( T :TACHE; ECHEANCE :DURATION )				-- chaine triee, la plus proche en tete
  is			------------
    H, AVANT	: TACHE;
  begin
    T.ECHEANCE := ECHEANCE;
    H := HORLOGE;
    while  H /= null  and then  H.ECHEANCE <= ECHEANCE  loop
      AVANT := H;
      H     := H.HORLOGE_SUIVANTE;
    end loop;
    T.HORLOGE_SUIVANTE := H;
    if  AVANT = null  then  HORLOGE := T;  else  AVANT.HORLOGE_SUIVANTE := T;  end if;
    T.EN_HORLOGE := TRUE;

  end	METTRE_HORLOGE;
	------------


			-- 1.1 bis FILES DES ENTREES

			--------------
  procedure		METTRE_EN_FILE	( T :TACHE; ENTREE :POSITIVE; C :TACHE )			-- C en queue de la file de l'entree de T
  is			--------------
    E	: ACCES_ENTREES	:= T.ENTREES;
  begin
    C.SUIVANT        := null;
    C.SERVEUR        := T;
    C.ENTREE_APPELEE := ENTREE;
    if  E( ENTREE ).PREMIER = null  then
      E( ENTREE ).PREMIER := C;
    else
      E( ENTREE ).DERNIER.SUIVANT := C;
    end if;
    E( ENTREE ).DERNIER := C;

  end	METTRE_EN_FILE;
	--------------


			---------------
  procedure		RETIRER_DE_FILE	( C :TACHE )							-- C quitte la file ou elle attend
  is			---------------
    E		: ACCES_ENTREES	:= C.SERVEUR.ENTREES;
    N		: NATURAL		:= C.ENTREE_APPELEE;
    F, AVANT	: TACHE;
  begin
    F := E( N ).PREMIER;
    while  F /= C  loop
      AVANT := F;
      F     := F.SUIVANT;
    end loop;
    if  AVANT = null  then  E( N ).PREMIER := C.SUIVANT;  else  AVANT.SUIVANT := C.SUIVANT;  end if;
    if  E( N ).DERNIER = C  then
      E( N ).DERNIER := AVANT;
    end if;
    C.SUIVANT        := null;
    C.SERVEUR        := null;
    C.ENTREE_APPELEE := 0;

  end	RETIRER_DE_FILE;
	---------------


			-- 1.2 ORDONNANCEMENT

			-----------
  procedure		METTRE_CHAUDE	( T :TACHE )							-- en queue de la file de sa priorite
  is			-----------
    R	: RANG_DE_PRIORITE	:= T.PRIORITE;
  begin
    T.SUIVANT := null;
    if  PREMIERE_CHAUDE( R ) = null  then
      PREMIERE_CHAUDE( R ) := T;
    else
      DERNIERE_CHAUDE( R ).SUIVANT := T;
    end if;
    DERNIERE_CHAUDE( R ) := T;

  end	METTRE_CHAUDE;
	-----------


			----------
  procedure		RECHAUFFER	( T :TACHE; EVENEMENT :EVENEMENT_DE_TACHE )			-- le SIGNAL de Rosen
  is			----------
  begin
    if  T.FROIDE  then
      T.FROIDE    := FALSE;
      T.EVENEMENT := EVENEMENT;
      RETIRER_HORLOGE( T );
      METTRE_CHAUDE( T );
      if  T.PRIORITE > COURANTE.PRIORITE  then								-- LRM 9.8 : la tache courante cedera la main
        CEDER := TRUE;											-- a la sortie du noyau
      end if;
    end if;

  end	RECHAUFFER;
	----------


			------------------
  procedure		REVEILLER_ECHEANCES
  is			------------------
    T	: TACHE;
    H	: DURATION;
  begin
    if  HORLOGE /= null  then
      H := HEURE;
      while  HORLOGE /= null  and then  HORLOGE.ECHEANCE <= H  loop
        T := HORLOGE;
        if  T.STATUT = APPELANTE  then									-- appel temporise echu : il est annule
          RETIRER_DE_FILE( T );
        end if;
        RECHAUFFER( T, ECHEANCE_ATTEINTE );								-- la retire de la chaine
        RETIRER_HORLOGE( T );										-- meme si elle n'etait pas froide
      end loop;
    end if;

  end	REVEILLER_ECHEANCES;
	------------------


			---------------
  procedure		ETREINTE_FATALE								-- plus rien ne peut s'executer
  is			---------------
    MESSAGE	:constant STRING	:= "TASKING : ETREINTE FATALE, AUCUNE TACHE NE PEUT S'EXECUTER" & ASCII.LF;
    R	: INTEGER;
  begin
    R := APPELS_SYSTEME.ECRIRE( 2, MESSAGE'LENGTH, MESSAGE'ADDRESS );
    SORTIR( 1 );

  end	ETREINTE_FATALE;
	---------------


			----------------
  procedure		RENDRE_LES_POINTS								-- points des taches terminees : on n'est plus
  is			----------------								-- sur leur pile, ils deviennent libres
    P	: POINT;
  begin
    while  A_RENDRE /= null  loop
      P := A_RENDRE;
      A_RENDRE  := P.SUIVANT;
      P.SUIVANT := LIBRES;
      LIBRES    := P;
    end loop;

  end	RENDRE_LES_POINTS;
	----------------


			--------------
  procedure		PASSER_LA_MAIN								-- la tache courante est froide, ou deja dans
  is			--------------								-- une file chaude. [N] passage par le point
    SUIVANTE	: TACHE;									-- du processeur
  begin
    CEDER := FALSE;
    loop
      REVEILLER_ECHEANCES;
      for  R in reverse RANG_DE_PRIORITE  loop
        SUIVANTE := PREMIERE_CHAUDE( R );
        if  SUIVANTE /= null  then
          PREMIERE_CHAUDE( R ) := SUIVANTE.SUIVANT;
          SUIVANTE.SUIVANT := null;
          exit;
        end if;
      end loop;
      exit when  SUIVANTE /= null;
      if  HORLOGE = null  then
        ETREINTE_FATALE;
      end if;											-- sinon : attente active de la premiere echeance
    end loop;

    if  SUIVANTE /= COURANTE  then
      COURANTE := SUIVANTE;
      BASCULER( SUIVANTE.PT );									-- revient quand cette tache est reprise
      RENDRE_LES_POINTS;
    end if;

  end	PASSER_LA_MAIN;
	--------------


			---------
  procedure		REFROIDIR		( STATUT :STATUT_DE_TACHE )					-- le WAIT de Rosen : seul endroit ou une tache
  is			---------								-- quitte son point en restant froide
    T	: TACHE		:= COURANTE;
    AVANT	: STATUT_DE_TACHE	:= T.STATUT;
  begin
    T.STATUT    := STATUT;
    T.EVENEMENT := AUCUN;
    T.FROIDE    := TRUE;
    PASSER_LA_MAIN;
    T.STATUT    := AVANT;

  end	REFROIDIR;
	---------


			------------
  procedure		ENTRER_NOYAU								-- [N] verrou ; lot N3 : avortement demande
  is			------------
  begin
    RENDRE_LES_POINTS;
    REVEILLER_ECHEANCES;

  end	ENTRER_NOYAU;
	------------


			------------
  procedure		SORTIR_NOYAU								-- [N] verrou. Cede la main si une tache plus
  is			------------								-- prioritaire est devenue chaude (LRM 9.8)
    MOI	: TACHE		:= COURANTE;
    R	: RANG_DE_PRIORITE	:= MOI.PRIORITE;
  begin
    if  CEDER  then
      MOI.SUIVANT := PREMIERE_CHAUDE( R );								-- reste chaude, en tete de sa file
      PREMIERE_CHAUDE( R ) := MOI;
      if  MOI.SUIVANT = null  then
        DERNIERE_CHAUDE( R ) := MOI;
      end if;
      PASSER_LA_MAIN;
    end if;

  end	SORTIR_NOYAU;
	------------


			---
  function		MOI							return TACHE
  is			---
  begin
    return  COURANTE;
  end	MOI;
	---


			-- 1.2 bis FIN DE VIE : TERMINAISON PAR LE MAITRE, AVORTEMENT

  procedure	TUER		( T :TACHE );								-- corps plus bas


			-----
  function		FINIE		( T :TACHE )				return BOOLEAN		-- ne peut plus accepter d'appel
  is			-----
  begin
    return  T.STATUT = ACHEVEE  or else  T.STATUT = TERMINEE  or else  T.STATUT = ANORMALE;
  end	FINIE;
	-----


			----------------
  procedure		PREVENIR_MAITRES	( T :TACHE )						-- T vient de terminer, ou d'attendre sur un
  is			----------------							-- TERMINATE : le premier ancetre qui attend ses
    A	: TACHE	:= T.MAITRE;									-- dependantes doit refaire ses comptes
  begin
    while  A /= null  and then  A.FROIDE  and then  A.STATUT = EN_SELECTION_TERMINATE  loop
      A := A.MAITRE;
    end loop;
    if  A /= null  and then  A.FROIDE
        and then  ( A.STATUT = ATTEND_DEPENDANTES  or else  A.STATUT = ACHEVEE )  then
      RECHAUFFER( A, DEPENDANTES_FINIES );
    end if;

  end	PREVENIR_MAITRES;
	----------------


			--------------
  procedure		FIN_D_ANORMALE	( C :TACHE )							-- le rendez-vous d'une cliente avortee est fini :
  is			--------------								-- son ancetre anormal le plus lointain est
    A	: TACHE	:= C;										-- avorte de nouveau (Rosen, ch. IV, 7.3)
  begin
    while  A.MAITRE /= null  and then  A.MAITRE.STATUT = ANORMALE  loop
      A := A.MAITRE;
    end loop;
    TUER( A );

  end	FIN_D_ANORMALE;
	--------------


			---------------------
  procedure		REFUSER_LES_APPELANTS	( T :TACHE )						-- T n'acceptera plus : TASKING_ERROR chez ses
  is			---------------------							-- appelants, en file ou en cours de service
    E	: ACCES_ENTREES	:= T.ENTREES;
    C, S	: TACHE;
  begin
    for  I in 1 .. T.NB_ENTREES  loop									-- LRM 9.5(16)
      C := E( I ).PREMIER;
      E( I ).PREMIER := null;
      E( I ).DERNIER := null;
      E( I ).OUVERTE := FALSE;
      while  C /= null  loop
        S := C.SUIVANT;
        C.SUIVANT := null;
        C.SERVEUR := null;
        C.ERREUR  := TRUE;
        RECHAUFFER( C, ERREUR_DE_TACHE );
        C := S;
      end loop;
    end loop;

    C := T.SERVIS;											-- LRM 11.5(3)
    T.SERVIS := null;
    while  C /= null  loop
      S := C.SERVI_SUIVANT;
      C.SERVI_SUIVANT := null;
      C.EN_SERVICE    := FALSE;
      if  C.STATUT = ANORMALE  then
        FIN_D_ANORMALE( C );
      else
        C.ERREUR := TRUE;
        RECHAUFFER( C, ERREUR_DE_TACHE );
      end if;
      C := S;
    end loop;

  end	REFUSER_LES_APPELANTS;
	---------------------


			--------------
  procedure		RETIRER_CHAUDE	( T :TACHE )							-- T quitte la file chaude ou elle attend
  is			--------------
    F, AVANT	: TACHE;
  begin
    for  R in RANG_DE_PRIORITE  loop
      F     := PREMIERE_CHAUDE( R );
      AVANT := null;
      while  F /= null  loop
        if  F = T  then
          if  AVANT = null  then  PREMIERE_CHAUDE( R ) := T.SUIVANT;  else  AVANT.SUIVANT := T.SUIVANT;  end if;
          if  DERNIERE_CHAUDE( R ) = T  then
            DERNIERE_CHAUDE( R ) := AVANT;
          end if;
          T.SUIVANT := null;
          return;
        end if;
        AVANT := F;
        F     := F.SUIVANT;
      end loop;
    end loop;

  end	RETIRER_CHAUDE;
	--------------


			---------------
  procedure		RENDRE_LE_POINT	( T :TACHE )							-- T est terminee
  is			---------------
  begin
    if  T.PT /= null  then
      if  T = COURANTE  then										-- on est encore sur sa pile : rendue par la
        T.PT.SUIVANT := A_RENDRE;									-- tache qui reprendra la main
        A_RENDRE     := T.PT;
      else
        T.PT.SUIVANT := LIBRES;
        LIBRES       := T.PT;
      end if;
      T.PT := null;
    end if;

  end	RENDRE_LE_POINT;
	---------------


			----------
  function		TERMINABLE	( T :TACHE )				return BOOLEAN		-- attend sur un TERMINATE ouvert, et toutes
  is			----------								-- ses dependantes sont terminees ou terminables
    F	: TACHE	:= T.FILLES;									-- (LRM 9.4(8))
  begin
    if  not T.FROIDE  or else  T.STATUT /= EN_SELECTION_TERMINATE  then
      return  FALSE;
    end if;
    while  F /= null  loop
      if  F.STATUT /= TERMINEE  and then  not TERMINABLE( F )  then
        return  FALSE;
      end if;
      F := F.FRERE;
    end loop;
    return  TRUE;

  end	TERMINABLE;
	----------


			----------------------
  procedure		TERMINER_PAR_LE_MAITRE	( T :TACHE )						-- T est terminable et son maitre s'en va
  is			----------------------
    F	: TACHE	:= T.FILLES;
  begin
    while  F /= null  loop
      if  F.STATUT /= TERMINEE  then
        TERMINER_PAR_LE_MAITRE( F );
      end if;
      F := F.FRERE;
    end loop;
    T.STATUT := TERMINEE;
    T.FROIDE := FALSE;
    REFUSER_LES_APPELANTS( T );
    RENDRE_LE_POINT( T );

  end	TERMINER_PAR_LE_MAITRE;
	----------------------


			----
  procedure		TUER		( T :TACHE )							-- avortement (LRM 9.10), algorithme de Rosen.
  is			----									-- [N] la victime peut etre prise ailleurs
    F	: TACHE;
    A	: TACHE;
    VIVANTE	: BOOLEAN	:= T.EN_SERVICE;								-- cliente d'un rendez-vous en cours
  begin
    if  T.STATUT = TERMINEE  then
      return;
    end if;

    F := T.FILLES;											-- 1. ses dependantes
    while  F /= null  loop
      TUER( F );
      if  F.STATUT /= TERMINEE  then
        VIVANTE := TRUE;
      end if;
      F := F.FRERE;
    end loop;

    RETIRER_CHAUDE( T );										-- 2. elle quitte toutes ses chaines
    RETIRER_HORLOGE( T );
    if  T.SERVEUR /= null  then
      RETIRER_DE_FILE( T );
    end if;
    T.FROIDE := FALSE;											-- plus rien ne la rechauffera

    A := T.ACTIVATRICE;											-- avortee pendant son activation : celle qui
    if  A /= null  then											-- l'active ne l'attend plus ; pas de TASKING_ERROR,
      T.ACTIVATRICE := null;										-- LRM 9.3(3) ne le prevoit que pour une exception
      A.ATTENDUS    := A.ATTENDUS - 1;
      if  A.ATTENDUS = 0  and then  A.FROIDE  and then  A.STATUT = ATTEND_ACTIVATIONS  then
        RECHAUFFER( A, ACTIVATIONS_FINIES );
      end if;
    end if;

    REFUSER_LES_APPELANTS( T );										-- 3. ses appelants

    if  VIVANTE  then											-- 4. anormale tant qu'un rendez-vous ou elle est
      T.STATUT := ANORMALE;										-- cliente, ou une de ses dependantes, n'est pas fini
    else
      T.STATUT := TERMINEE;
      RENDRE_LE_POINT( T );
      PREVENIR_MAITRES( T );
    end if;

  end	TUER;
	----


			-- 1.3 CREATION ET ACTIVATION

			-----------
  function		POINT_DE_TACHE	( TAILLE_DEMANDEE :NATURAL )		return POINT		-- le point d'une tache qui se cree, pas encore
  is			--------------								-- photographie
    TAILLE	: NATURAL	:= TAILLE_DEMANDEE;
  begin
    if  TAILLE = 0  then
      TAILLE := TAILLE_PAR_DEFAUT;
    elsif  TAILLE < TAILLE_MINIMALE  then								-- 'STORAGE_SIZE trop petit pour les reserves
      TAILLE := TAILLE_MINIMALE;									-- des trois piles
    else
      TAILLE := ( TAILLE + 63 ) / 64 * 64;
    end if;
    return  NOUVEAU_POINT( TAILLE );

  end	POINT_DE_TACHE;
	--------------


			---------
  function		FABRIQUER		( P			:POINT;
				  PATRON			:PATRON_DE_TACHE;
				  ADRESSE_DU_PATRON	:SYSTEM.ADDRESS;
				  MAITRE			:TACHE;
				  NIVEAU			:NATURAL )	return TACHE
  is			---------
    B	: TACHE;
    E	: ACCES_ENTREES;
  begin
    PREPARER( P, PATRON.CORPS );

    B := new BLOC_DE_CONTROLE;
    B.PT	      := P;
    B.STATUT      := NON_ACTIVEE;
    B.EVENEMENT   := AUCUN;
    B.FROIDE      := TRUE;
    B.SUIVANT     := null;
    B.PRIORITE    := PATRON.PRIORITE;
    B.PRIORITE_AVANT := 0;
    B.SERVEUR     := null;
    B.ENTREE_APPELEE := 0;
    B.ATTENDUS    := 0;
    B.ECHEC	      := FALSE;
    B.MAITRE      := MAITRE;
    B.NIVEAU_MAITRE := NIVEAU;
    B.FRERE	      := MAITRE.FILLES;
    B.FILLES      := null;
    B.PROFONDEUR  := 0;
    B.ACTIVATRICE := null;
    B.A_ACTIVER   := null;
    B.NB_ENTREES  := PATRON.ENTREES;
    B.ENTREES     := null;
    B.SERVIS      := null;
    B.SERVI_SUIVANT := null;
    B.ERREUR      := FALSE;
    B.EN_SERVICE  := FALSE;
    B.EXCEPTION_RECUE := 0;
    B.PATRON      := ADRESSE_DU_PATRON;
    B.DESIGNEES   := null;
    B.DESIGNEE_SUIVANTE := null;
    B.EN_HORLOGE  := FALSE;
    B.HORLOGE_SUIVANTE := null;
    if  PATRON.ENTREES > 0  then
      E := new TABLE_D_ENTREES( 1 .. PATRON.ENTREES );
      for  I in 1 .. PATRON.ENTREES  loop
        E( I ).PREMIER := null;
        E( I ).DERNIER := null;
        E( I ).OUVERTE := FALSE;
        E( I ).RANG    := 0;
      end loop;
      B.ENTREES := E;
    end if;
    MAITRE.FILLES := B;
    return  B;

  end	FABRIQUER;
	---------


		-- Les trois points d'entree de la creation appellent eux-memes PHOTOGRAPHIER : le display
		-- photographie doit etre celui de leur appelant, le createur.


			-----------
  procedure		CREER_TACHE	( T	:out TACHE;
				  PATRON	:PATRON_DE_TACHE;
				  LISTE	:in out LISTE_D_ACTIVATION )
  is			-----------
    B	: TACHE;
    P	: POINT;
  begin
    ENTRER_NOYAU;
    P := POINT_DE_TACHE( PATRON.TAILLE );
    PHOTOGRAPHIER( P.CTX'ADDRESS );									-- le display du createur
    B := FABRIQUER( P, PATRON, PATRON'ADDRESS, COURANTE, COURANTE.PROFONDEUR );
    B.A_ACTIVER := LISTE;										-- en tete : ACTIVER retourne la chaine
    LISTE := B;
    T     := B;

  end	CREER_TACHE;
	-----------


			--------------
  function		NOUVELLE_TACHE	( PATRON	:PATRON_DE_TACHE;
				  LISTE	:LISTE_D_ACTIVATION )			return TACHE
  is			--------------
    B	: TACHE;
    P	: POINT;
  begin
    ENTRER_NOYAU;
    P := POINT_DE_TACHE( PATRON.TAILLE );
    PHOTOGRAPHIER( P.CTX'ADDRESS );
    B := FABRIQUER( P, PATRON, PATRON'ADDRESS, COURANTE, COURANTE.PROFONDEUR );
    B.A_ACTIVER := LISTE;
    return  B;

  end	NOUVELLE_TACHE;
	--------------


			-----------------
  function		NOUVELLE_TACHE_DE	( PATRON	:PATRON_DE_TACHE;
				  LISTE	:LISTE_D_ACTIVATION;
				  MAITRE	:TACHE;
				  NIVEAU	:NATURAL )			return TACHE
  is			-----------------
    B	: TACHE;
    P	: POINT;
  begin
    ENTRER_NOYAU;
    P := POINT_DE_TACHE( PATRON.TAILLE );
    PHOTOGRAPHIER( P.CTX'ADDRESS );
    B := FABRIQUER( P, PATRON, PATRON'ADDRESS, MAITRE, NIVEAU );
    B.A_ACTIVER := LISTE;
    return  B;

  end	NOUVELLE_TACHE_DE;
	-----------------


			----------------
  function		NIVEAU_DE_MAITRE					return NATURAL
  is			----------------
  begin
    return  COURANTE.PROFONDEUR;
  end	NIVEAU_DE_MAITRE;
	----------------




			-------
  procedure		ACTIVER		( LISTE :in out LISTE_D_ACTIVATION )
  is			-------
    MOI	: TACHE	:= COURANTE;
    T, S	: TACHE;
    PREC	: TACHE;
    SANS_CORPS	: BOOLEAN	:= FALSE;
  begin
    ENTRER_NOYAU;
    S := LISTE;											-- la chaine va de la derniere creee a la
    LISTE := null;											-- premiere : la retourner
    T := null;
    while  S /= null  loop
      PREC := S.A_ACTIVER;
      S.A_ACTIVER := T;
      T := S;
      S := PREC;
    end loop;
    MOI.ECHEC := FALSE;
    S := T;												-- lot E5 : un corps pas encore elabore
    while  S /= null  loop										-- (LRM 3.9(8)) : PROGRAM_ERROR, et aucune
      if  S.STATUT = NON_ACTIVEE  then									-- tache de la liste n'est activee (c39008c)
        declare
          P	: PATRON_DE_TACHE;
          for P use at S.PATRON;
        begin
          if  P.CORPS = 0  then
            SANS_CORPS := TRUE;
          end if;
        end;
      end if;
      S := S.A_ACTIVER;
    end loop;
    while  T /= null  loop
      S := T.A_ACTIVER;
      T.A_ACTIVER := null;
      if  T.STATUT = NON_ACTIVEE  then
        declare
          P	: PATRON_DE_TACHE;
          for P use at T.PATRON;
        begin
          if  SANS_CORPS  then									-- la tache ne s'executera pas
            T.STATUT    := TERMINEE;
            T.FROIDE    := FALSE;
            REFUSER_LES_APPELANTS( T );
            RENDRE_LE_POINT( T );
          else
            T.PT.CTX( PC ) := LONG_INTEGER( P.CORPS );
            T.STATUT      := EN_ACTIVATION;
            T.ACTIVATRICE := MOI;
            MOI.ATTENDUS  := MOI.ATTENDUS + 1;
            RECHAUFFER( T, AUCUN );
          end if;
        end;
      end if;
      T := S;
    end loop;

    while  MOI.ATTENDUS > 0  loop									-- chaque fin d'activation decompte ATTENDUS
      REFROIDIR( ATTEND_ACTIVATIONS );
    end loop;

    if  SANS_CORPS  then
      MOI.ECHEC := FALSE;
      raise PROGRAM_ERROR;
    end if;
    if  MOI.ECHEC  then
      MOI.ECHEC := FALSE;
      raise TASKING_ERROR;										-- LRM 9.3(7)
    end if;
    SORTIR_NOYAU;

  end	ACTIVER;
	-------


			----------------
  procedure		FIN_D_ACTIVATION	( REUSSIE :BOOLEAN )
  is			----------------
    T	: TACHE	:= COURANTE;
    A	: TACHE;
  begin
    ENTRER_NOYAU;
    if  T.STATUT = EN_ACTIVATION  then
      T.STATUT := ACTIVE;
      A := T.ACTIVATRICE;
      T.ACTIVATRICE := null;
      if  not REUSSIE  then
        A.ECHEC := TRUE;
      end if;
      A.ATTENDUS := A.ATTENDUS - 1;
      if  A.ATTENDUS = 0  then										-- le MULTI_SIGNAL de Rosen
        RECHAUFFER( A, ACTIVATIONS_FINIES );
      end if;
    end if;
    SORTIR_NOYAU;

  end	FIN_D_ACTIVATION;
	----------------


			---------------------
  procedure		EXCEPTION_NON_TRAITEE							-- dans l'enveloppe du corps ; suivie d'ACHEVER
  is			---------------------
  begin
    FIN_D_ACTIVATION( REUSSIE => FALSE );								-- sans effet si l'activation etait finie

  end	EXCEPTION_NON_TRAITEE;
	---------------------


			-- 1.4 MAITRES ET TERMINAISON

			---------------------
  procedure		ATTENDRE_DEPENDANTES	( NIVEAU :NATURAL; STATUT :STATUT_DE_TACHE )		-- celles de rang NIVEAU ou plus
  is			---------------------
    MOI	: TACHE	:= COURANTE;
    F, AVANT	: TACHE;
    VIVANTE	: BOOLEAN;
  begin
    loop
      VIVANTE := FALSE;
      F := MOI.FILLES;
      while  F /= null  loop
        if  F.NIVEAU_MAITRE >= NIVEAU  then
          if  F.STATUT = NON_ACTIVEE  then								-- jamais activee : terminee (LRM 9.3(4))
            F.STATUT    := TERMINEE;
            F.FROIDE    := FALSE;
            REFUSER_LES_APPELANTS( F );
            RENDRE_LE_POINT( F );
          elsif  F.STATUT /= TERMINEE  and then  not TERMINABLE( F )  then
            VIVANTE := TRUE;
          end if;
        end if;
        F := F.FRERE;
      end loop;
      exit when  not VIVANTE;
      REFROIDIR( STATUT );										-- rechauffee par chaque dependante qui termine
    end loop;

    F := MOI.FILLES;											-- celles qui restent attendent sur un TERMINATE :
    AVANT := null;											-- elles terminent (LRM 9.4(8)) ; toutes sortent
    while  F /= null  loop										-- de la chaine
      if  F.NIVEAU_MAITRE >= NIVEAU  then
        if  F.STATUT /= TERMINEE  then
          TERMINER_PAR_LE_MAITRE( F );
        end if;
        if  AVANT = null  then  MOI.FILLES := F.FRERE;  else  AVANT.FRERE := F.FRERE;  end if;
      else
        AVANT := F;
      end if;
      F := F.FRERE;
    end loop;

  end	ATTENDRE_DEPENDANTES;
	---------------------


			-------------
  procedure		ENTRER_MAITRE
  is			-------------
  begin
    COURANTE.PROFONDEUR := COURANTE.PROFONDEUR + 1;

  end	ENTRER_MAITRE;
	-------------


			--------------
  procedure		QUITTER_MAITRE
  is			--------------
  begin
    ENTRER_NOYAU;
    ATTENDRE_DEPENDANTES( COURANTE.PROFONDEUR, ATTEND_DEPENDANTES );
    COURANTE.PROFONDEUR := COURANTE.PROFONDEUR - 1;
    SORTIR_NOYAU;

  end	QUITTER_MAITRE;
	--------------


			-------
  procedure		ACHEVER									-- fin du corps de tache ; ne revient pas
  is			-------
    T	: TACHE	:= COURANTE;
  begin
    ENTRER_NOYAU;
    T.STATUT := ACHEVEE;

    REFUSER_LES_APPELANTS( T );										-- LRM 9.5(16)

    ATTENDRE_DEPENDANTES( 0, ACHEVEE );								-- toutes ses dependantes (LRM 9.4(6))

    T.STATUT := TERMINEE;
    T.FROIDE := FALSE;
    PREVENIR_MAITRES( T );
    RENDRE_LE_POINT( T );										-- la pile sera rendue par la tache qui reprend la main
    PASSER_LA_MAIN;											-- ne revient pas

  end	ACHEVER;
	-------


			-- 1.5 RENDEZ-VOUS

			------------
  function		SERVEUR_PRET	( T :TACHE; ENTREE :POSITIVE )	return BOOLEAN		-- T attend, cette entree ouverte
  is			------------
    E	: ACCES_ENTREES	:= T.ENTREES;
  begin
    return  T.FROIDE  and then  ( T.STATUT = EN_SELECTION  or else  T.STATUT = EN_SELECTION_TERMINATE )
	    and then  E( ENTREE ).OUVERTE;

  end	SERVEUR_PRET;
	------------


			-------
  procedure		PRENDRE		( ENTREE		:POSITIVE;				-- le serveur prend le premier appelant de l'entree
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			-------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= MOI.ENTREES;
    C	: TACHE		:= E( ENTREE ).PREMIER;						-- premier arrive, premier servi (LRM 9.5(15))
  begin
    RETIRER_DE_FILE( C );
    RETIRER_HORLOGE( C );										-- appel temporise : le rendez-vous a commence
    C.SERVI_SUIVANT  := MOI.SERVIS;									-- des accept peuvent s'emboiter
    C.EN_SERVICE     := TRUE;
    MOI.SERVIS       := C;
    C.PRIORITE_AVANT := MOI.PRIORITE;
    if  C.PRIORITE > MOI.PRIORITE  then								-- LRM 9.8(5) : la plus haute des deux priorites
      MOI.PRIORITE := C.PRIORITE;
    end if;
    PARAMETRES := C.PARAMETRES;

  end	PRENDRE;
	-------


			-------------
  procedure		SUITE_D_APPEL								-- l'appelante est reprise apres son rendez-vous :
  is			-------------								-- l'exception due est levee ici, chez elle
    MOI		: TACHE	:= COURANTE;
    IDENTITE	: SYSTEM.ADDRESS;
  begin
    if  MOI.ERREUR  then										-- le serveur a fini ou a ete avorte
      MOI.ERREUR := FALSE;
      raise TASKING_ERROR;
    end if;
    if  MOI.EXCEPTION_RECUE /= 0  then									-- exception du corps de l'accept (LRM 11.5(4))
      IDENTITE := MOI.EXCEPTION_RECUE;
      MOI.EXCEPTION_RECUE := 0;
      LEVER( IDENTITE );
    end if;

  end	SUITE_D_APPEL;
	-------------


			-------
  procedure		APPELER		( T		:TACHE;
				  ENTREE		:POSITIVE;
				  PARAMETRES	:SYSTEM.ADDRESS )
  is			-------
    MOI	: TACHE		:= COURANTE;
  begin
    ENTRER_NOYAU;
    if  FINIE( T )  then
      raise TASKING_ERROR;										-- LRM 9.5(16)
    end if;

    MOI.PARAMETRES := PARAMETRES;
    MOI.ERREUR     := FALSE;
    METTRE_EN_FILE( T, ENTREE, MOI );
    if  SERVEUR_PRET( T, ENTREE )  then
      RECHAUFFER( T, APPEL_RECU );
    end if;

    REFROIDIR( APPELANTE );										-- jusqu'a la fin du rendez-vous

    SUITE_D_APPEL;
    SORTIR_NOYAU;

  end	APPELER;
	-------


			-------------
  procedure		APPELER_AVANT	( T		:TACHE;
				  ENTREE		:POSITIVE;
				  PARAMETRES	:SYSTEM.ADDRESS;
				  DELAI		:DURATION;
				  ACCEPTEE	:out BOOLEAN )
  is			-------------
    MOI	: TACHE		:= COURANTE;
  begin
    ENTRER_NOYAU;
    if  FINIE( T )  then
      raise TASKING_ERROR;
    end if;
    MOI.PARAMETRES := PARAMETRES;
    MOI.ERREUR     := FALSE;

    if  DELAI <= 0.0  then										-- appel conditionnel (LRM 9.7.2)
      if  not SERVEUR_PRET( T, ENTREE )  then								-- point de synchronisation : les taches chaudes
        METTRE_CHAUDE( MOI );										-- de meme priorite passent, le serveur peut
        PASSER_LA_MAIN;											-- atteindre son accept
        if  FINIE( T )  then
          raise TASKING_ERROR;
        end if;
      end if;
      if  not SERVEUR_PRET( T, ENTREE )  then
        ACCEPTEE := FALSE;
        SORTIR_NOYAU;
        return;
      end if;
      METTRE_EN_FILE( T, ENTREE, MOI );
      RECHAUFFER( T, APPEL_RECU );
      REFROIDIR( APPELANTE );

    else													-- appel temporise (LRM 9.7.3)
      METTRE_EN_FILE( T, ENTREE, MOI );
      if  SERVEUR_PRET( T, ENTREE )  then
        RECHAUFFER( T, APPEL_RECU );
      end if;
      METTRE_HORLOGE( MOI, HEURE + DELAI );
      REFROIDIR( APPELANTE );
      if  MOI.EVENEMENT = ECHEANCE_ATTEINTE  then							-- REVEILLER_ECHEANCES l'a sortie de la file
        ACCEPTEE := FALSE;
        SORTIR_NOYAU;
        return;
      end if;
    end if;

    SUITE_D_APPEL;
    ACCEPTEE := TRUE;
    SORTIR_NOYAU;

  end	APPELER_AVANT;
	-------------


			--------
  procedure		ACCEPTER		( ENTREE		:POSITIVE;
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			--------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= MOI.ENTREES;
  begin
    ENTRER_NOYAU;
    while  E( ENTREE ).PREMIER = null  loop
      E( ENTREE ).OUVERTE := TRUE;
      REFROIDIR( EN_SELECTION );
      E( ENTREE ).OUVERTE := FALSE;
    end loop;
    PRENDRE( ENTREE, PARAMETRES );
    SORTIR_NOYAU;

  end	ACCEPTER;
	--------


			------
  procedure		OUVRIR		( RANG	:POSITIVE;					-- une alternative ACCEPT ouverte de l'attente
				  ENTREE	:POSITIVE )					-- selective qui se prepare
  is			------
    E	: ACCES_ENTREES	:= COURANTE.ENTREES;
  begin
    if  E( ENTREE ).RANG = 0  then									-- deux alternatives pour la meme entree : la
      E( ENTREE ).RANG := RANG;										-- premiere (le choix est libre, LRM 9.7.1(6))
    end if;

  end	OUVRIR;
	------


			------------
  procedure		SELECTIONNER	( DELAI		:DURATION;
				  TERMINAISON	:BOOLEAN;
				  CHOISIE		:out NATURAL;
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			------------
    MOI		: TACHE		:= COURANTE;
    E		: ACCES_ENTREES	:= MOI.ENTREES;
    UNE_OUVERTE	: BOOLEAN;
    PREMIER_TOUR	: BOOLEAN		:= TRUE;
    ECHEANCE	: DURATION;
    RESULTAT	: NATURAL		:= 0;
    ADRESSE		: SYSTEM.ADDRESS	:= 0;

    procedure	GUETTER	( OUVERTE :BOOLEAN )							-- les entrees des alternatives ouvertes
    is											-- attendent, ou n'attendent plus, un appel
    begin
      for  I in 1 .. MOI.NB_ENTREES  loop
        if  E( I ).RANG /= 0  then
          E( I ).OUVERTE := OUVERTE;
        end if;
      end loop;
    end	GUETTER;

    procedure	CLORE											-- l'attente selective est finie
    is
    begin
      for  I in 1 .. MOI.NB_ENTREES  loop
        E( I ).RANG := 0;
      end loop;
    end	CLORE;

  begin
    ENTRER_NOYAU;
    loop
      UNE_OUVERTE := FALSE;
      for  I in 1 .. MOI.NB_ENTREES  loop								-- un appelant attend deja : la premiere entree
        if  E( I ).RANG /= 0  then									-- dans l'ordre de leur declaration (le choix
          UNE_OUVERTE := TRUE;										-- est libre, LRM 9.7.1(6))
          if  E( I ).PREMIER /= null  then
            RESULTAT := E( I ).RANG;
            PRENDRE( I, ADRESSE );
            exit;
          end if;
        end if;
      end loop;
      exit when  RESULTAT /= 0;

      if  DELAI = SANS_FIN  then									-- ni DELAY ni ELSE
        if  not UNE_OUVERTE  and then  not TERMINAISON  then
          raise PROGRAM_ERROR;										-- LRM 9.7.1(11)
        end if;
        GUETTER( TRUE );
        if  TERMINAISON  then										-- LRM 9.7.1(10) : le maitre qui attend ses
          PREVENIR_MAITRES( MOI );									-- dependantes peut desormais la terminer ;
          REFROIDIR( EN_SELECTION_TERMINATE );								-- elle ne revient alors pas
        else
          REFROIDIR( EN_SELECTION );
        end if;
        GUETTER( FALSE );

      elsif  DELAI <= 0.0  then										-- ELSE, ou DELAY nul ou negatif
        exit when  not PREMIER_TOUR;
        METTRE_CHAUDE( MOI );										-- point de synchronisation : un appelant chaud
        PASSER_LA_MAIN;											-- de meme priorite peut arriver

      else													-- DELAY
        if  PREMIER_TOUR  then
          ECHEANCE := HEURE + DELAI;
        end if;
        GUETTER( TRUE );
        METTRE_HORLOGE( MOI, ECHEANCE );
        REFROIDIR( EN_SELECTION );
        GUETTER( FALSE );
        exit when  MOI.EVENEMENT = ECHEANCE_ATTEINTE;
      end if;
      PREMIER_TOUR := FALSE;
    end loop;

    CLORE;
    CHOISIE    := RESULTAT;
    PARAMETRES := ADRESSE;
    SORTIR_NOYAU;

  exception
    when PROGRAM_ERROR =>
      CLORE;
      raise;

  end	SELECTIONNER;
	------------


			----------------
  procedure		RENDRE_L_APPELANT	( IDENTITE :SYSTEM.ADDRESS )					-- fin du rendez-vous le plus interne
  is			----------------
    MOI	: TACHE	:= COURANTE;
    C	: TACHE	:= MOI.SERVIS;
  begin
    MOI.SERVIS      := C.SERVI_SUIVANT;
    C.SERVI_SUIVANT := null;
    C.EN_SERVICE    := FALSE;
    MOI.PRIORITE    := C.PRIORITE_AVANT;								-- le serveur retrouve sa priorite
    if  C.STATUT = ANORMALE  then									-- cliente avortee pendant le rendez-vous
      FIN_D_ANORMALE( C );
    else
      C.EXCEPTION_RECUE := IDENTITE;
      RECHAUFFER( C, FIN_DU_RENDEZ_VOUS );
    end if;

  end	RENDRE_L_APPELANT;
	----------------


			------------------
  procedure		FIN_DE_RENDEZ_VOUS
  is			------------------
  begin
    ENTRER_NOYAU;
    RENDRE_L_APPELANT( 0 );
    SORTIR_NOYAU;

  end	FIN_DE_RENDEZ_VOUS;
	------------------


			-------------------------------
  procedure		FIN_DE_RENDEZ_VOUS_EN_EXCEPTION						-- dans le traite-exception qui enveloppe le corps
  is			-------------------------------						-- d'un accept ; suivie de RAISE (LRM 11.5(4))
    IDENTITE	: SYSTEM.ADDRESS;
  begin
    LIRE_EXCEPTION( IDENTITE'ADDRESS );									-- avant toute autre operation du noyau
    ENTRER_NOYAU;
    RENDRE_L_APPELANT( IDENTITE );
    SORTIR_NOYAU;

  end	FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;
	-------------------------------


			--------
  procedure		DESIGNER		( T :TACHE )						-- une tache nommee par l'instruction ABORT
  is			--------								-- qui se prepare
    MOI	: TACHE	:= COURANTE;
    D	: TACHE	:= MOI.DESIGNEES;
  begin
    while  D /= null  loop										-- nommee deux fois
      if  D = T  then
        return;
      end if;
      D := D.DESIGNEE_SUIVANTE;
    end loop;
    T.DESIGNEE_SUIVANTE := MOI.DESIGNEES;
    MOI.DESIGNEES       := T;

  end	DESIGNER;
	--------


			-------
  procedure		AVORTER									-- toutes les taches designees (LRM 9.10)
  is			-------
    MOI	: TACHE	:= COURANTE;
    T, S	: TACHE;
  begin
    ENTRER_NOYAU;
    T := MOI.DESIGNEES;
    MOI.DESIGNEES := null;
    while  T /= null  loop
      S := T.DESIGNEE_SUIVANTE;
      T.DESIGNEE_SUIVANTE := null;
      TUER( T );
      T := S;
    end loop;
    if  MOI.STATUT = TERMINEE  or else  MOI.STATUT = ANORMALE  then					-- elle s'est avortee elle-meme, ou un de
      PASSER_LA_MAIN;											-- ses maitres : ne revient pas
    end if;
    SORTIR_NOYAU;

  end	AVORTER;
	-------


			----------------
  procedure		FIN_DU_PROGRAMME								-- apres le retour du programme principal : les
  is			----------------							-- taches des paquetages de bibliotheque (LRM 9.4)
  begin
    ENTRER_NOYAU;
    ATTENDRE_DEPENDANTES( 0, ATTEND_DEPENDANTES );
    SORTIR_NOYAU;

  end	FIN_DU_PROGRAMME;
	----------------


			-- 1.6 DELAY ET ATTRIBUTS

			----------
  function		SANS_DELAI					return DURATION
  is			----------
  begin
    return  SANS_FIN;
  end	SANS_DELAI;
	----------


			--------------
  procedure		FIXER_PRIORITE	( PRIORITE :SYSTEM.PRIORITY )
  is			--------------
    MOI	: TACHE	:= COURANTE;
  begin
    ENTRER_NOYAU;
    MOI.PRIORITE := PRIORITE;
    METTRE_CHAUDE( MOI );										-- une tache chaude plus prioritaire passe
    PASSER_LA_MAIN;
    SORTIR_NOYAU;

  end	FIXER_PRIORITE;
	--------------


			--------
  procedure		ATTENDRE		( DELAI :DURATION )
  is			--------
    MOI	: TACHE	:= COURANTE;
  begin
    ENTRER_NOYAU;
    if  DELAI <= 0.0  then										-- point de synchronisation : cede la main aux
      METTRE_CHAUDE( MOI );										-- taches chaudes de meme priorite
      PASSER_LA_MAIN;
    else
      METTRE_HORLOGE( MOI, HEURE + DELAI );
      REFROIDIR( EN_DELAI );
    end if;
    SORTIR_NOYAU;

  end	ATTENDRE;
	--------


			---------
  function		APPELABLE		( T :TACHE )				return BOOLEAN
  is			---------
  begin
    return  not FINIE( T );
  end	APPELABLE;
	---------


			--------
  function		TERMINEE		( T :TACHE )				return BOOLEAN
  is			--------
  begin
    return  T.STATUT = TERMINEE;
  end	TERMINEE;
	--------


			------------------
  function		NOMBRE_D_APPELANTS	( ENTREE :POSITIVE )			return NATURAL
  is			------------------
    E	: ACCES_ENTREES	:= COURANTE.ENTREES;
    C	: TACHE		:= E( ENTREE ).PREMIER;
    N	: NATURAL		:= 0;
  begin
    while  C /= null  loop
      N := N + 1;
      C := C.SUIVANT;
    end loop;
    return  N;

  end	NOMBRE_D_APPELANTS;
	------------------


begin
  COURANT := new DESCRIPTEUR;										-- le point du programme principal
  COURANT.MEMOIRE := null;
  COURANT.TAILLE  := 0;
  COURANT.SUIVANT := null;

  COURANTE := new BLOC_DE_CONTROLE;									-- la tache du programme principal
  COURANTE.PT	       := COURANT;
  COURANTE.STATUT      := ACTIVE;
  COURANTE.EVENEMENT   := AUCUN;
  COURANTE.FROIDE      := FALSE;
  COURANTE.SUIVANT     := null;
  COURANTE.PRIORITE    := PRIORITE_PAR_DEFAUT;
  COURANTE.PRIORITE_AVANT := 0;
  COURANTE.SERVEUR     := null;
  COURANTE.ENTREE_APPELEE := 0;
  COURANTE.ATTENDUS    := 0;
  COURANTE.ECHEC       := FALSE;
  COURANTE.MAITRE      := null;
  COURANTE.NIVEAU_MAITRE := 0;
  COURANTE.FRERE       := null;
  COURANTE.FILLES      := null;
  COURANTE.PROFONDEUR  := 0;
  COURANTE.ACTIVATRICE := null;
  COURANTE.A_ACTIVER   := null;
  COURANTE.NB_ENTREES  := 0;
  COURANTE.ENTREES     := null;
  COURANTE.SERVIS      := null;
  COURANTE.SERVI_SUIVANT := null;
  COURANTE.ERREUR      := FALSE;
  COURANTE.EN_SERVICE  := FALSE;
  COURANTE.EXCEPTION_RECUE := 0;
  COURANTE.PATRON      := 0;
  COURANTE.DESIGNEES   := null;
  COURANTE.DESIGNEE_SUIVANTE := null;
  COURANTE.EN_HORLOGE  := FALSE;
  COURANTE.HORLOGE_SUIVANTE := null;

end	TASKING;
	-------
