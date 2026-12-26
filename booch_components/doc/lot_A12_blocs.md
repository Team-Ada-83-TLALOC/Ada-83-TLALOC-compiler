# Lot A12 — agrégat qui lit l'objet de sa destination : composant, élément, objet désigné

Base : dépôt à `d0b5e09` **plus le lot A17** (les deux lots touchent des fichiers différents ; `lot_A12.patch`
s'applique avant ou après `lot_A17.patch`). Un fichier : `src/expander/expander-instructions.adb`, dans
`CODE_ASSIGN`. Témoin : `agrdst1.ada`.

## Pourquoi

LRM 5.2 : l'expression est évaluée, puis la valeur de la variable est remplacée. TLALOC écrit un agrégat
**directement à l'adresse de la destination**, composant après composant. Si l'agrégat lit cette même
destination, il relit des composants déjà remplacés :

```ada
X.Q := (X.Q.B, X.Q.A);            -- attendu (5, 4) ; rendait (5, 5)
T (2).A := (T (2).A (3), T (2).A (2), T (2).A (1));      -- attendu 3 2 1 ; rendait 3 2 3
```

Le cas était déjà traité pour une variable entière (lots 50 et 88) et pour une tranche (tasking E5, lot
A14) : l'agrégat est construit dans un temporaire de la co-pile, puis copié. Il manquait les trois autres
formes de destination : **composant** (`X.A`, `T (I).Q`, `L.A`), **élément de tableau** (`U (I)`,
`M (I, J)`) et **objet désigné** (`L.all`). Résultat faux, sans message.

## Principe

Les cinq endroits concernés font tous la même chose : l'adresse de la destination est sur la pile, puis
`EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, <type> )`. Une procédure locale, `AGREGAT_A_L_ADRESSE`, prend leur
place. Si `LIT_LA_DESTINATION( SRC_EXP, DST_NAME )` (le test du lot A10 : l'agrégat nomme l'objet racine de
la destination) et si la longueur de la destination est connue, elle range l'adresse, réserve un temporaire
de cette longueur (`CO_VAR`), y construit l'agrégat, puis copie (`BLKMOV`). Sinon elle appelle
`CODE_AGGREGATE` comme avant : **le code émis ne change que pour les agrégats qui nomment leur
destination**.

Longueur connue dans trois cas :

| Type de la destination | Longueur |
|---|---|
| article de taille statique | `<type>.size` |
| article dynamique **sans discriminant** (option B) | `__TAILLE`, lu dans l'objet |
| tableau contraint nommé (type ou sous-type) | `SIZ__` du bloc info, en octets |

Pour l'article dynamique, le temporaire part d'une copie de l'objet : ses descripteurs (à décalages
relatifs) y sont valides avant que l'agrégat s'y écrive.

## Bloc 1 — la procédure locale

**Ancre** (début du corps de `CODE_ASSIGN`) :

```ada
  begin
    declare

```

**À insérer** après l'ancre, devant l'en-tête de `procedure STORE_VAL` :

