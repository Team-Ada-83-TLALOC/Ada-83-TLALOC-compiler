# Lot Booch A15 et A14 — tranches d'un composant tableau : bornes non contrôlées, recouvrement mal copié

*12 décembre 2026. Base : dépôt à `613dd80` (lots A10 et A13 commités). Livré : `lot_A15_A14.patch`, `lot_A15_A14_blocs.md`, témoin `trcomp1.ada`.*

## Origine

B04 : 56 composants bornés de Booch (les 32 files à double entrée, les 16 files à priorité, les 8 anneaux) rangent leurs éléments dans un composant `The_Items : Items (1 .. The_Size)` et les décalent par tranches, en comptant sur `CONSTRAINT_ERROR` pour lever `Overflow`.

Réduction `a14_a15_tranches_de_composant.ada`, composant `IT : ITEMS (1 .. SIZE)` valant `(1, 2, 3, 4, 5)` :

| Affectation | Attendu | Obtenu avant |
|---|---|---|
| `X.IT (2 .. 4) := X.IT (1 .. 3)` | `11235` | `11115` (A14) |
| `X.IT (2 .. 6) := X.IT (1 .. 5)` | `CONSTRAINT_ERROR`, tableau inchangé | aucune levée, `11111`, le mot suivant le tableau est écrit (A15) |

La même affectation sur une variable tableau était juste.

## A15 — `EXPANDER.EXPRESSIONS`, `CODE_SLICE`

LRM 4.1.2 : une tranche non vide doit être dans les bornes du préfixe. Le contrôle existait pour une variable (lot 88) et pour un objet désigné (Q1b), pas dans les deux branches « composant » :

- composant dynamique de l'option B : bornes lues dans le descripteur de l'objet (`DESC_FST_1`, `DESC_LST( 1, 1 )`) ;
- composant à bornes statiques : bornes lues dans le bloc info du type (`_FST_1`, `_LST_1`), par une procédure locale `BORNE_COMPOSANT`.

Le contrôle vaut pour une tranche lue comme pour une tranche affectée.

## A14 — `EXPANDER.INSTRUCTIONS`, `CODE_ASSIGN`, affectation à une tranche

La copie par temporaire du lot 88 (`RECOUVREMENT`) n'était demandée que si le préfixe de la tranche était un simple nom d'objet. `LIT_LA_DESTINATION` (lot A10) remonte à la racine à travers sélections, indexations et tranches ; elle remplace le test, pour la copie de tableau et pour l'agrégat affecté à une tranche. Cette dernière substitution corrige une des lignes de la carte A12 (`X.A (1 .. 2) := (X.A (2), X.A (1))`).

Quand la racine n'est pas un simple nom d'objet (`P.A (..)`, `P` accès), `LIT_LA_DESTINATION` répond oui par prudence : copie par temporaire même sans recouvrement réel.

## Témoin `trcomp1.ada`

Composant à borne de discriminant, à bornes statiques, à bornes non statiques (procédure appelée deux fois) ; variable, paramètre, objet désigné, élément d'un tableau d'articles. Glissement vers le haut et vers le bas, bornes de tranche statiques et non statiques, agrégat qui lit la tranche affectée ; tranche hors bornes par le haut, par le bas, en lecture ; tranches vides hors bornes (aucune levée) ; voisins du composant intacts après chaque levée.

Passe sous GNAT 14.2. Avant : `FAILED`. Après : `PASSED`.

## Contrôles

| Contrôle | Résultat |
|---|---|
| point fixe | trois générations, `T_z = T_za`, 13 237 640 octets |
| code qui change | 23 unités du compilateur et le corps de `TEXT_IO` reçoivent les contrôles (ils emploient des tranches de composants) ; aucun ne se déclenche pendant l'auto-compilation |
| ACVC série C hors tâches | 1 891 PASSED sur 2 521, aucun verdict changé |
| ACVC série B | aucun verdict changé |
| Booch | voir `claude/conception_lot_booch_a16.md` : compilation, B03 et B04 passés avec les lots A15, A14 et A16 ensemble |
