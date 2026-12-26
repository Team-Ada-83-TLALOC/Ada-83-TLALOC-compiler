# Lot A22 — `STORAGE_ERROR` pour un objet de 256 Mio ou plus, au lieu d'une taille tronquée

Base : dépôt à `11d1f99` **plus le lot A21**. Quatorze fichiers de `src/expander`, tous dans l'expanseur ; ni
LLIR ni `TARGET_CODE` ne changent. Le même changement est dans `lot_A22.patch`. Témoin : `taille1.ada`.

## Pourquoi

Trouvé en validant A21. La taille en bits d'un type tableau est rangée dans une cellule de 32 bits
(`VAR SIZ__, D`, en tête du bloc d'information, avec `COMP_SIZ`, `FST` et `LST`, eux aussi sur 32 bits). Le
produit est calculé sur 64 bits, puis tronqué au rangement, sans contrôle. Au-delà de 2³¹ bits (256 Mio) :

| Objet | Avant le lot |
|---|---|
| 1 000 000 × 1 Kio (1 Go) | `STORAGE_ERROR` à tort (taille tronquée négative) |
| 2 100 000 × 1 Kio (2,1 Go) | bloc de 2,9 Mo : l'écriture de l'objet **écrase son voisin sans aucun signal** |
| 17 ou 20 millions × 1 Kio | « alloué », puis arrêt brutal à l'écriture |
| `new STRING (1 .. 2 100 000 000)` | taille tronquée dans l'en-tête du bloc |

Décision du 13 décembre : privilégier la sûreté. La limite reste 256 Mio par objet, et `STORAGE_ERROR` est levée
au-delà (LRM 11.1). Les tailles restent sur 32 bits.

## Ce que fait le lot

Une procédure de `UTILS` (appelée `CODI.CONTROLE_TAILLE`) contrôle la taille au sommet de pile juste avant son
rangement sur 32 bits. Sont valides `-1` (marque d'un type non contraint) et `0 .. 2³¹ − 1` bits (`2²⁸ − 1` octets
pour `__TAILLE`). Pour une taille hors de là, deux traitements, selon ce qui est élaboré :

- **une valeur ou un objet** (agrégat, résultat de fonction, concaténation, conversion, tranche, littéral, `new`,
  composant dynamique, article dynamique) : `STORAGE_ERROR` immédiate (LRM 11.1) ;

  ```
  DUP
  LI   2147483647          ; ou 268435455 octets pour __TAILLE
  CGT
  BT   STANDARD.se_raise_  ; trampoline STORAGE_ERROR du lot A20
  DUP
  LI   -1
  CLT                      ; negative autre que -1 : derivee d'une sentinelle
  BT   STANDARD.se_raise_
  ```

- **un type ou un sous-type** (les patrons) : aucune exception. Déclarer `subtype S is STRING (1 .. INTEGER'LAST)`
  est légal et n'alloue rien (LRM 3.3.2 ; ACVC C36301A et C36301B le font). La taille est remplacée par une
  sentinelle, −2³¹ :

  ```
  DUP
  LI   2147483647
  CGT
  BT   __TZ0H
  DUP
  LI   -1
  CLT
  BF   __TZ0B
  __TZ0H:
  DROP
  LI   -2147483648        ; sentinelle
  __TZ0B:
  ```

  Un objet de ce sous-type ne peut pas être créé : sur la co-pile, `CO_VAR` refuse la taille (lot A21) ; sur le
  tas, `HEAP_ALLOC` la refuse (lot A20) ; une valeur calculée à partir d'elle est négative et tombe sous le
  contrôle de valeur. Dans les trois cas : `STORAGE_ERROR`.

Les étiquettes `__TZn` ont leur propre compteur, remis à zéro par unité comme `INT_LABEL`, sans y prendre : la
numérotation des sous-programmes de `STANDARD` est figée (`ATTRIBUTS` appelle `STANDARD. ,INTEGER_IMAGE_L4` en
dur) et les types de `STANDARD` passent par ce contrôle. Un premier essai avec `NEW_LABEL` avait décalé cette
numérotation : la deuxième génération du compilateur ne s'assemblait plus.

Il y a 35 appels :

- les 32 rangements de `SIZ__` (`SD …, SIZ__` ou `….SIZ__`) : 17 patrons, 15 valeurs ;
- `__ASIZ`, taille d'un tableau non contraint alloué par `new` (recopiée dans l'en-tête du bloc) ;
- `DESC_SIZ`, taille totale d'un composant dynamique dans son descripteur (les tailles partielles, rangées avant,
  lui sont inférieures) ;
- `__TAILLE`, taille d'un article dynamique, en octets.

