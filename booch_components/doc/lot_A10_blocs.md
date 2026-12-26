# Lot A10 — agrégat à choix `others` affecté à un composant tableau à bornes non statiques

Base : dépôt à `46db55b`. Quatre fichiers de l'expanseur. Le même changement est dans `lot_A10.patch`.
Témoin : `agrcomp1.ada`.

## Pourquoi

```ada
type V is array (1 .. N) of INTEGER;          -- N non statique
type R is
	record
		A : V;
		B : INTEGER;
	end record;
X : R;
...
X.A := (others => 1);                         -- TROU CODE_ARRAY_AGGREGATE_OPERAND
X.A := (1, 1, others => 1);                   -- de meme
```

`A` est un composant dynamique de l'option B : l'objet porte un descripteur (bornes, taille, déplacement des
données). L'affectation `R.C := agrégat` (`EXPANDER.INSTRUCTIONS`, branche `DESTINATION_SELECTED`) construit
la valeur par `CODE_ARRAY_OPERAND` dans le contexte du type **de base**, non contraint, puis la copie après
contrôle des longueurs. C'est juste pour un agrégat qui a ses propres bornes (`(1 .. N => 1)`, `(1, 2, 3)`).
Avec `others`, les bornes sont celles de la destination (LRM 4.3.2), et le contexte non contraint ne les
donne pas : `TROU ... others hors contexte contraint`.

Ces bornes sont dans le descripteur de l'objet. `AGREGATS` sait déjà écrire un agrégat « aux bornes du
descripteur » : c'est ce que fait `CODE_VALEUR_COMPOSANT_DYNAMIQUE` pour un composant d'un agrégat d'article
(`X := (A => (others => 1), B => 5)` passait). Le lot ouvre ce chemin à l'affectation.

Deux précautions :

- **Sans glissement ni contrôle de longueur** : avec `others` l'agrégat a exactement les bornes du composant.
- **LRM 5.2** : la valeur est évaluée avant que la destination ne change. Si l'agrégat nomme l'objet dont le
  composant fait partie (`X.A := (X.A (H), others => X.A (L))`), ou si la racine de la destination n'est pas
  un simple nom d'objet (`P.A := ...`, `P` accès), il est construit dans un temporaire de la co-pile puis
  copié — la doctrine du lot 88 pour les variables. Sinon il est écrit en place.

## Bloc 1 — `src/expander/expander.adb`, spécification de `EXPRESSIONS`

**Ancre** :

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );					--| pile : @descripteur ; valeur -> donnees du composant
```

**À insérer** après l'ancre :

```ada
    procedure CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING );			--| lot Booch A10 : pile @destination ; agregat aux bornes du descripteur
```

## Bloc 2 — `src/expander/expander-expressions.adb`, spécification du paquetage `AGREGATS`

**Ancre** :

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );
    procedure BORNES_CHOIX		( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN );
```

**À insérer** entre les deux lignes :

```ada
    procedure CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING );			--| lot Booch A10
```

## Bloc 3 — `src/expander/expander-expressions.adb`, le relais

**Ancre** :

```ada
    AGREGATS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, VALEUR, SANS_GLISSEMENT );
  end	CODE_VALEUR_COMPOSANT_DYNAMIQUE;
```

**À insérer** après l'ancre :

```ada

			---------------------------
  procedure		CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING )		--| lot Booch A10
  is			---------------------------
  begin
    AGREGATS.CODE_AGREGAT_AU_DESCRIPTEUR( AGG, COMP_ID, DESC );
  end	CODE_AGREGAT_AU_DESCRIPTEUR;
```

## Bloc 4 — `src/expander/expander-expressions-agregats.adb`, la procédure

**Ancre** (fin du paquetage) :

```ada
  end	CODE_VALEUR_COMPOSANT_DYNAMIQUE;
	-------------------------------
```

**À insérer** après l'ancre :

