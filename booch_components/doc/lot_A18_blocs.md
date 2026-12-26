# Lot A18 — allocateur d'un tableau dont les éléments ont une taille non statique

Base : dépôt à `c184bf7`. Un fichier, une procédure : `ALLOUER_EN_TETE_CONTRAINT` dans
`src/expander/expander-expressions-allocateurs.adb`. Le même changement est dans `lot_A18.patch`.
Témoin : `allocdyn1.ada`.

## Pourquoi

```ada
type ELEM is record V : INTEGER := 7; L : LITS := (others => '.'); end record;   -- LITS : bornes 1 .. N
type ELEMS is array (INTEGER range <>) of ELEM;
type A_ELEMS is access ELEMS;
P : A_ELEMS := new ELEMS (0 .. 5);
P (3).V := 9;                                    -- faute de segmentation
```

`ALLOUER_EN_TETE_CONTRAINT` traite `new T (L .. H)` et `new S` quand `T` est un tableau non contraint. Il
prenait le pas de l'élément à la compilation, `COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) )`, qui vaut 0 pour un
élément de taille non statique — la cause du lot A17, dans l'allocateur. Il allouait donc l'en-tête seul
(aucune donnée), y écrivait `COMP_SIZ = 0`, et ne donnait pas aux éléments leurs valeurs initiales.

Le pas existe pourtant à l'exécution :

- élément **article dynamique** (option B) : le type tableau garde `_PAS` dans son espace de nom, calculé
  une fois avec le type par `GABARIT_ET_PAS` (lots 27 et 54) ;
- élément **tableau à bornes non statiques** : `SIZ__` du patron de l'élément (lot 82).

La correction lit ce pas une fois, dans une cellule `__APAS<n>`, et s'en sert aux deux endroits (taille à
allouer, champ `COMP_SIZ` de l'en-tête). Pour les articles dynamiques elle initialise ensuite chaque élément
comme le fait déjà `new S` avec `S` contraint nommé (lot 27) : copie du gabarit, puis valeurs implicites
(LRM 4.8). Quand le pas est statique, le code émis ne change pas.

## Bloc 1 — déclarations

**Ancre** :

```ada
    IDX		: TREE;
    NB		: NATURAL		:= 0;
```

**À insérer** après l'ancre :

```ada
    COMP_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, ARR ) );
    ARTICLES_DYN	: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( ARR );			--| lot Booch A18 : element de taille non
    TABLEAUX_DYN	: BOOLEAN		:= COMP_BITS = 0  and then  not ARTICLES_DYN			--| statique -- article dynamique (option B)
				   and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY			--| ou tableau a bornes non statiques.  Le
				   and then  not ( D( CD_LEVEL, COMP_TYPE ).PT = P			--| pas de la compilation vaut alors 0 : on
					         and then  D( CD_LEVEL, COMP_TYPE ).TY = DN_VIRGIN );	--| allouait l'en-tete seul, COMP_SIZ = 0
    PAS		:constant STRING	:= "__APAS" & N;						--| pas en bits, lu une fois
```

## Bloc 2 — la ligne qui empile le pas

**Ancre** : la fonction locale `V`, jusqu'à `end	V;`.

**À insérer** après l'ancre :

```ada

    function	LE_PAS	return STRING								-- ligne LLIR qui empile le pas (bits)
    is
    begin
      if  ARTICLES_DYN  or else  TABLEAUX_DYN  then
        return tab & "LD" & tab & LVL & ", " & PAS;
      else
        return tab & "LI" & tab & IMAGE( COMP_BITS );
      end if;
    end	LE_PAS;
```

## Bloc 3 — lire le pas

**Ancre** :

```ada
    PUT_LINE( "VAR " & BASE & ", Q" );
    PUT_LINE( "VAR __ASIZ" & N & ", D" );
```

**À insérer** après l'ancre :

```ada
    if  ARTICLES_DYN  then									--| _PAS du type tableau, fabrique avec lui
      PUT_LINE( "VAR " & PAS & ", D" );								--| (lot 54, GABARIT_ET_PAS)
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, ARR ) ) & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "._PAS" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & PAS );
    elsif  TABLEAUX_DYN  then									--| taille du patron de l'element (lot 82)
      PUT_LINE( "VAR " & PAS & ", D" );
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
      PUT_LINE( TYPE_INFO_STR( COMP_TYPE ) & ".SIZ__" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & PAS );
    elsif  COMP_BITS = 0  then
      CODI.TROU( "ALLOUER_EN_TETE_CONTRAINT : element de taille inconnue", DESIG );
    end if;
```

Le troisième cas est le garde-fou : un pas nul que l'on ne sait pas lire arrête la compilation avec un
message, au lieu d'allouer une zone vide.

## Bloc 4 — deux remplacements

| À remplacer | Par |
|---|---|
| `PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );` (commentaire « pas de la derniere dimension ») | `PUT_LINE( LE_PAS );` |
| `ECRIRE_EN_TETE( BASE, ARR, "COMP_SIZ", tab & "LI" & tab & IMAGE( COMP_BITS ) );` | `ECRIRE_EN_TETE( BASE, ARR, "COMP_SIZ", LE_PAS );` |

## Bloc 5 — valeurs initiales des éléments

**Ancre** (fin de la procédure, branche des composants tâches) :

```ada
        DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG, OBJ, LEN );
      end;
```

**À insérer** après l'ancre, devant le `end if;` :

```ada
    elsif  ARTICLES_DYN  then									--| lot Booch A18 (LRM 4.8) : chaque element
      declare											--| recoit une copie du gabarit (descripteurs
        OBJ	:constant STRING	:= "__INI" & NEW_LABEL;						--| poses) puis ses valeurs implicites, comme
        LEN	:constant STRING	:= OBJ & "_L";							--| pour new S, S contraint nomme (lot 27)
        PASO	:constant STRING	:= OBJ & "_P";
        GAB	:constant STRING	:= OBJ & "_G";
      begin
        PUT_LINE( "VAR " & OBJ & ", Q" );
        PUT_LINE( "VAR " & LEN & ", Q" );
        PUT_LINE( "VAR " & PASO & ", Q" );
        PUT_LINE( "VAR " & GAB & ", Q" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
        PUT_LINE( tab & "LD" & tab & LVL & ", __ASIZ" & N );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
        PUT_LINE( tab & "LD" & tab & LVL & ", " & PAS );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & PASO );
        if  DECLARATIONS.ELEMENT_TABLEAU( ARR ).TY = DN_CONSTRAINED_RECORD  then
	PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, ARR ) ) & ", " );				-- gabarit du type
	REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	PUT_LINE( TYPE_INFO_STR( ARR ) & "._GABARIT" );
        else
	DECLARATIONS.CODE_OBJET_DYNAMIQUE( DECLARATIONS.ELEMENT_TABLEAU( ARR ), ( TREE_NIL, TREE_NIL ),
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );	-- gabarit aux defauts
        end if;
        PUT_LINE( tab & "SA" & tab & LVL & ", " & GAB );
        DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG, OBJ, LEN, PASO, GAB );
      end;
```

## Ce que cela rend atteignable

La branche « préfixe accès » du lot A17 (`CHAMP_EN_TETE( INF, ARR, "COMP_SIZ" )` dans `CODE_SLICE`) est
maintenant exercée : le témoin prend des tranches de l'objet désigné. Restent non atteintes les deux
branches « composant » d'A17, tant qu'un composant d'article ne peut pas être un tableau d'éléments de
taille non statique (`TROU CHAMPS_REGULIERS : offset non statique`).