```ada
		-------------------
      procedure	AGREGAT_A_L_ADRESSE	( TYP :TREE )						--| lot Booch A12 (LRM 5.2) : @DST sur la pile.
      is		-------------------							--| Un agregat qui lit l'objet de sa destination
											--| (X.Q := (X.Q.B, X.Q.A);) est construit dans
											--| un temporaire de la co-pile puis copie ;
											--| ecrit en place, il lisait des composants
											--| deja modifies.  Composant, element de
											--| tableau, objet designe -- l'objet entier et
											--| la tranche le font deja (lots 88, A14).
        ARTICLE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  not CODI.EST_RECORD_DYNAMIQUE( TYP );
        DYNAMIQUE	: BOOLEAN		:= TYP.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( TYP )		-- sans discriminant :
					   and then  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYP ) ) );	-- la taille ne change pas
        N		:constant STRING	:= NEW_LABEL;
        LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        TMP		:constant STRING	:= "__TCS" & N;
        DST		:constant STRING	:= "__TCD" & N;
        TABLEAU	: BOOLEAN		:= TYP.TY = DN_CONSTRAINED_ARRAY
					   and then  ( D( XD_SOURCE_NAME, TYP ).TY = DN_TYPE_ID
						     or else  D( XD_SOURCE_NAME, TYP ).TY = DN_SUBTYPE_ID );

		--------
        procedure	LONGUEUR								-- octets de la destination
        is	--------
        begin
	if  ARTICLE  then
	  PUT( tab & "LI" & tab );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYP ) ) ) & ".size" );
	elsif  DYNAMIQUE  then									-- option B : __TAILLE de l'objet
	  PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".__TAILLE" );
	else
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, TYP ) ) & ", " );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYP ) );
	  PUT_LINE( CODI.TYPE_INFO_STR( TYP ) & ".SIZ__" );						-- SIZ (bits)
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );
	end if;
        end	LONGUEUR;
	--------

      begin
        if  ( ARTICLE  or else  DYNAMIQUE  or else  TABLEAU )  and then  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )  then
	PUT_LINE( "VAR " & TMP & ", Q" );
	PUT_LINE( "VAR " & DST & ", Q" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	LONGUEUR;
	PUT_LINE( tab & "CO_VAR" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	if  DYNAMIQUE  then									-- le temporaire part d'une copie de l'objet :
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );					-- ses descripteurs (OFS relatifs) y sont
	  LONGUEUR;										-- valides avant que l'agregat s'y ecrive
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "BLKMOV" );
	end if;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, TYP );
	PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	LONGUEUR;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	PUT_LINE( tab & "BLKMOV" );
        else
	EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, TYP );
        end if;
      end	AGREGAT_A_L_ADRESSE;
	-------------------

```

## Bloc 2 — les cinq appels

Entre `elsif  DST_NAME.TY = DN_ALL  then` et `elsif  DST_NAME.TY = DN_USED_OBJECT_ID  then` :

| Branche | À remplacer | Par |
|---|---|---|
| `DN_ALL`, article | `EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );` | `AGREGAT_A_L_ADRESSE( DST_TYPE );` |
| `DN_ALL`, tableau | idem | idem |
| `DN_SELECTED`, article | idem | idem |
| `DN_SELECTED`, tableau | idem | idem |
| `DN_INDEXED` | `EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, INDEXED_TYPE );` | `AGREGAT_A_L_ADRESSE( INDEXED_TYPE );` |

Ce sont les quatre occurrences de la première ligne et l'unique occurrence de la seconde dans cet
intervalle. Les branches `RECORD_CONTROLE` (`COPIE_RECORD_CONTROLEE`) et « composant dynamique » (descripteur,
lot A10) ne changent pas : elles étaient déjà justes.

## Le compilateur est touché

Le test est prudent : il suffit que l'agrégat nomme l'objet racine. Cinq affectations du compilateur passent
donc par le temporaire (deux dans `EXPANDER.TACHES`, une dans `IDL.IDL_MAN`, deux dans `IDL.PAGE_MAN`), du
genre `TABLE (I) := (CHAMP => TABLE (J).CHAMP, ...)`. Le point fixe demande donc trois générations.

## Ce qui reste (A12b)

Un article **à discriminant dont un composant dépend du discriminant**, objet mutable :

```ada
type BOITE (D : PETIT := 3) is record V : VEC (1 .. D); end record;
B := (3, (B.V (3), B.V (2), B.V (1)));          -- rend encore 3 2 3
```

et de même quand `BOITE` est un composant (`R.B := ...`), un élément (`T (2) := ...`) ou un objet désigné
(`P.all := ...`). La longueur d'un tel objet peut changer avec l'affectation ; `__TAILLE` donne la longueur
de la valeur présente, pas celle de la valeur à venir, et un temporaire trop court serait pire qu'un
résultat faux. Il faut la taille maximale du type, que je n'ai pas su obtenir sûrement. Réductions :
`reductions/a12_w5_reste.ada` (3 lignes sur 7) et `a12_w7_reste.ada`.

`a12_w7_reste.ada` montre aussi un défaut distinct, antérieur à ce lot : `T (2) := (2, (...))`, qui
raccourcit un élément mutable d'un tableau, lève `CONSTRAINT_ERROR` (GNAT l'accepte ; l'allongement, lui,
passe).
