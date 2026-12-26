# Lot A12b — agrégat qui lit sa destination, article dont un composant dépend du discriminant

Base : dépôt à `c184bf7`. Un fichier : `src/expander/expander-instructions.adb`, dans `CODE_ASSIGN`
(procédure locale `AGREGAT_A_L_ADRESSE` du lot A12, et la branche de l'objet entier). Indépendant du lot
A18 (autre fichier). Témoin : `agrdst2.ada`.

## Pourquoi

C'est le reste du lot A12 :

```ada
type BOITE (D : PETIT := 3) is record V : VEC (1 .. D); end record;
B := (3, (B.V (3), B.V (2), B.V (1)));          -- rendait 3 2 3
B := (5, (B.V (3), B.V (2), B.V (1), 8, 9));    -- rendait 3 2 3 8 9
```

et de même pour `R.B := …`, `T (2) := …`, `P.all := …`. Le lot A12 laissait ce cas écrit en place parce
que le temporaire devait avoir la longueur de la destination et que celle-ci peut **changer** dans
l'affectation : `__TAILLE` donne la longueur de la valeur présente.

Deux choses manquaient, et elles existaient déjà dans le compilateur :

- un objet sait s'il peut changer de discriminants : champ `__MUTABLE` ;
- la taille maximale d'un type à discriminants par défaut se calcule :
  `DECLARATIONS.CODE_TAILLE_MAX` (c'est la place réservée à un objet mutable).

Le temporaire prend donc `__TAILLE` si l'objet est contraint (ses discriminants ne peuvent pas changer,
sa longueur non plus) et la taille maximale s'il est mutable. Il part d'une copie de l'objet — l'agrégat
y trouve `__MUTABLE` et les discriminants de la destination, donc fait les mêmes contrôles qu'en place
(LRM 5.2 : `CONSTRAINT_ERROR` si l'objet est contraint et que le discriminant diffère, objet intact).

Le défaut « `T (2) := (2, (…))` lève `CONSTRAINT_ERROR` » noté au lot A12 n'était pas distinct : il
venait de la même lecture de composants déjà remplacés. Il disparaît.

## Bloc 1 — déclarations de `AGREGAT_A_L_ADRESSE`

**À remplacer** (les trois lignes `ARTICLE`, `DYNAMIQUE … -- sans discriminant :`, `and then IS_EMPTY …`,
puis les quatre constantes `N`, `LVL`, `TMP`, `DST`) :

```ada
        ARTICLE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  not CODI.EST_RECORD_DYNAMIQUE( TYP );
        DYNAMIQUE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( TYP )		-- sans discriminant :
					   and then  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYP ) ) );	-- la taille ne change pas
        N		:constant STRING	:= NEW_LABEL;
        LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        TMP		:constant STRING	:= "__TCS" & N;
        DST		:constant STRING	:= "__TCD" & N;
```

**Par** (les constantes d'abord, `LEN` et `MAX` s'en servent ; `DYNAMIQUE` perd sa restriction) :

```ada
        N		:constant STRING	:= NEW_LABEL;
        LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        TMP		:constant STRING	:= "__TCS" & N;
        DST		:constant STRING	:= "__TCD" & N;
        ARTICLE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  not CODI.EST_RECORD_DYNAMIQUE( TYP );
        DYNAMIQUE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( TYP );
        MUTABLE	: BOOLEAN		:= DYNAMIQUE  and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYP );	--| lot Booch A12b : l'objet peut changer
        LEN		:constant STRING	:= "__TCL" & N;						--| de discriminants, donc de longueur
        MAX		:constant STRING	:= "__TCM" & N;						--| -- temporaire a la taille MAXIMALE
```

## Bloc 2 — `LONGUEUR`, cas dynamique

**À remplacer** :

```ada
	elsif  DYNAMIQUE  then									-- option B : __TAILLE de l'objet
	  PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__TAILLE" );
```

**Par** :

```ada
	elsif  DYNAMIQUE  then									-- option B : cellule LEN (voir plus bas)
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
```

## Bloc 3 — calcul de la longueur

**Ancre** (corps de `AGREGAT_A_L_ADRESSE`) :

```ada
	PUT_LINE( "VAR " & DST & ", Q" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
```

**À insérer** après l'ancre, devant `LONGUEUR;` :

```ada
	if  DYNAMIQUE  then									--| option B : __TAILLE de l'objet ; objet
	  PUT_LINE( "VAR " & LEN & ", Q" );							--| MUTABLE (lot A12b) : taille maximale du
	  PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );					--| type, celle de sa place
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__TAILLE" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	  if  MUTABLE  then
	    declare
	      FIGE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      DECLARATIONS.CODE_TAILLE_MAX( TYP, MAX );
	      PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "BT" & tab & FIGE );						-- objet contraint : meme longueur
	      PUT_LINE( tab & "LD" & tab & LVL & ", " & MAX );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	      PUT_LINE( FIGE & ':' );
	    end;
	  end if;
	end if;
```

## Bloc 4 — l'objet entier

Dans `DESTINATION_USED_OBJECT_ID`, branche article. **Ancre** : la fin du bloc du lot 50
(`PUT_LINE( tab & "BLKMOV" );	-- @DST LEN @SRC`, `end;`).

**À insérer** après l'ancre, devant `elsif  SRC_EXP.TY = DN_AGGREGATE  then` :

```ada
	    elsif  SRC_EXP.TY = DN_AGGREGATE  and then  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then		--| lot Booch A12b : objet entier, article
	      AGREGAT_A_L_ADRESSE( CODI.FULL_TYPE_VIEW( REC_TYPE ) );					--| dynamique -- temporaire si l'agregat le lit

```

L'article statique à clause de représentation garde son chemin (exclusion du lot 50, non touchée).
