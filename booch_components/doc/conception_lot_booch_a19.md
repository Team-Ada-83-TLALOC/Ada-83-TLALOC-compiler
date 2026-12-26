# Lot Booch A19 — valeurs initiales des éléments d'un composant tableau qui dépend d'un discriminant

*12 décembre 2026. Base : dépôt à `d0de4bc` (A18 et A12b commités). Livré : `lot_A19.patch`,
`lot_A19_blocs.md`, témoin `initdyn1.ada`.*

## Le défaut

Trouvé par B05, sur `Copy` d'un graphe borné : copie incomplète (11 sommets sur 12, puis 7), sans
exception. `Copy` déclare une table locale `Vertices_Visited : Vertex_Map.Map (From_The_Graph.Total_Vertices)`,
dont le type est

```ada
type Node is record The_State : State := Empty; The_Domain : Domain; The_Range : Ranges; end record;
type Items is array (Positive range <>) of Node;
type Map (The_Size : Positive) is record The_Items : Items (1 .. The_Size); The_Count : Natural := 0; end record;
```

LRM 3.2.1, 3.7 : chaque `The_Items (I).The_State` vaut `Empty` à la création. TLALOC ne donnait aucune
valeur initiale aux **éléments d'un composant tableau à descripteur** (option B, borne dépendant d'un
discriminant) : ils gardaient le contenu de la mémoire. Résultat faux, sans message.

Touchés : éléments articles à composants par défaut, éléments d'accès (`null`), éléments tableaux
d'articles ; discriminant statique ou non ; objets déclarés, alloués, composants, éléments de tableau.
Non touchés : le tableau seul (`W : NOEUDS (1 .. N)`), les composants scalaires avec défaut.

Pourquoi ni l'ACVC ni B03, B04, B05 ne l'avaient montré : sur une mémoire neuve tout vaut zéro, et zéro
est `Empty`, `null`, 0. Leurs objets étaient déclarés une fois, au niveau du programme. L'ACVC ne change
pas d'un verdict avec la correction.

## La correction

`CODE_INIT_IMPLICITE`, procédure `INIT_UN` (`src/expander/expander-declarations.adb`) : une branche de
plus, devant celle du lot 26, pour `C_TYPE.TY = DN_CONSTRAINED_ARRAY and then EST_COMPOSANT_DYNAMIQUE( COMP_ID )
and then A_INIT_IMPLICITE_TYPE( C_TYPE )`. Elle lit au descripteur de l'objet, déjà posé, l'adresse des
données (`CODI.DESC_VERS_DONNEES`) et la longueur (`DESC_SIZ`, **en bits**, ramenée en octets), puis appelle
la boucle du lot 26, `CODE_INIT_IMPLICITE_TABLEAU`, inchangée.

`A_INIT_IMPLICITE` n'a pas changé : son critère couvrait déjà ce composant.

## Erreur d'unité du lot A17, corrigée ici

Dans `CODE_SLICE` (`expander-expressions.adb`), branche « composant dynamique », le lot A17 supposait
`DESC_COMP_SIZ` en octets et le multipliait par 8. Il est en bits, comme `DESC_SIZ`. La branche n'est
atteinte par aucun programme (le composant qu'elle demande est refusé par `TROU CHAMPS_REGULIERS`) ; le
`LI 3 ; SHL` est retiré.

Règle à retenir : **dans un descripteur (option B), `SIZ` et `COMP_SIZ` sont en bits.**

## Validation

- Témoin `initdyn1` : `PASSED` sous GNAT 14.2 ; avant, 12 contrôles en échec, dès la première exécution
  (un défaut `K : INTEGER := 7` n'était jamais posé) ; après, `PASSED`. Il salit la pile et la zone des
  objets de taille dynamique entre deux essais.
- Réductions `a19_r2`, `a19_i4_composants`, `a19_copie_graphe_borne` (34 formes de graphes) : identiques
  à GNAT.
- Point fixe : deux générations (`Tg1 = Tg2`) ; le compilateur n'a aucun objet de cette forme.
- ACVC série C hors tasking et série B : aucun verdict changé. Série tasking non rejouée.
- Les 18 témoins : `PASSED`. Booch 1 002 / 1 002. B03, B04, B05, B06 : `claude/campagne_booch_m0_m1.md`.
