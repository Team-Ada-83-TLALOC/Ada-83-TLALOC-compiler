------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)

					--------
package body				REQ_UTIL
is					--------
  use SET_UTIL;
  use DEF_UTIL;

  FORMELS_MARQUES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 99 : SPECS DE FORMELS MARQUES (LRM 12.3.2)
  ACTUELS_EN_ATTENTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TRIPLETS (SPEC DU FORMEL, ACTUEL, SON TYPE)

  PROFONDEUR_NONLIMITED	: NATURAL	:= 0;						--| LOT 95 : TYPES CIRCULAIRES (b33001a)
  PROFONDEUR_ATTENTE	: NATURAL	:= 0;						--| LOT 95 : EST_EN_ATTENTE
  DIFFEREES		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 102 : COUPLES (CONSTANTE DIFFEREE,
											--| DEFINITION DE SA MARQUE)
  type TABLE_FORCES	is array (0 .. 1020) of SEQ_TYPE;					--| LOT 106 : TYPES (DE BASE, VUE COMPLETE)
  FORCES		: TABLE_FORCES	:= (others => (TREE_NIL, TREE_NIL));			--| DEJA FORCES (LRM 13.1), RANGES PAR
  PROFONDEUR_FORCAGE	: NATURAL	:= 0;						--| PAGE ET LIGNE DU NOEUD
  TAILLES_NOTEES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 106 : COUPLES (TYPE, SIZE) DES
											--| DERIVES D'UN PRIVE (PAS DE CD_IMPL_SIZE)
  AVEC_CORPS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 102 : DECLARATIONS DE SOUS-PROGRAMME
											--| DONT LE CORPS A ETE VU (PAS D'ATTRIBUT
											--| AJOUTE A L'ARBRE : LES COPIES
											--| GENERIQUES LE SUIVRAIENT)

				--------
  package body			REQ_GENE
  is				--------

			-----------
    procedure		REQ_DEF_XXX	( EXP :TREE; DEFSET :in out DEFSET_TYPE )
    is			-----------
	      -- REMOVE FROM DEFSET THOSE INTERPRETATIONS FOR WHICH IS_XXX FALSE

		-----------
      function	REQUIRE_XXX	( DEFSET :DEFSET_TYPE )	return DEFSET_TYPE
      is		-----------

        SET_TAIL : DEFSET_TYPE;
        SET_HEAD : DEFINTERP_TYPE;
        NEW_TAIL : DEFSET_TYPE;

      begin
        SET_TAIL := DEFSET;
        POP (SET_TAIL, SET_HEAD);
        if IS_EMPTY (SET_TAIL) then
	NEW_TAIL := SET_TAIL;
        else
	NEW_TAIL := REQUIRE_XXX (SET_TAIL);
        end if;
        if IS_XXX (GET_DEF (SET_HEAD)) then
	if NEW_TAIL = SET_TAIL then
	  return DEFSET;
	else
	  NEW_TAIL := INSERT (NEW_TAIL, SET_HEAD);
	  return NEW_TAIL;
	end if;
        else
	return NEW_TAIL;
        end if;

      end	REQUIRE_XXX;
	-----------

    begin
      if IS_EMPTY (DEFSET) then
        return;
      end if;
      DEFSET := REQUIRE_XXX (DEFSET);
      if IS_EMPTY (DEFSET) then
        ERROR (D (LX_SRCPOS, EXP), MESSAGE);
      end if;

    end	REQ_DEF_XXX;
	-----------

			------------
    procedure		REQ_TYPE_XXX	( EXP :TREE; TYPESET :in out TYPESET_TYPE )			--| ENLÈVE DE TYPESET LES INTERPRETATIONS QUI ONT IS_XXX FAUSSE
    is			------------

		-----------
      function	REQUIRE_XXX	( TYPESET :TYPESET_TYPE )	return TYPESET_TYPE
      is		-----------

        SET_TAIL : TYPESET_TYPE;
        SET_HEAD : TYPEINTERP_TYPE;
        NEW_TAIL : TYPESET_TYPE;

      begin
        SET_TAIL := TYPESET;
        POP (SET_TAIL, SET_HEAD);
        if IS_EMPTY (SET_TAIL) then
	NEW_TAIL := SET_TAIL;
        else
	NEW_TAIL := REQUIRE_XXX (SET_TAIL);
        end if;
        if IS_XXX (GET_TYPE (SET_HEAD)) then
	if NEW_TAIL = SET_TAIL then
	  return TYPESET;
	else
	  NEW_TAIL := INSERT (NEW_TAIL, SET_HEAD);
	  return NEW_TAIL;
	end if;
        else
	return NEW_TAIL;
        end if;

      end	REQUIRE_XXX;
	-----------

    begin
      if IS_EMPTY (TYPESET) then
        return;
      end if;
      TYPESET := REQUIRE_XXX (TYPESET);
      if IS_EMPTY (TYPESET) then
        ERROR (D (LX_SRCPOS, EXP), MESSAGE);
      end if;

    end	REQ_TYPE_XXX;
	------------

  end	REQ_GENE;
	--------

		---------------
  function	GET_BASE_STRUCT	( TYPE_SPEC :TREE )		return TREE
  is		---------------

    BASE_STRUCT : TREE;
    BASE_ID     : TREE;
    BASE_REGION : TREE;
  begin

	      -- AS A FIRST APPROXIMATION, BASE STRUCTURE IS THE BASE TYPE
    BASE_STRUCT := GET_BASE_TYPE (TYPE_SPEC);

	      -- IF IT'S A POSSIBLE FULL TYPE FOR A PRIVATE TYPE
    if BASE_STRUCT.TY in CLASS_DERIVABLE_SPEC or else BASE_STRUCT.TY = DN_INCOMPLETE then

		    -- GET THE IDENTIFIER ASSOCIATED WITH THE TYPE DECLARATION
      BASE_ID := D (XD_SOURCE_NAME, BASE_STRUCT);

		    -- IF IT'S AN [L_]PRIVATE_TYPE_ID
		    -- AND WE'RE NOT ALREADY LOOKING AT THE PRIVATE SPEC
		    -- (NOTE: FULL TYPE SPEC COULD BE A DIFFERENT PRIVATE)
      if BASE_ID.TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID and then D (SM_TYPE_SPEC, BASE_ID) /= BASE_STRUCT then

			  -- IF IT WAS NOT DEFINED IN AN ENCLOSING PACKAGE
			  -- (NOTE: LX_SYMREP(BASE_REGION) --> NOT ENCLOSING)
        BASE_REGION := D (XD_REGION, BASE_ID);
        if (BASE_REGION.TY /= DN_PACKAGE_ID and then (BASE_REGION.TY /= DN_GENERIC_ID or else D (SM_SPEC, BASE_REGION).TY /= DN_PACKAGE_SPEC)) or else D (LX_SYMREP, BASE_REGION).TY /= DN_SYMBOL_REP
         or else DI (XD_LEX_LEVEL, GET_DEF_FOR_ID (BASE_REGION)) <= 0
        then

				-- THE STRUCTURE IS THE PRIVATE NODE
	BASE_STRUCT := D (SM_TYPE_SPEC, BASE_ID);
        end if;
      end if;
    end if;

	      -- RETURN THE BASE STRUCTURE
    return BASE_STRUCT;

  end GET_BASE_STRUCT;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function GET_ANCESTOR_TYPE (TYPE_SPEC : TREE) return TREE is
    TYPE_STRUCT : TREE := GET_BASE_STRUCT (TYPE_SPEC);
  begin
    while TYPE_STRUCT.TY in CLASS_DERIVABLE_SPEC and then D (SM_DERIVED, TYPE_STRUCT) /= TREE_VOID loop
      TYPE_STRUCT := GET_BASE_STRUCT (D (SM_DERIVED, TYPE_STRUCT));
    end loop;
    return GET_BASE_TYPE (TYPE_STRUCT);
  end GET_ANCESTOR_TYPE;

  function IS_MEMBER_OF_UNSPECIFIED (SPEC_TYPE : TREE; UNSPEC_TYPE : TREE) return Boolean is
    UNSPEC_KIND : NODE_NAME := UNSPEC_TYPE.TY;
    SPEC_STRUCT : TREE;
    SPEC_KIND   : NODE_NAME;
  begin
    if UNSPEC_KIND not in CLASS_UNSPECIFIED_TYPE then
      return False;
    end if;

    SPEC_STRUCT := GET_BASE_STRUCT (SPEC_TYPE);
    SPEC_KIND   := SPEC_STRUCT.TY;
    case CLASS_UNSPECIFIED_TYPE'(UNSPEC_KIND) is
      when DN_ANY_ACCESS =>
        return SPEC_KIND = DN_ACCESS or SPEC_KIND = DN_ANY_ACCESS_OF;
      when DN_ANY_ACCESS_OF =>
        if SPEC_KIND = DN_ANY_ACCESS_OF then
	return D (XD_ITEM, UNSPEC_TYPE) = D (XD_ITEM, SPEC_TYPE);
        elsif SPEC_KIND = DN_ACCESS then
	return D (XD_ITEM, UNSPEC_TYPE) = GET_BASE_TYPE (D (SM_DESIG_TYPE, SPEC_STRUCT));
        else
				-- (FALSE IF SPEC_TYPE IS ACCESS)
	return False;
        end if;
      when DN_ANY_COMPOSITE =>
        return IS_NONLIMITED_COMPOSITE_TYPE (SPEC_TYPE);
      when DN_ANY_STRING =>
        return IS_STRING_TYPE (SPEC_TYPE);
      when DN_ANY_INTEGER =>
        return SPEC_KIND = DN_INTEGER or SPEC_KIND = DN_UNIVERSAL_INTEGER;
      when DN_ANY_REAL =>
        return SPEC_KIND = DN_FLOAT or SPEC_KIND = DN_FIXED or SPEC_KIND = DN_UNIVERSAL_REAL;

    end case;
  end IS_MEMBER_OF_UNSPECIFIED;

  function IS_NONLIMITED_COMPOSITE_TYPE (TYPE_SPEC : TREE) return Boolean is
    TYPE_KIND : NODE_NAME;
  begin
    TYPE_KIND := GET_BASE_STRUCT (TYPE_SPEC).TY;
    if TYPE_KIND = DN_ANY_STRING then
      return True;
    elsif TYPE_KIND = DN_ARRAY or else TYPE_KIND = DN_RECORD then
      return IS_NONLIMITED_TYPE (TYPE_SPEC);
    else
      return False;
    end if;
  end IS_NONLIMITED_COMPOSITE_TYPE;

  function IS_STRING_TYPE (TYPE_SPEC : TREE) return Boolean is
    TYPE_STRUCT : TREE := GET_BASE_STRUCT (TYPE_SPEC);
  begin
    if TYPE_STRUCT.TY = DN_ANY_STRING then
      return True;
    elsif TYPE_STRUCT.TY = DN_ARRAY and then IS_EMPTY (TAIL (LIST (D (SM_INDEX_S, TYPE_STRUCT)))) then
      return IS_CHARACTER_TYPE (GET_BASE_TYPE (D (SM_COMP_TYPE, TYPE_STRUCT)));
    else
      return False;
    end if;
  end IS_STRING_TYPE;

  function IS_CHARACTER_TYPE (TYPE_SPEC : TREE) return Boolean is
    TYPE_STRUCT : TREE := GET_BASE_STRUCT (TYPE_SPEC);
    ENUM_LIST   : SEQ_TYPE;
    ENUM_ID     : TREE;
  begin
    if TYPE_STRUCT.TY /= DN_ENUMERATION then
      return False;
    end if;

	      -- $$$$ NEED A FASTER TEST FOR TYPE DERIV FROM PREDEF CHARACTER
    ENUM_LIST := LIST (D (SM_LITERAL_S, TYPE_SPEC));
    while not IS_EMPTY (ENUM_LIST) loop
      POP (ENUM_LIST, ENUM_ID);
      if ENUM_ID.TY = DN_CHARACTER_ID then
        return True;
      end if;
    end loop;

    return False;
  end IS_CHARACTER_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure REQUIRE_SAME_TYPES (EXP_1 : TREE; TYPESET_1 : TYPESET_TYPE; EXP_2 : TREE; TYPESET_2 : TYPESET_TYPE; TYPESET_OUT : out TYPESET_TYPE) is
    TYPESET_1_WORK : TYPESET_TYPE := TYPESET_1;
    TYPEINTERP_1   : TYPEINTERP_TYPE;
    TYPE_SPEC_1    : TREE;
    TYPESET_2_WORK : TYPESET_TYPE;
    TYPEINTERP_2   : TYPEINTERP_TYPE;
    TYPE_SPEC_2    : TREE;
    NEW_TYPESET    : TYPESET_TYPE := EMPTY_TYPESET;

  begin -- REQUIRE_SAME_TYPES
    if IS_EMPTY (TYPESET_1) or else IS_EMPTY (TYPESET_2) then
      TYPESET_OUT := EMPTY_TYPESET;
      return;
    end if;

    while not IS_EMPTY (TYPESET_1_WORK) loop
      POP (TYPESET_1_WORK, TYPEINTERP_1);
      TYPE_SPEC_1	 := GET_TYPE (TYPEINTERP_1);
      TYPESET_2_WORK := TYPESET_2;
      while not IS_EMPTY (TYPESET_2_WORK) loop
        POP (TYPESET_2_WORK, TYPEINTERP_2);
        TYPE_SPEC_2 := GET_TYPE (TYPEINTERP_2);
        if TYPE_SPEC_1 = TYPE_SPEC_2 or else IS_MEMBER_OF_UNSPECIFIED (TYPE_SPEC_1, TYPE_SPEC_2) then
	ADD_EXTRAINFO (TYPEINTERP_1, TYPEINTERP_2);
	ADD_TO_TYPESET (NEW_TYPESET, TYPEINTERP_1);
        elsif IS_MEMBER_OF_UNSPECIFIED (TYPE_SPEC_2, TYPE_SPEC_1) then
	ADD_EXTRAINFO (TYPEINTERP_2, TYPEINTERP_1);
	ADD_TO_TYPESET (NEW_TYPESET, TYPEINTERP_2);
        end if;
      end loop;
    end loop;

    if IS_EMPTY (NEW_TYPESET) then
      ERROR (D (LX_SRCPOS, EXP_1), "EXPRESSIONS MUST BE OF THE SAME TYPE");
    end if;
    TYPESET_OUT := NEW_TYPESET;
  end REQUIRE_SAME_TYPES;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure REQUIRE_TYPE (TYPE_SPEC : TREE; EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    TYPE_STRUCT : TREE;
    TYPEINTERP  : TYPEINTERP_TYPE;
    TYPE_NODE   : TREE;
    TYPE_KIND   : NODE_NAME;
    NEW_TYPESET : TYPESET_TYPE := EMPTY_TYPESET;
  begin
    if IS_EMPTY (TYPESET) then
      return;
    end if;

    while not IS_EMPTY (TYPESET) loop
      POP (TYPESET, TYPEINTERP);
      TYPE_NODE := GET_TYPE (TYPEINTERP);
      if TYPE_NODE = TYPE_SPEC then
        ADD_TO_TYPESET (NEW_TYPESET, TYPEINTERP);
      else
        TYPE_KIND := TYPE_NODE.TY;
        if TYPE_KIND in CLASS_UNSPECIFIED_TYPE then
	TYPE_STRUCT := GET_BASE_STRUCT (TYPE_SPEC);
	case CLASS_UNSPECIFIED_TYPE'(TYPE_KIND) is
	  when DN_ANY_ACCESS =>
	    if TYPE_STRUCT.TY = DN_ACCESS then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	  when DN_ANY_COMPOSITE =>
	    if IS_NONLIMITED_COMPOSITE_TYPE (TYPE_SPEC) then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	  when DN_ANY_STRING =>
	    if IS_STRING_TYPE (TYPE_SPEC) then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	  when DN_ANY_ACCESS_OF =>
	    if TYPE_STRUCT.TY = DN_ACCESS and then GET_BASE_TYPE (D (SM_DESIG_TYPE, TYPE_STRUCT)) = GET_BASE_TYPE (D (XD_ITEM, TYPE_NODE)) then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	  when DN_ANY_INTEGER =>
	    if IS_INTEGER_TYPE (TYPE_SPEC) then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	  when DN_ANY_REAL =>
	    if IS_REAL_TYPE (TYPE_SPEC) then
	      ADD_TO_TYPESET (NEW_TYPESET, TYPE_SPEC, GET_EXTRAINFO (TYPEINTERP));
	    end if;
	end case;
        end if;
      end if;
    end loop;

    TYPESET := NEW_TYPESET;
    if IS_EMPTY (TYPESET) then
      ERROR (D (LX_SRCPOS, EXP), "EXP NOT OF REQUIRED TYPE");
    end if;
  end REQUIRE_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --| LOT 95 (LRM 7.4.1) : TYPE PRIVE DONT LA DECLARATION COMPLETE N'EST PAS ENCORE FAITE, SOUS-TYPE
      --| D'UN TEL TYPE, OU COMPOSITE QUI EN A UN SOUS-COMPOSANT.  UN TYPE PRIVE FORMEL N'EST JAMAIS
      --| COMPLETE : IL N'EST PAS EN ATTENTE.  APRES LA DECLARATION COMPLETE, SM_TYPE_SPEC DU NOEUD
      --| PRIVE DESIGNE LE TYPE COMPLET (NOD_WALK, DN_TYPE_DECL).
  function EST_EN_ATTENTE_1 (ITEM : TREE) return BOOLEAN;

  function EST_EN_ATTENTE (ITEM : TREE) return BOOLEAN is
    RESULTAT	: BOOLEAN;
  begin
    if PROFONDEUR_ATTENTE > 100 then
      return FALSE;
    end if;
    PROFONDEUR_ATTENTE := PROFONDEUR_ATTENTE + 1;
    RESULTAT := EST_EN_ATTENTE_1 (ITEM);
    PROFONDEUR_ATTENTE := PROFONDEUR_ATTENTE - 1;
    return RESULTAT;
  end EST_EN_ATTENTE;

  function EST_EN_ATTENTE_1 (ITEM : TREE) return BOOLEAN is
    T	: TREE	:= ITEM;

    function EST_FORMEL (ID : TREE) return BOOLEAN is
      REGION	: TREE;
      ITEMS	: SEQ_TYPE;
      X	: TREE;
    begin
      if ID.PT /= P or else not A_ATTRIBUT (XD_REGION, ID) then
        return FALSE;
      end if;
      REGION := D (XD_REGION, ID);
      if REGION.PT /= P or else REGION.TY /= DN_GENERIC_ID or else D (SM_GENERIC_PARAM_S, REGION) = TREE_VOID then
        return FALSE;
      end if;
      ITEMS := LIST (D (SM_GENERIC_PARAM_S, REGION));
      while not IS_EMPTY (ITEMS) loop
        POP (ITEMS, X);
        if X.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, X) = ID then
	return TRUE;
        end if;
      end loop;
      return FALSE;
    end EST_FORMEL;

    function COMP_LIST_EN_ATTENTE (COMP_LIST : TREE) return BOOLEAN is		--| DN_COMP_LIST : AS_DECL_S, AS_VARIANT_PART
      DECL_LIST	: SEQ_TYPE;
      DECL	: TREE;
      VARIANT_PART	: TREE;
      VARIANT_LIST	: SEQ_TYPE;
      VARIANT	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return FALSE;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        DECL_LIST := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (DECL_LIST) loop
	POP (DECL_LIST, DECL);
	if DECL.TY = DN_VARIABLE_DECL
	  and then EST_EN_ATTENTE (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))))
	then
	  return TRUE;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANT_LIST := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANT_LIST) loop
	POP (VARIANT_LIST, VARIANT);
	if VARIANT.TY = DN_VARIANT and then COMP_LIST_EN_ATTENTE (D (AS_COMP_LIST, VARIANT)) then
	  return TRUE;
	end if;
        end loop;
      end if;
      return FALSE;
    end COMP_LIST_EN_ATTENTE;

  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return FALSE;
    end if;
    if T.TY in CLASS_CONSTRAINED and then A_ATTRIBUT (SM_BASE_TYPE, T) then
      T := D (SM_BASE_TYPE, T);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
    end if;
    case T.TY is
      when DN_PRIVATE | DN_L_PRIVATE =>
        return D (SM_TYPE_SPEC, T) = TREE_VOID						--| UN DERIVE D'UN PRIVE N'EST PAS
	  and then D (XD_SOURCE_NAME, T).PT = P						--| COMPLETE : SA SOURCE EST UN TYPE_ID
	  and then D (XD_SOURCE_NAME, T).TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID	--| (c34009a)
	  and then D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, T)) = T				--| VUE PRIVEE, PAS UN COMPLET DERIVE (c74407b)
	  and then not EST_FORMEL (D (XD_SOURCE_NAME, T));
      when DN_ARRAY =>
        return EST_EN_ATTENTE (D (SM_COMP_TYPE, T));
      when DN_RECORD =>
        return COMP_LIST_EN_ATTENTE (D (SM_COMP_LIST, T));
      when others =>
        return FALSE;
    end case;
  end EST_EN_ATTENTE_1;

  function IS_NONLIMITED_TYPE_1 (ITEM : TREE) return Boolean;

  function IS_NONLIMITED_TYPE (ITEM : TREE) return Boolean is				--| LOT 95 : UN TYPE CIRCULAIRE (ILLEGAL)
    RESULTAT : BOOLEAN;									--| NE FAIT PLUS BOUCLER LA RECURSION
  begin
    if PROFONDEUR_NONLIMITED > 1000 then
      return True;
    end if;
    PROFONDEUR_NONLIMITED := PROFONDEUR_NONLIMITED + 1;
    RESULTAT := IS_NONLIMITED_TYPE_1 (ITEM);
    PROFONDEUR_NONLIMITED := PROFONDEUR_NONLIMITED - 1;
    return RESULTAT;
  end IS_NONLIMITED_TYPE;

  function IS_NONLIMITED_TYPE_1 (ITEM : TREE) return Boolean is

    TYPE_SPEC : constant TREE := GET_BASE_STRUCT (ITEM);

    function GET_VARIABLE_TYPE_SPEC (VARIABLE_DECL : TREE) return TREE is
      SOURCE_NAME_LIST : SEQ_TYPE := LIST (D (AS_SOURCE_NAME_S, VARIABLE_DECL));
    begin
      return GET_BASE_TYPE (D (SM_OBJ_TYPE, HEAD (SOURCE_NAME_LIST)));
    end GET_VARIABLE_TYPE_SPEC;

      --|	LOT 96 : UN COMPOSANT D'UN TYPE PRIVE LIMITE DONT LE TYPE COMPLET EST VISIBLE ICI LAISSE LE
      --|	COMPOSITE LIMITE, SAUF ICI DANS LA PORTEE DU COMPOSITE, DECLARE DANS LE PAQUETAGE DU PRIVE
      --|	(LRM 7.4.2 : LES OPERATIONS DU COMPOSITE SONT DECLAREES DANS SA PORTEE APRES LE TYPE COMPLET).
      --|	UN COMPOSITE DECLARE HORS DU PAQUETAGE (b45207i) OU DANS UN PAQUETAGE INTERNE, VU DE
      --|	L'EXTERIEUR DE CELUI-CI (c74409b, b74409a), RESTE LIMITE.
    function COMPOSANT_LIMITE_ICI (COMPOSANT : TREE) return Boolean is
      BASE_COMP	: TREE;
      PRIVE_ID	: TREE;
      COMPOSITE_ID	: TREE;
      REGION	: TREE;
      REGION_DEF	: TREE;
      PROF	: NATURAL	:= 0;
    begin
      if COMPOSANT = TREE_VOID or else COMPOSANT.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, TYPE_SPEC) then
        return False;
      end if;
      BASE_COMP := GET_BASE_TYPE (COMPOSANT);
      if BASE_COMP = TREE_VOID or else BASE_COMP.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, BASE_COMP) then
        return False;
      end if;
      PRIVE_ID := D (XD_SOURCE_NAME, BASE_COMP);
      if PRIVE_ID.PT /= P or else PRIVE_ID.TY /= DN_L_PRIVATE_TYPE_ID or else GET_BASE_STRUCT (COMPOSANT).TY = DN_L_PRIVATE then
        return False;									--| PAS UN PRIVE LIMITE, OU DEJA LIMITE ICI
      end if;
      COMPOSITE_ID := D (XD_SOURCE_NAME, TYPE_SPEC);
      if COMPOSITE_ID.PT /= P or else COMPOSITE_ID.TY not in CLASS_TYPE_NAME or else not A_ATTRIBUT (XD_REGION, COMPOSITE_ID) then
        return False;
      end if;
      REGION := D (XD_REGION, COMPOSITE_ID);
      if REGION.PT /= P or else REGION.TY not in CLASS_DEF_NAME then
        return False;
      end if;
      REGION_DEF := GET_DEF_FOR_ID (REGION);
      if REGION_DEF = TREE_VOID or else REGION_DEF.PT /= P or else DI (XD_LEX_LEVEL, REGION_DEF) <= 0 then
        return True;									--| HORS DE LA PORTEE DU COMPOSITE
      end if;
      while REGION.PT = P and then REGION.TY in CLASS_DEF_NAME and then PROF < 100 loop	--| LE COMPOSITE EST-IL DECLARE DANS LE
        if REGION = D (XD_REGION, PRIVE_ID) then						--| PAQUETAGE DU PRIVE ?
	return False;
        end if;
        exit when not A_ATTRIBUT (XD_REGION, REGION);
        REGION := D (XD_REGION, REGION);
        PROF   := PROF + 1;
      end loop;
      return True;
    end COMPOSANT_LIMITE_ICI;

    function IS_NONLIMITED_COMP_LIST (COMP_LIST : TREE) return Boolean is		--| LOT 96 : DN_COMP_LIST (AS_DECL_S,
      DECL_LIST    : SEQ_TYPE;								--| AS_VARIANT_PART), COMME
      DECL         : TREE;									--| COMP_LIST_EN_ATTENTE
      VARIANT_PART : TREE;
      VARIANT_LIST : SEQ_TYPE;
      VARIANT      : TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return True;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        DECL_LIST := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (DECL_LIST) loop
	POP (DECL_LIST, DECL);
	if DECL.TY = DN_VARIABLE_DECL then
	  if not IS_NONLIMITED_TYPE (GET_VARIABLE_TYPE_SPEC (DECL)) or else COMPOSANT_LIMITE_ICI (GET_VARIABLE_TYPE_SPEC (DECL)) then
	    return False;
	  end if;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANT_LIST := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANT_LIST) loop
	POP (VARIANT_LIST, VARIANT);
	if VARIANT.TY = DN_VARIANT then
	  if not IS_NONLIMITED_COMP_LIST (D (AS_COMP_LIST, VARIANT)) then
	    return False;
	  end if;
	end if;
        end loop;
      end if;
      return True;
    end IS_NONLIMITED_COMP_LIST;

  begin -- IS_NONLIMITED_TYPE

    if TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then	--| LOT 95 : NOM
      return True;									--| QUI N'EST PAS UN TYPE (b52002a)
    end if;

    case CLASS_TYPE_SPEC'(TYPE_SPEC.TY) is
      when DN_TASK_SPEC | DN_L_PRIVATE | DN_INCOMPLETE =>
        return False;
      when DN_RECORD =>								--| LOT 96 : SM_IS_LIMITED N'EST JAMAIS
        return IS_NONLIMITED_COMP_LIST (D (SM_COMP_LIST, TYPE_SPEC));			--| POSE : UN ARTICLE EST LIMITE PAR SES
										--| COMPOSANTS, DANS LA VUE COURANTE (7.4.4)
      when DN_ARRAY =>
        if DB (SM_IS_LIMITED, TYPE_SPEC) then
	return False;
        else
	return IS_NONLIMITED_TYPE (D (SM_COMP_TYPE, TYPE_SPEC)) and then not COMPOSANT_LIMITE_ICI (D (SM_COMP_TYPE, TYPE_SPEC));
        end if;
      when others =>
        return True;
    end case;
  end IS_NONLIMITED_TYPE_1;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_LIMITED_TYPE (ITEM : TREE) return Boolean is
  begin
    return not IS_NONLIMITED_TYPE (ITEM);
  end IS_LIMITED_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 96 : LE NOM RESOLU NOM DESIGNE-T-IL UNE VARIABLE ?  CIBLE D'UNE AFFECTATION (LRM 5.2), ACTUEL
      --|	D'UN PARAMETRE OUT OU IN OUT (6.4.1, OU LA CONVERSION D'UNE VARIABLE EST ADMISE :
      --|	CONVERSION_PERMISE), ACTUEL D'UN OBJET GENERIQUE IN OUT (12.3.1).  NE REND FAUX QUE POUR LES
      --|	FORMES QUI NE SONT SUREMENT PAS DES VARIABLES : CONSTANTE, PARAMETRE OU OBJET GENERIQUE IN,
      --|	PARAMETRE DE BOUCLE, DISCRIMINANT, NOMBRE NOMME, LITTERAL, AGREGAT, ATTRIBUT, APPEL DE
      --|	FONCTION, EXPRESSION PARENTHESEE OU QUALIFIEE, ET LEURS COMPOSANTS.  TOUTE DEREFERENCE,
      --|	EXPLICITE OU IMPLICITE, EST UNE VARIABLE.  TOUT CE QUI N'EST PAS RECONNU EST ADMIS.  UN
      --|	PARAMETRE OUT N'EST PAS ADMIS COMME ACTUEL D'UN OBJET GENERIQUE IN OUT (SORTIE_PERMISE, 12.3.1).
      --|	LOT 97 : CONSTANTE_PERMISE -- LE NOM DESIGNE-T-IL UN OBJET (VARIABLE OU CONSTANTE) ?  RENOMMAGE
      --|	D'OBJET (LRM 8.5 ; b85001f, b85001g).  UN NOM DE TYPE, DE PAQUETAGE, D'ETIQUETTE, D'EXCEPTION,
      --|	D'ENTREE N'EST JAMAIS UN OBJET.
  function EST_VARIABLE (NOM : TREE; CONVERSION_PERMISE : BOOLEAN := FALSE; SORTIE_PERMISE : BOOLEAN := TRUE;
		     CONSTANTE_PERMISE : BOOLEAN := FALSE) return BOOLEAN is

    function EST_ACCES (PREFIXE : TREE) return BOOLEAN is				--| DEREFERENCE IMPLICITE ?
      TYPE_PREFIXE	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return TRUE;
      end if;
      TYPE_PREFIXE := D (SM_EXP_TYPE, PREFIXE);
      if TYPE_PREFIXE = TREE_VOID or else TYPE_PREFIXE.PT /= P then
        return TRUE;
      end if;
      TYPE_PREFIXE := GET_BASE_TYPE (TYPE_PREFIXE);
      return TYPE_PREFIXE.TY = DN_ACCESS or else TYPE_PREFIXE.TY = DN_PRIVATE
        or else TYPE_PREFIXE.TY = DN_L_PRIVATE or else TYPE_PREFIXE.TY = DN_INCOMPLETE
        or else TYPE_PREFIXE.TY = DN_VOID;
    end EST_ACCES;

    function EST_VARIABLE_DEFN (DEFN : TREE) return BOOLEAN is
    begin
      if DEFN.PT /= P then
        return TRUE;
      end if;
      case DEFN.TY is
        when DN_VARIABLE_ID =>
	if DB (SM_RENAMES_OBJ, DEFN) and then D (SM_INIT_EXP, DEFN) /= TREE_VOID then
	  return EST_VARIABLE (D (SM_INIT_EXP, DEFN), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
	end if;
	return TRUE;
        when DN_OUT_ID =>
	return SORTIE_PERMISE;
        when DN_CONSTANT_ID | DN_IN_ID | DN_ITERATION_ID | DN_DISCRIMINANT_ID =>
	return CONSTANTE_PERMISE;
        when DN_NUMBER_ID | DN_ENUMERATION_ID | DN_CHARACTER_ID | CLASS_SUBPROG_NAME | DN_BLTN_OPERATOR_ID
	| CLASS_TYPE_NAME | DN_PACKAGE_ID | DN_GENERIC_ID | DN_TASK_BODY_ID | CLASS_LABEL_NAME
	| DN_ENTRY_ID | DN_EXCEPTION_ID =>
	return FALSE;
        when others =>
	return TRUE;
      end case;
    end EST_VARIABLE_DEFN;

  begin
    if NOM.PT /= P then
      return TRUE;
    end if;
    case NOM.TY is
      when DN_USED_OBJECT_ID | DN_USED_NAME_ID | DN_USED_OP =>
        return EST_VARIABLE_DEFN (D (SM_DEFN, NOM));
      when DN_SELECTED =>
        declare
	DESIGNATEUR	: constant TREE := D (AS_DESIGNATOR, NOM);
	DEFN	: TREE	      := TREE_VOID;
        begin
	if DESIGNATEUR.PT = P and then DESIGNATEUR.TY in CLASS_DESIGNATOR then
	  DEFN := D (SM_DEFN, DESIGNATEUR);
	end if;
	if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID and then not CONSTANTE_PERMISE then
	  return FALSE;
	elsif DEFN.PT = P and then ( DEFN.TY = DN_COMPONENT_ID or else DEFN.TY = DN_DISCRIMINANT_ID ) then
	  return EST_ACCES (D (AS_NAME, NOM))
	    or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
	else
	  return EST_VARIABLE_DEFN (DEFN);						--| NOM DEVELOPPE
	end if;
        end;
      when DN_INDEXED | DN_SLICE =>
        return EST_ACCES (D (AS_NAME, NOM))
	or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
      when DN_ALL =>
        return TRUE;
      when DN_CONVERSION =>
        return CONVERSION_PERMISE and then EST_VARIABLE (D (AS_EXP, NOM), CONVERSION_PERMISE, SORTIE_PERMISE);
      when DN_USED_CHAR | DN_ATTRIBUTE | DN_FUNCTION_CALL | DN_SHORT_CIRCUIT | DN_NUMERIC_LITERAL
        | DN_NULL_ACCESS | CLASS_MEMBERSHIP | DN_QUALIFIED | DN_PARENTHESIZED | DN_AGGREGATE
        | DN_STRING_LITERAL | DN_QUALIFIED_ALLOCATOR | DN_SUBTYPE_ALLOCATOR =>
        return FALSE;
      when others =>
        return TRUE;
    end case;
  end EST_VARIABLE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 97 : LE NOM RESOLU NOM DESIGNE-T-IL UN SOUS-COMPOSANT QUI DEPEND D'UN DISCRIMINANT D'UNE
      --|	VARIABLE NON CONTRAINTE ?  (LRM 8.5 : RENOMMAGE D'OBJET ; 12.3.1 : ACTUEL D'UN OBJET GENERIQUE IN
      --|	OUT ; b85002a, bc3103a).  UN COMPOSANT EN DEPEND S'IL EST DANS UNE PARTIE VARIANTE OU SI SA
      --|	CONTRAINTE NOMME UN DISCRIMINANT.  LA VARIABLE EST NON CONTRAINTE SI SON SOUS-TYPE NOMINAL EST
      --|	UN ARTICLE NON CONTRAINT DONT LES DISCRIMINANTS ONT DES VALEURS PAR DEFAUT.  UN OBJET DESIGNE PAR
      --|	UN ACCES EST TOUJOURS CONTRAINT.
      --|	LOT 98 : LECTURE D'UN PARAMETRE OUT (LRM 6.2).  LA VALEUR D'UN FORMEL OUT, OU D'UN DE SES
      --|	SOUS-COMPOSANTS, NE PEUT ETRE LUE ; SONT PERMIS SES DISCRIMINANTS, ET LES ATTRIBUTS QUI NE LISENT
      --|	PAS LA VALEUR (FIRST, LAST, LENGTH, RANGE, SIZE, ADDRESS, CONSTRAINED...) SI LE PREFIXE N'EST PAS
      --|	D'UN TYPE ACCES.  ECRITURE : E EST LA CIBLE D'UNE AFFECTATION OU L'ACTUEL D'UN FORMEL OUT ; LES
      --|	INDICES ET LES PREFIXES D'ACCES RESTENT LUS.  UN APPEL DE FONCTION N'EST PAS PARCOURU : SES
      --|	ACTUELS SONT VUS PAR RESOLVE_SUBP_PARAMETERS.  SITE : POSITION DE L'EMPLOI D'UN RENOMMAGE.
  procedure VERIFIER_LECTURES (E : TREE; ECRITURE : BOOLEAN := FALSE; SITE : TREE := TREE_VOID) is
    POSITION	: TREE := SITE;
    DEFN	: TREE;

    function TYPE_ACCES (PREFIXE : TREE) return BOOLEAN is
      T	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return FALSE;
      end if;
      T := D (SM_EXP_TYPE, PREFIXE);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
      T := GET_BASE_TYPE (T);
      return T.PT = P and then T.TY = DN_ACCESS;
    end TYPE_ACCES;

    procedure LIRE_LISTE (L : TREE) is
      SEQ	: SEQ_TYPE;
      X	: TREE;
    begin
      if L = TREE_VOID or else L.PT /= P then
        return;
      end if;
      SEQ := LIST (L);
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        VERIFIER_LECTURES (X, FALSE, POSITION);
      end loop;
    end LIRE_LISTE;

    procedure PREFIXE (N : TREE; MODE : BOOLEAN) is
    begin
      if TYPE_ACCES (N) then
        VERIFIER_LECTURES (N, FALSE, POSITION);
      else
        VERIFIER_LECTURES (N, MODE, POSITION);
      end if;
    end PREFIXE;

  begin
    if E = TREE_VOID or else E.PT /= P then
      return;
    end if;
    if POSITION = TREE_VOID and then A_ATTRIBUT (LX_SRCPOS, E) then
      POSITION := D (LX_SRCPOS, E);
    end if;
    case E.TY is
      when DN_USED_OBJECT_ID | DN_USED_NAME_ID =>
        DEFN := D (SM_DEFN, E);
        if DEFN.PT /= P then
	return;
        elsif DEFN.TY = DN_OUT_ID then
	if not ECRITURE and then POSITION /= TREE_VOID then
	  ERROR (POSITION, "VALUE OF AN OUT PARAMETER CANNOT BE READ");
	end if;
        elsif DEFN.TY = DN_VARIABLE_ID and then DB (SM_RENAMES_OBJ, DEFN) then
	VERIFIER_LECTURES (D (SM_INIT_EXP, DEFN), ECRITURE, POSITION);			--| ERREUR SIGNALEE A L'EMPLOI
        end if;
      when DN_SELECTED =>
        DEFN := D (AS_DESIGNATOR, E);
        if DEFN.PT = P and then DEFN.TY in CLASS_DESIGNATOR then
	DEFN := D (SM_DEFN, DEFN);
        end if;
        if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID then
	PREFIXE (D (AS_NAME, E), TRUE);
        elsif DEFN.PT = P and then DEFN.TY = DN_COMPONENT_ID then
	PREFIXE (D (AS_NAME, E), ECRITURE);
        else
	VERIFIER_LECTURES (D (AS_DESIGNATOR, E), ECRITURE, POSITION);			--| NOM DEVELOPPE
        end if;
      when DN_INDEXED =>
        LIRE_LISTE (D (AS_EXP_S, E));
        PREFIXE (D (AS_NAME, E), ECRITURE);
      when DN_SLICE =>
        VERIFIER_LECTURES (D (AS_DISCRETE_RANGE, E), FALSE, POSITION);
        PREFIXE (D (AS_NAME, E), ECRITURE);
      when DN_ALL =>
        VERIFIER_LECTURES (D (AS_NAME, E), FALSE, POSITION);
      when DN_ATTRIBUTE | DN_RANGE_ATTRIBUTE =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
        declare
	ATTR	: TREE	:= D (AS_USED_NAME_ID, E);
	NOM	: TREE	:= TREE_VOID;
        begin
	if ATTR.PT = P and then A_ATTRIBUT (LX_SYMREP, ATTR) then
	  NOM := D (LX_SYMREP, ATTR);
	end if;
	if NOM /= TREE_VOID and then NOM.PT = P and then not TYPE_ACCES (D (AS_NAME, E))
	  and then ( PRINT_NAME (NOM) = "FIRST" or else PRINT_NAME (NOM) = "LAST"
		   or else PRINT_NAME (NOM) = "LENGTH" or else PRINT_NAME (NOM) = "RANGE"
		   or else PRINT_NAME (NOM) = "SIZE" or else PRINT_NAME (NOM) = "ADDRESS"
		   or else PRINT_NAME (NOM) = "CONSTRAINED" or else PRINT_NAME (NOM) = "POSITION"
		   or else PRINT_NAME (NOM) = "FIRST_BIT" or else PRINT_NAME (NOM) = "LAST_BIT" )
	then
	  VERIFIER_LECTURES (D (AS_NAME, E), TRUE, POSITION);
	else
	  VERIFIER_LECTURES (D (AS_NAME, E), FALSE, POSITION);
	end if;
        end;
      when DN_CONVERSION =>
        VERIFIER_LECTURES (D (AS_EXP, E), ECRITURE, POSITION);
      when DN_QUALIFIED | DN_PARENTHESIZED =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_SHORT_CIRCUIT | DN_RANGE =>
        VERIFIER_LECTURES (D (AS_EXP1, E), FALSE, POSITION);
        VERIFIER_LECTURES (D (AS_EXP2, E), FALSE, POSITION);
      when DN_RANGE_MEMBERSHIP =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
        VERIFIER_LECTURES (D (AS_RANGE, E), FALSE, POSITION);
      when DN_TYPE_MEMBERSHIP =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_AGGREGATE =>
        LIRE_LISTE (D (AS_GENERAL_ASSOC_S, E));
      when DN_NAMED | DN_ASSOC =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_QUALIFIED_ALLOCATOR =>
        VERIFIER_LECTURES (D (AS_QUALIFIED, E), FALSE, POSITION);
      when others =>
        null;
    end case;
  end VERIFIER_LECTURES;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 97 : TYPE INCOMPLET AVANT SA DECLARATION COMPLETE (LRM 3.8.1) : SON NOM NE SERT QU'A UNE
      --|	DEFINITION DE TYPE ACCES, SANS CONTRAINTE (b38105a).
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 99 : USAGE D'UN TYPE PRIVE FORMEL SANS DISCRIMINANTS (LRM 12.3.2, AI-00037).  UN ACTUEL NON
      --|	CONTRAINT (TABLEAU NON CONTRAINT, DISCRIMINANTS SANS VALEUR PAR DEFAUT) EST ILLEGAL SI LE FORMEL,
      --|	OU UN TYPE QUI EN DERIVE (SOUS-TYPES ET DERIVATIONS SUIVIS), SERT DANS L'UNITE GENERIQUE A UNE
      --|	DECLARATION DE VARIABLE, A UN COMPOSANT D'ARTICLE OU DE TABLEAU, A UN ALLOCATEUR SANS VALEUR
      --|	INITIALE, OU DE PARENT A LA DECLARATION COMPLETE D'UN TYPE PRIVE.  LE CORPS PEUT VENIR APRES
      --|	L'INSTANCIATION : UNE INSTANCIATION A ACTUEL NON CONTRAINT D'UN FORMEL NON ENCORE MARQUE ATTEND, ET
      --|	L'ERREUR EST SIGNALEE A SA POSITION QUAND LE FORMEL EST MARQUE.  UN FORMEL ENGLOBANT PASSE EN ACTUEL
      --|	A UN FORMEL MARQUE EST MARQUE A SON TOUR ; LA COPIE D'INSTANCE D'UN FORMEL MARQUE L'EST AUSSI
      --|	(GENERIQUE DECLARE DANS UNE INSTANCE).  TABLES DE LA COMPILATION EN COURS SEULEMENT (UN CORPS
      --|	COMPILE A PART N'EST PAS VU).

  function EST_MARQUE (FS : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= FORMELS_MARQUES;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = FS then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end EST_MARQUE;

  procedure SIGNALER_ACTUEL (SITE : TREE) is
  begin
    ERROR (SITE, "UNCONSTRAINED ACTUAL FOR A FORMAL TYPE USED FOR A VARIABLE, COMPONENT OR ALLOCATOR");
  end SIGNALER_ACTUEL;

  function NON_CONTRAINT (ACT : TREE) return BOOLEAN is					--| TABLEAU NON CONTRAINT, OU
    DSC	: TREE;									--| DISCRIMINANTS SANS DEFAUT
  begin
    if ACT = TREE_VOID or else ACT.PT /= P then
      return FALSE;
    elsif ACT.TY = DN_ARRAY then
      return TRUE;
    elsif ( ACT.TY = DN_RECORD or else ACT.TY in CLASS_PRIVATE_SPEC )
      and then A_ATTRIBUT (SM_DISCRIMINANT_S, ACT) and then D (SM_DISCRIMINANT_S, ACT) /= TREE_VOID
      and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, ACT)))
    then
      DSC := HEAD (LIST (D (SM_DISCRIMINANT_S, ACT)));
      return DSC.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSC) = TREE_VOID;
    end if;
    return FALSE;
  end NON_CONTRAINT;

      --|	LOT 101 : SOUS-TYPE NON CONTRAINT (TABLEAU NON CONTRAINT, DISCRIMINANTS SANS VALEUR PAR DEFAUT)
      --|	INTERDIT POUR UNE VARIABLE, UN COMPOSANT D'ARTICLE OU DE TABLEAU, UN ALLOCATEUR SANS VALEUR
      --|	INITIALE (LRM 3.2.1, 3.6.1, 3.7.2, 4.8) ; LES FORMELS PRIVES A DISCRIMINANTS COMPRIS (bc1207a).
  procedure EXIGER_CONTRAINT (T, SITE : TREE) is
  begin
    if NON_CONTRAINT (T) then
      ERROR (SITE, "UNCONSTRAINED SUBTYPE NOT ALLOWED HERE (VARIABLE, COMPONENT OR ALLOCATOR)");
    end if;
  end EXIGER_CONTRAINT;

  procedure APPLIQUER (ACTUEL, ACT : TREE) is						--| FORMEL MARQUE : L'ACTUEL NON
  begin										--| CONTRAINT EST ILLEGAL, ET LE TYPE
    if NON_CONTRAINT (ACT) then							--| ACTUEL, S'IL VIENT D'UN FORMEL
      SIGNALER_ACTUEL (ACTUEL);							--| ENGLOBANT, EST MARQUE A SON TOUR
    end if;
    MARQUER_USAGE_FORMEL (ACT);
  end APPLIQUER;

  procedure MARQUER_USAGE_FORMEL (T : TREE) is
    X	: TREE	:= T;
    SEQ	: SEQ_TYPE;
    RESTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    PRIS	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    FS, ACTUEL, ACT	: TREE;
  begin
    for TOUR in 1 .. 50 loop								--| CHAINE DE DERIVATIONS
      if X = TREE_VOID or else X.PT /= P or else X.TY not in CLASS_TYPE_SPEC then
        return;
      end if;
      X := GET_BASE_TYPE (X);
      if X = TREE_VOID or else X.PT /= P then
        return;
      end if;
      if A_ATTRIBUT (SM_DERIVED, X) and then D (SM_DERIVED, X) /= TREE_VOID then
        X := D (SM_DERIVED, X);
      elsif X.TY = DN_PRIVATE or else X.TY = DN_L_PRIVATE then
        exit;
      else
        return;
      end if;
    end loop;
    if X.PT /= P or else ( X.TY /= DN_PRIVATE and then X.TY /= DN_L_PRIVATE )
      or else D (SM_TYPE_SPEC, X) /= TREE_VOID
      or else ( D (SM_DISCRIMINANT_S, X) /= TREE_VOID and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, X))) )
      or else EST_MARQUE (X)
    then
      return;
    end if;
    FORMELS_MARQUES := APPEND (FORMELS_MARQUES, X);
    SEQ := ACTUELS_EN_ATTENTE;								--| INSTANCIATIONS ANTERIEURES
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, FS);
      POP (SEQ, ACTUEL);
      POP (SEQ, ACT);
      if FS = X then
        PRIS := APPEND (PRIS, ACTUEL);
        PRIS := APPEND (PRIS, ACT);
      else
        RESTE := APPEND (RESTE, FS);
        RESTE := APPEND (RESTE, ACTUEL);
        RESTE := APPEND (RESTE, ACT);
      end if;
    end loop;
    ACTUELS_EN_ATTENTE := RESTE;
    while not IS_EMPTY (PRIS) loop
      POP (PRIS, ACTUEL);
      POP (PRIS, ACT);
      APPLIQUER (ACTUEL, ACT);
    end loop;
  end MARQUER_USAGE_FORMEL;

  procedure RECOPIER_MARQUE (ORIGINAL, COPIE : TREE) is					--| COPIE D'INSTANCE D'UN FORMEL
  begin										--| MARQUE (GENERIQUE DECLARE DANS
    if ORIGINAL.PT = P and then ( ORIGINAL.TY = DN_PRIVATE or else ORIGINAL.TY = DN_L_PRIVATE )	--| UNE INSTANCE)
      and then EST_MARQUE (ORIGINAL) and then not EST_MARQUE (COPIE)
    then
      FORMELS_MARQUES := APPEND (FORMELS_MARQUES, COPIE);
    end if;
  end RECOPIER_MARQUE;

  procedure CONTROLER_ACTUEL_NON_CONTRAINT (FS, ACT, SITE : TREE) is
  begin
    if ACT = TREE_VOID or else ACT.PT /= P or else SITE = TREE_VOID or else SITE.PT /= P then
      return;
    elsif EST_MARQUE (FS) then
      APPLIQUER (SITE, ACT);
    else
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, FS);
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, SITE);
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, ACT);
    end if;
  end CONTROLER_ACTUEL_NON_CONTRAINT;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 99 : CHOIX OTHERS D'UN AGREGAT TABLEAU (LRM 4.3.2).  IL N'EST PERMIS QUE SI LE CONTEXTE DONNE
      --|	LES BORNES : ACTUEL D'UN FORMEL, RESULTAT D'UNE FONCTION, EXPRESSION APRES := (OBJET, AFFECTATION,
      --|	DEFAUT), OPERANDE D'UNE EXPRESSION QUALIFIEE, DONT LE SOUS-TYPE EST UN TABLEAU CONTRAINT ; OU
      --|	COMPOSANT D'UN AGREGAT ENGLOBANT, LUI-MEME DANS UN TEL CONTEXTE S'IL EST MULTIDIMENSIONNEL.
      --|	CONTEXTE : LE SOUS-TYPE CIBLE (VIDE : INCONNU, ADMIS) ; SANS_CONTEXTE : AGREGAT ENTRE PARENTHESES,
      --|	OPERANDE D'UN TEST D'APPARTENANCE.
  function A_CHOIX_OTHERS (AGG : TREE) return BOOLEAN is
    SEQ, CHOIX	: SEQ_TYPE;
    X, C	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return FALSE;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then X.TY = DN_NAMED and then D (AS_CHOICE_S, X).PT = P then
        CHOIX := LIST (D (AS_CHOICE_S, X));
        while not IS_EMPTY (CHOIX) loop
	POP (CHOIX, C);
	if C.PT = P and then C.TY = DN_CHOICE_OTHERS then
	  return TRUE;
	end if;
        end loop;
      end if;
    end loop;
    return FALSE;
  end A_CHOIX_OTHERS;

  procedure COMPOSANTS_PARENTHESES (AGG : TREE) is					--| COMPOSANT D'UN AGREGAT : AGREGAT
    SEQ	: SEQ_TYPE;									--| ENTRE PARENTHESES SANS CONTEXTE
    X	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
        X := D (AS_EXP, X);
      end if;
      if X.PT = P and then X.TY = DN_PARENTHESIZED then
        CONTROLER_OTHERS (X, TREE_VOID, SANS_CONTEXTE => TRUE);
      elsif X.PT = P and then X.TY = DN_AGGREGATE then
        COMPOSANTS_PARENTHESES (X);
      end if;
    end loop;
  end COMPOSANTS_PARENTHESES;

  function NB_CHOIX (AGG : TREE) return NATURAL is					--| CHOIX ET ASSOCIATIONS POSITIONNELLES
    SEQ	: SEQ_TYPE;
    X	: TREE;
    N	: NATURAL	:= 0;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return 0;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then X.TY = DN_NAMED and then D (AS_CHOICE_S, X).PT = P then
        declare
	CHOIX	: SEQ_TYPE	:= LIST (D (AS_CHOICE_S, X));
	C	: TREE;
        begin
	while not IS_EMPTY (CHOIX) loop
	  POP (CHOIX, C);
	  N := N + 1;
	end loop;
        end;
      else
        N := N + 1;
      end if;
    end loop;
    return N;
  end NB_CHOIX;

      --|	OTHERS AVEC D'AUTRES CHOIX : LA CONTRAINTE D'INDICE DE LA DIMENSION EST STATIQUE (LRM 4.3.2)
  procedure INDICES_STATIQUES (AGG : TREE; INDICES : SEQ_TYPE) is
    RESTE	: SEQ_TYPE	:= INDICES;
    INDICE	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else IS_EMPTY (RESTE) then
      return;
    end if;
    POP (RESTE, INDICE);
    if A_CHOIX_OTHERS (AGG) and then NB_CHOIX (AGG) > 1
      and then INDICE.PT = P and then INDICE.TY in CLASS_SCALAR and then not CHK_STAT.IS_STATIC_SUBTYPE (INDICE)
    then
      ERROR (AGG, "INDEX CONSTRAINT MUST BE STATIC FOR OTHERS WITH OTHER CHOICES");
      return;
    end if;
    if IS_EMPTY (RESTE) or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
        X := D (AS_EXP, X);
      end if;
      INDICES_STATIQUES (X, RESTE);
    end loop;
  end INDICES_STATIQUES;

  procedure CONTROLER_OTHERS (EXP, CONTEXTE : TREE; SANS_CONTEXTE : BOOLEAN := FALSE) is
    T, B	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
    DIMENSIONS	: NATURAL	:= 0;
  begin
    if EXP = TREE_VOID or else EXP.PT /= P then
      return;
    end if;
    if EXP.TY = DN_PARENTHESIZED then
      CONTROLER_OTHERS (D (AS_EXP, EXP), TREE_VOID, SANS_CONTEXTE => TRUE);
      return;
    elsif EXP.TY /= DN_AGGREGATE then
      return;
    end if;
    COMPOSANTS_PARENTHESES (EXP);
    T := D (SM_EXP_TYPE, EXP);
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return;
    end if;
    B := GET_BASE_STRUCT (T);
    if B.PT /= P or else B.TY /= DN_ARRAY then
      return;									--| ARTICLE : OTHERS TOUJOURS PERMIS
    end if;
    if not SANS_CONTEXTE and then CONTEXTE /= TREE_VOID and then CONTEXTE.PT = P and then CONTEXTE.TY = DN_CONSTRAINED_ARRAY
      and then D (SM_INDEX_SUBTYPE_S, CONTEXTE).PT = P
    then
      INDICES_STATIQUES (EXP, LIST (D (SM_INDEX_SUBTYPE_S, CONTEXTE)));
    end if;
    if not SANS_CONTEXTE and then ( CONTEXTE = TREE_VOID or else CONTEXTE.PT /= P or else CONTEXTE.TY /= DN_ARRAY ) then
      return;									--| CONTEXTE CONTRAINT OU INCONNU
    end if;
    if A_CHOIX_OTHERS (EXP) then
      ERROR (EXP, "OTHERS CHOICE REQUIRES A CONSTRAINED ARRAY CONTEXT");
      return;
    end if;
    SEQ := LIST (D (SM_INDEX_S, B));							--| SOUS-AGREGATS D'UN AGREGAT
    while not IS_EMPTY (SEQ) loop							--| MULTIDIMENSIONNEL HORS CONTEXTE
      POP (SEQ, X);
      DIMENSIONS := DIMENSIONS + 1;
    end loop;
    if DIMENSIONS > 1 then
      SEQ := LIST (D (AS_GENERAL_ASSOC_S, EXP));
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
	X := D (AS_EXP, X);
        end if;
        if A_CHOIX_OTHERS (X) then
	ERROR (X, "OTHERS CHOICE REQUIRES A CONSTRAINED ARRAY CONTEXT");
	return;
        end if;
      end loop;
    end if;
  end CONTROLER_OTHERS;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 100 : UNE DECLARATION DE TYPE INCOMPLET EST COMPLETEE DANS LA MEME PARTIE DECLARATIVE
      --|	(LRM 3.8.1) : PARTIE VISIBLE, CORPS, BLOC ; CELLE DE LA PARTIE PRIVEE, DANS LA PARTIE PRIVEE OU LE
      --|	CORPS DU PAQUETAGE.  APPELE A LA FIN DE LA PARTIE ; SITE : POSITION DE L'ERREUR (CORPS DU PAQUETAGE
      --|	POUR UN INCOMPLET DE LA PARTIE PRIVEE), SINON LA DECLARATION.
  procedure VERIFIER_INCOMPLETS (DECL_S : TREE; SITE : TREE := TREE_VOID) is
    SEQ	: SEQ_TYPE;
    DECL, ID, SPEC	: TREE;
  begin
    if DECL_S = TREE_VOID or else DECL_S.PT /= P or else DECL_S.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL) = TREE_VOID then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then ID.TY = DN_TYPE_ID then
	SPEC := D (SM_TYPE_SPEC, ID);
	if SPEC.PT = P and then SPEC.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, SPEC) = TREE_VOID then
	  if SITE /= TREE_VOID then
	    ERROR (SITE, "INCOMPLETE TYPE " & PRINT_NAME (D (LX_SYMREP, ID)) & " NOT COMPLETED");
	  else
	    ERROR (D (LX_SRCPOS, DECL), "INCOMPLETE TYPE NOT COMPLETED IN THE SAME DECLARATIVE PART");
	  end if;
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_INCOMPLETS;

      --|	LOT 102 : CORPS EXIGES (LRM 3.9, 7.1, 7.3, 9.1).  UNE DECLARATION DE SOUS-PROGRAMME (NI RENOMMAGE, NI
      --|	INSTANCE, NI PRAGMA INTERFACE), DE TACHE, DE GENERIQUE, OU DE PAQUETAGE QUI EN DEMANDE UN, FAITE DANS
      --|	LA LISTE DECL_S, A SON CORPS (OU SA SOUCHE) DANS ITEM_S : LA MEME PARTIE DECLARATIVE (DECL_S = ITEM_S),
      --|	OU LE CORPS DU PAQUETAGE DONT DECL_S EST UNE PARTIE DE LA SPECIFICATION.  ERREUR PLACEE SUR SITE.
  function PAQUETAGE_EXIGE_CORPS (SPEC : TREE) return BOOLEAN;

  procedure NOTER_CORPS (ID : TREE) is
  begin
    if ID.PT = P then
      AVEC_CORPS := APPEND (AVEC_CORPS, ID);
    end if;
  end NOTER_CORPS;

  procedure NOTER_DIFFEREE (ID, MARQUE : TREE) is
  begin
    if ID.PT = P and then MARQUE.PT = P then
      DIFFEREES := APPEND (DIFFEREES, ID);
      DIFFEREES := APPEND (DIFFEREES, MARQUE);
    end if;
  end NOTER_DIFFEREE;

  function MARQUE_DIFFEREE (ID : TREE) return TREE is
    SEQ	: SEQ_TYPE	:= DIFFEREES;
    X, M	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      POP (SEQ, M);
      if X = ID then
        return M;
      end if;
    end loop;
    return TREE_VOID;
  end MARQUE_DIFFEREE;

  function A_UN_CORPS (ID : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= AVEC_CORPS;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = ID then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end A_UN_CORPS;

  function DECL_EXIGE_CORPS (DECL : TREE) return BOOLEAN is
    ID	: TREE;
  begin
    if DECL.PT /= P then
      return FALSE;
    end if;
    case DECL.TY is
      when DN_SUBPROG_ENTRY_DECL =>
        ID := D (AS_SOURCE_NAME, DECL);
        return ID.PT = P and then ID.TY in CLASS_SUBPROG_NAME
	and then D (AS_UNIT_KIND, DECL).TY not in CLASS_RENAME_INSTANT
	and then not ( A_ATTRIBUT (SM_INTERFACE, ID) and then D (SM_INTERFACE, ID) /= TREE_VOID );
      when DN_TASK_DECL =>
        return TRUE;
      when DN_GENERIC_DECL =>
        return D (AS_HEADER, DECL).TY /= DN_PACKAGE_SPEC or else PAQUETAGE_EXIGE_CORPS (D (AS_HEADER, DECL));
      when DN_PACKAGE_DECL =>
        return D (AS_UNIT_KIND, DECL).TY not in CLASS_RENAME_INSTANT
	and then D (AS_HEADER, DECL).TY = DN_PACKAGE_SPEC
	and then PAQUETAGE_EXIGE_CORPS (D (AS_HEADER, DECL));
      when others =>
        return FALSE;
    end case;
  end DECL_EXIGE_CORPS;

  function PAQUETAGE_EXIGE_CORPS (SPEC : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE;
    DECL	: TREE;
    SPECI	: TREE;
  begin
    for K in 1 .. 2 loop
      if K = 1 then DECL := D (AS_DECL_S1, SPEC); else DECL := D (AS_DECL_S2, SPEC); end if;
      if DECL.PT = P and then DECL.TY in CLASS_SEQUENCES then
        SEQ := LIST (DECL);
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL_EXIGE_CORPS (DECL) then
	  return TRUE;
	elsif K = 2 and then DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL) = TREE_VOID
	  and then D (AS_SOURCE_NAME, DECL).PT = P and then D (AS_SOURCE_NAME, DECL).TY = DN_TYPE_ID
	then											--| INCOMPLET DE LA PARTIE PRIVEE
	  SPECI := D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, DECL));					--| NON COMPLETE DANS CELLE-CI
	  if SPECI.PT = P and then SPECI.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, SPECI) = TREE_VOID then
	    return TRUE;
	  end if;
	end if;
        end loop;
      end if;
    end loop;
    return FALSE;
  end PAQUETAGE_EXIGE_CORPS;

  function DEF_EN_ERREUR (ID : TREE) return BOOLEAN is
    DEF	: constant TREE	:= GET_DEF_FOR_ID (ID);
  begin
    return DEF.PT = P and then DEF /= TREE_VOID and then A_ATTRIBUT (XD_HEADER, DEF) and then D (XD_HEADER, DEF) = TREE_FALSE;
  end DEF_EN_ERREUR;

  procedure VERIFIER_CORPS (DECL_S, ITEM_S, SITE : TREE) is
    SEQ	: SEQ_TYPE;
    DECL, ID	: TREE;

    function CORPS_PRESENT return BOOLEAN is
      ITEMS	: SEQ_TYPE;
      ITEM, NOM	: TREE;
    begin
      if DECL.TY = DN_SUBPROG_ENTRY_DECL then
        return A_UN_CORPS (ID) or else ( A_ATTRIBUT (XD_BODY, ID) and then D (XD_BODY, ID) /= TREE_VOID );
      end if;
      if ITEM_S.PT /= P or else ITEM_S.TY not in CLASS_SEQUENCES then
        return FALSE;
      end if;
      ITEMS := LIST (ITEM_S);
      while not IS_EMPTY (ITEMS) loop
        POP (ITEMS, ITEM);
        if ITEM.PT = P and then ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY ) then
	NOM := D (AS_SOURCE_NAME, ITEM);
	if NOM.PT = P and then PRINT_NAME (D (LX_SYMREP, NOM)) = PRINT_NAME (D (LX_SYMREP, ID))
	  and then ( ( DECL.TY = DN_TASK_DECL ) = ( ITEM.TY = DN_TASK_BODY ) )
	then
	  return TRUE;
	end if;
        end if;
      end loop;
      return FALSE;
    end CORPS_PRESENT;

  begin
    if DECL_S.PT /= P or else DECL_S.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL_EXIGE_CORPS (DECL) then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then not CORPS_PRESENT
          and then not DEF_EN_ERREUR (ID)							--| DECLARATION DEJA EN ERREUR
        then
	ERROR (SITE, "BODY OF " & PRINT_NAME (D (LX_SYMREP, ID)) & " MISSING");
        end if;
      end if;
    end loop;
  end VERIFIER_CORPS;

      --|	LOT 102 : CHOIX D'UNE INSTRUCTION CASE OU D'UNE PARTIE VARIANTE (LRM 3.7.3, 5.4).  ELEMS : LISTE DES
      --|	ALTERNATIVES OU DES VARIANTES (LES PRAGMAS SONT SAUTES).  OTHERS SEUL ET DERNIER ; AUCUNE VALEUR DONNEE
      --|	DEUX FOIS ; SI LE DOMAINE (SOUS-TYPE SCALAIRE STATIQUE) EST CONNU, AUCUNE VALEUR HORS DE LUI ET, SANS
      --|	OTHERS, TOUTES SES VALEURS.  UN CHOIX NON STATIQUE (DEJA SIGNALE) ARRETE LE CONTROLE.
  procedure BORNES_STATIQUES (R : TREE; BAS, HAUT : out TREE) is
    DEFN	: TREE;
  begin
    BAS := TREE_VOID;
    HAUT := TREE_VOID;
    if R.PT /= P then
      return;
    end if;
    case R.TY is
      when DN_RANGE =>
        BAS := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP1, R));
        HAUT := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP2, R));
      when DN_DISCRETE_SUBTYPE =>
        BORNES_STATIQUES (D (AS_SUBTYPE_INDICATION, R), BAS, HAUT);
      when DN_SUBTYPE_INDICATION =>
        if D (AS_CONSTRAINT, R) /= TREE_VOID then
	BORNES_STATIQUES (D (AS_CONSTRAINT, R), BAS, HAUT);
        else
	BORNES_STATIQUES (D (AS_NAME, R), BAS, HAUT);
        end if;
      when DN_SELECTED =>
        BORNES_STATIQUES (D (AS_DESIGNATOR, R), BAS, HAUT);
      when DN_USED_NAME_ID | DN_USED_OBJECT_ID =>
        DEFN := D (SM_DEFN, R);
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	BORNES_STATIQUES (D (SM_TYPE_SPEC, DEFN), BAS, HAUT);
        end if;
      when CLASS_SCALAR =>
        if CHK_STAT.IS_STATIC_SUBTYPE (R) and then A_ATTRIBUT (SM_RANGE, R) then
	BORNES_STATIQUES (D (SM_RANGE, R), BAS, HAUT);
        end if;
      when others =>
        null;
    end case;
  end BORNES_STATIQUES;

      --|	LOT 104 : VUE COMPLETE D'UN SOUS-TYPE PRIVE (OU INCOMPLET), QUAND ELLE EST CONNUE ICI : LE DOMAINE
      --|	D'UN CASE SUR UN OBJET D'UN TYPE PRIVE COMPLETE PAR UN SOUS-TYPE DISCRET (c54a04a)
  function VUE_SCALAIRE (T : TREE) return TREE is
    ST	: TREE	:= T;
  begin
    loop
      exit when ST.PT /= P;
      if ST.TY in CLASS_PRIVATE_SPEC and then D (SM_TYPE_SPEC, ST) /= TREE_VOID then
        ST := D (SM_TYPE_SPEC, ST);
      elsif ST.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, ST) /= TREE_VOID then
        ST := D (XD_FULL_TYPE_SPEC, ST);
      else
        exit;
      end if;
    end loop;
    return ST;
  end VUE_SCALAIRE;

      --|	LOT 106 (LRM 13.1) : UNE CLAUSE DE REPRESENTATION D'UN TYPE NE SUIT PAS UNE OCCURRENCE FORCANTE
      --|	DU TYPE, D'UN DE SES SOUS-TYPES OU D'UN TYPE QUI A UN SOUS-COMPOSANT DU TYPE : DECLARATION D'OBJET
      --|	(VARIABLE, CONSTANTE NON DIFFEREE, OBJET FORMEL GENERIQUE), NOM DE TYPE DANS UNE EXPRESSION
      --|	(QUALIFICATION, CONVERSION, APPARTENANCE, PREFIXE D'ATTRIBUT, ALLOCATEUR), PARTIE FORMELLE
      --|	GENERIQUE, ACTUEL D'INSTANCIATION.  FORCER UN COMPOSITE FORCE SES COMPOSANTS, SES DISCRIMINANTS
      --|	ET SES INDICES.  LES TYPES SONT NOTES PAR LEUR TYPE DE BASE, VUE COMPLETE.
  function CLE_FORCAGE (T : TREE) return TREE is
    B	: TREE;
  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    B := VUE_SCALAIRE (GET_BASE_TYPE (T));
    if B = TREE_VOID or else B.PT /= P or else B.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    B := GET_BASE_TYPE (B);
    if B = TREE_VOID or else B.PT /= P or else B.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    return B;
  end CLE_FORCAGE;

  function INDICE_FORCAGE (K : TREE) return INTEGER is
  begin
    return (INTEGER (K.PG) * 128 + INTEGER (K.LN)) mod 1021;
  end INDICE_FORCAGE;

  function EST_FORCE (T : TREE) return BOOLEAN is
    K	: constant TREE	:= CLE_FORCAGE (T);
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if K = TREE_VOID then
      return FALSE;
    end if;
    SEQ := FORCES (INDICE_FORCAGE (K));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = K then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end EST_FORCE;

  procedure FORCER (T : TREE) is
    K	: constant TREE	:= CLE_FORCAGE (T);
    SEQ	: SEQ_TYPE;
    X	: TREE;

    procedure FORCER_DECLS (DECLS : TREE) is						--| COMPOSANTS OU DISCRIMINANTS
      L	: SEQ_TYPE;
      DECL	: TREE;
    begin
      if DECLS = TREE_VOID or else DECLS.PT /= P then
        return;
      end if;
      L := LIST (DECLS);
      while not IS_EMPTY (L) loop
        POP (L, DECL);
        if (DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL)
          and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, DECL)))
        then
	FORCER (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))));
        end if;
      end loop;
    end FORCER_DECLS;

    procedure FORCER_COMP_LIST (COMP_LIST : TREE) is
      VARIANT_PART	: TREE;
      VARIANTS	: SEQ_TYPE;
      VARIANT	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return;
      end if;
      FORCER_DECLS (D (AS_DECL_S, COMP_LIST));
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANTS) loop
	POP (VARIANTS, VARIANT);
	if VARIANT.TY = DN_VARIANT then
	  FORCER_COMP_LIST (D (AS_COMP_LIST, VARIANT));
	end if;
        end loop;
      end if;
    end FORCER_COMP_LIST;

  begin
    if K = TREE_VOID or else PROFONDEUR_FORCAGE > 100 or else EST_FORCE (K) then
      return;
    end if;
    FORCES (INDICE_FORCAGE (K)) := APPEND (FORCES (INDICE_FORCAGE (K)), K);
    PROFONDEUR_FORCAGE := PROFONDEUR_FORCAGE + 1;
    case K.TY is
      when DN_ARRAY =>
        FORCER (D (SM_COMP_TYPE, K));
        if D (SM_INDEX_S, K) /= TREE_VOID then
	SEQ := LIST (D (SM_INDEX_S, K));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if X.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, X) then
	    FORCER (D (SM_TYPE_SPEC, X));
	  end if;
	end loop;
        end if;
      when DN_RECORD =>
        if A_ATTRIBUT (SM_DISCRIMINANT_S, K) then
	FORCER_DECLS (D (SM_DISCRIMINANT_S, K));
        end if;
        FORCER_COMP_LIST (D (SM_COMP_LIST, K));
      when others =>
        null;
    end case;
    PROFONDEUR_FORCAGE := PROFONDEUR_FORCAGE - 1;
  end FORCER;

      --|	LOT 106 : LA CLAUSE T'SIZE D'UN TYPE DERIVE D'UN PRIVE (VUE PRIVEE SANS TYPE COMPLET, SANS
      --|	CD_IMPL_SIZE) EST NOTEE ICI ; T'SIZE EST PLIE D'APRES ELLE (ATT_WALK), SINON L'EXPANSEUR LIRAIT
      --|	LA TAILLE DU PARENT (cd1c04a, cd2a32c/g).
  procedure NOTER_TAILLE (ID, VALEUR : TREE) is
  begin
    if ID /= TREE_VOID and then ID.PT = P and then VALEUR /= TREE_VOID and then VALEUR.PT = P then
      TAILLES_NOTEES := APPEND (TAILLES_NOTEES, ID);
      TAILLES_NOTEES := APPEND (TAILLES_NOTEES, VALEUR);
    end if;
  end NOTER_TAILLE;

  function TAILLE_NOTEE (ID : TREE) return TREE is
    SEQ	: SEQ_TYPE	:= TAILLES_NOTEES;
    X, V	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      POP (SEQ, V);
      if X = ID then
        return V;
      end if;
    end loop;
    return TREE_VOID;
  end TAILLE_NOTEE;

  procedure FORCER_MARQUE (NOM : TREE) is							--| NOM DE TYPE (ACTUEL GENERIQUE),
    DEFN	: TREE	:= TREE_VOID;							--| SANS SUPPOSER QU'IL EN SOIT UN
  begin
    if NOM.PT = P and then NOM.TY = DN_USED_NAME_ID then
      DEFN := D (SM_DEFN, NOM);
    elsif NOM.PT = P and then NOM.TY = DN_SELECTED and then D (AS_DESIGNATOR, NOM).PT = P
      and then D (AS_DESIGNATOR, NOM).TY = DN_USED_NAME_ID
    then
      DEFN := D (SM_DEFN, D (AS_DESIGNATOR, NOM));
    end if;
    if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
      FORCER (D (SM_TYPE_SPEC, DEFN));
    end if;
  end FORCER_MARQUE;

  procedure FORCER_PAR_EXPRESSION (E : TREE) is
    PREFIXE	: TREE;
    DEFN	: TREE	:= TREE_VOID;
  begin
    if E = TREE_VOID or else E.PT /= P then
      return;
    end if;
    case E.TY is
      when DN_QUALIFIED | DN_CONVERSION =>
        FORCER (D (SM_EXP_TYPE, E));
      when DN_TYPE_MEMBERSHIP =>
        FORCER_MARQUE (D (AS_NAME, E));
      when DN_SUBTYPE_ALLOCATOR =>
        FORCER (D (SM_DESIG_TYPE, E));
      when DN_ATTRIBUTE =>
        PREFIXE := D (AS_NAME, E);
        if PREFIXE.PT = P and then PREFIXE.TY = DN_ATTRIBUTE then				--| T'BASE'FIRST
	PREFIXE := D (AS_NAME, PREFIXE);
        end if;
        if PREFIXE.PT = P and then PREFIXE.TY = DN_SELECTED then
	PREFIXE := D (AS_DESIGNATOR, PREFIXE);
        end if;
        if PREFIXE.PT = P and then (PREFIXE.TY = DN_USED_NAME_ID or else PREFIXE.TY = DN_USED_OBJECT_ID) then
	DEFN := D (SM_DEFN, PREFIXE);
        end if;
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	FORCER (D (SM_TYPE_SPEC, DEFN));
        end if;
      when others =>
        null;
    end case;
  end FORCER_PAR_EXPRESSION;

      --|	LOT 107 : TYPE FORMEL GENERIQUE, OU DERIVE (A TRAVERS SES PARENTS) D'UN TYPE FORMEL SI DERIVES
      --|	(LRM 5.4, 13.1(10)).
  function TYPE_FORMEL (ID : TREE; DERIVES : BOOLEAN := TRUE) return BOOLEAN is
    X	: TREE	:= ID;
    T	: TREE;
    REGION	: TREE;
    ITEMS	: SEQ_TYPE;
    ITEM	: TREE;
  begin
    for TOUR in 1 .. 20 loop
      if X = TREE_VOID or else X.PT /= P or else X.TY not in CLASS_TYPE_NAME then
        return FALSE;
      end if;
      if A_ATTRIBUT (XD_REGION, X) then
        REGION := D (XD_REGION, X);
        if REGION.PT = P and then REGION.TY = DN_GENERIC_ID and then D (SM_GENERIC_PARAM_S, REGION) /= TREE_VOID then
	ITEMS := LIST (D (SM_GENERIC_PARAM_S, REGION));
	while not IS_EMPTY (ITEMS) loop
	  POP (ITEMS, ITEM);
	  if ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM) = X then
	    return TRUE;
	  end if;
	end loop;
        end if;
      end if;
      if not DERIVES then
        return FALSE;
      end if;
      T := GET_BASE_TYPE (D (SM_TYPE_SPEC, X));
      if T = TREE_VOID or else T.PT /= P or else not A_ATTRIBUT (SM_DERIVED, T) or else D (SM_DERIVED, T) = TREE_VOID then
        return FALSE;
      end if;
      T := D (SM_DERIVED, T);
      if T.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, T) then
        return FALSE;
      end if;
      X := D (XD_SOURCE_NAME, T);
    end loop;
    return FALSE;
  end TYPE_FORMEL;

  function DOMAINE_DU_CASE (EXP : TREE) return TREE is
    DEFN, ST	: TREE	:= TREE_VOID;
  begin
    if EXP.PT /= P then
      return TREE_VOID;
    end if;
    if EXP.TY = DN_USED_OBJECT_ID or else EXP.TY = DN_SELECTED then
      if EXP.TY = DN_SELECTED then
        DEFN := D (SM_DEFN, D (AS_DESIGNATOR, EXP));
      else
        DEFN := D (SM_DEFN, EXP);
      end if;
      if DEFN.PT = P and then DEFN.TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, DEFN) then
        ST := D (SM_OBJ_TYPE, DEFN);
      end if;
      if DEFN.PT = P and then DEFN.TY = DN_IN_OUT_ID and then A_ATTRIBUT (XD_REGION, DEFN)		--| LOT 107 (LRM 12.1.1) : OBJET
        and then D (XD_REGION, DEFN).PT = P and then D (XD_REGION, DEFN).TY = DN_GENERIC_ID		--| FORMEL IN OUT : SOUS-TYPE DE
      then												--| L'ACTUEL, PAS STATIQUE (b54b02d)
        ST := TREE_VOID;
      end if;
    elsif EXP.TY = DN_QUALIFIED or else EXP.TY = DN_CONVERSION then
      ST := D (SM_EXP_TYPE, EXP);
    end if;
    ST := VUE_SCALAIRE (ST);								--| LOT 104
    if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
      return ST;
    end if;
    if A_ATTRIBUT (SM_EXP_TYPE, EXP) then
      ST := VUE_SCALAIRE (GET_BASE_TYPE (VUE_SCALAIRE (D (SM_EXP_TYPE, EXP))));		--| LOT 104
      if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
        return ST;
      end if;
    end if;
    return TREE_VOID;
  end DOMAINE_DU_CASE;

  procedure CONTROLER_CHOIX_DISCRETS (ELEMS, DOMAINE : TREE; UNIVERSEL : BOOLEAN := FALSE) is
    use UARITH;
    MAX	: constant := 2000;
    type INTERVALLE is record
      BAS, HAUT	: TREE;
    end record;
    VUS	: array (1 .. MAX) of INTERVALLE;
    NB	: NATURAL	:= 0;
    SEQ, CHOIX_S	: SEQ_TYPE;
    ELEM, CHOIX	: TREE;
    DERNIER	: TREE	:= TREE_VOID;
    BAS, HAUT	: TREE;
    DBAS, DHAUT	: TREE	:= TREE_VOID;
    AUTRES	: BOOLEAN	:= FALSE;
    ECHANGE	: INTERVALLE;
    COURANT	: TREE;
    FAUTE	: BOOLEAN	:= FALSE;							--| CHEVAUCHEMENT OU HORS DOMAINE SIGNALE
  begin
    if ELEMS.PT /= P or else ELEMS.TY not in CLASS_SEQUENCES then
      return;
    end if;
    if DOMAINE /= TREE_VOID then
      BORNES_STATIQUES (DOMAINE, DBAS, DHAUT);
      if DBAS = TREE_VOID or else DHAUT = TREE_VOID then
        DBAS := TREE_VOID;
        DHAUT := TREE_VOID;
      end if;
    end if;
    SEQ := LIST (ELEMS);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, ELEM);
      if ELEM.PT = P and then ( ELEM.TY = DN_ALTERNATIVE or else ELEM.TY = DN_VARIANT ) then
        DERNIER := ELEM;
        if AUTRES then
	ERROR (D (LX_SRCPOS, ELEM), "OTHERS CHOICE MUST BE THE LAST ONE");
	return;
        end if;
        CHOIX_S := LIST (D (AS_CHOICE_S, ELEM));
        while not IS_EMPTY (CHOIX_S) loop
	POP (CHOIX_S, CHOIX);
	if CHOIX.PT /= P then
	  return;
	end if;
	case CHOIX.TY is
	  when DN_CHOICE_OTHERS =>
	    if not IS_EMPTY (CHOIX_S) or else HEAD (LIST (D (AS_CHOICE_S, ELEM))) /= CHOIX then
	      ERROR (D (LX_SRCPOS, CHOIX), "OTHERS CHOICE MUST BE ALONE");
	      return;
	    end if;
	    AUTRES := TRUE;
	    BAS := TREE_VOID;
	  when DN_CHOICE_EXP =>
	    BAS := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP, CHOIX));
	    HAUT := BAS;
	    if BAS = TREE_VOID then
	      return;
	    end if;
	    if DOMAINE /= TREE_VOID and then A_ATTRIBUT (SM_EXP_TYPE, D (AS_EXP, CHOIX))		--| CHOIX D'UN AUTRE TYPE (DEJA
	      and then D (SM_EXP_TYPE, D (AS_EXP, CHOIX)).PT = P						--| SIGNALE) : IGNORE
	      and then GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_EXP, CHOIX))) /= GET_BASE_TYPE (DOMAINE)
	    then
	      BAS := TREE_VOID;
	    end if;
	  when DN_CHOICE_RANGE =>
	    BORNES_STATIQUES (D (AS_DISCRETE_RANGE, CHOIX), BAS, HAUT);
	    if BAS = TREE_VOID or else HAUT = TREE_VOID then
	      return;
	    end if;
	    if not ( BAS <= HAUT ) then
	      BAS := TREE_VOID;								--| INTERVALLE NUL
	    end if;
	  when others =>
	    return;
	end case;
	if BAS /= TREE_VOID then
	  if DBAS /= TREE_VOID and then not ( DBAS <= BAS and then HAUT <= DHAUT ) then
	    ERROR (D (LX_SRCPOS, CHOIX), "CHOICE VALUE OUTSIDE THE SUBTYPE OF THE EXPRESSION");
	    FAUTE := TRUE;
	  end if;
	  for I in 1 .. NB loop
	    if BAS <= VUS (I).HAUT and then VUS (I).BAS <= HAUT then
	      ERROR (D (LX_SRCPOS, CHOIX), "CHOICE VALUE GIVEN MORE THAN ONCE");
	      FAUTE := TRUE;
	      exit;
	    end if;
	  end loop;
	  if NB = MAX then
	    return;
	  end if;
	  NB := NB + 1;
	  VUS (NB) := ( BAS, HAUT );
	end if;
        end loop;
      end if;
    end loop;
    if UNIVERSEL and then not AUTRES and then not FAUTE and then DERNIER /= TREE_VOID then	--| LOT 107 (LRM 5.4) : UNIVERSAL_INTEGER,
      ERROR (D (LX_SRCPOS, DERNIER), "MISSING CHOICES (NO OTHERS)");				--| OTHERS EXIGE (b54b01b)
      return;
    end if;
    if AUTRES or else FAUTE or else DBAS = TREE_VOID or else DERNIER = TREE_VOID then
      return;
    end if;
    for I in 2 .. NB loop									--| TRI PAR BORNE BASSE
      for J in reverse 2 .. I loop
        exit when VUS (J - 1).BAS <= VUS (J).BAS;
        ECHANGE := VUS (J);
        VUS (J) := VUS (J - 1);
        VUS (J - 1) := ECHANGE;
      end loop;
    end loop;
    COURANT := DBAS;										--| PREMIERE VALEUR NON COUVERTE
    for I in 1 .. NB loop
      if not U_EQUAL (VUS (I).BAS, COURANT) then
        exit;
      end if;
      COURANT := VUS (I).HAUT + U_VAL (1);
    end loop;
    if COURANT <= DHAUT and then DBAS <= DHAUT then
      ERROR (D (LX_SRCPOS, DERNIER), "MISSING CHOICES (NO OTHERS)");
    end if;
  end CONTROLER_CHOIX_DISCRETS;

  function INCOMPLET_EN_ATTENTE (ITEM : TREE) return BOOLEAN is
    T	: TREE := ITEM;
  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return FALSE;
    end if;
    if T.TY /= DN_INCOMPLETE then
      T := GET_BASE_TYPE (T);
    end if;
    return T.PT = P and then T.TY = DN_INCOMPLETE and then A_ATTRIBUT (XD_FULL_TYPE_SPEC, T)
      and then D (XD_FULL_TYPE_SPEC, T) = TREE_VOID;
  end INCOMPLET_EN_ATTENTE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function DEPEND_DE_DISCRIMINANT (NOM : TREE) return BOOLEAN is

    DESIGNATEUR	: TREE;

    function NOMME_DISCRIMINANT (E : TREE; PROF : NATURAL) return BOOLEAN is
      SEQ	: SEQ_TYPE;
      X	: TREE;
    begin
      if PROF > 20 or else E = TREE_VOID or else E.PT /= P then
        return FALSE;
      end if;
      case E.TY is
        when DN_USED_OBJECT_ID | DN_USED_NAME_ID =>
	return D (SM_DEFN, E).PT = P and then D (SM_DEFN, E).TY = DN_DISCRIMINANT_ID;
        when DN_RANGE =>
	return NOMME_DISCRIMINANT (D (AS_EXP1, E), PROF + 1) or else NOMME_DISCRIMINANT (D (AS_EXP2, E), PROF + 1);
        when DN_PARENTHESIZED | DN_CONVERSION | DN_QUALIFIED | DN_ASSOC | DN_NAMED =>
	return NOMME_DISCRIMINANT (D (AS_EXP, E), PROF + 1);
        when DN_FUNCTION_CALL =>
	X := D (AS_GENERAL_ASSOC_S, E);
	if X /= TREE_VOID and then X.PT = P then
	  SEQ := LIST (X);
	  while not IS_EMPTY (SEQ) loop
	    POP (SEQ, X);
	    if NOMME_DISCRIMINANT (X, PROF + 1) then
	      return TRUE;
	    end if;
	  end loop;
	end if;
	return FALSE;
        when DN_EXP_S | DN_SCALAR_S | DN_GENERAL_ASSOC_S =>
	SEQ := LIST (E);
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if NOMME_DISCRIMINANT (X, PROF + 1) then
	    return TRUE;
	  end if;
	end loop;
	return FALSE;
        when CLASS_TYPE_SPEC =>								--| SOUS-TYPE D'INDICE
	if A_ATTRIBUT (SM_RANGE, E) then
	  return NOMME_DISCRIMINANT (D (SM_RANGE, E), PROF + 1);
	end if;
	return FALSE;
        when others =>
	return FALSE;
      end case;
    end NOMME_DISCRIMINANT;

    function DANS_VARIANTE (COMP_LIST : TREE; COMPOSANT : TREE; DANS : BOOLEAN) return BOOLEAN is
      SEQ, IDS	: SEQ_TYPE;
      DECL, ID	: TREE;
      VARIANT_PART	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return FALSE;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        SEQ := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.TY = DN_VARIABLE_DECL then
	  IDS := LIST (D (AS_SOURCE_NAME_S, DECL));
	  while not IS_EMPTY (IDS) loop
	    POP (IDS, ID);
	    if ID = COMPOSANT then
	      return DANS;
	    end if;
	  end loop;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
        SEQ := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.TY = DN_VARIANT and then DANS_VARIANTE (D (AS_COMP_LIST, DECL), COMPOSANT, TRUE) then
	  return TRUE;
	end if;
        end loop;
      end if;
      return FALSE;
    end DANS_VARIANTE;

    function COMPOSANT_DEPENDANT (COMPOSANT : TREE; ARTICLE : TREE) return BOOLEAN is
      T	: TREE := D (SM_OBJ_TYPE, COMPOSANT);
    begin
      if ARTICLE.PT = P and then ARTICLE.TY = DN_RECORD and then DANS_VARIANTE (D (SM_COMP_LIST, ARTICLE), COMPOSANT, FALSE) then
        return TRUE;
      end if;
      if T /= TREE_VOID and then T.PT = P and then T.TY = DN_CONSTRAINED_ACCESS then		--| ACCES CONTRAINT : LA CONTRAINTE DU
        T := D (SM_DESIG_TYPE, T);								--| DESIGNE (bc3103a)
      end if;
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      elsif T.TY = DN_CONSTRAINED_RECORD then
        return NOMME_DISCRIMINANT (D (SM_NORMALIZED_DSCRMT_S, T), 0);
      elsif T.TY = DN_CONSTRAINED_ARRAY then
        return NOMME_DISCRIMINANT (D (SM_INDEX_SUBTYPE_S, T), 0);
      end if;
      return FALSE;
    end COMPOSANT_DEPENDANT;

    function VARIABLE_NON_CONTRAINTE (PREFIXE : TREE) return BOOLEAN is
      T	: TREE;
      DSCRMTS	: SEQ_TYPE;
      DSCRMT	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return FALSE;
      end if;
      if PREFIXE.TY = DN_ALL then
        return FALSE;
      elsif ( PREFIXE.TY = DN_SELECTED or else PREFIXE.TY = DN_INDEXED )			--| DEREFERENCE IMPLICITE
        and then D (SM_EXP_TYPE, D (AS_NAME, PREFIXE)).PT = P
        and then GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_NAME, PREFIXE))).TY = DN_ACCESS
      then
        return FALSE;
      end if;
      if not EST_VARIABLE (PREFIXE) then
        return FALSE;
      end if;
      T := D (SM_EXP_TYPE, PREFIXE);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
      if PREFIXE.TY = DN_USED_OBJECT_ID and then D (SM_DEFN, PREFIXE).PT = P				--| OBJET GENERIQUE IN OUT : IL PREND LES
        and then D (SM_DEFN, PREFIXE).TY = DN_IN_OUT_ID							--| CONTRAINTES DE L'ACTUEL, SA MARQUE NE
        and then A_ATTRIBUT (XD_REGION, D (SM_DEFN, PREFIXE))						--| CONTRAINT PAS (LRM 12.1.1 ; b85003a)
        and then D (XD_REGION, D (SM_DEFN, PREFIXE)).PT = P
        and then D (XD_REGION, D (SM_DEFN, PREFIXE)).TY = DN_GENERIC_ID
      then
        T := GET_BASE_TYPE (T);
        return T.PT = P and then T.TY = DN_RECORD and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID
          and then D (SM_DISCRIMINANT_S, T).PT = P and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, T)));
      end if;
      if T.TY /= DN_RECORD then
        return FALSE;
      end if;
      if D (SM_DISCRIMINANT_S, T) = TREE_VOID or else D (SM_DISCRIMINANT_S, T).PT /= P then
        return FALSE;
      end if;
      DSCRMTS := LIST (D (SM_DISCRIMINANT_S, T));
      if IS_EMPTY (DSCRMTS) then
        return FALSE;
      end if;
      DSCRMT := HEAD (DSCRMTS);
      return DSCRMT.PT = P and then DSCRMT.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSCRMT) /= TREE_VOID;
    end VARIABLE_NON_CONTRAINTE;

  begin
    if NOM = TREE_VOID or else NOM.PT /= P then
      return FALSE;
    end if;
    case NOM.TY is
      when DN_SELECTED =>
        DESIGNATEUR := D (AS_DESIGNATOR, NOM);
        if DESIGNATEUR.PT = P and then DESIGNATEUR.TY in CLASS_DESIGNATOR
          and then D (SM_DEFN, DESIGNATEUR).PT = P and then D (SM_DEFN, DESIGNATEUR).TY = DN_COMPONENT_ID
          and then A_ATTRIBUT (SM_EXP_TYPE, D (AS_NAME, NOM))
          and then COMPOSANT_DEPENDANT (D (SM_DEFN, DESIGNATEUR), GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_NAME, NOM))))
          and then VARIABLE_NON_CONTRAINTE (D (AS_NAME, NOM))
        then
	return TRUE;
        end if;
        return DEPEND_DE_DISCRIMINANT (D (AS_NAME, NOM));
      when DN_INDEXED | DN_SLICE =>
        return DEPEND_DE_DISCRIMINANT (D (AS_NAME, NOM));
      when DN_USED_OBJECT_ID =>								--| RENOMMAGE D'UN TEL SOUS-COMPOSANT
        if D (SM_DEFN, NOM).PT = P and then D (SM_DEFN, NOM).TY = DN_VARIABLE_ID
          and then DB (SM_RENAMES_OBJ, D (SM_DEFN, NOM))
        then
	return DEPEND_DE_DISCRIMINANT (D (SM_INIT_EXP, D (SM_DEFN, NOM)));
        end if;
        return FALSE;
      when others =>
        return FALSE;
    end case;
  end DEPEND_DE_DISCRIMINANT;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_PRIVATE_TYPE (ITEM : TREE) return Boolean is
	      -- RETURNS TRUE IF ITEM IS PRIVATE
	      -- $$$$ WORRY ABOUT WHAT THIS MEANS
    TYPE_SPEC : constant TREE := GET_BASE_STRUCT (ITEM);

  begin -- IS_PRIVATE_TYPE

    case CLASS_TYPE_SPEC'(TYPE_SPEC.TY) is
      when DN_TASK_SPEC | DN_L_PRIVATE | DN_INCOMPLETE | DN_PRIVATE =>
        return True;
      when DN_ARRAY =>
        case CLASS_TYPE_SPEC (GET_BASE_STRUCT (D (SM_COMP_TYPE, TYPE_SPEC)).TY) is
	when DN_TASK_SPEC | DN_L_PRIVATE | DN_INCOMPLETE | DN_PRIVATE =>
	  return True;
	when others =>
	  return False;
        end case;
      when others =>
        return False;
    end case;
  end IS_PRIVATE_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_INTEGER_TYPE (ITEM : TREE) return Boolean is
    TYPE_SPEC : constant TREE	     := GET_BASE_STRUCT (ITEM);
    TYPE_KIND : constant NODE_NAME := TYPE_SPEC.TY;
  begin
    return TYPE_KIND = DN_INTEGER or TYPE_KIND = DN_UNIVERSAL_INTEGER or TYPE_KIND = DN_ANY_INTEGER;
  end IS_INTEGER_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_REAL_TYPE (ITEM : TREE) return Boolean is
    TYPE_SPEC : constant TREE	     := GET_BASE_STRUCT (ITEM);
    TYPE_KIND : constant NODE_NAME := TYPE_SPEC.TY;
  begin
    return TYPE_KIND = DN_FLOAT or TYPE_KIND = DN_FIXED or TYPE_KIND = DN_UNIVERSAL_REAL or TYPE_KIND = DN_ANY_REAL;
  end IS_REAL_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_SCALAR_TYPE (ITEM : TREE) return Boolean is
    TYPE_SPEC : constant TREE	     := GET_BASE_STRUCT (ITEM);
    TYPE_KIND : constant NODE_NAME := TYPE_SPEC.TY;
  begin
    return TYPE_KIND in CLASS_SCALAR or TYPE_KIND = DN_UNIVERSAL_INTEGER or TYPE_KIND = DN_UNIVERSAL_REAL or TYPE_KIND in DN_ANY_INTEGER .. DN_ANY_REAL;
  end IS_SCALAR_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_BOOLEAN_TYPE (ITEM : TREE) return Boolean is
  begin
	      -- TYPE IS BOOLEAN IF IT IS DERIVED FROM PREDEFINED BOOLEAN
    return GET_ANCESTOR_TYPE (ITEM) = PREDEFINED_BOOLEAN;
  end IS_BOOLEAN_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_UNIVERSAL_TYPE (ITEM : TREE) return Boolean is
    ITEM_KIND : NODE_NAME := ITEM.TY;
  begin
    return ITEM_KIND = DN_UNIVERSAL_INTEGER or ITEM_KIND = DN_UNIVERSAL_REAL or ITEM_KIND = DN_ANY_INTEGER or ITEM_KIND = DN_ANY_REAL;
  end IS_UNIVERSAL_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_NON_UNIVERSAL_TYPE (ITEM : TREE) return Boolean is
  begin
    return not IS_UNIVERSAL_TYPE (ITEM);
  end IS_NON_UNIVERSAL_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_DISCRETE_TYPE (ITEM : TREE) return Boolean is
    BASE_STRUCT : TREE := GET_BASE_STRUCT (ITEM);
  begin
    case BASE_STRUCT.TY is
      when DN_ENUMERATION | DN_INTEGER | DN_UNIVERSAL_INTEGER | DN_ANY_INTEGER =>
        return True;
      when others =>
        return False;
    end case;
  end IS_DISCRETE_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_TASK_TYPE (ITEM : TREE) return Boolean is
    BASE_STRUCT : TREE := GET_BASE_STRUCT (ITEM);
  begin
    return BASE_STRUCT.TY = DN_TASK_SPEC;
  end IS_TASK_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure REQUIRE_ID (ID_KIND : NODE_NAME; EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    DEFINTERP  : DEFINTERP_TYPE;
    NEW_DEFSET : DEFSET_TYPE := EMPTY_DEFSET;
  begin
    if IS_EMPTY (DEFSET) then
      return;
    end if;

    while not IS_EMPTY (DEFSET) loop
      POP (DEFSET, DEFINTERP);
      if D (XD_SOURCE_NAME, GET_DEF (DEFINTERP)).TY = ID_KIND then
        ADD_TO_DEFSET (NEW_DEFSET, DEFINTERP);
      end if;
    end loop;

    DEFSET := NEW_DEFSET;
    if IS_EMPTY (DEFSET) then
      ERROR (D (LX_SRCPOS, EXP), "NAME IS NOT " & NODE_NAME'IMAGE (ID_KIND));
    end if;
  end REQUIRE_ID;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_TYPE_DEF (ITEM : TREE) return Boolean is
    ITEM_KIND : NODE_NAME := D (XD_SOURCE_NAME, ITEM).TY;
  begin
    return ITEM_KIND in CLASS_TYPE_NAME;
  end IS_TYPE_DEF;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_ENTRY_DEF (ITEM : TREE) return Boolean is
  begin
    return D (XD_SOURCE_NAME, ITEM).TY = DN_ENTRY_ID;
  end IS_ENTRY_DEF;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_PROC_OR_ENTRY_DEF (ITEM : TREE) return Boolean is
    SOURCE_NAME_KIND : NODE_NAME := D (XD_SOURCE_NAME, ITEM).TY;
  begin
    if SOURCE_NAME_KIND = DN_PROCEDURE_ID or else SOURCE_NAME_KIND = DN_ENTRY_ID then
      return True;
    elsif SOURCE_NAME_KIND = DN_GENERIC_ID and then D (XD_HEADER, ITEM).TY = DN_PROCEDURE_SPEC then
      return True;
    else
      return False;
    end if;
  end IS_PROC_OR_ENTRY_DEF;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_FUNCTION_OR_ARRAY_DEF (ITEM : TREE) return Boolean is
    ITEM_KIND   : NODE_NAME := D (XD_SOURCE_NAME, ITEM).TY;
    ITEM_STRUCT : TREE;
  begin
    if ITEM_KIND = DN_FUNCTION_ID or ITEM_KIND = DN_OPERATOR_ID or ITEM_KIND = DN_BLTN_OPERATOR_ID then
      return True;
    elsif ITEM_KIND = DN_GENERIC_ID and then D (XD_HEADER, ITEM).TY = DN_FUNCTION_SPEC then
      return True;
    elsif ITEM_KIND in CLASS_OBJECT_NAME then
      ITEM_STRUCT := GET_BASE_STRUCT (D (XD_SOURCE_NAME, ITEM));
      if ITEM_STRUCT.TY = DN_ACCESS then
        ITEM_STRUCT := GET_BASE_STRUCT (D (SM_DESIG_TYPE, ITEM_STRUCT));
      end if;
      return ITEM_STRUCT.TY = DN_ARRAY;
    else
      return False;
    end if;
  end IS_FUNCTION_OR_ARRAY_DEF;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function IS_FUNCTION_OR_ENUMERATION_DEF (ITEM : TREE) return Boolean is
    ITEM_KIND : NODE_NAME := D (XD_SOURCE_NAME, ITEM).TY;
  begin
    if ITEM_KIND = DN_FUNCTION_ID or ITEM_KIND = DN_OPERATOR_ID or ITEM_KIND = DN_BLTN_OPERATOR_ID or ITEM_KIND = DN_ENUMERATION_ID then
      return True;
    else
      return False;
    end if;
  end IS_FUNCTION_OR_ENUMERATION_DEF;

  procedure REQUIRE_NONLIMITED_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_NONLIMITED_TYPE is new REQ_TYPE_XXX (IS_NONLIMITED_TYPE, "NONLIMITED TYPE REQUIRED");
  begin
    N_REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
  end REQUIRE_NONLIMITED_TYPE;
  procedure REQUIRE_INTEGER_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_INTEGER_TYPE is new REQ_TYPE_XXX (IS_INTEGER_TYPE, "INTEGER TYPE REQUIRED");
  begin
    N_REQUIRE_INTEGER_TYPE (EXP, TYPESET);
  end REQUIRE_INTEGER_TYPE;
  procedure REQUIRE_BOOLEAN_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_BOOLEAN_TYPE is new REQ_TYPE_XXX (IS_BOOLEAN_TYPE, "BOOLEAN TYPE REQUIRED");
  begin
    N_REQUIRE_BOOLEAN_TYPE (EXP, TYPESET);
  end REQUIRE_BOOLEAN_TYPE;
  procedure REQUIRE_REAL_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_REAL_TYPE is new REQ_TYPE_XXX (IS_REAL_TYPE, "REAL TYPE REQUIRED");
  begin
    N_REQUIRE_REAL_TYPE (EXP, TYPESET);
  end REQUIRE_REAL_TYPE;
  procedure REQUIRE_SCALAR_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_SCALAR_TYPE is new REQ_TYPE_XXX (IS_SCALAR_TYPE, "SCALAR TYPE REQUIRED");
  begin
    N_REQUIRE_SCALAR_TYPE (EXP, TYPESET);
  end REQUIRE_SCALAR_TYPE;
  procedure REQUIRE_UNIVERSAL_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_UNIVERSAL_TYPE is new REQ_TYPE_XXX (IS_UNIVERSAL_TYPE, "UNIVERSAL TYPE REQUIRED");
  begin
    N_REQUIRE_UNIVERSAL_TYPE (EXP, TYPESET);
  end REQUIRE_UNIVERSAL_TYPE;
  procedure REQUIRE_NON_UNIVERSAL_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_NON_UNIVERSAL_TYPE is new REQ_TYPE_XXX (IS_NON_UNIVERSAL_TYPE, "NON-UNIVERSAL TYPE REQUIRED");
  begin
    N_REQUIRE_NON_UNIVERSAL_TYPE (EXP, TYPESET);
  end REQUIRE_NON_UNIVERSAL_TYPE;
  procedure REQUIRE_DISCRETE_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_DISCRETE_TYPE is new REQ_TYPE_XXX (IS_DISCRETE_TYPE, "DISCRETE TYPE REQUIRED");
  begin
    N_REQUIRE_DISCRETE_TYPE (EXP, TYPESET);
  end REQUIRE_DISCRETE_TYPE;
  procedure REQUIRE_TASK_TYPE (EXP : TREE; TYPESET : in out TYPESET_TYPE) is
    procedure N_REQUIRE_TASK_TYPE is new REQ_TYPE_XXX (IS_TASK_TYPE, "TASK TYPE REQUIRED");
  begin
    N_REQUIRE_TASK_TYPE (EXP, TYPESET);
  end REQUIRE_TASK_TYPE;
  procedure REQUIRE_TYPE_DEF (EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    procedure N_REQUIRE_TYPE_DEF is new REQ_DEF_XXX (IS_TYPE_DEF, "TYPE OR SUBTYPE NAME REQUIRED");
  begin
    N_REQUIRE_TYPE_DEF (EXP, DEFSET);
  end REQUIRE_TYPE_DEF;
  procedure REQUIRE_ENTRY_DEF (EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    procedure N_REQUIRE_ENTRY_DEF is new REQ_DEF_XXX (IS_ENTRY_DEF, "ENTRY NAME REQUIRED");
  begin
    N_REQUIRE_ENTRY_DEF (EXP, DEFSET);
  end REQUIRE_ENTRY_DEF;
  procedure REQUIRE_PROC_OR_ENTRY_DEF (EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    procedure N_REQUIRE_PROC_OR_ENTRY_DEF is new REQ_DEF_XXX (IS_PROC_OR_ENTRY_DEF, "PROCEDURE OR ENTRY NAME REQUIRED");
  begin
    N_REQUIRE_PROC_OR_ENTRY_DEF (EXP, DEFSET);
  end REQUIRE_PROC_OR_ENTRY_DEF;
  procedure REQUIRE_FUNCTION_OR_ARRAY_DEF (EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    procedure N_REQUIRE_FUNCTION_OR_ARRAY_DEF is new REQ_DEF_XXX (IS_FUNCTION_OR_ARRAY_DEF, "FUNCTION OR ARRAY OR ACCESS ARRAY REQUIRED");
  begin
    N_REQUIRE_FUNCTION_OR_ARRAY_DEF (EXP, DEFSET);
  end REQUIRE_FUNCTION_OR_ARRAY_DEF;
  procedure REQUIRE_FUNCTION_OR_ENUMERATION_DEF (EXP : TREE; DEFSET : in out DEFSET_TYPE) is
    procedure N_REQUIRE_FUNCTION_OR_ENUMERATION_DEF is new REQ_DEF_XXX (IS_FUNCTION_OR_ENUMERATION_DEF, "FUNCTION OR ENUMERATION LITERAL REQUIRED");
  begin
    N_REQUIRE_FUNCTION_OR_ENUMERATION_DEF (EXP, DEFSET);
  end REQUIRE_FUNCTION_OR_ENUMERATION_DEF;

    --|----------------------------------------------------------------------------------------------
end REQ_UTIL;
