# Lot A3 — instance faite dans un corps générique de bibliothèque

Base : dépôt à `830d7d6`. Un seul fichier touché : `src/ada_comp/idl-write_lib.adb`, dans `WRITE_UNIT`.
Le même changement est dans `lot_A3.patch`.

## Pourquoi

Une instanciation écrite dans un corps générique est un modèle. À la compilation de ce corps, le frontal
copie le corps du générique instancié et l'accroche au nom de l'instance par `XD_BODY`. Quand le corps
englobant est instancié, cette copie est recopiée avec lui (ce sont des nœuds propres au corps).

Mais `WRITE_LIB` efface `XD_BODY` de tout nom de sous-programme ou de paquetage avant d'écrire l'unité :
pour un nom ordinaire, c'est un lien vers une autre unité. Pour une instance modèle, il efface le seul
accès au corps copié, qui n'est donc pas écrit dans le `.BDY`. Une instance faite depuis une autre
compilation recopie alors le corps englobant sans le corps de l'instance interne : spécification seule,
d'où le symbole d'élaboration introuvable à l'assemblage.

La correction garde `XD_BODY` d'une instance modèle. Rien ne change à la lecture : les nœuds du corps
copié sont dans les pages du `.BDY`, donc propres au corps chargé, et `SUBSTITUTE` les recopie comme
dans une compilation unique.

## Bloc 1 — fonction à insérer dans `WRITE_UNIT`, juste avant `RECOPIE_POUR_COMPACTION`

**Ancre** (inchangée, la fonction vient avant) :

```ada
				-----------------------
    function			RECOPIE_POUR_COMPACTION	( T : TREE ) return TREE
```

**À insérer** :

```ada
				---------------
    function			INSTANCE_MODELE		( T : TREE ) return BOOLEAN
				---------------
    is
--|	UNE INSTANCIATION FAITE DANS UN CORPS GENERIQUE EST UN MODELE : SON CORPS D'INSTANCE (XD_BODY, COPIE DU CORPS DU
--|	GENERIQUE INSTANCIE) EST RECOPIE AVEC LE CORPS ENGLOBANT A CHAQUE INSTANCIATION DE CELUI-CI.  IL DOIT DONC ETRE
--|	ECRIT DANS LE .BDY, SINON L'INSTANCE FAITE DEPUIS UNE AUTRE COMPILATION N'A QUE LA SPECIFICATION DE L'INSTANCE
--|	INTERNE.  ON LE RECONNAIT A SES REGIONS ENGLOBANTES : L'UNE EST UN GENERIQUE.  UNITE CORPS SEULEMENT
      UNITE		: constant TREE	:= D( AS_ALL_DECL, COMP_UNIT_ARG );
      REGION		: TREE;
    begin
      if  UNITE.TY /= DN_SUBPROGRAM_BODY  and then  UNITE.TY /= DN_PACKAGE_BODY  and then  UNITE.TY /= DN_SUBUNIT  then
        return FALSE;
      end if;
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
      return FALSE;

    end	INSTANCE_MODELE;
	---------------
```

`XD_REGION` d'un nom est le nom de la région qui le déclare (`MAKE_DEF_FOR_ID`). En remontant, on passe
par les sous-programmes et paquetages englobants ; si l'un est un `DN_GENERIC_ID`, l'instance est dans un
générique. Le test sur l'unité limite le changement aux corps : une instance dans une **spécification**
générique reste comme avant (voir « Reste »).

## Bloc 2 — dans `RECOPIE_POUR_COMPACTION`, cas `CLASS_NON_TASK_NAME | DN_TASK_SPEC`

**À remplacer** :

```ada
	    D( XD_STUB, T, TREE_VOID );
	    D( XD_BODY, T, TREE_VOID );
```

**Par** :

```ada
	    D( XD_STUB, T, TREE_VOID );
	    if  not INSTANCE_MODELE( T )  then							--| LE CORPS COPIE D'UNE INSTANCE FAITE DANS UN
	      D( XD_BODY, T, TREE_VOID );								--| CORPS GENERIQUE S'ECRIT AVEC CE CORPS
	    end if;
```

## Effet sur la bibliothèque

- Le format ne change pas. Un `.BDY` de corps générique qui instancie grossit du corps copié.
- Les `.BDY` et `.DCL` du runtime reconstruits sont identiques, octet pour octet, à ceux du dépôt.
- La dépendance existait déjà au catalogue : le corps englobant dépend du `.BDY` du générique qu'il
  instancie. Changer le corps interne fait recompiler toute la chaîne par `MAKE` (essayé sur trois niveaux).
- **Les bibliothèques déjà compilées gardent l'ancien contenu** : un corps générique qui instancie doit être
  recompilé avec le compilateur corrigé pour que ses instances aient leur corps.

## Témoin

`genmodbib1` en quatre fichiers, à compiler dans l'ordre `_0`, `_1`, `_2`, puis `genmodbib1.ada` (REPORT) :
chaîne de trois génériques de bibliothèque, instance de fonction, instance dans un sous-programme du corps,
générique déclaré dans un paquetage de bibliothèque. Avant : `TROU CODE_SUBPROG_ENTRY_DECL : instance sans
corps copie`. Après : `GENMODBIB1 PASSED`.

## Reste

Instance dans la **spécification** d'un générique de bibliothèque (`reduits/gspec.ada`, `ms.ada`) : même
symptôme qu'avant le lot. La table de l'instance d'origine (`INSTANCES`, lot 90) n'existe que dans la
compilation qui l'a faite ; il faut un autre chemin pour le corps lu en bibliothèque.
