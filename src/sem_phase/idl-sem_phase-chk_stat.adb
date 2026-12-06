------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate (IDL.SEM_PHASE)
    --|----------------------------------------------------------------------------------------------
    --| CHK_STAT
    --|----------------------------------------------------------------------------------------------
package body CHK_STAT is
  use EXPRESO;
  use REQ_UTIL; -- GET_BASE_STRUCT

        -- FUNCTIONS TO CHECK FOR STATIC RANGES AND SUBTYPES
        -- THE IMPLEMENTATION OF THESE FUNCTIONS FOLLOWS RM 4.9/11

  function IS_STATIC_RANGE (A : TREE) return Boolean is
  begin
    return A.TY = DN_RANGE and then GET_STATIC_VALUE (D (AS_EXP1, A)) /= TREE_VOID and then GET_STATIC_VALUE (D (AS_EXP2, A)) /= TREE_VOID;
  end IS_STATIC_RANGE;

  function IS_STATIC_SUBTYPE (A : TREE) return Boolean is
  begin
    if A.TY in CLASS_PRIVATE_SPEC then
      return GET_BASE_STRUCT (A).TY in CLASS_SCALAR and then IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, A));
    elsif A.TY = DN_INCOMPLETE then
      return GET_BASE_STRUCT (A).TY in CLASS_SCALAR and then IS_STATIC_SUBTYPE (D (XD_FULL_TYPE_SPEC, A));
    end if;

    if A.TY not in CLASS_SCALAR then
      return False;
    end if;

    if D (SM_BASE_TYPE, A) = A then
		    -- THIS IS A SCALAR BASE TYPE; TEST FOR GENERIC FORMAL TYPE
      return D (SM_RANGE, A) /= TREE_VOID;
    else
		    -- THIS A SUBTYPE, NOT A BASE TYPE
      return IS_STATIC_RANGE (D (SM_RANGE, A)) and then IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, D (SM_RANGE, A)));
    end if;
  end IS_STATIC_SUBTYPE;

  function IS_STATIC_DISCRETE_RANGE (A : TREE) return Boolean is
  begin
    case A.TY is
      when DN_DISCRETE_SUBTYPE =>
        return IS_STATIC_DISCRETE_RANGE (D (AS_SUBTYPE_INDICATION, A));
      when DN_SUBTYPE_INDICATION =>
        if D (AS_CONSTRAINT, A) = TREE_VOID then
	return IS_STATIC_DISCRETE_RANGE (D (AS_NAME, A));
        else
	return IS_STATIC_DISCRETE_RANGE (D (AS_NAME, A)) and then IS_STATIC_RANGE (D (AS_CONSTRAINT, A));
        end if;
      when DN_RANGE =>
        return IS_STATIC_RANGE (A);
      when DN_USED_NAME_ID =>
        return D (SM_DEFN, A) /= TREE_VOID and then IS_STATIC_DISCRETE_RANGE (D (SM_EXP_TYPE, D (SM_DEFN, A)));
      when DN_SELECTED =>
        return IS_STATIC_DISCRETE_RANGE (D (AS_DESIGNATOR, A));
      when others =>
        return False;
    end case;
  end IS_STATIC_DISCRETE_RANGE;

  function IS_STATIC_INDEX_CONSTRAINT (ARRAY_TYPE, INDEX_CONSTRAINT : TREE) return Boolean is
    INDEX_LIST	: SEQ_TYPE := LIST (D (AS_DISCRETE_RANGE_S, INDEX_CONSTRAINT));
    INDEX		: TREE;
    ARRAY_TYPE_SPEC : TREE	 := ARRAY_TYPE;
  begin
    while not IS_EMPTY (INDEX_LIST) loop
      POP (INDEX_LIST, INDEX);

      if not IS_STATIC_DISCRETE_RANGE (INDEX) then
        return False;
      end if;
    end loop;

    if ARRAY_TYPE_SPEC.TY in CLASS_PRIVATE_SPEC then
      ARRAY_TYPE_SPEC := D (SM_TYPE_SPEC, ARRAY_TYPE_SPEC);
    elsif ARRAY_TYPE_SPEC.TY = DN_INCOMPLETE then
      ARRAY_TYPE_SPEC := D (XD_FULL_TYPE_SPEC, ARRAY_TYPE_SPEC);
    end if;

    if ARRAY_TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY then
		    -- $$$$ SHOULD NOT HAPPEN [RM 3.6.1/3]
      return False;
    end if;

    INDEX_LIST := LIST (D (SM_INDEX_S, ARRAY_TYPE_SPEC));
    while not IS_EMPTY (INDEX_LIST) loop
      POP (INDEX_LIST, INDEX);
      if not IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, INDEX)) then
        return False;
      end if;
    end loop;

    return True;
  end IS_STATIC_INDEX_CONSTRAINT;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 98 : EXPRESSION STATIQUE AU SENS DE L'ADA 83 (LRM 4.9).  SM_VALUE EST LA VALEUR CALCULEE A LA
      --|	COMPILATION, QUI SERT AUSSI AU REPLI DES CONSTANTES ; UNE EXPRESSION STATIQUE A UNE VALEUR, ET DE
      --|	PLUS : CONVERSION, FORME DE CONTROLE ET TEST D'APPARTENANCE NE SONT PAS STATIQUES ; UNE EXPRESSION
      --|	QUALIFIEE L'EST SI SA MARQUE DE TYPE DESIGNE UN SOUS-TYPE STATIQUE ; UNE CONSTANTE SI ELLE EST
      --|	DECLAREE (NON RENOMMEE) AVEC UN SOUS-TYPE STATIQUE ET UNE VALEUR INITIALE STATIQUE ; UN ATTRIBUT
      --|	SI SON PREFIXE DESIGNE UN SOUS-TYPE STATIQUE ET SON PARAMETRE EVENTUEL EST STATIQUE.
  function EST_STATIQUE (EXP : TREE) return BOOLEAN is
    DEFN	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if EXP = TREE_VOID or else EXP.PT /= P or else EXP.TY not in CLASS_EXP then
      return FALSE;
    end if;
    if GET_STATIC_VALUE (EXP) = TREE_VOID then
      return FALSE;
    end if;
    case EXP.TY is
      when DN_USED_OBJECT_ID =>
        DEFN := D (SM_DEFN, EXP);
        if DEFN.PT = P and then DEFN.TY = DN_CONSTANT_ID then
	return not DB (SM_RENAMES_OBJ, DEFN)
	  and then IS_STATIC_SUBTYPE (D (SM_OBJ_TYPE, DEFN))
	  and then EST_STATIQUE (D (SM_INIT_EXP, DEFN));
        end if;
        return TRUE;
      when DN_SELECTED =>
        return EST_STATIQUE (D (AS_DESIGNATOR, EXP));
      when DN_PARENTHESIZED =>
        return EST_STATIQUE (D (AS_EXP, EXP));
      when DN_QUALIFIED =>
        return IS_STATIC_SUBTYPE (D (SM_EXP_TYPE, EXP)) and then EST_STATIQUE (D (AS_EXP, EXP));
      when DN_CONVERSION | DN_SHORT_CIRCUIT | DN_RANGE_MEMBERSHIP | DN_TYPE_MEMBERSHIP =>
        return FALSE;
      when DN_FUNCTION_CALL =>
        if D (AS_GENERAL_ASSOC_S, EXP).PT = P then
	SEQ := LIST (D (AS_GENERAL_ASSOC_S, EXP));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if X.PT = P and then X.TY = DN_ASSOC then
	    X := D (AS_EXP, X);
	  end if;
	  if not EST_STATIQUE (X) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return TRUE;
      when DN_ATTRIBUTE =>
        X := D (AS_NAME, EXP);
        if X.PT = P and then X.TY = DN_SELECTED then
	X := D (AS_DESIGNATOR, X);
        end if;
        if X.PT = P and then X.TY in CLASS_DESIGNATOR then
	DEFN := D (SM_DEFN, X);
	if DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME
	  or else not IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, DEFN))
	then
	  return FALSE;
	end if;
        end if;
        return D (AS_EXP, EXP) = TREE_VOID or else EST_STATIQUE (D (AS_EXP, EXP));
      when others =>
        return TRUE;
    end case;
  end EST_STATIQUE;

  function VALEUR_STATIQUE (EXP : TREE) return TREE is
  begin
    if EST_STATIQUE (EXP) then
      return GET_STATIC_VALUE (EXP);
    end if;
    return TREE_VOID;
  end VALEUR_STATIQUE;

      --|	INTERVALLE DISCRET STATIQUE (CHOIX D'UN CASE OU D'UNE PARTIE VARIANTE) ; INCONNU => VRAI
  function INTERVALLE_STATIQUE (R : TREE) return BOOLEAN is
    DEFN	: TREE;
  begin
    if R = TREE_VOID or else R.PT /= P then
      return TRUE;
    end if;
    case R.TY is
      when DN_RANGE =>
        return EST_STATIQUE (D (AS_EXP1, R)) and then EST_STATIQUE (D (AS_EXP2, R));
      when DN_RANGE_ATTRIBUTE =>
        return FALSE;
      when DN_DISCRETE_SUBTYPE =>
        return INTERVALLE_STATIQUE (D (AS_SUBTYPE_INDICATION, R));
      when DN_SUBTYPE_INDICATION =>
        if D (AS_CONSTRAINT, R) /= TREE_VOID and then not INTERVALLE_STATIQUE (D (AS_CONSTRAINT, R)) then
	return FALSE;
        end if;
        return INTERVALLE_STATIQUE (D (AS_NAME, R));
      when DN_SELECTED =>
        return INTERVALLE_STATIQUE (D (AS_DESIGNATOR, R));
      when DN_USED_NAME_ID =>
        DEFN := D (SM_DEFN, R);
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	return IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, DEFN));
        end if;
        return TRUE;
      when others =>
        return TRUE;
    end case;
  end INTERVALLE_STATIQUE;

   --|----------------------------------------------------------------------------------------------
end CHK_STAT;
