# Lot Booch A17 — tranche d'un tableau dont les éléments ont une taille non statique

*12 décembre 2026. Base : dépôt à `d0b5e09`. Livré : `lot_A17.patch`, `lot_A17_blocs.md`, témoin `trdyn1.ada`.*

## Le défaut

Trouvé par B04 sur `Pattern_Match_Regular_Expression` (programme `U11`, 4 lignes de trace sur 24) : le
corps passe une tranche d'un tableau d'articles à variantes, `Full_Pattern (Pattern_Index + 1 ..
Full_Pattern'Last)`, et une variante contient un tableau `1 .. The_Size`.

`CODE_SLICE` (`src/expander/expander-expressions.adb`) calcule l'adresse d'une tranche par
`(L - FIRST) * pas` et prenait le pas à la compilation : `COMP_SIZE_BITS( SLICE_COMP_TYPE )`. Pour un
élément dont la taille n'est connue qu'à l'exécution, cette fonction rend 0. Conséquences, sans aucun
message :

- toute tranche désignait le premier élément du préfixe ;
- la taille de la tranche valait 0 : une affectation ne copiait rien, une égalité était toujours vraie.

L'indexation n'était pas touchée : `CODE_INDEXED` lit le pas dans le bloc info (`.COMP_SIZ`, en bits).

## La correction

Quand `COMP_SIZE = 0`, le pas est lu à l'exécution dans le bloc info du préfixe, là où `FIRST(préfixe)`
est déjà lu, et gardé en bits dans une cellule `__PAS<n>` pour ses deux autres emplois (taille de la
tranche, bloc info anonyme de la tranche source). Trois procédures locales : `NOM_PAS`, `RANGER_PAS`,
`EMPILER_PAS`.

| Préfixe | Où le pas est lu |
|---|---|
| objet ou paramètre | `BORNE_PREFIXE( ".COMP_SIZ" )` |
| appel de fonction, tranche (doublet) | `info + 4` |
| accès (Q1b) | `CHAMP_EN_TETE( INF, ARR, "COMP_SIZ" )` |
| composant dynamique (descripteur) | `CODI.DESC_COMP_SIZ`, en octets, remis en bits |
| composant à bornes statiques | `BORNE_COMPOSANT( "_COMP_SIZ" )` |
| indexé ou `.all` sans bloc info (deux sites) | pas de source : `TROU`, bruyant |

Quand le pas est statique, le code émis ne change pas d'une instruction : ni cellule ni étiquette
nouvelle. Le compilateur reste à son point fixe en deux générations.

## Ce qui est exercé

Le témoin et Booch passent par les deux premières lignes du tableau. Les trois suivantes sont écrites
mais aucun programme ne les atteint aujourd'hui, parce que la construction en amont ne marche pas :

- tableau **alloué** d'éléments de taille non statique : anomalie A18 (ci-dessous) ;
- **composant** tableau d'éléments de taille non statique dans un article : le compilateur s'arrête sur
  un `TROU` (`CHAMPS_REGULIERS : offset non statique`, ou `CODE_POSER_COMPOSANTS_RECORDS tableau de
  records dynamiques non contraints en composant`). Limite annoncée, pas résultat faux.

## A18, trouvée en écrivant le témoin

`P : ACC_ELEMS := new ELEMS (0 .. 5);` avec `ELEM` de taille non statique, puis `P.all := A;` ou
`P (3).V := 7;` : faute de segmentation. `ALLOUER_EN_TETE_CONTRAINT`
(`expander-expressions-allocateurs.adb`) prend lui aussi `COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) )`, donc
0 : il alloue l'en-tête seul et y écrit `COMP_SIZ = 0`. Il faut calculer la taille de l'élément à
l'exécution, comme le fait la déclaration d'objet (gabarit `__TMX`). Réduction : `a18_ac1.ada`. Non
corrigée.

## Validation

- Témoin `trdyn1` : `PASSED` sous GNAT 14.2 (`-gnat83 -gnato -gnatE`) ; `FAILED` puis
  `CONSTRAINT_ERROR` avant ; `PASSED` après. Il couvre : tranche en paramètre `in` et `in out`, tranche
  d'un paramètre (récursif), affectation entre tableaux et dans le même tableau avec recouvrement dans
  les deux sens, égalité, tranche hors bornes, tableau de tableaux, articles à variantes, appel de
  fonction, tranche de tranche ; pour `N` = 4, 1 et 13.
- Point fixe : deux générations identiques.
- ACVC : série C hors tasking et série B, aucun verdict changé (1 891 `PASSED`, 1 156 `B_PASSED`).
  Série tasking non rejouée.
- Les 13 témoins des lots précédents : `PASSED`.
- Booch : 1 002 / 1 002 ; B03 496 / 496, sorties inchangées ; B04 première tranche 384 identiques et
  4 blocages du source ; seconde tranche 62 / 62 et `U01` à `U13` 13 / 13 — `U11` est maintenant
  identique à GNAT.
