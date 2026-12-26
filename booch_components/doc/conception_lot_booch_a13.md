# Lot Booch A13 — déréférence d'une valeur d'accès nulle lue dans un composant : pas de `CONSTRAINT_ERROR`

*12 décembre 2026. Base : dépôt à `46db55b` plus le lot A10. Livré : `lot_A13.patch` (s'applique après `lot_A10.patch`), `lot_A13_blocs.md`, témoin `accnul2.ada`.*

## Origine

B04, première tranche (388 composants Booch, sept familles) : les 174 formes non bornées des piles, files, files à double entrée et anneaux s'arrêtaient sur une faute de segmentation. Le source compte sur l'exception :

```ada
The_Queue.The_Front := The_Queue.The_Front.Next;      -- file vide : The_Front est nul
...
exception
    when Constraint_Error =>
        raise Underflow;
```

## Défaut 1 — `X.H.C` lu, `H` d'accès nul

`EXPANDER.EXPRESSIONS`, `CODE_SELECTED`, `RECURSE_SELECTED`, préfixe lui-même sélectionné. En contexte d'adresse (écriture) le lot 86 contrôle la valeur de `H`. En lecture, `RECURSE_SELECTED( X.H )` laisse cette valeur en pile et le composant est chargé à cette adresse sans contrôle. Les branches voisines (préfixe indexé, `.all`, appel de fonction) ont leur `CONTROLE_ACCES_NUL`.

Réduction `a13_acces_nul_composant.ada`, huit formes : les deux écritures levaient déjà `CONSTRAINT_ERROR`, les six lectures plantaient, variable ou paramètre.

Correction : `CONTROLE_ACCES_NUL` après `RECURSE_SELECTED( NAME )` quand `IS_SOURCE` et que le type de `NAME` est un accès.

## Défaut 2 — `R.P'LAST`, `P` composant d'accès à un tableau : le compilateur s'arrête

`EXPANDER.EXPRESSIONS.ATTRIBUTS`, `CODE_FIRST_LAST`, branche de l'accès : le contrôle d'accès nul (tasking E5) évaluait le nom normalisé, c'est-à-dire le seul composant (`CODE_USED_OBJECT_ID : DN_COMPONENT_ID pas gere`, `PROGRAM_ERROR`). Trouvé en écrivant le témoin.

Correction : `CODE_EXP( RAW_PREFIX )` quand le préfixe est un `DN_SELECTED`.

## Témoin `accnul2.ada`

22 formes qui doivent lever `CONSTRAINT_ERROR` (générique `DOIT_LEVER`) : composant de variable, d'élément, d'objet désigné ; chaînes `L.SUIVANT.SUIVANT.SUIVANT` ; composant indexé, `.all`, comparaison, accès à un tableau, attribut ; lecture et écriture ; paramètres `in`, `in out`, d'accès, fonction. Puis les mêmes noms avec des valeurs non nulles.

Passe sous GNAT 14.2. Avant : arrêt du compilateur (défaut 2). Après : `PASSED`.

## Contrôles

| Contrôle | Résultat |
|---|---|
| point fixe | **trois** générations : le compilateur lit lui-même des composants à travers des accès, son code reçoit les contrôles. `T_w = T_x`, 13 199 536 octets |
| runtime | `.BDY` et `.DCL` inchangés ; seul le corps de `TASKING` change de code |
| ACVC série C hors tâches | 1 891 PASSED sur 2 521, aucun verdict changé |
| ACVC série B | aucun verdict changé |
| ACVC tâches | passée **en partie** : les 100 premiers tests à tâches sur 284 (`c34007a` à `c94004b`), 100 PASSED avant et après ; les 184 autres non repassés ici |
| témoins | les onze, de `neqimp1` à `accnul2` : PASSED |
| Booch, compilation | 1 002 / 1 002 |
| Booch, B03 | 496 / 496, sorties identiques à GNAT |
| Booch, B04 | 152 traces identiques à GNAT avant, 326 après ; plus aucun plantage |

## Ce qui reste, vu par B04

Voir `claude/campagne_booch_m0_m1.md` : A14 (tranche de composant recouvrante), A15 (tranche de composant hors bornes non contrôlée), A16 (égalité d'articles à composant tableau de booléens).
