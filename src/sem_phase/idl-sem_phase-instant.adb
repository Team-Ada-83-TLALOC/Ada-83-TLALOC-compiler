------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)
    --|----------------------------------------------------------------------------------------------
    --| INSTANT
    --|----------------------------------------------------------------------------------------------
package body INSTANT is
  use DEF_UTIL;
  use VIS_UTIL;
  use MAKE_NOD;
  use GEN_SUBS;
  use HOM_UNIT;
  use EXP_TYPE, EXPRESO;
  use REQ_UTIL;
  use SET_UTIL;
  use NOD_WALK;

  SOUS_TYPES_ACTUELS	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LOT 99 : COUPLES (SPEC DU FORMEL
												--| TYPE, SOUS-TYPE ACTUEL) (LRM 12.3.4)

  type FORMAL_ARRAY_DATA is record
    ID	 : TREE;
    SYM	 : TREE;
    ACTUAL : TREE;
  end record;

  type FORMAL_ARRAY_TYPE is array (Positive range <>) of FORMAL_ARRAY_DATA;

  MAX_ARCS	: constant	:= 4000;							--| LOT 95 : ARCS "LE GENERIQUE E INSTANCIE
  type ARC_TYPE is record								--| LE GENERIQUE X" (SPECIFICATION OU CORPS),
    E, X	: TREE;									--| RELEVES AU PARCOURS : UNE INSTANCIATION
  end record;										--| CIRCULAIRE EST ILLEGALE (LRM 12.3)
  ARCS		: array (1 .. MAX_ARCS) of ARC_TYPE;
  NB_ARCS	: NATURAL	:= 0;

  procedure RESOLVE_GENERIC_FORMALS (NODE_HASH : in out NODE_HASH_TYPE; GENERIC_PARAM_S : TREE; GENERAL_ASSOC_S : TREE; NEW_DECL_S : out TREE; H : H_TYPE);

  function COUNT_GENERIC_FORMALS (ITEM_S : TREE) return Natural;

  procedure SPREAD_GENERIC_FORMALS (ITEM_S : TREE; FORMAL : out FORMAL_ARRAY_TYPE);

  procedure WALK_GENERIC_ACTUAL (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : in out TREE; H : H_TYPE);

  procedure CONSTRUCT_INSTANCE_DECL (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : TREE; NEW_DECL_LIST : in out SEQ_TYPE; H : H_TYPE);

  procedure FIX_DECLS_AND_SUBSTITUTE (DECL_S : TREE; NODE_HASH : in out NODE_HASH_TYPE; H : H_TYPE);

      --|-------------------------------------------------------------------------------------------
      --|
        -- $$$$ SHOULDN'T BE HERE
  function LENGTH (L : SEQ_TYPE) return Natural is
    TEMP  : SEQ_TYPE := L;
    COUNT : Natural  := 0;
  begin
    while not IS_EMPTY (TEMP) loop
      COUNT := COUNT + 1;
      TEMP  := TAIL (TEMP);
    end loop;
    return COUNT;
  end LENGTH;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --| LOT 95 : CIBLE EST-ELLE ATTEINTE DEPUIS DEPART PAR LES ARCS D'INSTANCIATION ?
  function ATTEINT ( DEPART, CIBLE :TREE; PROFONDEUR :NATURAL ) return BOOLEAN is
  begin
    if DEPART = CIBLE then
      return TRUE;
    end if;
    if PROFONDEUR = 0 then
      return FALSE;
    end if;
    for I in 1 .. NB_ARCS loop
      if ARCS( I ).E = DEPART and then ATTEINT( ARCS( I ).X, CIBLE, PROFONDEUR - 1 ) then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end ATTEINT;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure WALK_INSTANTIATION (UNIT_ID : TREE; INSTANTIATION : TREE; H : H_TYPE) is
    GEN_ASSOC_S : constant TREE := D (AS_GENERAL_ASSOC_S, INSTANTIATION);
    NAME	      : TREE	  := D (AS_NAME, INSTANTIATION);

    UNIT_DEF   : constant TREE := GET_DEF_FOR_ID (UNIT_ID);
    GENERIC_ID : TREE;
    NODE_HASH  : NODE_HASH_TYPE;
    NEW_DECL_S : TREE;
    UNIT_SPEC  : TREE;

    function  CIRCULAIRE ( GEN :TREE ) return BOOLEAN is					--| LOT 95 : INSTANCE D'UN GENERIQUE QUI
      REGION	: TREE	:= H.REGION_DEF;							--| CONDUIT A UN GENERIQUE ENGLOBANT
      ENGLOBANT	: TREE;									--| (LRM 12.3 ; bc3009a) ; SINON L'ARC
      PROCHE	: TREE	:= TREE_VOID;							--| ENGLOBANT LE PLUS PROCHE -> GEN EST NOTE
    begin
      while REGION /= TREE_VOID and then A_ATTRIBUT (XD_SOURCE_NAME, REGION) loop
        ENGLOBANT := D (XD_SOURCE_NAME, REGION);
        if ENGLOBANT.TY = DN_GENERIC_ID then
	  if ATTEINT (GEN, ENGLOBANT, 20) then
	    return TRUE;
	  end if;
	  if PROCHE = TREE_VOID then
	    PROCHE := ENGLOBANT;
	  end if;
        end if;
        exit when not A_ATTRIBUT (XD_REGION_DEF, REGION);
        REGION := D (XD_REGION_DEF, REGION);
      end loop;
      if PROCHE /= TREE_VOID and then NB_ARCS < MAX_ARCS then
        NB_ARCS := NB_ARCS + 1;
        ARCS (NB_ARCS) := (E => PROCHE, X => GEN);
      end if;
      return FALSE;
    end CIRCULAIRE;

  begin

	      -- RESOLVE THE GENERIC UNIT NAME
    NAME := WALK_NAME (DN_GENERIC_ID, NAME);
    D (AS_NAME, INSTANTIATION, NAME);
    GENERIC_ID := GET_NAME_DEFN (NAME);

	      -- QUIT IF NO GENERIC UNIT WAS FOUND
    if GENERIC_ID = TREE_VOID then
      return;
    end if;
    if CIRCULAIRE (GENERIC_ID) then								--| LOT 95
      ERROR (D (LX_SRCPOS, NAME), "GENERIC UNIT INSTANTIATED WITHIN ITSELF");
      return;
    end if;

	      -- SUBSTITUTE INSTANCE NAME FOR GENERIC NAME
    INSERT_NODE_HASH (NODE_HASH, UNIT_ID, GENERIC_ID);

	      -- WITHIN THE NEW REGION
    declare
      H : H_TYPE := WALK_INSTANTIATION.H;
      S : S_TYPE;
    begin
      ENTER_REGION (UNIT_DEF, H, S);
      H.IS_IN_SPEC := False;

		    -- BUT REGION NAME NOT VISIBLE AS ENCLOSING REGION WHILE
		    -- ... RESOLVING FORMALS
      DI (XD_LEX_LEVEL, UNIT_DEF, 0);

		    -- RESOLVE FORMAL PARAMETERS
      RESOLVE_GENERIC_FORMALS (NODE_HASH, D (SM_GENERIC_PARAM_S, GENERIC_ID), GEN_ASSOC_S, NEW_DECL_S, H);
      D (SM_DECL_S, INSTANTIATION, NEW_DECL_S);

		    -- LOT 70 (TEMPS 2C) : PLUS DE MODELE PARTAGE, TOUTE INSTANCE EST COMPILEE PAR COPIE (OU, POUR
		    -- UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION, FABRIQUEE PAR L'EXPANSEUR) : UN TYPE FORMEL
		    -- DESIGNE L'ACTUEL (LRM 12.3)
      FORMELS_TYPES_A_L_ACTUEL (NEW_DECL_S, NODE_HASH);

		    -- CONSTRUCT NEW UNIT SPEC
      UNIT_SPEC := D (SM_SPEC, GENERIC_ID);
      if UNIT_SPEC.TY = DN_PACKAGE_SPEC then
        declare
	DECL_S1 : TREE := D (AS_DECL_S1, UNIT_SPEC);
	DECL_S2 : TREE := D (AS_DECL_S2, UNIT_SPEC);
        begin
				-- RESTORE VISIBILITY OF NEW UNIT
	DI (XD_LEX_LEVEL, UNIT_DEF, H.LEX_LEVEL);
	MAKE_DEF_VISIBLE (UNIT_DEF);

	H.IS_IN_SPEC := True;
	FIX_DECLS_AND_SUBSTITUTE (DECL_S1, NODE_HASH, H);
	H.IS_IN_SPEC := False;
	FIX_DECLS_AND_SUBSTITUTE (DECL_S2, NODE_HASH, H);
        end;
      elsif UNIT_SPEC.TY = DN_TASK_SPEC then
        H.IS_IN_SPEC := True;
      end if;
      SUBSTITUTE (UNIT_SPEC, NODE_HASH, H);
      D (SM_SPEC, UNIT_ID, UNIT_SPEC);

		    -- COPIE DU CORPS GENERIQUE (TOUT DE SUITE S'IL EST ANALYSE, SINON QUAND IL LE SERA)
      COPIER_CORPS_GENERIQUE (UNIT_ID, GENERIC_ID, NODE_HASH, H);

      LEAVE_REGION (UNIT_DEF, S);
    end;
  end WALK_INSTANTIATION;

			-----------------------
  procedure		RESOLVE_GENERIC_FORMALS	( NODE_HASH :in out NODE_HASH_TYPE;
						  GENERIC_PARAM_S :TREE; GENERAL_ASSOC_S :TREE;
						  NEW_DECL_S :out TREE; H : H_TYPE)
  is			-----------------------

    FORMAL_COUNT : constant Natural := COUNT_GENERIC_FORMALS (GENERIC_PARAM_S);

    ACTUAL_LIST	: SEQ_TYPE := LIST (GENERAL_ASSOC_S);
    ACTUAL	: TREE;
    ACTUAL_SYM	: TREE;
    ACTUAL_EXP	: TREE;
    NEW_ACTUAL_LIST : SEQ_TYPE := (TREE_NIL, TREE_NIL);

    ACTUAL_SUB	: Natural  := 0;
    FORMAL_SUB	: Natural  := 0;
    FIRST_NAMED_SUB : Natural  := 0;
    NEW_DECL_LIST	: SEQ_TYPE := (TREE_NIL, TREE_NIL);
    UNIT_DESC	: TREE;

    FORMAL	 : FORMAL_ARRAY_TYPE (1 .. FORMAL_COUNT);
    ACTUAL_TO_FORMAL : array (1 .. LENGTH( ACTUAL_LIST ) ) of Natural := (others => 0);
  begin

	      -- SPREAD THE FORMAL PARAMETERS
    SPREAD_GENERIC_FORMALS (GENERIC_PARAM_S, FORMAL);

	      -- FOR EACH POSITIONAL ACTUAL
    while not IS_EMPTY (ACTUAL_LIST) and then HEAD (ACTUAL_LIST).TY /= DN_ASSOC loop
      POP (ACTUAL_LIST, ACTUAL);

		    -- IF THERE ARE TOO MANY POSITIONALS
      ACTUAL_SUB := ACTUAL_SUB + 1;
      if ACTUAL_SUB > FORMAL'LAST then

			  -- PUT OUT ERROR
        ERROR (D (LX_SRCPOS, ACTUAL), "TOO MANY ACTUALS");

			  -- ELSE
      else

			  -- SAVE ACTUAL
        ACTUAL_TO_FORMAL (ACTUAL_SUB) := ACTUAL_SUB;
        FORMAL (ACTUAL_SUB).ACTUAL    := ACTUAL;
      end if;
    end loop;
    FIRST_NAMED_SUB := ACTUAL_SUB + 1;

	      -- FOR EACH ACTUAL FOLLOWING THE POSITIONALS
    while not IS_EMPTY (ACTUAL_LIST) loop
      POP (ACTUAL_LIST, ACTUAL);
      ACTUAL_SUB := ACTUAL_SUB + 1;

		    -- CHECK THAT IT IS NAMED AND GET SYMBOL
      if ACTUAL.TY /= DN_ASSOC then
        ERROR (D (LX_SRCPOS, ACTUAL), "POSITIONAL PARAMETER AFTER NAMED");
      else
        ACTUAL_SYM := D (LX_SYMREP, D (AS_USED_NAME, ACTUAL));
        if VIS_UTIL.EST_MASQUE (D (AS_USED_NAME, ACTUAL)) then null; end if;			--| LOT 101 (LRM 8.3(16))

			  -- SEARCH FORMALS FOR (UNIQUE) MATCHING ID
        FORMAL_SUB := 0;
        for I in FIRST_NAMED_SUB .. FORMAL'LAST loop
	if ACTUAL_SYM = FORMAL (I).SYM then
	  if FORMAL_SUB = 0 then
	    FORMAL_SUB := I;
	  else
	    ERROR (D (LX_SRCPOS, ACTUAL), "AMBIGUOUS GENERIC ARGUMENT ASSOC");
	    FORMAL_SUB := 0;
	    exit;
	  end if;
	end if;
        end loop;

			  -- IF OK MATCH, SAVE ACTUAL
        if FORMAL_SUB = 0 then
	ERROR (D (LX_SRCPOS, ACTUAL), "NO MATCHING GENERIC FORMAL");
        else
	ACTUAL_TO_FORMAL (ACTUAL_SUB) := FORMAL_SUB;
	FORMAL (FORMAL_SUB).ACTUAL	:= ACTUAL;
        end if;
      end if;
    end loop;

	      -- RESOLVE THE ACTUAL PARAMETERS
	      -- FOR EACH FORMAL
    for I in FORMAL'RANGE loop
      ACTUAL := FORMAL (I).ACTUAL;

		    -- IF AN ACTUAL WAS EXPLICITLY GIVEN
      if ACTUAL /= TREE_VOID then

			  -- STRIP NAME FROM ARGUMENT ASSOCIATION
        if ACTUAL.TY = DN_ASSOC then
	ACTUAL_EXP := D (AS_EXP, ACTUAL);
				-- FIXUP USED_NAME_ID
	declare
	  USED_NAME : TREE := D (AS_USED_NAME, ACTUAL);
	begin
	  if USED_NAME.TY = DN_USED_OBJECT_ID then
	    D (AS_USED_NAME, ACTUAL, MAKE_USED_NAME_ID_FROM_OBJECT (USED_NAME));
	  elsif USED_NAME.TY = DN_STRING_LITERAL then
	    D (AS_USED_NAME, ACTUAL, MAKE_USED_OP_FROM_STRING (USED_NAME));
	  end if;
	end;
	D (SM_DEFN, D (AS_USED_NAME, ACTUAL), TREE_VOID);
        else
	ACTUAL_EXP := ACTUAL;
        end if;

			  -- AND RESOLVE THE ACTUAL
        if ACTUAL_EXP.TY = DN_STRING_LITERAL and then FORMAL (I).ID.TY in CLASS_SUBPROG_NAME then
	ACTUAL_EXP := MAKE_USED_OP_FROM_STRING (ACTUAL_EXP);
        end if;
        WALK_GENERIC_ACTUAL (NODE_HASH, FORMAL (I).ID, ACTUAL_EXP, H);

			  -- ELSE -- SINCE NO ACTUAL WAS GIVEN
      else

			  -- IN CASE NO DEFAULT, USE VOID ACTUAL_EXP
        ACTUAL_EXP := TREE_VOID;

			  -- IF PARAMETER IS OBJECT WITH DEFAULT
        if FORMAL (I).ID.TY = DN_IN_ID and then D (SM_INIT_EXP, FORMAL (I).ID) /= TREE_VOID then

				-- USE THE DEFAULT
	ACTUAL_EXP := D (SM_INIT_EXP, FORMAL (I).ID);
	SUBSTITUTE (ACTUAL_EXP, NODE_HASH, H);

				-- ELSE IF PARAMETER IS SUBPROGRAM WITH DEFAULT
        elsif FORMAL (I).ID.TY in CLASS_SUBPROG_NAME and then D (SM_UNIT_DESC, FORMAL (I).ID).TY /= DN_NO_DEFAULT then

				-- IF IT IS A NAME DEFAULT
	UNIT_DESC := D (SM_UNIT_DESC, FORMAL (I).ID);
	if UNIT_DESC.TY = DN_NAME_DEFAULT then

				        -- USE THE (ALREADY RESOLVED) NAME
	  ACTUAL_EXP := D (AS_NAME, UNIT_DESC);
	  SUBSTITUTE (ACTUAL_EXP, NODE_HASH, H);

				        -- ELSE -- SINCE IT IS A BOX DEFAULT
	else

				        -- CONSTRUCT NAME TO RESOLVE
	  if FORMAL (I).ID.TY = DN_OPERATOR_ID then
	    ACTUAL_EXP := MAKE_USED_OP (LX_SYMREP => D (LX_SYMREP, FORMAL (I).ID), LX_SRCPOS => D (LX_SRCPOS, GENERAL_ASSOC_S));
	  else
	    ACTUAL_EXP := MAKE_USED_OBJECT_ID (LX_SYMREP => D (LX_SYMREP, FORMAL (I).ID), LX_SRCPOS => D (LX_SRCPOS, GENERAL_ASSOC_S));
	  end if;

				        -- AND RESOLVE IT
	  WALK_GENERIC_ACTUAL (NODE_HASH, FORMAL (I).ID, ACTUAL_EXP, H);
	end if;

				-- ELSE -- SINCE NO DEFAULT GIVEN
        else
	ERROR (D (LX_SRCPOS, GENERAL_ASSOC_S), "NO VALUE GIVEN FOR GENERIC PARAMETER - " & PRINT_NAME (FORMAL (I).SYM));
        end if;
      end if;

		    -- CONSTRUCT DECLARATION FOR GENERIC ACTUAL
      CONSTRUCT_INSTANCE_DECL (NODE_HASH, FORMAL (I).ID, ACTUAL_EXP, NEW_DECL_LIST, H);

		    -- AND UPDATE ACTUAL
      ACTUAL := FORMAL (I).ACTUAL;
      if ACTUAL.TY = DN_ASSOC then
        D (AS_EXP, ACTUAL, ACTUAL_EXP);
      else
        FORMAL (I).ACTUAL := ACTUAL_EXP;
      end if;
    end loop;

	      -- CONSTRUCT AND SAVE LIST OF RESOLVED ACTUALS
    for I in ACTUAL_TO_FORMAL'RANGE loop
      if ACTUAL_TO_FORMAL (I) /= 0 then
        NEW_ACTUAL_LIST := APPEND (NEW_ACTUAL_LIST, FORMAL (ACTUAL_TO_FORMAL (I)).ACTUAL);
      end if;
    end loop;
    LIST (GENERAL_ASSOC_S, NEW_ACTUAL_LIST);

    NEW_DECL_S := MAKE_DECL_S (LIST => NEW_DECL_LIST);
  end RESOLVE_GENERIC_FORMALS;
      --|-------------------------------------------------------------------------------------------
      --|
  function COUNT_GENERIC_FORMALS (ITEM_S : TREE) return Natural is
    ITEM_LIST  : SEQ_TYPE := LIST (ITEM_S);
    ITEM	     : TREE;
    ITEM_KIND  : NODE_NAME;
    ITEM_COUNT : Natural  := 0;
  begin

	      -- FOR EACH ELEMENT OF GENERIC FORMAL DECLARATION LIST
    while not IS_EMPTY (ITEM_LIST) loop
      POP (ITEM_LIST, ITEM);

		    -- IF IT IS AN IN OR AN IN OUT DECLARATION
      ITEM_KIND := ITEM.TY;
      if ITEM_KIND = DN_IN or ITEM_KIND = DN_IN_OUT then

			  -- ADD THE NUMBER OF DECLARED IDENTIFIERS
        ITEM_COUNT := ITEM_COUNT + LENGTH (LIST (D (AS_SOURCE_NAME_S, ITEM)));

			  -- ELSE IF IT IS ANYTHING ELSE OTHER THAN A PRAGMA
      elsif ITEM_KIND /= DN_PRAGMA then

			  -- ADD ONE DECLARATION
        ITEM_COUNT := ITEM_COUNT + 1;
      end if;
    end loop;

	      -- RETURN THE COUNT
    return ITEM_COUNT;
  end COUNT_GENERIC_FORMALS;
      --|-------------------------------------------------------------------------------------------
      --|
  procedure SPREAD_GENERIC_FORMALS (ITEM_S : TREE; FORMAL : out FORMAL_ARRAY_TYPE) is
    ITEM_LIST  : SEQ_TYPE := LIST (ITEM_S);
    ITEM	     : TREE;
    ITEM_KIND  : NODE_NAME;
    ID_LIST    : SEQ_TYPE;
    ID	     : TREE;
    ITEM_COUNT : Natural  := 0;

  begin

	      -- FOR EACH ELEMENT OF GENERIC FORMAL DECLARATION LIST
    while not IS_EMPTY (ITEM_LIST) loop
      POP (ITEM_LIST, ITEM);

		    -- IF IT IS AN IN OR AN IN-OUT DECLARATION
      ITEM_KIND := ITEM.TY;
      if ITEM_KIND = DN_IN or ITEM_KIND = DN_IN_OUT then

			  -- FOR EACH DECLARED IDENTIFIER
        ID_LIST := LIST (D (AS_SOURCE_NAME_S, ITEM));
        while not IS_EMPTY (ID_LIST) loop
	POP (ID_LIST, ID);

				-- FILL IN DATA FOR IN OR IN-OUT PARAMETER
	ITEM_COUNT	       := ITEM_COUNT + 1;
	FORMAL (ITEM_COUNT).ID     := ID;
	FORMAL (ITEM_COUNT).SYM    := D (LX_SYMREP, ID);
	FORMAL (ITEM_COUNT).ACTUAL := TREE_VOID;
        end loop;

			  -- ELSE IF IT IS ANYTHING ELSE OTHER THAN A PRAGMA
      elsif ITEM_KIND /= DN_PRAGMA then

			  -- FILL IN DATA FOR FORMAL TYPE OR FORMAL SUBPROGRAM
        ITEM_COUNT		     := ITEM_COUNT + 1;
        ID		     := D (AS_SOURCE_NAME, ITEM);
        FORMAL (ITEM_COUNT).ID     := ID;
        FORMAL (ITEM_COUNT).SYM    := D (LX_SYMREP, ID);
        FORMAL (ITEM_COUNT).ACTUAL := TREE_VOID;
      end if;
    end loop;
  end SPREAD_GENERIC_FORMALS;
      --|-------------------------------------------------------------------------------------------
      --|
      --|-------------------------------------------------------------------------------------------
      --| LOT 95 : CONCORDANCE DE L'ACTUEL D'UN TYPE FORMEL ET DU FORMEL (LRM 12.3.2 A 12.3.5).  UN TYPE
      --| FORMEL DEJA ASSOCIE (INDICE, COMPOSANT, DESIGNE, DISCRIMINANT D'UN FORMEL SUIVANT) VAUT SON ACTUEL,
      --| PAR NODE_HASH.  SEULS LES TYPES DE BASE ET LE CARACTERE CONTRAINT OU NON SONT CONTROLES ICI : L'EGALITE
      --| DES CONTRAINTES SE VERIFIE A L'INSTANCIATION (CONSTRAINT_ERROR, cc3407a).  LA REGLE DE 12.3.2 SUR
      --| L'ACTUEL NON CONTRAINT D'UN FORMEL SANS DISCRIMINANTS DEPEND DE L'USAGE DU FORMEL (VARIABLE,
      --| COMPOSANT, ALLOCATEUR) : ELLE N'EST PAS CONTROLEE (cc1111a, bc3205a).
  procedure VERIFIER_ACTUEL_TYPE (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : TREE) is
    FS	: constant TREE	:= D (SM_TYPE_SPEC, FORMAL_ID);				--| SOUS-TYPE FORMEL
    DEFN	: TREE;
    ACT	: TREE;									--| SOUS-TYPE ACTUEL
    FB	: TREE;									--| STRUCTURES DE BASE
    AB	: TREE;

    procedure SIGNALER (MSG : STRING) is
    begin
      ERROR (D (LX_SRCPOS, ACTUAL_EXP), MSG);
    end SIGNALER;

    function EST_TYPE (T : TREE) return BOOLEAN is
    begin
      return T /= TREE_VOID and then T.PT = P and then T.TY in CLASS_TYPE_SPEC;
    end EST_TYPE;

    function IMAGE (F : TREE) return TREE is					--| UN FORMEL ASSOCIE : LA BASE DE L'ACTUEL
      X	: TREE;
    begin
      if not EST_TYPE (F) then
        return F;
      end if;
      X := GET_BASE_STRUCT (F);
      SEARCH_NODE_HASH (NODE_HASH, X);
      if X /= GET_BASE_STRUCT (F) then
        return X;
      end if;
      X := GET_BASE_TYPE (F);
      SEARCH_NODE_HASH (NODE_HASH, X);
      if X /= GET_BASE_TYPE (F) then
        return X;
      end if;
      return F;
    end IMAGE;

    function MEME_BASE (F, A : TREE) return BOOLEAN is
      FI	: constant TREE	:= IMAGE (F);
    begin
      if not EST_TYPE (FI) or else not EST_TYPE (A) then
        return TRUE;									--| EN ERREUR AILLEURS
      end if;
      return GET_BASE_TYPE (FI) = GET_BASE_TYPE (A) or else GET_BASE_STRUCT (FI) = GET_BASE_STRUCT (A);
    end MEME_BASE;

    function SOUS_TYPE_ACTUEL (F : TREE) return TREE is				--| LOT 99 : LE DERNIER ACTUEL ASSOCIE
      SEQ	: SEQ_TYPE	:= SOUS_TYPES_ACTUELS;					--| A UN FORMEL TYPE, OU F
      X, Y	: TREE;
      R	: TREE	:= F;
    begin
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        POP (SEQ, Y);
        if X = F then
	R := Y;
        end if;
      end loop;
      return R;
    end SOUS_TYPE_ACTUEL;

    function MEME_SOUS_TYPE (F, A : TREE) return BOOLEAN is				--| MEME BASE ; COMPOSITES TOUS DEUX
      FI	: TREE	:= F;								--| CONTRAINTS OU TOUS DEUX NON CONTRAINTS
    begin
      if not MEME_BASE (F, A) then
        return FALSE;
      end if;
      FI := SOUS_TYPE_ACTUEL (F);							--| LOT 99 : UN FORMEL DEJA ASSOCIE VAUT
											--| LE SOUS-TYPE ACTUEL (LRM 12.3.4 ;
											--| bc3405b)
      if FI = A or else not EST_TYPE (FI) or else not EST_TYPE (A) or else IMAGE (FI) /= FI
        or else FI.TY in CLASS_SCALAR or else A.TY in CLASS_SCALAR
      then
        return TRUE;
      end if;
      return (FI.TY in CLASS_CONSTRAINED) = (A.TY in CLASS_CONSTRAINED);
    end MEME_SOUS_TYPE;

    function DISCRIMINANTS (T : TREE) return SEQ_TYPE is				--| LES IDS DE DISCRIMINANT, A PLAT
      RESULT	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
      LD, LI	: SEQ_TYPE;
      DD, XI	: TREE;
    begin
      if not EST_TYPE (T) or else not A_ATTRIBUT (SM_DISCRIMINANT_S, T) or else D (SM_DISCRIMINANT_S, T) = TREE_VOID then
        return RESULT;
      end if;
      LD := LIST (D (SM_DISCRIMINANT_S, T));
      while not IS_EMPTY (LD) loop
        POP (LD, DD);
        if DD.TY = DN_DSCRMT_DECL then
	LI := LIST (D (AS_SOURCE_NAME_S, DD));
	while not IS_EMPTY (LI) loop
	  POP (LI, XI);
	  RESULT := APPEND (RESULT, XI);
	end loop;
        end if;
      end loop;
      return RESULT;
    end DISCRIMINANTS;

    procedure VERIFIER_PRIVE is							--| LRM 12.3.2
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if FS.TY = DN_PRIVATE and then not IS_NONLIMITED_TYPE (ACT) then
        SIGNALER ("NONLIMITED TYPE REQUIRED AS ACTUAL FOR NONLIMITED PRIVATE FORMAL");
        return;
      end if;
      LF := DISCRIMINANTS (FS);
      if not IS_EMPTY (LF) then
        if ACT.TY in CLASS_CONSTRAINED then
	SIGNALER ("UNCONSTRAINED ACTUAL REQUIRED FOR FORMAL WITH DISCRIMINANTS");
	return;
        end if;
        if ACT.TY = DN_RECORD or else ACT.TY in CLASS_PRIVATE_SPEC then
	LA := DISCRIMINANTS (ACT);
        else
	LA := (TREE_NIL, TREE_NIL);
        end if;
        while not IS_EMPTY (LF) and then not IS_EMPTY (LA) loop
	POP (LF, XF);
	POP (LA, XA);
	if not MEME_BASE (D (SM_OBJ_TYPE, XF), D (SM_OBJ_TYPE, XA)) then
	  SIGNALER ("DISCRIMINANT TYPES OF ACTUAL AND FORMAL DIFFER");
	  return;
	end if;
        end loop;
        if not IS_EMPTY (LF) or else not IS_EMPTY (LA) then
	SIGNALER ("ACTUAL AND FORMAL HAVE DIFFERENT NUMBERS OF DISCRIMINANTS");
        end if;
      else
        REQ_UTIL.CONTROLER_ACTUEL_NON_CONTRAINT (FS, ACT, ACTUAL_EXP);			--| LOT 99 (LRM 12.3.2)
      end if;
    end VERIFIER_PRIVE;

    procedure VERIFIER_TABLEAU is							--| LRM 12.3.4
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
      CONTRAINT	: constant BOOLEAN	:= FS.TY = DN_CONSTRAINED_ARRAY;
    begin
      if AB.TY /= DN_ARRAY then
        SIGNALER ("ARRAY TYPE REQUIRED AS GENERIC ACTUAL");
        return;
      end if;
      if CONTRAINT /= (ACT.TY = DN_CONSTRAINED_ARRAY) and then ACT.TY not in CLASS_PRIVATE_SPEC then	--| VUE PRIVEE D'UN TABLEAU (c74302b)
        SIGNALER ("ACTUAL AND FORMAL ARRAYS MUST BE BOTH CONSTRAINED OR BOTH UNCONSTRAINED");
        return;
      end if;
      LF := LIST (D (SM_INDEX_S, FB));
      LA := LIST (D (SM_INDEX_S, AB));
      while not IS_EMPTY (LF) and then not IS_EMPTY (LA) loop
        POP (LF, XF);
        POP (LA, XA);
        if not MEME_BASE (D (SM_TYPE_SPEC, XF), D (SM_TYPE_SPEC, XA)) then
	SIGNALER ("INDEX SUBTYPES OF ACTUAL AND FORMAL DIFFER");
	return;
        end if;
      end loop;
      if not IS_EMPTY (LF) or else not IS_EMPTY (LA) then
        SIGNALER ("ACTUAL AND FORMAL ARRAYS HAVE DIFFERENT DIMENSIONS");
        return;
      end if;
      if not MEME_SOUS_TYPE (D (SM_COMP_TYPE, FB), D (SM_COMP_TYPE, AB)) then
        SIGNALER ("COMPONENT SUBTYPES OF ACTUAL AND FORMAL DIFFER");
      end if;
    end VERIFIER_TABLEAU;

  begin
    if not EST_TYPE (FS) or else ACTUAL_EXP = TREE_VOID then
      return;
    end if;
    DEFN := GET_NAME_DEFN (ACTUAL_EXP);
    if DEFN = TREE_VOID or else DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME then
      return;
    end if;
    ACT := D (SM_TYPE_SPEC, DEFN);
    if not EST_TYPE (ACT) then
      return;
    end if;
    if EST_EN_ATTENTE (ACT) then								--| LRM 7.4.1 (b74103e)
      SIGNALER ("PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
      return;
    end if;
    if INCOMPLET_EN_ATTENTE (ACT) then							--| LOT 100 (LRM 3.8.1 ; b38105b)
      SIGNALER ("INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
      return;
    end if;
    SOUS_TYPES_ACTUELS := APPEND (SOUS_TYPES_ACTUELS, FS);					--| LOT 99
    SOUS_TYPES_ACTUELS := APPEND (SOUS_TYPES_ACTUELS, ACT);
    FB := GET_BASE_STRUCT (FS);
    AB := GET_BASE_STRUCT (ACT);
    if not EST_TYPE (FB) or else not EST_TYPE (AB) then
      return;
    end if;

    if FORMAL_ID.TY = DN_PRIVATE_TYPE_ID or else FORMAL_ID.TY = DN_L_PRIVATE_TYPE_ID then
      VERIFIER_PRIVE;
    else
      case FB.TY is
        when DN_ENUMERATION =>							--| LRM 12.3.3
	if AB.TY /= DN_ENUMERATION and then AB.TY /= DN_INTEGER then
	  SIGNALER ("DISCRETE TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_INTEGER =>
	if AB.TY /= DN_INTEGER then
	  SIGNALER ("INTEGER TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_FLOAT =>
	if AB.TY /= DN_FLOAT then
	  SIGNALER ("FLOATING POINT TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_FIXED =>
	if AB.TY /= DN_FIXED then
	  SIGNALER ("FIXED POINT TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_ARRAY =>
	VERIFIER_TABLEAU;
        when DN_ACCESS =>								--| LRM 12.3.5
	if AB.TY /= DN_ACCESS then
	  SIGNALER ("ACCESS TYPE REQUIRED AS GENERIC ACTUAL");
	elsif not MEME_BASE (D (SM_DESIG_TYPE, FB), D (SM_DESIG_TYPE, AB)) then
	  SIGNALER ("DESIGNATED TYPES OF ACTUAL AND FORMAL DIFFER");
	elsif ( ACT.TY = DN_ACCESS or else ACT.TY = DN_CONSTRAINED_ACCESS ) and then FS.TY = DN_ACCESS		--| LOT 99 (LRM 12.3.5)
	  and then not MEME_SOUS_TYPE (D (SM_DESIG_TYPE, FS), D (SM_DESIG_TYPE, ACT))
	then
	  SIGNALER ("DESIGNATED SUBTYPES MUST BE BOTH CONSTRAINED OR BOTH UNCONSTRAINED");
	end if;
        when others =>
	null;
      end case;
    end if;
  end VERIFIER_ACTUEL_TYPE;
      --|-------------------------------------------------------------------------------------------
      --|
      --|	LOT 108 : RESTRICTION D'IMPLEMENTATION (LRM 14.2, ACVC ae2101c/h « N/A => ERROR ») : SEQUENTIAL_IO
      --|	ET DIRECT_IO NE S'INSTANCIENT PAS AVEC UN TYPE NON CONTRAINT (TABLEAU NON CONTRAINT, ARTICLE A
      --|	DISCRIMINANTS SANS VALEUR PAR DEFAUT) : LE RUNTIME RANGE DES ELEMENTS DE TAILLE FIXE.
  procedure RESTRICTION_ES (FORMAL_ID, ACTUAL_EXP : TREE) is
    GENERIQUE	: TREE	:= TREE_VOID;
    DEFN	: TREE	:= TREE_VOID;
    T	: TREE;
    DSCRMTS	: SEQ_TYPE;
    DSCRMT	: TREE;
    INDEFINI	: BOOLEAN	:= FALSE;
  begin
    if A_ATTRIBUT (XD_REGION, FORMAL_ID) then
      GENERIQUE := D (XD_REGION, FORMAL_ID);
    end if;
    if GENERIQUE.PT /= P or else GENERIQUE.TY /= DN_GENERIC_ID
      or else ( PRINT_NAME (D (LX_SYMREP, GENERIQUE)) /= "SEQUENTIAL_IO"
	      and then PRINT_NAME (D (LX_SYMREP, GENERIQUE)) /= "DIRECT_IO" )
    then
      return;
    end if;
    if ACTUAL_EXP.PT = P and then ACTUAL_EXP.TY = DN_USED_NAME_ID then
      DEFN := D (SM_DEFN, ACTUAL_EXP);
    elsif ACTUAL_EXP.PT = P and then ACTUAL_EXP.TY = DN_SELECTED then
      DEFN := D (SM_DEFN, D (AS_DESIGNATOR, ACTUAL_EXP));
    end if;
    if DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME then
      return;
    end if;
    T := REQ_UTIL.VUE_SCALAIRE (D (SM_TYPE_SPEC, DEFN));
    if T.PT /= P then
      return;
    elsif T.TY = DN_ARRAY then
      INDEFINI := TRUE;
    elsif T.TY = DN_RECORD and then A_ATTRIBUT (SM_DISCRIMINANT_S, T) and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID then
      DSCRMTS := LIST (D (SM_DISCRIMINANT_S, T));
      if not IS_EMPTY (DSCRMTS) then
        DSCRMT := HEAD (DSCRMTS);
        INDEFINI := DSCRMT.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSCRMT) = TREE_VOID;
      end if;
    end if;
    if INDEFINI then
      ERROR (D (LX_SRCPOS, ACTUAL_EXP), "IMPLEMENTATION RESTRICTION : " & PRINT_NAME (D (LX_SYMREP, GENERIQUE))
				   & " WITH AN UNCONSTRAINED ELEMENT TYPE");
    end if;
  end RESTRICTION_ES;

  procedure WALK_GENERIC_ACTUAL (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : in out TREE; H : H_TYPE) is
    BASE_TYPE : TREE;
    TYPESET   : TYPESET_TYPE;
    HEADER    : TREE;
  begin
    case FORMAL_ID.TY is
      when DN_IN_ID | DN_IN_OUT_ID =>
        BASE_TYPE := GET_BASE_TYPE (FORMAL_ID);
        SUBSTITUTE (BASE_TYPE, NODE_HASH, H);
        EVAL_EXP_TYPES (ACTUAL_EXP, TYPESET);
        REQUIRE_TYPE (GET_BASE_TYPE (BASE_TYPE), ACTUAL_EXP, TYPESET);
        ACTUAL_EXP := RESOLVE_EXP (ACTUAL_EXP, TYPESET);
        REQ_UTIL.CONTROLER_OTHERS (ACTUAL_EXP, D (SM_OBJ_TYPE, FORMAL_ID));				--| LOT 99 (LRM 4.3.2)
        if FORMAL_ID.TY = DN_IN_OUT_ID and then not REQ_UTIL.EST_VARIABLE (ACTUAL_EXP, SORTIE_PERMISE => FALSE) then	--| LOT 96 (LRM 12.3.1)
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL FOR IN OUT OBJECT IS NOT A VARIABLE");
        elsif FORMAL_ID.TY = DN_IN_OUT_ID and then REQ_UTIL.DEPEND_DE_DISCRIMINANT (ACTUAL_EXP) then	--| LOT 97 (LRM 12.3.1)
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE");
        end if;

      when DN_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.3 A 12.3.5)
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.2)
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)
        RESTRICTION_ES (FORMAL_ID, ACTUAL_EXP);						--| LOT 108 (ae2101c/h)

      when CLASS_SUBPROG_NAME =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
        ACTUAL_EXP := WALK_HOMOGRAPH_UNIT (ACTUAL_EXP, HEADER);

      when others =>
        Put_Line ("!! BAD GENERIC ACTUAL ID");
        raise Program_Error;
    end case;
  end WALK_GENERIC_ACTUAL;
      --|-------------------------------------------------------------------------------------------
      --|
  procedure CONSTRUCT_INSTANCE_DECL (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : TREE; NEW_DECL_LIST : in out SEQ_TYPE; H : H_TYPE) is
    SYMREP       : TREE := D (LX_SYMREP, FORMAL_ID);
    SRCPOS       : TREE;
    NEW_ID       : TREE;
    NEW_DEF      : TREE;
    NEW_DECL     : TREE;
    DEFN	       : TREE;
    SUBTYPE_NODE : TREE;
    HEADER       : TREE;
    RENAMES_UNIT : TREE;
  begin
    if ACTUAL_EXP /= TREE_VOID then
      SRCPOS := D (LX_SRCPOS, ACTUAL_EXP);
    else
      SRCPOS := TREE_VOID;
    end if;
    if SYMREP.TY = DN_TXTREP then
      SYMREP := STORE_SYM (PRINT_NAME (SYMREP));
      D (LX_SYMREP, FORMAL_ID, SYMREP);
    end if;

    case FORMAL_ID.TY is
      when DN_IN_ID =>
        SUBTYPE_NODE := D (SM_OBJ_TYPE, FORMAL_ID);
        declare
          MARQUE : TREE := D (XD_SOURCE_NAME, SUBTYPE_NODE);						--| LOT 84 : C : T, T PRIVE OU ACCES FORMEL : LE
        begin											--| SOUS-TYPE DE C EST LE SOUS-TYPE ACTUEL
          if (SUBTYPE_NODE.TY = DN_PRIVATE or else SUBTYPE_NODE.TY = DN_L_PRIVATE			--| (LRM 12.3.2), CONTRAINTES COMPRISES, PAS
              or else SUBTYPE_NODE.TY = DN_ACCESS)						--| (ACCES FORMEL AUSSI : cc3128a)
            and then (MARQUE.TY = DN_TYPE_ID or else MARQUE.TY = DN_PRIVATE_TYPE_ID			--| SA BASE (c74409b).  L'ID FORMEL A DEJA
                      or else MARQUE.TY = DN_L_PRIVATE_TYPE_ID)					--| POUR IMAGE "SUBTYPE T IS ACTUEL" (LES
            and then D (SM_TYPE_SPEC, MARQUE) = SUBTYPE_NODE					--| FORMELS SONT TRAITES DANS L'ORDRE)
          then
            SUBSTITUTE (MARQUE, NODE_HASH, H);
          end if;
          if MARQUE.TY = DN_SUBTYPE_ID and then MARQUE /= D (XD_SOURCE_NAME, SUBTYPE_NODE)
            and then D (SM_TYPE_SPEC, MARQUE) /= TREE_VOID
          then
            SUBTYPE_NODE := D (SM_TYPE_SPEC, MARQUE);
          else
            SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
          end if;
        end;
        NEW_ID := MAKE_CONSTANT_ID (SM_OBJ_TYPE => SUBTYPE_NODE, SM_INIT_EXP => ACTUAL_EXP);
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_CONSTANT_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME_S => MAKE_SOURCE_NAME_S (LX_SRCPOS => SRCPOS, LIST => SINGLETON (NEW_ID)), AS_TYPE_DEF => TREE_VOID, AS_EXP => ACTUAL_EXP);

      when DN_IN_OUT_ID =>
        SUBTYPE_NODE := D (SM_OBJ_TYPE, FORMAL_ID);
        SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
        if ACTUAL_EXP /= TREE_VOID and then ACTUAL_EXP.TY in CLASS_EXP				--| LOT 78 (LRM 12.1.1) : LES CONTRAINTES SONT
          and then D (SM_EXP_TYPE, ACTUAL_EXP) /= TREE_VOID						--| CELLES DE L'ACTUEL (cc1111a)
        then
          SUBTYPE_NODE := D (SM_EXP_TYPE, ACTUAL_EXP);
        end if;
        NEW_ID   := MAKE_VARIABLE_ID (SM_OBJ_TYPE => SUBTYPE_NODE, SM_INIT_EXP => ACTUAL_EXP, SM_RENAMES_OBJ => True);
        NEW_DECL := MAKE_RENAMES_OBJ_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_TYPE_MARK_NAME => TREE_VOID, AS_NAME => ACTUAL_EXP);

      when CLASS_TYPE_NAME =>
        DEFN := GET_NAME_DEFN (ACTUAL_EXP);
        if DEFN /= TREE_VOID and then ( DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME ) then	--| LOT 95 : L'ACTUEL D'UN TYPE FORMEL
	  ERROR (SRCPOS, "TYPE MARK REQUIRED AS GENERIC ACTUAL");			--| N'EST PAS UN TYPE (b83030b, bc3005a)
	  DEFN := TREE_VOID;
        end if;
        if DEFN /= TREE_VOID then
	SUBTYPE_NODE := D (SM_TYPE_SPEC, DEFN);
	INSERT_NODE_HASH (NODE_HASH, GET_BASE_TYPE (SUBTYPE_NODE), GET_BASE_STRUCT (D (SM_TYPE_SPEC, FORMAL_ID)));
	SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
				-- $$$$ CHECK THAT DIMENSION, INDEX TYPES AND COMPONENT TYPE OK
        else
	SUBTYPE_NODE := TREE_VOID;
        end if;

        NEW_ID   := MAKE_SUBTYPE_ID (SM_TYPE_SPEC => SUBTYPE_NODE);
        NEW_DECL := MAKE_SUBTYPE_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_SUBTYPE_INDICATION => ACTUAL_EXP);

      when DN_PROCEDURE_ID =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
        RENAMES_UNIT := MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP);
        NEW_ID := MAKE_PROCEDURE_ID (SM_SPEC => HEADER, SM_UNIT_DESC => RENAMES_UNIT);		--| LRM 12.3.6 : LE FORMEL RENOMME L'ACTUEL
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => RENAMES_UNIT);

      when DN_FUNCTION_ID | DN_OPERATOR_ID =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
        RENAMES_UNIT := MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP);
        NEW_ID := MAKE_FUNCTION_ID (SM_SPEC => HEADER, SM_UNIT_DESC => RENAMES_UNIT);		--| LRM 12.3.6 : LE FORMEL RENOMME L'ACTUEL
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => RENAMES_UNIT);

      when others =>
        Put_Line ("!! BAD GENERIC ACTUAL ID");
        raise Program_Error;
    end case;

    D (LX_SRCPOS, NEW_ID, SRCPOS);
    D (LX_SYMREP, NEW_ID, SYMREP);
    NEW_DEF := MAKE_DEF_FOR_ID (NEW_ID, H);
    if NEW_ID.TY in CLASS_SUBPROG_NAME then
      MAKE_DEF_VISIBLE (NEW_DEF, HEADER);
    else
      MAKE_DEF_VISIBLE (NEW_DEF);
    end if;
    INSERT_NODE_HASH (NODE_HASH, NEW_ID, FORMAL_ID);
    if FORMAL_ID.TY = DN_OPERATOR_ID and then D (XD_NOT_EQUAL, FORMAL_ID) /= TREE_VOID then
      declare				-- LE "/=" IMPLICITE D'UN "=" FORMEL VAUT NOT DE L'ACTUEL (LRM 6.7)
        NOT_EQUAL : constant TREE := COPY_NODE (D (XD_NOT_EQUAL, FORMAL_ID));
      begin
        D (SM_FIRST, NOT_EQUAL, NOT_EQUAL);
        D (SM_SPEC, NOT_EQUAL, HEADER);
        D (SM_UNIT_DESC, NOT_EQUAL, MAKE_IMPLICIT_NOT_EQ (SM_EQUAL => NEW_ID));
        INSERT_NODE_HASH (NODE_HASH, NOT_EQUAL, D (XD_NOT_EQUAL, FORMAL_ID));
      end;
    end if;
    NEW_DECL_LIST := APPEND (NEW_DECL_LIST, NEW_DECL);
  end CONSTRUCT_INSTANCE_DECL;
      --|-------------------------------------------------------------------------------------------
      --|
  procedure FIX_DECLS_AND_SUBSTITUTE (DECL_S : TREE; NODE_HASH : in out NODE_HASH_TYPE; H : H_TYPE) is
    DECL_LIST : SEQ_TYPE := LIST (DECL_S);
    DECL	    : TREE;
    TYPE_ID   : TREE;
    TYPE_SPEC : TREE;
    BASE_TYPE : TREE;
  begin
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      SUBSTITUTE (DECL, NODE_HASH, H);
      if DECL.TY = DN_TYPE_DECL then
        TYPE_ID   := D (AS_SOURCE_NAME, DECL);
        TYPE_SPEC := D (SM_TYPE_SPEC, TYPE_ID);
        if TYPE_SPEC.TY = DN_ENUMERATION and then D (SM_RANGE, TYPE_SPEC) = TREE_VOID then
	BASE_TYPE := GET_BASE_TYPE (TYPE_SPEC);
	if D (SM_RANGE, BASE_TYPE) = TREE_VOID and then D (SM_DERIVED, BASE_TYPE) /= TREE_VOID and then D (SM_RANGE, D (SM_DERIVED, BASE_TYPE)) /= TREE_VOID then
	  declare
	    THE_RANGE : TREE     := D (SM_RANGE, D (SM_DERIVED, BASE_TYPE));
	    ENUM_S    : TREE     := D (SM_LITERAL_S, D (SM_DERIVED, BASE_TYPE));
	    ENUM_LIST : SEQ_TYPE := LIST (ENUM_S);
	    ENUM	    : TREE;
	    NEW_LIST  : SEQ_TYPE := (TREE_NIL, TREE_NIL);
	  begin
	    while not IS_EMPTY (ENUM_LIST) loop
	      POP (ENUM_LIST, ENUM);
	      NEWSNAM.REPLACE_SOURCE_NAME (ENUM, NODE_HASH, H);
	      NEW_LIST := INSERT (NEW_LIST, ENUM);
	    end loop;
	    SUBSTITUTE (ENUM_S, NODE_HASH, H);
	    SUBSTITUTE (THE_RANGE, NODE_HASH, H);
	    D (SM_LITERAL_S, BASE_TYPE, ENUM_S);
	    D (SM_RANGE, BASE_TYPE, THE_RANGE);
	    DI (CD_IMPL_SIZE, BASE_TYPE, DI (CD_IMPL_SIZE, D (SM_DERIVED, BASE_TYPE)));
	  end;
	end if;
	if TYPE_SPEC /= BASE_TYPE then
	  D (SM_RANGE, TYPE_SPEC, D (SM_RANGE, BASE_TYPE));
	  D (SM_LITERAL_S, TYPE_SPEC, D (SM_LITERAL_S, BASE_TYPE));
	  DI (CD_IMPL_SIZE, TYPE_SPEC, DI (CD_IMPL_SIZE, BASE_TYPE));
	end if;
        end if;
      end if;
    end loop;
  end FIX_DECLS_AND_SUBSTITUTE;

    --|----------------------------------------------------------------------------------------------
end INSTANT;
