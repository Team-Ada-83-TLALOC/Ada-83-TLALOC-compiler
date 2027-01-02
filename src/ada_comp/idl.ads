------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with DIANA_NODE_ATTR_CLASS_NAMES;
use  DIANA_NODE_ATTR_CLASS_NAMES;
					---
		package			IDL
					---
is

  PROJECT_PATH			: STRING( 1..256 )		:= (others=>' ');				--| CHEMIN D ACCES AU REPERTOIRE PROJET QUI CONTIENT LA LIBRAIRIE /ADA__LIB
  PROJECT_PATH_LENGTH		: NATURAL			:= 0;					--| LONGUEUR DU CHEMIN PROJET

  LIB_PATH			: STRING( 1..256 )		:= (others=>' ');				--| CHEMIN D ACCES AU REPERTOIRE LIBRAIRIE
  LIB_PATH_LENGTH			: NATURAL := 0;
  DEFAULT_LIB_PATH			: STRING( 1..9 )		:= "ADA__LIB/";				--| CHEMIN D ACCES AU REPERTOIRE LIBRAIRIE

  TASKING_VU			: BOOLEAN			:= FALSE;					--| TASKING E1 : LE SOURCE EN COURS EMPLOIE UN MOT RESERVE DES TACHES ;
												--| SES UNITES DEPENDENT ALORS DU NOYAU TASKING (WITH IMPLICITE)


  PROFIL_32			: BOOLEAN			:= FALSE;					--| LOT 8 : PROFIL DE LA BIBLIOTHEQUE, QUI EST CELUI DE SON STANDARD : SANS
												--| LONG_INTEGER, C'EST P32 (CELLULE, ADRESSE, INTEGER, FLOAT DE 32 BITS).
												--| POSE PAR SEM_PHASE A CHAQUE UNITE, LU PAR L'EXPANSEUR. TOUTES LES UNITES
												--| D'UNE BIBLIOTHEQUE ONT LE MEME STANDARD : LES PROFILS NE SE MELANGENT PAS


		--|   C R E A T I O N  /  O U V E R T U R E   F E R M E T U R E   D E	  F I C H I E R   D I A N A

  procedure CREATE_IDL_TREE_FILE	( PAGE_FILE_NAME :STRING );						--| CREE UN FICHIER D'ARBRE DIANA
  procedure OPEN_IDL_TREE_FILE	( PAGE_FILE_NAME :STRING );						--| OUVRE UN FICHIER D'ARBRE DEJA EXISTANT
  procedure CLOSE_IDL_TREE_FILE;									--| FERMETURE DU FICHIER D'ARBRE
  procedure DELETE_IDL_TREE_FILE;


		--|   E T A P E S	F R O N T A L E S	D E   C O M P I L A T I O N

  procedure PAR_PHASE		( PATH_TEXTE, NOM_TEXTE, LIB_PATH :STRING );				--| ANALYSE SYNTAXIQUE DU FICHIER "NOM_TEXTE", PRODUIT UN FICHIER D'ARBRE PARTIELLEMENT ATTRIBUE
  procedure SRC_PHASE;										--| LOT 114 : RELEVE DES UNITES DU SOURCE (NOMS, WITH, SOUCHES) AU CATALOGUE
  procedure LIB_PHASE;										--| INSERTION DES ELEMENTS DE LIBRAIRIE UTILISES DANS L'ARBRE DIANA
  procedure SEM_PHASE;										--| ANALYSE SEMANTIQUE DU FICHIER ARBRE DIANA
  procedure ERR_PHASE		( ACCES_TEXTE :STRING );						--| ECRITURE DES ERREURS POUR LES ANALYSES SUR L'ARBRE
  procedure WRITE_LIB;										--| MODIFICATION DES INFORMATIONS DE LIBRAIRIE SUITE A LA COMILATION DE "NOM_TEXTE.DIA"
  procedure PRETTY_DIANA		( OPTION :CHARACTER := 'U' );

  NB_ERREURS		: NATURAL		:= 0;							--| LOT 114 : ERREURS DE LA DERNIERE COMPILATION, POSE PAR ERR_PHASE


  --| DISPOSITIF D'ACCES A UN ARBRE DIANA. POUR UTILISER LES ELEMENTS ATTRIBUTE_NAME ET NODE_NAME ET LES CLASS_,
  --| IL FAUT SE REFERER AU DOCUMENT DE L'IDL DIANA

  type SHORT			is range -32_768 .. 32767;		for SHORT'SIZE use 16;
  type POSITIVE_SHORT		is range 0 .. 32767;		for POSITIVE_SHORT'SIZE use 15;
  type PAGE_IDX			is range 0 .. 16#7FFF#;		for PAGE_IDX'SIZE use 15;
  type LINE_IDX			is range 0 .. 127;			for LINE_IDX'SIZE use 7;
  subtype ATTR_NBR			is LINE_IDX;
  type LINE_NBR			is range 0 .. 128;

  type SRCCOL_IDX			is range 0 .. 255;			for SRCCOL_IDX'SIZE use 8;

  type VPTR_TYPE			is (P, S, L, HI);							--| PTR NOEUD, SOURCE_POS, LIST, HEADER/INTEGER

  type TREE (PT : VPTR_TYPE := P)	is record								--| PAR DEFAUT POINTEUR DE NOEUD
				  case PT is
				  when P | L =>							--| POINTEUR NORMAL DE NOEUD OU ATTRIBUT LISTE
				    TY		: NODE_NAME;					--| TYPE DE NOEUD
				    PG		: PAGE_IDX;					--| REFERENCE DE PAGE VIRTUELLE
				    LN		: LINE_IDX;					--| DECALAGE DANS UNE PAGE VIRTUELLE
				  when S =>							--| POINTEUR DE SOURCE_LINE AVEC COLONNE SOURCE EN PLACE DU TYPE
				    COL		: SRCCOL_IDX;					--| NUMERO DE COLONNE DANS LE TEXTE SOURCE
				    SPG		: PAGE_IDX;					--| REFERENCE DE PAGE VIRTUELLE
				    SLN		: LINE_IDX;					--| DECALAGE DANS UNE PAGE VIRTUELLE
				  when HI =>							--| HEADER DE NOEUD OU INTEGER (SHORT) CODE PAR VALEUR ABSOLUE ET INDICATEUR DE COMPLEMENT A DEUX
				    NOTY		: NODE_NAME;					--| TYPE DE NOEUD
				    ABSS		: POSITIVE_SHORT;					--| VALEUR ABSOLUE D UN SHORT POUR UNE VALEUR ENTIERE
				    NSIZ		: ATTR_NBR;					--| NOMBRE D ATTRIBUTS DU NOEUD (SI ENTETE) OU INDICATEUR DE COMPLEMENT 0+ 1- POUR ABSS
				  end case;
				end record;
						for TREE'SIZE use 32;
						for TREE use record at mod 4;
							PT	at 0 range 0..1;
							LN	at 0 range 2..8;
							SLN	at 0 range 2..8;
							NSIZ	at 0 range 2..8;
							PG	at 0 range 9..23;
							SPG	at 0 range 9..23;
							ABSS	at 0 range 9..23;
							COL	at 0 range 24..31;
							TY	at 0 range 24..31;
							NOTY	at 0 range 24..31;
						end record;

  TREE_NIL		:constant TREE	:= (P, TY => DN_NIL,   PG => 0, LN => 0);
  TREE_VOID		:constant TREE	:= (P, TY => DN_VOID,  PG => 0, LN => 0);			--| POINTEUR NON TYPE MAIS PAS NIL EN GENERAL (POINTE QUELQUE CHOSE)
  TREE_ROOT		:constant TREE	:= (P, TY => DN_ROOT,  PG => 1, LN => 0);
  TREE_VIRGIN		:constant TREE	:= (P, TY => DN_VIRGIN, PG => 0, LN => 0);			--| POINTEUR NON INITIALISE

  type SEQ_TYPE		is record
			  FIRST, NEXT	: TREE;
			end record;


		--|   A C C E S   A	  L ' A R B R E

  function  MAKE			( NN :NODE_NAME )				return TREE;		--| AJOUTE UN NOEUD DE TYPE NODE_NAME

  procedure D			( AN :ATTRIBUTE_NAME; T :TREE; V :TREE );				--| ECRITURE D'UN ATTRIBUT CONTENANT UN ARBRE
  function  D			( AN :ATTRIBUTE_NAME; T :TREE )		return TREE;		--| LECTURE D'UN ATTRIBUT CONTENANT UN ARBRE
  function  A_ATTRIBUT		( AN :ATTRIBUTE_NAME; T :TREE )		return BOOLEAN;		--| LOT 95 : LE NOEUD T PORTE-T-IL L'ATTRIBUT AN ?

  procedure DB			( AN :ATTRIBUTE_NAME; T :TREE; V :BOOLEAN );				--| ECRITURE D'UN ATTRIBUT CONTENANT UN BOOLEEN
  function  DB			( AN :ATTRIBUTE_NAME; T :TREE )		return BOOLEAN;		--| LECTURE D'UN ATTRIBUT CONTENANT UN BOOLEEN

  procedure DI			( AN :ATTRIBUTE_NAME; T :TREE; V :INTEGER );				--| ECRITURE D'UN ATTRIBUT CONTENANT UN ENTIER (16 BITS)
  function  DI			( AN :ATTRIBUTE_NAME; T :TREE )		return INTEGER;		--| LECTURE D'UN ATTRIBUT CONTENANT UN ENTIER (16 BITS)

  function  LIST			( T :TREE )				return SEQ_TYPE;		--| REND LA LISTE CONTENUE DANS UN NOEUD POINTE PAR LE POINTEUR D'ARBRE
  function  IS_EMPTY		( S :SEQ_TYPE )				return BOOLEAN;		--| TESTE UNE LISTE
  procedure POP			( S :in out SEQ_TYPE; T :out TREE );					--| EXTRAIT UN ELEMENT DE LISTE ET REPOINTE S SUR LE RESTE

  function  PRINT_NAME		( T :TREE )				return STRING;		--| TXTREP OR SYMBOL_REP
  function  PRINT_NUM		( T :TREE )				return STRING;		--| DN_NUM_VAL
  function  NODE_IMAGE		( NN :NODE_NAME )				return STRING;		--| CHAINE REPRESENTANT UN NOEUD
  function  ATTR_IMAGE		( AN :ATTRIBUTE_NAME )			return STRING;		--| CHAINE REPRESENTANT UN NOM D'ATTRIBUT

  function  GET_LIB_PREFIX							return STRING;		--| UTILISEE PAR LIB_PHASE ET WRITE_LIB
  function  NOM_DE_FICHIER		( NOM :STRING )				return STRING;		--| LOT 76 : BASE D'UN NOM DE FICHIER DE BIBLIOTHEQUE (240 CAR. AU PLUS)
  function  DECLS_EXIGENT_UN_CORPS	( DECL_S :TREE )				return BOOLEAN;		--| LOT 111 : LRM 7.1, POUR LE FRONTAL ET POUR LE CATALOGUE
  function  ANONYMOUS_NAME_AT		( T :TREE; CUSTOM_PREFIX :STRING := ""  )	return STRING;		--| UTILISEE PAR EXPANDER

  procedure DEBUG_STOP;

			---------
	package		PRINT_NOD									--| AFFICHAGE DE TOUT OU PARTIE DE L'ARBRE
  is			---------

    procedure PRINT_TREE		( T :TREE );
    function  L_PRINT_TREE		( T :TREE )				return NATURAL;		--| RETOURNE LE NOMBRE DE CARACTERES
    procedure PRINT_NODE		( T :TREE; INDENT :NATURAL :=0 );

  end	PRINT_NOD;
	---------


  pragma INLINE ( DB );
  pragma INLINE ( DI );
  pragma INLINE ( D );

	---
end	IDL;
	---

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
