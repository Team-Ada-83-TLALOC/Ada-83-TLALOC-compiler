------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)
    --|----------------------------------------------------------------------------------------------
    --| REP_CLAU
    --|----------------------------------------------------------------------------------------------
package body REP_CLAU is
  use DEF_UTIL;
  use VIS_UTIL;
  use MAKE_NOD;
  use EXP_TYPE, EXPRESO;
  use REQ_UTIL;
  use SET_UTIL;
  use ATT_WALK;
  use NOD_WALK;

  SIZES_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 106 : TYPES AYANT DEJA UNE CLAUSE
  STOCKAGES_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| DE LONGUEUR SIZE, STORAGE_SIZE, SMALL
  SMALLS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| (LRM 13.1 : UNE SEULE PAR ASPECT)
  PROFONDEUR_TAILLE	: NATURAL	:= 0;						--| RECURSION DES COMPOSITES
  ENUMS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TYPES AYANT DEJA UNE CLAUSE
  RECORDS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| D'ENUMERATION, DE RECORD

        -- $$$$ SHOULD NOT BE HERE
      --|-------------------------------------------------------------------------------------------
      --|
  procedure REQUIRE_CURRENT_REGION (NAME : TREE; DEFSET : in out DEFSET_TYPE; H : H_TYPE) is
    TEMP_DEFSET    : DEFSET_TYPE := DEFSET;
    TEMP_DEFINTERP : DEFINTERP_TYPE;
    TEMP_DEF       : TREE;
    SOURCE_NAME    : TREE;
    UNIT_DESC      : TREE;
  begin
    if IS_EMPTY (TEMP_DEFSET) then
      return;
    end if;

    DEFSET := EMPTY_DEFSET;
    while not IS_EMPTY (TEMP_DEFSET) loop
      POP (TEMP_DEFSET, TEMP_DEFINTERP);
      TEMP_DEF := GET_DEF (TEMP_DEFINTERP);

      if D (XD_REGION_DEF, TEMP_DEF) = H.REGION_DEF and then not (H.IS_IN_BODY and DB (XD_IS_IN_SPEC, TEMP_DEF)) then
			  -- $$$$ DON'T KNOW IF DERIVED IS LEGAL $$$$ ASSUME NOT
        SOURCE_NAME := D (XD_SOURCE_NAME, TEMP_DEF);
        if SOURCE_NAME.TY = DN_BLTN_OPERATOR_ID then
	null;
        elsif SOURCE_NAME.TY in CLASS_SUBPROG_NAME then
	UNIT_DESC := D (SM_UNIT_DESC, SOURCE_NAME);
	if UNIT_DESC.TY /= DN_RENAMES_UNIT and then UNIT_DESC.TY not in DN_IMPLICIT_NOT_EQ .. DN_DERIVED_SUBPROG then
	  ADD_TO_DEFSET (DEFSET, TEMP_DEFINTERP);
	end if;
        else
	ADD_TO_DEFSET (DEFSET, TEMP_DEFINTERP);
        end if;
      end if;
    end loop;

    if IS_EMPTY (DEFSET) then
      ERROR (D (LX_SRCPOS, NAME), "MUST BE IN CURRENT REGION");
    end if;
  end REQUIRE_CURRENT_REGION;


      --|	LOT 106 : CONTROLES DES CLAUSES DE LONGUEUR (LRM 13.1, 13.2)

  function DEJA_VU (VUS : SEQ_TYPE; ID : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= VUS;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = ID then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end DEJA_VU;

      --|	LE TYPE EST DECLARE DANS LA MEME PARTIE DECLARATIVE, OU LA MEME SPECIFICATION DE PAQUETAGE, QUE
      --|	LA CLAUSE (LRM 13.1(5)) : PAS DANS UN PAQUETAGE OU UNE TACHE INTERNE, PAS DANS LE CORPS DU
      --|	PAQUETAGE QUI LE DECLARE DANS SA SPECIFICATION.
  function MEME_PARTIE (NOM : TREE; ID : TREE; H : H_TYPE) return BOOLEAN is
    DESIGNATEUR	: TREE	:= NOM;
    DEFS	: SEQ_TYPE;
    DEF	: TREE;
  begin
    if DESIGNATEUR.PT = P and then DESIGNATEUR.TY = DN_SELECTED then
      DESIGNATEUR := D (AS_DESIGNATOR, DESIGNATEUR);
    end if;
    if DESIGNATEUR.PT /= P or else not A_ATTRIBUT (LX_SYMREP, DESIGNATEUR) or else D (LX_SYMREP, DESIGNATEUR).PT /= P then
      return TRUE;
    end if;
    DEFS := LIST (D (LX_SYMREP, DESIGNATEUR));
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF.PT = P and then DEF.TY = DN_DEF and then D (XD_SOURCE_NAME, DEF) = ID then
        return D (XD_REGION_DEF, DEF) = H.REGION_DEF and then not (H.IS_IN_BODY and then DB (XD_IS_IN_SPEC, DEF));
      end if;
    end loop;
    return TRUE;
  end MEME_PARTIE;

      --|	TYPE_FORMEL : DANS REQ_UTIL DEPUIS LE LOT 107 (LRM 13.1(10)).

      --|	PREFIXE D'UNE CLAUSE DE REPRESENTATION : UN TYPE (NI SOUS-TYPE NI OBJET), DEJA DECLARE EN ENTIER,
      --|	DANS LA MEME PARTIE DECLARATIVE, NI FORMEL GENERIQUE NI DERIVE D'UN FORMEL.  FAUX SI LA CLAUSE
      --|	EST ILLEGALE (ERREUR DONNEE).
  function PREFIXE_DE_CLAUSE (ATTRIBUTE : TREE; PREFIX : TREE; ID : TREE; TYPE_SPEC : TREE; H : H_TYPE) return BOOLEAN is
  begin
    if ID = TREE_VOID or else ID.PT /= P or else TYPE_SPEC = TREE_VOID then
      return FALSE;
    end if;
    if ID.TY /= DN_TYPE_ID and then ID.TY /= DN_PRIVATE_TYPE_ID and then ID.TY /= DN_L_PRIVATE_TYPE_ID then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE MUST NAME A TYPE, NOT A SUBTYPE (LRM 13.1, 13.2)");
      return FALSE;
    end if;
    if REQ_UTIL.INCOMPLET_EN_ATTENTE (D (SM_TYPE_SPEC, ID)) or else REQ_UTIL.EST_EN_ATTENTE (D (SM_TYPE_SPEC, ID)) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE BEFORE THE FULL DECLARATION OF THE TYPE (LRM 13.1)");
      return FALSE;
    end if;
    if not MEME_PARTIE (PREFIX, ID, H) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE NOT IN THE DECLARATIVE PART OF THE TYPE (LRM 13.1)");
      return FALSE;
    end if;
    if REQ_UTIL.TYPE_FORMEL (ID) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE FOR A GENERIC FORMAL TYPE OR A TYPE DERIVED FROM ONE (LRM 13.1)");
      return FALSE;
    end if;
    return TRUE;
  end PREFIXE_DE_CLAUSE;

      --|	LRM 13.2 : T'SIZE EXIGE DES CONTRAINTES STATIQUES POUR T ET SES SOUS-COMPOSANTS, ET DES SOUS-TYPES
      --|	D'INDICE STATIQUES POUR UN TABLEAU NON CONTRAINT.
  function STATIQUE_POUR_TAILLE (T : TREE) return BOOLEAN;

  function DECLS_STATIQUES (DECLS : TREE) return BOOLEAN is
    L	: SEQ_TYPE;
    DECL	: TREE;
  begin
    if DECLS = TREE_VOID or else DECLS.PT /= P then
      return TRUE;
    end if;
    L := LIST (DECLS);
    while not IS_EMPTY (L) loop
      POP (L, DECL);
      if (DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL)
        and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, DECL)))
        and then not STATIQUE_POUR_TAILLE (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))))
      then
        return FALSE;
      end if;
    end loop;
    return TRUE;
  end DECLS_STATIQUES;

  function COMP_LIST_STATIQUE (COMP_LIST : TREE) return BOOLEAN is
    VARIANT_PART	: TREE;
    VARIANTS	: SEQ_TYPE;
    VARIANT	: TREE;
  begin
    if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
      return TRUE;
    end if;
    if not DECLS_STATIQUES (D (AS_DECL_S, COMP_LIST)) then
      return FALSE;
    end if;
    VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
    if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
      VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
      while not IS_EMPTY (VARIANTS) loop
        POP (VARIANTS, VARIANT);
        if VARIANT.TY = DN_VARIANT and then not COMP_LIST_STATIQUE (D (AS_COMP_LIST, VARIANT)) then
	return FALSE;
        end if;
      end loop;
    end if;
    return TRUE;
  end COMP_LIST_STATIQUE;

  function STATIQUE_POUR_TAILLE_1 (T : TREE) return BOOLEAN is
    ST	: constant TREE	:= REQ_UTIL.VUE_SCALAIRE (T);
    L	: SEQ_TYPE;
    X	: TREE;
  begin
    if ST = TREE_VOID or else ST.PT /= P then
      return TRUE;
    end if;
    if ST.TY in CLASS_SCALAR then
      return CHK_STAT.IS_STATIC_SUBTYPE (ST);
    end if;
    case ST.TY is
      when DN_ARRAY =>
        if D (SM_INDEX_S, ST) /= TREE_VOID then
	L := LIST (D (SM_INDEX_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if X.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, X) and then not STATIQUE_POUR_TAILLE (D (SM_TYPE_SPEC, X)) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (D (SM_COMP_TYPE, ST));
      when DN_CONSTRAINED_ARRAY =>
        if D (SM_INDEX_SUBTYPE_S, ST) /= TREE_VOID then
	L := LIST (D (SM_INDEX_SUBTYPE_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if not STATIQUE_POUR_TAILLE (X) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (D (SM_COMP_TYPE, GET_BASE_STRUCT (ST)));
      when DN_RECORD =>
        if A_ATTRIBUT (SM_DISCRIMINANT_S, ST) and then not DECLS_STATIQUES (D (SM_DISCRIMINANT_S, ST)) then
	return FALSE;
        end if;
        return COMP_LIST_STATIQUE (D (SM_COMP_LIST, ST));
      when DN_CONSTRAINED_RECORD =>								--| CONTRAINTE DE DISCRIMINANTS
        if A_ATTRIBUT (SM_NORMALIZED_DSCRMT_S, ST) and then D (SM_NORMALIZED_DSCRMT_S, ST) /= TREE_VOID then	--| STATIQUE (bd4008b)
	L := LIST (D (SM_NORMALIZED_DSCRMT_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if X.PT = P and then X.TY in CLASS_EXP and then GET_STATIC_VALUE (X) = TREE_VOID then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (GET_BASE_STRUCT (ST));
      when others =>
        return TRUE;
    end case;
  end STATIQUE_POUR_TAILLE_1;

  function STATIQUE_POUR_TAILLE (T : TREE) return BOOLEAN is
    RESULTAT	: BOOLEAN;
  begin
    if PROFONDEUR_TAILLE > 50 then
      return TRUE;
    end if;
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE + 1;
    RESULTAT := STATIQUE_POUR_TAILLE_1 (T);
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE - 1;
    return RESULTAT;
  end STATIQUE_POUR_TAILLE;

      --|	TAILLE MINIMALE, EN BITS, D'UN SOUS-TYPE (VALEUR UNIVERSELLE ; 0 SI INCONNUE) : BORNES D'UN
      --|	SCALAIRE (NON SIGNE SI LA BORNE INFERIEURE EST POSITIVE, VALEURS DE REPRESENTATION POUR UNE
      --|	ENUMERATION, SMALLS POUR UN FIXE), 32 OU 64 BITS POUR UN FLOTTANT, 64 POUR UN ACCES, SOMME DES
      --|	COMPOSANTS D'UN COMPOSITE.  UNE BORNE INFERIEURE : 'SIZE PLUS PETIT EST ILLEGAL (bd2a25a).
  function TAILLE_MINIMALE (T : TREE) return TREE;

  function BITS (L, H : TREE; ECHELLE : TREE := TREE_VOID) return TREE is
    use UARITH;
    N	: INTEGER	:= 1;
    PUISS	: TREE	:= U_VAL (2);							--| 2 ** N
    BORNE	: TREE;
  begin
    if L = TREE_VOID or else H = TREE_VOID then
      return U_VAL (0);
    end if;
    if L >= U_VAL (0) then								--| NON SIGNE : H <= 2**N - 1
      loop
        if ECHELLE = TREE_VOID then
	BORNE := PUISS - U_VAL (1);
        else
	BORNE := PUISS * ECHELLE;
        end if;
        exit when H <= BORNE or else N >= 128;
        N := N + 1;
        PUISS := PUISS * U_VAL (2);
      end loop;
    else										--| SIGNE : -2**(N-1) <= L, H <= 2**(N-1) - 1
      PUISS := U_VAL (1);
      loop
        if ECHELLE = TREE_VOID then
	BORNE := PUISS - U_VAL (1);
	exit when ((-PUISS) <= L and then H <= BORNE) or else N >= 128;
        else
	BORNE := PUISS * ECHELLE;
	exit when ((-BORNE) <= L and then H <= BORNE) or else N >= 128;
        end if;
        N := N + 1;
        PUISS := PUISS * U_VAL (2);
      end loop;
    end if;
    return U_VAL (N);
  end BITS;

  function TAILLE_DECLS (DECLS : TREE) return TREE is
    use UARITH;
    L	: SEQ_TYPE;
    DECL	: TREE;
    SOMME	: TREE	:= U_VAL (0);
    NOMS	: SEQ_TYPE;
    NOM	: TREE;
  begin
    if DECLS = TREE_VOID or else DECLS.PT /= P then
      return SOMME;
    end if;
    L := LIST (DECLS);
    while not IS_EMPTY (L) loop
      POP (L, DECL);
      if DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL then
        NOMS := LIST (D (AS_SOURCE_NAME_S, DECL));
        while not IS_EMPTY (NOMS) loop
	POP (NOMS, NOM);
	SOMME := SOMME + TAILLE_MINIMALE (D (SM_OBJ_TYPE, NOM));
        end loop;
      end if;
    end loop;
    return SOMME;
  end TAILLE_DECLS;

  function TAILLE_MINIMALE_1 (T : TREE) return TREE is
    use UARITH;
    ST	: constant TREE	:= REQ_UTIL.VUE_SCALAIRE (T);
    BASE	: TREE;
    PLAGE	: TREE;
    L	: SEQ_TYPE;
    X	: TREE;
    NOMBRE	: TREE;
  begin
    if ST = TREE_VOID or else ST.PT /= P or else ST.TY not in CLASS_TYPE_SPEC then
      return U_VAL (0);
    end if;
    BASE := GET_BASE_STRUCT (ST);
    if BASE = TREE_VOID or else BASE.PT /= P then
      return U_VAL (0);
    end if;
    case BASE.TY is
      when DN_ENUMERATION =>
        declare
	LITS	: SEQ_TYPE	:= LIST (D (SM_LITERAL_S, BASE));
	PREMIER	: TREE		:= TREE_VOID;
	DERNIER	: TREE		:= TREE_VOID;
	V	: TREE;
        begin
	while not IS_EMPTY (LITS) loop
	  POP (LITS, X);
	  V := D (SM_REP, X);
	  if V = TREE_VOID then
	    V := D (SM_POS, X);
	  end if;
	  if PREMIER = TREE_VOID then
	    PREMIER := V;
	  end if;
	  DERNIER := V;
	end loop;
	return BITS (PREMIER, DERNIER);
        end;
      when DN_INTEGER | DN_FIXED =>
        if not CHK_STAT.IS_STATIC_SUBTYPE (ST) or else ST.TY not in CLASS_SCALAR then
	return U_VAL (0);
        end if;
        PLAGE := D (SM_RANGE, ST);
        if PLAGE = TREE_VOID or else PLAGE.TY /= DN_RANGE then
	return U_VAL (0);
        end if;
        if BASE.TY = DN_INTEGER then
	return BITS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)), GET_STATIC_VALUE (D (AS_EXP2, PLAGE)));
        elsif D (CD_IMPL_SMALL, ST) /= TREE_VOID and then D (CD_IMPL_SMALL, ST).PT = P then
	return BITS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)), GET_STATIC_VALUE (D (AS_EXP2, PLAGE)), D (CD_IMPL_SMALL, ST));
        else
	return U_VAL (0);
        end if;
      when DN_FLOAT =>										--| DEMI, SIMPLE, DOUBLE PRECISION
        if D (SM_ACCURACY, ST) /= TREE_VOID and then D (SM_ACCURACY, ST) <= U_VAL (3) then		--| (cd1009c : DIGITS 1 SUR 16 BITS)
	return U_VAL (16);
        elsif D (SM_ACCURACY, ST) /= TREE_VOID and then D (SM_ACCURACY, ST) <= U_VAL (6) then
	return U_VAL (32);
        end if;
        return U_VAL (64);
      when DN_ACCESS =>
        if PROFIL_32 then										--| LOT 8
	return U_VAL (32);
        end if;
        return U_VAL (64);
      when DN_RECORD =>
        if ST.TY /= DN_RECORD then
	return U_VAL (0);
        end if;
        NOMBRE := U_VAL (0);
        if A_ATTRIBUT (SM_DISCRIMINANT_S, ST) then
	NOMBRE := TAILLE_DECLS (D (SM_DISCRIMINANT_S, ST));
        end if;
        if D (SM_COMP_LIST, ST).PT = P and then D (SM_COMP_LIST, ST).TY = DN_COMP_LIST then
	NOMBRE := NOMBRE + TAILLE_DECLS (D (AS_DECL_S, D (SM_COMP_LIST, ST)));
        end if;
        return NOMBRE;
      when DN_ARRAY =>
        if ST.TY /= DN_CONSTRAINED_ARRAY or else D (SM_INDEX_SUBTYPE_S, ST) = TREE_VOID then
	return U_VAL (0);
        end if;
        NOMBRE := TAILLE_MINIMALE (D (SM_COMP_TYPE, BASE));
        L := LIST (D (SM_INDEX_SUBTYPE_S, ST));
        while not IS_EMPTY (L) loop
	POP (L, X);
	if X.PT /= P or else X.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (X)
	  or else D (SM_RANGE, X).PT /= P or else D (SM_RANGE, X).TY /= DN_RANGE
	then
	  return U_VAL (0);
	end if;
	declare
	  BAS	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP1, D (SM_RANGE, X)));
	  HAUT	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, X)));
	begin
	  if BAS = TREE_VOID or else HAUT = TREE_VOID then
	    return U_VAL (0);
	  elsif HAUT >= BAS then
	    NOMBRE := NOMBRE * (HAUT - BAS + U_VAL (1));
	  else
	    return U_VAL (0);
	  end if;
	end;
        end loop;
        return NOMBRE;
      when others =>
        return U_VAL (0);
    end case;
  end TAILLE_MINIMALE_1;

  function TAILLE_MINIMALE (T : TREE) return TREE is
    RESULTAT	: TREE;
  begin
    if PROFONDEUR_TAILLE > 50 then
      return UARITH.U_VAL (0);
    end if;
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE + 1;
    RESULTAT := TAILLE_MINIMALE_1 (T);
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE - 1;
    return RESULTAT;
  end TAILLE_MINIMALE;

			------------------
  procedure		RESOLVE_LENGTH_REP		(ATTRIBUTE :TREE; EXP :in out TREE; H :H_TYPE)
  is			------------------
    use PRENAME;
    ATTRIBUTE_ID	: TREE;
    PREFIX	: TREE		:= D( AS_NAME, ATTRIBUTE );
    PREFIX_TYPE	: TREE		:= EVAL_TYPE_MARK( PREFIX );
    TYPESET	: TYPESET_TYPE;
    STATIC_VALUE	: TREE		:= TREE_VOID;
    TYPE_ID	: TREE		:= TREE_VOID;					--| LOT 106
    LEGALE	: BOOLEAN		:= FALSE;					--| PREFIXE LEGAL (TYPE, MEME PARTIE)
    DEJA_FORCE	: BOOLEAN		:= FALSE;					--| OCCURRENCE FORCANTE AVANT LA CLAUSE

  begin
    ATTRIBUTE_ID := EVAL_ATTRIBUTE_IDENTIFIER( ATTRIBUTE );
    PREFIX       := RESOLVE_TYPE_MARK( PREFIX );
    D( AS_NAME, ATTRIBUTE, PREFIX );
    D( SM_EXP_TYPE, ATTRIBUTE, TREE_VOID );
    if  PREFIX.PT = P  and then  PREFIX.TY = DN_SELECTED  then						--| LOT 106 (LRM 13.1, 13.2)
      TYPE_ID := D( SM_DEFN, D( AS_DESIGNATOR, PREFIX ) );
    elsif  PREFIX.PT = P  and then  ( PREFIX.TY = DN_USED_NAME_ID  or else  PREFIX.TY = DN_USED_OBJECT_ID )  then
      TYPE_ID := D( SM_DEFN, PREFIX );
    end if;
    if  ATTRIBUTE_ID /= TREE_VOID  then
      LEGALE := PREFIXE_DE_CLAUSE( ATTRIBUTE, PREFIX, TYPE_ID, PREFIX_TYPE, H );
      DEJA_FORCE := LEGALE  and then  REQ_UTIL.EST_FORCE( PREFIX_TYPE );
    end if;
    EVAL_EXP_TYPES( EXP, TYPESET );

    if  ATTRIBUTE_ID /= TREE_VOID  then
      case  DEFINED_ATTRIBUTES'VAL( DI( XD_POS, ATTRIBUTE_ID ) )  is

      when SIZE =>
        REQUIRE_INTEGER_TYPE( EXP, TYPESET );
        REQUIRE_UNIQUE_TYPE( EXP, TYPESET );
        EXP := RESOLVE_EXP( EXP, TYPESET );

        if  not IS_EMPTY( TYPESET )  then
	STATIC_VALUE := GET_STATIC_VALUE( EXP );
	if STATIC_VALUE = TREE_VOID  then
	  ERROR( D( LX_SRCPOS, EXP ), "STATIC EXPRESSION REQUIRED" );
	end if;
        end if;

        if  LEGALE  then										--| LOT 106 (LRM 13.1, 13.2)
	if  DEJA_VU( SIZES_VUS, TYPE_ID )  then
	  ERROR( D( LX_SRCPOS, EXP ), "DUPLICATE LENGTH CLAUSE FOR SIZE (LRM 13.1)" );
	else
	  SIZES_VUS := APPEND( SIZES_VUS, TYPE_ID );
	end if;
	if  not STATIQUE_POUR_TAILLE( D( SM_TYPE_SPEC, TYPE_ID ) )  then
	  ERROR( D( LX_SRCPOS, ATTRIBUTE ), "SIZE CLAUSE FOR A TYPE WITH NONSTATIC CONSTRAINTS (LRM 13.2)" );
	elsif  STATIC_VALUE /= TREE_VOID  then
	  declare
	    use UARITH;
	    MINIMUM	: constant TREE	:= TAILLE_MINIMALE( D( SM_TYPE_SPEC, TYPE_ID ) );
	  begin
	    if  not ( STATIC_VALUE >= MINIMUM )  then
	      ERROR( D( LX_SRCPOS, EXP ), "SIZE TOO SMALL FOR THE TYPE (LRM 13.2)" );
	    end if;
	  end;
	end if;
        end if;

        if  PREFIX_TYPE.TY in CLASS_SCALAR  then
	D( CD_IMPL_SIZE, PREFIX_TYPE, STATIC_VALUE );
        elsif  PREFIX_TYPE.TY = DN_TASK_SPEC  or  PREFIX_TYPE.TY in CLASS_UNCONSTRAINED  then
	D( SM_SIZE, PREFIX_TYPE, STATIC_VALUE );
        end if;
