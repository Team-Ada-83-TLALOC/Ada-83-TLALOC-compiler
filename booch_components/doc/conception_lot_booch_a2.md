# Lot Booch A2 — `/=` implicite d'un `=` déclaré dans une unité relue

*11 décembre 2026. Base : dépôt à `b7845f0`. Non poussé : livré en `lot_A2.patch`, `lot_A2_blocs.md`, témoin `neqimp1` (trois fichiers). Origine : campagne Booch, anomalie A2 (`claude/campagne_booch_m0_m1.md`).*

## 1. Le défaut

Deux corps Booch rejetés (`pattern_match_boyer_moore`, `pattern_match_knuth_morris_pratt`) : `DESACCORD DE TYPE` sur `A /= B`, `A` et `B` d'un type formel `limited private` muni d'un `=` formel.

Le défaut est plus large que les génériques. Le `/=` implicite d'un `=` déclaré (LRM 6.7) était invisible dès que l'unité qui déclare le `=` était **relue** :

| Situation | Avant | Après |
|---|---|---|
| `=` formel générique, `/=` dans le corps du générique (même fichier ou non) | rejet | accepté |
| type limité d'un paquetage, `A /= B` chez un client (`with`, `use`) | rejet | accepté |
| le même, par nom étendu `P."/=" (A, B)` | `NOT VISIBLE BY SELECTION` | accepté |
| type limité, `/=` dans le corps du même paquetage | accepté | accepté |

## 2. La cause

`CHECK_EQUALITY_OPERATOR` (`nod_walk`) crée le `/=` et l'accroche au `=` par `XD_NOT_EQUAL` ; il n'est dans aucune liste de déclarations. `FIX_WITH_ONE_DECL` (`fix_with`) refait les `DN_DEF` d'une unité relue en parcourant ses listes de déclarations : le `=` reçoit une définition neuve, le `/=` garde celle de la première analyse, rattachée à l'ancienne région (niveau lexical 0), donc invisible. Vu à la trace : au moment de l'erreur, deux définitions du `=` (l'ancienne et la neuve, région de niveau 3), une seule du `/=` (l'ancienne).

## 3. La correction

`idl-sem_phase-fix_with.adb`, `MAKE_DEF_IF_NEEDED`, branche `CLASS_SUBPROG_NAME` : quand on refait la définition d'un `DN_OPERATOR_ID` qui porte un `XD_NOT_EQUAL`, on refait aussi celle du `/=`, même région, même en-tête ; son symbole est passé par `STORE_SYM` s'il est encore un texte (unité venue de la bibliothèque). Dix lignes insérées, rien de remplacé.

Les sous-programmes dérivés ne sont pas touchés : `DERIVED` traite déjà leur `XD_NOT_EQUAL`.

## 4. Mesures

| Contrôle | Résultat |
|---|---|
| Point fixe | TLALOC reconstruit par le compilateur corrigé = le compilateur corrigé, 13 138 968 octets |
| ACVC série B (référence `b7845f0` contre corrigé) | 1 184 B_PASSED des deux côtés, aucun verdict ni compte de lignes manquées changé |
| ACVC série C hors tasking | 1 891 PASSED des deux côtés, aucun verdict changé sur 2 521 tests |
| Témoin `neqimp1` | avant : 3 erreurs dans `neqimp1_1` ; après : PASSED |
| Corpus Booch | 1 000 → **1 002 / 1 002** sources acceptés |

La campagne ACVC n'a donc aucun test qui couvre ce cas ; le témoin le fait.

Le harnais ACVC du dépôt ne se prépare plus tel quel : il cherche les prédéfinis dans `bin/` (ils sont dans `src/runtime/`) et `unchecked_conversion.adb` (qui n'existe plus). Les mesures ont été faites sur une copie du harnais corrigée de ces deux points ; le dépôt n'est pas modifié.

## 5. Non traité

- `=` formel générique sur un type `private` non limité : TLALOC le refuse (`PARAMETERS OF "=" MUST BE OF THE SAME LIMITED TYPE`). À confronter au LRM 6.7 et 12.1.3 ; non examiné.
- Les deux composants de recherche de motif compilent, mais ne s'exécutent pas encore : anomalies A3 et A4 de la campagne.