Le contrôle a lieu à l'élaboration, pas à chaque accès. Coût : 8 instructions LLIR par élaboration. TLALOC grossit
d'environ 0,9 Mo (14 366 328 octets), parce que ses propres agrégats, concaténations et types passent par le
contrôle.

## Témoin `taille1.ada`

1. Un objet local de 250 Mo est utilisable (premier, 5 000ᵉ et dernier éléments).
2. Un objet local de 2,1 Go, déclaré avant un voisin, puis un allocateur de 2,1 Go entouré de deux autres
   objets alloués : `STORAGE_ERROR`, ou un objet entier et des voisins intacts. Jamais un bloc tronqué.
3. `subtype ENORME is STRING (1 .. INTEGER'LAST)` s'élabore sans exception et garde ses attributs ; un objet de
   ce sous-type lève `STORAGE_ERROR` ou est entier.

GNAT (`-fstack-check`) : `PASSED`. TLALOC avant le lot : `FAILED`, voisin écrasé. Avec le lot : `PASSED`, les trois
grands objets refusés par `STORAGE_ERROR`.

## Bloc 1 — `src/expander/expander.adb`, spécification de `UTILS`

**1.1 — ancre** (ligne 40) :

```ada
    TROU_COUNT			: NATURAL		:= 0;						--| trous traverses dans l'unite courante

    procedure TROU ( SITE :STRING; NOEUD :TREE := TREE_VOID );
```