---- 19/7/2026 VMO
	declare											-- LOT 90 : SOUS-TYPE NOMME, VUE
	  VUE	: TREE	:= TREE_VOID;							-- COMPLETE D'UN PRIVE OU D'UN
	begin											-- INCOMPLET (CD1009H/I/O/P/Q)
	  if  TYPE_ID.PT = P  and then  TYPE_ID.TY in CLASS_TYPE_NAME  then				-- LOT 106 : PREFIXE OBJET (bd2a01c)
	    VUE := D( SM_TYPE_SPEC, TYPE_ID );
	  end if;
	  if  ( VUE.TY = DN_PRIVATE  or else  VUE.TY = DN_L_PRIVATE )					-- LOT 106 : DERIVE D'UN PRIVE,
	    and then  D( SM_TYPE_SPEC, VUE ) = TREE_VOID  and then  LEGALE					-- SANS TYPE COMPLET : TAILLE
	  then												-- NOTEE (cd1c04a, cd2a32c)
	    REQ_UTIL.NOTER_TAILLE( TYPE_ID, EXP );							-- (L'EXPRESSION : UNE SEQ_TYPE
												-- NE RANGE QUE DES NOEUDS)
	  end if;
	  if  VUE.TY = DN_PRIVATE  or else  VUE.TY = DN_L_PRIVATE  then
	    VUE := D( SM_TYPE_SPEC, VUE );
	  elsif  VUE.TY = DN_INCOMPLETE  then
	    VUE := D( XD_FULL_TYPE_SPEC, VUE );
	  end if;
	  if  VUE /= TREE_VOID  and then  VUE.TY in CLASS_SCALAR  then
	    D( CD_IMPL_SIZE, VUE, STATIC_VALUE );
	  end if;
	end;
