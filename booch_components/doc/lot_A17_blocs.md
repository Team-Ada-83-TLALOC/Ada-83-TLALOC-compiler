# Lot A17 — tranche d'un tableau dont les éléments ont une taille non statique

Base : dépôt à `d0b5e09`. Un fichier, une procédure : `CODE_SLICE` dans
`src/expander/expander-expressions.adb`. Le même changement est dans `lot_A17.patch`. Témoin : `trdyn1.ada`.

## Pourquoi

Trouvé par B04 sur `Pattern_Match_Regular_Expression` (programme U11, 4 lignes sur 24) :

```ada
type Pattern (The_Kind : Kind := End_Of_Pattern) is
    record
        Has_Closure : Boolean := False;
        case The_Kind is
            when Class => Number_Of_Items : Natural := 0;
                          The_Items       : Items (1 .. The_Size);     -- borne non statique
            ...
type Patterns is array (Positive range <>) of Pattern;
...
if Is_Match (Full_Pattern (Pattern_Index + 1 .. Full_Pattern'Last), ...
```

`CODE_SLICE` calcule l'adresse de la tranche par `(L - FIRST) * pas`, et prend le pas à la compilation :
`COMP_SIZE := COMP_SIZE_BITS( SLICE_COMP_TYPE )`. Pour un élément dont la taille n'est connue qu'à
l'exécution (article contenant un tableau à bornes non statiques, tableau à bornes non statiques, article à
variantes de ce genre), `COMP_SIZE_BITS` rend **0**. Le code émis était donc `LI 0 ; MUL` :

- toute tranche désignait le **premier élément** du préfixe, quelle que soit sa borne basse ;
- la taille de la tranche (destination, bloc info anonyme de la source) valait 0 : l'affectation ne copiait
  rien, l'égalité de deux tranches était toujours vraie.

Aucun message : le résultat était faux en silence. L'indexation, elle, était juste : `CODE_INDEXED` lit déjà
le pas dans le bloc info (`.COMP_SIZ`, en bits). La correction fait de même pour la tranche.

## Principe

Quand `COMP_SIZE = 0`, le pas est lu **à l'exécution** dans le bloc info du préfixe, à l'endroit même où
`FIRST(préfixe)` est déjà lu, puis gardé dans une cellule `__PAS<n>` (en bits) pour les deux emplois qui
suivent : la taille de la tranche et le bloc info anonyme. Quand le pas est statique, **le code émis ne
change pas d'une instruction** (ni cellule, ni étiquette nouvelle) : c'est ce qui laisse le compilateur à
son point fixe en deux générations.

## Bloc 1 — déclarations de `CODE_SLICE`

**Ancre** :

```ada
    COMP_SIZE		: INTEGER;
```

**À insérer** après l'ancre, devant `function OBJET_DU_PREFIXE` :

```ada
    PAS_DYN		: BOOLEAN		:= FALSE;					--| lot Booch A17 : element de taille non statique
    PAS_LBL		: LABEL_TYPE;							--| -- son pas (bits) est lu a l'execution et garde
											--| dans la cellule __PAS<n>
		-------
    function	NOM_PAS	return STRING
    is		-------
    begin
      return  "__PAS" & LABEL_STR( PAS_LBL );
    end	NOM_PAS;
	-------

		----------
    procedure	RANGER_PAS								--| pile : pas en bits, lu au bloc info du prefixe ;
    is		----------								--| le range et laisse le pas en octets
    begin
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM_PAS );
      PUT_LINE( tab & "LI" & tab & "3" );
      PUT_LINE( tab & "SAR" );
    end	RANGER_PAS;
	----------

		-----------
    procedure	EMPILER_PAS	( EN_BITS :BOOLEAN )					--| le pas d'un element, apres le calcul d'adresse
    is		-----------
    begin
      if  not PAS_DYN  then
        if  EN_BITS  then
	PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );
        else
	PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        end if;
      else
        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM_PAS );
        if  not EN_BITS  then
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );
        end if;
      end if;
    end	EMPILER_PAS;
	-----------

```

## Bloc 2 — reconnaître le pas non statique

**Ancre** :

```ada
    COMP_SIZE := COMP_SIZE_BITS( SLICE_COMP_TYPE );
```

**À insérer** après l'ancre :

```ada
    if  COMP_SIZE = 0  then									--| lot Booch A17 : article ou tableau de taille
      PAS_DYN := TRUE;										--| non statique ; avec le pas 0 de la compilation,
      PAS_LBL := NEW_LABEL;									--| toute tranche designait le premier element
      PUT_LINE( "VAR " & NOM_PAS & ", D" );
    end if;
```

L'étiquette n'est prise que dans ce cas, pour ne renuméroter aucune étiquette du code existant.

## Blocs 3 à 7 — les cinq préfixes qui ont un bloc info

Dans chacun, la ligne à remplacer est la même, et elle est juste après le `PUT_LINE( tab & "SUB" );` qui suit
la lecture de `FIRST(préfixe)` :

```ada
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
```

Elle devient l'alternative `else` ; seule la lecture du pas diffère d'un préfixe à l'autre.

