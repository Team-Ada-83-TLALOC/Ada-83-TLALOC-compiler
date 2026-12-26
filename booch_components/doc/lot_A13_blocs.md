# Lot A13 — déréférence d'une valeur d'accès nulle lue dans un composant : pas de `CONSTRAINT_ERROR`

Base : dépôt à `46db55b` **plus le lot A10**. Deux fichiers de l'expanseur, deux retouches.
Le même changement est dans `lot_A13.patch` (il s'applique après `lot_A10.patch`). Témoin : `accnul2.ada`.

## Pourquoi

Trouvé par B04 : les 174 formes non bornées des piles, files, files à double entrée et anneaux de Booch
s'arrêtaient sur une faute de segmentation. Leur code compte sur l'exception :

```ada
procedure Pop (The_Queue : in out Queue) is
    Temporary_Node : Structure;
begin
    Temporary_Node := The_Queue.The_Front;
    The_Queue.The_Front := The_Queue.The_Front.Next;      -- file vide : The_Front est nul
    ...
exception
    when Constraint_Error =>
        raise Underflow;
end Pop;
```

Réduction (`a13_acces_nul_composant.ada`) : `R := X.FRONT.V`, `X.FRONT` nul. Huit formes essayées ;
les deux écritures (`X.FRONT.V := 3`) levaient déjà `CONSTRAINT_ERROR`, les six lectures plantaient,
pour une variable comme pour un paramètre.

**Défaut 1 (`expressions.adb`, `CODE_SELECTED`, `RECURSE_SELECTED`).** Pour `X.H.C`, le préfixe `X.H` est
lui-même un composant sélectionné. En contexte d'adresse (écriture), le lot 86 contrôle la valeur de `H`
avant de la déréférencer. En contexte de lecture, `RECURSE_SELECTED( X.H )` laisse la valeur de `H` en
pile et le composant `C` est chargé à cette adresse sans contrôle. Les deux branches voisines (préfixe
indexé, préfixe `.all`, appel de fonction) ont leur `CONTROLE_ACCES_NUL` ; celle-ci non.

**Défaut 2 (`attributs.adb`, `CODE_FIRST_LAST`).** En écrivant le témoin : `L.TAB'LAST`, `TAB` composant
d'accès à un tableau, arrêtait le compilateur (`CODE_USED_OBJECT_ID : DN_COMPONENT_ID pas gere`).
Le contrôle d'accès nul du préfixe (tasking E5) évaluait le nom normalisé, c'est-à-dire le seul
composant `TAB`, au lieu du nom entier `L.TAB`.

## Bloc 1 — `src/expander/expander-expressions.adb`, `RECURSE_SELECTED`

**Ancre** :

```ada
      if  NAME.TY = DN_SELECTED  then
        if  not IS_SOURCE
	and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )
        then											--| lot 79 : X.H.C en contexte adresse, H d'acces :
	CODE_SELECTED( NAME );									--| la VALEUR de H, @donnees de l'objet designe
	CONTROLE_ACCES_NUL;									--| lot 86
```

**À remplacer** :

```ada
        else											--| (dereference implicite, 4.1.3) ; RECURSE en
	RECURSE_SELECTED( NAME ) ;								--| laissait l'@ du slot H (X.H.A (I) : accsel1)
        end if;
        PROCESS_DESIGNATOR;
```

**À insérer** :

```ada
        else											--| (dereference implicite, 4.1.3) ; RECURSE en
	RECURSE_SELECTED( NAME ) ;								--| laissait l'@ du slot H (X.H.A (I) : accsel1)
	if  IS_SOURCE  and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then	--| lot Booch A13 (LRM 4.1.3) : X.H.C lu, H
	  CONTROLE_ACCES_NUL;									--| d'acces -- sa valeur est en pile :
	end if;											--| CONSTRAINT_ERROR si elle est nulle
        end if;
        PROCESS_DESIGNATOR;
```

## Bloc 2 — `src/expander/expander-expressions-attributs.adb`, `CODE_FIRST_LAST`, préfixe d'accès

**Ancre** :

```ada
	        if  DIM_EXP /= TREE_VOID  then
		NUM_DIM := DI( SM_VALUE, DIM_EXP );
	        end if;

```

**À remplacer** :

```ada
	        CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
```

**À insérer** :

```ada
	        if  RAW_PREFIX.TY = DN_SELECTED  then							--| lot Booch A13 : R.P'LAST, P composant
		CODE_EXP( RAW_PREFIX );								--| d'acces -- le nom entier, pas le seul
	        else										--| composant (CODE_USED_OBJECT_ID levait)
	        CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
	        end if;
```

Les deux lignes qui suivent (`CONTROLE_ACCES_NUL;` et `DROP`) sont inchangées.

## Point fixe

Le compilateur lit lui-même des composants à travers des accès : son propre code reçoit les nouveaux
contrôles. Le point fixe demande donc **trois** générations au lieu de deux (la première est produite par
un compilateur qui n'émet pas encore le contrôle) : `T_w = T_x`. Dans le runtime, seul le corps de
`TASKING` change de code.
