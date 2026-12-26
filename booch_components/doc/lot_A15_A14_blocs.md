# Lots A15 et A14 — tranches d'un composant tableau : bornes non contrôlées, recouvrement mal copié

Base : dépôt à `613dd80`. Deux fichiers de l'expanseur, quatre retouches. Le même changement est dans
`lot_A15_A14.patch`. Témoin : `trcomp1.ada`.

## Pourquoi

Trouvés par B04 : 56 composants bornés de Booch (files à double entrée, files à priorité, anneaux) rangent
leurs éléments dans un composant `The_Items : Items (1 .. The_Size)` et les décalent par tranches :

```ada
To_The_Deque.The_Items (2 .. (To_The_Deque.The_Back + 1)) :=
   To_The_Deque.The_Items (1 .. To_The_Deque.The_Back);
...
exception
    when Constraint_Error =>
        raise Overflow;
```

Réduction `a14_a15_tranches_de_composant.ada`, composant `IT : ITEMS (1 .. SIZE)` valant `(1, 2, 3, 4, 5)` :

| Affectation | Attendu | Obtenu avant |
|---|---|---|
| `X.IT (2 .. 4) := X.IT (1 .. 3)` | `11235` | `11115` (A14) |
| `X.IT (2 .. 6) := X.IT (1 .. 5)` | `CONSTRAINT_ERROR`, tableau inchangé | aucune levée, `11111`, et le mot qui suit le tableau est écrit (A15) |

La même affectation sur une variable tableau était juste dans les deux cas.

**A15 (`expressions.adb`, `CODE_SLICE`).** Le LRM 4.1.2 demande qu'une tranche non vide soit dans les bornes
du préfixe. `CODE_SLICE` le contrôle pour une variable (lot 88) et pour un objet désigné (Q1b), mais pas
dans ses deux branches « composant » : composant dynamique de l'option B (bornes dans le descripteur de
l'objet) et composant à bornes statiques (bornes dans le bloc info du type).

**A14 (`instructions.adb`, `CODE_ASSIGN`).** Le lot 88 copie par un temporaire quand source et destination
sont des tranches d'un même objet (`RECOUVREMENT`), mais ne le demandait que si le préfixe de la tranche
était un simple nom d'objet. Pour `R.A (..) := R.A (..)` la copie restait directe, du bas vers le haut.
`LIT_LA_DESTINATION`, introduite au lot A10, remonte à la racine de la destination à travers les
sélections, indexations et tranches : elle remplace le test. La même substitution est faite, trois lignes
plus haut, pour l'agrégat affecté à une tranche (`R.A (1 .. 2) := (R.A (2), R.A (1))`), qui était une des
lignes fausses de la carte A12.

## Bloc 1 — `src/expander/expander-expressions.adb`, `CODE_SLICE`, composant dynamique

**Ancre** :

```ada
    elsif  CODI.EST_SELECTION_DYNAMIQUE( NAME )  then						--| option B : R.A(L..H), A dynamique --
      ...
        PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
        CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );			-- @data du composant
```

**À insérer** après l'ancre, devant `CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );  -- FIRST(tranche)` :

```ada
        if  CODI.CHECKS_ENABLED  then							--| lot Booch A15 (LRM 4.1.2) : tranche NON
	declare										--| vide dans les bornes du composant, lues
	  VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );				--| dans son descripteur ; sans ce controle
	begin										--| l'affectation ecrivait hors du tableau
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & VIDE );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	  PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	  PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_LST( 1, 1 ) ) );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( VIDE & ':' );
	end;
        end if;
```

Le contrôle ne touche pas à la pile : il compare, saute ou lève. C'est la forme du contrôle Q1b, quelques
lignes plus haut, les bornes venant du descripteur.

## Bloc 2 — `src/expander/expander-expressions.adb`, `CODE_SLICE`, composant à bornes statiques

Dans la branche `elsif  NAME.TY = DN_SELECTED  and then  not NOM_ETENDU_D_OBJET`, bloc `declare PFX_TYPE ...`.
La lecture de `_FST_1` dans le bloc info devient une procédure locale, `BORNE_COMPOSANT`, qui sert aussi
à lire `_LST_1`.

**À remplacer** :

