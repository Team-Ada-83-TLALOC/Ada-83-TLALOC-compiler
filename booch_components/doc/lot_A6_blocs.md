# Lot A6 — génériques déclarés dans un générique de bibliothèque

Base : sources du dépôt à `2b8d519` **plus les lots A3, A5 et A7** (les sources de ces trois lots ne sont pas
dans le commit `2b8d519`, qui ne contient que les binaires ; `lots_A3_A5_A7_manquants_au_depot.patch` les
rassemble). Deux fichiers touchés : `src/sem_phase/idl-sem_phase-gen_subs.adb` et
`src/sem_phase/idl-sem_phase-fix_with.adb`. Le même changement est dans `lot_A6.patch`.

Deux défauts distincts, tous deux nécessaires pour instancier un composant à itérateur ou un arbre.

---

## Bloc 1 — `gen_subs` : une fiche pour chaque générique interne d'un corps chargé

### Pourquoi

```ada
package CH is new K_UTIL (INTEGER);		-- K_UTIL : générique de bibliothèque, corps compilé à part
procedure PARCOURIR is new CH.ITERATE (CUMULER);
          ^ CORPS DU GENERIQUE ITERATE NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)
```

Pour instancier `CH.ITERATE`, copie d'un générique faite par l'instance `CH`, `CHERCHER_FICHE` remonte à
l'original `K_UTIL.ITERATE` par la table de `CH` (lot 77) et copie **son** corps. Dans une compilation
unique, ce corps a une fiche, posée par `NOTER_CORPS_GENERIQUE` à l'analyse. Pour un corps lu en
bibliothèque, `NOTER_CORPS_CHARGES` ne posait qu'une fiche, celle de l'unité entière : le générique interne
n'en avait pas, l'instanciation attendait un corps qui ne viendrait jamais.

Le bloc pose cette fiche à la lecture : `SM_BODY` du générique interne, et l'intervalle de son sous-arbre
dans les pages du `.BDY` (`FIN_DU_SOUS_ARBRE`, déjà employé au lot 69 pour `TEXT_IO.INTEGER_IO`).

### 1a — procédure à insérer juste avant `NOTER_CORPS_CHARGES`

**Ancre** (inchangée, la procédure vient avant) :

```ada
			--===============--
	procedure		NOTER_CORPS_CHARGES
```

**À insérer** :

```ada
			------------------------
	procedure		NOTER_GENERIQUES_INTERNES	( UNITE, CORPS :TREE )
  is
--|	GENERIQUES DECLARES DANS UN GENERIQUE DE BIBLIOTHEQUE (ITERATE D'UN COMPOSANT), DONT LE CORPS EST DANS LE CORPS
--|	CHARGE.  UNE INSTANCE DU GENERIQUE ENGLOBANT RECOPIE LE GENERIQUE INTERNE ; POUR INSTANCIER CETTE COPIE,
--|	CHERCHER_FICHE REMONTE A L'ORIGINAL (LOT 77), QUI DOIT DONC AVOIR SA FICHE, COMME DANS UNE COMPILATION UNIQUE :
--|	SM_BODY, ET L'INTERVALLE DE SON SOUS-ARBRE (FIN_DU_SOUS_ARBRE, LOT 69).  ON DESCEND DANS LES CORPS DE PAQUETAGES,
--|	GENERIQUES OU NON ; UN GENERIQUE DECLARE DANS UN SOUS-PROGRAMME N'EST INSTANCIABLE QUE LA (GENERIQUE_LOCAL)
    ITEMS		: SEQ_TYPE;
    ITEM		: TREE;
    GENERIQUE	: TREE;
    FICHE		: ACCES_FICHE;
  begin
    if CORPS.TY /= DN_PACKAGE_BODY or else D( AS_BODY, CORPS ).TY /= DN_BLOCK_BODY then
      return;
    end if;
    ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
    while not IS_EMPTY( ITEMS ) loop
      POP( ITEMS, ITEM );
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	and then D( AS_BODY, ITEM ).TY /= DN_STUB
      then
	GENERIQUE := D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) );
	if GENERIQUE.TY = DN_GENERIC_ID and then not CORPS_CONNU( GENERIQUE ) then
	  D( SM_BODY, GENERIQUE, ITEM );
	  FICHE := new FICHE_CORPS;
	  FICHE.GENERIQUE := GENERIQUE;
	  FICHE.AST_DEB   := CLE( ITEM );
	  FICHE.AST_FIN   := FIN_DU_SOUS_ARBRE( UNITE, ITEM );
	  FICHE.SEM_DEB   := MARQUE_ALLOCATION;
	  FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
	  FICHE.SUIVANTE  := FICHES;
	  FICHES := FICHE;
	end if;
	NOTER_GENERIQUES_INTERNES( UNITE, ITEM );
      end if;
    end loop;

  end	NOTER_GENERIQUES_INTERNES;
	------------------------
```

