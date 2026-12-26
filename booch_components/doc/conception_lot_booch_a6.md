# Lot Booch A6 — génériques déclarés dans un générique de bibliothèque ; opérateurs d'un type incomplet relu

*11 décembre 2026. Base : sources du dépôt à `2b8d519` plus les lots A3, A5 et A7 (leurs sources ne sont pas dans ce commit, qui ne contient que les binaires). Non poussé : `lot_A6.patch`, `lot_A6_blocs.md`, témoin `genimb2` (quatre fichiers). Origine : campagne Booch, anomalie A6 ; premier reste du § 7.4 de `claude/conception_generiques_temps2.md` (cc3019a).*

## 1. A6 — fiche du générique interne d'un corps chargé

**Défaut.** `package CH is new K_UTIL (INTEGER);` puis `procedure P is new CH.ITERATE (…);`, `K_UTIL` générique de bibliothèque compilé à part : `CORPS DU GENERIQUE ITERATE NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)`. Dans le corps d'un autre générique de bibliothèque : `TROU … instance sans corps copie`. En un seul fichier : juste.

**Cause.** `CHERCHER_FICHE` (lot 77) remonte de la copie `CH.ITERATE` à l'original `K_UTIL.ITERATE` par la table de `CH`, et veut la fiche de l'original. `NOTER_CORPS_CHARGES` ne posait qu'une fiche par `.BDY` lu, celle de l'unité.

**Correction.** `gen_subs` : `NOTER_GENERIQUES_INTERNES`, appelée après `NOTER_UN_CORPS` pour le corps d'une unité générique. Pour chaque corps générique de la partie déclarative (et, en descendant, des corps de paquetages qu'elle contient) : `SM_BODY` et une fiche sur l'intervalle de son sous-arbre (`FIN_DU_SOUS_ARBRE`, lot 69). Le reste est le chemin du lot 77, inchangé : copie à neuf du corps du générique interne, références au corps englobant traduites par la table de l'instance (`PARENT`).

Avec le lot A3, le cas « dans un corps générique de bibliothèque » suit : l'instanciation modèle est copiée à la compilation de ce corps, et son corps copié est écrit dans le `.BDY`.

## 2. Opérateurs prédéfinis à la déclaration incomplète (`fix_with`)

**Défaut.** Générique de bibliothèque dont un type incomplet de la partie privée est complété dans le corps par un article ayant un composant d'un type privé exporté par une instance **déclarée dans ce corps** (`TREE_ARBITRARY_*` : `The_Children : Children.Map`). Instancié depuis une autre compilation : `!! NO DEF FOR ID - CHILDREN`, `PROGRAM_ERROR`. Même chose quand le composant nomme une instance déclarée **plus loin** dans la spécification (Graph : `ARC_SET`).

**Cause.** T1 : `FIX_WITH_ONE_DECL` → `GEN_PREDEFINED_OPERATORS` → `IS_LIMITED_TYPE` → `GET_BASE_STRUCT` → `GET_DEF_FOR_ID`. Pour `type NOEUD;`, `GET_BASE_TYPE` suit le lien vers le type complet et les opérateurs étaient engendrés là, sur l'article du corps, dont les composants nomment des entités sans définition.

**Correction.** `fix_with`, cas `DN_TYPE_DECL` : pas de `GEN_PREDEFINED_OPERATORS` quand la déclaration est incomplète (`TYPE_DEF = TREE_VOID`). La déclaration complète, si elle est dans la spécification, les engendre à son tour dans la liste.

## 3. Mesures

| Contrôle | Résultat |
|---|---|
| Point fixe, runtime et TLALOC reconstruits sur deux générations | `T_g` = `T_h` = 13 161 720 octets ; `.BDY` et `.DCL` du runtime inchangés |
| ACVC série B (référence `b7845f0`) | 1 184 B_PASSED, aucun verdict ni compte de lignes manquées changé |
| ACVC série C hors tasking | 1 891 PASSED, aucun verdict changé sur 2 521 tests |
| Témoin `genimb2` | avant : `!! NO DEF FOR ID - ENFANTS` ; après : PASSED |
| Corpus Booch recompilé | 1 002 / 1 002 |
| Booch, essai de fumée | 222 composants à seul paramètre `Item` : 222 instanciés et construits ; 104 ont un itérateur, instancié et appelé sur une structure vide ; 218 s'exécutent sans exception, 4 lèvent `CONSTRAINT_ERROR` |

Les 4 exceptions sont les `Ring_*_Bounded_Managed_Iterator` : `Iterate` sur un anneau vide parcourt `The_Top .. The_Back`, soit `0 .. 0`, et indexe `The_Items (0)`. C'est le source Booch.

Les deux changements n'ont pas été mesurés séparément à l'ACVC.

## 4. Reste

- Instance déclarée dans une **spécification** de bibliothèque : `claude/conception_instances_en_specification.md` (note à valider).
- `TREE_ARBITRARY_SINGLE_UNBOUNDED_MANAGED` : passe maintenant l'analyse, puis `TROU CHAMPS_REGULIERS : offset non statique` dans l'expanseur. Non réduit.