----

      when STORAGE_SIZE =>
	REQUIRE_INTEGER_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	if PREFIX_TYPE.TY /= DN_TASK_SPEC and PREFIX_TYPE.TY /= DN_ACCESS then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "MUST BE ACCESS OR TASK TYPE");
	elsif LEGALE and then DEJA_VU (STOCKAGES_VUS, TYPE_ID) then					--| LOT 106 (LRM 13.1)
	  ERROR (D (LX_SRCPOS, EXP), "DUPLICATE LENGTH CLAUSE FOR STORAGE_SIZE (LRM 13.1)");
	elsif LEGALE and then PREFIX_TYPE.TY = DN_ACCESS and then D (SM_DERIVED, PREFIX_TYPE) /= TREE_VOID then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "STORAGE_SIZE CLAUSE FOR A DERIVED ACCESS TYPE (LRM 13.2)");
	else
	  if LEGALE then
	    STOCKAGES_VUS := APPEND (STOCKAGES_VUS, TYPE_ID);
	  end if;
	  D (SM_STORAGE_SIZE, PREFIX_TYPE, EXP);
	end if;

        when SMALL =>
	REQUIRE_REAL_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	if not IS_EMPTY (TYPESET) then
	  STATIC_VALUE := GET_STATIC_VALUE (EXP);
	  if STATIC_VALUE = TREE_VOID then
	    ERROR (D (LX_SRCPOS, EXP), "STATIC EXPRESSION REQUIRED");
	  end if;
	end if;
	if PREFIX_TYPE.TY /= DN_FIXED then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "MUST BE FIXED POINT TYPE");
	elsif LEGALE and then DEJA_VU (SMALLS_VUS, TYPE_ID) then					--| LOT 106 (LRM 13.1)
	  ERROR (D (LX_SRCPOS, EXP), "DUPLICATE LENGTH CLAUSE FOR SMALL (LRM 13.1)");
	else
	  if LEGALE then
	    SMALLS_VUS := APPEND (SMALLS_VUS, TYPE_ID);
	  end if;
	  D (CD_IMPL_SMALL, PREFIX_TYPE, STATIC_VALUE);
	  declare
	    use UARITH;
	    PREFIX_SUBTYPE : TREE := D (SM_TYPE_SPEC, D (SM_DEFN, PREFIX));
	    POW_32         : TREE := U_VALUE ("16#100000000#");
	  begin
	    if PREFIX_SUBTYPE.TY in DN_PRIVATE .. DN_L_PRIVATE then
	      PREFIX_SUBTYPE := D (SM_TYPE_SPEC, PREFIX_SUBTYPE);
	    elsif PREFIX_SUBTYPE.TY = DN_INCOMPLETE then
	      PREFIX_SUBTYPE := D (XD_FULL_TYPE_SPEC, PREFIX_SUBTYPE);
	    end if;
	    if PREFIX_SUBTYPE.TY = DN_FIXED then
	      D (CD_IMPL_SMALL, PREFIX_SUBTYPE, STATIC_VALUE);
	    end if;
	    D (SM_VALUE, D (AS_EXP1, D (SM_RANGE, PREFIX_TYPE)), (-POW_32) * STATIC_VALUE);
	    D (SM_VALUE, D (AS_EXP2, D (SM_RANGE, PREFIX_TYPE)), (POW_32 - U_VAL (1)) * STATIC_VALUE);
	  end;
	end if;

        when others =>
	ERROR( D( LX_SRCPOS, D( AS_USED_NAME_ID, ATTRIBUTE ) ), "THIS ATTRIBUTE NOT ALLOWED IN LENGTH CLAUSE" );
	EXP := RESOLVE_EXP( EXP, TREE_VOID );
      end case;
    end if;

    if  LEGALE  and then  ( DEJA_FORCE  or else  REQ_UTIL.EST_FORCE( PREFIX_TYPE ) )  then			--| LOT 106 (LRM 13.1) : APRES UNE
      ERROR( D( LX_SRCPOS, ATTRIBUTE ), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)" );	--| OCCURRENCE FORCANTE, OU EN
    end if;											--| CONTENANT UNE (bd1b06j)

  end	RESOLVE_LENGTH_REP;
	------------------


      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure RESOLVE_ENUM_REP (SIMPLE_NAME : in out TREE; EXP : TREE; H : H_TYPE) is
    ENUM_TYPE	 : TREE := EVAL_TYPE_MARK (SIMPLE_NAME);
    DUMMY		 : TREE;
    ENUM_LIST	 : SEQ_TYPE;
    ENUM		 : TREE;
    ITEM_LIST	 : SEQ_TYPE;
    ITEM		 : TREE;
    CHOICE	 : TREE;
    CHOICE_VALUE	 : TREE;
    CURRENT_VALUE	 : TREE;
    PRIOR_VALUE	 : TREE := TREE_VOID;
    DUMMY_ARRAY_TYPE : TREE;
  begin
    SIMPLE_NAME := RESOLVE_TYPE_MARK (SIMPLE_NAME);
    if ENUM_TYPE /= TREE_VOID and then ENUM_TYPE.TY /= DN_ENUMERATION then				--| LOT 106 (LRM 13.3)
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ENUMERATION REPRESENTATION CLAUSE FOR A TYPE THAT IS NOT AN ENUMERATION TYPE");
    end if;
    if ENUM_TYPE.TY /= DN_ENUMERATION then
      DUMMY := RESOLVE_EXP (EXP, TREE_VOID);
      return;
    end if;
    if SIMPLE_NAME.PT = P and then SIMPLE_NAME.TY = DN_USED_NAME_ID then				--| LOT 106 (LRM 13.1) : PREFIXE, DOUBLON
      declare
        TYPE_ID	: constant TREE	:= D (SM_DEFN, SIMPLE_NAME);
      begin
        if not PREFIXE_DE_CLAUSE (SIMPLE_NAME, SIMPLE_NAME, TYPE_ID, ENUM_TYPE, H) then
	DUMMY := RESOLVE_EXP (EXP, TREE_VOID);
	return;
        elsif DEJA_VU (ENUMS_VUS, TYPE_ID) then
	ERROR (D (LX_SRCPOS, EXP), "DUPLICATE ENUMERATION REPRESENTATION CLAUSE (LRM 13.1)");
        else
	ENUMS_VUS := APPEND (ENUMS_VUS, TYPE_ID);
        end if;
      end;
    end if;
    if REQ_UTIL.EST_FORCE (ENUM_TYPE) then								--| LOT 106 (LRM 13.1)
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)");
    end if;
	      -- (JUST IN CASE IT DOESN'T RESOLVE)
    D (SM_NORMALIZED_COMP_S, EXP, MAKE_GENERAL_ASSOC_S ((TREE_NIL, TREE_NIL)));

    DUMMY_ARRAY_TYPE := MAKE_ARRAY (SM_COMP_TYPE => MAKE (DN_UNIVERSAL_INTEGER), SM_INDEX_S => MAKE_INDEX_S (SINGLETON (ENUM_TYPE)));
    D (SM_BASE_TYPE, DUMMY_ARRAY_TYPE, DUMMY_ARRAY_TYPE);
    DUMMY := RESOLVE_EXP (EXP, DUMMY_ARRAY_TYPE);
    D (SM_EXP_TYPE, EXP, TREE_VOID);

	      -- CHECK AND INSERT VALUES
    ENUM_LIST := LIST (D (SM_LITERAL_S, ENUM_TYPE));
    ITEM_LIST := LIST (D (SM_NORMALIZED_COMP_S, EXP));
    if IS_EMPTY (ITEM_LIST) then
      return;
    end if;

    while not IS_EMPTY (ENUM_LIST) loop
      POP (ENUM_LIST, ENUM);
      if IS_EMPTY (ITEM_LIST) then
        ERROR (D (LX_SRCPOS, EXP), "TOO FEW VALUES");
        return;
      end if;
      POP (ITEM_LIST, ITEM);
      if ITEM.TY = DN_NAMED then
        CHOICE := HEAD (LIST (D (AS_CHOICE_S, ITEM)));
        ITEM   := D (AS_EXP, ITEM);
        if CHOICE.TY = DN_CHOICE_EXP then
	CHOICE_VALUE := GET_STATIC_VALUE (D (AS_EXP, CHOICE));
        elsif CHOICE.TY = DN_CHOICE_RANGE and then D (AS_DISCRETE_RANGE, CHOICE).TY = DN_RANGE then
	CHOICE_VALUE := GET_STATIC_VALUE (D (AS_EXP1, D (AS_DISCRETE_RANGE, CHOICE)));
	if CHOICE_VALUE /= TREE_VOID and then not UARITH.U_EQUAL (CHOICE_VALUE, D (AS_EXP2, D (AS_DISCRETE_RANGE, CHOICE))) then
	  ERROR (D (LX_SRCPOS, CHOICE), "DUPLICATES NOT ALLOWED");
	  return;
	end if;
        else
	CHOICE_VALUE := TREE_VOID;
        end if;
        if CHOICE_VALUE = TREE_VOID then
	ERROR (D (LX_SRCPOS, CHOICE), "MUST BE STATIC, NOT OTHERS");
	return;
        elsif not UARITH.U_EQUAL (CHOICE_VALUE, D (SM_POS, ENUM)) then
	ERROR (D (LX_SRCPOS, CHOICE), "MUST EXACTLY MATCH ENUM LITS");
	return;
        end if;
      end if;
      CURRENT_VALUE := GET_STATIC_VALUE (ITEM);
      if CURRENT_VALUE = TREE_VOID then
        ERROR (D (LX_SRCPOS, EXP), "STATIC VALUE REQUIRED");
        return;
      end if;

      if DI (SM_POS, ENUM) /= 0 and then UARITH."<=" (CURRENT_VALUE, PRIOR_VALUE) then
        ERROR (D (LX_SRCPOS, EXP), "VALUES MUST BE IN ORDER");
      end if;
      PRIOR_VALUE := CURRENT_VALUE;
      D (SM_REP, ENUM, CURRENT_VALUE);
    end loop;

    if not IS_EMPTY (ITEM_LIST) then
      ERROR (D (LX_SRCPOS, HEAD (ITEM_LIST)), "TOO MANY VALUES");
    end if;
  end RESOLVE_ENUM_REP;
--|#################################################################################################
--|     PROCEDURE RESOLVE_ADDRESS_REP
  procedure RESOLVE_ADDRESS_REP (SIMPLE_NAME : in out TREE; EXP : in out TREE; H : H_TYPE) is
    NAME_DEFSET : DEFSET_TYPE;
    NAME_ID     : TREE := TREE_VOID;
    TYPESET     : TYPESET_TYPE;
  begin
    FIND_DIRECT_VISIBILITY (SIMPLE_NAME, NAME_DEFSET);
    REQUIRE_CURRENT_REGION (SIMPLE_NAME, NAME_DEFSET, H);
    REQUIRE_UNIQUE_DEF (SIMPLE_NAME, NAME_DEFSET);
    NAME_ID := GET_THE_ID (NAME_DEFSET);
    case NAME_ID.TY is
      when CLASS_OBJECT_NAME =>
        STASH_DEFSET (SIMPLE_NAME, NAME_DEFSET);
        SIMPLE_NAME := RESOLVE_EXP (SIMPLE_NAME, GET_BASE_TYPE (NAME_ID));
      when CLASS_SUBPROG_NAME =>
        SIMPLE_NAME := RESOLVE_NAME (SIMPLE_NAME, NAME_ID);
      when DN_TYPE_ID =>
        if D (SM_TYPE_SPEC, NAME_ID).TY /= DN_TASK_SPEC then
	ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS CLAUSE NOT ALLOWED");
	NAME_ID := TREE_VOID;
        end if;
      when DN_ENTRY_ID =>
        SIMPLE_NAME := RESOLVE_NAME (SIMPLE_NAME, NAME_ID);
        if D (SM_SPEC, NAME_ID).TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, D (SM_SPEC, NAME_ID)) /= TREE_VOID then
	ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS FOR ENTRY FAMILY");
	NAME_ID := TREE_VOID;
        elsif D (SM_SPEC, NAME_ID).TY = DN_ENTRY and then D (AS_PARAM_S, D (SM_SPEC, NAME_ID)) /= TREE_VOID then
	declare										--| LOT 106 (LRM 13.5.1) : ENTREE
	  PARAMS	: SEQ_TYPE	:= LIST (D (AS_PARAM_S, D (SM_SPEC, NAME_ID)));	--| D'INTERRUPTION : PARAMETRES IN
	  PARAM	: TREE;								--| SEULEMENT (bd5101a)
	begin
	  while not IS_EMPTY (PARAMS) loop
	    POP (PARAMS, PARAM);
	    if PARAM.TY = DN_OUT or else PARAM.TY = DN_IN_OUT then
	      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS CLAUSE FOR AN ENTRY WITH OUT OR IN OUT PARAMETERS (LRM 13.5.1)");
	      NAME_ID := TREE_VOID;
	      exit;
	    end if;
	  end loop;
	end;
        end if;
      when DN_VOID =>
        null;
      when others =>
        ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS CLAUSE NOT ALLOWED");
        NAME_ID := TREE_VOID;
    end case;

    if PREDEFINED_ADDRESS = TREE_VOID then
      ERROR (D (LX_SRCPOS, EXP), "PREDEFINED SYSTEM NOT WITHED");
    end if;
    EVAL_EXP_TYPES (EXP, TYPESET);
    REQUIRE_TYPE (GET_BASE_TYPE (PREDEFINED_ADDRESS), EXP, TYPESET);
    EXP := RESOLVE_EXP (EXP, TYPESET);

    case NAME_ID.TY is
      when CLASS_OBJECT_NAME =>
        D (SM_ADDRESS, NAME_ID, EXP);
        if D (SM_OBJ_TYPE, NAME_ID).TY = DN_TASK_SPEC then
	D (SM_ADDRESS, D (SM_OBJ_TYPE, NAME_ID), EXP);
        end if;
      when CLASS_SUBPROG_NAME | DN_ENTRY_ID =>
        D (SM_ADDRESS, NAME_ID, EXP);
      when CLASS_TYPE_NAME =>
        D (SM_ADDRESS, D (SM_TYPE_SPEC, NAME_ID), EXP);
      when others =>
        null;
    end case;
  end RESOLVE_ADDRESS_REP;
      --|	LOT 106 (LRM 13.4) : VARIANTE LA PLUS INTERNE QUI CONTIENT LE COMPOSANT ID (TREE_VOID : PARTIE
      --|	FIXE).  DEUX COMPOSANTS DE VARIANTES DIFFERENTES PEUVENT PARTAGER LEUR PLACE ; SINON, NON.
  function VARIANTE_DE (COMP_LIST : TREE; ID : TREE; DANS : TREE) return TREE is
    DECLS	: SEQ_TYPE;
    DECL	: TREE;
    NOMS	: SEQ_TYPE;
    NOM	: TREE;
    VARIANT_PART	: TREE;
    VARIANTS	: SEQ_TYPE;
    VARIANT	: TREE;
    R	: TREE;
  begin
    if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
      return TREE_NIL;
    end if;
    if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
      DECLS := LIST (D (AS_DECL_S, COMP_LIST));
      while not IS_EMPTY (DECLS) loop
        POP (DECLS, DECL);
        if DECL.TY = DN_VARIABLE_DECL then
	NOMS := LIST (D (AS_SOURCE_NAME_S, DECL));
	while not IS_EMPTY (NOMS) loop
	  POP (NOMS, NOM);
	  if NOM = ID then
	    return DANS;
	  end if;
	end loop;
        end if;
      end loop;
    end if;
    VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
    if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
      VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
      while not IS_EMPTY (VARIANTS) loop
        POP (VARIANTS, VARIANT);
        if VARIANT.TY = DN_VARIANT then
	R := VARIANTE_DE (D (AS_COMP_LIST, VARIANT), ID, VARIANT);
	if R /= TREE_NIL then
	  return R;
	end if;
        end if;
      end loop;
    end if;
    return TREE_NIL;									--| PAS ICI
  end VARIANTE_DE;

  function ENTIER (V : TREE) return BOOLEAN is						--| VALEUR ENTIERE (PAS UN REEL)
  begin
    return V.PT = HI or else (V.PT = P and then V.TY = DN_NUM_VAL);
  end ENTIER;

      --|	PREMIER ET DERNIER BITS D'UNE CLAUSE DE COMPOSANT RESOLUE, SI STATIQUES.
  procedure BITS_DE (COMP_REP : TREE; PREMIER, DERNIER : out INTEGER; STATIQUE : out BOOLEAN) is
    use UARITH;
    POS	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP, COMP_REP));
    PLAGE	: constant TREE	:= D (AS_RANGE, COMP_REP);
  begin
    PREMIER := 0;
    DERNIER := 0;
    STATIQUE := FALSE;
    if POS = TREE_VOID or else PLAGE.PT /= P or else PLAGE.TY /= DN_RANGE
      or else GET_STATIC_VALUE (D (AS_EXP1, PLAGE)) = TREE_VOID or else GET_STATIC_VALUE (D (AS_EXP2, PLAGE)) = TREE_VOID
      or else not ENTIER (POS) or else not ENTIER (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)))
      or else not ENTIER (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)))
    then
      return;
    end if;
    if not (POS <= U_VAL (100_000)) or else not (POS >= U_VAL (0))
      or else not (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)) <= U_VAL (100_000))
      or else not (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)) <= U_VAL (100_000))
    then
      return;
    end if;
    PREMIER := U_POS (POS) * 8 + U_POS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)));
    DERNIER := U_POS (POS) * 8 + U_POS (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)));
    STATIQUE := U_POS (GET_STATIC_VALUE (D (AS_EXP2, PLAGE))) >= U_POS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)));
  end BITS_DE;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure RESOLVE_RECORD_REP (SIMPLE_NAME : in out TREE; ALIGNMENT : TREE; COMP_REP_S : TREE; H : H_TYPE) is
    DEFSET     : DEFSET_TYPE;
    NAME_ID    : TREE;
    NAME_TYPE  : TREE;
    RECORD_DEF : TREE;
    TYPESET    : TYPESET_TYPE;
    REP_LIST   : SEQ_TYPE := LIST (COMP_REP_S);
    COMP_REP   : TREE;
    REP_NAME   : TREE;
    REP_EXP    : TREE;
    REP_RANGE  : TREE;
    IS_SUBTYPE : Boolean;
    DEFLIST    : SEQ_TYPE;
    DEF	     : TREE;
    COMPOSANTS_VUS : SEQ_TYPE := (TREE_NIL, TREE_NIL);				--| LOT 106 : UNE CLAUSE PAR COMPOSANT
    CLAUSES_VUES   : SEQ_TYPE := (TREE_NIL, TREE_NIL);				--| CLAUSES DE COMPOSANT RESOLUES
  begin
    FIND_DIRECT_VISIBILITY (SIMPLE_NAME, DEFSET);
    REQUIRE_UNIQUE_DEF (SIMPLE_NAME, DEFSET);
    NAME_ID := GET_THE_ID (DEFSET);
    if NAME_ID.TY not in CLASS_TYPE_NAME or else GET_BASE_TYPE (NAME_ID).TY /= DN_RECORD then
      NAME_ID := TREE_VOID;
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "MUST BE RECORD TYPE");
      RECORD_DEF := TREE_VOID;
    else
      NAME_TYPE  := GET_BASE_TYPE (NAME_ID);
      RECORD_DEF := GET_DEF (HEAD (DEFSET));
      if not PREFIXE_DE_CLAUSE (SIMPLE_NAME, SIMPLE_NAME, NAME_ID, NAME_TYPE, H) then			--| LOT 106 (LRM 13.1)
        null;
      elsif DEJA_VU (RECORDS_VUS, NAME_ID) then
        ERROR (D (LX_SRCPOS, SIMPLE_NAME), "DUPLICATE RECORD REPRESENTATION CLAUSE (LRM 13.1)");
      else
        RECORDS_VUS := APPEND (RECORDS_VUS, NAME_ID);
        if REQ_UTIL.EST_FORCE (NAME_TYPE) then
	ERROR (D (LX_SRCPOS, SIMPLE_NAME), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)");
        end if;
      end if;
    end if;
    SIMPLE_NAME := MAKE_USED_NAME_ID_FROM_OBJECT (SIMPLE_NAME);
    D (SM_DEFN, SIMPLE_NAME, NAME_ID);

    WALK_ITEM_S (D (AS_PRAGMA_S, ALIGNMENT), H);
    if D (AS_EXP, ALIGNMENT) /= TREE_VOID then
      EVAL_EXP_TYPES (D (AS_EXP, ALIGNMENT), TYPESET);
      REQUIRE_INTEGER_TYPE (D (AS_EXP, ALIGNMENT), TYPESET);
      REQUIRE_UNIQUE_TYPE (D (AS_EXP, ALIGNMENT), TYPESET);
      D (AS_EXP, ALIGNMENT, RESOLVE_EXP (D (AS_EXP, ALIGNMENT), TYPESET));
      if not IS_EMPTY (TYPESET) and then GET_STATIC_VALUE (D (AS_EXP, ALIGNMENT)) = TREE_VOID then
        ERROR (D (LX_SRCPOS, ALIGNMENT), "ALIGNMENT NOT STATIC");
      end if;
    end if;

    while not IS_EMPTY (REP_LIST) loop
      POP (REP_LIST, COMP_REP);
      if COMP_REP.TY = DN_COMP_REP then
        REP_NAME  := D (AS_NAME, COMP_REP);
        REP_EXP   := D (AS_EXP, COMP_REP);
        REP_RANGE := D (AS_RANGE, COMP_REP);

        REP_NAME := MAKE_USED_NAME_ID_FROM_OBJECT (REP_NAME);
        D (SM_DEFN, REP_NAME, TREE_VOID);
        if RECORD_DEF /= TREE_VOID then
	DEFLIST := LIST (D (LX_SYMREP, REP_NAME));
	while not IS_EMPTY (DEFLIST) loop
	  POP (DEFLIST, DEF);
	  if D (XD_REGION_DEF, DEF) = RECORD_DEF then
	    D (SM_DEFN, REP_NAME, D (XD_SOURCE_NAME, DEF));
	    exit;
	  end if;
	end loop;
	if D (SM_DEFN, REP_NAME) = TREE_VOID then
	  ERROR (D (LX_SRCPOS, REP_NAME), "NOT A COMPONENT OF RECORD");
	elsif DEJA_VU (COMPOSANTS_VUS, D (SM_DEFN, REP_NAME)) then					--| LOT 106 (LRM 13.4)
	  ERROR (D (LX_SRCPOS, REP_NAME), "SECOND COMPONENT CLAUSE FOR THE SAME COMPONENT (LRM 13.4)");
	else
	  COMPOSANTS_VUS := APPEND (COMPOSANTS_VUS, D (SM_DEFN, REP_NAME));
	  if not STATIQUE_POUR_TAILLE (D (SM_OBJ_TYPE, D (SM_DEFN, REP_NAME))) then
	    ERROR (D (LX_SRCPOS, REP_NAME), "COMPONENT CLAUSE FOR A COMPONENT WITH NONSTATIC CONSTRAINTS (LRM 13.4)");
	  end if;
	end if;
        end if;

        EVAL_EXP_TYPES (REP_EXP, TYPESET);
        REQUIRE_INTEGER_TYPE (REP_EXP, TYPESET);
        REQUIRE_UNIQUE_TYPE (REP_EXP, TYPESET);
        REP_EXP := RESOLVE_EXP (REP_EXP, TYPESET);
        if not IS_EMPTY (TYPESET) and then GET_STATIC_VALUE (REP_EXP) = TREE_VOID then			--| LOT 106 (LRM 13.4)
	ERROR (D (LX_SRCPOS, REP_EXP), "STATIC EXPRESSION REQUIRED FOR THE POSITION");
        end if;

        EVAL_EXP_SUBTYPE_TYPES (REP_RANGE, TYPESET, IS_SUBTYPE);
        REQUIRE_INTEGER_TYPE (REP_RANGE, TYPESET);
        REQUIRE_UNIQUE_TYPE (REP_RANGE, TYPESET);
        REP_RANGE := RESOLVE_DISCRETE_RANGE (REP_RANGE, GET_THE_TYPE (TYPESET));
        if REP_RANGE.TY = DN_RANGE and then GET_STATIC_VALUE (D (AS_EXP1, REP_RANGE)) /= TREE_VOID and then GET_STATIC_VALUE (D (AS_EXP2, REP_RANGE)) /= TREE_VOID then
	null;
        else
	ERROR (D (LX_SRCPOS, REP_RANGE), "STATIC RANGE REQUIRED");
        end if;

        D (AS_NAME, COMP_REP, REP_NAME);
        D (AS_EXP, COMP_REP, REP_EXP);
        D (AS_RANGE, COMP_REP, REP_RANGE);

        if NAME_ID /= TREE_VOID and then D (SM_DEFN, REP_NAME) /= TREE_VOID then			--| LOT 106 (LRM 13.4) : PAS DE
	declare										--| RECOUVREMENT ENTRE COMPOSANTS
	  P1, D1, P2, D2	: INTEGER;							--| QUI COEXISTENT (bd4009a)
	  S1, S2		: BOOLEAN;
	  AUTRES		: SEQ_TYPE	:= CLAUSES_VUES;
	  AUTRE		: TREE;
	  V1, V2		: TREE;
	  COMPS		: constant TREE	:= D (SM_COMP_LIST, GET_BASE_STRUCT (NAME_TYPE));
	begin
	  BITS_DE (COMP_REP, P1, D1, S1);
	  if S1 then
	    V1 := VARIANTE_DE (COMPS, D (SM_DEFN, REP_NAME), TREE_VOID);
	    if V1 = TREE_NIL then  V1 := TREE_VOID;  end if;				--| DISCRIMINANT : PARTIE FIXE
	    while not IS_EMPTY (AUTRES) loop
	      POP (AUTRES, AUTRE);
	      BITS_DE (AUTRE, P2, D2, S2);
	      if S2 and then P1 <= D2 and then P2 <= D1 then
	        V2 := VARIANTE_DE (COMPS, D (SM_DEFN, D (AS_NAME, AUTRE)), TREE_VOID);
	        if V2 = TREE_NIL then  V2 := TREE_VOID;  end if;
	        if V1 = V2 or else V1 = TREE_VOID or else V2 = TREE_VOID then
		ERROR (D (LX_SRCPOS, REP_NAME), "OVERLAPPING STORAGE FOR COMPONENTS (LRM 13.4)");
		exit;
	        end if;
	      end if;
	    end loop;
	    CLAUSES_VUES := APPEND (CLAUSES_VUES, COMP_REP);
	  end if;
	end;
        end if;
      else -- MUST BE PRAGMA
        WALK (D (AS_PRAGMA, COMP_REP), H);
      end if;
    end loop;
  end RESOLVE_RECORD_REP;

   --|----------------------------------------------------------------------------------------------
end REP_CLAU;