```ada


			---------------------------
  procedure		CODE_AGREGAT_AU_DESCRIPTEUR	( AGG, COMP_ID :TREE;  DESC :STRING )
  is			---------------------------
	-- Lot Booch A10 (LRM 4.3.2, 5.2) : R.C := (OTHERS => ...), C composant dynamique
	-- (option B).  Pile = adresse a remplir (les donnees du composant, ou un
	-- temporaire de meme taille) ; DESC = cellule qui contient @descripteur du
	-- composant COMP_ID.  L'agregat est ecrit aux bornes du DESCRIPTEUR, celles
	-- de la destination : pas de glissement.  Consomme l'adresse.
    C		: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
  begin
    C.DESC_VAR( 1 .. DESC'LENGTH ) := DESC;
    C.DESC_LEN := DESC'LENGTH;
    CODE_AGGREGATE_CTX( AGG, D( SM_OBJ_TYPE, COMP_ID ), TREE_VOID, C );
  end	CODE_AGREGAT_AU_DESCRIPTEUR;
	---------------------------
```

C'est le cœur de `CODE_VALEUR_COMPOSANT_DYNAMIQUE`, avec deux différences : l'adresse à remplir est fournie
par l'appelant (les données du composant, ou un temporaire), et le descripteur est nommé par sa cellule.

## Bloc 5 — `src/expander/expander-instructions.adb`, `A_OTHERS` remonte au niveau du paquetage