La remise à zéro du codage n'est pas refaite : `NOTER_UN_CORPS` l'a faite sur toutes les pages de l'unité.

### 1b — dans `NOTER_CORPS_CHARGES`, premier cas (corps d'une unité générique)

**Ancre** (inchangée) :

```ada
        NOTER_UN_CORPS( UNITE, CORPS, INTEGER( UNITE.PG ) * 129,
		    ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
```

**À insérer juste après** :

```ada
        NOTER_GENERIQUES_INTERNES( UNITE, CORPS );
```

---

## Bloc 2 — `fix_with` : pas d'opérateurs prédéfinis à la déclaration incomplète

### Pourquoi

```ada
generic ... package ARBRES is
	...
private
	type NOEUD;				-- incomplet, complété dans le corps
	type ARBRE is access NOEUD;
end ARBRES;
package body ARBRES is
	package ENFANTS is new SAC (T);	-- instance, dans le corps
	type NOEUD is record CONTENU : ENFANTS.BOITE; ... end record;
```

Instancier `ARBRES` depuis une autre compilation : `!! NO DEF FOR ID - ENFANTS`, `PROGRAM_ERROR`.

`FIX_WITH_ONE_DECL` refait les définitions de la spécification relue. Pour `type NOEUD;`, il prenait le type
de base par `GET_BASE_TYPE`, qui suit le lien vers le type complet, et engendrait ses opérateurs prédéfinis
à cet endroit. Quand le type complet est dans le corps, chargé seulement pour être copié, ses composants
nomment des entités du corps (`ENFANTS`) qui n'ont pas de définition : `GET_DEF_FOR_ID` lève.

Les opérateurs d'un type appartiennent à sa déclaration complète : si elle est dans la même spécification,
elle est traitée plus loin dans la liste et les engendre ; si elle est dans le corps, aucun client n'en a
besoin.

### Bloc — `FIX_WITH_ONE_DECL`, cas `when DN_TYPE_DECL`

**À remplacer** :

```ada
	        elsif TYPE_DEF.TY /= DN_L_PRIVATE_DEF then
		 GEN_PREDEFINED_OPERATORS ( BASE_TYPE, H );
```

**Par** :

```ada
	        elsif TYPE_DEF /= TREE_VOID and then TYPE_DEF.TY /= DN_L_PRIVATE_DEF then			--| PAS POUR UNE DECLARATION INCOMPLETE (TYPE T;) :
		 GEN_PREDEFINED_OPERATORS ( BASE_TYPE, H );					--| LES OPERATEURS VIENNENT AVEC LA DECLARATION
											--| COMPLETE.  SI ELLE EST DANS LE CORPS (LRM
											--| 3.8.1 (3)), CHARGE POUR UNE COPIE, SES
											--| COMPOSANTS NOMMENT DES ENTITES SANS DEFINITION
```

---

## Témoin

`genimb2` en quatre fichiers, à compiler dans l'ordre `_0`, `_1`, `_2`, puis `genimb2.ada` (REPORT) :
générique de bibliothèque qui déclare un générique à sa racine et un autre dans un paquetage interne ;
deux instances ; les mêmes génériques instanciés dans le corps d'un second générique de bibliothèque, dont
un type incomplet est complété par un article à composant privé de l'instance.
Avant : `!! NO DEF FOR ID - ENFANTS`. Après : `GENIMB2 PASSED`.

## Reste

Instance déclarée dans une **spécification** de bibliothèque, générique ou non (`reduits/vp.ada`, `vm.ada`) :
ses génériques ne s'instancient pas depuis une autre compilation (`CORPS DU GENERIQUE ITERER NON DISPONIBLE`),
et dans une spécification générique son corps manque aux copies (A3s). Voir la note de conception.
