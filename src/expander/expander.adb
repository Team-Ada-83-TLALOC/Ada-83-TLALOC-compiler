------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with DIANA_NODE_ATTR_CLASS_NAMES, IDL, TEXT_IO;
use  DIANA_NODE_ATTR_CLASS_NAMES, IDL, TEXT_IO;
with CATALOGUE;										--| lot 111 : BIND ecrit l'ordre des inclusions
					--------
			procedure		EXPANDER		( NOM_TEXTE :STRING := "";
							  CPU_NAME :STRING := "X86_64";
							  OS_NAME :STRING := "LINUX"
 							)
					--------
is

  procedure DBGSTOP;


			-----
	package		UTILS
			-----
  is

			-- FLAGS DE DEBOGAGE ET AVERTISSEMENTS DE NON IMPLEMENTATION

    DEBUG				: BOOLEAN		:= FALSE;
    GENERATE_BINARY_MAP		: BOOLEAN		:= TRUE;

			--| DISCIPLINE TROU() (briefing expander bruyant, fossile n 115) :
			--| tout manque de capacite se signale AU SITE, dans le FINC ET
			--| sur la console (lecon n 96), puis leve PROGRAM_ERROR.
    TROU_RECENSEMENT		: BOOLEAN		:= FALSE;						--| TRUE : loguer SANS lever -- un run complet donne
												--| l'inventaire des trous vivants du corpus ; le FINC
												--| produit est alors FAUX (pile potentiellement
												--| desequilibree), il ne sert qu'a l'inventaire.
    TROU_COUNT			: NATURAL		:= 0;						--| trous traverses dans l'unite courante

    procedure TROU ( SITE :STRING; NOEUD :TREE := TREE_VOID );

    TAILLE_MAX_BITS		: constant		:= 2 ** 31 - 1;					--| lot Booch A22 : tailles rangees sur 32 bits ;
    TAILLE_MAX_OCTETS		: constant		:= TAILLE_MAX_BITS / 8;				--| objet de 256 Mio ou plus : STORAGE_ERROR
    TAILLE_SENTINELLE		: constant		:= -2 ** 31;					--| taille d'un TYPE trop grand : toute allocation la refuse
    procedure PRODUIT_DE_TAILLE;										--| lot 8 : MUL d'une longueur et d'une taille de composant
    procedure CONTROLE_TAILLE ( EN_BITS :BOOLEAN := TRUE; PATRON :BOOLEAN := FALSE );				--| taille au sommet, gardee ; -1 (non contraint) passe

    UNITE_COURANTE			: TREE		:= TREE_VOID;					--| tasking E1 : l'unite de compilation en cours d'expansion
    function  NOYAU_PRESENT					return BOOLEAN;				--| tasking E3 : TASKING est dans la fermeture de l'unite
    procedure NOTER_BLOC_D_ACCEPT	( BLOCK_ID :TREE; PREFIXE :STRING );					--| tasking E5 : bloc du corps d'un accept, et le
    procedure OUBLIER_BLOCS_D_ACCEPT;										--| prefixe "ACCEPT__n." que REGIONS_PATH lui donne
    procedure APPEL_NOYAU ( NOM :STRING );								--| tasking E1 : CALL d'un sous-programme du paquetage TASKING,
												--| ses parametres deja empiles (premier parametre en dernier)

    tab				: CHARACTER	renames ASCII.HT;

    MAX_INSTR			: constant		:= 10_000;				--| NB MAX D'INSTRUCTIONS
    MAX_LABEL			: constant		:= 1_000_000;				--| NB MAX D'ETIQUETTES DE SAUT (lot 48 : 10_000 atteint par EXPANDER.EXPRESSIONS)
    MAX_UNIT			: constant		:= 2**11-1;				--| NB MAX D'UNITES PROGRAMME
    MAX_LEVEL			: constant		:= 2**5-1;				--| NB MAX DE NIVEAUX D'IMBRICATION
    MAX_OFFSET			: constant		:= 2**15-1;				--| 32K

    type LABEL_TYPE			is new NATURAL		range 0 .. MAX_LABEL;			--| TYPE ETIQUETTE
    subtype UNIT_NUM		is INTEGER		range 0 .. MAX_UNIT;
    subtype LEVEL_NUM		is NATURAL		range 0 .. MAX_LEVEL;
    subtype OFFSET_VAL		is INTEGER		range -MAX_OFFSET .. MAX_OFFSET;

    STORAGE_UNIT			: constant		:= 8;					--| OCTET DE 8 bits
    STACK_ELEMENT_SIZE		: POSITIVE		:= 8;					--| LA PILE EST GEREE PAR QUAD WORDS SUR X86-64
    ADDR_SIZE			: POSITIVE		:= 8;					--| ADRESSES SUR 64 BITS
    BOOL_SIZE			: constant		:= 1;					--| BOOLEEN SUR 1 OCTET
    CHAR_SIZE			: constant		:= 1;					--| CARACTERE SUR 8 BITS
    INTG_SIZE			: POSITIVE		:= 8;					--| ENTIER SUR 64 BITS

				--| Lot 6 : largeur d'une adresse et d'un mot de calcul.  Chaque emission dit laquelle
				--| des deux elle veut ; seules les valeurs d'ici changent avec le profil (lot 8,
				--| CHOISIR_LE_PROFIL).  L'alignement sur 8 octets, lui, reste ecrit sur place.
				--|	VAR X, T_ADR	LA SA	"L" & T_ADR	une adresse, ou une longueur ou un pas en octets
				--|	VAR X, T_MOT		"L" & T_MOT	une valeur : entier, fixe, flottant, resultat scalaire
    T_ADR				: CHARACTER		:= 'Q';					--| lettre LLIR d'une cellule d'adresse
    T_MOT				: CHARACTER		:= 'Q';					--| lettre LLIR d'une cellule de calcul
    OFS_INFO			: STRING( 1 .. 1 )		:= "8";					--| doublet : info_ptr, apres data_ptr (ADDR_SIZE)
    OFS_IMAGES			: STRING( 1 .. 2 )		:= "16";					--| patron d'enumeration : doublet des images,
    OFS_IMAGES_INFO		: STRING( 1 .. 2 )		:= "24";					--| apres SIZ__, FST, LST (3 mots de 32 bits), cadre
    MOT_FIRST			: LONG_INTEGER		:= LONG_INTEGER'FIRST;				--| lot 8 : les valeurs d'un mot de calcul de la cible
    MOT_LAST			: LONG_INTEGER		:= LONG_INTEGER'LAST;
    PUISSANCE_MOT			: LONG_INTEGER		:= 2 ** 62;					--| la plus grande puissance de 2 qui y tient

    procedure CHOISIR_LE_PROFIL;										--| lot 8 : les valeurs de P32 si IDL.PROFIL_32

    type LOOP_CODE			is (DEC, GT, INC, LT);

    OUTPUT_CODE			: BOOLEAN			:= TRUE;					-- Dans le traitement de spécif on désactive le codage


			-- GENERICS MANAGEMENT : lot 70, plus de modele partage (instances copiees)

    IN_SPEC_UNIT			: BOOLEAN			:= FALSE;

    CUR_LEVEL			: LEVEL_NUM;							--| NIVEAU D'IMBRICATION COURANT
    PAQUETAGES_OUVERTS		: array( LEVEL_NUM ) of NATURAL	:= ( others => 0 );		--| lot 94 : namespaces de paquetage ouverts
											--| au niveau courant (LRM 8.3, c83024a)
    CUR_OFFSET			: OFFSET_VAL		:= 0;


			-- EXCEPTIONS SERVICE

