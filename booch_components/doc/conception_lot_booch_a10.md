# Lot Booch A10 — agrégat à choix `others` affecté à un composant tableau à bornes non statiques

*11 décembre 2026. Base : dépôt à `46db55b` (lot A9 commité). Livré : `lot_A10.patch`, `lot_A10_blocs.md`, témoin `agrcomp1.ada`.*

## Le défaut

```ada
type V is array (1 .. N) of INTEGER;          -- N non statique
type R is
	record
		A : V;
		B : INTEGER;
	end record;
X : R;
...
X.A := (others => 1);                         -- TROU CODE_ARRAY_AGGREGATE_OPERAND
X.A := (1, 1, others => 1);                   -- de meme
```

Hors Booch : rencontré en réduisant A9, puis de nouveau en écrivant son témoin. Passaient déjà : `X.A := (1 .. N => 1)`, `X.A := V'(others => 1)`, `X := (A => (others => 1), B => 5)`.

## Cause

`A` est un composant dynamique de l'option B : l'objet porte un descripteur (bornes, taille, déplacement des données). `EXPANDER.INSTRUCTIONS`, branche `DESTINATION_SELECTED`, construit la valeur d'un agrégat par `CODE_ARRAY_OPERAND` dans le contexte du type **de base**, non contraint, puis la copie après contrôle des longueurs. Avec `others` les bornes sont celles de la destination (LRM 4.3.2) ; le contexte non contraint ne les donne pas.

## Correction

Les bornes sont dans le descripteur de l'objet, et `AGREGATS` sait écrire un agrégat « aux bornes du descripteur » (contexte `DESC_VAR`, employé par `CODE_VALEUR_COMPOSANT_DYNAMIQUE` pour un composant d'un agrégat d'article).

- `AGREGATS.CODE_AGREGAT_AU_DESCRIPTEUR( AGG, COMP_ID, DESC )`, exportée par `EXPRESSIONS` : pile = adresse à remplir, `DESC` = cellule contenant l'adresse du descripteur.
- `INSTRUCTIONS`, composant dynamique, agrégat avec `others` : ni glissement ni contrôle de longueur. Si l'agrégat lit l'objet dont le composant fait partie, ou si la racine de la destination n'est pas un simple nom d'objet, il est construit dans un temporaire de la co-pile puis copié (LRM 5.2, doctrine du lot 88) ; sinon il est écrit en place.
- `A_OTHERS`, locale à la branche « objet », remonte au niveau du paquetage. `LIT_LA_DESTINATION( SRC_EXP, DST_NAME )` est nouvelle : racine de la destination, puis `REFERENCE_OBJET`.

L'agrégat sans `others` garde le chemin d'avant.

## Témoin `agrcomp1.ada`

Une procédure `ESSAI (L, H)` déclare un article à quatre composants dynamiques (type nommé, contrainte anonyme, deux dimensions, tableau d'accès) entre des voisins scalaires, appelée avec des bornes statiques, non statiques, un seul élément, et un intervalle nul. Contrôles : `others` seul, positionnel puis `others`, agrégat qui lit sa destination, deux dimensions, allocateur évalué une fois par composant, article dans un article, élément d'un tableau d'articles, objet désigné. Hors de `ESSAI` : article à discriminants, composants `STRING (1 .. D)` et `VEC (D .. F)`.

Passe sous GNAT 14.2. Avant : TROU. Après : `PASSED`.

## Contrôles

| Contrôle | Résultat |
|---|---|
| point fixe | `T_t = T_u`, 13 198 736 octets ; `.BDY` et `.DCL` du runtime inchangés |
| code du compilateur | seules les unités de l'expanseur changent |
| ACVC série C hors tâches | 1 891 PASSED sur 2 521, aucun verdict changé |
| ACVC série B | aucun verdict changé |
| Booch, compilation | 1 002 / 1 002 |

## Trouvé en route

**A12 — un agrégat qui relit sa destination est mal évalué dès que la destination n'est pas une variable entière.** Avec `X.A = (1, 2, 3)`, `X.A := (X.A (3), X.A (2), X.A (1))` donne `(3, 2, 3)`. Carte, GNAT pour oracle (`a12_agregat_relit_destination.ada`) :

| Destination | Résultat |
|---|---|
| variable tableau ou article, tranche de variable | juste (lots 50 et 88) |
| composant tableau ou article `X.A`, `X.Q` | faux |
| élément `U (I)`, `W (I)`, composant d'élément `T (I).A` | faux |
| objet désigné `L.all`, composant `L.A` | faux |
| tranche de composant `X.A (1 .. 2)` | faux |

Non corrigé ici. `LIT_LA_DESTINATION` est la question à poser dans ces branches.

**Contrôle de légalité absent.** `T : VEC (D .. 2 * D)`, `D` discriminant, est accepté ; LRM 3.7.1 demande que le discriminant apparaisse seul dans la contrainte (GNAT : « discriminant in constraint must appear alone »).
