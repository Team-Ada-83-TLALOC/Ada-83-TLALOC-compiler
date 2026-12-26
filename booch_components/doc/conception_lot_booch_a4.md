# Lot Booch A4 — sous-type d'indice donné par `X'RANGE`, `X` objet d'un type tableau non contraint

*11 décembre 2026. Base : dépôt à `78d7bc0` (lot A2 commité). Non poussé : livré en `lot_A4.patch`, `lot_A4_blocs.md`, témoin `rngattr1.ada`. Origine : campagne Booch, anomalie A4 (`claude/campagne_booch_m0_m1.md`).*

## 1. Le défaut

```ada
function F (P : in STRING) return INTEGER is
	type TAB is array (P'RANGE) of NATURAL;
	T : TAB;
```

| Forme | Avant | Après |
|---|---|---|
| `T'FIRST`, `T'LAST`, `T'LENGTH`, `T (I) := ...` | justes | justes |
| `T := (others => 5)` | ne rend pas la main, ou mémoire épuisée | juste |
| `T` passé à un sous-programme (`in`, `in out`, `out`) | `CONSTRAINT_ERROR` à l'appel | juste |
| `array (POSITIVE range X'RANGE)`, même avec `X` contraint statique | comme ci-dessus | juste |
| `X : constant STRING := P;` puis `array (X'RANGE)` | comme ci-dessus | juste |
| `array (P'FIRST .. P'LAST)`, `subtype R is INTEGER range P'RANGE; array (R)`, `X'RANGE` avec `X : STRING (1 .. N)` | justes | justes |

Hors généricité. Dans Booch : `Skip_Table` des deux recherches de motif.

## 2. La cause

`GET_SUBTYPE_OF_DISCRETE_RANGE` (`def_walk`) rend, pour `X'RANGE`, le sous-type d'indice du sous-type du préfixe. Pour un objet d'un type non contraint, c'est celui du type : `POSITIVE`. Vu à la trace dans l'agrégat : `SM_RANGE` du sous-type d'indice = `DN_RANGE` de deux littéraux, 1 et 2 147 483 647.

L'élaboration du type lit l'intervalle **source** (bornes du bloc info justes) ; l'agrégat (`ADD_INDEX_DIMENSION`) et le contrôle des paramètres lisent `SM_RANGE` du sous-type d'indice. D'où un type à moitié juste.

Pour `S range X'RANGE`, la branche `DN_DISCRETE_SUBTYPE` ne suivait que la contrainte `DN_RANGE` et rendait sinon le sous-type de la marque.

## 3. La correction

Dans `GET_SUBTYPE_OF_DISCRETE_RANGE` seulement :

1. Préfixe objet dont le sous-type est un tableau non contraint (indice `DN_INDEX`) : sous-type anonyme, copie de la base, dont `SM_RANGE` est le nœud `DN_RANGE_ATTRIBUTE`. C'est la forme que donne déjà `subtype R is INTEGER range P'RANGE`, lue par l'expanseur depuis le lot 80 (`CODE_DISCRETE_RANGE_BOUND`).
2. `S range X'RANGE` : la contrainte `DN_RANGE_ATTRIBUTE` est suivie comme `DN_RANGE`.

Rien n'est changé dans l'expanseur.

La fonction sert aussi au paramètre de boucle (`for I in X'RANGE`, `stm_walk`) et aux choix d'agrégat (`expreso`) : avec `X` non contraint, `I` reçoit le sous-type anonyme au lieu de `POSITIVE`.

## 4. Mesures

| Contrôle | Résultat |
|---|---|
| Point fixe | TLALOC reconstruit par le compilateur corrigé = le compilateur corrigé (13 140 536 octets), dès la première reconstruction : le code de TLALOC n'est pas changé |
| ACVC série B (référence `b7845f0`) | 1 184 B_PASSED des deux côtés, aucun verdict ni compte de lignes manquées changé |
| ACVC série C hors tasking | 1 891 PASSED des deux côtés, aucun verdict changé sur 2 521 tests |
| Témoin `rngattr1` | avant : mémoire épuisée au premier appel ; après : PASSED |
| Corpus Booch recompilé en entier | 1 002 / 1 002 |
| Booch `test_pattern_kmp` (2 006 essais) | KMP : 1 110 écarts → 0 |

La référence ACVC est celle du lot A2, qui n'avait changé aucun verdict. Aucun test ACVC ne couvre ce cas.

## 5. Non traité, vu en passant

- L'agrégat relit les bornes par `SM_RANGE` : pour `array (1 .. N)`, il réévalue `N` au lieu de lire le bloc info du type. Si `N` a changé depuis l'élaboration du type, les bornes de l'agrégat ne sont plus celles du type. Non essayé.
- `U_MEMBER` (`uarith`) écrit `!! $$$$ RANGE ATTR DISCR SUBT` pour un `DN_RANGE_ATTRIBUTE` : non atteint par le témoin.
