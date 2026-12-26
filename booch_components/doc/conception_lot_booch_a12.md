# Lot Booch A12 — agrégat qui lit l'objet de sa destination : composant, élément, objet désigné

*12 décembre 2026. Base : dépôt à `d0b5e09` plus le lot A17 (fichiers différents, ordre indifférent).
Livré : `lot_A12.patch`, `lot_A12_blocs.md`, témoin `agrdst1.ada`.*

## Le défaut

LRM 5.2 : l'expression est évaluée, puis la valeur de la variable est remplacée. TLALOC écrit un agrégat
directement à l'adresse de la destination, composant après composant ; s'il lit cette destination, il
relit des composants déjà remplacés.

```ada
X.Q := (X.Q.B, X.Q.A);                                  -- attendu (5, 4) ; rendait (5, 5)
T (2).A := (T (2).A (3), T (2).A (2), T (2).A (1));     -- attendu 3 2 1 ; rendait 3 2 3
```

Déjà traité pour une variable entière (lots 50, 88) et pour une tranche (tasking E5, lot Booch A14) :
agrégat construit dans un temporaire de la co-pile, puis copié. Manquaient le **composant**, l'**élément
de tableau** et l'**objet désigné**. Résultat faux, sans message.

## La correction

Dans `CODE_ASSIGN` (`src/expander/expander-instructions.adb`), cinq endroits font la même chose —
adresse de la destination sur la pile, puis `EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, <type> )` : deux dans
la branche `DN_ALL`, deux dans `DN_SELECTED`, un dans `DN_INDEXED`. Une procédure locale,
`AGREGAT_A_L_ADRESSE( TYP )`, les remplace.

Si `LIT_LA_DESTINATION( SRC_EXP, DST_NAME )` (test du lot A10 : l'agrégat nomme l'objet racine de la
destination) et si la longueur est connue : ranger l'adresse (`__TCD<n>`), réserver un temporaire
(`CO_VAR`, `__TCS<n>`), y construire l'agrégat, copier (`BLKMOV`). Sinon `CODE_AGGREGATE` comme avant —
le code émis ne change que pour les agrégats qui nomment leur destination.

| Type de la destination | Longueur |
|---|---|
| article de taille statique | `<type>.size` |
| article dynamique sans discriminant (option B) | `__TAILLE`, lu dans l'objet |
| tableau contraint nommé | `SIZ__` du bloc info, en octets |

Pour l'article dynamique, le temporaire part d'une copie de l'objet, pour que ses descripteurs à
décalages relatifs soient valides avant l'écriture de l'agrégat.

Les branches `RECORD_CONTROLE` (`COPIE_RECORD_CONTROLEE`) et « composant dynamique » (descripteur, lot
A10) ne changent pas : elles étaient justes.

## Le compilateur est touché

Le test est prudent. Cinq affectations du compilateur passent par le temporaire : deux dans
`EXPANDER.TACHES`, une dans `IDL.IDL_MAN`, deux dans `IDL.PAGE_MAN`. Point fixe en trois générations.

## Ce qui reste — A12b

Article à discriminant dont un composant dépend du discriminant, objet mutable :

```ada
type BOITE (D : PETIT := 3) is record V : VEC (1 .. D); end record;
B := (3, (B.V (3), B.V (2), B.V (1)));          -- rend encore 3 2 3
```

De même pour `R.B := …`, `T (2) := …`, `P.all := …` quand le type est `BOITE`. La longueur d'un tel objet
peut changer avec l'affectation ; `__TAILLE` donne celle de la valeur présente. Un temporaire trop court
serait pire qu'un résultat faux : il faut la taille maximale du type. Réductions : `a12_w5_reste.ada`
(3 lignes sur 7), `a12_w7_reste.ada`.

Défaut distinct, antérieur, vu dans `a12_w7_reste.ada` : `T (2) := (2, (…))`, qui raccourcit un élément
mutable d'un tableau, lève `CONSTRAINT_ERROR` ; l'allongement passe. Non étudié.

## Validation

- Réductions : `a12_w3.ada` 15 lignes sur 15 comme GNAT (10 étaient fausses), `a12_w4.ada` 17 sur 17.
- Témoin `agrdst1` : `PASSED` sous GNAT 14.2 ; `FAILED` avant (26 contrôles) ; `PASSED` après.
- Point fixe : `Te2 = Te3`.
- ACVC : série C hors tasking et série B, aucun verdict changé. Série tasking non rejouée, alors que
  deux affectations d'`EXPANDER.TACHES` changent de code : à rejouer sur la machine de référence.
- Les 15 témoins (13 anciens, `trdyn1`, `agrdst1`) : `PASSED`. Booch 1 002 / 1 002. B03 et B04 : voir
  `claude/campagne_booch_m0_m1.md`.
