# Lot A5 — type incomplet d'un générique complété dans le corps

Base : dépôt à `830d7d6` plus le lot A3. Un seul fichier touché : `src/sem_phase/idl-sem_phase-gen_subs.adb`.
Le même changement est dans `lot_A5.patch` (indépendant du lot A3 : il s'applique aussi sur `830d7d6` seul).

## Pourquoi

```ada
generic
	type ITEM is private;
package PILES is
	type PILE is limited private;
private
	type NOEUD;				-- incomplet
	type PILE is access NOEUD;
end PILES;
package body PILES is
	type NOEUD is record ... end record;	-- complet, dans le corps (LRM 3.8.1 (3))
```

À l'instanciation, la spécification et le corps sont copiés en deux temps.

- **Spécification** : `REPLACE_SOURCE_NAME` (`newsnam`) copie le type incomplet et vide son lien vers le
  type complet (`XD_FULL_TYPE_SPEC`) ; il compte le refaire en rencontrant la déclaration complète.
- **Corps** : la déclaration complète est un nœud propre au corps, recopié tel quel par le chemin de copie
  forcée de `SUBSTITUTE`, qui ne passe pas par `newsnam`. Le lien n'est donc jamais refait.

L'expanseur trouve alors un type désigné vide (`new NOEUD`, `P.all`) : `FUNCTION D : PAS D ATTRIBUT
XD_SOURCE_NAME DANS [DN_VOID]`, `PROGRAM_ERROR` dans `SUBTYPE_ALLOCATOR`. Le message est perdu par le binaire
TLALOC (tampon non vidé) ; T1 le donne.

## Bloc 1 — procédure à insérer juste après `COMPLETER_DERIVE_DE_FORMEL`

**Ancre** (inchangée) :

```ada
  end	COMPLETER_DERIVE_DE_FORMEL;
	--------------------------
```

**À insérer après** :

```ada



			-----------------------
	procedure		RACCORDER_TYPE_INCOMPLET	( TYPE_DECL :TREE )
  is			-----------------------
		--| TYPE INCOMPLET DE LA PARTIE PRIVEE D'UN PAQUETAGE GENERIQUE, COMPLETE DANS LE CORPS
		--| (LRM 3.8.1 (3)).  LA COPIE DE LA SPECIFICATION A LAISSE LE TYPE INCOMPLET SANS TYPE
		--| COMPLET (NEWSNAM : LE LIEN EST REFAIT PAR LA DECLARATION COMPLETE).  DANS LA COPIE
		--| D'UN CORPS, LA DECLARATION COMPLETE EST UN NOEUD PROPRE, RECOPIE TEL QUEL SANS PASSER
		--| PAR NEWSNAM : LE LIEN EST REFAIT ICI, DU TYPE INCOMPLET COPIE AU TYPE COMPLET COPIE
    NOM		: constant TREE	:= D( AS_SOURCE_NAME, TYPE_DECL );
    PREMIER	: TREE;
    INCOMPLET	: TREE;

  begin
    if  NOM.PT /= P  or else  NOM.TY /= DN_TYPE_ID  then
      return;
    end if;
    PREMIER := D( SM_FIRST, NOM );
    if  PREMIER = NOM  or else  PREMIER.PT /= P  or else  PREMIER.TY /= DN_TYPE_ID  then
      return;
    end if;
    INCOMPLET := D( SM_TYPE_SPEC, PREMIER );
    if  INCOMPLET.PT = P  and then  INCOMPLET.TY = DN_INCOMPLETE
      and then  D( XD_FULL_TYPE_SPEC, INCOMPLET ) = TREE_VOID
    then
      D( XD_FULL_TYPE_SPEC, INCOMPLET, D( SM_TYPE_SPEC, NOM ) );
    end if;
  end	RACCORDER_TYPE_INCOMPLET;
	-----------------------
```

`NOM` est le nom copié de la déclaration complète ; son `SM_FIRST`, déjà traduit par la copie, est le nom
copié du type incomplet de la spécification d'instance. Si le type incomplet est dans le corps lui-même,
son lien a été recopié avec lui et n'est pas vide : la procédure ne fait rien.

## Bloc 2 — dans `SUBSTITUTE`, chemin de copie forcée

**À remplacer** :

```ada
      if  NODE.TY = DN_TYPE_DECL  then									--| LOT 94 : TYPE D IS NEW FORM
	COMPLETER_DERIVE_DE_FORMEL( NODE );
      end if;
      return;
```

**Par** :

```ada
      if  NODE.TY = DN_TYPE_DECL  then									--| LOT 94 : TYPE D IS NEW FORM
	COMPLETER_DERIVE_DE_FORMEL( NODE );
	RACCORDER_TYPE_INCOMPLET( NODE );							--| LRM 3.8.1 (3) : INCOMPLET DE LA SPECIFICATION
      end if;
      return;
```

## Témoin

`incgen1_0.ada` (spécification générique de bibliothèque), `incgen1_1.ada` (son corps), `incgen1.ada`
(REPORT) : deux instances du générique de bibliothèque, un générique local de même forme, exceptions
comprises. Avant : `PROGRAM_ERROR` à la compilation de `incgen1.ada`. Après : `INCGEN1 PASSED`.
Le témoin lit un composant par un paramètre accès nul : il lui faut aussi le lot A7.
