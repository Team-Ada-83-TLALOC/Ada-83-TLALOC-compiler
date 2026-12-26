# Lot A7 — `P.C`, `P` paramètre formel d'un type accès : contrôle d'accès nul

Base : dépôt à `830d7d6`. Un seul fichier touché : `src/expander/expander-expressions.adb`, procédure
`PROCESS_DESIGNATOR`. Le même changement est dans `lot_A7.patch` (indépendant des lots A3 et A5).

## Pourquoi

```ada
function SOMMET (P : in PILE) return INTEGER is
begin
	return P.THE_ITEM;		-- P nul : faute de segmentation, au lieu de CONSTRAINT_ERROR
end SOMMET;
```

Le lot 86 a posé le contrôle d'accès nul (LRM 4.1.3) pour `P.C` quand `P` est un **objet** d'accès. La
branche des **paramètres formels** ne l'a pas : elle empile l'adresse de la cellule du paramètre, puis lit
le composant par double indirection, sans regarder la valeur d'accès. Avec `P` nul, le programme lit à
l'adresse du composant comptée depuis zéro. `P.all.C` passe par un autre chemin, qui contrôle.

Le contrôle de variante (lot 94) manquait de même pour un paramètre accès.

Modes touchés : `in` et `in out` (lire `P.C` avec `P` en mode `out` est refusé, à raison).

## Bloc unique — branche `D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME`

**Ancre** (inchangée) :

```ada
	    else
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    end if;
```

**À remplacer** (juste après l'ancre) :

```ada
	    if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );

	    else
	      PUT( tab & "LIVA " );
	    end	if;

	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );
```

**Par** :

```ada
	    if  CODI.CHECKS_ENABLED								--| P.C, P formel d'acces : sa valeur,
	      and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )	--| controlee non nulle (LRM 4.1.3),
	    then										--| puis le composant, comme pour un
	      PUT_LINE( tab & "LA" & tab & ", 0" );						--| objet d'acces (lot 86)
	      CONTROLE_ACCES_NUL;
	      CONTROLE_VARIANTE( DESIGNATOR_DEFN );
	      if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	        PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab & ", " );
	      else
	        PUT( tab & "LVA" & tab & ", " );
	      end if;
	      REGIONS_PATH( DESIGNATOR_DEFN );
	      PUT_LINE( DESIGNATOR_STR );

	    else
	      if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	        PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );

	      else
	        PUT( tab & "LIVA " );
	      end	if;

	      PUT( tab & ", 0, " );
	      REGIONS_PATH( DESIGNATOR_DEFN );
	      PUT_LINE( DESIGNATOR_STR );
	    end if;
```

Le code d'avant reste, décalé, dans le `else`. Dans la branche nouvelle, `LA , 0` charge la valeur d'accès
depuis la cellule dont l'adresse vient d'être empilée ; la suite est celle de la branche des objets d'accès
(lot 86) : contrôle, puis lecture directe du composant ou de son adresse.

Code produit pour `return P.THE_ITEM` :

```
avant				après
	LVA 2, -P_ofs			LVA 2, -P_ofs
	LID	, 0, ..._NODE.THE_ITEM		LA	, 0
					DUP
					LI	0
					CEQ
					BT	STANDARD.ce_raise_
					LD	, ..._NODE.THE_ITEM
```

## Effet sur TLALOC lui-même

Le compilateur lit des composants par des paramètres accès : son code grossit de 5 464 octets
(13 151 512 → 13 156 976). Le point fixe est atteint à la génération suivante.

## Témoin

`accprm1.ada` (REPORT) : lectures et écritures par un paramètre accès non nul (scalaire, accès, composite,
partie variante), et `CONSTRAINT_ERROR` pour six formes avec un accès nul, plus une variante absente.
Avant : `VARIANTE ABSENTE : CONSTRAINT_ERROR NON LEVEE`, puis faute de segmentation. Après : `ACCPRM1 PASSED`.

## Non traité

La branche voisine, « accès désigné par une cellule-adresse » (lot 72 : clause d'adresse, renommant), est
écrite sur le même modèle et n'a pas non plus de contrôle. Non essayée.
