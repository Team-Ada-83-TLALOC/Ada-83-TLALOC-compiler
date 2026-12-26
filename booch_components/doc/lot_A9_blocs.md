# Lot A9 — composant d'article de type privé dont la vue complète est un tableau à bornes non statiques

Base : dépôt à `cb8d1a4`. Quatre fichiers de l'expanseur, sept retouches d'une ligne et une fonction nouvelle.
Le même changement est dans `lot_A9.patch`. Témoin : `compriv1.ada` (un fichier, trois unités).

## Pourquoi

Le cas vient des arbres arbitraires non bornés de Booch (`Tree_Arbitrary_*_Unbounded_*`). Leur corps instancie
une table et range cette table dans le nœud :

```ada
package Children is
   new Map_Simple_Noncached_Sequential_Unbounded_Managed_Iterator (...);
type Node is
    record
        The_Item : Item;
        The_Children : Children.Map;     -- Map est PRIVE ; vue complete : array (1 .. Number_Of_Buckets) of Structure
        Next : Tree;
    end record;
```

Réduction (`a9_composant_prive.ada`) :

```ada
generic
	N : in POSITIVE;
package MAPS is
	type MAP is private;
private
	type MAP is array (POSITIVE range 1 .. N) of INTEGER;
end MAPS;
...
package CH is new MAPS (NN);
type NODE is
	record
		IT   : INTEGER;
		CHN  : CH.MAP;
		NEXT : INTEGER;
	end record;
```

Un composant tableau à bornes non statiques est un composant « régulier » : ses bornes sont élaborées une
fois, au type, et l'objet le porte par un descripteur (option B). Le classement se fait sur
`D( SM_OBJ_TYPE, COMP_ID )`, qui doit être un `DN_CONSTRAINED_ARRAY`. Pour `CHN`, ce nœud est le type **privé** :

- `MARQUER_LES_REGULIERS` (dans `CODE_RECORD_DECL`) ne pose pas la marque ;
- `EST_COMPOSANT_REGULIER` répond donc non ;
- `CHAMPS_REGULIERS`, qui, lui, regarde déjà la vue complète pour la taille, trouve une taille non statique
  sur un composant qui n'est pas dynamique : `TROU CHAMPS_REGULIERS : offset non statique`.

Si `MAP` n'est pas privé, le même article passe : c'est la forme que le lot 55 traite. La correction fait voir
le composant privé comme ce tableau, aux seuls endroits qui lisent son sous-type pour le classer ou pour en
tirer les indices. Le reste de l'option B (paramètre, affectation, égalité, agrégat, allocateur) lit le
descripteur dans l'objet et n'a pas eu à changer.

## Bloc 1 — `src/expander/expander.adb`, spécification de `CODI`

**Ancre** :

```ada
    function  EST_COMPOSANT_DISCR	( COMP_ID :TREE )			return BOOLEAN;			--| bornes dependant d'un discriminant
```

**À insérer** après l'ancre :

```ada
    function  TYPE_DU_COMPOSANT	( COMP_ID :TREE )			return TREE;			--| lot Booch A9 : SM_OBJ_TYPE, vu a travers un type prive
```

## Bloc 2 — `src/expander/expander-utils.adb`, la fonction nouvelle

**Ancre** (fin de `CONTIENT_DISCRIMINANT`) :

```ada
  end	CONTIENT_DISCRIMINANT;
	---------------------
```

**À insérer** après l'ancre, devant `EST_COMPOSANT_REGULIER` :

```ada
		--^^^^^^^^^^^^^^^^^--
  function	  TYPE_DU_COMPOSANT	( COMP_ID :TREE )	return TREE
  is		-----------------
	-- Lot Booch A9 (LRM 7.4.1) : le sous-type d'un composant, tel que la
	-- representation de l'article doit le voir.  Un composant d'un type PRIVE
	-- dont la vue complete est un tableau contraint (C : P.MAP, MAP prive)
	-- est range comme ce tableau : memes bornes, meme patron _MAP.  Tout
	-- autre sous-type est rendu tel quel.
    T		: TREE	:= D( SM_OBJ_TYPE, COMP_ID );
    V		: TREE;
  begin
    if  T.TY = DN_PRIVATE  or else  T.TY = DN_L_PRIVATE  then
      V := FULL_TYPE_VIEW( T );
      if  V.TY = DN_CONSTRAINED_ARRAY  then
        return  V;
      end if;
    end if;
    return  T;
  end	TYPE_DU_COMPOSANT;
	-----------------
```

La fonction ne rend la vue complète que si elle est un tableau contraint : pour tout autre composant, les
appelants reçoivent exactement ce qu'ils lisaient avant.

