# Lot Booch A11 — attributs de tableau d'un objet de type privé, dans le corps d'un générique

*11 décembre 2026. Base : dépôt à `715a2bd`. Livré : `lot_A11.patch`, `lot_A11_blocs.md`, témoin `attrpriv1.ada`.*

## Origine

B03 systématique (496 composants Booch instanciés) : trois tables non bornées et une table bornée, toutes de la forme `Map_*_Noncached_Sequential_*_Iterator`, ne se construisaient pas : `TARGET_CODE.SYMBOLS : symbole introuvable : _MAP.FST_1`. Une fois ce défaut levé, les trois non bornées levaient `CONSTRAINT_ERROR` dans `Iterate` sur une table vide, alors que GNAT n'en lève pas.

Forme du source :

```ada
generic
    ...
    Number_Of_Buckets : in Positive;
package Map_... is
    type Map is private;
    generic
        with procedure Process (...);
    procedure Iterate (Over_The_Map : in Map);
private
    type Map is array (Positive range 1 .. Number_Of_Buckets) of Structure;
end;
-- corps de Iterate :
    The_Bucket : Positive := Over_The_Map'Last;
    ...
    for The_Iterator in Over_The_Map'Range loop
```

Le préfixe est un paramètre formel dont le type est privé ; le corps en voit la vue complète, un tableau contraint.

## Défaut 1 — `'RANGE` : nom du type sans chemin

`EXPANDER.EXPRESSIONS.CONTROLES`, `CODE_RANGE_ATTRIBUTE_BOUND`, préfixe objet paramètre : la borne est lue dans l'info du doublet, au déplacement symbolique `<type>.FST_1`, et le nom du type était écrit sans `REGIONS_PATH`. Dans l'espace de nom du paquetage, l'assembleur trouve `_MAP`. Le corps de `Iterate`, instancié par le client, est copié chez le client : le symbole n'y est pas visible. `CODE_FIRST_LAST` avait reçu le chemin complet au lot 77 pour la même raison.

Correction : `REGIONS_PATH( TYPE_NAME )` devant le nom du type.

## Défaut 2 — `'FIRST`, `'LAST` : rien n'est empilé

`EXPANDER.EXPRESSIONS.ATTRIBUTS`, `CODE_FIRST_LAST`, préfixe objet : les branches « variable » et « paramètre » testent `D( SM_EXP_TYPE, PREFIX_NAME ).TY` contre `DN_ARRAY` et `DN_CONSTRAINED_ARRAY`. Pour un objet de type privé ce nœud est le type privé : aucune branche n'est prise, aucune instruction n'est émise, aucun TROU n'est signalé. `D : POSITIVE := M'LAST;` range alors le mot présent en pile. Dans la réduction à composants `INTEGER` la valeur était juste par hasard ; à composants accès elle valait 0, d'où `CONSTRAINT_ERROR`.

Correction : les deux branches travaillent sur `CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) )`, comme la branche de l'accès qui les précède.

Reste : la fin de cette branche n'a pas de `else`. Un préfixe objet qu'aucun cas ne reconnaît n'empile rien sans le dire. Un `TROU` à cet endroit n'a pas été ajouté dans ce lot (il peut changer des verdicts obtenus par chance) ; à décider à part.

## Témoin `attrpriv1.ada`

Un fichier, trois unités : paquetage générique `ATTRPRIV1_G` (deux types privés tableaux, l'un à borne donnée par un objet formel et à composants accès, l'autre à bornes statiques), son corps, le programme. Contrôle `'FIRST`, `'LAST`, `'LENGTH`, `'RANGE` sur un paramètre et sur une variable locale dans le corps du paquetage, et dans deux génériques internes instanciés par le client, sur deux instances dont une à borne non statique.

Avant : `symbole introuvable : _TABLE.FST_1`. Après : `PASSED`.

## Contrôles

| Contrôle | Résultat |
|---|---|
| point fixe | `T_p = T_q`, 13 179 048 octets ; `.BDY` et `.DCL` du runtime inchangés |
| code du compilateur | défaut 1 : quelques lignes changées dans 10 unités (noms qualifiés) ; défaut 2 : seule l'unité modifiée change |
| ACVC série C hors tâches | 1 891 PASSED sur 2 521, aucun verdict changé |
| ACVC série B | aucun verdict changé |
| témoins antérieurs | `neqimp1`, `rngattr1`, `genmodbib1`, `incgen1`, `accprm1`, `genimb2`, `instspec1` : PASSED |
| Booch, compilation | 1 002 / 1 002 |
| Booch, B03 | 492 programmes sur 496 construits, sortie identique à celle de GNAT ; 4 échecs, tous A9 |
| Booch, essais fonctionnels | piles, KMP, `test_graph_uum`, `TGR1` à `TGR8` : justes |
