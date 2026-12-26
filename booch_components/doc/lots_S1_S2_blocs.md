# Lots S1 et S2 — instances déclarées dans une spécification de bibliothèque

Base : dépôt à `9505448`. Note de conception : `claude/conception_instances_en_specification.md`, avec vos
réponses du 11 décembre : le corps n'est gardé que pour les instances qui en ont l'usage ; le cas du paquetage
ordinaire est fait ; deux lots.

`lot_S1.patch` puis `lot_S2.patch` (le second s'applique sur le premier).

| Lot | Fichiers | Ce qu'il donne |
|---|---|---|
| S1 | `ada_comp/idl-write_lib.adb`, `sem_phase/idl-sem_phase-gen_subs.adb`, `sem_phase/idl-sem_phase.adb` | `VP.S.ITERER` instancié chez un client, `S` déclarée dans la spécification d'un paquetage de bibliothèque ; aussi une instance unité de bibliothèque |
| S2 | `sem_phase/idl-sem_phase-gen_subs.adb` | instance déclarée dans une spécification **générique** de bibliothèque : son corps suit dans les copies (les Graph de Booch) |

---

# Lot S1

## S1, bloc 1 — `write_lib` : quelles instances gardent leur corps

`INSTANCE_MODELE` (lot A3) ne gardait `XD_BODY` que dans une unité corps. Elle le garde maintenant aussi
dans une spécification, pour deux sortes d'instances :

- instance faite dans un générique (c'était déjà la règle pour les corps) ;
- instance de paquetage dont le générique déclare un générique, à sa racine ou dans un paquetage interne.

**À remplacer** : la fonction `INSTANCE_MODELE` entière, de sa ligne de tirets à `end INSTANCE_MODELE;`.

**Par** (une fonction nouvelle, puis `INSTANCE_MODELE`) :

```ada
				--------------------
    function			DECLARE_UN_GENERIQUE	( SPEC : TREE ) return BOOLEAN
				--------------------
    is
--|	LA SPECIFICATION DE PAQUETAGE SPEC DECLARE UN GENERIQUE, DIRECTEMENT OU DANS UN PAQUETAGE QU'ELLE DECLARE
      TROUVE		: BOOLEAN	:= FALSE;

      procedure	CHERCHER	( DECL_S : TREE;  TROUVE : in out BOOLEAN )
      is
	RESTE		: SEQ_TYPE;
	DECL		: TREE;
      begin
	if  TROUVE  or else  DECL_S.PT /= P  or else  DECL_S.PG = 0  then
	  return;
	end if;
	RESTE := LIST( DECL_S );
	while  not IS_EMPTY( RESTE )  loop
	  POP( RESTE, DECL );
	  if  DECL.TY = DN_GENERIC_DECL  then
	    TROUVE := TRUE;
	    return;
	  elsif  DECL.TY = DN_PACKAGE_DECL  then
	    TROUVE := DECLARE_UN_GENERIQUE( D( SM_SPEC, D( AS_SOURCE_NAME, DECL ) ) );
	    if  TROUVE  then
	      return;
	    end if;
	  end if;
	end loop;
      end	CHERCHER;

    begin
      if  SPEC.PT /= P  or else  SPEC.PG = 0  or else  SPEC.TY /= DN_PACKAGE_SPEC  then
        return FALSE;
      end if;
      CHERCHER( D( AS_DECL_S1, SPEC ), TROUVE );
      CHERCHER( D( AS_DECL_S2, SPEC ), TROUVE );
      return TROUVE;

    end	DECLARE_UN_GENERIQUE;
	--------------------



				---------------
    function			INSTANCE_MODELE		( T : TREE ) return BOOLEAN
				---------------
    is
--|	INSTANCES DONT LE CORPS D'INSTANCE (XD_BODY, COPIE DU CORPS DU GENERIQUE INSTANCIE) S'ECRIT AVEC L'UNITE QUI LES
--|	DECLARE, POUR ETRE RELU PAR UNE AUTRE COMPILATION :
--|	  - INSTANCE FAITE DANS UN GENERIQUE (SPECIFICATION OU CORPS) : C'EST UN MODELE, RECOPIE AVEC LE GENERIQUE
--|	    ENGLOBANT A CHACUNE DE SES INSTANCIATIONS (LOT A3 ; SPECIFICATION : LOT S1).  ON LA RECONNAIT A SES REGIONS
--|	    ENGLOBANTES : L'UNE EST UN GENERIQUE ;
--|	  - INSTANCE DE PAQUETAGE DECLAREE DANS UNE SPECIFICATION ET DONT LE GENERIQUE DECLARE UN GENERIQUE (LOT S1) :
--|	    LE CORPS DE CE GENERIQUE INTERNE EST DANS LE CORPS DE L'INSTANCE, ET UN CLIENT PEUT L'INSTANCIER
      UNITE		: constant TREE	:= D( AS_ALL_DECL, COMP_UNIT_ARG );
      EN_CORPS		: constant BOOLEAN	:= UNITE.TY = DN_SUBPROGRAM_BODY  or else  UNITE.TY = DN_PACKAGE_BODY
					   or else  UNITE.TY = DN_SUBUNIT;
      REGION		: TREE;
    begin
      if  T.TY not in CLASS_SUBPROG_PACK_NAME  or else  D( SM_UNIT_DESC, T ).TY /= DN_INSTANTIATION  then
        return FALSE;
      end if;
      REGION := D( XD_REGION, T );
      while  REGION.PT = P  and then  REGION.PG /= 0  and then  REGION.TY in CLASS_NON_TASK_NAME  loop
        if  REGION.TY = DN_GENERIC_ID  then
	  return TRUE;
        end if;
        REGION := D( XD_REGION, REGION );
      end loop;
      return  not EN_CORPS  and then  T.TY = DN_PACKAGE_ID  and then  DECLARE_UN_GENERIQUE( D( SM_SPEC, T ) );

    end	INSTANCE_MODELE;
	---------------
```

Le commentaire des deux lignes qui appellent `INSTANCE_MODELE`, plus bas, est mis à jour dans le patch
(« LE CORPS COPIE DE CERTAINES INSTANCES S'ECRIT AVEC L'UNITE QUI LES DECLARE »).

## S1, bloc 2 — `gen_subs` : `NOTER_GENERIQUES_INTERNES` sait remettre le codage à zéro

Pour un `.BDY`, `NOTER_UN_CORPS` a déjà remis à zéro toutes les pages. Pour un corps d'instance lu dans un
`.DCL`, il ne faut remettre à zéro que le sous-arbre du générique interne : le reste décrit des objets réels,
déjà codés par l'unité qui déclare l'instance (règle du lot 69).

**À remplacer** :

```ada
	procedure		NOTER_GENERIQUES_INTERNES	( UNITE, CORPS :TREE )
```

**Par** :

```ada
	procedure		NOTER_GENERIQUES_INTERNES	( UNITE, CORPS :TREE; REMISE :BOOLEAN := FALSE )
```

**À remplacer**, dans la même procédure :

```ada
	  FICHE.SUIVANTE  := FICHES;
	  FICHES := FICHE;
	end if;
	NOTER_GENERIQUES_INTERNES( UNITE, ITEM );
```

**Par** :

```ada
	  FICHE.SUIVANTE  := FICHES;
	  FICHES := FICHE;
	  if REMISE then									--| LOT S1 : LE SEUL SOUS-ARBRE DU CORPS GENERIQUE ;
	    REMETTRE_A_ZERO_LE_CODAGE( UNITE, FICHE.AST_DEB, FICHE.AST_FIN );			--| LE RESTE DU CORPS DE L'INSTANCE GARDE SON CODAGE
	  end if;
	end if;
	NOTER_GENERIQUES_INTERNES( UNITE, ITEM, REMISE );
```

## S1, bloc 3 — `gen_subs` : `NOTER_INSTANCES_LUES`, à insérer juste avant `NOTER_CORPS_CHARGES`

**Ancre** (inchangée, la procédure vient avant) :

```ada
			--===============--
	procedure		NOTER_CORPS_CHARGES
```

**À insérer** :

```ada
			--=================--
	procedure		NOTER_INSTANCES_LUES	( COMPLTN_UNIT :TREE )
  is
--|	LOT S1 : INSTANCES DECLAREES DANS LES SPECIFICATIONS LUES EN BIBLIOTHEQUE (FERMETURE DES WITH DE COMPLTN_UNIT).
--|	WRITE_LIB A ECRIT AVEC LA SPECIFICATION LE CORPS D'INSTANCE (XD_BODY) DE CELLES QUI EN ONT L'USAGE
--|	(INSTANCE_MODELE).  LES GENERIQUES DONT LE CORPS EST DANS CE CORPS D'INSTANCE RECOIVENT LEUR FICHE, COMME CEUX D'UN
--|	CORPS GENERIQUE CHARGE (NOTER_GENERIQUES_INTERNES) : ILS DEVIENNENT INSTANCIABLES DEPUIS CETTE COMPILATION.  UNE
--|	UNITE DE LA COMPILATION EN COURS (XD_NBR_PAGES NUL) N'EST PAS CONCERNEE : SES INSTANCES ONT LEUR TABLE (INSTANCES)
    RESTE		: SEQ_TYPE	:= LIST( COMPLTN_UNIT );
    TW		: TREE;
    UNITE		: TREE;
    DECL		: TREE;

    procedure	PARCOURIR	( DECL :TREE );

    procedure	PARCOURIR_LISTE	( DECL_S :TREE )
    is
      ITEMS		: SEQ_TYPE;
      ITEM		: TREE;
    begin
      if DECL_S.PT /= P or else DECL_S.PG = 0 then
	return;
      end if;
      ITEMS := LIST( DECL_S );
      while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ITEM.TY = DN_PACKAGE_DECL or else ITEM.TY = DN_GENERIC_DECL then
	  PARCOURIR( ITEM );
	end if;
      end loop;
    end	PARCOURIR_LISTE;

    procedure	PARCOURIR	( DECL :TREE )
    is
      NOM		: constant TREE	:= D( AS_SOURCE_NAME, DECL );
      SPEC		: TREE;
      CORPS		: TREE;
    begin
      if DECL.TY = DN_PACKAGE_DECL then
	if NOM.TY /= DN_PACKAGE_ID then
	  return;
	end if;
	CORPS := D( XD_BODY, NOM );
	if D( SM_UNIT_DESC, NOM ).TY = DN_INSTANTIATION and then CORPS.PT = P and then CORPS.TY = DN_PACKAGE_BODY then
	  NOTER_GENERIQUES_INTERNES( UNITE, CORPS, REMISE => TRUE );
	end if;
	SPEC := D( SM_SPEC, NOM );
      else
	SPEC := D( AS_HEADER, DECL );
      end if;
      if SPEC.PT = P and then SPEC.TY = DN_PACKAGE_SPEC then
	PARCOURIR_LISTE( D( AS_DECL_S1, SPEC ) );
	PARCOURIR_LISTE( D( AS_DECL_S2, SPEC ) );
      end if;
    end	PARCOURIR;

  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, TW );
      UNITE := D( TW_COMP_UNIT, TW );
      if UNITE /= COMPLTN_UNIT and then DI( XD_NBR_PAGES, UNITE ) > 0 then
	DECL := D( AS_ALL_DECL, UNITE );
	if DECL.TY = DN_PACKAGE_DECL or else DECL.TY = DN_GENERIC_DECL then
	  PARCOURIR( DECL );
	end if;
      end if;
    end loop;

  end	NOTER_INSTANCES_LUES;
	--=================--
```

Le parcours descend dans la spécification d'une instance elle-même : la copie d'une instance interne y a
gardé son corps quand la règle du bloc 1 s'applique.

## S1, bloc 4 — `idl-sem_phase.adb` : déclaration et appel

**Ancre** (dans la spécification de `GEN_SUBS`) :

```ada
    procedure NOTER_CORPS_CHARGES;									--| LOT 68 : CORPS GENERIQUES CHARGES PAR LIB_PHASE
```

**À insérer après** :

```ada
    procedure NOTER_INSTANCES_LUES	( COMPLTN_UNIT :TREE );					--| LOT S1 : INSTANCES DES SPECIFICATIONS LUES
```

**Ancre** (dans `COMPILE_COMPILATION_UNIT`) :

```ada
    FIX_WITH.FIX_WITH_CLAUSES( COMPILATION_UNIT );
```

**À insérer après** :

```ada
    GEN_SUBS.NOTER_INSTANCES_LUES( COMPILATION_UNIT );						--| LOT S1
```

---

# Lot S2

Un seul fichier : `sem_phase/idl-sem_phase-gen_subs.adb`.

## Pourquoi

`RECOPIER_INSTANCE` (lot 90) refait le corps d'une instance de spécification générique à partir de la table
de l'instance d'origine, qu'elle cherche dans `INSTANCES`. Pour une spécification lue en bibliothèque, cette
table n'existe plus et la procédure sortait sans rien faire. Avec S1, le corps de l'instance d'origine est
là : il est recopié par la copie en cours, comme un texte propre.

## S2, bloc 1 — la liste des spécifications lues

**Ancre** :

```ada
  CONTROLE_COPIES		: constant BOOLEAN	:= FALSE;
```

**À insérer avant** :

```ada
  UNITES_LUES			: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LOT S2 : SPECIFICATIONS LUES EN BIBLIOTHEQUE (NOTER_INSTANCES_LUES)

```

**À remplacer**, à la fin de `NOTER_INSTANCES_LUES` :

```ada
	if DECL.TY = DN_PACKAGE_DECL or else DECL.TY = DN_GENERIC_DECL then
	  PARCOURIR( DECL );
	end if;
```

**Par** :

```ada
	if DECL.TY = DN_PACKAGE_DECL or else DECL.TY = DN_GENERIC_DECL then
	  UNITES_LUES := APPEND( UNITES_LUES, UNITE );						--| LOT S2
	  PARCOURIR( DECL );
	end if;
```

## S2, bloc 2 — `RECOPIER_CORPS_LU`, à insérer juste avant `RECOPIER_INSTANCE`

**Ancre** (inchangée, la procédure vient avant) :

```ada
			--==================--
	procedure		RECOPIER_INSTANCE	( ANCIEN, NOUVEAU :TREE;
```

**À insérer** :

```ada
			-----------------
	procedure		RECOPIER_CORPS_LU	( ANCIEN, NOUVEAU :TREE;
						  NODE_HASH	  :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
--|	LOT S2 : L'INSTANCE ANCIEN, DECLAREE DANS UNE SPECIFICATION GENERIQUE, VIENT D'UNE UNITE LUE EN BIBLIOTHEQUE : SA
--|	TABLE (INSTANCES) N'EXISTE PLUS, MAIS SON CORPS D'INSTANCE A ETE ECRIT AVEC LA SPECIFICATION (WRITE_LIB,
--|	INSTANCE_MODELE).  CE CORPS EST RECOPIE POUR NOUVEAU PAR LA COPIE EN COURS, COMME UN TEXTE PROPRE : SES NOEUDS (LE
--|	SOUS-ARBRE DU CORPS DANS LES PAGES DE L'UNITE) SONT RECOPIES A NEUF ; LA SPECIFICATION DE L'INSTANCE ET LES FORMELS
--|	DU GENERIQUE ENGLOBANT ONT DEJA LEUR IMAGE DANS LA TABLE.  LA TABLE EST GARDEE POUR NOUVEAU : LES GENERIQUES QUE
--|	L'INSTANCE DECLARE Y TROUVENT LE CHEMIN DE LEUR FICHE (CHERCHER_FICHE, NOTER_INSTANCES_LUES)
    CORPS		: TREE		:= D( XD_BODY, ANCIEN );
    RESTE		: SEQ_TYPE	:= UNITES_LUES;
    UNITE		: TREE		:= TREE_VOID;
    U		: TREE;
    SAUVE		: constant NODE_HASH_TYPE	:= NODE_HASH;
    CELLULE		: ACCES_HASH;
  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, U );
      if INTEGER( CORPS.PG ) >= INTEGER( U.PG ) and then INTEGER( CORPS.PG ) < INTEGER( U.PG ) + DI( XD_NBR_PAGES, U ) then
	UNITE := U;
	exit;
      end if;
    end loop;
    if UNITE = TREE_VOID then
      return;
    end if;
    NODE_HASH.COPIE_CORPS := TRUE;
    NODE_HASH.AST_DEB	  := CLE( CORPS );
    NODE_HASH.AST_FIN	  := FIN_DU_SOUS_ARBRE( UNITE, CORPS );
    NODE_HASH.SEM_DEB	  := MARQUE_ALLOCATION;
    NODE_HASH.SEM_FIN	  := MARQUE_ALLOCATION - 1;
    NODE_HASH.AUTRES	  := null;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := SAUVE.COPIE_CORPS;
    NODE_HASH.AST_DEB	  := SAUVE.AST_DEB;
    NODE_HASH.AST_FIN	  := SAUVE.AST_FIN;
    NODE_HASH.SEM_DEB	  := SAUVE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := SAUVE.SEM_FIN;
    NODE_HASH.AUTRES	  := SAUVE.AUTRES;

    D( XD_BODY, NOUVEAU, CORPS );
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, NOUVEAU ) );
    CELLULE := new CELLULE_HASH;
    CELLULE.T := NODE_HASH;
    INSTANCES := new INSTANCE_COPIEE'( NOUVEAU, CELLULE, INSTANCES );

  end	RECOPIER_CORPS_LU;
	-----------------
```

L'unité qui contient le corps est retrouvée par ses pages : `FIN_DU_SOUS_ARBRE` en a besoin. Les quatre
dernières instructions sont celles de `FAIRE_COPIE`.

## S2, bloc 3 — dans `RECOPIER_INSTANCE`

**À remplacer** :

```ada
    if INST = null then
      return;
    end if;
    TABLE := INST.HASH;
```

**Par** :

```ada
    if INST = null then
      RECOPIER_CORPS_LU( ANCIEN, NOUVEAU, NODE_HASH, H );						--| LOT S2 : INSTANCE LUE EN BIBLIOTHEQUE
      return;
    end if;
    TABLE := INST.HASH;
```

---

# Effet sur la bibliothèque

- Le format ne change pas. Les `.DCL` des spécifications concernées grossissent du corps copié ; sur le
  témoin : 2 560 → 7 168 octets (instance unité de bibliothèque), 5 632 → 13 824 (deux instances),
  4 608 → 8 704 (spécification générique).
- La dépendance existait déjà au catalogue : une spécification qui déclare une instance dépend du `.BDY` du
  générique instancié.
- **Les bibliothèques déjà compilées gardent l'ancien contenu** : une spécification à instance est à
  recompiler pour que ses génériques soient instanciables ailleurs.

# Témoin

`instspec1` en cinq fichiers, à compiler dans l'ordre `_0`, `_1`, `_2`, `_3`, puis `instspec1.ada` (REPORT) :
instance unité de bibliothèque ; instances dans la spécification d'un paquetage, dont une dans un paquetage
interne ; spécification générique à instance interne, après un type incomplet complété dans le corps, et
dont le corps compilé à part instancie les génériques de cette instance ; deux instances de ce générique.
Avant : quatre `CORPS DU GENERIQUE … NON DISPONIBLE POUR L'INSTANCIER`. Après : `INSTSPEC1 PASSED`.
