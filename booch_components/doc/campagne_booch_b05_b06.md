# Campagne Booch 1987 — B05 (mémoire) et B06 (exceptions)

*12 décembre 2026, mis à jour après le lot A20 et la fin de B06. Complète `claude/campagne_booch_m0_m1.md`.
Compilateur : dépôt `d0de4bc` + lots A19 et A20 (point fixe `Th2 = Th3`) ; toutes les traces ont été
rejouées avec A20, sans changement hors § 3. Oracle : GNAT 14.2, `-gnat83 -gnato -gnatE`. Livré :
`lot_B05.zip`, `lot_B05_fin.zip`, `lot_B06.zip`, `lot_A20.zip` (avec la fin de B06).*

## 1. B05 — méthode

Un programme par composant lit un nombre de cycles dans `cycles.txt`, puis répète un cycle propre à la
famille. Quatre lignes de trace par exécution (somme de contrôle des valeurs lues, contrôles faux,
exceptions du cycle, exceptions aux limites), comparées à celles du même programme sous GNAT. Chaque
programme est exécuté pour 1 000 puis 10 000 cycles ; `outils/lanceur.c` relève la mémoire résidente
maximale (`ru_maxrss`). « Croît » : plus de 1,5 fois la mémoire du passage court.

| Générateur | Composants | Cycle |
|---|---:|---|
| `booch_b05.py` | 414 : Stack 26, Queue 104, Deque 104, Ring 26, Bag 34, Set 34, Map 60, String 26 | remplir (50 éléments, ou les 9 valeurs d'un type discret), copier, comparer, vider à moitié, `Clear`, vider la copie élément par élément ; forme bornée : en plus un objet de capacité 1 poussé au débordement et au vide |
| `booch_b05p.py`, `N01` à `N24` | 24 : List 8, Tree binary 8, Tree arbitrary 8 | construire (40 nœuds de liste, 20 d'arbre), **partager** une sous-structure et la modifier par l'alias, copier, comparer, modifier la copie, parcourir, retirer les alias, `Clear` |
| `booch_b05p.py`, `N25` à `N32` | 8 : Graph directed et undirected | 12 sommets, 24 arcs, itérations, `Copy`, `Destroy` de 6 arcs, `Set_Item`, `Set_Attribute`, `Clear` de la copie puis du graphe ; forme bornée : un graphe de capacité (1, 1) |
| `booch_b05p.py`, `S01` à `S04` | épuisement | allouer jusqu'à `STORAGE_ERROR` |

## 2. B05 — résultats

| | Programmes | Traces identiques à GNAT | Exécutions non terminées |
|---|---:|---:|---:|
| familles monolithiques et String | 414 | 828 / 828 | 0 |
| List, Tree, Graph | 32 | 64 / 64 | 0 |

Mémoire résidente maximale, 1 000 puis 10 000 cycles, en Ko (minimum – maximum sur la forme) :

| Forme | Composants | TLALOC 1 000 | TLALOC 10 000 | GNAT 1 000 | GNAT 10 000 | Verdict, les deux compilateurs |
|---|---:|---|---|---|---|---|
| monolithiques `Bounded_Managed` | 144 | 256 – 388 | 256 – 388 | 1 724 – 2 368 | 1 732 – 2 368 | stable |
| monolithiques `Unbounded_Managed` | 118 | 256 – 512 | 256 – 512 | 1 732 – 2 500 | 1 732 – 2 372 | stable |
| les deux `…_Balking_Guarded_Unbounded_Managed_Iterator` | 2 | 768 | 4 224 – 4 352 | 3 264 – 3 268 | 10 120 – 10 180 | croît : défaut du source |
| monolithiques `Unbounded_Controlled` | 30 | 384 | 384 | 2 300 – 2 372 | 2 244 – 2 372 | stable |
| monolithiques `Unbounded_Unmanaged` | 120 | 1 792 – 3 840 | 15 872 – 35 584 | 4 024 – 9 412 | 25 980 – 72 644 | croît, par construction |
| List, Tree `Bounded_Managed`, `Unbounded_Managed`, `Unbounded_Controlled` | 18 | 256 – 768 | 256 – 768 | 1 728 – 3 008 | 1 728 – 3 264 | stable |
| List, Tree `Unbounded_Unmanaged` | 6 | 1 152 – 5 760 | 10 112 – 55 168 | 3 008 – 7 488 | 14 784 – 59 840 | croît, par construction |
| Graph `Bounded_Managed` | 2 | 404 – 412 | 404 – 412 | 1 844 – 1 848 | 1 728 – 1 844 | stable |
| Graph `Unbounded_Managed`, `Unbounded_Controlled` | 4 | 656 – 1 160 | 3 088 – 7 048 | 2 112 – 3 524 | 5 564 – 13 508 | croît : défaut du source (`Copy`) |
| Graph `Unbounded_Unmanaged` | 2 | 4 224 – 5 120 | 38 784 – 48 128 | 8 000 – 10 300 | 65 472 – 87 868 | croît, par construction |

Aucun composant n'est classé différemment par les deux compilateurs. Les formes gérées rendent bien leurs
cellules sous TLALOC ; les formes `Unmanaged` allouent sans rendre, et ni TLALOC ni GNAT n'ont de
ramasse-miettes. Le partage de structure (listes, arbres) se comporte comme sous GNAT : la modification par
l'alias est vue par l'original, la copie est indépendante.

Les temps relevés ne sont pas une mesure de performance (B09).

## 3. Épuisement de la mémoire — anomalie A20 (corrigée)

`S01` (allocateur seul), `S02` (pile non gérée), `S03` (pile gérée), `S04` (liste non gérée) allouent
jusqu'au refus.

| | TLALOC avant A20 | TLALOC avec A20 | GNAT sous `ulimit -v` |
|---|---|---|---|
| `S01`, blocs de 1 000 octets jamais écrits | 200 millions d'allocations « réussies », aucune exception | `STORAGE_ERROR` levée et rattrapée | faute de segmentation |
| `S02`, `S03`, `S04` | faute de segmentation | `Overflow` levée par le composant à 4 194 303 éléments (64 Mio), rattrapée ; structure cohérente ; `S03` : mille empilements après `Clear` | faute de segmentation |

Les composants Booch non bornés traduisent `STORAGE_ERROR` en `Overflow` (`when Storage_Error => raise
Overflow`) : c'est `Overflow` que l'utilisateur reçoit. GNAT n'est pas un oracle pour ces quatre
programmes : sous une limite de mémoire virtuelle il s'arrête sur une faute de segmentation dans ce
conteneur.

Le défaut : le tas est une zone fixe de 64 Mio prise au démarrage, et `HEAP_ALLOC` reculait un registre
sans contrôle de fond. Corrigé par le lot A20 (`claude/conception_lot_booch_a20.md`) : contrôle dans
`HEAP_ALLOC` sur les trois cibles, conforme à la faute 136 de LLIR V8, spécification inchangée. La taille
du tas reste 64 Mio : les formes `Unmanaged`, qui consomment 1,6 Ko par cycle dans B05, reçoivent
`Overflow` vers 40 000 cycles au lieu de planter.

## 4. B06 — méthode

`booch_b06.py`, 414 composants (les familles monolithiques et String). Pour chaque opération qui doit
échouer : l'objet est mis dans un état connu (vide, ou rempli de 1 à 5 avec une copie), l'opération est
tentée, et la trace dit **quelle** exception a été levée — un traite-exception par exception déclarée dans
la spécification, plus `CONSTRAINT_ERROR` et `others` — puis **l'état après l'échec** : étendue, et égalité
avec la copie. Formes bornées : capacité 5, et un objet de capacité 1 pour la copie qui déborde.

`booch_b06p.py`, 32 composants : List, Tree (binaire et arbitraire), Graph. Même principe ; l'état tracé
est le contenu de la structure (éléments de la liste ou de la branche gauche, nombres de sommets et d'arcs
des deux graphes). Deux précautions : l'état d'un paramètre `in out` après une exception n'est pas tracé
(il dépend du mode de passage, LRM 6.2), et `Remove` d'un sommet référencé n'est tenté que sur les graphes
orientés (§ 6).

## 5. B06 — résultats

| | Composants |
|---|---:|
| trace identique à celle de GNAT | **404** |
| blocage commun aux deux compilateurs (défaut du source) | 10 |
| écart imputable à TLALOC | **0** |

2 034 tentatives tracées. Exceptions levées, identiques sous les deux compilateurs :

| Opération en échec | Exception | Tentatives |
|---|---|---:|
| `Pop`, `Top_Of`, `Front_Of`, `Back_Of` sur une structure vide | `Underflow` | 728 |
| `Push`, `Add`, `Insert`, `Append`, `Bind`, `Copy`, `Union` au-delà de la capacité | `Overflow` | 295 |
| `Remove_Item` hors position ; `Item_Of`, `Delete`, `Insert`, `Replace`, `Set_Item` hors position (String) | `Position_Error` | 352 |
| `Rotate` d'un anneau vide | `Rotate_Error` | 52 |
| `Remove`, `Number_Of` d'un absent (Bag) | `Item_Is_Not_In_Bag` | 100 |
| `Remove` d'un absent, `Add` d'un présent (Set) | `Item_Is_Not_In_Set`, `Item_Is_In_Set` | 68, 34 |
| `Unbind`, `Range_Of` d'un domaine non lié ; `Bind` d'un domaine lié | `Domain_Is_Not_Bound`, `Multiple_Binding` | 240, 60 |
| `Mark`, `Rotate_To_Mark` d'un anneau vide ; `Position_Of` d'un absent | aucune | 104 |
| `Copy` vers une pile trop petite, une forme (§ 6) | autre exception | 1 |

État après l'échec : dans 2 022 tentatives sur 2 034 l'objet est resté égal à sa copie ; les 12 autres
sont un défaut du source (anneaux, ci-dessous).

### List, Tree, Graph

| | Composants |
|---|---:|
| trace identique à celle de GNAT | **32** |
| écart imputable à TLALOC | **0** |

352 tentatives tracées, identiques sous les deux compilateurs :

| Opération en échec | Exception | Tentatives |
|---|---|---:|
| `Head_Of`, `Tail_Of`, `Set_Head`, `Swap_Tail`, `Predecessor_Of` d'une liste nulle | `List_Is_Null` | 44 |
| `Construct` sur une liste qui n'est pas une tête (formes `Double`) | `Not_At_Head` | 4 |
| `Item_Of`, `Child_Of`, `Set_Item`, `Swap_Child`, `Parent_Of`, `Number_Of_Children_In` d'un arbre nul | `Tree_Is_Null` | 88 |
| `Child_Of`, `Swap_Child`, `Construct` avec un numéro de fils hors bornes (arbres arbitraires) | `Child_Error` | 24 |
| `Construct`, `Swap_Child` sur un arbre qui n'est pas une racine (formes `Double`) | `Not_At_Root` | 16 |
| `Remove`, `Set_Item`, `Item_Of`, `Create`, `Number_Of_Arcs_*` avec un sommet nul | `Vertex_Is_Null` | 48 |
| `Remove`, `Create` avec un sommet d'un autre graphe | `Vertex_Is_Not_In_Graph` | 24 |
| `Destroy`, `Attribute_Of`, `Set_Attribute`, `Source_Of`, `First_Vertex_Of` d'un arc nul | `Arc_Is_Null` | 32 |
| `Destroy` d'un arc d'un autre graphe | `Arc_Is_Not_In_Graph` | 8 |
| `Remove` d'un sommet référencé (graphes orientés) | `Vertex_Has_References` | 4 |
| `Construct`, `Add`, `Create` au-delà de la capacité (formes bornées) | `Overflow` | 9 |
| `Length_Of` d'une liste nulle, `Is_A_Member` d'un sommet ou d'un arc nul, et les mêmes opérations sur les formes `Single` qui ne peuvent pas voir la faute | aucune | 51 |

`Tree_Is_Not_Null` (arbres arbitraires) n'est provoquée par aucune tentative.

Les formes `Single` n'ont pas de lien vers le père : `Construct` ou `Swap_Tail` sur une sous-structure y
réussit et crée un **partage**. Sur les formes bornées, `Clear` rend alors deux fois la même cellule à la
réserve : `Tree_Binary_Single_Bounded_Managed` ne lève plus `Overflow` à la tentative suivante,
`Tree_Arbitrary_Single_Bounded_Managed` s'arrête sur `Multiple_Binding` — sous les deux compilateurs. C'est
l'usage que la documentation de Booch laisse à la charge de l'utilisateur, pas un défaut ; la tentative
`Swap_Child` avec un sous-arbre partagé n'est gardée que pour les formes `Double`, qui la refusent.

## 6. Défauts du source Booch trouvés par B05 et B06

Tous donnent la même trace sous GNAT.

| Composants | Défaut |
|---|---|
| `Queue_` et `Deque_Nonpriority_Balking_Guarded_Unbounded_Managed_Iterator` (2) | `Clear` fait `The_Front := null` au lieu de `Node_Manager.Free` : fuite |
| `Graph_{Directed,Undirected}_Unbounded_{Managed,Controlled}` (4) | `Copy` ne rend pas les cellules de sa table locale `Vertices_Visited` : fuite à chaque copie (les autres opérations sont stables) |
| `Graph_{Directed,Undirected}_Bounded_Managed` (2) | `Add` (et `Create`) sur un graphe plein : la cellule prise à la réserve commune par `New_Item` n'est pas rendue quand `Vertex_Set.Add` lève `Overflow` — dix `Add` refusés font perdre dix sommets à tous les graphes de l'instance (`test_graph_bounded_add_plein.ada`) |
| `Graph_Undirected_*` | `Remove` d'un sommet qui est second sommet d'un de ses arcs retire des éléments de l'ensemble qu'il parcourt ; le résultat dépend du mode de passage (LRM 6.2) : réussite sous GNAT, `Item_Is_Not_In_Set` après un retrait partiel sous TLALOC. Programme erroné au sens du LRM ; le pas est omis des traces |
| les 18 formes `String_*_Unbounded_*` | `Copy` entre deux chaînes jamais remplies lève `CONSTRAINT_ERROR` (tranche d'un accès nul) ; dans les formes `Concurrent` et `Multiple` (8) le verrou n'est pas rendu et l'opération suivante se bloque |
| `Bag_Simple_{Concurrent,Multiple}_Unbounded_Unmanaged_*` | déjà connu : `Number_Of` d'un absent ne rend pas le verrou (2 des 10 blocages de B06) |
| `Ring_Concurrent_Unbounded_Unmanaged_Noniterator`, `Ring_Multiple_Unbounded_Unmanaged_Noniterator` (2) | un anneau vide n'est pas `Is_Equal` à sa copie vide |
| `Stack_Guarded_Bounded_Managed_Iterator` (1) | `Copy` vers une pile trop petite lève une exception qui n'est ni `Overflow` ni une exception déclarée |

## 7. Ce que ces campagnes ont trouvé dans TLALOC

- **A19** (corrigée, lot livré) : éléments d'un composant tableau dépendant d'un discriminant sans valeur
  initiale. Vu par `Copy` d'un graphe borné. `claude/conception_lot_booch_a19.md`.
- **A20** (corrigée, lot livré) : pas de `STORAGE_ERROR` à l'épuisement du tas, § 3.
  `claude/conception_lot_booch_a20.md`.
- B06 : aucun écart, sur 446 composants.
