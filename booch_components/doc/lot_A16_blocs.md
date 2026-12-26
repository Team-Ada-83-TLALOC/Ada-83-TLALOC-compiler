# Lot A16 — composant tableau de booléens : place trop petite dans l'article

Base : dépôt à `613dd80` **plus le lot A15 / A14**. Un fichier, une ligne ajoutée. Le même changement est
dans `lot_A16.patch` (il s'applique après `lot_A15_A14.patch`). Témoin : `tabool1.ada`.

## Pourquoi

Trouvé par B04 sur `Set_Discrete_Sequential_Bounded_Managed_*` : `Is_A_Subset` rendait un résultat faux.

```ada
type Items is array (Item) of Boolean;
type Set is
    record
        The_Items : Items := Items'(others => False);
    end record;
...
return (Left = Intersection_Set);
```

J'avais décrit A16 comme une égalité d'articles fausse. La cause est en amont, et plus grave : c'est la
**disposition de l'article**. Pour un tableau de dix booléens le code émettait `STATOFS B, 2, 1`, soit deux
octets, alors que le tableau en occupe dix (un élément occupe toujours des octets entiers, « piège n° 10 »).
Conséquences :

- l'égalité et l'affectation de l'article ne portent que sur les deux premiers octets ;
- le composant **déborde sur les composants qui le suivent** : écrire `X.B (5)` modifie le voisin, et
  inversement ;
- la taille de l'article est trop petite, donc un objet voisin dans le cadre peut être écrasé.

`STATIC_CONSTRAINED_ARRAY_SIZE_BITS` multiplie le nombre d'éléments par `STATIC_TYPE_SIZE_BITS` de
l'élément, qui rend `CD_IMPL_SIZE` : 1 bit pour `BOOLEAN`, 2 pour un énuméré à trois valeurs. Les autres
calculs de pas (`COMP_SIZE_BITS`, `TYPE_SIZE_BITS` de l'élaboration des tableaux) arrondissent à l'octet ;
celui-ci non. Un tableau de `CHARACTER` ou d'`INTEGER` n'était pas touché.

## Bloc unique — `src/expander/expander-declarations-types_decls.adb`, `STATIC_CONSTRAINED_ARRAY_SIZE_BITS`

**Ancre** :

```ada
      COMP_SIZE := STATIC_TYPE_SIZE_BITS( COMP_TYPE );

      if  COMP_SIZE = 0  then
        return 0;
      end if;

```

**À insérer** après l'ancre, devant `TOTAL := COMP_SIZE;` :

```ada
      COMP_SIZE := ( ( COMP_SIZE + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;	--| lot Booch A16 : un element occupe des octets
													--| entiers (piege n 10 ; BOOLEAN : 1 bit, pas 8)
```

## Le compilateur était touché

Dans le compilateur lui-même, une seule disposition change : `GOTO_PEND_REC`, dans le corps d'`EXPANDER`.

```
STATOFS CTX, 4, 1      ->      STATOFS CTX, 32, 1
STATOFS MTR, 4, 1      ->      STATOFS MTR, 32, 1
```

`CTX` et `MTR` sont des `LVL_SET`, tableaux de 32 booléens indexés par le niveau d'imbrication ; ils
tenaient sur 4 octets chacun. Au-delà du niveau 3, `CTX` débordait sur `MTR`, et `MTR` sur l'article
suivant de la table des `goto` en attente. Je n'ai pas cherché à construire un `goto` qui en souffre ;
aucun verdict ACVC ne change.

Point fixe en trois générations, pour la même raison que le lot A13 : la première est produite par un
compilateur qui range encore `GOTO_PEND_REC` à l'ancienne.