**Bloc 3 — préfixe accès (Q1b).** Ancre : `CHAMP_EN_TETE( INF, ARR, "FST_1" );` puis `SUB`. **À insérer** à
la place :

```ada
        if  PAS_DYN  then
          CHAMP_EN_TETE( INF, ARR, "COMP_SIZ" );
          RANGER_PAS;
        else
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        end if;
```

**Bloc 4 — composant dynamique (option B, descripteur).** Ancre : la ligne `LID ... CODI.DESC_FST_1` puis
`SUB`. Le descripteur garde le pas en **octets** ; on le remet en bits pour la cellule :

```ada
        if  PAS_DYN  then
          PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );		-- pas en octets
          PUT_LINE( tab & "LI" & tab & "3" );
          PUT_LINE( tab & "SHL" );									-- la cellule le garde en bits
          RANGER_PAS;
        else
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        end if;
```

**Bloc 5 — composant à bornes statiques.** Ancre : `BORNE_COMPOSANT( "_FST_1" );` puis `SUB` :

```ada
	    if  PAS_DYN  then
	      BORNE_COMPOSANT( "_COMP_SIZ" );
	      RANGER_PAS;
	    else
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
	    end if;
```

**Bloc 6 — objet ou paramètre** (le cas de Booch). Ancre : `PUT_PREFIX_TYPE_FIELD( ".FST_1" );`,
`NEW_LINE;`, `end if;` puis `SUB` :

```ada
        if  PAS_DYN  then
          BORNE_PREFIXE( ".COMP_SIZ" );
          RANGER_PAS;
        else
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        end if;
```

**Bloc 7 — appel de fonction ou tranche** (doublet). Ancre : `PUT_LINE( tab & "LD" & tab & ", 8" );` (le
`FIRST` lu à `info + 8`) puis `SUB`. Le pas est le mot d'avant, à `info + 4` :

```ada
        if  PAS_DYN  then
          PUT_LINE( tab & "LA" & tab & LVL & ", " & PFX );
          PUT_LINE( tab & "LA" & tab & "-1, 8" );								-- @info du prefixe
          PUT_LINE( tab & "LD" & tab & ", 4" );								-- COMP_SIZ (bits)
          RANGER_PAS;
        else
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        end if;
```

## Bloc 8 — les deux préfixes sans bloc info

Deux préfixes prennent `FIRST` dans le type d'indice (`CODE_DISCRETE_RANGE_BOUND( ..., IS_LAST => FALSE )`
puis `SUB`) : ils n'ont pas de bloc info où lire le pas. **À insérer**, aux deux endroits, entre le `SUB` et
le `LI` :

```ada
        if  PAS_DYN  then									--| lot Booch A17 : ce prefixe n'a pas de bloc
	TROU( "CODE_SLICE pas non statique", NAME );						--| info ou lire le pas -- bruyant, pas faux
        end if;
```

Un programme qui passerait là s'arrête à la compilation avec un message, au lieu de calculer faux.

## Bloc 9 — taille de la tranche et bloc info anonyme

Trois lignes, en fin de procédure.

| À remplacer | Par |
|---|---|
| `PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );` (après `CLAMP0`, destination) | `EMPILER_PAS( EN_BITS => FALSE );` |
| `PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );` devant `SD ... COMP_SIZ` | `EMPILER_PAS( EN_BITS => TRUE );` |
| `PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE ) );` devant `MUL` puis `SD ... SIZ__` | `EMPILER_PAS( EN_BITS => TRUE );` |

## Ce qui est exercé, ce qui ne l'est pas

Le témoin et Booch passent par les blocs 6 (variable, paramètre), 7 (appel de fonction, tranche de tranche)
et 9. Les blocs 3, 4 et 5 sont écrits mais **aucun programme ne les atteint aujourd'hui**, parce que la
construction en amont ne marche pas encore :

- tableau alloué d'éléments de taille non statique (`new ELEMS (0 .. 5)`) : l'allocateur a le même défaut
  de pas nul, c'est l'anomalie **A18** ci-dessous ;
- composant tableau d'éléments de taille non statique dans un article : le compilateur s'arrête sur un
  `TROU` (`CHAMPS_REGULIERS : offset non statique`, `CODE_POSER_COMPOSANTS_RECORDS`). C'est une limite
  annoncée, pas un résultat faux.

## A18, trouvée en écrivant le témoin (non corrigée)

```ada
type ELEMS is array (INTEGER range <>) of ELEM;          -- ELEM de taille non statique
type ACC_ELEMS is access ELEMS;
P : ACC_ELEMS := new ELEMS (0 .. 5);
...
P.all := A;                                              -- erreur de segmentation
```

`ALLOUER_EN_TETE_CONTRAINT` (`expander-expressions-allocateurs.adb`) prend aussi
`COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) )`, donc 0 : il alloue l'en-tête seul et y écrit `COMP_SIZ = 0`.
Réduction : `reductions/a18_ac1.ada` (attendu sous GNAT : `0 / 1 0 5 / 2 7 0 / 3 123456 / 4 234 / 5 56 / 6 563456`).
La correction demande de calculer la taille de l'élément à l'exécution, comme le fait la déclaration d'objet
(gabarit `__TMX`) ; c'est un lot à part.
