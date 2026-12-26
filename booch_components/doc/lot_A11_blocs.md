# Lot A11 — attributs de tableau d'un objet de type privé, dans le corps d'un générique

Base : dépôt à `715a2bd`. Deux fichiers de l'expanseur, deux défauts voisins. Le même changement est dans
`lot_A11.patch`. Témoin : `attrpriv1.ada` (un fichier, trois unités).

## Pourquoi

Le cas vient des tables de Booch (`Map_..._Iterator`) :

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
```

Dans le corps, `Iterate` écrit `Over_The_Map'Last` et `for I in Over_The_Map'Range`. Le préfixe est un
paramètre formel dont le type est **privé** ; le corps en voit la vue complète, un tableau contraint.

**Défaut 1 (`'RANGE`, `controles.adb`).** `CODE_RANGE_ATTRIBUTE_BOUND` lit les bornes dans l'info du doublet du
paramètre, au déplacement symbolique `<type>.FST_1`. Pour un paramètre, le nom du type était écrit **sans son
chemin de régions** : `LD , _MAP.FST_1`. Tant que le code est dans l'espace de nom du paquetage, l'assembleur
trouve `_MAP`. Mais le corps de `Iterate`, instancié par le client, est copié **chez le client**, hors de
l'espace de l'instance du paquetage : `TARGET_CODE.SYMBOLS : symbole introuvable : _MAP.FST_1`.
`CODE_FIRST_LAST` avait reçu le chemin complet au lot 77 pour la même raison ; `'RANGE` avait été oublié.

**Défaut 2 (`'FIRST`, `'LAST`, `attributs.adb`).** `CODE_FIRST_LAST`, préfixe objet, teste
`D( SM_EXP_TYPE, PREFIX_NAME ).TY` contre `DN_ARRAY` et `DN_CONSTRAINED_ARRAY`. Pour un objet de type privé,
ce nœud est le type privé : aucune des deux branches n'est prise, **rien n'est empilé** et aucun TROU n'est
signalé. La déclaration `D : POSITIVE := M'LAST;` rangeait alors le mot qui se trouvait en pile (0 dans
l'essai : `CONSTRAINT_ERROR` à l'élaboration ; ailleurs une valeur quelconque). La branche de l'accès,
juste au-dessus, passait déjà par `CODI.VUE_COMPLETE` ; les deux branches suivantes non.

## Bloc 1 — `src/expander/expander-expressions-controles.adb`, `CODE_RANGE_ATTRIBUTE_BOUND`

**Ancre** (préfixe objet, dernier `declare` de la branche `DN_USED_OBJECT_ID`) :

```ada
	  if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then
	    PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & PREFIX_STR & "_ofs" );
	    PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
```

**À remplacer** :

```ada
	    PUT( tab & "LD"  & tab & ", " & TYPE_STR & "." );
```

**À insérer** :

```ada
	    PUT( tab & "LD"  & tab & ", " );
	    REGIONS_PATH( TYPE_NAME );								--| lot Booch A11 : chemin complet, comme pour
	    PUT( TYPE_STR & "." );								--| FIRST / LAST (lot 77) : corps d'un generique
											--| copie hors de l'espace du type du formel
```

## Bloc 2 — `src/expander/expander-expressions-attributs.adb`, `CODE_FIRST_LAST`

Dans la branche `if  PREFIX_NAME.TY = DN_USED_OBJECT_ID  then`, après le bloc `declare PREFIX_TYPE ...` de
l'accès. Le `if ... elsif ... end if;` des variables et des paramètres est enfermé dans un bloc qui calcule
une fois la vue complète ; les sept `D( SM_EXP_TYPE, PREFIX_NAME )` qu'il contenait deviennent `TYPE_PREFIXE`.
Rien d'autre ne change dans ce passage.

**Ancre** (fin du bloc de l'accès, inchangée) :

```ada
	    end if;
	  end;
	end if;
        end;
```

**À remplacer** (de `if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME` jusqu'au `end if;` qui précède
`elsif  PREFIX_NAME.TY = DN_USED_NAME_ID`) :

```ada
        if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME							--| formel : voie du doublet ci-dessous (c64109d)
        and then  ( ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )				-- UNE VARIABLE TABLEAU
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID ) )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
        then
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );
	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_TYPE );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;

	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;

	  PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	  REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	  PUT( CHN_PREFIX & "__u" & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );
	  PUT( TYPE_STR );
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );

	end;

        elsif  ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY
	       or  D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )
	and  PREFIX_DEFN.TY in CLASS_PARAM_NAME
        then
	-- Parametre array : acces useinfo via le doublet
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );
	  TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, PREFIX_TYPE	) ) );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;
	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );					--| lot 77 : chemin complet (copie d'un generique
	  PUT( TYPE_STR );								--| declare dans une instance, hors de l'espace du type)
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );
	end;

        end if;
```

**À insérer** :

```ada
        declare										--| lot Booch A11 : vue complete du type du prefixe
	TYPE_PREFIXE	: TREE	:= CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) );		--| (type prive dont le corps voit le tableau) ;
        begin										--| sans elle, aucune borne n'etait empilee

        if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME							--| formel : voie du doublet ci-dessous (c64109d)
        and then  ( ( TYPE_PREFIXE.TY = DN_CONSTRAINED_ARRAY )				-- UNE VARIABLE TABLEAU
	or ( TYPE_PREFIXE.TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( TYPE_PREFIXE.TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID ) )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
        then
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= TYPE_PREFIXE;
	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( PREFIX_TYPE );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;

	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;

	  PUT( tab & "LID" & tab & IMAGE( ARRAY_LVL ) & ", " );
	  REGIONS_PATH( D( SM_DEFN, PREFIX_NAME ) );
	  PUT( CHN_PREFIX & "__u" & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );
	  PUT( TYPE_STR );
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );

	end;

        elsif  ( TYPE_PREFIXE.TY = DN_ARRAY
	       or  TYPE_PREFIXE.TY = DN_CONSTRAINED_ARRAY )
	and  PREFIX_DEFN.TY in CLASS_PARAM_NAME
        then
	-- Parametre array : acces useinfo via le doublet
	declare
	  ARRAY_LVL	: INTEGER		:= PREFIX_LVL;
	  PREFIX_TYPE	: TREE		:= TYPE_PREFIXE;
	  TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, PREFIX_TYPE	) ) );
	  DIM_EXP		: TREE		:= D( AS_EXP, ATTRIBUTE );
	  NUM_DIM		: INTEGER		:= 1;
	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );					--| lot 77 : chemin complet (copie d'un generique
	  PUT( TYPE_STR );								--| declare dans une instance, hors de l'espace du type)
	  if  IS_LAST  then
	    PUT( ".LST_"  );
	  else
	    PUT( ".FST_" );
	  end if;
	  PUT_LINE( IMAGE( NUM_DIM ) );
	end;

        end if;
        end;
```

## Remarque

La fin de cette branche n'a pas de `else` : un préfixe objet qu'aucun cas ne reconnaît n'empile rien et ne
signale rien. Je n'ai pas ajouté de `TROU` à cet endroit (il pourrait changer des verdicts ACVC obtenus par
chance) ; c'est une décision à prendre à part.
