# Lot A4 — sous-type d'indice donné par `X'RANGE`, `X` objet d'un type tableau non contraint

Base : dépôt à `78d7bc0`. Un seul fichier touché : `src/sem_phase/idl-sem_phase-def_walk.adb`,
fonction `GET_SUBTYPE_OF_DISCRETE_RANGE`. Le même changement est dans `lot_A4.patch`.

## Pourquoi

Pour un intervalle discret `X'RANGE`, la fonction rend le sous-type d'indice du **sous-type du préfixe**.
Si `X` est un objet d'un type tableau non contraint (paramètre formel `P : STRING`, constante
`X : constant STRING := P`, objet désigné par un accès), ce sous-type est celui du **type** : `POSITIVE`,
de 1 à 2 147 483 647. Le type `array (P'RANGE) of ...` recevait donc un sous-type d'indice faux.

L'expanseur élabore les bornes du type à partir de l'intervalle source (`_FST_1`, `_LST_1` justes, d'où
`T'FIRST` et `T'LAST` justes), mais l'agrégat et le contrôle d'un paramètre lisent `SM_RANGE` du sous-type
d'indice : boucle de 1 à 2 147 483 647 pour `(others => ...)`, `CONSTRAINT_ERROR` à l'appel.

La correction rend, dans ce cas, un sous-type anonyme dont `SM_RANGE` est l'attribut lui-même. C'est la
forme que produit déjà `subtype R is INTEGER range P'RANGE;`, que l'expanseur sait lire (lot 80).

Second défaut, dans la même fonction : `S range X'RANGE` rendait le sous-type de la marque `S`, quel que
soit `X`. Le cas `DN_RANGE` était traité, pas `DN_RANGE_ATTRIBUTE`.

## Bloc 1 — branche `when DN_RANGE_ATTRIBUTE`, fin de la branche

**À remplacer** :

```ada
	if INDEX.TY = DN_INDEX then
	  return D (SM_TYPE_SPEC, INDEX);
	else
	  return INDEX;
	end if;
```

**Par** :

```ada
	if INDEX.TY = DN_INDEX then
	  RESULT := D (SM_TYPE_SPEC, INDEX);
	  if PREFIX.TY /= DN_USED_NAME_ID and then RESULT.PT = P					--| PREFIXE OBJET D'UN TYPE TABLEAU NON
	    and then GET_BASE_STRUCT (RESULT).TY in DN_ENUMERATION .. DN_INTEGER			--| CONTRAINT (PARAMETRE FORMEL, CONSTANTE,
	  then										--| DESIGNE) : LES BORNES SONT CELLES DE
	    RESULT := COPY_NODE (GET_BASE_STRUCT (RESULT));					--| L'OBJET, ET NON CELLES DU SOUS-TYPE
	    D (SM_RANGE, RESULT, DISCRETE_RANGE);						--| D'INDICE DU TYPE (LRM 3.6.2) :
	    D (SM_DERIVED, RESULT, TREE_VOID);						--| SOUS-TYPE ANONYME DONT L'INTERVALLE
	    DB (SM_IS_ANONYMOUS, RESULT, True);						--| EST L'ATTRIBUT LUI-MEME
	  end if;
	  return RESULT;
	else
	  return INDEX;
	end if;
```

`INDEX.TY = DN_INDEX` est le cas du préfixe non contraint (`SM_INDEX_S` d'un `DN_ARRAY`). Les trois
affectations sont celles de la branche `DN_RANGE`, quelques lignes plus haut.

## Bloc 2 — branche `when DN_DISCRETE_SUBTYPE`

**À remplacer** :

```ada
	if CONSTRAINT.TY = DN_RANGE then
```

**Par** :

```ada
	if CONSTRAINT.TY = DN_RANGE or else CONSTRAINT.TY = DN_RANGE_ATTRIBUTE then			--| AUSSI S RANGE X'RANGE
```

## Portée

La fonction sert aussi au paramètre d'une boucle `for I in X'RANGE` (`stm_walk`) et aux choix d'un agrégat
(`expreso`). Avec `X` non contraint, `I` reçoit maintenant le sous-type anonyme au lieu de `POSITIVE`.
Le code de TLALOC lui-même n'en est pas changé (point fixe dès la première reconstruction).

## Témoin

`rngattr1.ada` (avec REPORT) : agrégat, paramètres `in`, `in out` et `out`, tranche, tableau vide,
`POSITIVE range P'RANGE`, constante non contrainte, objet désigné, indice énuméré, `M'RANGE (2)`,
boucle avec `case`. Avant le lot : mémoire épuisée dès le premier appel. Après : `RNGATTR1 PASSED`.
