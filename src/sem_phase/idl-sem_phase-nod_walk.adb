------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)

					--------
package body				NOD_WALK
is					--------

  use DEF_UTIL;
  use VIS_UTIL;
  use MAKE_NOD;
  use EXP_TYPE, EXPRESO;
  use REQ_UTIL;
  use RED_SUBP;
  use DEF_WALK;
  use SET_UTIL;
  use STM_WALK;
  use PRA_WALK;
  use ATT_WALK;
  use HOM_UNIT;
  use DERIVED; -- REMEMBER_DERIVED_DECL

  EQUAL_SYM     : TREE := TREE_VOID; -- STORESYM("=");
  NOT_EQUAL_SYM : TREE := TREE_VOID; -- STORESYM("/=");

  type TABLE_PAQUETAGES	is array (1 .. 100) of TREE;					--| LOT 100 : PAQUETAGES DONT ON PARCOURT
  PARTIES_VISIBLES	: TABLE_PAQUETAGES;							--| LA PARTIE VISIBLE (LRM 3.4)
  NB_PARTIES_VISIBLES	: NATURAL	:= 0;
  DANS_FORMELS_GENERIQUES	: BOOLEAN	:= FALSE;						--| LOT 101 : PARTIE FORMELLE GENERIQUE

      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FORCE_UPPER_CASE
  procedure FORCE_UPPER_CASE (OPERATOR_ID : TREE) is
    function MAKE_UPPER_CASE (A_IN : String) return String is
      MAGIC : constant	    := Character'POS ('a') - Character'POS ('A');		-- LOT 93 : 'a' (C67002B)
      A	  : String (A_IN'RANGE) := A_IN;
    begin
      for II in A'RANGE loop
        if A (II) in 'a' .. 'z' then
	A (II) := Character'VAL (Character'POS (A (II)) - MAGIC);
        end if;
      end loop;
      return A;
    end MAKE_UPPER_CASE;

  begin
    D (LX_SYMREP, OPERATOR_ID, STORE_SYM (MAKE_UPPER_CASE (PRINT_NAME (D (LX_SYMREP, OPERATOR_ID)))));
  end FORCE_UPPER_CASE;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S
  procedure INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S : TREE; OBJ_TYPE : TREE; INIT_EXP : TREE := TREE_VOID) is
    SOURCE_NAME_LIST : SEQ_TYPE := LIST (SOURCE_NAME_S);
    SOURCE_NAME	 : TREE;
    SOURCE_DEF	 : TREE;
    PRIOR_NAME	 : TREE;
    PRIOR_DEF	 : TREE;

    TEMP_OBJ_TYPE : TREE := OBJ_TYPE;
    TEMP_INIT_EXP : TREE := INIT_EXP;
  begin
    while not IS_EMPTY (SOURCE_NAME_LIST) loop

      POP (SOURCE_NAME_LIST, SOURCE_NAME);
      SOURCE_DEF := GET_DEF_FOR_ID (SOURCE_NAME);
      MAKE_DEF_VISIBLE (SOURCE_DEF);
      PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
      D (SM_OBJ_TYPE, SOURCE_NAME, TEMP_OBJ_TYPE);
      if TEMP_INIT_EXP /= TREE_VOID then
        D (SM_INIT_EXP, SOURCE_NAME, TEMP_INIT_EXP);
      end if;

      if OBJ_TYPE = TREE_VOID then
        MAKE_DEF_IN_ERROR (SOURCE_DEF);
      elsif PRIOR_DEF /= TREE_VOID then
        if SOURCE_NAME.TY = DN_CONSTANT_ID then
	PRIOR_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
	if PRIOR_NAME.TY = DN_CONSTANT_ID and then D (SM_INIT_EXP, PRIOR_NAME) = TREE_VOID and then GET_BASE_TYPE (D (SM_OBJ_TYPE, PRIOR_NAME)) = GET_BASE_TYPE (TEMP_OBJ_TYPE) then
	  REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	  D (SM_FIRST, SOURCE_NAME, PRIOR_NAME);
	  D (SM_INIT_EXP, PRIOR_NAME, TEMP_INIT_EXP);
	else
	  ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DECLARATION OF CONSTANT - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	end if;
        else
	ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DECLARATION - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	MAKE_DEF_IN_ERROR (SOURCE_DEF);
        end if;
      else
        MAKE_DEF_VISIBLE (SOURCE_DEF);
      end if;

    end loop;
  end INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FIXUP_CONSTRAINED_ARRAY_OBJECTS
  procedure FIXUP_CONSTRAINED_ARRAY_OBJECTS (SOURCE_NAME_S : TREE; H : H_TYPE) is
    SOURCE_NAME_LIST   : SEQ_TYPE := LIST (SOURCE_NAME_S);
    SOURCE_NAME	   : TREE;
    OBJ_TYPE	   : TREE;
    EXP		   : TREE;
    CONSTRAINED_SPEC   : TREE;
    UNCONSTRAINED_SPEC : TREE;
  begin
    POP (SOURCE_NAME_LIST, SOURCE_NAME);
    OBJ_TYPE := D (SM_OBJ_TYPE, SOURCE_NAME);
    EXP	   := D (SM_INIT_EXP, SOURCE_NAME);
	      -- MAKE PREDEFINED OPERATORS FOR FIRST OBJECT TYPE
    PRE_FCNS.GEN_PREDEFINED_OPERATORS (GET_BASE_TYPE (OBJ_TYPE), H);
	      -- FOR EACH SOURCE NAME EXCEPT THE FIRST
    while not IS_EMPTY (SOURCE_NAME_LIST) loop
      POP (SOURCE_NAME_LIST, SOURCE_NAME);
		    -- MAKE COPIES OF TYPE AND SUBTYPE SPEC
      CONSTRAINED_SPEC   := COPY_NODE (OBJ_TYPE);
      UNCONSTRAINED_SPEC := COPY_NODE (D (SM_BASE_TYPE, CONSTRAINED_SPEC));
      D (XD_SOURCE_NAME, CONSTRAINED_SPEC, SOURCE_NAME);
      D (XD_SOURCE_NAME, UNCONSTRAINED_SPEC, SOURCE_NAME);
      D (SM_BASE_TYPE, UNCONSTRAINED_SPEC, UNCONSTRAINED_SPEC);
      D (SM_BASE_TYPE, CONSTRAINED_SPEC, UNCONSTRAINED_SPEC);
		    -- GENERATE PREDEFINED OPERATORS FOR CREATED TYPE
      PRE_FCNS.GEN_PREDEFINED_OPERATORS (GET_BASE_TYPE (UNCONSTRAINED_SPEC), H);
		    -- IF AN INITIALIZATION EXPRESSION WAS GIVEN
      if EXP /= TREE_VOID then
			  -- MAKE A COPY OF IT WITH THE NEW TYPE
        EXP := COPY_NODE (EXP);
        D (SM_EXP_TYPE, EXP, CONSTRAINED_SPEC);
        D (SM_INIT_EXP, SOURCE_NAME, EXP);
      end if;
    end loop;
  end FIXUP_CONSTRAINED_ARRAY_OBJECTS;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FINISH_PARAM_DECL
  procedure FINISH_PARAM_DECL (NODE : TREE; H : H_TYPE) is
    SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
    EXP	        : TREE := D (AS_EXP, NODE);
    NAME	        : TREE := D (AS_NAME, NODE);

    TYPE_SPEC : TREE;
    TYPESET   : TYPESET_TYPE;
  begin
    TYPE_SPEC := EVAL_TYPE_MARK (NAME);
    NAME	    := RESOLVE_TYPE_MARK (NAME);
    D (AS_NAME, NODE, NAME);

    if EXP /= TREE_VOID then
      EVAL_EXP_TYPES (EXP, TYPESET);
      REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
      EXP := RESOLVE_EXP (EXP, TYPESET);
    end if;
	      -- GET SUBTYPE FOR OBJECT
    if TYPE_SPEC /= TREE_VOID then
      TYPE_SPEC := D (SM_TYPE_SPEC, GET_NAME_DEFN (NAME));
      REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
    end if;
    if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
      ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
    end if;

    INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);
  end FINISH_PARAM_DECL;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FINISH_PARAM_S
  procedure FINISH_PARAM_S (DECL_S : TREE; H : H_TYPE) is
    DECL_LIST : SEQ_TYPE := LIST (DECL_S);
    DECL	    : TREE;
    SAUVE	    : constant TREE := VIS_UTIL.PARTIE_FORMELLE;					--| LOT 101
    SAUVE_DEFAUT  : constant BOOLEAN := VIS_UTIL.DEFAUT_PERMIS;					--| LOT 102 (LRM 7.4.3)
  begin
    VIS_UTIL.PARTIE_FORMELLE := DECL_S;
    VIS_UTIL.DEFAUT_PERMIS := TRUE;
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      WALK (DECL, H);
      FINISH_PARAM_DECL (DECL, H);
    end loop;
    VIS_UTIL.PARTIE_FORMELLE := SAUVE;
    VIS_UTIL.DEFAUT_PERMIS := SAUVE_DEFAUT;
  end FINISH_PARAM_S;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE WALK_HEADER
  procedure WALK_HEADER (NODE : TREE; H : H_TYPE);

      --|	LOT 101 : TOUT TYPE PRIVE DE LA PARTIE VISIBLE D'UN PAQUETAGE DOIT ETRE COMPLETE DANS SA PARTIE
      --|	PRIVEE (LRM 7.4.1 ; b74001a/b).  FAUTE DE POSITION POUR LE "END" DU PAQUETAGE, L'ERREUR EST
      --|	PLACEE SUR LA DERNIERE DECLARATION DE LA SPECIFICATION
  function HOMONYME_EN_ERREUR (ID : TREE) return BOOLEAN is				--| UNE DECLARATION HOMONYME DE LA
    DEF	: constant TREE	:= GET_DEF_FOR_ID (ID);						--| MEME REGION EST DEJA EN ERREUR
    DEFS	: SEQ_TYPE	:= LIST (D (LX_SYMREP, ID));					--| (b38101d) : PAS D'ERREUR EN CASCADE
    AUTRE	: TREE;
  begin
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, AUTRE);
      if AUTRE /= DEF and then AUTRE.PT = P and then D (XD_REGION_DEF, AUTRE) = D (XD_REGION_DEF, DEF)
        and then D (XD_HEADER, AUTRE) = TREE_FALSE
      then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end HOMONYME_EN_ERREUR;

  procedure VERIFIER_PRIVES (SPEC : TREE) is
    DECL_S1	: constant TREE	:= D (AS_DECL_S1, SPEC);
    DECL_S2	: constant TREE	:= D (AS_DECL_S2, SPEC);
    SITE	: TREE	:= D (LX_SRCPOS, SPEC);
    SEQ	: SEQ_TYPE;
    DECL, ID, PRIV	: TREE;
  begin
    for K in 1 .. 2 loop
      if K = 1 then DECL := DECL_S1; else DECL := DECL_S2; end if;
      if DECL.PT = P and then DECL.TY in CLASS_SEQUENCES then
        SEQ := LIST (DECL);
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.PT = P and then A_ATTRIBUT (LX_SRCPOS, DECL) and then D (LX_SRCPOS, DECL) /= TREE_VOID then
	  SITE := D (LX_SRCPOS, DECL);
	end if;
        end loop;
      end if;
    end loop;
    if DECL_S1.PT /= P or else DECL_S1.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S1);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL.PT = P and then DECL.TY = DN_DEFERRED_CONSTANT_DECL then				--| LOT 102 : CONSTANTE DIFFEREE
        declare										--| SANS DECLARATION COMPLETE
	NOMS	: SEQ_TYPE	:= LIST (D (AS_SOURCE_NAME_S, DECL));				--| (LRM 7.4.3 ; b74301a)
	NOM	: TREE;
        begin
	while not IS_EMPTY (NOMS) loop
	  POP (NOMS, NOM);
	  if NOM.PT = P and then NOM.TY = DN_CONSTANT_ID and then D (SM_INIT_EXP, NOM) = TREE_VOID
	    and then REQ_UTIL.MARQUE_DIFFEREE (NOM) /= TREE_VOID and then not HOMONYME_EN_ERREUR (NOM)
	  then
	    ERROR (SITE, "DEFERRED CONSTANT " & PRINT_NAME (D (LX_SYMREP, NOM)) & " NOT COMPLETED IN THE PRIVATE PART");
	  end if;
	end loop;
        end;
      end if;
      if DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL).PT = P
        and then ( D (AS_TYPE_DEF, DECL).TY = DN_PRIVATE_DEF or else D (AS_TYPE_DEF, DECL).TY = DN_L_PRIVATE_DEF )
      then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, ID) then
	PRIV := D (SM_TYPE_SPEC, ID);
	if PRIV.PT = P and then PRIV.TY in CLASS_PRIVATE_SPEC and then D (SM_TYPE_SPEC, PRIV) = TREE_VOID
	  and then not HOMONYME_EN_ERREUR (ID)
	then
	  ERROR (SITE, "PRIVATE TYPE " & PRINT_NAME (D (LX_SYMREP, ID)) & " NOT COMPLETED IN THE PRIVATE PART");
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_PRIVES;

      --|	LOT 102 : POSITIONS SOURCE POUR LES CORPS MANQUANTS.  FIN_DES_DECLARATIONS : PREMIERE INSTRUCTION
      --|	(LIGNE QUI SUIT LE BEGIN), A DEFAUT LA FIN DU CORPS ; FIN_DU_CORPS : LE "END" (AS_ALTERNATIVE_S, QUI
      --|	PORTE LA POSITION DE LA FIN QUAND IL N'Y A PAS DE TRAITE-EXCEPTION)
  function FIN_DU_CORPS (BLOCK_BODY : TREE) return TREE is
    ALT	: constant TREE	:= D (AS_ALTERNATIVE_S, BLOCK_BODY);
  begin
    if ALT.PT = P and then A_ATTRIBUT (LX_SRCPOS, ALT) and then D (LX_SRCPOS, ALT) /= TREE_VOID then
      return D (LX_SRCPOS, ALT);
    end if;
    return D (LX_SRCPOS, BLOCK_BODY);
  end FIN_DU_CORPS;

      --|	FIN D'UN CORPS DE PAQUETAGE : SANS INSTRUCTIONS, AS_ALTERNATIVE_S PORTE LE LEXEME QUI SUIT LE CORPS ;
      --|	ON PREND LA FIN DU DERNIER ELEMENT DECLARE (CORPS : SON "END"), A DEFAUT LA LIGNE "PACKAGE BODY"
  function FIN_DU_PAQUETAGE (NODE, BLOCK_BODY : TREE) return TREE is
    STM_S	: constant TREE	:= D (AS_STM_S, BLOCK_BODY);
    ITEM_S	: constant TREE	:= D (AS_ITEM_S, BLOCK_BODY);
    SEQ	: SEQ_TYPE;
    ITEM	: TREE	:= TREE_VOID;
  begin
    if STM_S.PT = P and then STM_S.TY in CLASS_SEQUENCES and then not IS_EMPTY (LIST (STM_S)) then
      return FIN_DU_CORPS (BLOCK_BODY);
    end if;
    if ITEM_S.PT = P and then ITEM_S.TY in CLASS_SEQUENCES then
      SEQ := LIST (ITEM_S);
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, ITEM);
      end loop;
    end if;
    if ITEM.PT = P and then ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY )
      and then D (AS_BODY, ITEM).PT = P and then D (AS_BODY, ITEM).TY = DN_BLOCK_BODY
    then
      return FIN_DU_CORPS (D (AS_BODY, ITEM));
    elsif ITEM.PT = P and then A_ATTRIBUT (LX_SRCPOS, ITEM) then
      return D (LX_SRCPOS, ITEM);
    end if;
    return D (LX_SRCPOS, NODE);
  end FIN_DU_PAQUETAGE;

  function FIN_DES_DECLARATIONS (BLOCK_BODY : TREE) return TREE is
    STM_S	: constant TREE	:= D (AS_STM_S, BLOCK_BODY);
  begin
    if STM_S.PT = P and then STM_S.TY in CLASS_SEQUENCES and then not IS_EMPTY (LIST (STM_S))
      and then A_ATTRIBUT (LX_SRCPOS, STM_S) and then D (LX_SRCPOS, STM_S) /= TREE_VOID
    then
      return D (LX_SRCPOS, STM_S);
    end if;
    return FIN_DU_CORPS (BLOCK_BODY);
  end FIN_DES_DECLARATIONS;

      --|	LOT 101 : SOUS-TYPE INDEFINI : TABLEAU NON CONTRAINT, OU TYPE A DISCRIMINANTS NON CONTRAINT
      --|	(AVEC OU SANS VALEURS PAR DEFAUT) (LRM 7.4.1)
  function SOUS_TYPE_INDEFINI (T : TREE) return BOOLEAN is
  begin
    if T.PT /= P then
      return FALSE;
    elsif T.TY = DN_ARRAY then
      return TRUE;
    end if;
    return ( T.TY = DN_RECORD or else T.TY in CLASS_PRIVATE_SPEC )
      and then A_ATTRIBUT (SM_DISCRIMINANT_S, T) and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID
      and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, T)));
  end SOUS_TYPE_INDEFINI;

      --|	LOT 101 : UNE FAMILLE D'ENTREES NE PEUT PARTAGER SON NOM AVEC AUCUNE AUTRE ENTREE DE LA MEME
      --|	TACHE (LRM 9.5 ; b95094a).  VRAI SI ENTREE (FAMILLE OU NON) ET UNE AUTRE ENTREE HOMONYME DE LA
      --|	MEME REGION, L'UNE DES DEUX AU MOINS ETANT UNE FAMILLE
  function HOMONYME_FAMILLE (SOURCE_NAME, SOURCE_DEF : TREE) return BOOLEAN is
    DEFS	: SEQ_TYPE	:= LIST (D (LX_SYMREP, SOURCE_NAME));
    DEF	: TREE;
    AUTRE	: TREE;
    FAMILLE	: BOOLEAN;

    function EST_FAMILLE (ID : TREE) return BOOLEAN is
      SPEC	: TREE;
    begin
      if ID.PT /= P or else ID.TY /= DN_ENTRY_ID then return FALSE; end if;
      SPEC := D (SM_SPEC, ID);
      return SPEC.PT = P and then SPEC.TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, SPEC) /= TREE_VOID;
    end EST_FAMILLE;
  begin
    FAMILLE := EST_FAMILLE (SOURCE_NAME);
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF /= SOURCE_DEF and then DEF.PT = P and then D (XD_REGION_DEF, DEF) = D (XD_REGION_DEF, SOURCE_DEF) then
        AUTRE := D (XD_SOURCE_NAME, DEF);
        if AUTRE.PT = P and then AUTRE.TY = DN_ENTRY_ID and then AUTRE /= SOURCE_NAME and then ( FAMILLE or else EST_FAMILLE (AUTRE) ) then
	return TRUE;
        end if;
      end if;
    end loop;
    return FALSE;
  end HOMONYME_FAMILLE;

  procedure WALK_HEADER_MASQUE (NODE : TREE; H : H_TYPE; SOURCE_NAME : TREE) is		--| LOT 101 : SPECIFICATION D'UN SOUS-
    SAUVE	: constant TREE	:= VIS_UTIL.DESIGNATEUR_MASQUE;				--| PROGRAMME OU D'UNE ENTREE : LES
  begin										--| HOMONYMES SONT CACHES (LRM 8.3(16))
    if NODE.PT = P and then ( NODE.TY = DN_PROCEDURE_SPEC or else NODE.TY = DN_FUNCTION_SPEC or else NODE.TY = DN_ENTRY )
      and then SOURCE_NAME.PT = P and then A_ATTRIBUT (LX_SYMREP, SOURCE_NAME)
    then
      VIS_UTIL.DESIGNATEUR_MASQUE := D (LX_SYMREP, SOURCE_NAME);
    end if;
    WALK_HEADER (NODE, H);
    VIS_UTIL.DESIGNATEUR_MASQUE := SAUVE;
  end WALK_HEADER_MASQUE;

  procedure WALK_HEADER (NODE : TREE; H : H_TYPE) is
  begin

    case CLASS_HEADER'(NODE.TY) is

      when DN_PROCEDURE_SPEC =>
        declare
	PARAM_S : TREE := D (AS_PARAM_S, NODE);
        begin
	FINISH_PARAM_S (PARAM_S, H);
        end;

      when DN_FUNCTION_SPEC =>
        declare
	PARAM_S : TREE := D (AS_PARAM_S, NODE);
	NAME    : TREE := D (AS_NAME, NODE);
	DUMMY   : TREE;
        begin
	if NAME /= TREE_VOID then
	  DUMMY := EVAL_TYPE_MARK (NAME);
	  NAME  := RESOLVE_TYPE_MARK (NAME);
	  D (AS_NAME, NODE, NAME);
	end if;
	FINISH_PARAM_S (PARAM_S, H);
        end;

      when DN_ENTRY =>
        declare
	PARAM_S	     : TREE := D (AS_PARAM_S, NODE);
	DISCRETE_RANGE : TREE := D (AS_DISCRETE_RANGE, NODE);
	TYPESET	     : TYPESET_TYPE;
	TYPE_SPEC	     : TREE;
        begin
	if DISCRETE_RANGE /= TREE_VOID then
	  EVAL_NON_UNIVERSAL_DISCRETE_RANGE (DISCRETE_RANGE, TYPESET);
	  REQUIRE_UNIQUE_TYPE (DISCRETE_RANGE, TYPESET);
	  TYPE_SPEC := GET_THE_TYPE (TYPESET);
	  if TYPE_SPEC.TY = DN_UNIVERSAL_INTEGER then
					      --$$$$ CHECK FOR VALID BOUND EXPRESSIONS
					      --$$$$ ARE WE CHECKING THAT IT IS DISCRETE ?
	    TYPE_SPEC := PREDEFINED_INTEGER;
	  end if;
	  DISCRETE_RANGE := RESOLVE_DISCRETE_RANGE (DISCRETE_RANGE, TYPE_SPEC);
	  D (AS_DISCRETE_RANGE, NODE, DISCRETE_RANGE);
	else
	  TYPE_SPEC := TREE_VOID;
	end if;
	FINISH_PARAM_S (PARAM_S, H);
        end;

      when DN_PACKAGE_SPEC =>
        declare
	DECL_S1 : constant TREE := D (AS_DECL_S1, NODE);
	DECL_S2 : constant TREE := D (AS_DECL_S2, NODE);
	H       : H_TYPE	    := WALK_HEADER.H;
        begin
	DB (XD_BODY_IS_REQUIRED, NODE, False);
	if NB_PARTIES_VISIBLES < PARTIES_VISIBLES'LAST and then H.REGION_DEF /= TREE_VOID and then H.REGION_DEF.PT = P then
	  NB_PARTIES_VISIBLES := NB_PARTIES_VISIBLES + 1;							--| LOT 100 (LRM 3.4)
	  PARTIES_VISIBLES (NB_PARTIES_VISIBLES) := D (XD_SOURCE_NAME, H.REGION_DEF);
	  WALK_ITEM_S (DECL_S1, H);
	  NB_PARTIES_VISIBLES := NB_PARTIES_VISIBLES - 1;
	else
	  WALK_ITEM_S (DECL_S1, H);
	end if;
	REQ_UTIL.VERIFIER_INCOMPLETS (DECL_S1);							--| LOT 100 (LRM 3.8.1)
	H.IS_IN_SPEC := False;
	WALK_ITEM_S (DECL_S2, H);
	VERIFIER_PRIVES (NODE);									--| LOT 101 (LRM 7.4.1)
	DB (XD_BODY_IS_REQUIRED, NODE, True);
        end;
    end case;
  end WALK_HEADER;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE CONTROLER_GOTO
      --|	LOT 98 : CIBLE D'UN GOTO (LRM 5.9).  LA SUITE D'INSTRUCTIONS QUI CONTIENT L'INSTRUCTION
      --|	ETIQUETEE DOIT ENGLOBER LE GOTO, DANS LE MEME CORPS : PAS DE SAUT DANS UNE INSTRUCTION
      --|	COMPOSEE, D'UNE ALTERNATIVE A UNE AUTRE, D'UN TRAITEMENT D'EXCEPTION VERS SA SUITE, NI HORS
      --|	D'UN CORPS OU D'UN ACCEPT.  APPELE POUR LE CORPS (DN_BLOCK_BODY) D'UN SOUS-PROGRAMME, D'UN
      --|	PAQUETAGE OU D'UNE TACHE, APRES SON PARCOURS ; LES CORPS INTERNES ONT LEUR PROPRE APPEL.
      --|	AUSSI : EXIT DANS UNE BOUCLE DU MEME CORPS, HORS D'UN ACCEPT (LRM 5.7 ; b57001a/b/d) ; RETURN
      --|	DANS UN SOUS-PROGRAMME OU UN ACCEPT, AVEC EXPRESSION DANS UNE FONCTION SEULEMENT (5.8 ; b58*).
      --|	LOT 100 : UN TYPE DERIVE (OU NUMERIQUE, DERIVE D'UN TYPE PREDEFINI) DECLARE DANS LA PARTIE
      --|	VISIBLE D'UN PAQUETAGE NE PEUT ETRE LE PARENT D'UN AUTRE TYPE DERIVE DANS CETTE PARTIE VISIBLE,
      --|	PAQUETAGES INTERNES COMPRIS (LRM 3.4(15) ; b34017a/b).
  procedure VERIFIER_PARENT_DERIVE (DECL : TREE; TYPE_SPEC : TREE) is
    BASE, PARENT, ID, REGION	: TREE;
  begin
    if NB_PARTIES_VISIBLES = 0 or else TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then
      return;
    end if;
    BASE := GET_BASE_TYPE (TYPE_SPEC);
    if BASE = TREE_VOID or else BASE.PT /= P or else not A_ATTRIBUT (SM_DERIVED, BASE) or else D (SM_DERIVED, BASE) = TREE_VOID then
      return;
    end if;
    PARENT := GET_BASE_TYPE (D (SM_DERIVED, BASE));
    if PARENT = TREE_VOID or else PARENT.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, PARENT) then
      return;
    end if;
    if not ( ( A_ATTRIBUT (SM_DERIVED, PARENT) and then D (SM_DERIVED, PARENT) /= TREE_VOID )
	   or else PARENT.TY = DN_INTEGER or else PARENT.TY = DN_FLOAT or else PARENT.TY = DN_FIXED )
    then
      return;
    end if;
    ID := D (XD_SOURCE_NAME, PARENT);
    if ID.PT /= P or else ID.TY not in CLASS_TYPE_NAME or else not A_ATTRIBUT (XD_REGION, ID) then
      return;
    end if;
    REGION := D (XD_REGION, ID);
    if REGION.PT = P and then REGION.TY = DN_GENERIC_ID and then D (SM_GENERIC_PARAM_S, REGION).PT = P then	--| UN TYPE FORMEL N'EST PAS
      declare											--| DE LA PARTIE VISIBLE
	SEQ	: SEQ_TYPE	:= LIST (D (SM_GENERIC_PARAM_S, REGION));			--| (bc3302b)
	ITEM	: TREE;
      begin
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, ITEM);
	  if ITEM.PT = P and then ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM) = ID then
	    return;
	  end if;
	end loop;
      end;
    end if;
    for I in 1 .. NB_PARTIES_VISIBLES loop
      if PARTIES_VISIBLES (I) = REGION then
        ERROR (D (LX_SRCPOS, DECL), "DERIVED TYPE DECLARED IN THIS VISIBLE PART CANNOT BE A PARENT TYPE HERE");
        return;
      end if;
    end loop;
  end VERIFIER_PARENT_DERIVE;

      --|	LOT 101 : DECLARATIONS FORMELLES GENERIQUES (LRM 12.1, 12.1.1, 12.1.2).  PARTIE DISCRIMINANTE
      --|	SEULEMENT POUR UN TYPE PRIVE, SANS VALEUR PAR DEFAUT ; DANS UN TYPE TABLEAU FORMEL, INDICES ET
      --|	COMPOSANT DONNES PAR DES MARQUES SANS CONTRAINTE ; OBJET FORMEL IN D'UN TYPE NON LIMITE.
  procedure VERIFIER_FORMEL (ITEM : TREE) is
    TYPE_DEF	: TREE;
    SEQ	: SEQ_TYPE;
    X, Y	: TREE;
  begin
    if ITEM.PT /= P then
      return;
    end if;
    if ITEM.TY = DN_TYPE_DECL then
      TYPE_DEF := D (AS_TYPE_DEF, ITEM);
      if D (AS_DSCRMT_DECL_S, ITEM).PT = P and then not IS_EMPTY (LIST (D (AS_DSCRMT_DECL_S, ITEM))) then
        if TYPE_DEF.PT = P and then TYPE_DEF.TY /= DN_PRIVATE_DEF and then TYPE_DEF.TY /= DN_L_PRIVATE_DEF then
	ERROR (D (LX_SRCPOS, ITEM), "DISCRIMINANT PART ONLY ALLOWED FOR A FORMAL PRIVATE TYPE");
        end if;
        SEQ := LIST (D (AS_DSCRMT_DECL_S, ITEM));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, X);
	if X.PT = P and then X.TY = DN_DSCRMT_DECL and then D (AS_EXP, X) /= TREE_VOID then
	  ERROR (D (LX_SRCPOS, X), "DEFAULT EXPRESSION NOT ALLOWED FOR A FORMAL DISCRIMINANT");
	  exit;
	end if;
        end loop;
      end if;
      if TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF or else TYPE_DEF.TY = DN_UNCONSTRAINED_ARRAY_DEF ) then
        X := D (AS_SUBTYPE_INDICATION, TYPE_DEF);
        if X.PT = P and then X.TY = DN_SUBTYPE_INDICATION and then D (AS_CONSTRAINT, X) /= TREE_VOID then
	ERROR (D (LX_SRCPOS, X), "CONSTRAINT NOT ALLOWED ON THE COMPONENT OF A FORMAL ARRAY TYPE");
        end if;
        if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF and then D (AS_CONSTRAINT, TYPE_DEF).PT = P
	and then D (AS_CONSTRAINT, TYPE_DEF).TY = DN_INDEX_CONSTRAINT
        then
	SEQ := LIST (D (AS_DISCRETE_RANGE_S, D (AS_CONSTRAINT, TYPE_DEF)));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  Y := TREE_VOID;
	  if X.PT = P and then X.TY = DN_DISCRETE_SUBTYPE then
	    Y := D (AS_SUBTYPE_INDICATION, X);
	  end if;
	  if X.PT = P and then ( X.TY = DN_RANGE or else X.TY = DN_RANGE_ATTRIBUTE
			      or else ( Y.PT = P and then Y.TY = DN_SUBTYPE_INDICATION and then D (AS_CONSTRAINT, Y) /= TREE_VOID ) )
	  then
	    ERROR (D (LX_SRCPOS, X), "INDEX OF A FORMAL ARRAY TYPE MUST BE A TYPE MARK");
	    exit;
	  end if;
	end loop;
        end if;
      end if;
    elsif ITEM.TY = DN_IN and then D (AS_SOURCE_NAME_S, ITEM).PT = P then
      SEQ := LIST (D (AS_SOURCE_NAME_S, ITEM));
      if not IS_EMPTY (SEQ) then
        X := HEAD (SEQ);
        if X.PT = P and then A_ATTRIBUT (SM_OBJ_TYPE, X) and then D (SM_OBJ_TYPE, X).PT = P
	and then D (SM_OBJ_TYPE, X).TY in CLASS_TYPE_SPEC and then not IS_NONLIMITED_TYPE (D (SM_OBJ_TYPE, X))
        then
	ERROR (D (LX_SRCPOS, ITEM), "FORMAL OBJECT OF MODE IN CANNOT BE OF A LIMITED TYPE");
        end if;
      end if;
    end if;
  end VERIFIER_FORMEL;

  function SOUS_TYPE_DE_MARQUE (NAME : TREE) return TREE is				--| LOT 99 : SOUS-TYPE DESIGNE PAR UNE
    DEFN	: TREE;									--| MARQUE RESOLUE, OU VIDE
  begin
    if NAME = TREE_VOID or else NAME.PT /= P then
      return TREE_VOID;
    end if;
    DEFN := GET_NAME_DEFN (NAME);
    if DEFN /= TREE_VOID and then DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
      return D (SM_TYPE_SPEC, DEFN);
    end if;
    return TREE_VOID;
  end SOUS_TYPE_DE_MARQUE;

      --|	LOT 107 (LRM 8.3) : UNE FONCTION SANS PARAMETRE EST HOMOGRAPHE D'UN LITTERAL D'ENUMERATION DE
      --|	MEME NOM ET DE MEME TYPE, DECLARE DANS LA MEME REGION (PAS UN LITTERAL DERIVE, IMPLICITE).
  function LITTERAL_HOMOGRAPHE (SOURCE_NAME, SOURCE_DEF, HEADER : TREE) return BOOLEAN is
    DEFS	: SEQ_TYPE;
    DEF	: TREE;
    LIT	: TREE;
    RESULTAT	: TREE;
  begin
    if SOURCE_NAME.TY /= DN_FUNCTION_ID or else HEADER.PT /= P or else HEADER.TY /= DN_FUNCTION_SPEC
      or else ( D (AS_PARAM_S, HEADER) /= TREE_VOID and then not IS_EMPTY (LIST (D (AS_PARAM_S, HEADER))) )
      or else D (AS_NAME, HEADER).PT /= P
    then
      return False;
    end if;
    RESULTAT := GET_BASE_TYPE (D (AS_NAME, HEADER));
    if RESULTAT = TREE_VOID or else RESULTAT.PT /= P or else RESULTAT.TY /= DN_ENUMERATION
      or else ( A_ATTRIBUT (SM_DERIVED, RESULTAT) and then D (SM_DERIVED, RESULTAT) /= TREE_VOID )
    then
      return False;
    end if;
    DEFS := LIST (D (LX_SYMREP, SOURCE_NAME));
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF /= SOURCE_DEF and then DEF.PT = P and then DEF.TY = DN_DEF
        and then D (XD_REGION_DEF, DEF) = D (XD_REGION_DEF, SOURCE_DEF)
      then
        LIT := D (XD_SOURCE_NAME, DEF);
        if LIT.PT = P and then LIT.TY in CLASS_ENUM_LITERAL
          and then GET_BASE_TYPE (D (SM_OBJ_TYPE, LIT)) = RESULTAT
        then
	return True;
        end if;
      end if;
    end loop;
    return False;
  end LITTERAL_HOMOGRAPHE;

  procedure CONTROLER_GOTO (BLOCK_BODY : TREE; SOURCE_NAME : TREE) is
    MAX		: constant := 400;
    type TABLE_TREE is array (1 .. MAX) of TREE;
    type GENRE_CORPS is (AUTRE, PROCEDURE_CORPS, FONCTION, INCONNU);
    GENRE		: GENRE_CORPS	:= INCONNU;
    DANS_ACCEPT	: BOOLEAN	:= False;
    BOUCLES		: TABLE_TREE;							--| BOUCLES ENGLOBANTES DU POINT COURANT
    NB_BOUCLES	: NATURAL	:= 0;
    PORTEES		: TABLE_TREE;							--| BLOC OU CORPS OU L'ETIQUETTE EST DECLAREE
    PORTEE		: TREE	:= BLOCK_BODY;
    ETIQUETTES	: TABLE_TREE;							--| ETIQUETTE -> SUITE QUI LA CONTIENT
    SUITES		: TABLE_TREE;
    NB_ETIQUETTES	: NATURAL	:= 0;
    CHAINE		: TABLE_TREE;							--| SUITES ENGLOBANTES DU POINT COURANT
    PROFONDEUR	: NATURAL	:= 0;
    BASE		: NATURAL	:= 0;						--| TASKING E5 : SUITES HORS DE L'ACCEPT COURANT
    COLLECTE	: BOOLEAN	:= True;
    NOMS		: TABLE_TREE;							--| LOT 107 : ETIQUETTES, NOMS DE BOUCLE
    NB_NOMS		: NATURAL	:= 0;						--| ET DE BLOC DU CORPS ENTIER

    procedure NOTER_NOM (ID : TREE) is							--| LOT 107 (LRM 5.1) : DISTINCTS DANS
    begin											--| TOUT LE CORPS, BLOCS ET ACCEPT
      if not COLLECTE or else ID = TREE_VOID or else ID.PT /= P or else D (LX_SYMREP, ID).PT /= P then	--| COMPRIS (b83a01a/b/c)
        return;
      end if;
      for I in 1 .. NB_NOMS loop
        if PRINT_NAME (D (LX_SYMREP, NOMS (I))) = PRINT_NAME (D (LX_SYMREP, ID)) then
	ERROR (D (LX_SRCPOS, ID), "LABEL, LOOP OR BLOCK NAME NOT DISTINCT IN THE BODY (LRM 5.1)");
	return;
        end if;
      end loop;
      if NB_NOMS < MAX then
        NB_NOMS := NB_NOMS + 1;
        NOMS (NB_NOMS) := ID;
      end if;
    end NOTER_NOM;

    procedure VISITER_SUITE (STM_S : TREE);

    procedure VISITER_ALTERNATIVES (ALTERNATIVE_S : TREE) is
      ALTS	: SEQ_TYPE;
      ALT	: TREE;
    begin
      if ALTERNATIVE_S = TREE_VOID or else ALTERNATIVE_S.PT /= P then
        return;
      end if;
      ALTS := LIST (ALTERNATIVE_S);
      while not IS_EMPTY (ALTS) loop
        POP (ALTS, ALT);
        if ALT.TY = DN_ALTERNATIVE then
	VISITER_SUITE (D (AS_STM_S, ALT));
        end if;
      end loop;
    end VISITER_ALTERNATIVES;

    procedure VISITER_INSTRUCTION (STM : TREE; SUITE : TREE) is
      ELEMS	: SEQ_TYPE;
      ELEM	: TREE;
      CIBLE	: TREE;
      TROUVE	: BOOLEAN;
      SAUVE	: NATURAL;
    begin
      if STM = TREE_VOID or else STM.PT /= P then
        return;
      end if;
      case STM.TY is
        when DN_LABELED =>
	if COLLECTE then
	  ELEMS := LIST (D (AS_SOURCE_NAME_S, STM));
	  while not IS_EMPTY (ELEMS) loop
	    POP (ELEMS, ELEM);
	    NOTER_NOM (ELEM);								--| LOT 98 (b53009b), 107
	    for J in 1 .. NB_BOUCLES loop							--| LOT 107 (LRM 8.3) : ETIQUETTE CACHEE
	      if ELEM.PT = P and then BOUCLES (J).PT = P					--| PAR LE PARAMETRE D'UNE BOUCLE
	        and then D (AS_ITERATION, BOUCLES (J)).PT = P					--| ENGLOBANTE (b83a05a)
	        and then ( D (AS_ITERATION, BOUCLES (J)).TY = DN_FOR or else D (AS_ITERATION, BOUCLES (J)).TY = DN_REVERSE )
	        and then D (AS_SOURCE_NAME, D (AS_ITERATION, BOUCLES (J))).PT = P
	        and then PRINT_NAME (D (LX_SYMREP, D (AS_SOURCE_NAME, D (AS_ITERATION, BOUCLES (J)))))
		     = PRINT_NAME (D (LX_SYMREP, ELEM))
	      then
	        ERROR (D (LX_SRCPOS, ELEM), "LABEL NOT VISIBLE : HIDDEN BY A LOOP PARAMETER (LRM 8.3)");
	      end if;
	    end loop;
	    if NB_ETIQUETTES < MAX then
	      NB_ETIQUETTES := NB_ETIQUETTES + 1;
	      ETIQUETTES (NB_ETIQUETTES) := ELEM;
	      SUITES (NB_ETIQUETTES) := SUITE;
	      PORTEES (NB_ETIQUETTES) := PORTEE;
	    end if;
	  end loop;
	end if;
	VISITER_INSTRUCTION (D (AS_STM, STM), SUITE);
        when DN_GOTO =>
	if not COLLECTE then
	  CIBLE := D (AS_NAME, STM);
	  if CIBLE.PT = P and then CIBLE.TY in CLASS_DESIGNATOR then
	    CIBLE := D (SM_DEFN, CIBLE);
	  else
	    CIBLE := TREE_VOID;
	  end if;
	  if CIBLE /= TREE_VOID and then CIBLE.PT = P and then CIBLE.TY = DN_LABEL_ID then
	    TROUVE := False;
	    for I in 1 .. NB_ETIQUETTES loop
	      if ETIQUETTES (I) = CIBLE then
	        for J in BASE + 1 .. PROFONDEUR loop
		if CHAINE (J) = SUITES (I) then
		  TROUVE := True;
		end if;
	        end loop;
	      end if;
	    end loop;
	    if not TROUVE then
	      ERROR (D (LX_SRCPOS, STM), "ILLEGAL TARGET FOR GOTO STATEMENT");
	    end if;
	  end if;
	end if;
        when DN_ASSIGN =>									--| LOT 98 : LECTURE D'UN PARAMETRE OUT
	if not COLLECTE then								--| (LRM 6.2)
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_NAME, STM), ECRITURE => True);
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
        when DN_EXIT =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
	if not COLLECTE and then D (SM_STM, STM) /= TREE_VOID and then D (SM_STM, STM).PT = P then
	  TROUVE := False;
	  for J in 1 .. NB_BOUCLES loop
	    if BOUCLES (J) = D (SM_STM, STM) then
	      TROUVE := True;
	    end if;
	  end loop;
	  if not TROUVE then
	    ERROR (D (LX_SRCPOS, STM), "EXIT STATEMENT NOT WITHIN THE LOOP IN THIS BODY");
	  end if;
	end if;
        when DN_RETURN =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	  if DANS_ACCEPT or else GENRE = PROCEDURE_CORPS then
	    if D (AS_EXP, STM) /= TREE_VOID then
	      ERROR (D (LX_SRCPOS, STM), "RETURN WITH AN EXPRESSION OUTSIDE A FUNCTION");
	    end if;
	  elsif GENRE = FONCTION then
	    if D (AS_EXP, STM) = TREE_VOID then
	      ERROR (D (LX_SRCPOS, STM), "RETURN WITHOUT AN EXPRESSION IN A FUNCTION");
	    end if;
	  elsif GENRE = AUTRE then
	    ERROR (D (LX_SRCPOS, STM), "RETURN STATEMENT OUTSIDE A SUBPROGRAM OR ACCEPT");
	  end if;
	end if;
        when DN_IF | DN_SELECTIVE_WAIT =>
	ELEMS := LIST (D (AS_TEST_CLAUSE_ELEM_S, STM));
	while not IS_EMPTY (ELEMS) loop
	  POP (ELEMS, ELEM);
	  if ELEM.TY = DN_COND_CLAUSE or else ELEM.TY = DN_SELECT_ALTERNATIVE then
	    if not COLLECTE then
	      REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, ELEM));
	    end if;
	    VISITER_SUITE (D (AS_STM_S, ELEM));
	  end if;
	end loop;
	VISITER_SUITE (D (AS_STM_S, STM));
        when DN_CASE =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
	VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, STM));
        when DN_LOOP =>
	if not COLLECTE and then D (AS_ITERATION, STM).PT = P then
	  ELEM := D (AS_ITERATION, STM);
	  if ELEM.TY = DN_WHILE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, ELEM));
	  elsif ELEM.TY = DN_FOR or else ELEM.TY = DN_REVERSE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_DISCRETE_RANGE, ELEM));
	  end if;
	end if;
	NOTER_NOM (D (AS_SOURCE_NAME, STM));							--| LOT 107 : NOM DE BOUCLE
	SAUVE := NB_BOUCLES;
	if NB_BOUCLES < MAX then
	  NB_BOUCLES := NB_BOUCLES + 1;
	  BOUCLES (NB_BOUCLES) := STM;
	end if;
	VISITER_SUITE (D (AS_STM_S, STM));
	NB_BOUCLES := SAUVE;
        when DN_BLOCK =>
	NOTER_NOM (D (AS_SOURCE_NAME, STM));							--| LOT 107 : NOM DE BLOC
	ELEM := D (AS_BLOCK_BODY, STM);
	if ELEM.PT = P and then ELEM.TY = DN_BLOCK_BODY then
	  declare
	    SAUVE_PORTEE	: constant TREE := PORTEE;
	  begin
	    PORTEE := ELEM;
	    VISITER_SUITE (D (AS_STM_S, ELEM));
	    VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, ELEM));
	    PORTEE := SAUVE_PORTEE;
	  end;
	end if;
        when DN_ACCEPT =>									--| PAS DE SORTIE D'UN ACCEPT
	declare
	  SAUVE_BOUCLES	: constant NATURAL := NB_BOUCLES;
	  SAUVE_ACCEPT	: constant BOOLEAN := DANS_ACCEPT;
	begin
	  SAUVE := BASE;								--| TASKING E5 : LES SUITES ENGLOBANTES RESTENT
	  BASE := PROFONDEUR;							--| DANS CHAINE (REMISE A ZERO, LA PROFONDEUR
	  NB_BOUCLES := 0;								--| LES FAISAIT ECRASER : GOTO REFUSE APRES
	  DANS_ACCEPT := True;							--| UN ACCEPT, c59002c)
	  VISITER_SUITE (D (AS_STM_S, STM));
	  BASE := SAUVE;
	  NB_BOUCLES := SAUVE_BOUCLES;
	  DANS_ACCEPT := SAUVE_ACCEPT;
	end;
        when DN_COND_ENTRY | DN_TIMED_ENTRY =>
	VISITER_SUITE (D (AS_STM_S1, STM));
	VISITER_SUITE (D (AS_STM_S2, STM));
        when others =>
	null;
      end case;
    end VISITER_INSTRUCTION;

    procedure VISITER_SUITE (STM_S : TREE) is
      STMS	: SEQ_TYPE;
      STM	: TREE;
      SAUVE	: constant NATURAL := PROFONDEUR;
    begin
      if STM_S = TREE_VOID or else STM_S.PT /= P or else STM_S.TY /= DN_STM_S then
        return;
      end if;
      if PROFONDEUR < MAX then
        PROFONDEUR := PROFONDEUR + 1;
        CHAINE (PROFONDEUR) := STM_S;
      end if;
      STMS := LIST (STM_S);
      while not IS_EMPTY (STMS) loop
        POP (STMS, STM);
        VISITER_INSTRUCTION (STM, STM_S);
      end loop;
      PROFONDEUR := SAUVE;
    end VISITER_SUITE;

  begin
    if BLOCK_BODY = TREE_VOID or else BLOCK_BODY.PT /= P or else BLOCK_BODY.TY /= DN_BLOCK_BODY then
      return;
    end if;
    if SOURCE_NAME.PT = P then
      case SOURCE_NAME.TY is
        when DN_PACKAGE_ID | DN_TASK_BODY_ID =>
	GENRE := AUTRE;
        when DN_FUNCTION_ID | DN_OPERATOR_ID =>
	GENRE := FONCTION;
        when DN_PROCEDURE_ID =>
	GENRE := PROCEDURE_CORPS;
        when DN_GENERIC_ID =>
	if D (SM_SPEC, SOURCE_NAME).PT = P then
	  case D (SM_SPEC, SOURCE_NAME).TY is
	    when DN_FUNCTION_SPEC  => GENRE := FONCTION;
	    when DN_PROCEDURE_SPEC => GENRE := PROCEDURE_CORPS;
	    when DN_PACKAGE_SPEC   => GENRE := AUTRE;
	    when others	       => null;
	  end case;
	end if;
        when others =>
	null;
      end case;
    end if;
    for PASSE in 1 .. 2 loop
      COLLECTE := PASSE = 1;
      PROFONDEUR := 0;
      VISITER_SUITE (D (AS_STM_S, BLOCK_BODY));
      PROFONDEUR := 0;
      VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, BLOCK_BODY));
    end loop;
  end CONTROLER_GOTO;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE WALK_UNIT_DESC
  procedure WALK_UNIT_DESC (SOURCE_NAME : TREE; NODE : TREE; H : H_TYPE; HEADER : TREE := TREE_VOID) is
  begin
    if NODE = TREE_VOID then
      return;
    end if;

    case CLASS_UNIT_DESC'(NODE.TY) is

      when DN_RENAMES_UNIT | DN_NAME_DEFAULT =>
        declare
	NAME : TREE := D (AS_NAME, NODE);
        begin
	if SOURCE_NAME.TY = DN_PACKAGE_ID then
	  NAME := WALK_NAME (DN_PACKAGE_ID, NAME);
	else
	  NAME := WALK_HOMOGRAPH_UNIT (NAME, HEADER);
	end if;
	D (AS_NAME, NODE, NAME);
        end;

      when DN_INSTANTIATION =>
        INSTANT.WALK_INSTANTIATION (SOURCE_NAME, NODE, H);

      when DN_BOX_DEFAULT | DN_NO_DEFAULT =>
        null;

      when DN_BLOCK_BODY =>
        declare
	ITEM_S	       : TREE := D (AS_ITEM_S, NODE);
	STM_S	       : TREE := D (AS_STM_S, NODE);
	ALTERNATIVE_S    : TREE := D (AS_ALTERNATIVE_S, NODE);
	ALTERNATIVE_LIST : SEQ_TYPE;
	ALTERNATIVE      : TREE;
        begin
	WALK_ITEM_S (ITEM_S, H);
	REQ_UTIL.VERIFIER_INCOMPLETS (ITEM_S);							--| LOT 100 (LRM 3.8.1)
	REQ_UTIL.VERIFIER_CORPS (ITEM_S, ITEM_S, FIN_DES_DECLARATIONS (NODE));				--| LOT 102 (LRM 3.9)
	if STM_S /= TREE_VOID then
	  DECLARE_LABEL_BLOCK_LOOP_IDS (STM_S, H);
	end if;
	if ALTERNATIVE_S /= TREE_VOID then
	  ALTERNATIVE_LIST := LIST (ALTERNATIVE_S);
	  while not IS_EMPTY (ALTERNATIVE_LIST) loop
	    POP (ALTERNATIVE_LIST, ALTERNATIVE);
	    if ALTERNATIVE.TY = DN_ALTERNATIVE then
	      DECLARE_LABEL_BLOCK_LOOP_IDS (D (AS_STM_S, ALTERNATIVE), H);
	    end if;
	  end loop;
	end if;
	if STM_S /= TREE_VOID then
	  WALK_STM_S (STM_S, H);
	end if;
	WALK_ALTERNATIVE_S (ALTERNATIVE_S, H);
	CONTROLER_GOTO (NODE, SOURCE_NAME);							--| LOT 98 (LRM 5.7, 5.8, 5.9)
        end;

      when DN_STUB =>
        declare
        begin
	null;
        end;

      when DN_IMPLICIT_NOT_EQ | DN_DERIVED_SUBPROG =>
        Put_Line ("!! WALK_UNIT_DESC: INVALID NODE");
        raise Program_Error;

    end case;
  end WALK_UNIT_DESC;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE CHECK_EQUALITY_OPERATOR
  procedure CHECK_EQUALITY_OPERATOR (OPERATOR_ID : TREE; H : H_TYPE) is
    SYMREP : TREE;
    NEW_ID : TREE;
  begin
    if OPERATOR_ID.TY /= DN_OPERATOR_ID then
      return;
    end if;

    if EQUAL_SYM = TREE_VOID then
      EQUAL_SYM	:= STORE_SYM ("""=""");
      NOT_EQUAL_SYM := STORE_SYM ("""/=""");
    end if;

    SYMREP := D (LX_SYMREP, OPERATOR_ID);
    if SYMREP = NOT_EQUAL_SYM then
      ERROR (D (LX_SRCPOS, OPERATOR_ID), "DEFINITION OF ""/="" OPERATOR");
    end if;

    if SYMREP = EQUAL_SYM then
      NEW_ID := COPY_NODE (OPERATOR_ID);
		    -- SET SM_FIRST TO THE CREATED ID
      D (SM_FIRST, NEW_ID, NEW_ID);
      D (LX_SYMREP, NEW_ID, NOT_EQUAL_SYM);
      D (SM_UNIT_DESC, NEW_ID, MAKE_IMPLICIT_NOT_EQ (SM_EQUAL => OPERATOR_ID));
      MAKE_DEF_VISIBLE (MAKE_DEF_FOR_ID (NEW_ID, H), D (XD_HEADER, GET_DEF_FOR_ID (OPERATOR_ID)));
      D (XD_NOT_EQUAL, OPERATOR_ID, NEW_ID);
		    -- CONSTRUCT NEW FORMAL PARAMETER ID'S
      declare
        SPEC	   : TREE	    := COPY_NODE (D (SM_SPEC, NEW_ID));
        PARAM_S	   : TREE	    := COPY_NODE (D (AS_PARAM_S, SPEC));
        PARAM_LIST	   : SEQ_TYPE := LIST (PARAM_S);
        PARAM	   : TREE;
        ID_S	   : TREE;
        ID_LIST	   : SEQ_TYPE;
        ID	   : TREE;
        NEW_ID_LIST	   : SEQ_TYPE;
        NEW_PARAM_LIST : SEQ_TYPE := (TREE_NIL, TREE_NIL);
      begin
        while not IS_EMPTY (PARAM_LIST) loop
	POP (PARAM_LIST, PARAM);
	PARAM	  := COPY_NODE (PARAM);
	ID_S	  := COPY_NODE (D (AS_SOURCE_NAME_S, PARAM));
	ID_LIST	  := LIST (ID_S);
	NEW_ID_LIST := (TREE_NIL, TREE_NIL);
	while not IS_EMPTY (ID_LIST) loop
	  POP (ID_LIST, ID);
	  ID := COPY_NODE (ID);
	  D (SM_FIRST, ID, ID);
	  NEW_ID_LIST := APPEND (NEW_ID_LIST, ID);
	end loop;
	LIST (ID_S, NEW_ID_LIST);
	D (AS_SOURCE_NAME_S, PARAM, ID_S);
	NEW_PARAM_LIST := APPEND (NEW_PARAM_LIST, PARAM);
        end loop;
        LIST (PARAM_S, NEW_PARAM_LIST);
        D (AS_PARAM_S, SPEC, PARAM_S);
        D (SM_SPEC, NEW_ID, SPEC);
      end;
    end if;
  end CHECK_EQUALITY_OPERATOR;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE VERIFIER_OPERATEUR
      --|	LOT 96 : DECLARATION D'UN OPERATEUR (LRM 6.7) -- SYMBOLE D'UN OPERATEUR DU LANGAGE, ARITE,
      --|	PAS DE VALEUR PAR DEFAUT ; "=" EXPLICITE : DEUX PARAMETRES D'UN MEME TYPE LIMITE, RESULTAT
      --|	BOOLEAN ; "=" PAR RENOMMAGE : L'ENTITE RENOMMEE EST UN "=" (b67004a). "/=" : VOIR
      --|	CHECK_EQUALITY_OPERATOR.
  procedure VERIFIER_OPERATEUR (SOURCE_NAME : TREE; HEADER : TREE; UNIT_KIND : TREE) is
    NOM	   : constant STRING := PRINT_NAME (D (LX_SYMREP, SOURCE_NAME));
    MINI, MAXI : NATURAL;
    NB	   : NATURAL	   := 0;
    DEFAUT	   : BOOLEAN	   := False;
    TYPE_1	   : TREE	   := TREE_VOID;
    TYPE_2	   : TREE	   := TREE_VOID;
    PARAMS	   : SEQ_TYPE;
    PARAM	   : TREE;
    IDS	   : SEQ_TYPE;
    ID	   : TREE;
    NOM_RENOMME : TREE;
  begin
    if SOURCE_NAME.TY /= DN_OPERATOR_ID or else HEADER.TY /= DN_FUNCTION_SPEC then
      return;
    end if;
    if NOM = """AND""" or NOM = """OR""" or NOM = """XOR""" or NOM = """=""" or NOM = """<"""
      or NOM = """<=""" or NOM = """>""" or NOM = """>=""" or NOM = """&""" or NOM = """*"""
      or NOM = """/""" or NOM = """MOD""" or NOM = """REM""" or NOM = """**"""
    then
      MINI := 2;  MAXI := 2;
    elsif NOM = """NOT""" or NOM = """ABS""" then
      MINI := 1;  MAXI := 1;
    elsif NOM = """+""" or NOM = """-""" then
      MINI := 1;  MAXI := 2;
    elsif NOM = """/=""" then
      return;
    else
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "NOT AN OPERATOR SYMBOL - " & NOM);
      return;
    end if;

    PARAMS := LIST (D (AS_PARAM_S, HEADER));
    while not IS_EMPTY (PARAMS) loop
      POP (PARAMS, PARAM);
      if D (AS_EXP, PARAM) /= TREE_VOID then
        DEFAUT := True;
      end if;
      IDS := LIST (D (AS_SOURCE_NAME_S, PARAM));
      while not IS_EMPTY (IDS) loop
        POP (IDS, ID);
        NB := NB + 1;
        if NB = 1 then
	TYPE_1 := D (SM_OBJ_TYPE, ID);
        elsif NB = 2 then
	TYPE_2 := D (SM_OBJ_TYPE, ID);
        end if;
      end loop;
    end loop;

    if NB < MINI or NB > MAXI then
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "WRONG NUMBER OF PARAMETERS FOR OPERATOR " & NOM);
      return;
    end if;
    if DEFAUT then
      ERROR (D (LX_SRCPOS, SOURCE_NAME), "DEFAULT EXPRESSION FOR A PARAMETER OF OPERATOR " & NOM);
    end if;

    if NOM = """=""" then
      if UNIT_KIND.TY = DN_RENAMES_UNIT then
        NOM_RENOMME := D (AS_NAME, UNIT_KIND);
        if NOM_RENOMME.TY = DN_SELECTED then
	NOM_RENOMME := D (AS_DESIGNATOR, NOM_RENOMME);
        end if;
        if not A_ATTRIBUT (LX_SYMREP, NOM_RENOMME) or else D (LX_SYMREP, NOM_RENOMME).TY /= DN_SYMBOL_REP
	or else PRINT_NAME (D (LX_SYMREP, NOM_RENOMME)) /= """="""
        then
	ERROR (D (LX_SRCPOS, SOURCE_NAME), """="" MAY ONLY RENAME AN EQUALITY OPERATOR");
        end if;
      elsif GET_BASE_TYPE (TYPE_1) /= GET_BASE_TYPE (TYPE_2) or else not IS_LIMITED_TYPE (TYPE_1) then
        ERROR (D (LX_SRCPOS, SOURCE_NAME), "PARAMETERS OF ""="" MUST BE OF THE SAME LIMITED TYPE");
      elsif GET_BASE_TYPE (D (AS_NAME, HEADER)) /= PREDEFINED_BOOLEAN then
        ERROR (D (LX_SRCPOS, SOURCE_NAME), "RESULT OF ""="" MUST BE BOOLEAN");
      end if;
    end if;
  end VERIFIER_OPERATEUR;
      --|-------------------------------------------------------------------------------------------
      --|	LOT 96 : PARAMETRES OUT D'UN TYPE LIMITE (LRM 7.4.4).  LE MODE OUT N'EST PERMIS POUR UN TYPE
      --|	LIMITE DANS LA VUE COURANTE QUE SI CE TYPE EST UN PRIVE LIMITE ET QUE LE SOUS-PROGRAMME OU
      --|	L'ENTREE EST DECLARE DANS LA PARTIE VISIBLE DU PAQUETAGE QUI DECLARE CE TYPE (b74401a).  LE
      --|	TYPE COMPLET D'UN TEL PRIVE NE DOIT ALORS PAS ETRE LIMITE (VERIFIER_COMPLETION).
  procedure VERIFIER_PARAMETRES_OUT (HEADER : TREE; SOURCE_DEF : TREE) is
    PARAMS	: SEQ_TYPE;
    PARAM	: TREE;
    TYPE_PARAM	: TREE;
    BASE	: TREE;
    TYPE_ID	: TREE;
    DEF	: TREE;
    REGION_ID	: TREE;
    PERMIS	: BOOLEAN;
  begin
    if HEADER.PT /= P or else HEADER.TY not in CLASS_SUBP_ENTRY_HEADER or else SOURCE_DEF.PT /= P then
      return;
    end if;
    PARAMS := LIST (D (AS_PARAM_S, HEADER));
    while not IS_EMPTY (PARAMS) loop
      POP (PARAMS, PARAM);
      if PARAM.TY = DN_OUT then
        TYPE_PARAM := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, PARAM))));
        if TYPE_PARAM /= TREE_VOID and then IS_LIMITED_TYPE (TYPE_PARAM) then
	PERMIS := False;
	BASE   := GET_BASE_STRUCT (TYPE_PARAM);
	if BASE.PT = P and then BASE.TY = DN_L_PRIVATE and then A_ATTRIBUT (XD_SOURCE_NAME, BASE) then
	  TYPE_ID := D (XD_SOURCE_NAME, BASE);
	  DEF     := SOURCE_DEF;							--| REMONTER LES TACHES ET LES PAQUETAGES
	  if TYPE_ID.PT = P and then TYPE_ID.TY = DN_L_PRIVATE_TYPE_ID then			--| INTERNES JUSQU'AU PAQUETAGE DU TYPE
	    for PROF in 1 .. 100 loop							--| (c74401e : PAQUETAGE INTERNE A LA
	      exit when not A_ATTRIBUT (XD_REGION_DEF, DEF) or else D (XD_REGION_DEF, DEF).PT /= P;	--| PARTIE VISIBLE)
	      REGION_ID := D (XD_SOURCE_NAME, D (XD_REGION_DEF, DEF));
	      exit when REGION_ID.PT /= P;
	      if REGION_ID = D (XD_REGION, TYPE_ID) then
	        PERMIS := DB (XD_IS_IN_SPEC, DEF);
	        exit;
	      end if;
	      exit when REGION_ID.TY /= DN_TYPE_ID and then REGION_ID.TY /= DN_VARIABLE_ID
	        and then REGION_ID.TY /= DN_PACKAGE_ID;
	      DEF := D (XD_REGION_DEF, DEF);
	    end loop;
	  end if;
	end if;
	if not PERMIS then
	  ERROR (D (LX_SRCPOS, PARAM), "OUT PARAMETER OF A LIMITED TYPE");
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_PARAMETRES_OUT;
      --|-------------------------------------------------------------------------------------------
      --|	LOT 96 : DECLARATION COMPLETE D'UN TYPE PRIVE (LRM 7.4.4) -- UN PRIVE NON LIMITE N'EST PAS
      --|	COMPLETE PAR UN TYPE LIMITE (b74101b, b74204a) ; UN PRIVE LIMITE QUE LA PARTIE VISIBLE EMPLOIE
      --|	EN PARAMETRE OUT N'EST PAS COMPLETE PAR UN TYPE LIMITE (b74401c, b74401f).
  procedure VERIFIER_COMPLETION (NODE : TREE; PRIOR_SPEC : TREE; LIMITE : BOOLEAN; H : H_TYPE) is

    PAQUETAGE	: TREE;

    function A_OUT (HEADER : TREE) return BOOLEAN is
      PARAMS	: SEQ_TYPE;
      PARAM	: TREE;
      TYPE_PARAM	: TREE;
    begin
      if HEADER.PT /= P or else HEADER.TY not in CLASS_SUBP_ENTRY_HEADER then
        return False;
      end if;
      PARAMS := LIST (D (AS_PARAM_S, HEADER));
      while not IS_EMPTY (PARAMS) loop
        POP (PARAMS, PARAM);
        if PARAM.TY = DN_OUT then
	TYPE_PARAM := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, PARAM))));
	if TYPE_PARAM /= TREE_VOID and then TYPE_PARAM.PT = P
	  and then ( TYPE_PARAM = PRIOR_SPEC or else GET_BASE_TYPE (TYPE_PARAM) = PRIOR_SPEC
		   or else GET_BASE_TYPE (TYPE_PARAM) = GET_BASE_TYPE (PRIOR_SPEC) )
	then
	  return True;
	end if;
        end if;
      end loop;
      return False;
    end A_OUT;

    function OUT_VISIBLE (DECL_S : TREE) return BOOLEAN is
      DECLS	: SEQ_TYPE;
      DECL	: TREE;
    begin
      if DECL_S = TREE_VOID or else DECL_S.PT /= P or else DECL_S.TY /= DN_DECL_S then
        return False;
      end if;
      DECLS := LIST (DECL_S);
      while not IS_EMPTY (DECLS) loop
        POP (DECLS, DECL);
        if DECL.TY = DN_SUBPROG_ENTRY_DECL then
	if A_OUT (D (AS_HEADER, DECL)) then
	  return True;
	end if;
        elsif DECL.TY = DN_TASK_DECL then
	if OUT_VISIBLE (D (AS_DECL_S, DECL)) then
	  return True;
	end if;
        elsif DECL.TY = DN_GENERIC_DECL then
	if A_OUT (D (AS_HEADER, DECL)) then
	  return True;
	end if;
        end if;
      end loop;
      return False;
    end OUT_VISIBLE;

  begin
    if not LIMITE or else PRIOR_SPEC.PT /= P then
      return;
    end if;
    if PRIOR_SPEC.TY = DN_PRIVATE then
      ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE COMPLETED BY A LIMITED TYPE");
    elsif PRIOR_SPEC.TY = DN_L_PRIVATE and then H.REGION_DEF /= TREE_VOID and then H.REGION_DEF.PT = P
      and then A_ATTRIBUT (XD_SOURCE_NAME, H.REGION_DEF)
    then
      PAQUETAGE := D (XD_SOURCE_NAME, H.REGION_DEF);
      if PAQUETAGE.PT = P and then ( PAQUETAGE.TY = DN_PACKAGE_ID or else PAQUETAGE.TY = DN_GENERIC_ID )
        and then D (SM_SPEC, PAQUETAGE).PT = P and then D (SM_SPEC, PAQUETAGE).TY = DN_PACKAGE_SPEC
        and then OUT_VISIBLE (D (AS_DECL_S1, D (SM_SPEC, PAQUETAGE)))
      then
        ERROR (D (LX_SRCPOS, NODE), "LIMITED FULL TYPE, BUT OUT PARAMETER IN VISIBLE PART");
      end if;
    end if;
  end VERIFIER_COMPLETION;
      --|-------------------------------------------------------------------------------------------
      --|	      FUNCTION IS_CONSTANT_EXP
      --|	LOT 102 : LA DECLARATION COMPLETE D'UNE CONSTANTE DIFFEREE EMPLOIE LA MEME MARQUE (CONFORMITE,
      --|	LRM 7.4.3, 6.3.1 ; b74303a), EVENTUELLEMENT CONTRAINTE (c74307a)
  procedure CONFORMER_DIFFEREE (SOURCE_NAME_S, TYPE_DEF : TREE) is
    NOMS	: SEQ_TYPE	:= LIST (SOURCE_NAME_S);
    NOM, PREMIER, MARQUE	: TREE;
    MARQUE_COMPLETE	: TREE	:= TREE_VOID;
  begin
    if TYPE_DEF.PT = P and then TYPE_DEF.TY = DN_SUBTYPE_INDICATION then			--| UNE CONTRAINTE EST PERMISE
      MARQUE_COMPLETE := GET_NAME_DEFN (D (AS_NAME, TYPE_DEF));					--| (c74307a)
    elsif TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_USED_NAME_ID or else TYPE_DEF.TY = DN_USED_OBJECT_ID or else TYPE_DEF.TY = DN_SELECTED ) then
      MARQUE_COMPLETE := GET_NAME_DEFN (TYPE_DEF);
    end if;
    while not IS_EMPTY (NOMS) loop
      POP (NOMS, NOM);
      PREMIER := D (SM_FIRST, NOM);
      if PREMIER.PT = P and then PREMIER /= NOM then
        MARQUE := REQ_UTIL.MARQUE_DIFFEREE (PREMIER);
        if MARQUE /= TREE_VOID and then MARQUE /= MARQUE_COMPLETE then
	ERROR (D (LX_SRCPOS, NOM), "FULL DECLARATION DOES NOT CONFORM TO THE DEFERRED CONSTANT - " & PRINT_NAME (D (LX_SYMREP, NOM)));
        end if;
      end if;
    end loop;
  end CONFORMER_DIFFEREE;

  function EST_COMPOSANT (H : H_TYPE) return BOOLEAN is					--| LOT 95 : DECLARATION DE COMPOSANT : LA
    SOURCE	: TREE;									--| REGION EST CELLE D'UN TYPE ARTICLE (LRM
  begin										--| 7.4.1 : UN TYPE PRIVE EN ATTENTE Y EST
    if H.REGION_DEF = TREE_VOID or else not A_ATTRIBUT (XD_SOURCE_NAME, H.REGION_DEF) then	--| ADMIS, c74305a)
      return FALSE;
    end if;
    SOURCE := D (XD_SOURCE_NAME, H.REGION_DEF);
    return SOURCE.PT = P and then SOURCE.TY in CLASS_TYPE_NAME;
  end EST_COMPOSANT;

  function IS_CONSTANT_EXP (EXP : TREE) return Boolean is
  begin
    if EXP.TY = DN_SELECTED then
      return IS_CONSTANT_EXP (D (AS_DESIGNATOR, EXP));
    elsif EXP.TY = DN_USED_OBJECT_ID then
      return D (SM_DEFN, EXP).TY = DN_CONSTANT_ID;
    else
      return False;
    end if;
  end IS_CONSTANT_EXP;
      --|-------------------------------------------------------------------------------------------
      --|	      FUNCTION SWITCH_REGION
  procedure SWITCH_REGION (GENERIC_ID, REGION_DEF : TREE) is
    ITEM_LIST : SEQ_TYPE := LIST (D (SM_GENERIC_PARAM_S, GENERIC_ID));
    ITEM	    : TREE;
    NAME_LIST : SEQ_TYPE;
    NAME	    : TREE;
  begin
    while not IS_EMPTY (ITEM_LIST) loop
      POP (ITEM_LIST, ITEM);
      case CLASS_ITEM'(ITEM.TY) is
        when CLASS_DSCRMT_PARAM_DECL | CLASS_ID_S_DECL =>
	NAME_LIST := LIST (D (AS_SOURCE_NAME_S, ITEM));
	while not IS_EMPTY (NAME_LIST) loop
	  POP (NAME_LIST, NAME);
	  if D (LX_SYMREP, NAME).TY = DN_SYMBOL_REP then
	    D (XD_REGION_DEF, GET_DEF_FOR_ID (NAME), REGION_DEF);
	  end if;
	end loop;
        when CLASS_ID_DECL =>
	if D (LX_SYMREP, D (AS_SOURCE_NAME, ITEM)).TY = DN_SYMBOL_REP then
	  D (XD_REGION_DEF, GET_DEF_FOR_ID (D (AS_SOURCE_NAME, ITEM)), REGION_DEF);
	end if;
        when others =>
	null;
      end case;
    end loop;
  end SWITCH_REGION;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE REPROCESS_USE_CLAUSES
  procedure REPROCESS_USE_CLAUSES (DECL_S : TREE; H : H_TYPE) is	     --| POUR LA VISIBILITÉ DANS LE CORPS DES CLAUSES DE LA DECL DE PACKAGE
    DECL_LIST : SEQ_TYPE;
    DECL	    : TREE;
    ITEM_LIST : SEQ_TYPE;
    ITEM	    : TREE;
    ITEM_DEFN : TREE;
    ITEM_DEF  : TREE;
  begin
    if DECL_S = TREE_VOID then
      return;
    end if;

    DECL_LIST := LIST (DECL_S);
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      if DECL.TY = DN_USE then
        ITEM_LIST := LIST (D (AS_NAME_S, DECL));
        while not IS_EMPTY (ITEM_LIST) loop
	POP (ITEM_LIST, ITEM);
	if ITEM.TY = DN_SELECTED then
	  ITEM := D (AS_DESIGNATOR, ITEM);
	end if;
	if ITEM.TY = DN_USED_NAME_ID then
	  ITEM_DEFN := D (SM_DEFN, ITEM);
	else
	  ITEM_DEFN := TREE_VOID;
	end if;
	if ITEM_DEFN.TY = DN_PACKAGE_ID then
	  ITEM_DEF := GET_DEF_FOR_ID (ITEM_DEFN);
	  if DI (XD_LEX_LEVEL, ITEM_DEF) <= 0 and then not DB (XD_IS_USED, ITEM_DEF) then
	    DB (XD_IS_USED, ITEM_DEF, True);
	    SU.USED_PACKAGE_LIST := INSERT (SU.USED_PACKAGE_LIST, ITEM_DEF);
	  end if;
	end if;
        end loop;
      elsif DECL.TY = DN_TYPE_DECL and then (D (AS_TYPE_DEF, DECL).TY = DN_RECORD_DEF or else D (AS_TYPE_DEF, DECL).TY in DN_CONSTRAINED_ARRAY_DEF .. DN_UNCONSTRAINED_ARRAY_DEF) then
        PRE_FCNS.GEN_PREDEFINED_OPERATORS (D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, DECL)), H);
      elsif DECL.TY in CLASS_OBJECT_DECL and then D (AS_TYPE_DEF, DECL).TY = DN_CONSTRAINED_ARRAY_DEF then
        declare
	ID_LIST : SEQ_TYPE := LIST (D (AS_SOURCE_NAME_S, DECL));
	ID      : TREE;
        begin
	while not IS_EMPTY (ID_LIST) loop
	  POP (ID_LIST, ID);
	  PRE_FCNS.GEN_PREDEFINED_OPERATORS (D (SM_OBJ_TYPE, ID), H);
	end loop;
        end;
      end if;
    end loop;
  end REPROCESS_USE_CLAUSES;


				----
  procedure			WALK		( NODE :TREE; H :H_TYPE )
  is				----

  begin
    if NODE = TREE_VOID then
      return;
    end if;

    case CLASS_ITEM'(NODE.TY) is

      when DN_DSCRMT_DECL | DN_IN | DN_IN_OUT | DN_OUT =>	      --| DISCRIMINANT OU DIRECTION
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);
        end;

		     --| DECLARATION DE CONSTANTE
      when DN_CONSTANT_DECL =>
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
	EXP	    : TREE := D (AS_EXP, NODE);
	TYPE_DEF	    : TREE := D (AS_TYPE_DEF, NODE);

	TYPE_SPEC : TREE;
	TYPESET	: TYPESET_TYPE;
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);								--| INSÉRER LES NOMS DANS L'ENVIRONNEMENT

	if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF then							--| DÉCLARATION DE TABLEAU CONTRAINT
	  TYPE_SPEC := EVAL_TYPE_DEF (TYPE_DEF, HEAD (LIST (SOURCE_NAME_S)), H);				--| EVALUER LA DÉFINITION DE TYPE

	else											--| LA DÉCLARATION CONTIENT UNE SUBTYPE INDICATION
	  TYPE_SPEC := EVAL_SUBTYPE_INDICATION (TYPE_DEF);
	  RESOLVE_SUBTYPE_INDICATION (TYPE_DEF, TYPE_SPEC);
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);
	end if;
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;

	EVAL_EXP_TYPES (EXP, TYPESET);		  --| EVALUER L'EXPRESSION QUI DOIT ÊTRE DONNÉE
	REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, NODE, EXP);
	REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
	if EXP /= TREE_VOID then									--| LOT 106 (LRM 13.1) : CONSTANTE NON
	  REQ_UTIL.FORCER (TYPE_SPEC);								--| DIFFEREE, OCCURRENCE FORCANTE
	end if;
				-- COMPLETE SOURCE_NAME DEFINITIONS AND MAKE VISIBLE
	INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);
	CONFORMER_DIFFEREE (SOURCE_NAME_S, D (AS_TYPE_DEF, NODE));					--| LOT 102 (LRM 7.4.3)
				-- IF TYPE DEFINITION IS A CONSTRAINED ARRAY DEFINITION
	if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF then
	  FIXUP_CONSTRAINED_ARRAY_OBJECTS (SOURCE_NAME_S, H);	       --| COPIER LES ARRAY TYPE SPECS ET GÉNÉRER LES OPÉRATEURS PRÉDÉFINIS
	end if;
        end;

         --| DECLARATION DE VARIABLE
      when DN_VARIABLE_DECL =>
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
	EXP	    : TREE := D (AS_EXP, NODE);
	TYPE_DEF	    : TREE := D (AS_TYPE_DEF, NODE);

	TYPE_SPEC : TREE;
	TYPESET	: TYPESET_TYPE;
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);								--| INSÉRER LES NOMS DANS L'ENVIRONNEMENT

	if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF then							--| CONTIENT UNE DÉFINITION DE TABLEAU CONTRAINT
	  TYPE_SPEC := EVAL_TYPE_DEF (TYPE_DEF, HEAD (LIST (SOURCE_NAME_S)), H);				--| EVALUER LA DÉFINITION DE TYPE

	else											--| INDICATION DE SOUS TYPE
	  TYPE_SPEC := EVAL_SUBTYPE_INDICATION( TYPE_DEF );						--| EVALUER LA SUBTYPE INDICATION
	  RESOLVE_SUBTYPE_INDICATION( TYPE_DEF, TYPE_SPEC );						--| LA RÉSOUDRE
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);

	end if;
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	REQ_UTIL.MARQUER_USAGE_FORMEL (TYPE_SPEC);							--| LOT 99 (LRM 12.3.2)
	REQ_UTIL.EXIGER_CONTRAINT (TYPE_SPEC, NODE);							--| LOT 101 (LRM 3.6.1, 3.7.2)
	if not EST_COMPOSANT (H) then									--| LOT 106 (LRM 13.1) : OBJET,
	  REQ_UTIL.FORCER (TYPE_SPEC);								--| OCCURRENCE FORCANTE
	end if;

	if EXP /= TREE_VOID then		      --| UNE EXPRESSION EST DONNÉE
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	  REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, NODE, EXP);
	  REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);						--| LOT 99 (LRM 4.3.2)
	end if;

	INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S
	 (SOURCE_NAME_S,	--| TERMINER LES DÉFINITIONS ET RENDRE VISIBLE
	  OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);

	if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF then
	  FIXUP_CONSTRAINED_ARRAY_OBJECTS (SOURCE_NAME_S, H);
	end if;
        end;
		      --| DECLARATION DE NOMBRE
      when DN_NUMBER_DECL =>
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
	EXP	    : TREE := D (AS_EXP, NODE);
	TYPE_SPEC	    : TREE;
	TYPESET	    : TYPESET_TYPE;
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);
	EVAL_EXP_TYPES (EXP, TYPESET);
	REQUIRE_UNIVERSAL_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	TYPE_SPEC := GET_THE_TYPE (TYPESET);
	EXP	:= RESOLVE_EXP (EXP, TYPE_SPEC);
	if TYPE_SPEC /= TREE_VOID and then not CHK_STAT.EST_STATIQUE (EXP) then			--| LOT 98 (LRM 3.2.2, 4.9)
	  ERROR (D (LX_SRCPOS, EXP), "NAMED NUMBER EXPRESSION MUST BE STATIC");
	end if;
	INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);
        end;
		      --| DECLARATION D'EXCEPTION
      when DN_EXCEPTION_DECL =>
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);
	CHECK_UNIQUE_SOURCE_NAME_S (SOURCE_NAME_S);
        end;
		      --| DECLARATION DE CONSTANTE DIFFEREE
      when DN_DEFERRED_CONSTANT_DECL =>
        declare
	SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
	NAME	    : TREE := D (AS_NAME, NODE);
	TYPE_SPEC	    : TREE;
        begin
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);
	TYPE_SPEC := EVAL_TYPE_MARK (NAME);
	if TYPE_SPEC /= TREE_VOID then
	  TYPE_SPEC := D (SM_TYPE_SPEC, GET_NAME_DEFN (NAME));
	end if;
	NAME := RESOLVE_TYPE_MARK (NAME);
	D (AS_NAME, NODE, NAME);
				-- CHECK THAT CURRENT DECLARATION IS IN VISIBLE PART
				-- ... AND THAT TYPE IS PRIVATE TYPE IS DEFINED IN THIS REGION
				-- ... (OUTSIDE THE PACKAGE, SM_TYPE_SPEC IS NOT VOID)
	if not H.IS_IN_SPEC or else GET_BASE_TYPE (TYPE_SPEC).TY not in CLASS_PRIVATE_SPEC then
	  ERROR (D (LX_SRCPOS, NODE), "DEFERRED CONSTANT NOT ALLOWED");
	elsif H.REGION_DEF.PT = P and then D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC)).PT = P		--| LOT 102 : LE TYPE PRIVE EST
	  and then A_ATTRIBUT (XD_REGION, D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC)))			--| DECLARE DANS LE MEME PAQUETAGE
	  and then D (XD_REGION, D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC))) /= D (XD_SOURCE_NAME, H.REGION_DEF)	--| (LRM 7.4.3 ; b74301a)
	then
	  ERROR (D (LX_SRCPOS, NODE), "DEFERRED CONSTANT OF A PRIVATE TYPE DECLARED IN ANOTHER PACKAGE");
	elsif NAME.PT = P and then GET_NAME_DEFN (NAME).PT = P then					--| LOT 102 : MARQUE A CONFORMER
	  declare										--| (LRM 7.4.3 ; b74303a)
	    NOMS	: SEQ_TYPE	:= LIST (SOURCE_NAME_S);
	    NOM	: TREE;
	  begin
	    while not IS_EMPTY (NOMS) loop
	      POP (NOMS, NOM);
	      REQ_UTIL.NOTER_DIFFEREE (NOM, GET_NAME_DEFN (NAME));
	    end loop;
	  end;
	end if;

	INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => TREE_VOID);
        end;
		      --| DECLARATION DE TYPE
      when DN_TYPE_DECL =>
        declare
	SOURCE_NAME   : TREE := D (AS_SOURCE_NAME, NODE);
	DSCRMT_DECL_S : TREE := D (AS_DSCRMT_DECL_S, NODE);
	TYPE_DEF	    : TREE := D (AS_TYPE_DEF, NODE);

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	TYPE_SPEC  : TREE;

	PRIOR_DEF	        : TREE;
	PRIOR_NAME        : TREE;
	PRIOR_SPEC        : TREE   := TREE_VOID;
	NEW_DSCRMT_DECL_S : TREE   := DSCRMT_DECL_S;
	H	        : H_TYPE := WALK.H;
	S	        : S_TYPE;
        begin
	if TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_PRIVATE_DEF or else TYPE_DEF.TY = DN_L_PRIVATE_DEF )	--| LOT 101 : DECLARATION DE TYPE
	  and then not DANS_FORMELS_GENERIQUES							--| PRIVE : SEULEMENT DANS LA PARTIE
	  and then not ( H.IS_IN_SPEC and then NB_PARTIES_VISIBLES > 0 and then H.REGION_DEF.PT = P	--| VISIBLE D'UN PAQUETAGE (LRM 7.4 ;
		       and then PARTIES_VISIBLES (NB_PARTIES_VISIBLES) = D (XD_SOURCE_NAME, H.REGION_DEF) )	--| b74001a/b)
	then
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE DECLARATION ALLOWED ONLY IN THE VISIBLE PART OF A PACKAGE");
	end if;
	PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);

	if PRIOR_DEF /= TREE_VOID then		    --| IL Y A UNE DÉFINITION ANTÉRIEURE
	  PRIOR_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);

	  if PRIOR_NAME.TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID then	       --| TYPE PRIVÉ (LIMITÉ)
	    PRIOR_SPEC := D (SM_TYPE_SPEC, PRIOR_NAME);

	    if D (SM_TYPE_SPEC, PRIOR_SPEC) /= TREE_VOID or else H.IS_IN_SPEC then	  --| TYPE COMPLET ANTÉRIEUR ! OU ON EST DANS LA PARTIE VISIBLE
	      PRIOR_SPEC := TREE_VOID;		 --| INDIQUER UNE ERREUR
	    end if;

	  elsif PRIOR_NAME.TY = DN_TYPE_ID then			 --| UN ID DE TYPE
	    PRIOR_SPEC := D (SM_TYPE_SPEC, PRIOR_NAME);	        --| SPÉCIF DE TYPE CORRESPONDANTE
	    if PRIOR_SPEC.TY /= DN_INCOMPLETE			--| CE N'EST PAS UN INCOMPLET
	     or else D (XD_FULL_TYPE_SPEC, PRIOR_SPEC) /= TREE_VOID then --| LE TYPE COMPLET EST DÉJÀ DÉCLARÉ
	      PRIOR_SPEC := TREE_VOID;		 --| INDIQUER UNE ERREUR
	    end if;
	  end if;

	  if TYPE_DEF.TY not in DN_ENUMERATION_DEF .. DN_RECORD_DEF then     --| CE N'EST PAS UNE DÉFINITION COMPLÈTE POSSIBLE
	    PRIOR_SPEC := TREE_VOID;			  --| INDIQUER UNE ERREUR
	  end if;

	  if PRIOR_SPEC = TREE_VOID then		   --| REDÉCLARATION INTERDITE
	    ERROR (D (LX_SRCPOS, NODE), "REDECLARATION OF TYPE NAME");
	    MAKE_DEF_IN_ERROR (PRIOR_DEF);		        --| DÉFINITION ANTÉRIEURE INDIQUÉE EN ERREUR
	    PRIOR_DEF := TREE_VOID;		    --| FAIRE COMME S'IL N'Y AVAIT PAS D'ENTÉRIEURE
	  end if;
	end if;
				-- IF DISCRIMINANTS WERE GIVEN
	if DSCRMT_DECL_S /= TREE_VOID and then not IS_EMPTY (LIST (DSCRMT_DECL_S)) then

				        -- WALK THE DISCRIMINANTS
				        -- ... (IN THE RECORD'S DECLARATIVE REGION)
	  ENTER_REGION (SOURCE_DEF, H, S);
				        --WALK_ITEM_S(DSCRMT_DECL_S, H);
	  FINISH_PARAM_S (DSCRMT_DECL_S, H);
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;

	  if TYPE_DEF.TY not in DN_ACCESS_DEF .. DN_L_PRIVATE_DEF and then TYPE_DEF /= TREE_VOID then
	    ERROR (D (LX_SRCPOS, DSCRMT_DECL_S), "DISCRIMINANTS NOT ALLOWED");
	  elsif PRIOR_DEF /= TREE_VOID then
	    if D (SM_DISCRIMINANT_S, PRIOR_SPEC) = TREE_VOID or else IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, PRIOR_SPEC))) then
	      ERROR (D (LX_SRCPOS, DSCRMT_DECL_S), "FIRST DECLARATION HAD NO DISCRIMINANTS");
	    else
	      NEW_DSCRMT_DECL_S := D (SM_DISCRIMINANT_S, PRIOR_SPEC);
	      CONFORM_PARAMETER_LISTS (NEW_DSCRMT_DECL_S, DSCRMT_DECL_S);
	      NEW_DSCRMT_DECL_S := D (SM_DISCRIMINANT_S, PRIOR_SPEC);
	      if TYPE_DEF.TY /= DN_RECORD_DEF then
	        ERROR (D (LX_SRCPOS, DSCRMT_DECL_S), "FULL TYPE MUST BE RECORD");
	      end if;
	    end if;
	  end if;
	elsif PRIOR_DEF /= TREE_VOID and then PRIOR_SPEC /= TREE_VOID and then PRIOR_SPEC.PT = P			--| LOT 97 : LA DECLARATION COMPLETE
	  and then A_ATTRIBUT (SM_DISCRIMINANT_S, PRIOR_SPEC)							--| D'UN PRIVE OU D'UN INCOMPLET A
	  and then D (SM_DISCRIMINANT_S, PRIOR_SPEC) /= TREE_VOID						--| DISCRIMINANTS LES REPETE (LRM
	  and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, PRIOR_SPEC)))					--| 3.8.1, 7.4.1 ; b38103a)
	then
	  ERROR (D (LX_SRCPOS, NODE), "MISSING DISCRIMINANT PART IN FULL DECLARATION");
	end if;

	if PRIOR_DEF /= TREE_VOID then
	  D (SM_FIRST, SOURCE_NAME, PRIOR_NAME);
	else
	  PRIOR_DEF  := SOURCE_DEF;
	  PRIOR_NAME := SOURCE_NAME;
	end if;

	if TYPE_DEF = TREE_VOID then
	  ENTER_REGION (PRIOR_DEF, H, S);
	  TYPE_SPEC := MAKE_INCOMPLETE (SM_DISCRIMINANT_S => NEW_DSCRMT_DECL_S, XD_SOURCE_NAME => SOURCE_NAME);
	  LEAVE_REGION (PRIOR_DEF, S);
	else
	  TYPE_SPEC := EVAL_TYPE_DEF (TYPE_DEF, PRIOR_NAME, H, NEW_DSCRMT_DECL_S);
	  if TYPE_DEF.TY = DN_DERIVED_DEF then
	    REMEMBER_DERIVED_DECL (NODE);
	    VERIFIER_PARENT_DERIVE (NODE, TYPE_SPEC);						--| LOT 100 (LRM 3.4)
	  end if;
	end if;

	D (SM_TYPE_SPEC, SOURCE_NAME, TYPE_SPEC);
	if TYPE_SPEC /= TREE_VOID then
	  if PRIOR_DEF /= SOURCE_DEF then
	    REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	    if PRIOR_SPEC /= TREE_VOID then
	      if PRIOR_SPEC.TY = DN_INCOMPLETE then
	        D (XD_FULL_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	      else
	        D (SM_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	        VERIFIER_COMPLETION (NODE, PRIOR_SPEC, IS_LIMITED_TYPE (TYPE_SPEC), H);		--| LOT 96 (LRM 7.4.4)
	        if TYPE_DEF.TY = DN_DERIVED_DEF and then TYPE_SPEC.PT = P and then A_ATTRIBUT (SM_DERIVED, TYPE_SPEC) then
		REQ_UTIL.MARQUER_USAGE_FORMEL (D (SM_DERIVED, TYPE_SPEC));			--| LOT 99 (AI-00037)
	        end if;
	        if PRIOR_SPEC.PT = P and then A_ATTRIBUT (SM_DISCRIMINANT_S, PRIOR_SPEC)			--| LOT 101 : PRIVE SANS
		and then ( D (SM_DISCRIMINANT_S, PRIOR_SPEC) = TREE_VOID				--| DISCRIMINANTS : TYPE COMPLET
			 or else IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, PRIOR_SPEC))) )		--| CONTRAINT (LRM 7.4.1 ;
	        then										--| bc1206a, b74105a)
		if TYPE_DEF.TY = DN_UNCONSTRAINED_ARRAY_DEF
		  or else ( TYPE_DEF.TY = DN_DERIVED_DEF and then TYPE_SPEC.PT = P and then A_ATTRIBUT (SM_DERIVED, TYPE_SPEC)
			  and then SOUS_TYPE_INDEFINI (D (SM_DERIVED, TYPE_SPEC)) )
		then
		  ERROR (D (LX_SRCPOS, NODE), "FULL TYPE OF A PRIVATE TYPE WITHOUT DISCRIMINANTS MUST BE CONSTRAINED");
		end if;
	        end if;
	      end if;
	    end if;
	  else
	    MAKE_DEF_VISIBLE (SOURCE_DEF);
	  end if;
	  PRE_FCNS.GEN_PREDEFINED_OPERATORS (GET_BASE_TYPE (TYPE_SPEC), H);
	else
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	end if;
        end;

      when DN_SUBTYPE_DECL =>
        declare
	SOURCE_NAME        : TREE	:= D (AS_SOURCE_NAME, NODE);
	SUBTYPE_INDICATION : TREE	:= D (AS_SUBTYPE_INDICATION, NODE);
	SOURCE_DEF         : TREE	:= MAKE_DEF_FOR_ID( SOURCE_NAME, H );
	TYPE_SPEC	         : TREE;
        begin
	TYPE_SPEC := EVAL_TYPE_DEF( SUBTYPE_INDICATION, SOURCE_NAME, H );
	CHECK_UNIQUE_DEF( SOURCE_DEF );								--| LOT 101 : HOMOGRAPHE (LRM 8.3)
	D( SM_TYPE_SPEC, SOURCE_NAME, TYPE_SPEC );
	if REQ_UTIL.INCOMPLET_EN_ATTENTE( TYPE_SPEC ) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR( D( LX_SRCPOS, NODE ), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;

-- MODIF V.MORIN 18/6/2025 le xd_source_name d'un type_spec de subtype_decl pointait sur le type_id de base
-- semble incorrect pour cet attribut non Diana
--
-- Lot 33 : SANS contrainte (SUBTYPE S IS R), TYPE_SPEC est le noeud MEME du type (ou
-- sous-type) nomme, partage : le renommer cassait la visibilite par selection des
-- composants (XD_REGION des composants /= XD_SOURCE_NAME du type : NOT VISIBLE BY
-- SELECTION, c37206a, c37404a/b...) et le nom du patron dans l'expanseur (c37213d).
-- On ne renomme que le noeud NOUVEAU d'une contrainte -- pour un RECORD seulement
-- (tableaux, scalaires : l'expanseur nomme le patron du sous-type d'apres ce nom,
-- notamment dans une instance, cc3224a).
	if  TYPE_SPEC /= TREE_VOID
	  and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ) = TREE_VOID			-- LOT 93 : AUCUN NOEUD PARTAGE RENOMME,
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		      or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )	-- SCALAIRE OU TABLEAU AUSSI
	then										-- (SUBTYPE INT IS STANDARD.INTEGER
	  D( XD_SOURCE_NAME, TYPE_SPEC, SOURCE_NAME );					-- RENOMMAIT INTEGER, CC1301A)
	end if;
--put_line( "; NOD_WALK 722 subtype_decl source_name : " & PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
--
	if  TYPE_SPEC /= TREE_VOID  then
	  MAKE_DEF_VISIBLE( SOURCE_DEF );
	else
	  MAKE_DEF_IN_ERROR( SOURCE_DEF );
	end if;
        end;

      when DN_TASK_DECL =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	DECL_S	  : TREE := D (AS_DECL_S, NODE);

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE	:= MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	PRIOR_DEF  : TREE;

	TASK_SPEC : TREE := MAKE_TASK_SPEC (SM_DECL_S => DECL_S, XD_SOURCE_NAME => SOURCE_NAME);
        begin
	if SOURCE_NAME.TY = DN_TYPE_ID then
	  D (SM_FIRST, SOURCE_NAME, SOURCE_NAME);
	  D (SM_TYPE_SPEC, SOURCE_NAME, TASK_SPEC);
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	  if PRIOR_DEF /= TREE_VOID then
	    if D (XD_SOURCE_NAME, PRIOR_DEF).TY = DN_L_PRIVATE_TYPE_ID then
	      REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	      D (SM_FIRST, SOURCE_NAME, D (XD_SOURCE_NAME, PRIOR_DEF));
	      D (SM_TYPE_SPEC, D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)), TASK_SPEC);
	      VERIFIER_COMPLETION (NODE, D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)), True, H);		--| LOT 96 (LRM 7.4.4)
	      SOURCE_DEF := PRIOR_DEF;
	    elsif (D (XD_SOURCE_NAME, PRIOR_DEF).TY = DN_TYPE_ID and then D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)).TY = DN_INCOMPLETE) then
	      REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	      D (SM_FIRST, SOURCE_NAME, D (XD_SOURCE_NAME, PRIOR_DEF));
	      D (XD_FULL_TYPE_SPEC, D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)), TASK_SPEC);
	      SOURCE_DEF := PRIOR_DEF;
	    else
	      ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE NAME FOR TASK - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	      MAKE_DEF_IN_ERROR (SOURCE_DEF);
	    end if;
	    D (XD_SOURCE_NAME, TASK_SPEC, D (XD_SOURCE_NAME, SOURCE_DEF));
	  else
	    MAKE_DEF_VISIBLE (SOURCE_DEF);
	  end if;
	else
	  D (SM_OBJ_TYPE, SOURCE_NAME, TASK_SPEC);
	  CHECK_UNIQUE_DEF (SOURCE_DEF);
	end if;

	ENTER_REGION (SOURCE_DEF, H, S);
	WALK_ITEM_S (DECL_S, H);
	LEAVE_REGION (SOURCE_DEF, S);
        end;

      when DN_GENERIC_DECL =>
        declare
	SOURCE_NAME : TREE	   := D (AS_SOURCE_NAME, NODE);
	HEADER	  : TREE	   := D (AS_HEADER, NODE);
	ITEM_S	  : TREE	   := D (AS_ITEM_S, NODE);
	ITEM_LIST	  : SEQ_TYPE := LIST (ITEM_S);
	ITEM	  : TREE;

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE	:= MAKE_DEF_FOR_ID (SOURCE_NAME, H);
        begin
	D (SM_FIRST, SOURCE_NAME, SOURCE_NAME);
	D (SM_SPEC, SOURCE_NAME, HEADER);
	D (SM_GENERIC_PARAM_S, SOURCE_NAME, ITEM_S);

	CHECK_UNIQUE_DEF (SOURCE_DEF);

	ENTER_REGION (SOURCE_DEF, H, S);
	while not IS_EMPTY (ITEM_LIST) loop
	  POP (ITEM_LIST, ITEM);
	  declare										--| LOT 101 : TYPES PRIVES FORMELS
	    SAUVE : constant BOOLEAN := DANS_FORMELS_GENERIQUES;
	  begin
	    DANS_FORMELS_GENERIQUES := TRUE;
	    WALK (ITEM, H);
	    DANS_FORMELS_GENERIQUES := SAUVE;
	  end;
	  if ITEM.TY in CLASS_PARAM then
	    FINISH_PARAM_DECL (ITEM, H);
	  end if;
	  VERIFIER_FORMEL (ITEM);								--| LOT 101 (LRM 12.1)
	  if ITEM.TY in CLASS_PARAM and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, ITEM))) then	--| LOT 106 (LRM 13.1) : LA PARTIE
	    REQ_UTIL.FORCER (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, ITEM)))));		--| FORMELLE GENERIQUE FORCE LES
	  elsif ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM).PT = P then		--| TYPES QU'ELLE NOMME (OBJETS,
	    declare										--| COMPOSANTS ET INDICES D'UN
	      SPEC	: constant TREE	:= D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, ITEM));		--| TABLEAU, DESIGNE D'UN ACCES)
	    begin
	      if SPEC.PT = P and then SPEC.TY = DN_ACCESS then
	        REQ_UTIL.FORCER (D (SM_DESIG_TYPE, SPEC));
	      else
	        REQ_UTIL.FORCER (SPEC);
	      end if;
	    end;
	  end if;
	  declare									--| LOT 95 (LRM 7.4.1 ; b74103f) : PAS DE
	    TS : TREE := TREE_VOID;							--| TYPE PRIVE EN ATTENTE DANS LA PARTIE
	  begin									--| FORMELLE (OBJET, TABLEAU, ACCES)
	    if ITEM.TY in CLASS_PARAM and then D (AS_SOURCE_NAME_S, ITEM) /= TREE_VOID
	      and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, ITEM)))
	    then
	      TS := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, ITEM))));
	    elsif ITEM.TY = DN_TYPE_DECL then
	      TS := D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, ITEM));
	      if TS.PT = P and then TS.TY = DN_ACCESS then
	        TS := D (SM_DESIG_TYPE, TS);
	      end if;
	    end if;
	    if REQ_UTIL.EST_EN_ATTENTE (TS) then
	      ERROR (D (LX_SRCPOS, ITEM), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	    end if;
	  end;
	end loop;
	H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
				--IF KIND ( HEADER) IN CLASS_SUBP_ENTRY_HEADER THEN
				--    WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
				--END IF;
	WALK_HEADER (HEADER, H);
	LEAVE_REGION (SOURCE_DEF, S);
	MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);						--| LOT 96 (LRM 7.4.4 ; b74401m)
        end;

      when DN_SUBPROG_ENTRY_DECL =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	HEADER	  : TREE := D (AS_HEADER, NODE);
	UNIT_KIND	  : TREE := D (AS_UNIT_KIND, NODE);

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
	PRIOR_DEF  : TREE;
        begin
	if SOURCE_NAME.TY = DN_OPERATOR_ID then
	  FORCE_UPPER_CASE (SOURCE_NAME);
	end if;
	SOURCE_DEF := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	D (SM_SPEC, SOURCE_NAME, HEADER);
	if SOURCE_NAME.TY /= DN_ENTRY_ID then
	  D (SM_FIRST, SOURCE_NAME, SOURCE_NAME);
	  D (SM_UNIT_DESC, SOURCE_NAME, UNIT_KIND);
	end if;

	if HEADER /= TREE_VOID then
	  ENTER_REGION (SOURCE_DEF, H, S);
	  H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
				        --WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
	  WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;
	  if UNIT_KIND.TY not in CLASS_UNIT_KIND then						--| LOT 96 (LRM 7.4.4) : NI RENOMMAGE, NI
	    VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);					--| INSTANCE, NI FORMEL
	  end if;
	end if;
	if UNIT_KIND.PT = P and then UNIT_KIND.TY = DN_INSTANTIATION then				--| LOT 101 : INSTANCIATION DE
	  declare										--| SOUS-PROGRAMME (LRM 8.3(16))
	    SAUVE	: constant TREE	:= VIS_UTIL.DESIGNATEUR_MASQUE;
	  begin
	    VIS_UTIL.DESIGNATEUR_MASQUE := D (LX_SYMREP, SOURCE_NAME);
	    WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H, HEADER);
	    VIS_UTIL.DESIGNATEUR_MASQUE := SAUVE;
	  end;
	else
	  WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H, HEADER);
	end if;
	HEADER := D (SM_SPEC, SOURCE_NAME);
				-- IN CASE INSTANTIATION
	if HEADER.TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, HEADER) /= TREE_VOID then
				        -- IT IS AN ENTRY FAMILY
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	else
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  PRIOR_DEF := GET_PRIOR_HOMOGRAPH_DEF (SOURCE_DEF);
	end if;
	if SOURCE_NAME.TY = DN_ENTRY_ID
	  and then ( PRIOR_DEF = TREE_VOID or else D (XD_HEADER, PRIOR_DEF) = TREE_FALSE )
	  and then HOMONYME_FAMILLE (SOURCE_NAME, SOURCE_DEF)
	then
	  ERROR (D (LX_SRCPOS, SOURCE_NAME), "ENTRY FAMILY CANNOT BE OVERLOADED - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	elsif PRIOR_DEF /= TREE_VOID then
	  if D (XD_HEADER, PRIOR_DEF) /= TREE_FALSE then
	    ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DEF FOR SUBPROGRAM NAME - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  end if;
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	elsif LITTERAL_HOMOGRAPHE (SOURCE_NAME, SOURCE_DEF, HEADER) then				--| LOT 107 (LRM 8.3) : FONCTION SANS
	  ERROR (D (LX_SRCPOS, SOURCE_NAME), "HOMOGRAPH OF AN ENUMERATION LITERAL - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);								--| PARAMETRE ET LITTERAL DU MEME TYPE
	else											--| DANS LA MEME REGION (b83004a)
	  VERIFIER_OPERATEUR (SOURCE_NAME, HEADER, UNIT_KIND);				--| LOT 96 (LRM 6.7)
	  CHECK_EQUALITY_OPERATOR (SOURCE_NAME, H);
	end if;
        end;

      when DN_PACKAGE_DECL =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	HEADER	  : TREE := D (AS_HEADER, NODE);
	UNIT_KIND	  : TREE := D (AS_UNIT_KIND, NODE);

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE	:= MAKE_DEF_FOR_ID (SOURCE_NAME, H);
        begin
	D (SM_FIRST, SOURCE_NAME, SOURCE_NAME);
	D (SM_SPEC, SOURCE_NAME, HEADER);
	D (SM_UNIT_DESC, SOURCE_NAME, UNIT_KIND);

	CHECK_UNIQUE_DEF (SOURCE_DEF);
	WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H);
	MAKE_DEF_VISIBLE (SOURCE_DEF);
	if HEADER /= TREE_VOID then
	  ENTER_REGION (SOURCE_DEF, H, S);
	  WALK_HEADER (HEADER, H);
	  LEAVE_REGION (SOURCE_DEF, S);
	end if;
        end;
		    -- FOR A RENAMING DECLARATION FOR AN OBJECT
      when DN_RENAMES_OBJ_DECL =>
        declare
	SOURCE_NAME    : TREE := D (AS_SOURCE_NAME, NODE);
	NAME	     : TREE := D (AS_NAME, NODE);
	TYPE_MARK_NAME : TREE := D (AS_TYPE_MARK_NAME, NODE);

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	BASE_TYPE  : TREE;
	MARQUE	 : TREE;
	TYPESET	 : TYPESET_TYPE;
	NB_ERREURS : INTEGER;
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	MARQUE	     := EVAL_TYPE_MARK (TYPE_MARK_NAME);					--| TASKING E5 : UNE SEULE EVALUATION ; LA SECONDE
	BASE_TYPE	     := GET_BASE_TYPE (MARQUE);						--| TROUVAIT LE PREFIXE DE P.T DEJA RESOLU
	if REQ_UTIL.EST_EN_ATTENTE (MARQUE) then						--| LOT 95 (LRM 7.4.1 ; b74103i)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	TYPE_MARK_NAME := RESOLVE_TYPE_MARK (TYPE_MARK_NAME);
	D (AS_TYPE_MARK_NAME, NODE, TYPE_MARK_NAME);
				-- EVALUATE THE NAME BEING REDEFINED; REQUIRE SAME BASE TYPE
	NB_ERREURS := DI (XD_ERR_COUNT, TREE_ROOT);
	EVAL_EXP_TYPES (NAME, TYPESET);
	if IS_EMPTY (TYPESET) and then DI (XD_ERR_COUNT, TREE_ROOT) = NB_ERREURS then		--| LOT 97 : NOM D'UNE ENTITE QUI N'EST
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED ENTITY IS NOT AN OBJECT");				--| PAS UN OBJET (b85001f)
	end if;
	REQUIRE_TYPE (BASE_TYPE, NAME, TYPESET);
	NAME := RESOLVE_EXP (NAME, TYPESET);
	if not REQ_UTIL.EST_VARIABLE (NAME, CONSTANTE_PERMISE => True) then	--| LOT 97 (LRM 8.5)
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED ENTITY IS NOT AN OBJECT");
	elsif REQ_UTIL.DEPEND_DE_DISCRIMINANT (NAME) then
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED SUBCOMPONENT DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE");
	end if;
				-- IF A CONSTANT (OR IN PARAMETER) IS BEING RENAMED
	if IS_CONSTANT_EXP (NAME) then
				        -- REPLACE VARIABLE_ID WITH CONSTANT_ID
				        -- SM_FIRST ADDED 8-17-91 WBE
	  SOURCE_NAME := MAKE_CONSTANT_ID (LX_SRCPOS => D (LX_SRCPOS, SOURCE_NAME), LX_SYMREP => D (LX_SYMREP, SOURCE_NAME), XD_REGION => D (XD_REGION, SOURCE_NAME));
	  D (SM_FIRST, SOURCE_NAME, SOURCE_NAME);
	  D (AS_SOURCE_NAME, NODE, SOURCE_NAME);
				        -- FIX UP DEF TO POINT TO NEWLY-CREATED CONSTANT_ID
	  D (XD_SOURCE_NAME, SOURCE_DEF, SOURCE_NAME);
	end if;
				-- STORE REMAINING ATTRIBUTES OF SOURCE NAME
	D (SM_INIT_EXP, SOURCE_NAME, NAME);
	DB (SM_RENAMES_OBJ, SOURCE_NAME, True);
	D (SM_OBJ_TYPE, SOURCE_NAME, D (SM_EXP_TYPE, NAME));
				-- CHECK THAT SOURCE NAME IS UNIQUE AND MAKE IT VISIBLE
	CHECK_UNIQUE_DEF (SOURCE_DEF);
        end;

      when DN_RENAMES_EXC_DECL =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	NAME	  : TREE := D (AS_NAME, NODE);

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
        begin

				-- WALK THE REDEFINED EXCEPTION NAME
	NAME := WALK_NAME (DN_EXCEPTION_ID, NAME);
	D (AS_NAME, NODE, NAME);

				-- $$$$ WHAT ABOUT WHEN NAME IS A RENAMED EXCEPTION ?

				-- INSERT REDEFINED NAME IN SOURCE NAME
	if NAME.TY = DN_SELECTED then
	  NAME := D (AS_DESIGNATOR, NAME);
	end if;
	if A_ATTRIBUT (SM_DEFN, NAME) then						--| LOT 95 : RENOMMAGE D'AUTRE CHOSE
	  D (SM_RENAMES_EXC, SOURCE_NAME, D (SM_DEFN, NAME));				--| QU'UNE EXCEPTION (b85008c)
	else
	  ERROR (D (LX_SRCPOS, NODE), "EXCEPTION NAME REQUIRED");
	end if;

				-- ADDED 6/29/90 (OMITTED.  WHY WASN'T IT FOUND BY ACVC?)
				-- CHECK FOR UNIQUE NAMES AND MAKE VISIBLE
	CHECK_UNIQUE_DEF (SOURCE_DEF);
        end;

      when DN_NULL_COMP_DECL =>
        declare
        begin
	null;
        end;

      when  DN_LENGTH_ENUM_REP =>
        declare
	NAME : TREE := D (AS_NAME, NODE);
	EXP  : TREE := D (AS_EXP, NODE);

        begin
	if  NAME.TY = DN_ATTRIBUTE  then								-- IF IT IS A LENGTH CLAUSE
	  REP_CLAU.RESOLVE_LENGTH_REP( NAME, EXP, H );
	  D( AS_EXP, NODE, EXP );

	else											-- IT IS AN ENUMERATION REPRESENTATION CLAUSE
	  REP_CLAU.RESOLVE_ENUM_REP (NAME, EXP, H);
	  D (AS_NAME, NODE, NAME);
	end if;
        end;

      when DN_ADDRESS =>
        declare
	NAME : TREE := D (AS_NAME, NODE);
	EXP  : TREE := D (AS_EXP, NODE);
        begin
	REP_CLAU.RESOLVE_ADDRESS_REP (NAME, EXP, H);
	D (AS_NAME, NODE, NAME);
	D (AS_EXP, NODE, EXP);
        end;

      when DN_RECORD_REP =>
        declare
	NAME	       : TREE := D (AS_NAME, NODE);
	ALIGNMENT_CLAUSE : TREE := D (AS_ALIGNMENT_CLAUSE, NODE);
	COMP_REP_S       : TREE := D (AS_COMP_REP_S, NODE);
        begin
	REP_CLAU.RESOLVE_RECORD_REP (NAME, ALIGNMENT_CLAUSE, COMP_REP_S, H);
	D (AS_NAME, NODE, NAME);
	D (AS_ALIGNMENT_CLAUSE, NODE, ALIGNMENT_CLAUSE);
	D (AS_COMP_REP_S, NODE, COMP_REP_S);
	if D (SM_DEFN, NAME).TY in CLASS_TYPE_NAME and GET_BASE_TYPE (NAME).TY = DN_RECORD then
	  D (SM_REPRESENTATION, GET_BASE_TYPE (NAME), NODE);
	end if;
        end;
		    -- FOR A USE CLAUSE (NOT PART OF A CONTEXT CLAUSE)
      when DN_USE =>
        declare
	NAME_S : TREE := D (AS_NAME_S, NODE);

	NAME_LIST	    : SEQ_TYPE := LIST (NAME_S);
	NAME	    : TREE;
	NAME_DEFN	    : TREE;
	NEW_NAME_LIST : SEQ_TYPE := (TREE_NIL, TREE_NIL);
	PACKAGE_DEF   : TREE;
        begin

				-- FOR EACH USED NAME
	while not IS_EMPTY (NAME_LIST) loop
	  POP (NAME_LIST, NAME);
				        -- EVALUATE AND RESOLVE PACKAGE NAME
	  NAME	      := WALK_NAME (DN_PACKAGE_ID, NAME);
	  NEW_NAME_LIST := APPEND (NEW_NAME_LIST, NAME);
				        -- GET THE PACKAGE ID OF THE ORIGINAL (UNRENAMED) PACKAGE
	  loop
	    if NAME.TY = DN_SELECTED then
	      NAME := D (AS_DESIGNATOR, NAME);
	    end if;
	    NAME_DEFN := D (SM_DEFN, NAME);
	    exit when NAME_DEFN.TY /= DN_PACKAGE_ID or else D (SM_UNIT_DESC, NAME_DEFN).TY /= DN_RENAMES_UNIT;
	    NAME := D (AS_NAME, D (SM_UNIT_DESC, NAME_DEFN));
	  end loop;
				        -- IF IT IS INDEED A PACKAGE ID
	  if NAME_DEFN.TY = DN_PACKAGE_ID then
					      -- GET THE DEF CORRESPONDING TO THE PACKAGE
	    PACKAGE_DEF := GET_DEF_FOR_ID (NAME_DEFN);

					      -- IF IT IS NOT AN ENCLOSING REGION AND NOT USED
	    if DI (XD_LEX_LEVEL, PACKAGE_DEF) <= 0 and then not DB (XD_IS_USED, PACKAGE_DEF) then

						    -- MARK IT USED
	      DB (XD_IS_USED, PACKAGE_DEF, True);

						    -- ADD IT TO LIST OF USED REGIONS
	      SU.USED_PACKAGE_LIST := INSERT (SU.USED_PACKAGE_LIST, PACKAGE_DEF);
	    end if;
	  end if;
	end loop;

				-- REPLACE NAME LIST WITH LIST OF RESOLVED NAMES
	LIST (NAME_S, NEW_NAME_LIST);
        end;

      when DN_PRAGMA =>
        declare
	USED_NAME_ID    : TREE := D (AS_USED_NAME_ID, NODE);
	GENERAL_ASSOC_S : TREE := D (AS_GENERAL_ASSOC_S, NODE);
        begin
	WALK_PRAGMA (USED_NAME_ID, GENERAL_ASSOC_S, H);
        end;

      when DN_SUBPROGRAM_BODY =>
        declare
	SOURCE_NAME  : TREE := D( AS_SOURCE_NAME, NODE );
	FIRST_NAME   : TREE := D( SM_FIRST, SOURCE_NAME );
	BODY_NODE	   : TREE := D( AS_BODY, NODE );
	FIRST_HEADER : TREE := TREE_VOID;
	HEADER	   : TREE := D( AS_HEADER, NODE );

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
	PRIOR_DEF  : TREE;
	MARQUE	 : constant INTEGER := MARQUE_ALLOCATION;			--| DEBUT DES NOEUDS FABRIQUES POUR CE CORPS
        begin
	if SOURCE_NAME.TY = DN_OPERATOR_ID then
	  FORCE_UPPER_CASE (SOURCE_NAME);
	end if;
	SOURCE_DEF := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	D( SM_SPEC, SOURCE_NAME, HEADER);
	D( SM_UNIT_DESC, SOURCE_NAME, TREE_VOID);
	D( XD_BODY, FIRST_NAME, NODE );

	if FIRST_NAME = SOURCE_NAME then
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	  if PRIOR_DEF /= TREE_VOID and then D (XD_SOURCE_NAME, PRIOR_DEF).TY = DN_GENERIC_ID then
	    FIRST_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
	    PRIOR_DEF  := GET_DEF_FOR_ID (FIRST_NAME);
	    D( XD_BODY, FIRST_NAME, NODE );
	  else
	    PRIOR_DEF := SOURCE_DEF;
	  end if;
	else
	  PRIOR_DEF := GET_DEF_FOR_ID (FIRST_NAME);
				        -- LIBRARY UNIT WITH EXISTING SUBPROGRAM SPEC
				        -- $$$$ WORRY ABOUT KILLING PRIOR BODY IN THIS COMPILATION
	  D (XD_REGION_DEF, PRIOR_DEF, H.REGION_DEF);
	end if;

	if SOURCE_DEF /= PRIOR_DEF and then D (SM_SPEC, D (XD_SOURCE_NAME, SOURCE_DEF)) = D (SM_SPEC, D (XD_SOURCE_NAME, PRIOR_DEF)) then
				        -- (SPEC WAS GENERATED IN LIBPHASE; DO NOT REDO IT)
	  null;
	else
	  ENTER_REGION (SOURCE_DEF, H, S);
				        --WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
	  H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
	  if SOURCE_DEF /= PRIOR_DEF and then FIRST_NAME.TY = DN_GENERIC_ID then
					      -- (SPEC IS GENERIC) - $$$$
	    SWITCH_REGION (FIRST_NAME, SOURCE_DEF);
	    WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
	    SWITCH_REGION (FIRST_NAME, PRIOR_DEF);
	  else
	    WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
	  end if;
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;
	end if;

	if FIRST_NAME = SOURCE_NAME then
				        -- (LOOK FOR A SUBPROGRAM DECLARATION)
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  PRIOR_DEF := GET_PRIOR_HOMOGRAPH_DEF (SOURCE_DEF);
	  if PRIOR_DEF /= TREE_VOID then
	    REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	    FIRST_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
	    REQ_UTIL.NOTER_CORPS (FIRST_NAME);							--| LOT 102 : LA DECLARATION A SON
												--| CORPS (VERIFIER_CORPS, LRM 3.9)
	  end if;
	end if;
	if PRIOR_DEF = TREE_VOID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  VERIFIER_OPERATEUR (SOURCE_NAME, HEADER, TREE_VOID);					--| LOT 96 (LRM 6.7)
	  VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);						--| LOT 96 (LRM 7.4.4)
	  CHECK_EQUALITY_OPERATOR (SOURCE_NAME, H);
	else
	  if FIRST_NAME.TY in CLASS_SUBPROG_NAME or FIRST_NAME.TY = DN_GENERIC_ID then
	    FIRST_HEADER := D (SM_SPEC, FIRST_NAME);
	  end if;
	  if FIRST_HEADER.TY /= HEADER.TY then
	    if D (XD_HEADER, PRIOR_DEF) /= TREE_FALSE then
	      ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DEF FOR SUBPROGRAM NAME - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	    end if;
	    MAKE_DEF_IN_ERROR (SOURCE_DEF);
	    FIRST_NAME := SOURCE_NAME;
	  else
	    D (SM_FIRST, SOURCE_NAME, FIRST_NAME);
	  end if;
	end if;

	if FIRST_NAME /= SOURCE_NAME then
				        --D ( XD_BODY, FIRST_NAME, BODY_NODE);
	  D (SM_SPEC, SOURCE_NAME, D (SM_SPEC, FIRST_NAME));
	  CONFORM_PARAMETER_LISTS (D (AS_PARAM_S, D (SM_SPEC, FIRST_NAME)), D (AS_PARAM_S, HEADER),	--| LOT 97 : LE CORPS D'UNE SOUS-UNITE SE
			       VERIFIER_EXPRESSIONS => NODE /= CORPS_DE_SOUS_UNITE);		--| CONFORME A SA SOUCHE, NON A LA
											--| DECLARATION (LRM 10.2 ; ca2011b) :
											--| LA SOUCHE A ETE VERIFIEE

	  REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	  SOURCE_DEF := PRIOR_DEF;
	end if;

	ENTER_BODY (SOURCE_DEF, H, S);
	if FIRST_NAME.TY = DN_GENERIC_ID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF, D (SM_SPEC, FIRST_NAME));
	end if;
	if D (XD_HEADER, SOURCE_DEF).PT /= P then						--| LOT 95 : DEFINITION EN ERREUR (NOM DEJA
	  if HEADER.TY = DN_FUNCTION_SPEC then						--| DECLARE, b33102a) : L'EN-TETE DU CORPS
	    H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, HEADER));
	    H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, HEADER));			--| LOT 99 (LRM 4.3.2)
	  end if;
	elsif D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
	  H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));
	  H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));	--| LOT 99 (LRM 4.3.2)
	end if;
	if H.RETURN_TYPE = TREE_VOID and then HEADER.PT = P and then HEADER.TY = DN_FUNCTION_SPEC then	--| LOT 101 : TYPE DU RESULTAT EN
	  H.RETURN_TYPE := TREE_FALSE;								--| ERREUR (DEJA SIGNALE) : PAS
	end if;										--| D'ERREUR EN CASCADE SUR RETURN
	WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	if FIRST_NAME.TY = DN_GENERIC_ID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	end if;
	LEAVE_BODY (SOURCE_DEF, S);
	if FIRST_NAME.TY = DN_GENERIC_ID and then BODY_NODE.TY /= DN_STUB then
	  D (SM_BODY, FIRST_NAME, NODE);						--| CORPS DU GENERIQUE, A COPIER PAR LES INSTANCIATIONS
	  GEN_SUBS.NOTER_CORPS_GENERIQUE (FIRST_NAME, NODE, MARQUE);
	elsif FIRST_NAME.TY = DN_GENERIC_ID then
	  GEN_SUBS.NOTER_SOUCHE_GENERIQUE (FIRST_NAME);				--| LOT 78
	end if;
        end;

      when DN_PACKAGE_BODY =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	BODY_NODE	  : TREE := D (AS_BODY, NODE);

	FIRST_NAME : TREE;
	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
	MARQUE	 : constant INTEGER := MARQUE_ALLOCATION;			--| DEBUT DES NOEUDS FABRIQUES POUR CE CORPS
        begin
				-- CHECK FOR LIBRARY UNIT WITH EXISTING PACKAGE SPEC
				-- $$$$ WORRY ABOUT KILLING PRIOR BODY IN THIS COMPILATION
	FIRST_NAME := D (SM_FIRST, SOURCE_NAME);
	if FIRST_NAME /= SOURCE_NAME then
	  SOURCE_DEF := GET_DEF_FOR_ID (D (SM_FIRST, SOURCE_NAME));
	  D (XD_REGION_DEF, SOURCE_DEF, H.REGION_DEF);
	end if;

	SOURCE_DEF := GET_DEF_IN_REGION (SOURCE_NAME, H);
	if SOURCE_DEF = TREE_VOID then
	  ERROR (D (LX_SRCPOS, NODE), "NO SPECIFICATION FOUND FOR PACKAGE - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  SOURCE_DEF := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	  D (SM_SPEC, SOURCE_NAME, TREE_VOID);
				        -- AVOID CRASH
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	else
	  FIRST_NAME := D (XD_SOURCE_NAME, SOURCE_DEF);
	  if FIRST_NAME.TY /= DN_PACKAGE_ID and then (FIRST_NAME.TY /= DN_GENERIC_ID or else D (SM_SPEC, FIRST_NAME).TY /= DN_PACKAGE_SPEC) then
	    ERROR (D (LX_SRCPOS, NODE), "DUPLICATE NAME FOR PACKAGE - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	    SOURCE_DEF := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	    MAKE_DEF_IN_ERROR (SOURCE_DEF);
	    FIRST_NAME := SOURCE_NAME;
	  elsif D (XD_BODY, FIRST_NAME) /= TREE_VOID then
	    ERROR (D (LX_SRCPOS, NODE), "DUPLICATE BODY FOR PACKAGE - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  end if;
	end if;

	D (SM_FIRST, SOURCE_NAME, FIRST_NAME);
	D (SM_SPEC, SOURCE_NAME, D (SM_SPEC, FIRST_NAME));
	D (SM_UNIT_DESC, SOURCE_NAME, TREE_VOID);
	D (XD_REGION, SOURCE_NAME, D (XD_REGION, FIRST_NAME));
	if BODY_NODE.TY = DN_STUB then
	  if FIRST_NAME.TY = DN_GENERIC_ID then
	    GEN_SUBS.NOTER_SOUCHE_GENERIQUE (FIRST_NAME);				--| LOT 78 : CORPS FACULTATIF DECLARE
	  end if;
				        -- D ( XD_STUB, SOURCE_NAME, SOURCE_NAME);
				        -- D ( XD_STUB, FIRST_NAME, SOURCE_NAME);
	else
				        -- D ( XD_BODY, FIRST_NAME, NODE);
				        -- D ( XD_BODY, SOURCE_NAME, NODE);
				        -- D ( XD_STUB, SOURCE_NAME, D ( XD_STUB, FIRST_NAME));
	  ENTER_BODY (SOURCE_DEF, H, S);
				        -- SCAN SPEC FOR USE CLAUSES
	  declare
	    SPEC : TREE := D (SM_SPEC, SOURCE_NAME);
	  begin
	    if SPEC /= TREE_VOID and then A_ATTRIBUT (AS_DECL_S1, SPEC) then		--| LOT 95 : CORPS D'UN AUTRE GENRE (ba1020c)
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S1, SPEC), H);
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S2, SPEC), H);
	    end if;
	  end;
	  WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	  if D (SM_SPEC, SOURCE_NAME).PT = P and then A_ATTRIBUT (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)) then	--| LOT 100 : INCOMPLETS DE LA
	    REQ_UTIL.VERIFIER_INCOMPLETS (D (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)), NODE);		--| PARTIE PRIVEE (LRM 3.8.1)
	    if BODY_NODE.PT = P and then BODY_NODE.TY = DN_BLOCK_BODY then				--| LOT 102 : CORPS DES
	      REQ_UTIL.VERIFIER_CORPS (D (AS_DECL_S1, D (SM_SPEC, SOURCE_NAME)), D (AS_ITEM_S, BODY_NODE), FIN_DU_PAQUETAGE (NODE, BODY_NODE));	--| DECLARATIONS DE
	      REQ_UTIL.VERIFIER_CORPS (D (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)), D (AS_ITEM_S, BODY_NODE), FIN_DU_PAQUETAGE (NODE, BODY_NODE));	--| LA SPECIFICATION (LRM 7.3)
	    end if;
	  end if;
	  LEAVE_BODY (SOURCE_DEF, S);
	  if FIRST_NAME.TY = DN_GENERIC_ID then
	    D (SM_BODY, FIRST_NAME, NODE);						--| CORPS DU GENERIQUE, A COPIER PAR LES INSTANCIATIONS
	    GEN_SUBS.NOTER_CORPS_GENERIQUE (FIRST_NAME, NODE, MARQUE);
	  end if;
	end if;
        end;

      when DN_TASK_BODY =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	BODY_NODE	  : TREE := D (AS_BODY, NODE);

	H : H_TYPE := WALK.H;
	S : S_TYPE;

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	PRIOR_DEF  : TREE;
	PRIOR_NAME : TREE;
	TASK_TYPE  : TREE := TREE_VOID;
        begin

	PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	if PRIOR_DEF /= TREE_VOID then
	  TASK_TYPE := GET_BASE_TYPE (D (XD_SOURCE_NAME, PRIOR_DEF));
	end if;

	D (SM_TYPE_SPEC, SOURCE_NAME, TASK_TYPE);
	D (SM_BODY, SOURCE_NAME, BODY_NODE);
	if TASK_TYPE.TY /= DN_TASK_SPEC then
	  ERROR (D (LX_SRCPOS, NODE), "NO TASK [TYPE] DECLARATION");
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	  PRIOR_NAME := SOURCE_NAME;
	  TASK_TYPE  := TREE_VOID;
	else
	  REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	  PRIOR_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
	  D (SM_FIRST, SOURCE_NAME, PRIOR_NAME);
	  if D (XD_BODY, TASK_TYPE) /= TREE_VOID or else (D (XD_STUB, TASK_TYPE) /= TREE_VOID and then BODY_NODE.TY = DN_STUB) then
	    ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE BODY OR STUB DECLARATION");
	    TASK_TYPE := TREE_VOID;
	  else
	    SOURCE_DEF := PRIOR_DEF;
					      --D ( SM_BODY, TASK_TYPE, BODY_NODE);
	  end if;
	end if;

	if BODY_NODE.TY /= DN_STUB then
	  if TASK_TYPE /= TREE_VOID then
	    null;
					      -- D ( XD_BODY, TASK_TYPE, BODY_NODE);
	  end if;
	else
	  if TASK_TYPE /= TREE_VOID then
	    null;
					      -- D ( XD_STUB, TASK_TYPE, SOURCE_NAME);
	  end if;
	end if;

	ENTER_BODY (SOURCE_DEF, H, S);
	WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	LEAVE_BODY (SOURCE_DEF, S);
        end;

    end case;

  end WALK;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	      PROCEDURE WALK_SOURCE_NAME_S
  procedure WALK_SOURCE_NAME_S (SOURCE_NAME_S : TREE; H : H_TYPE) is
    SOURCE_NAME_LIST : SEQ_TYPE := LIST (SOURCE_NAME_S);
    SOURCE_NAME	 : TREE;
    DUMMY_DEF	 : TREE;
  begin
    while not IS_EMPTY (SOURCE_NAME_LIST) loop
      POP (SOURCE_NAME_LIST, SOURCE_NAME);
      DUMMY_DEF := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
    end loop;
  end WALK_SOURCE_NAME_S;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	      PROCEDURE ENTER_REGION
  procedure ENTER_REGION (DEF : TREE; H : in out H_TYPE; S : out S_TYPE) is
  begin
--    S.SB	       := SB;
    S.SU	       := SU;
    H.REGION_DEF := DEF;
    H.LEX_LEVEL  := H.LEX_LEVEL + 1;
    DI (XD_LEX_LEVEL, DEF, H.LEX_LEVEL);
    H.IS_IN_SPEC	     := True;
    H.IS_IN_BODY	     := False;
    H.RETURN_TYPE	     := TREE_VOID;
    H.RETURN_SUBTYPE	     := TREE_VOID;							--| LOT 99
    SU.USED_PACKAGE_LIST := (TREE_NIL, TREE_NIL);
  end ENTER_REGION;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	      PROCEDURE LEAVE_REGION
  procedure LEAVE_REGION (DEF : TREE; S : S_TYPE) is
    PACKAGE_DEF : TREE;
  begin
    DI (XD_LEX_LEVEL, DEF, 0);
    while not IS_EMPTY (SU.USED_PACKAGE_LIST) loop
      POP (SU.USED_PACKAGE_LIST, PACKAGE_DEF);
      DB (XD_IS_USED, PACKAGE_DEF, False);
    end loop;
--    SB :=	S.SB;
    SU := S.SU;
  end LEAVE_REGION;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	      PROCEDURE ENTER_BODY
  procedure ENTER_BODY (DEF : TREE; H : in out H_TYPE; S : out S_TYPE) is
  begin
    ENTER_REGION (DEF, H, S);
    H.IS_IN_SPEC := False;
    H.IS_IN_BODY := True;
    if D (XD_SOURCE_NAME, DEF).TY = DN_GENERIC_ID and then D (XD_HEADER, DEF) /= TREE_FALSE then
      MAKE_DEF_VISIBLE (DEF, D (SM_SPEC, D (XD_SOURCE_NAME, DEF)));
    end if;
  end ENTER_BODY;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	      PROCEDURE LEAVE_BODY
  procedure LEAVE_BODY (DEF : TREE; S : S_TYPE) is
  begin
    LEAVE_REGION (DEF, S);
    if D (XD_SOURCE_NAME, DEF).TY = DN_GENERIC_ID and then D (XD_HEADER, DEF) /= TREE_FALSE then
      MAKE_DEF_VISIBLE (DEF);
    end if;
  end LEAVE_BODY;

  procedure FINISH_VARIABLE_DECL (NODE : TREE; H : H_TYPE) is
    SOURCE_NAME_S : TREE := D (AS_SOURCE_NAME_S, NODE);
    EXP	        : TREE := D (AS_EXP, NODE);
    TYPE_DEF      : TREE := D (AS_TYPE_DEF, NODE);

    TYPE_SPEC : TREE;
    TYPESET   : TYPESET_TYPE;
  begin
    TYPE_SPEC := EVAL_SUBTYPE_INDICATION (TYPE_DEF);
    RESOLVE_SUBTYPE_INDICATION (TYPE_DEF, TYPE_SPEC);
    D (AS_TYPE_DEF, NODE, TYPE_DEF);

    if EXP /= TREE_VOID then
      if not IS_NONLIMITED_TYPE (TYPE_SPEC) then
        ERROR (D (LX_SRCPOS, TYPE_DEF), "INITIAL VALUE FOR LIMITED TYPE");
        TYPE_SPEC := TREE_VOID;
      end if;

      EVAL_EXP_TYPES (EXP, TYPESET);
      REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
      EXP := RESOLVE_EXP (EXP, TYPESET);
    end if;

    INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);
  end FINISH_VARIABLE_DECL;

  function WALK_EXP_MUST_BE_NAME (NAME : TREE) return TREE is
    NAME_KIND : NODE_NAME := NAME.TY;
    DEFSET    : DEFSET_TYPE;
  begin
    if NAME_KIND = DN_USED_OBJECT_ID or NAME_KIND = DN_SELECTED then
      FIND_VISIBILITY (NAME, DEFSET);
      REQUIRE_UNIQUE_DEF (NAME, DEFSET);
      return RESOLVE_NAME (NAME, GET_THE_ID (DEFSET));
    else
      ERROR (D (LX_SRCPOS, NAME), "NAME REQUIRED");
      return WALK_ERRONEOUS_EXP (NAME);
    end if;
  end WALK_EXP_MUST_BE_NAME;

  function WALK_NAME (ID_KIND : NODE_NAME; NAME : TREE) return TREE is
    NEW_NAME  : constant TREE := WALK_EXP_MUST_BE_NAME (NAME);
    NAME_DEFN : TREE	:= GET_NAME_DEFN (NEW_NAME);
  begin

    if NAME_DEFN = TREE_VOID or else NAME_DEFN.TY = ID_KIND then
      null;
    elsif ID_KIND = DN_PACKAGE_ID and then NAME_DEFN.TY = DN_GENERIC_ID and then D (SM_SPEC, NAME_DEFN).TY = DN_PACKAGE_SPEC and then DI (XD_LEX_LEVEL, GET_DEF_FOR_ID (NAME_DEFN)) > 0 then
      null;
    else
      ERROR (D (LX_SRCPOS, NAME), "NAME MUST BE " & NODE_IMAGE (ID_KIND));
		    -- ADDED WBE 9/21/90
		    -- CLEAR DEFN IF WRONG KIND
      if NEW_NAME.TY = DN_SELECTED then
        D (SM_DEFN, D (AS_DESIGNATOR, NEW_NAME), TREE_VOID);
      else
        D (SM_DEFN, NEW_NAME, TREE_VOID);
      end if;
    end if;

    return NEW_NAME;
  end WALK_NAME;

  function WALK_TYPE_MARK (NAME : TREE) return TREE is
    NEW_NAME  : constant TREE := WALK_EXP_MUST_BE_NAME (NAME);
    NAME_DEFN : TREE	:= GET_NAME_DEFN (NEW_NAME);
  begin

    if NAME_DEFN.TY not in CLASS_TYPE_NAME and then NAME_DEFN /= TREE_VOID then
      ERROR (D (LX_SRCPOS, NAME), "TYPE MARK REQUIRED");
    end if;

    return NEW_NAME;
  end WALK_TYPE_MARK;

  procedure WALK_DISCRETE_CHOICE_S (CHOICE_S : TREE; TYPE_SPEC : TREE) is
    CHOICE_LIST : SEQ_TYPE := LIST (CHOICE_S);
    CHOICE      : TREE;

    NEW_CHOICE_LIST : SEQ_TYPE := (TREE_NIL, TREE_NIL);
    EXP		: TREE;
    TYPESET	: TYPESET_TYPE;
    IS_SUBTYPE	: Boolean;
  begin
    while not IS_EMPTY (CHOICE_LIST) loop
      POP (CHOICE_LIST, CHOICE);

      case CLASS_CHOICE'(CHOICE.TY) is
        when DN_CHOICE_EXP =>
	EXP := D (AS_EXP, CHOICE);
	EVAL_EXP_SUBTYPE_TYPES (EXP, TYPESET, IS_SUBTYPE);
	REQUIRE_TYPE (TYPE_SPEC, EXP, TYPESET);
	if not IS_SUBTYPE then
	  EXP := RESOLVE_EXP (EXP, GET_THE_TYPE (TYPESET));
	  D (AS_EXP, CHOICE, EXP);
	  if not IS_EMPTY (TYPESET) and then not CHK_STAT.EST_STATIQUE (EXP) then			--| LOT 98 (LRM 3.7.3, 5.4)
	    ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	  end if;
	else
	  EXP    := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	  CHOICE := MAKE_CHOICE_RANGE (LX_SRCPOS => D (LX_SRCPOS, CHOICE), AS_DISCRETE_RANGE => EXP);
	  if not IS_EMPTY (TYPESET) and then not CHK_STAT.INTERVALLE_STATIQUE (EXP) then		--| LOT 98
	    ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	  end if;
	end if;
        when DN_CHOICE_RANGE =>
	EXP := D (AS_DISCRETE_RANGE, CHOICE);
	EVAL_DISCRETE_RANGE (EXP, TYPESET);
	REQUIRE_TYPE (TYPE_SPEC, EXP, TYPESET);
	EXP := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	D (AS_DISCRETE_RANGE, CHOICE, EXP);
	if not IS_EMPTY (TYPESET) and then not CHK_STAT.INTERVALLE_STATIQUE (EXP) then		--| LOT 98 (LRM 3.7.3, 5.4)
	  ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	end if;

        when DN_CHOICE_OTHERS =>
	null;
      end case;

      NEW_CHOICE_LIST := APPEND (NEW_CHOICE_LIST, CHOICE);
    end loop;
    LIST (CHOICE_S, NEW_CHOICE_LIST);
  end WALK_DISCRETE_CHOICE_S;


			-----------
  procedure		WALK_ITEM_S		( ITEM_S :TREE; H :H_TYPE )
  is			-----------

    ITEM_LIST	: SEQ_TYPE	:= LIST (ITEM_S);
    ITEM		: TREE;

  begin
    while  not IS_EMPTY( ITEM_LIST )  loop
      POP( ITEM_LIST, ITEM );
      WALK( ITEM, H );
    end loop;

  end	WALK_ITEM_S;
	-----------


end	NOD_WALK;
	--------