## Bloc 3 — `src/expander/expander-utils.adb`, `EST_COMPOSANT_REGULIER`

**À remplacer** :

```ada
    T := D( SM_OBJ_TYPE, COMP_ID );
    return  T.TY = DN_CONSTRAINED_ARRAY  and then  MARQUE_ALIGNEMENT( T ) = 2;
```

**À insérer** :

```ada
    T := TYPE_DU_COMPOSANT( COMP_ID );								--| lot Booch A9
    return  T.TY = DN_CONSTRAINED_ARRAY  and then  MARQUE_ALIGNEMENT( T ) = 2;
```

## Bloc 4 — `src/expander/expander-utils.adb`, `DESC_DIMS`

**À remplacer** :

```ada
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
```

**À insérer** :

```ada
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TYPE_DU_COMPOSANT( COMP_ID ) ) );			--| lot Booch A9
```

## Bloc 5 — `src/expander/expander-declarations-types_decls.adb`, `MARQUER_LES_REGULIERS`, `MARQUER_LISTE`

**Ancre** :

```ada
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
```

**À remplacer** :

```ada
	    T := D( SM_OBJ_TYPE, ID );
	    if  T.TY = DN_CONSTRAINED_ARRAY
	      and then  not CODI.EST_COMPOSANT_DISCR( ID )
```

**À insérer** :

```ada
	    T := CODI.TYPE_DU_COMPOSANT( ID );							--| lot Booch A9 : aussi a travers un type prive
	    if  T.TY = DN_CONSTRAINED_ARRAY
	      and then  not CODI.EST_COMPOSANT_DISCR( ID )
```

La marque est posée sur le nœud du tableau complet, celui que marque déjà un composant déclaré avec le type
non privé.

## Bloc 6 — `src/expander/expander-declarations.adb`, `CODE_INIT_DESCRIPTEURS`, `UN_COMPOSANT`

**Ancre** :

```ada
	-- Lot 55 : N dimensions -- descripteur a la disposition d'un patron de type
	-- tableau (CODI.DESC_FST, DESC_LST, DESC_SIZ_K), suivi de OFS.
```

**À remplacer** :

```ada
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
```

**À insérer** :

```ada
      COMP_TYPE		: TREE		:= CODI.TYPE_DU_COMPOSANT( COMP_ID );				--| lot Booch A9
```

C'est ce site qui levait ensuite (`PAS D ATTRIBUT SM_INDEX_SUBTYPE_S` sur le nœud privé) : il remplit le
descripteur de l'objet à partir des indices du sous-type.

## Bloc 7 — `src/expander/expander-declarations.adb`, `UN_TABLEAU` (lot 54)

**Ancre** :

```ada
	-- tableau (CODE_UNCONSTRAINED_ARRAY_DECL), comme pour les objets du lot 27 ;
	-- longueur et pas lus dans le descripteur.
```

**À remplacer** :

```ada
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
```

**À insérer** :

```ada
      COMP_TYPE		: TREE		:= CODI.TYPE_DU_COMPOSANT( COMP_ID );				--| lot Booch A9
```

## Bloc 8 — `src/expander/expander-declarations.adb`, les deux tests du lot 54

Deux lignes, même remplacement : `EST_TABLEAU_DYNAMIQUE( D( SM_OBJ_TYPE, ID ) )` devient
`EST_TABLEAU_DYNAMIQUE( CODI.TYPE_DU_COMPOSANT( ID ) )`.

**À remplacer** (première) :

```ada
	      or else  ( CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( D( SM_OBJ_TYPE, ID ) ) )	--| lot 54
```

**À insérer** :

```ada
	      or else  ( CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( CODI.TYPE_DU_COMPOSANT( ID ) ) )	--| lot 54
```

**À remplacer** (seconde) :

```ada
	    elsif  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( D( SM_OBJ_TYPE, ID ) )  then
```

**À insérer** :

```ada
	    elsif  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( CODI.TYPE_DU_COMPOSANT( ID ) )  then
```

Les blocs 7 et 8 concernent un tableau privé dont les éléments sont des articles dynamiques. Le témoin ne
passe pas par là : ils sont alignés par cohérence avec le bloc 6, non exercés.

## Ce que le lot ne touche pas

- `EST_COMPOSANT_DISCR` : les bornes d'un type privé ne peuvent pas dépendre d'un discriminant de l'article
  qui l'emploie.
- A10 (`X.A := (others => …)`, `A` composant à bornes dynamiques : `TROU CODE_ARRAY_AGGREGATE_OPERAND`) reste
  ouvert. Le témoin l'évite ; il l'avait rencontré dans sa première rédaction, dans le corps du paquetage,
  où le type n'est pas privé.