**Bloc à insérer** (après l'ancre) :

```ada

    TAILLE_MAX_BITS		: constant		:= 2 ** 31 - 1;					--| lot Booch A22 : tailles rangees sur 32 bits ;
    TAILLE_MAX_OCTETS		: constant		:= TAILLE_MAX_BITS / 8;				--| objet de 256 Mio ou plus : STORAGE_ERROR
    TAILLE_SENTINELLE		: constant		:= -2 ** 31;					--| taille d'un TYPE trop grand : toute allocation la refuse
    procedure CONTROLE_TAILLE ( EN_BITS :BOOLEAN := TRUE; PATRON :BOOLEAN := FALSE );				--| taille au sommet, gardee ; -1 (non contraint) passe
```

## Bloc 2 — `src/expander/expander-utils.adb` : compteur d'étiquettes, remise à zéro par unité, corps de `CONTROLE_TAILLE`

**2.1 — ancre** (ligne 13) :

```ada
is					-----

  INT_LABEL	: LABEL_TYPE	:= 1;
```

**Bloc à insérer** (après l'ancre) :

```ada
  NUM_TAILLE	: NATURAL		:= 0;									--| lot Booch A22 : etiquettes __TZn de CONTROLE_TAILLE, hors de INT_LABEL
```

**2.2 — ancre** (ligne 174) :

```ada
    NOM_UNITE( 1 .. NOM_UNITE_LEN ) := FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 );
    SET_OUTPUT ( FS );										-- CODAGE SUR SORTIE STANDARD
    INT_LABEL := 1;
```

**Bloc à insérer** (après l'ancre) :

```ada
    NUM_TAILLE := 0;										--| lot Booch A22
```

**2.3 — ancre** (ligne 2727) :

```ada
	------------------


```

**Bloc à insérer** (après l'ancre) :

```ada
				---------------
  procedure			CONTROLE_TAILLE		( EN_BITS :BOOLEAN := TRUE; PATRON :BOOLEAN := FALSE )
  is				---------------
	--| Lot Booch A22. Les tailles (SIZ__ des blocs d'information, DESC_SIZ, __ASIZ : bits ; __TAILLE : octets)
	--| sont rangees sur 32 bits. Valide : -1 (marque d'un type non contraint) et 0 .. TAILLE_MAX. Une taille
	--| hors de la (trop grande, ou negative parce qu'elle derive d'une sentinelle) :
	--|  - valeur ou objet (PATRON = FALSE) : STORAGE_ERROR (LRM 11.1) ;
	--|  - type ou sous-type (PATRON = TRUE) : rien n'est alloue (LRM 3.3.2), on range TAILLE_SENTINELLE, que
	--|    CO_VAR et HEAP_ALLOC refuseront (lots A20, A21) si un objet de ce type est cree.
	--| La valeur au sommet de pile est gardee (ou remplacee par la sentinelle).
	--| Les etiquettes ne prennent pas sur INT_LABEL : la numerotation des sous-programmes de STANDARD est
	--| figee (appel STANDARD. ,INTEGER_IMAGE_L4 dans ATTRIBUTS) et un type de STANDARD passe ici.
  begin
    PUT_LINE( tab & "DUP" );
    if  EN_BITS  then
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_MAX_BITS ) );
    else
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_MAX_OCTETS ) );
    end if;
    PUT_LINE( tab & "CGT" );
    if  not PATRON  then
      PUT_LINE( tab & "BT" & tab & "STANDARD.se_raise_" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "-1" );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.se_raise_" );
    else
      declare
        IMG	:constant STRING	:= NATURAL'IMAGE( NUM_TAILLE );
        HORS	:constant STRING	:= "__TZ" & IMG( 2 .. IMG'LAST ) & 'H';
        BON	:constant STRING	:= "__TZ" & IMG( 2 .. IMG'LAST ) & 'B';
      begin
        NUM_TAILLE := NUM_TAILLE + 1;
        PUT_LINE( tab & "BT" & tab & HORS );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & "-1" );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BF" & tab & BON );
        PUT_LINE( HORS & ':' );
        PUT_LINE( tab & "DROP" );
        PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( TAILLE_SENTINELLE ) );
        PUT_LINE( BON & ':' );
      end;
    end if;
  end	CONTROLE_TAILLE;
	---------------


```

## Bloc 3 — les 35 appels

Chaque fois, **insérer avant la ligne d'ancre**, à la même indentation, l'appel indiqué par la colonne « Mode » :

```ada
CODI.CONTROLE_TAILLE;										--| lot Booch A22		-- valeur
CODI.CONTROLE_TAILLE( PATRON => TRUE );							--| lot Booch A22		-- patron
CODI.CONTROLE_TAILLE( EN_BITS => FALSE );							--| lot Booch A22		-- octets
```

Les numéros de ligne sont ceux du source de base (`11d1f99` plus A21).

| Fichier (`src/expander/`) | Ligne | Mode | Ancre |
|---|---:|---|---|
| expander-declarations-types_decls.adb | 115 | **patron** | `PUT_LINE( tab & "SD"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );` |
| expander-declarations-types_decls.adb | 299 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
| expander-declarations-types_decls.adb | 478 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron` |
| expander-declarations-types_decls.adb | 592 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
| expander-declarations-types_decls.adb | 733 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille de patron` |
| expander-declarations-types_decls.adb | 869 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- SIZ=-1 UNCONSTRAINED` |
| expander-declarations-types_decls.adb | 1523 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille de patron` |
| expander-declarations-types_decls.adb | 2805 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille du patron` |
| expander-declarations-types_decls.adb | 3069 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
| expander-declarations-types_decls.adb | 3225 | **patron** | `PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );							-- Taille de patron` |
| expander-declarations-types_decls.adb | 3603 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
| expander-declarations-types_decls.adb | 3655 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron` |
| expander-declarations-types_decls.adb | 3735 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron` |
| expander-declarations-types_decls.adb | 3785 | **patron** | `PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );` |
| expander-declarations.adb | 917 | valeur | `PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & ".SIZ__" );` |
| expander-declarations.adb | 3696 | valeur | `DANS_OBJET( COMP_ID, CODI.DESC_SIZ );` |
| expander-declarations.adb | 3859 | octets | `PUT( tab & "SID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );` (`__TAILLE`) |
| expander-declarations.adb | 4189 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
| expander-expressions-agregats-code_array_aggregate_operand.adb | 554 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & INFO & ".SIZ__" );` |
| expander-expressions-agregats-code_array_aggregate_operand.adb | 789 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-agregats-code_array_aggregate_operand.adb | 805 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-agregats.adb | 1426 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & ".SIZ__" );` |
| expander-expressions-allocateurs.adb | 299 | valeur | `PUT_LINE( tab & "SD" & tab & LVL & ", __ASIZ" & N );						-- SIZ (bits)` |
| expander-expressions-appels.adb | 559 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info.SIZ__" );` |
| expander-expressions-composites.adb | 445 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-composites.adb | 461 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-composites.adb | 596 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-composites.adb | 642 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-composites.adb | 779 | valeur | `PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions-conversions.adb | 942 | valeur | `PUT_LINE( tab & "SD  " & LVL_STR & ", " & ANON & "_info.SIZ__" );` |
| expander-expressions.adb | 1653 | valeur | `PUT_LINE( tab & "SD" & tab & IMAGE( CODI.CUR_LEVEL )  & ", SIZ__" );` |
| expander-expressions.adb | 2587 | valeur | `PUT_LINE( tab & "SD" & tab & LVL & ", " & INFO & ".SIZ__" );` |
| expander-instructions.adb | 3110 | valeur | `PUT_LINE( tab & "SD" & tab & LVL & ", " & B & ".SIZ__" );` |
| expander-represented_items.adb | 489 | **patron** | `PUT_LINE( tab & "SD" & CODI.tab & LVL_STR & ", SIZ__" );` |
| expander-taches.adb | 674 | **patron** | `PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );` |
