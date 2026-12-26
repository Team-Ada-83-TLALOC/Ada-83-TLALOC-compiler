# Lot Booch A16 — composant tableau de booléens : place trop petite dans l'article

*12 décembre 2026. Base : dépôt à `613dd80` plus le lot A15 / A14. Livré : `lot_A16.patch` (s'applique après `lot_A15_A14.patch`), `lot_A16_blocs.md`, témoin `tabool1.ada`.*

## Origine

B04 : `Is_A_Subset` des `Set_Discrete_Sequential_Bounded_Managed_*` rendait un résultat faux.

```ada
type Items is array (Item) of Boolean;
type Set is
    record
        The_Items : Items := Items'(others => False);
    end record;
...
return (Left = Intersection_Set);
```

## Le défaut

Annoncé d'abord comme une égalité d'articles fausse. La cause est la **disposition de l'article** : pour un tableau de dix booléens, `STATOFS B, 2, 1`, soit deux octets pour un tableau qui en occupe dix.

`STATIC_CONSTRAINED_ARRAY_SIZE_BITS` (`expander-declarations-types_decls.adb`) multiplie le nombre d'éléments par `STATIC_TYPE_SIZE_BITS` de l'élément, c'est-à-dire `CD_IMPL_SIZE` : 1 bit pour `BOOLEAN`, 2 pour un énuméré à trois valeurs. Les autres calculs de pas (`COMP_SIZE_BITS`, `TYPE_SIZE_BITS` de l'élaboration des tableaux) arrondissent à l'octet, celui-ci non.

Conséquences, pour tout composant tableau contraint dont l'élément tient sur moins d'un octet :

- égalité et affectation de l'article sur les seuls premiers octets ;
- le composant déborde sur ceux qui le suivent ;
- taille de l'article trop petite : un objet voisin peut être écrasé.

Un tableau de `CHARACTER` ou d'`INTEGER` n'était pas touché.

## Correction

Une ligne : la taille de l'élément est arrondie à l'octet avant la multiplication.

## Le compilateur était touché

Une disposition change dans le compilateur : `GOTO_PEND_REC` (corps d'`EXPANDER`). `CTX` et `MTR`, des `LVL_SET` (32 booléens indexés par le niveau d'imbrication), tenaient sur 4 octets chacun au lieu de 32. Au-delà du niveau 3, `CTX` débordait sur `MTR`, et `MTR` sur l'article suivant de la table des `goto` en attente. Aucun `goto` qui en souffre n'a été construit ; aucun verdict ACVC ne change.

## Témoin `tabool1.ada`

Article à la manière des ensembles de Booch ; article mêlant trois tableaux (dix booléens, cinq énumérés à trois valeurs, grille 3 × 4 de booléens) entre des voisins entiers et caractère. Contrôles : égalité de deux ensembles différents, différence au dernier élément, sous-ensemble ; voisins intacts après écriture de chaque tableau, et tableaux intacts après écriture des voisins ; affectation, agrégat, tableau d'articles, objet désigné, `not` sur le composant ; `'SIZE` de l'article.

Passe sous GNAT 14.2. Avant : `FAILED`. Après : `PASSED`.

## Contrôles (lots A15, A14 et A16 ensemble)

| Contrôle | Résultat |
|---|---|
| point fixe | trois générations, `T_b2 = T_b3`, 13 238 608 octets |
| code qui change | deux unités du compilateur (`EXPANDER.DECLARATIONS.TYPES_DECLS`, modifiée, et le corps d'`EXPANDER`, pour `GOTO_PEND_REC`) ; rien dans le runtime |
| ACVC série C hors tâches | 1 891 PASSED sur 2 521, aucun verdict changé |
| ACVC série B | aucun verdict changé |
| ACVC tâches | non repassée |
| témoins | les treize, de `neqimp1` à `tabool1` : PASSED |
| Booch, compilation | 1 002 / 1 002 |
| Booch, B03 | 496 / 496, sorties identiques à GNAT |
| Booch, B04 | 388 / 388 : 384 traces identiques à GNAT, 4 blocages communs aux deux compilateurs (défaut du source) |