--| PILIER 11 : contexte de reprise empile au niveau L.  VRAI pendant la generation des stms proteges SEULEMENT (jamais pendant les handlers : deja depile, LRM 11.4.1).
    HANDLER_CTX_AT			: array( LEVEL_NUM ) of BOOLEAN	:= ( others => FALSE );
    MAITRE_AT			: array( LEVEL_NUM ) of BOOLEAN	:= ( others => FALSE );			--| tasking E2 : le bloc de niveau L est un maitre (LRM 9.4) ;
												--| son contexte de reprise est empile SOUS celui de ses handlers
    HANDLER_LVL			: INTEGER			:= -1;					--| PILIER 11 : handler INNERMOST en cours de
    HANDLER_CTX_SUF			: LABEL_TYPE		:= 0;					--| generation -- niveau et suffixe (numero du label de dispatch) du contexte associe.
    CHECKS_ENABLED			: BOOLEAN			:= TRUE;					--| PILIER CHECKS : commutateur global d'emission.

			-- GOTO SERVICE (etiquettes <<L>> et instruction goto, LRM 5.9)
			--| Tables par CORPS (les etiquettes ne franchissent pas les corps,
			--| LRM 5.9), discipline de pile pour l'imbrication des corps.
			--| Indexees par le NOEUD DN_LABEL_ID (le CD_LABEL des label_id est
			--| vierge -- constat au dump GOTO_DUMP -- on ne le touche pas).
			--| goto ARRIERE : denivele immediat (forme CODE_EXIT).
			--| goto AVANT : BRA vers un RACCORD propre au goto + photo des
			--| contextes ; le raccord (EXC_POP + UNLINK) est emis par
			--| CODE_LABELED, qui connait les deux niveaux.

    MAX_GOTO_LABELS		: constant		:= 64;						--| NB MAX D'ETIQUETTES GOTO PAR IMBRICATION DE CORPS
    subtype GOTO_LBL_IDX	is NATURAL		range 0 .. MAX_GOTO_LABELS;

    type LVL_SET		is array( LEVEL_NUM ) of BOOLEAN;						--| photo de HANDLER_CTX_AT au site d'un goto

    type GOTO_LBL_REC	is record
			  ID		: TREE;							--| le DN_LABEL_ID (cle, egalite TREE)
			  LBL		: LABEL_TYPE;						--| etiquette FASM de l'instruction etiquetee
			  DEFINED		: BOOLEAN;						--| l'etiquette a ete EMISE
			  LEVEL		: LEVEL_NUM;						--| niveau d'emission (valide si DEFINED)
			end record;

    GOTO_LABELS		: array( 1 .. MAX_GOTO_LABELS ) of GOTO_LBL_REC;
    GOTO_LBL_TOP		: GOTO_LBL_IDX	:= 0;
    GOTO_BODY_BASE		: GOTO_LBL_IDX	:= 0;							--| base du corps courant dans la table

    type GOTO_PEND_REC	is record									--| un goto EN AVANT en attente de raccord
			  TARGET		: TREE;							--| le DN_LABEL_ID vise (TREE_VOID : resolu)
			  LBL_G		: LABEL_TYPE;						--| etiquette du raccord propre a ce goto
			  LEVEL		: LEVEL_NUM;						--| niveau du SITE du goto
			  CTX		: LVL_SET;						--| photo de HANDLER_CTX_AT au site du goto
			  MTR		: LVL_SET;						--| tasking E2 : photo de MAITRE_AT
			end record;

    GOTO_PENDING			: array( 1 .. MAX_GOTO_LABELS ) of GOTO_PEND_REC;
    GOTO_PEND_TOP			: GOTO_LBL_IDX	:= 0;
    GOTO_PEND_BASE			: GOTO_LBL_IDX	:= 0;						--| base du corps courant

    function  GOTO_LABEL_ENTRY	( LABEL_ID :TREE )		return GOTO_LBL_IDX;			--| trouve ou cree l'entree du corps courant
    procedure GOTO_CHECK_BODY_END;									--| ceinture bruyante : raccord jamais resolu

												--| -1 : hors handler (raise nu = ANOMALIE).
    NO_SUBP_PARAMS			: BOOLEAN			:= TRUE;					--| pour prms et prm_siz
    ENCLOSING_BODY			: TREE;
    CHOICE_OTHERS_FLAG		: BOOLEAN			:= FALSE;

    LOOP_STM_S			: TREE;
    LOOP_OP_INC_DEC			: LOOP_CODE;							--| POUR LE TRAITEMENT DES BOUCLES FOR REVERSE
    LOOP_OP_GT_LT			: LOOP_CODE;							--| DE MEME

    TYPE_SYMREP			: TREE;								--| UTILISE POUR LES OBJECT_DECL VAR CONST

    procedure OPEN_OUTPUT_FILE	( FILE_NAME :STRING );
    procedure CLOSE_OUTPUT_FILE;
    procedure OUVRIR_ANNEXE		( SUFFIXE :STRING );							--| lot 73 : <unite>.WFINC (with des sous-unites)
    procedure FERMER_ANNEXE;
    CORPS_SEPARE			: BOOLEAN		:= FALSE;					--| lot 111 : l'unite est un corps, ecrit dans <unite>.BDY.FINC
    procedure COUPER_SORTIE;									--| lot 111 : ce qui est code n'est plus ecrit (la specification,
    procedure RETABLIR_SORTIE;									--| recodee par son corps, est deja dans <unite>.FINC)


    function  OPER_SIZ_CHAR		( DEFN :TREE )			return CHARACTER;
    function  EXP_TYPE_CHAR		( EXP :TREE )			return CHARACTER;
    function  IS_UNSIGNED_TYPE	( DEFN :TREE )			return BOOLEAN;			--| borne basse statique du type de BASE >= 0
    function  OPER_LOAD_STR		( DEFN :TREE )			return STRING;			--| "LB".."LQ" ou "ULB".."ULD" selon le signe
    function  OPER_LOADI_STR		( DEFN :TREE )			return STRING;			--| "LIB".."LIQ" ou "ULIB".."ULID" idem

    function  NEW_LABEL						return LABEL_TYPE;
    function  NEW_LABEL						return STRING;
    function  LABEL_STR		( LBL : LABEL_TYPE )		return STRING;

    procedure INC_LEVEL;
    procedure DEC_LEVEL;
    procedure OUVRIR_PAQUETAGE;								--| lot 94 : un nom simple, dans un namespace
    procedure FERMER_PAQUETAGE;								--| de paquetage, peut y etre cache par un
    function  DANS_PAQUETAGE					return BOOLEAN;		--| homographe declare plus loin : chemin

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
    function  SUFFIXE_PORTEUR		( T : TREE )			return STRING;			--| lot 82 : "__desig", "__comp" ou ""
    function  DRAPEAU_ELABORATION	( DECL : TREE )			return STRING;			--| lot 85 : "<SOUS-PROG>_Ln__elab" ou "" (LRM 3.9)
    procedure ELABORATION_SANS_TEST	( ITEM_S : TREE );						--| lot 87 : marque les sous-programmes dont
															--| aucun appel ne peut preceder le corps
    function  EST_STANDARD_PREDEFINI	( R : TREE )			return BOOLEAN;			--| lot 86 : le STANDARD predefini, pas un
															--| paquetage utilisateur nomme STANDARD
    function  MODELE_FLOTTANT		( T : TREE; QUOI : CHARACTER )	return INTEGER;			--| LRM 3.5.7/3.5.8 : 'D' DIGITS 'B' MANTISSA 'S' SAFE_EMAX 'd' 'b' de la base
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
    function  EST_INDIRECT		( DEFN : TREE )			return BOOLEAN;			--| lot 72 : objet renommant ou a clause d'adresse (_disp porte l'ADRESSE)
    procedure MARQUER		( NOEUD :TREE );							--| lot 7 : repere de ligne source de NOEUD dans le .FINC
    NUMERO_DE_SORTIE		: NATURAL		:= 0;						--| lot 7 bis : change avec le fichier qui s'ecrit
    procedure MARQUER_RELANCE;									--| lot 7 : le saut qui suit relance une exception deja situee
    procedure CODE_RESERVER;									--| lot 4 : ( octets -- @bloc ), tas du run-time
    function  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )			return BOOLEAN;			--| Q1b : designe de base = tableau NON contraint
    function  TABLEAU_DESIGNE		( ACC_TYPE : TREE )			return TREE;			--| Q1b : ce DN_ARRAY de base
    function  TAILLE_INFO_TABLEAU	( ARR : TREE )			return NATURAL;			--| Q1b : 4 + 12 n octets (bloc info a n dimensions)
    function  TAILLE_EN_TETE		( ARR : TREE )			return NATURAL;			--| Q1b : idem arrondi a 8 = @donnees - @info
    function  CODE_DATA_TYPE_OF	( EXP_OR_TYPE_SPEC :TREE )		return CHARACTER;

    procedure LOAD_MEM		( DEFN :TREE );
    procedure STORE			( DEST_DEFN :TREE );

    function  SUBPROGRAM_ORIGIN	( DEFN :TREE )			return TREE;
    function  ORIGINE_EGALITE		( DEFN :TREE )			return TREE;			-- "/=" implicite -> origine de son "="

    procedure EXC_POP;
    function  EXCEPTION_ID_OF		( NAME :TREE )			return TREE;			--| PILIER 11 : SM_DEFN a travers DN_SELECTED, puis chaine des renommages (LRM 8.5)

    function  TAB50							return STRING;
    function  IMAGE			( I : NATURAL )			return STRING;

    procedure REGIONS_PATH		( ID : TREE; WITH_DOT :BOOLEAN := TRUE );
    function  EST_DECLARATION_D_INSTANCE ( ID :TREE; REGION :TREE )	return BOOLEAN;		--| lot 64 : namespace <instance>__A
    function  EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )		return BOOLEAN;		--| lot 64 : instances toutes copiees
    function  EST_GENERIQUE_DE_BIBLIOTHEQUE ( GENERIC_ID :TREE )	return BOOLEAN;		--| lot 68 : instances copiees du .BDY
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE );						--| lot 65 : corps (non code) d'un generique local atteint
    function  CORPS_GENERIQUE_NOTE	( GENERIC_ID :TREE )		return BOOLEAN;
    procedure NOTER_SOUS_TYPE_ANONYME	( TYPE_SPEC, OBJET :TREE );					--| lot 66 : bornes de X : T RANGE A .. B dans _X__sta
    function  OBJET_DU_SOUS_TYPE_ANONYME ( TYPE_SPEC :TREE )		return TREE;			--| TREE_VOID si non note
    procedure NOTER_NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE; NIVEAU :INTEGER );				--| lot 66 : SUBTYPE S IS T scalaire, patron _S
    function  NIVEAU_SOUS_TYPE		( SUBTYPE_ID :TREE )		return INTEGER;			--| -1 si non note

    function  LETTERED_SUBNAME	( SUB_NAME : STRING )		return STRING;

    function  LAST_OF_SELECTED	( NAME_ID :TREE )			return TREE;

    function  EXIT_UNLINK_MNEMONIC	( HEADER :TREE )			return STRING;			--| chantier co-pile (n 163) : "UNLINKR" (rend la co-pile) ou "UNLINK" (garde : resultat tableau)

			-- RECORDS A COMPOSANTS DEPENDANT DES DISCRIMINANTS (option B,
			-- claude/conception_records_discriminants.md).  Un composant tableau
			-- contraint par un discriminant est DYNAMIQUE : sa place dans la partie
			-- statique est un DESCRIPTEUR [ SIZ | COMP_SIZ | FST_1 | LST_1 | OFS ]
			-- (bloc info 1-dim suivi du deplacement de ses donnees depuis le debut
			-- de l'objet) ; la partie statique porte aussi __TAILLE, taille totale.

    DESC_SIZ		: constant		:= 0;						--| deplacements dans un descripteur (octets)
    DESC_COMP_SIZ		: constant		:= 4;
    DESC_FST_1		: constant		:= 8;
    DESC_LST_1		: constant		:= 12;
    DESC_OFS		: constant		:= 16;
    DESC_TAILLE		: constant		:= 20;
    DESC_REC_OFS		: constant		:= 0;						--| lot 31 : descripteur d'un composant RECORD
    DESC_REC_TAILLE		: constant		:= 4;						--| dynamique : OFS | TAILLE (objet composant
    DESC_REC		: constant		:= 8;						--| auto-relatif a objet + OFS)						--| taille d'un descripteur
    LIMITE_COMPOSANT	: constant		:= 64 * 1024 * 1024;				--| octets ; au-dela : STORAGE_ERROR (taille
												--| max d'un discriminant NATURAL...)

    function  CONTIENT_DISCRIMINANT	( EXP :TREE )			return BOOLEAN;			--| EXP reference un discriminant (bornes, LRM 3.7.1)
    function  MARQUE_ALIGNEMENT	( T :TREE )			return INTEGER;			--| CD_ALIGNMENT si pose (entier), sinon -1
    function  EST_COMPOSANT_DISCR	( COMP_ID :TREE )			return BOOLEAN;			--| bornes dependant d'un discriminant
    function  TYPE_DU_COMPOSANT	( COMP_ID :TREE )			return TREE;			--| lot Booch A9 : SM_OBJ_TYPE, vu a travers un type prive
    function  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )			return BOOLEAN;			--| bornes non statiques elaborees au TYPE (marque)
    function  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )			return BOOLEAN;			--| composant tableau contraint par un discriminant
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )			return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
    function  BORNE_ELABOREE		( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return BOOLEAN;	--| lot 34 : borne d'un composant dependant d'un
    function  NOM_BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return STRING;	--| lot 55 : __BF_C, __BL_C (dimension 1), __BF2_C...
    function  DESC_DIMS		( COMP_ID :TREE )			return NATURAL;			--| lot 55 : dimensions d'un composant dynamique
    function  DESC_FST		( K, N :NATURAL )			return NATURAL;			--| lot 55 : deplacements dans un descripteur a N
    function  DESC_LST		( K, N :NATURAL )			return NATURAL;			--| dimensions (disposition d'un patron de type
    function  DESC_SIZ_K		( K, N :NATURAL )			return NATURAL;			--| tableau, dimension interieure d'abord, puis
    function  DESC_OFS_N		( N :NATURAL )				return NATURAL;			--| OFS) ; N = 1 : constantes DESC_* ci-dessous
    function  DESC_TAILLE_N		( N :NATURAL )				return NATURAL;
												--| discriminant, SANS discriminant : evaluee au type
    function  DISCR_ELABORE		( COMP_ID, EXP :TREE )		return BOOLEAN;			--| lot 34 : expression de contrainte d'un composant
												--| record, SANS discriminant : evaluee au type
    function  EST_COMPOSANT_RECORD_DYNAMIQUE ( COMP_ID :TREE )		return BOOLEAN;			--| lot 31 : composant de sous-type record dynamique CONTRAINT
    procedure DESC_REC_VERS_OBJET	( COMP_ID :TREE );							--| lot 31 : pile : @descripteur -> @objet composant
    procedure DESC_VERS_DONNEES	( COMP_ID :TREE );							--| pile : @descripteur -> @donnees du composant
    function  EST_SELECTION_DYNAMIQUE	( NAME :TREE )			return BOOLEAN;			--| NAME = R.A, A composant dynamique
    function  A_DISCRIMINANTS_PAR_DEFAUT( REC_TYPE :TREE )			return BOOLEAN;			--| discriminants avec valeur par defaut (LRM 3.7.1)

			-- OBJET RECORD COURANT : un discriminant lu en contexte d'expression
			-- (bornes, valeurs par defaut) l'est dans l'objet dont l'adresse est
			-- dans la variable de cadre REC_COURANT_NOM, au niveau REC_COURANT_LVL.
			-- REC_COURANT_LEN = 0 : pas d'objet courant (TROU au site de lecture).
    REC_COURANT_NOM			: STRING( 1 .. 64 );
    REC_COURANT_LEN			: NATURAL			:= 0;
    REC_COURANT_LVL			: LEVEL_NUM		:= 0;
    procedure POSER_REC_COURANT	( LVL :LEVEL_NUM; NOM :STRING );
    procedure OTER_REC_COURANT;

    OPERAND_OVERFLOW		: exception;

			-- ENTIERS EXACTS (lot 42, claude/conception_fixes_statiques_mul_div.md) :
			-- entiers relatifs de taille bornee, en chiffres de base 10 000 (C(1) poids
			-- faible), pour les valeurs statiques des fixes (numerateurs et denominateurs
			-- de PRINT_NUM, au-dela de 64 bits). Chiffres inutilises toujours nuls ;
			-- comparer par EGAL, jamais par "=" (lot 17).

			--------------
 	package		ENTIERS_EXACTS
			--------------
    is
      BASE		: constant		:= 10_000;
      MAX_CHIFFRES		: constant		:= 40;						--| 160 chiffres decimaux
      type CHIFFRES		is array( 1 .. MAX_CHIFFRES ) of INTEGER;

      type ENTIER_EXACT	is record
			  NEGATIF	: BOOLEAN		:= FALSE;
			  LONG	: NATURAL		:= 0;						--| 0 : valeur nulle
			  C	: CHIFFRES;							--| pas de valeur implicite (composant tableau d'un
			end record;								--| record, non traite par l'expanseur) : partir de NUL

      TROP_GRAND		: exception;								--| plus de MAX_CHIFFRES chiffres

      function  NUL						return ENTIER_EXACT;			--| zero, tous chiffres nuls (initialisation)
      function  LIRE		( S :STRING )		return ENTIER_EXACT;			--| chaine de PRINT_NUM : blancs, '-', zeros de tete
      function  EXACT		( I :LONG_INTEGER )		return ENTIER_EXACT;
      function  IMAGE_EXACTE		( E :ENTIER_EXACT )		return STRING;				--| "123", "-123", "0"
      function  EST_NUL		( E :ENTIER_EXACT )		return BOOLEAN;
      function  EGAL		( A, B :ENTIER_EXACT )	return BOOLEAN;
      function  OPPOSE		( A :ENTIER_EXACT )		return ENTIER_EXACT;
      function  PRODUIT		( A, B :ENTIER_EXACT )	return ENTIER_EXACT;
      function  QUOTIENT		( A, B :ENTIER_EXACT )	return ENTIER_EXACT;			--| tronque vers zero (comme "/" d'Ada)
      function  RESTE		( A, B :ENTIER_EXACT )	return ENTIER_EXACT;			--| signe de A (comme "rem")
      function  PGCD		( A, B :ENTIER_EXACT )	return ENTIER_EXACT;			--| positif ; PGCD( 0, 0 ) = 0
      function  TIENT_MOT		( E :ENTIER_EXACT )		return BOOLEAN;				--| lot 8 : MOT_FIRST .. MOT_LAST
      function  TIENT_64		( E :ENTIER_EXACT )		return BOOLEAN;				--| -2**63 .. 2**63 - 1
      function  VALEUR_64		( E :ENTIER_EXACT )		return LONG_INTEGER;			--| exige TIENT_64

    end	ENTIERS_EXACTS;
	--------------

  end	UTILS;
	-----

  package CODI	renames UTILS;
  use CODI;


  procedure CODE_ROOT ( ROOT :TREE );
  procedure CODE_OBJECT ( OBJECT :TREE );
  procedure CODE_SELECT_ALT_PRAGMA ( SELECT_ALT_PRAGMA :TREE );
  procedure CODE_EXCEPTION_ID ( EXCEPTION_ID :TREE );


				-----------
	package			EXPRESSIONS
				-----------
  is

    procedure CODE_EXP			( EXP		:TREE );
    procedure CODE_INDEXED			( INDEXED		:TREE );
    procedure CODE_STRING_LITERAL		( STRING_LITERAL	:TREE; STR_NAME :STRING;
					  TYPE_CTX :TREE := TREE_VOID );			--| lot 88 : composants controles (LRM 4.2)
    procedure CONTROLE_QUALIFICATION_AGREGAT	( QUALIFIED :TREE );					--| lot 89 : T'(L .. R => X), T tableau
												--| contraint : bornes egales (LRM 4.7)
    procedure CODE_DOUBLET_LITTERAL	( STRING_LITERAL	:TREE; STR_NAME :STRING;		--| lot 88 : STR, puis @doublet empile, aux
					  TYPE_CTX :TREE := TREE_VOID;				--| bornes du sous-type d'indice (LRM 4.2) ;
					  CONTROLE_NUL :BOOLEAN := FALSE );			--| litteral nul : S'FIRST /= BASE'FIRST
    procedure CODE_SELECTED			( SELECTED	:TREE; IS_SOURCE :BOOLEAN := TRUE;
					  CONTEXT :TREE := TREE_VOID );
    procedure CODE_SLICE			( SLICE		:TREE; IS_DESTINATION :BOOLEAN := TRUE );
    procedure CODE_STATIC_FIXED_VALUE		( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );	--| lot 42 : calcul exact ; BORNE_DE_TYPE, LRM 3.5.9
    function  VALEUR_FIXE_STATIQUE		( EXP, FIXED_TYPE :TREE )		return TREE;		--| lot 42 : SM_VALUE reel de EXP si FIXED_TYPE est un fixe
    procedure CODE_VALEUR_STATIQUE		( VALUE, CIBLE :TREE );					--| lot 93 : exportee (bornes flottantes)
												--| non formel, sinon TREE_VOID (LRM 4.9)
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );				--| lot 48 : resultat dans le type de base (LRM 4.5, 3.5.5)
    procedure CODE_AGGREGATE			( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC	:TREE; INFO :STRING;		--| lot 93 : bornes lues dans le patron INFO
					  PATRON :BOOLEAN := TRUE );				--| E5 : FALSE, INFO = bornes d'un objet
    procedure CODE_OBJECT_ADDRESS		( NAME :TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS	( EXP :TREE );
    procedure CODE_DOUBLET_DYNAMIQUE		( SELECTED :TREE; ANON :STRING );				--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_RECORD_EQUALITY		( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );--| lot 28
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING );			--| lot Booch A10 : pile @destination ; agregat aux bornes du descripteur
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" );
    function  PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING;					--| lot 93 : valeurs de contrainte d'abord
   		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
															--| discriminants = ceux de la contrainte
    procedure CODE_AFFECTATION_EN_TETE		( DST_ALL, SRC_EXP :TREE );					--| Q1b : X.all := V, X acces a tableau non contraint
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
    procedure CODE_INFO_COMPOSANT		( E :TREE;  ANON :STRING );					--| lot 58 : pile -> @info elaboree d'un composant tableau
    function  INFO_COMPOSANT_DISPONIBLE	( E :TREE )			return BOOLEAN;			--| lot 58 : CODE_INFO_COMPOSANT sans refus
    procedure CODE_ARRAY_OPERAND		( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );			--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
    procedure CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
					  DOUBLET_GARANTI :BOOLEAN := FALSE );				--| LRM 4.6 ; lot 41 : return (LRM 5.8)
    procedure CONVERTIR_SCALAIRE		( SRC_BRUT, TARGET_TYPE :TREE );				--| sommet de pile converti, sans contrôle (LRM 4.6)
    procedure CODE_DISCRETE_RANGE_BOUND		( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN );
    procedure BORNES_CHOIX			( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN );		--| bornes statiques d'un choix de variante (lot 24)
    procedure CODE_RANGE_CHECK		( TYPE_SPEC	:TREE );					--| PILIER CHECKS : gamme scalaire, valeur au
    procedure CODE_ZERO_DIVIDE_CHECK;									--| PILIER CHECKS E-E : diviseur au sommet,


  private

    procedure CODE_NAME		( NAME : TREE );
    procedure CODE_EXP_EXP		( EXP_EXP :TREE; TYPE_SPEC_HINT :TREE := TREE_VOID );
    procedure CODE_USED_OP		( USED_OP		:TREE );
    procedure CODE_USED_NAME_ID	( USED_NAME_ID	:TREE );
    procedure CODE_USED_CHAR		( USED_CHAR :TREE );
    procedure CODE_USED_OBJECT_ID	( USED_OBJECT_ID	:TREE );
    procedure CODE_ALL		( ADA_ALL		:TREE );

    procedure CODE_NUMERIC_LITERAL	( NUMERIC_LITERAL	:TREE );
    procedure CODE_NULL_ACCESS	( NULL_ACCESS	:TREE );
    procedure CODE_SHORT_CIRCUIT	( SHORT_CIRCUIT	:TREE );
    procedure CODE_PARENTHESIZED	( PARENTHESIZED :TREE );
												--| appels, allocateurs, conversions, qualifications,
												--| appartenance : paquetages internes du corps

    procedure CODE_VC_ID		( VC_ID		:TREE );

	-----------
  end	EXPRESSIONS;
	-----------

  package body UTILS is separate;


			-----------------
  package			REPRESENTED_ITEMS
			-----------------
  is

    function  REP_RECORD_USED_BITS		( TYPE_SPEC :TREE )		return INTEGER;

    function  REPRESENTED_RECORD_SIZE_BITS	( TYPE_SPEC :TREE )		return INTEGER;
    function  HAS_RECORD_REP			( TYPE_SPEC :TREE )		return BOOLEAN;
    function  EST_REP_ALIGNEE			( TYPE_SPEC :TREE )		return BOOLEAN;	--| lot 90
    function  EST_ELEMENTAIRE			( TYPE_SPEC :TREE )		return BOOLEAN;	--| lot 90
    procedure COMPOSANT_DANS_CLAUSE		( REC_TYPE, COMP_ID :TREE;  TROUVE :out BOOLEAN;	--| lot 90
					  BYTE_OFFSET, FIRST_BIT, LAST_BIT :out INTEGER );
    procedure CODE_REPRESENTED_RECORD_DECL	( TYPE_ID :TREE; TYPE_SPEC :TREE );
    function  HAS_COMPONENT_REP		( COMP_ID :TREE )		return BOOLEAN;
    procedure GET_COMPONENT_REP		( COMP_ID :TREE; BYTE_OFFSET :out INTEGER;
					  FIRST_BIT, LAST_BIT, WIDTH : out INTEGER );
    function  IS_SMALL_REP_RECORD		( TYPE_SPEC :TREE )		return BOOLEAN;
    procedure CODE_REPRESENTED_RECORD_AGGREGATE	( AGGREGATE :TREE; TYPE_SPEC :TREE );
    procedure CODE_LOAD_REP_COMPONENT		( COMP_ID :TREE );
    procedure CODE_STORE_REP_COMPONENT		( COMP_ID :TREE; VALUE_EXP  :TREE );

  end	REPRESENTED_ITEMS;
	-----------------

  package body REPRESENTED_ITEMS is separate;


				----------
	package			SYMBOLIQUE								--| lot 7 bis : objets et types pour le debogueur
				----------
  is

    procedure OBJET			( ID :TREE );							--| apres l'elaboration de sa declaration
    procedure INDICE		( ID :TREE; SYMBOLE :STRING );					--| parametre de boucle
    procedure PARAMETRES		( PARAM_S :TREE );							--| apres endPRMS

	----------
  end	SYMBOLIQUE;
	----------

  package body SYMBOLIQUE is separate;




				------------
	package			DECLARATIONS
				------------
  is

    procedure CODE_DECL		( DECL :TREE );
    procedure CODE_DECL_S		( DECL_S :TREE );
    procedure CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE );
    procedure CODE_PACKAGE_DECL	( PACKAGE_DECL :TREE );
    procedure CODE_HEADER		( HEADER :TREE );
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN );						--| empile FIRST / LAST d'un sous-type discret
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
				  BORNER :BOOLEAN := FALSE );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
    procedure ELABORER_PATRON		( NOM :STRING;  T :TREE;  CONTRAINTE :TREE := TREE_VOID );						--| lot 82 : patron NOM du sous-type tableau
												--| contraint T (anonyme), elabore ici
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
				  MUTABLE :BOOLEAN := FALSE;  INITIALISER :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
    procedure CODE_POSER_COMPOSANTS_RECORDS ( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );	--| lot 31 : apres allocation, composants records
												--| dynamiques poses en place (objet + OFS)
    function  A_COMPOSANTS_RECORDS	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 31 : record a composant record dynamique
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING;
				  CONTROLES_SEULS :BOOLEAN := FALSE );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses) ;
												--| lot 49 : CONTROLES_SEULS, contraintes seules (LRM 3.7.2)
    function  A_PATRON_CONTRAINTE	( T :TREE )		return BOOLEAN;				--| lot 51 : record statique a discriminants par
												--| defaut -- son patron porte _CONTR (LRM 3.7.4)
    procedure CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE );					--| lot 51 : patron de cadre d'un sous-type contraint
												--| anonyme de T (SIZ__, _CONTR = 1)
    procedure COMPATIBILITES_DIFFEREES	( BASE :TREE );						--| lot 91
    procedure CODE_TEST_VARIANTE	( VP, VAR_E, BASE :TREE;  OBJ_LVL_STR, OBJ_VAR :STRING );		--| lot 94 : exportee (CONTROLE_VARIANTE)
    procedure CONTROLER_COMPATIBILITE	( T :TREE;  ACCES, COMP_ID, OWNER :TREE := TREE_VOID;
				  ANONYME_SEUL :BOOLEAN := FALSE );				--| lot 49 : compatibilite d'une contrainte de record
    procedure CONTROLER_INTERVALLE_DISCRET	( DISCRETE_RANGE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING;  SAUF :TREE := TREE_VOID );
    procedure CONTROLER_DISCRET_IMMEDIAT	( DISCRETE_RANGE :TREE );						--| lot 87 : idem, bornes evaluees a part
												--| (choix d'agregat, tranche)	--| lot 87 : intervalle discret MARQUE range L .. R
												--| (LRM 3.3.2, 3.6.1) : bornes deja rangees en FST_ADR,
												--| LST_ADR, compatibles avec la marque
												--| STATIQUE a l'elaboration (objet d'essai, LRM 3.7.2)
    function  ELEMENT_TABLEAU	( T :TREE )		return TREE;				--| lot 27 : type des composants d'un tableau
    function  EST_TABLEAU_DYNAMIQUE	( T :TREE )		return BOOLEAN;				--| lot 27 : composants records dynamiques
    function  CHAMP_A_VARIANTES	( T :TREE )		return BOOLEAN;				--| lot 34 : record a composant record a variantes
    function  RECORD_A_VARIANTES	( T :TREE )		return BOOLEAN;				--| lot 34 : record (non represente) a partie variante
    procedure CODE_TAILLE_MAX	( REC_TYPE :TREE;  MAX_VAR :STRING );				--| lot 27 : taille maximale d'un objet non contraint (bornes ramenees)
    function  A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN;				--| lot 26 : record ou tableau contraint a valeurs implicites
    procedure CODE_INIT_IMPLICITE_TABLEAU ( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING;
					  PAS_VAR, GAB_VAR :STRING := "" );		--| lot 26 : composants d'un tableau (donnees dans DATA_VAR,
												--| longueur en octets dans LEN_VAR)


  private
    procedure CODE_NULL_COMP_DECL	( NULL_COMP_DECL :TREE );

			-- TYPE DECLARATION

    procedure CODE_TASK_DECL		( TASK_DECL :TREE );
    procedure CODE_UNIT_DECL		( UNIT_DECL :TREE );
    procedure CODE_SIMPLE_RENAME_DECL	( SIMPLE_RENAME_DECL :TREE );

			-- SUBPROGRAM DECLARATION

    procedure CODE_SUBP_ENTRY_HEADER	( SUBP_ENTRY_HEADER :TREE );
    procedure CODE_PARAM_S		( PARAM_S :TREE; FOR_FUNCTION :BOOLEAN := FALSE );
    procedure CODE_PARAM		( PARAM :TREE );
    procedure CODE_IN		( ADA_IN :TREE );
    procedure CODE_IN_OUT		( ADA_IN_OUT :TREE );
    procedure CODE_OUT		( ADA_OUT :TREE );

			-- VAR/CONST DECLARATION

    procedure CODE_VC_NAME		( VC_NAME :TREE; OBJECT_DECL :TREE := TREE_VOID );
    procedure CODE_ID_S_DECL		( ID_S_DECL :TREE );
    procedure CODE_EXCEPTION_DECL	( EXCEPTION_DECL :TREE );
    procedure CODE_DEFERRED_CONSTANT_DECL ( DEFERRED_CONSTANT_DECL :TREE );
    procedure CODE_EXP_DECL		( EXP_DECL :TREE );
    procedure CODE_NUMBER_DECL	( NUMBER_DECL :TREE );
    procedure CODE_OBJECT_DECL	( OBJECT_DECL :TREE );

    procedure CODE_ID_DECL		( ID_DECL :TREE );

	------------
  end	DECLARATIONS;
	------------




				------------
	package			INSTRUCTIONS
				------------
  is

    procedure CODE_STM_S		( STM_S :TREE );
    procedure CODE_STM		( STM :TREE );
    procedure CODE_PROCEDURE_CALL	( PROCEDURE_CALL :TREE; USED_NAME_ID : TREE );


  private

    procedure CODE_TEST_CLAUSE_ELEM_S	( TEST_CLAUSE_ELEM_S :TREE; STM_END_LBL :STRING );
    procedure CODE_COND_CLAUSE	( COND_CLAUSE :TREE; STM_END_LBL :STRING );
    procedure CODE_STM_ELEM		( STM_ELEM :TREE );
    procedure CODE_STM_PRAGMA		( STM_PRAGMA :TREE );
    procedure CODE_LABELED		( LABELED :TREE );
    procedure CODE_NULL_STM		( NULL_STM :TREE );
    procedure CODE_STM_WITH_EXP	( STM_WITH_EXP :TREE );
    procedure CODE_STM_WITH_EXP_NAME	( STM_WITH_EXP_NAME :TREE );
    procedure CODE_STM_WITH_NAME	( STM_WITH_NAME :TREE );
    procedure CODE_CALL_STM		( CALL_STM :TREE );
    procedure CODE_BLOCK_LOOP		( BLOCK_LOOP :TREE );
    procedure CODE_LOOP		( ADA_LOOP :TREE );
    procedure CODE_ASSIGN		( ASSIGN :TREE );
    procedure CODE_IF		( ADA_IF :TREE );
    procedure CODE_CASE		( ADA_CASE :TREE );
    procedure CODE_BLOCK		( BLOCK :TREE );
    procedure CODE_EXIT		( ADA_EXIT :TREE );
    procedure CODE_RETURN		( ADA_RETURN :TREE );
    procedure CODE_GOTO		( ADA_GOTO :TREE );
    procedure CODE_ACCEPT		( ADA_ACCEPT :TREE );
    procedure CODE_DELAY		( ADA_DELAY :TREE );
    procedure CODE_SELECTIVE_WAIT	( SELECTIVE_WAIT :TREE );
    procedure CODE_TERMINATE		( ADA_TERMINATE :TREE );
    procedure CODE_ENTRY_STM		( ENTRY_STM :TREE );
    procedure CODE_COND_ENTRY		( COND_ENTRY :TREE );
    procedure CODE_TIMED_ENTRY	( TIMED_ENTRY :TREE );
    procedure CODE_ABORT		( ADA_ABORT :TREE );
    procedure CODE_CLAUSES_STM	( CLAUSES_STM :TREE );
    procedure CODE_RAISE		( ADA_RAISE :TREE );
    procedure CODE_CODE		( CODE :TREE );

	------------
  end	INSTRUCTIONS;
	------------

				------
	package			TACHES								--| tasking E2 : expansion des taches (LRM 9)
				------
  is

    procedure CODE_TASK_DECL		( TASK_DECL :TREE );						--| type tache, tache simple
    procedure CODE_TASK_VAR		( VC_NAME, TASK_SPEC :TREE );					--| objet d'un type tache
    procedure CODE_TASK_BODY		( TASK_BODY :TREE );

    procedure OUVRIR_REGION		( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN );			--| CODE_BLOCK_BODY : avant les declarations,
    procedure ACTIVER_REGION		( BLOCK_BODY :TREE );						--| apres elles, a la fin du bloc
    procedure FERMER_REGION;
    procedure SORTIE_DE_MAITRE;									--| RETURN, EXIT, GOTO a travers un maitre

    procedure EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE );						--| CODE_PROCEDURE_CALL : avant les parametres,
    procedure APPELER_ENTREE		( ENTRY_ID :TREE );						--| a la place du CALL
    procedure CODE_ACCEPT		( ADA_ACCEPT :TREE );
    function  DANS_UN_ACCEPT						return BOOLEAN;
    procedure CODE_RETURN_D_ACCEPT;

    procedure CODE_ATTRIBUT		( ATTRIBUTE :TREE );						--| 'CALLABLE, 'TERMINATED, 'COUNT, 'STORAGE_SIZE
    function  EST_ATTRIBUT_TACHE	( ATTRIBUTE :TREE )		return BOOLEAN;			--| un de ceux-la

				--| lot E4
    procedure NOUVELLE_UNITE;									--| debut d'une unite de compilation
    procedure DECLARER_UN_OBJET	( VC_NAME :TREE );						--| l'objet qui se declare
    procedure VALEUR_INITIALE		( T :TREE );							--| composant acces : null ; tache : une tache neuve
    procedure FIN_DE_SPEC		( PACK_ID, PACKAGE_SPEC :TREE );				--| activation sans corps de paquetage
    procedure CODE_TYPE_ACCES		( TYPE_ID :TREE );						--| maitre d'un type acces a des taches
    procedure DEBUT_D_ALLOCATEUR	( ALLOCATOR :TREE );
    procedure FIN_D_ALLOCATEUR	( ALLOCATOR :TREE );

				--| lot E3
    procedure CODE_APPEL_BORNE	( STM :TREE );							--| appel conditionnel ou temporise
    procedure CODE_SELECTIVE_WAIT	( SELECTIVE_WAIT :TREE );
    function  DELAI_DEJA_COMPTE	( ADA_DELAY :TREE )		return BOOLEAN;			--| DELAY d'un select, pas une instruction
    procedure CODE_ABORT		( ADA_ABORT :TREE );
    procedure CODE_CLAUSE_DE_LONGUEUR	( NAMED_REP :TREE );						--| for T'STORAGE_SIZE use E;
    procedure CODE_PRAGMA		( ADA_PRAGMA :TREE );						--| PRIORITY du programme principal
    function  CONTIENT_DES_TACHES	( T :TREE )			return BOOLEAN;			--| type tache, ou composite qui en contient

				--| lot E5
    procedure CODE_NOM_D_UNITE	( DEFN :TREE );							--| le nom d'un type tache, dans son corps
    procedure CODE_TYPE_DERIVE	( TYPE_ID :TREE );						--| type NT is new T; : son descripteur de type
    procedure CODE_RENOMMAGE_D_ENTREE	( SUBPROG_ENTRY_DECL :TREE );					--| procedure P renames T.E;
    procedure EMPILER_TACHE_RENOMMEE	( PROC_ID :TREE );						--| appel de P : la tache, avant les parametres
    procedure DEBUT_DE_BLOC		( BLOCK_ID :TREE );						--| CODE_BLOCK : un bloc du corps d'un accept est
    procedure FIN_DE_BLOC;										--| dans le namespace du cadre de l'accept

	------
  end	TACHES;
	------

  package body EXPRESSIONS  is separate;




				----------
	package			STRUCTURES
				----------
  is

    procedure CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE );
    procedure CODE_BLOCK_BODY		( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN := FALSE );
    procedure CODE_SUBPROGRAM_BODY	( SUBPROGRAM_BODY :TREE );					--| lot 64 : aussi pour le corps copie d'une instance
    procedure CODE_PACKAGE_BODY	( PACKAGE_BODY :TREE );						--| lot 65 : aussi pour le corps copie d'une instance


  private

    procedure CODE_WITH_CONTEXT	( CONTEXT_ELEM_S  :TREE; EMIT_INCLUDES :BOOLEAN := TRUE );
    procedure CODE_SUBUNIT_BODY	( SUBUNIT_BODY :TREE );
    procedure CODE_TASK_BODY		( TASK_BODY :TREE );
    procedure CODE_EXCEPTIONS_ALTERNATIVE_S ( ALTERNATIVE_S :TREE );

	----------
  end	STRUCTURES;
	----------

  package body DECLARATIONS  is separate;								--| lot 64 : apres STRUCTURES (instances copiees)
  package body STRUCTURES    is separate;
  package body INSTRUCTIONS  is separate;
  package body TACHES        is separate;								--| tasking E2



				---------
  procedure			CODE_ROOT			( ROOT :TREE )
  is
    USER_ROOT	:constant TREE	:= D( XD_USER_ROOT, ROOT );
    COMPILATION	:constant TREE	:= D( XD_STRUCTURE, USER_ROOT );
    COMPLTN_UNIT_S  :constant TREE	:= D( AS_COMPLTN_UNIT_S, COMPILATION );
  begin
    declare
      COMPLTN_UNIT_SEQ	: SEQ_TYPE	:= LIST ( COMPLTN_UNIT_S );
      COMPLTN_UNIT		: TREE;
    begin
      while not IS_EMPTY( COMPLTN_UNIT_SEQ ) loop
        POP( COMPLTN_UNIT_SEQ, COMPLTN_UNIT );
        CODI.OPEN_OUTPUT_FILE( GET_LIB_PREFIX & PRINT_NAME( D( XD_LIB_NAME, COMPLTN_UNIT ) ) );

        STRUCTURES.CODE_COMPILATION_UNIT ( COMPLTN_UNIT );

        CODI.CLOSE_OUTPUT_FILE;
      end loop;
    end;

  end	CODE_ROOT;
	---------


			-------------------
  procedure		CODE_CONTEXT_PRAGMA		( CONTEXT_PRAGMA :TREE )
  is			-------------------
  begin
    null;												--| INTENTIONNEL (partiel) : pragma de contexte sans
												--| effet de code ; trier ICI si l'un devient signifiant
  end	CODE_CONTEXT_PRAGMA;
	-------------------


			-----------------
  procedure		CODE_BLOCK_MASTER		( BLOCK_MASTER :TREE )
  is			-----------------
  begin
    TROU( "CODE_BLOCK_MASTER (tasking/masters hors perimetre)", BLOCK_MASTER );					--| vague 4 : corps vide

  end	CODE_BLOCK_MASTER;
	-----------------


			--------------------
  procedure		CODE_DERIVED_SUBPROG	( DERIVED_SUBPROG :TREE )
  is			--------------------
  begin
			--| Vague 4 : semantique REELLE non couverte -- SUBPROGRAM_ORIGIN
			--| ne suit que les chaines de RENAMES, pas la derivation : un
			--| appel au sous-programme derive viserait un label jamais emis.
    TROU( "CODE_DERIVED_SUBPROG", DERIVED_SUBPROG );

  end	CODE_DERIVED_SUBPROG;
	--------------------


			--------------------
  procedure		CODE_IMPLICIT_NOT_EQ	( IMPLICIT_NOT_EQ :TREE )
  is			--------------------
  begin
    null;												--| INTENTIONNEL (elucide vague 4) : le "/=" implicite est
												--| resolu AU SITE D'USAGE par symbole d'operateur
												--| (expressions : egalites scalaires, BLKCMP, records) --
												--| rien a declarer ici

  end	CODE_IMPLICIT_NOT_EQ;
	--------------------


			-----------------------
  procedure		CODE_SUBTYPE_INDICATION	( SUBTYPE_INDICATION, TYPE_DECL :TREE )
  is			-----------------------
    TYPE_ID		: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    INTEGER_SPEC		: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
  begin
    DI( CD_LEVEL,	  INTEGER_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  INTEGER_SPEC, TRUE );

  end	CODE_SUBTYPE_INDICATION;
	-----------------------



  procedure CODE_OBJECT ( OBJECT :TREE ) is
  begin
    case OBJECT.TY is
    when DN_VARIABLE_ID =>
      PUT( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab );
      if  DI( CD_LEVEL, OBJECT ) /= INTEGER( CODI.CUR_LEVEL )					--| lot 67 : chemin (objet d'un paquetage,
        or else  D( XD_REGION, OBJECT ).TY = DN_PACKAGE_ID					--| d'une instance : cc3234a)
        or else  CODI.DANS_PAQUETAGE							--| lot 94
      then
        CODI.REGIONS_PATH( OBJECT );
      end if;
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, OBJECT ) ) & "_disp" );

    when DN_IN_ID =>
      PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab & PRINT_NAME( D( LX_SYMREP, OBJECT ) ) );

    when DN_IN_OUT_ID | DN_OUT_ID =>
      PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab & PRINT_NAME( D( LX_SYMREP, OBJECT ) ) );

    when DN_INDEXED =>
      EXPRESSIONS.CODE_INDEXED( OBJECT );

    when DN_USED_OBJECT_ID =>
      CODE_OBJECT( D( SM_DEFN, OBJECT ) );

    when DN_CONSTANT_ID =>
      PUT_LINE( tab & "LIA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ','
	      & tab & PRINT_NAME( D( LX_SYMREP, OBJECT ) ) & "_disp" );					-- LOAD CONSTANT ADDRESS

    when others =>
      PUT_LINE( "!!! LOAD_OBJECT_ADDRESS : OBJECT.TY ILLICITE " & NODE_NAME'IMAGE ( OBJECT.TY ) );
      raise PROGRAM_ERROR;
    end case;
  end;


			----------------------
  procedure		CODE_SELECT_ALT_PRAGMA	( SELECT_ALT_PRAGMA :TREE )
  is			----------------------
  begin
    null;												--| INTENTIONNEL : pragma d'alternative select, aucun code

  end	CODE_SELECT_ALT_PRAGMA;
	----------------------


  procedure CODE_EXCEPTION_ID ( EXCEPTION_ID :TREE ) is
  begin
    declare
      LBL :constant STRING := NEW_LABEL;
    begin
      PUT_LINE( "; EXL" & tab & LBL );
    end;
  end;



  procedure DBGSTOP is begin null; end;									--| INTENTIONNEL : crochet de point d'arret debogueur


			------
  procedure		RELAIS		( GENRE :STRING )							--| lot 7
  is			------
  begin
    PUT_LINE( ";@D " & GENRE & "_site_:" );
    PUT_LINE( ";@D SA 0, EXC_SITE_disp" );
    PUT_LINE( ";@D BRA " & GENRE & "_raise_" );
  end	RELAIS;
	------


begin
  if  NOM_TEXTE /= ""  then
    IDL.PROFIL_32 := CPU_NAME = "ARMV6";									--| lot 8 : BIND ; CODE verifiera que la bibliotheque l'est
  end if;
  CODI.CHOISIR_LE_PROFIL;

  if  NOM_TEXTE = ""  then										-- Pas de fabrication du .fas (tête d'assemblage fasmg)
    OPEN_IDL_TREE_FILE( LIB_PATH(1..LIB_PATH_LENGTH) & "$$$.TMP" );
    if DI( XD_ERR_COUNT, TREE_ROOT ) = 0
    then
      CODE_ROOT( TREE_ROOT );
    end if;
    CLOSE_IDL_TREE_FILE;

  else												-- Fabriquer le .fas
			--------------------
			CREATE_FAS_MAIN_FILE:
    declare
      LAST_NAME_CHAR	: POSITIVE	:= NOM_TEXTE'FIRST;
      UPPER_NAME		: STRING( NOM_TEXTE'RANGE );
    begin
FIND_DOT_IF_ANY_AND_UPCASE:
      for  I in NOM_TEXTE'RANGE  loop
        if  NOM_TEXTE( I ) in 'a' .. 'z'  then
	UPPER_NAME( I ) := CHARACTER'VAL( CHARACTER'POS( 'A' )
				+ CHARACTER'POS( NOM_TEXTE( I ) ) - CHARACTER'POS( 'a' ) );
        else UPPER_NAME( I ) := NOM_TEXTE( I );
        end if;
        exit when  NOM_TEXTE( I ) = '.';
        LAST_NAME_CHAR := I;
      end loop	FIND_DOT_IF_ANY_AND_UPCASE;

      declare
        F		: FILE_TYPE;
        NOM_FAS	: STRING renames UPPER_NAME( UPPER_NAME'FIRST .. LAST_NAME_CHAR );
        PATH_NAME	:constant STRING	:= IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH )
					& NOM_DE_FICHIER( NOM_FAS ) & '.' & CPU_NAME & OS_NAME( OS_NAME'FIRST ) & "FAS";	-- lot 76
      begin
        begin													--| lot 111 : le fichier principal est toujours recrit
	CREATE( F, OUT_FILE, PATH_NAME );
	SET_OUTPUT( F );

	PUT( tab & "include '../../src/expander/fasmg/codi_" );
	if  CPU_NAME = "X86_64"  then
	  PUT( "x86_64" & OS_NAME( OS_NAME'FIRST ) );

	elsif  CPU_NAME = "ARM64"  then
	  PUT( "arm64" );

	elsif  CPU_NAME = "RISCV64"  then
	  PUT( "riscv64" );

	elsif  CPU_NAME = "ARMV6"  then								--| lot 8
	  PUT( "armv6" );
	end if;
	PUT_LINE( ".finc'" );

	PUT_LINE( "STANDARD = 'STANDARD'" );
	PUT_LINE( "namespace STANDARD" );
	PUT_LINE( "  virtual at " & IMAGE( STACK_ELEMENT_SIZE ) );
	PUT_LINE( "    VARzone::" );
	PUT_LINE( "  end virtual" );

	PUT_LINE( tab & "LINK" & tab & "0, loc_siz" );
				-- Lot 7.  Les lignes ";@D" ne comptent que pour CODE /DEBUG ; ailleurs, ce sont des commentaires.
				-- EXC_SITE : @doublet de la chaine "fichier:ligne" de la derniere levee d'exception.
	PUT_LINE( ";@D VAR EXC_SITE_disp, " & CODI.T_ADR );
	PUT_LINE( ";@D STR EXC_INCONNU__, '?'" );
	PUT_LINE( ";@D LCA EXC_INCONNU__.data_ptr" );
	PUT_LINE( ";@D SA 0, EXC_SITE_disp" );

	PUT_LINE( "include '" & CATALOGUE.PREFIXE_DE( "_STANDRD.DCL" ) & "_STANDRD.FINC'" );			--| lot 112 : la ou est le runtime, bibliotheque parente comprise

   -- PILIER 11 EXCEPTIONS : contexte-sentinelle en fond de la pile des contextes de reprise
	PUT_LINE( tab & "EXC_MACH" & tab & "0, EXC_CTX0__dat" );						-- photo niveau 0 (NXT_LVL=1 : FP(0))
	PUT_LINE( tab & "LCA" & tab & "exc_uncaught_" );
	PUT_LINE( tab & "SA" & tab & "0, EXC_CTX0__dat + _EXCEPTION_CONTEXT.DISPATCH" );
	PUT_LINE( tab & "LVA" & tab & "0, EXC_CTX0__dat" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_TOP_CTX_disp" );					-- (PREV_CTX de la sentinelle : jamais lu)

	CATALOGUE.ORDONNER( NOM_DE_FICHIER( NOM_FAS ) & ".DCL" );					--| lot 111 : toute la fermeture, dans l'ordre d'elaboration
	for  I in 1 .. CATALOGUE.NOMBRE_A_INCLURE  loop
	  PUT_LINE( "include '" & CATALOGUE.A_INCLURE( I ) & "'" );
	end loop;
	PUT_LINE( tab & "CALL" & tab & "STANDARD., " & NOM_FAS & "_L1" );
	for  I in 1 .. CATALOGUE.NOMBRE_A_INCLURE  loop							--| tasking E1 : le noyau est dans la fermeture :
	  declare											--| les taches des paquetages de bibliotheque sont
	    NOM	:constant STRING	:= CATALOGUE.A_INCLURE( I );					--| attendues (LRM 9.4). FIN_DU_PROGRAMME est le
	  begin											--| premier sous-programme de TASKING, d'ou L1
	    if  NOM'LENGTH >= 12  and then  NOM( NOM'LAST - 11 .. NOM'LAST ) = "TASKING.FINC"
	        and then  ( NOM'LENGTH = 12  or else  NOM( NOM'LAST - 12 ) = '/' )
	    then
	      PUT_LINE( tab & "CALL" & tab & "STANDARD.TASKING. ,FIN_DU_PROGRAMME_L1" );
	    end if;
	  end;
	end loop;
	PUT_LINE( tab & "SYS_EXIT" );

    -- PILIER 11 EXCEPTIONS : region inatteignable (apres SYS_EXIT)						-- deroulage + sentinelle
	PUT_LINE( "exc_raise_:" );									-- instance unique ; les raise viennent par BRA
	PUT_LINE( tab & "EXC_RAISE" & tab & "EXCEPTIONS_TOP_CTX_disp" );
	PUT_LINE( "exc_uncaught_:" );									-- dispatch du contexte-sentinelle
	PUT_LINE( tab & "STR" & tab & "EXC_MSG__, 'EXCEPTION NON RATTRAPEE : '" );
	PUT_LINE( tab & "STR" & tab & "EXC_NL__, 10" );
	PUT_LINE( tab & "LCA" & tab & "EXC_MSG__.data_ptr" );
	PUT_LINE( tab & "SYS_PUT_STR" );
	PUT_LINE( tab & "LA" & tab & "0, EXCEPTIONS_CURRENT_disp" );					-- le symbole EST son diagnostic
	PUT_LINE( tab & "SYS_PUT_STR" );
	PUT_LINE( ";@D STR EXC_OUVRANTE__, ' ('" );								--| lot 7 : ou l'exception a ete levee
	PUT_LINE( ";@D LCA EXC_OUVRANTE__.data_ptr" );
	PUT_LINE( ";@D SYS_PUT_STR" );
	PUT_LINE( ";@D LA 0, EXC_SITE_disp" );
	PUT_LINE( ";@D SYS_PUT_STR" );
	PUT_LINE( ";@D STR EXC_FERMANTE__, ')'" );
	PUT_LINE( ";@D LCA EXC_FERMANTE__.data_ptr" );
	PUT_LINE( ";@D SYS_PUT_STR" );
	PUT_LINE( tab & "LCA" & tab & "EXC_NL__.data_ptr" );
	PUT_LINE( tab & "SYS_PUT_STR" );
	PUT_LINE( tab & "SYS_EXIT" & tab & "1" );

    -- PILIER CHECKS : trampolines de levee des predefinies. Instance unique par executable,
    -- atteinte par BT/BF depuis les sites de check ; ne font que POSER l'identite et sauter
    -- au deroulage (pilier 11). Pas de photographie : l'invariant de frontiere d'instruction
    -- couvre le saut depuis toute profondeur d'expression, comme pour raise.
	PUT_LINE( "ce_raise_:" );									-- CONSTRAINT_ERROR
	PUT_LINE( tab & "LCA" & tab & "CONSTRAINT_ERROR__exc.data_ptr" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
	PUT_LINE( "ne_raise_:" );									-- NUMERIC_ERROR (utilise a partir de E-E)
	PUT_LINE( tab & "LCA" & tab & "NUMERIC_ERROR__exc.data_ptr" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
	PUT_LINE( "se_raise_:" );									--| lot Booch A20 : STORAGE_ERROR (tas epuise,
	PUT_LINE( tab & "LCA" & tab & "STORAGE_ERROR__exc.data_ptr" );					--| faute 136 de LLIR V8, LRM 4.8(13) et 11.1)
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
	PUT_LINE( "pe_raise_:" );									--| lot 85 : PROGRAM_ERROR (fin de fonction,
	PUT_LINE( tab & "LCA" & tab & "PROGRAM_ERROR__exc.data_ptr" );					--| LRM 6.5 ; acces avant elaboration,
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );					--| LRM 3.9)
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );

				-- Lot 7, CODE /DEBUG : chaque site de levee a, apres le code, un relais qui empile l'adresse de
				-- sa chaine "fichier:ligne" et saute ici (TARGET_CODE.EMITS.DEBOGAGE).
	RELAIS( "ce" );  RELAIS( "ne" );  RELAIS( "se" );  RELAIS( "pe" );  RELAIS( "exc" );


	PUT_LINE( " virtual VARzone" );
	PUT_LINE( "   loc_siz = $" );
	PUT_LINE( "  end virtual" );
	PUT_LINE( "end namespace" );
	CLOSE( F );
	SET_OUTPUT( STANDARD_OUTPUT );
	PUT_LINE( "TLALOC/Ada 83 - " & PATH_NAME & " created" );
        end;
      end;
    end		CREATE_FAS_MAIN_FILE;
		--------------------

  end if;

	--------
end	EXPANDER;
	--------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
