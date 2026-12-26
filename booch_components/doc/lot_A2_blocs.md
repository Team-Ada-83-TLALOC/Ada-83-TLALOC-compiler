# Lot A2 — `/=` implicite d'un `=` déclaré dans une unité relue

Base : dépôt à `b7845f0`. Un seul fichier touché : `src/sem_phase/idl-sem_phase-fix_with.adb`.
Le même changement est dans `lot_A2.patch` (`git apply lot_A2.patch`, fins de ligne CRLF conservées).

## Pourquoi

`CHECK_EQUALITY_OPERATOR` (`nod_walk`) crée bien le `/=` implicite d'un `=` déclaré et l'accroche au `=`
par `XD_NOT_EQUAL`. Mais ce `/=` n'est dans aucune liste de déclarations. Quand une unité est relue
(spécification nommée par `with`, spécification de son propre corps, partie formelle d'un générique),
`FIX_WITH_ONE_DECL` refait les définitions (`DN_DEF`) en parcourant les listes de déclarations : il refait
celle du `=`, jamais celle du `/=`. Celle créée à la première analyse reste rattachée à l'ancienne région,
de niveau lexical 0 : elle est invisible.

Le bloc inséré refait la définition du `/=` au moment où l'on refait celle du `=`, dans la même région et
avec le même en-tête.

## Bloc unique — `MAKE_DEF_IF_NEEDED`, branche `when CLASS_SUBPROG_NAME`

**Ancre** (inchangée) :

```ada
		 elsif D ( LX_SYMREP,FIRST_NAME).TY = DN_SYMBOL_REP then
		    DEF := MAKE_DEF_FOR_ID ( FIRST_NAME,
				        REGION_DEF, IN_SPEC);
		    MAKE_DEF_VISIBLE ( DEF, D ( SM_SPEC, SOURCE_NAME ) );
```

**À insérer juste après l'ancre**, avant le `end if;` :

```ada
		    if FIRST_NAME.TY = DN_OPERATOR_ID and then D ( XD_NOT_EQUAL, FIRST_NAME ) /= TREE_VOID then			--| "/=" IMPLICITE D'UN "=" (LRM 6.7) :
		       declare									--| IL N'EST DANS AUCUNE LISTE DE
		          NOT_EQUAL	: constant TREE	:= D ( XD_NOT_EQUAL, FIRST_NAME );			--| DECLARATIONS, SA DEFINITION EST
		       begin										--| REFAITE AVEC CELLE DU "="
		          if D ( LX_SYMREP, NOT_EQUAL ).TY /= DN_SYMBOL_REP then
		             D ( LX_SYMREP, NOT_EQUAL, STORE_SYM ( D ( LX_SYMREP, NOT_EQUAL ) ) );
		          end if;
		          MAKE_DEF_VISIBLE ( MAKE_DEF_FOR_ID ( NOT_EQUAL, REGION_DEF, IN_SPEC ), D ( SM_SPEC, SOURCE_NAME ) );
		       end;
		    end if;
```

Rien à remplacer.

Le `STORE_SYM` sert quand l'unité vient de la bibliothèque : le symbole du `/=` y est encore un texte
(`DN_TXTREP`), comme pour les types et les paquetages quelques lignes plus bas.

## Témoin

`neqimp1_0.ada` (un paquetage à type limité avec `=`, deux spécifications génériques à `=` formel),
`neqimp1_1.ada` (les corps génériques, compilés à part), `neqimp1.ada` (le programme, avec REPORT).
Ordre : `neqimp1_0`, `neqimp1_1`, `neqimp1`. Avant le lot : trois `DESACCORD DE TYPE` dans `neqimp1_1`.
Après : `NEQIMP1 PASSED`.