```ada
	    TYPE_LVL	: INTEGER	:= DI( CD_LEVEL, PFX_TYPE );
	  begin
	    CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );				-- FIRST(tranche)

	    PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );		-- FIRST(prefixe)
	    if  IS_ANON  then
	      REGIONS_PATH( SEL_DEFN );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type._FST_1" );
	    else
	      REGIONS_PATH( PFX_NAME );
	      PUT_LINE( TYPE_INFO_STR( PFX_TYPE ) & "._FST_1" );
	    end if;
```

**À insérer** :

```ada
	    TYPE_LVL	: INTEGER	:= DI( CD_LEVEL, PFX_TYPE );

			--------------
	    procedure	BORNE_COMPOSANT	( CHAMP :STRING )					--| borne du composant, lue dans son
	    is		--------------							--| bloc info elabore
	    begin
	      PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	      if  IS_ANON  then
	        REGIONS_PATH( SEL_DEFN );
	        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type." & CHAMP );
	      else
	        REGIONS_PATH( PFX_NAME );
	        PUT_LINE( TYPE_INFO_STR( PFX_TYPE ) & "." & CHAMP );
	      end if;
	    end	BORNE_COMPOSANT;
		--------------

	  begin
	    if  CODI.CHECKS_ENABLED  then							--| lot Booch A15 (LRM 4.1.2) : tranche NON
	      declare									--| vide dans les bornes du composant
	        VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	      begin
	        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	        PUT_LINE( tab & "CLT" );
	        PUT_LINE( tab & "BT" & tab & VIDE );
	        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	        BORNE_COMPOSANT( "_FST_1" );
	        PUT_LINE( tab & "CLT" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	        BORNE_COMPOSANT( "_LST_1" );
	        PUT_LINE( tab & "CGT" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        PUT_LINE( VIDE & ':' );
	      end;
	    end if;
	    CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );				-- FIRST(tranche)
	    BORNE_COMPOSANT( "_FST_1" );							-- FIRST(prefixe)
```

## Bloc 3 — `src/expander/expander-instructions.adb`, `CODE_ASSIGN`, affectation à une tranche, agrégat

**À remplacer** :

```ada
        if  SRC_EXP.TY = DN_AGGREGATE  and then  D( AS_NAME, DST_NAME ).TY = DN_USED_OBJECT_ID	--| tasking E5 (LRM 5.2, c85006c) : l'agregat lit
	and then  REFERENCE_OBJET( SRC_EXP, D( SM_DEFN, D( AS_NAME, DST_NAME ) ) )		--| l'objet de la tranche : construit dans un
        then										--| temporaire de la co-pile, puis copie
```

**À insérer** :

```ada
        if  SRC_EXP.TY = DN_AGGREGATE  and then  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )		--| tasking E5 (LRM 5.2, c85006c) : l'agregat lit
        then										--| l'objet de la tranche : construit dans un
											--| temporaire de la co-pile, puis copie ; lot
											--| Booch A14 : aussi la tranche d'un composant
```

## Bloc 4 — `src/expander/expander-instructions.adb`, `CODE_ASSIGN`, affectation à une tranche, copie

**Ancre** :

```ada
	  EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), DD, DIC,
```

**À remplacer** :

```ada
			RECOUVREMENT => D( AS_NAME, DST_NAME ).TY = DN_USED_OBJECT_ID			--| lot 88 : tranches d'un meme objet
					and then  REFERENCE_OBJET( SRC_EXP,
						D( SM_DEFN, D( AS_NAME, DST_NAME ) ) ) );
```

**À insérer** :

```ada
			RECOUVREMENT => LIT_LA_DESTINATION( SRC_EXP, DST_NAME ) );			--| lot 88 : tranches d'un meme objet ; lot
											--| Booch A14 : aussi R.A (L .. H) := R.A (..)
```

`LIT_LA_DESTINATION` répond oui par prudence quand la racine n'est pas un simple nom d'objet (`P.A (..)`,
`P` accès) : la copie passe alors par le temporaire même sans recouvrement réel.

## Portée

Le contrôle du bloc 1 et du bloc 2 vaut aussi pour une tranche **lue** (`V := R.A (5 .. 6)`), ce que le LRM
demande également. Le compilateur et le runtime emploient eux-mêmes des tranches de composants : 23 unités
du compilateur et le corps de `TEXT_IO` reçoivent les contrôles, et aucun ne se déclenche pendant
l'auto-compilation.
