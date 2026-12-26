# Lot Booch A22 — `STORAGE_ERROR` pour un objet de 256 Mio ou plus

*13 décembre 2026. Base : dépôt à `11d1f99` plus le lot A21. Livré dans `lot_A22.zip` (patch, blocs, témoin
`taille1.ada`). Expanseur seulement ; ni LLIR ni `TARGET_CODE` ne changent.*

## 1. Le défaut

Trouvé en validant A21. La taille en bits d'un type tableau est rangée sur 32 bits (`VAR SIZ__, D`, en tête du
bloc d'information, avec `COMP_SIZ`, `FST` et `LST`). Le produit est calculé sur 64 bits, puis tronqué sans
contrôle. Au-delà de 2³¹ bits (256 Mio), le résultat est faux : refus à tort (1 Go), ou bloc minuscule dont
l'écriture écrase la mémoire voisine sans aucun signal (2,1 Go). Même chose pour `__ASIZ` (allocateurs de tableaux
non contraints), `DESC_SIZ` (composants dynamiques) et `__TAILLE` (articles dynamiques, en octets).

## 2. Décision et réalisation

Décision du 13 décembre : la sûreté plutôt que la capacité. La limite reste 256 Mio par objet ; au-delà,
`STORAGE_ERROR` (LRM 11.1).

`UTILS.CONTROLE_TAILLE (EN_BITS, PATRON)` est appelée avant les 35 rangements de taille sur 32 bits : 32 `SIZ__`,
`__ASIZ`, `DESC_SIZ`, `__TAILLE` (cette dernière en octets, limite 2²⁸ − 1). Sont valides `-1` (marque d'un type
non contraint) et `0 .. 2³¹ − 1`. Hors de là, deux traitements :

- **valeur ou objet** (18 endroits : agrégats, résultats de fonctions, concaténations, conversions, tranches,
  littéraux, `new`, composants et articles dynamiques) : `STORAGE_ERROR` immédiate ;
- **type ou sous-type** (17 patrons) : pas d'exception, car déclarer un sous-type n'alloue rien (LRM 3.3.2). La
  taille est remplacée par la sentinelle −2³¹. Tout objet de ce type est alors refusé : par `CO_VAR` (lot A21) ou
  `HEAP_ALLOC` (lot A20), ou par le contrôle de valeur, qui refuse aussi les tailles négatives autres que `-1`.

Le contrôle a lieu à l'élaboration, pas à chaque accès (8 instructions LLIR). Les étiquettes du mode patron
(`__TZn`) ont leur propre compteur : prendre sur `INT_LABEL` décale la numérotation des sous-programmes de
`STANDARD`, figée dans l'expanseur (`STANDARD. ,INTEGER_IMAGE_L4`) ; la deuxième génération ne s'assemblait plus.

Première version écartée : refuser aussi à l'élaboration des types. L'ACVC l'a rejetée : C36301A et C36301B
déclarent `subtype … is STRING (1 .. INTEGER'LAST)` sans objet, ce qui est légal, et passaient de `PASSED` à
`STORAGE_ERROR` non rattrapée.

La limite de 256 Mio par objet est une limite de l'implantation, à porter dans l'appendice F.

## 3. Validation

| Contrôle | Résultat |
|---|---|
| point fixe | `Tf2 = Tf3` (14 366 360 octets), **les 88 unités recompilées à chaque génération** (le script de génération vide désormais ses répertoires) ; vaut aussi pour B09 et A21. Après retrait d'une constante locale inutile : `Tg1 = Tg2` (14 366 328 octets), et `Tg1` produit exactement le même code que `Tf3` (runtime et 88 unités : `.FINC` identiques) |
| témoin `taille1` | GNAT `PASSED` ; TLALOC avant le lot `FAILED` (voisin écrasé) ; avec le lot `PASSED`, 3 grands objets sur 3 refusés, le sous-type de 2 Go élaboré sans exception |
| tableaux vides de longueur négative (`STRING (1 .. -5)`, sous-types, tranches, `new`, articles) | `PASSED`, comme avant le lot |
| ACVC | série C, tâches comprises (2 447 tests lancés) : 2 172 `PASSED` contre 2 170 avec A21, **`C52103X` et `C52104X` gagnés** (tableaux de longueur supérieure à `INTEGER'LAST` : `STORAGE_ERROR`, que ces tests admettent, au lieu de valeurs fausses), aucun perdu ; série B : 1 156 `B_PASSED`, aucun verdict changé |
| témoins | 22 / 22 `PASSED` (les 21 précédents et `taille1`) |
| Booch | recompilation 1 002 / 1 002 ; B03 496, B04 388 + 62 + 13 + 17, B05 828 + 72, B06 414 + 32 : toutes les traces identiques à celles d'A21 ; mémoire de B05 classée de même. B07 non rejoué : le lot ne touche ni le noyau ni les changements de contexte, et la série ACVC à tâches est inchangée |

## 4. Incident de méthode trouvé en chemin

Le point fixe de la première version de A22 n'était pas atteint au premier essai (`Td2 ≠ Td3`). Cause : le répertoire de génération
`tl_d2` existait déjà, laissé par une génération du 12 décembre ; le compilateur y a jugé 42 unités à jour et ne
les a pas recompilées. Les générations des lots B09 (`b1`–`b3`) et A21 (`c1`–`c3`) étaient dans le même cas
(63 unités réutilisées) : leurs égalités binaires étaient vraies, mais ce n'étaient pas de vrais points fixes.
`outils/gen.sh` vide maintenant `rt_<tag>` et `tl_<tag>` avant chaque génération. Les runtimes étaient frais à
chaque fois, et les programmes d'essai compilés par un générateur de code à jour : les autres validations de B09
et d'A21 restent valables.