`A_OTHERS` était locale à la branche « objet » de l'affectation ; la branche « composant » en a besoin.
Elle est déplacée telle quelle (seule l'indentation change), et suivie de `LIT_LA_DESTINATION`.

**À supprimer** (dans la branche `DN_USED_OBJECT_ID`, après `SOUS_TYPE_CONTROLE`) :

```ada
			--------
	function		A_OTHERS		( AGG :TREE )	return BOOLEAN
	is		--------
	    -- Tasking E5 : l'agregat, ou un de ses sous-agregats, a-t-il un choix OTHERS ?  Lui seul
	    -- demande les bornes de l'objet ; sans lui l'agregat a les siennes (c64105e : tableaux nuls).
	  SEQ, CHOIX	: SEQ_TYPE;
	  X, C	: TREE;
	begin
	  if  AGG.TY /= DN_AGGREGATE  then
	    return  FALSE;
	  end if;
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, X );
	    if  X.TY = DN_NAMED  then
	      CHOIX := LIST( D( AS_CHOICE_S, X ) );
	      while  not IS_EMPTY( CHOIX )  loop
	        POP( CHOIX, C );
	        if  C.TY = DN_CHOICE_OTHERS  then
		return  TRUE;
	        end if;
	      end loop;
	      X := D( AS_EXP, X );
	    end if;
	    if  A_OTHERS( X )  then
	      return  TRUE;
	    end if;
	  end loop;
	  return  FALSE;
	end	A_OTHERS;
		--------
```

**Ancre** pour l'insertion :

```ada
  end	REFERENCE_OBJET;
	---------------
```

**À insérer** après l'ancre :

```ada


			--------
  function		A_OTHERS		( AGG :TREE )	return BOOLEAN
  is			--------
	--| Tasking E5 : l'agregat, ou un de ses sous-agregats, a-t-il un choix OTHERS ?  Lui seul
	--| demande les bornes de l'objet ; sans lui l'agregat a les siennes (c64105e : tableaux nuls).
	--| Lot Booch A10 : remontee au niveau du paquetage (aussi pour un composant dynamique).
    SEQ, CHOIX	: SEQ_TYPE;
    X, C		: TREE;
  begin
    if  AGG.TY /= DN_AGGREGATE  then
      return  FALSE;
    end if;
    SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, X );
      if  X.TY = DN_NAMED  then
        CHOIX := LIST( D( AS_CHOICE_S, X ) );
        while  not IS_EMPTY( CHOIX )  loop
	POP( CHOIX, C );
	if  C.TY = DN_CHOICE_OTHERS  then
	  return  TRUE;
	end if;
        end loop;
        X := D( AS_EXP, X );
      end if;
      if  A_OTHERS( X )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	A_OTHERS;
	--------


			------------------
  function		LIT_LA_DESTINATION	( SRC_EXP, DST_NAME :TREE )	return BOOLEAN
  is			------------------
	--| Lot Booch A10 (LRM 5.2) : la valeur SRC_EXP nomme-t-elle l'objet dont DST_NAME
	--| (R.C, T (I).C, R.C (L .. H)...) est une partie ?  Reponse prudente : TRUE si la
	--| racine de la destination n'est pas un simple nom d'objet (P.all.C, F (X).C).
    RACINE	: TREE	:= DST_NAME;
  begin
    while  RACINE.TY = DN_SELECTED  or else  RACINE.TY = DN_INDEXED  or else  RACINE.TY = DN_SLICE  loop
      RACINE := D( AS_NAME, RACINE );
    end loop;
    if  RACINE.TY /= DN_USED_OBJECT_ID  then
      return  TRUE;
    end if;
    return  REFERENCE_OBJET( SRC_EXP, D( SM_DEFN, RACINE ) );
  end	LIT_LA_DESTINATION;
	------------------
```

## Bloc 6 — `src/expander/expander-instructions.adb`, `DESTINATION_SELECTED`, composant dynamique

**Ancre** :

```ada
	        PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	        EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, DST_TYPE, DD, DESC );
	      end;
	      return;
	    end if;
```

**À insérer** après l'ancre, devant `PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & ...` :

```ada
	    if  A_OTHERS( SRC_EXP )  then								--| lot Booch A10 (LRM 4.3.2) : OTHERS prend
	      declare										--| les bornes de la destination, lues
	        COMP_ID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, DST_NAME ) );		--| dans son descripteur ; ni glissement
	        TMP	:constant STRING	:= "__AFT" & NEW_LABEL;				--| ni controle de longueur
	      begin
	        if  LIT_LA_DESTINATION( SRC_EXP, DST_NAME )  then					--| LRM 5.2 : l'agregat lit l'objet --
		PUT_LINE( "VAR " & TMP & ", Q" );						--| construit dans un temporaire de la
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );	--| co-pile, puis copie (comme le lot 88)
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "CO_VAR" );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
		EXPRESSIONS.CODE_AGREGAT_AU_DESCRIPTEUR( SRC_EXP, COMP_ID, DESC );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );							-- LEN
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );				-- @SRC
		PUT_LINE( tab & "BLKMOV" );
	        else
		EXPRESSIONS.CODE_AGREGAT_AU_DESCRIPTEUR( SRC_EXP, COMP_ID, DESC );		-- @DST consommee
	        end if;
	      end;
	      return;
	    end if;
```

À cet endroit la pile porte l'adresse des données du composant et `DESC` contient l'adresse de son
descripteur. La suite de la branche (agrégat sans `others`) est inchangée.

## Ce que le lot ne corrige pas : A12

En contrôlant la précaution du LRM 5.2, j'ai trouvé un défaut voisin, plus large, que ce lot ne touche pas :
un agrégat qui relit sa destination est mal évalué dès que la destination n'est pas une variable entière.
`reductions/a12_agregat_relit_destination.ada` : avec `X.A = (1, 2, 3)`, `X.A := (X.A (3), X.A (2), X.A (1))`
donne `(3, 2, 3)`. Carte, GNAT pour oracle :

| Destination | Résultat |
|---|---|
| variable tableau ou article, tranche de variable | juste (lots 50 et 88) |
| composant tableau ou article `X.A`, `X.Q` | faux |
| élément `U (I)`, `W (I)`, composant d'élément `T (I).A` | faux |
| objet désigné `L.all`, composant `L.A` | faux |
| tranche de composant `X.A (1 .. 2)` | faux |

`LIT_LA_DESTINATION`, introduite ici, est la question à poser dans ces branches.
