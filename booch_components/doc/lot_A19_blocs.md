# Lot A19 — valeurs initiales des éléments d'un composant tableau qui dépend d'un discriminant

Base : dépôt à `d0de4bc`. Deux fichiers : `src/expander/expander-declarations.adb` (la correction) et
`src/expander/expander-expressions.adb` (une erreur d'unité du lot A17, dans une branche encore hors
d'atteinte). Le même changement est dans `lot_A19.patch`. Témoin : `initdyn1.ada`.

## Pourquoi

Trouvé par B05 : `Copy` d'un graphe borné rendait un graphe incomplet (11 sommets sur 12, puis 7), sans
exception. `Copy` déclare une table locale,

```ada
Vertices_Visited : Vertex_Map.Map (From_The_Graph.Total_Vertices);
```

dont le type (`Map_Simple_Noncached_Sequential_Bounded_Managed_Iterator`) est

```ada
type Node is record The_State : State := Empty; The_Domain : Domain; The_Range : Ranges; end record;
type Items is array (Positive range <>) of Node;
type Map (The_Size : Positive) is record The_Items : Items (1 .. The_Size); The_Count : Natural := 0; end record;
```

LRM 3.2.1 et 3.7 : chaque `The_Items (I).The_State` doit valoir `Empty` à la création de l'objet. TLALOC ne
donnait **aucune valeur initiale aux éléments d'un composant tableau à descripteur** (option B : une borne
dépend d'un discriminant). Les éléments gardaient ce que la mémoire contenait : à la deuxième copie, la
table « retrouvait » les sommets de la première.

Réduit (`reductions/a19_r2.ada`), après avoir sali la pile :

| Objet | Attendu | Obtenu |
|---|---|---|
| `T : TABLE (N)`, éléments `E : ETAT := VIDE` | 0 non vides | 8 non vides |
| `U : TABLE7 (N)`, éléments `E : INTEGER := 7` | 8 à 7 | 0 à 7, même sur une pile neuve |
| `F : TABLE (8)`, discriminant statique | 0 non vides | 8 non vides |
| `W : NOEUDS (1 .. N)`, tableau seul | juste | juste |
| `T.COMPTE` (composant scalaire avec défaut) | juste | juste |

Sont touchés de la même façon les éléments d'accès (qui doivent valoir `null`) et les éléments tableaux
d'articles. Tous les objets : déclarés, alloués, composants, éléments.

Pourquoi les campagnes ne l'avaient pas vu : sur une mémoire neuve, tout vaut zéro, et zéro est
`Empty`, `null`, 0. B04 et B05 déclaraient leurs objets une fois, au niveau du programme.

## La cause

`CODE_INIT_IMPLICITE` (`INIT_UN`) donne sa valeur implicite à chaque composant. Pour un composant tableau
sans valeur par défaut, une seule branche (lot 26) : `not EST_COMPOSANT_DYNAMIQUE( COMP_ID )` et taille
statique. Le composant à descripteur ne passait par aucune branche.

## Bloc 1 — `expander-declarations.adb`, `CODE_INIT_IMPLICITE`, procédure `INIT_UN`

**Ancre** (la dernière branche de `INIT_UN`, lot 26) :

```ada
      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
        and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )
        and then  TAILLE_STATIQUE( C_TYPE ) > 0
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )
      then
```

**À insérer** devant l'ancre :

```ada
      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY							--| lot Booch A19 (LRM 3.2.1) : composant
        and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| tableau dont une borne depend d'un
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )				--| discriminant (descripteur, option B),
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )							--| elements a valeurs implicites.  Rien
      then											--| n'etait produit : les elements gardaient
        declare											--| ce que la memoire contenait.
	C_DSC	:constant STRING	:= "__INI" & NEW_LABEL;						--| Adresse et longueur sont lues au
	C_OBJ	:constant STRING	:= C_DSC & "_D";							--| descripteur, deja pose ; la boucle est
	C_LEN	:constant STRING	:= C_DSC & "_L";							--| celle du lot 26
        begin
	PUT_LINE( "VAR " & C_DSC & ", Q" );
	PUT_LINE( "VAR " & C_OBJ & ", Q" );
	PUT_LINE( "VAR " & C_LEN & ", Q" );
	ADR_COMPOSANT( COMP_STR );								-- @descripteur dans l'objet
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_DSC );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & C_DSC );
	CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	PUT_LINE( tab & "LID" & tab & LVL_STR & ", " & C_DSC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );	-- longueur, en bits au descripteur
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- octets
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_LEN );
	CODE_INIT_IMPLICITE_TABLEAU( C_TYPE, C_OBJ, C_LEN );
        end;

```

L'adresse des données et la longueur sont lues au descripteur de l'objet, déjà posé à ce moment. La
longueur y est **en bits** (comme `SIZ__` d'un bloc info), d'où `LI 3 ; SAR`. La boucle est celle du lot 26
(`CODE_INIT_IMPLICITE_TABLEAU`), sans changement : article → `INIT_RECORD_A`, accès → `null`, tableau de
taille statique → récursion.

Rien à changer dans `A_INIT_IMPLICITE` : son critère couvrait déjà ce composant (il ne regarde pas s'il
est à descripteur), c'est `INIT_UN` qui ne suivait pas.

## Bloc 2 — `expander-expressions.adb`, `CODE_SLICE` : erreur d'unité du lot A17

Dans la branche « composant dynamique » du lot A17, j'avais écrit que le descripteur garde le pas en
octets. C'est faux : `DESC_COMP_SIZ` est en bits, comme `DESC_SIZ` (voir `CHAMP`, dans
`CODE_POSER_COMPOSANTS_RECORDS`, qui divise par `STORAGE_UNIT`). La branche multipliait donc le pas par 8.
Elle n'est atteinte par aucun programme aujourd'hui (elle demande un composant tableau d'éléments de
taille non statique, que le compilateur refuse par un `TROU`) ; elle aurait été fausse le jour où elle le
serait.

**À remplacer** :

```ada
          PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );		-- pas en octets
          PUT_LINE( tab & "LI" & tab & "3" );
          PUT_LINE( tab & "SHL" );									-- la cellule le garde en bits
          RANGER_PAS;
```

**Par** :

```ada
          PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );		-- pas, en bits au descripteur
          RANGER_PAS;
```

## Ce qui n'est pas couvert

Éléments qui sont eux-mêmes des articles dynamiques : `A_INIT_IMPLICITE_TYPE` rend faux pour eux
(commentaire du lot 26), et un tel composant est de toute façon refusé par le `TROU CHAMPS_REGULIERS`.
