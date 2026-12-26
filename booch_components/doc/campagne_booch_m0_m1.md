# Campagne Booch 1987 — M0, M1 et M2

*13 décembre 2026, mis à jour après B09 (performances, premier regard). Plan : `plan_campagne_TLALOC_Booch_1987.md` (v0.1). Compilateur : dépôt `Ada-83-TLALOC-compiler` à `d0de4bc` (lots A2 à A18, A12b, S1, S2 commités) et A19, A20 (`c77f62b`). Runtime reconstruit par le même compilateur, en parente. Cible x86-64 Linux. Détail de B05 et B06 : `claude/campagne_booch_b05_b06.md` ; de B07 : `claude/campagne_booch_b07.md` ; de B08 : `claude/campagne_booch_b08.md` ; de B09 : `claude/campagne_booch_b09.md`.*

## 1. Corpus (B00)

| Archive | SHA-256 | Contenu |
|---|---|---|
| `booch_ada_83.tar.gz` | `ed750aa4…909db4` | 501 `.1.ada`, 501 `.2.ada`, `COPYING`, 171 492 lignes |
| `booch_ada_83_c1p1d1.tar.gz` | `76f331e0…a46d6` | README + 16 corps |
| `booch_ada_83_c1p2d1.tar.gz` | `71fa6a48…c147f` | README + 18 corps |

Les trois empreintes sont celles du plan. Sources en CRLF, compilés tels quels. Les deux propositions de correction sont étudiées par B08.

Relevé sur les sources :

| Trait | Spécifications | Corps |
|---|---:|---:|
| instancie un autre générique | 8 (Graph) | 189 |
| type incomplet en partie privée, complété dans le corps | 276 | — |
| générique imbriqué dans la spécification (`Iterate`…) | 225 | — |

Partie formelle des 501 spécifications : 222 n'ont que `type Item is private` ; 197 d'autres types privés et des objets ; 38 un sous-programme formel ; 39 un type formel tableau, accès, discret ou numérique ; 5 ne sont pas génériques.

## 2. Compilation (B01, B02)

Méthode : `LOAD` des 1 002 sources, `MAKE /LIST` pour l'ordre, puis un `COMPILE` par source dans cet ordre, **un processus par source** (anomalie A1). 501 / 501 spécifications et 501 / 501 corps depuis le lot A2.

Ce sont des compilations de gabarits génériques : **1 002 sources acceptés ne disent pas que les composants sont utilisables**. Les anomalies A3 à A11 ne se sont vues qu'à l'instanciation ; A13 à A17 en appelant les opérations ; A19 seulement en répétant les opérations sur une mémoire déjà utilisée.

## 3. Anomalies de TLALOC

| | Anomalie | Où | État |
|---|---|---|---|
| A1 | plantage du pilote en session longue | bibliothèque / pilote | ouverte |
| A2 | `/=` implicite d'un `=` déclaré, invisible dans une unité relue | `fix_with` | corrigée, commitée |
| A3 | instance faite dans un corps générique de bibliothèque : corps absent | `write_lib` | corrigée, commitée |
| A3s | instance déclarée dans une spécification de bibliothèque | `write_lib`, `gen_subs` | corrigée (S1, S2), commitée |
| A4 | sous-type d'indice de `X'RANGE`, `X` non contraint | `def_walk` | corrigée, commitée |
| A5 | type incomplet d'un générique complété dans le corps | `gen_subs` | corrigée, commitée |
| A6 | générique déclaré dans un générique de bibliothèque | `gen_subs` | corrigée, commitée |
| A7 | `P.C`, `P` paramètre accès nul : faute de segmentation | expanseur | corrigée, commitée |
| A8 | opérateurs prédéfinis engendrés à la déclaration incomplète d'un type relu | `fix_with` | corrigée, commitée (avec A6) |
| A9 | composant d'article de type privé, vue complète tableau à bornes non statiques | expanseur | corrigée, commitée |
| A10 | `X.A := (others => …)`, `A` composant à bornes non statiques | expanseur | corrigée, commitée |
| A11 | `'RANGE`, `'FIRST`, `'LAST` d'un objet de type privé dans le corps d'un générique | expanseur | corrigée, commitée |
| A12, A12b | agrégat qui lit sa destination : composant, élément de tableau, objet désigné, article mutable | expanseur, `CODE_ASSIGN` | corrigées, commitées |
| A13 | `X.H.C` lu, `H` d'accès nul : faute de segmentation ; `R.P'LAST`, `P` composant d'accès : arrêt du compilateur | expanseur | corrigée, commitée |
| A14 | tranches recouvrantes d'un même composant : copie fausse | expanseur | corrigée, commitée |
| A15 | tranche d'un composant hors des bornes : pas de `CONSTRAINT_ERROR` | expanseur | corrigée, commitée |
| A16 | composant tableau dont l'élément tient sur moins d'un octet : place trop petite dans l'article | expanseur | corrigée, commitée |
| A17 | tranche d'un tableau dont les éléments ont une taille non statique : mauvais éléments lus ou écrits | expanseur, `CODE_SLICE` | corrigée, commitée |
| A18 | `new T (L .. H)`, éléments de taille non statique : zone de taille nulle | expanseur, allocateurs | corrigée, commitée |
| A19 | éléments d'un composant tableau qui dépend d'un discriminant : aucune valeur initiale (défauts des articles, `null` des accès) ; ils gardent le contenu de la mémoire | expanseur, `CODE_INIT_IMPLICITE` | corrigée, commitée |
| A21 | `CO_VAR` sans contrôle de limite : épuisement de la co-pile = faute de segmentation, ou écrasement silencieux dans une tâche | `CO_VAR`, `CTX_SAVE`, `CTX_RESTORE`, amorçage (x86-64) | contrôle de limite corrigé, lot livré (`conception_lot_booch_a21.md`) ; la croissance des temporaires de boucle (contrat de la co-pile, lot 74) est laissée pour plus tard, par décision |
| A22 | taille en bits d'un type tableau rangée sur 32 bits (`SIZ__`, bloc d'information) : un objet de 256 Mio ou plus reçoit une taille tronquée, sans contrôle (refus à tort, ou bloc trop petit et écriture hors du bloc) | expanseur, bloc d'information des tableaux | ouverte ; trouvée en validant A21 |
| A20 | épuisement du tas (64 Mio fixes) : pas de `STORAGE_ERROR` ; faute de segmentation, ou poursuite hors du tas | `HEAP_ALLOC`, les trois cibles | corrigée, commitée : tas aligné, contrôle dans `HEAP_ALLOC` (faute 136 de LLIR V8, spécification inchangée) ; `conception_lot_booch_a20.md` ; AArch64 et riscv64 vérifiés sous émulateur de processeur seulement |

Documents : `claude/conception_lot_booch_a2.md`, `_a3.md`, `_a4.md`, `_a5_a7.md`, `_a6.md`, `_a9.md`, `_a10.md`, `_a11.md`, `_a12.md`, `_a13.md`, `_a15_a14.md`, `_a16.md`, `_a17.md`, `_a18.md` (A18 et A12b), `_a19.md`, `_a20.md`, `_a21.md`, `claude/conception_instances_en_specification.md` (S1, S2).

Observations sans numéro :

- La branche « préfixe objet » de `CODE_FIRST_LAST` n'a pas de `else` : un cas non reconnu n'empile rien sans le dire (voir `_a11.md`).
- Sur une récursion sans fin, GNAT lève `STORAGE_ERROR` ; le programme construit par TLALOC s'arrête sur une faute de segmentation.
- `T : VEC (D .. 2 * D)`, `D` discriminant, est accepté ; LRM 3.7.1 demande que le discriminant apparaisse seul.
- Sur une étreinte fatale, le noyau de TLALOC l'annonce et arrête le programme ; le même programme construit par GNAT reste bloqué.
- Le compilateur portait lui-même le défaut A16 (`GOTO_PEND_REC`, voir `_a16.md`).
- Un composant d'article qui est un tableau d'éléments de taille non statique arrête le compilateur sur un `TROU` (`CHAMPS_REGULIERS : offset non statique` ; `CODE_POSER_COMPOSANTS_RECORDS tableau de records dynamiques non contraints en composant`). Limite annoncée ; elle laisse hors d'atteinte deux branches du lot A17.
- Dans un descripteur de composant (option B), `SIZ` et `COMP_SIZ` sont en bits. Le lot A17 s'y était trompé dans une branche hors d'atteinte ; corrigé avec A19.

### A1 — Plantage du pilote en session longue

`Segmentation fault` du pilote quand une session enchaîne beaucoup d'ordres sur un catalogue qui grossit : 1 002 `LOAD` en une session plantent après le 549e (509e avec le runtime en parente) ; `MAKE` sans unité sur les 1 002 sources plante après 46 compilations. Le même source chargé 400 fois ne plante pas. Mesuré à `bd4ddb6`, non remesuré depuis. Contournement : `LOAD` par paquets de 40, `COMPILE` un source par processus.

Observation voisine, sans plantage : des programmes chargés et construits l'un après l'autre dans **un même projet** ralentissent à mesure que le catalogue grossit (496 programmes : environ 90 minutes, contre un quart d'heure avec un projet neuf par programme).

## 4. Défauts et particularités du source Booch

Défauts, tous confirmés avec GNAT 14.2 (`-gnat83 -gnato -gnatE`), même comportement qu'avec TLALOC :

- `PATTERN_MATCH_BOYER_MOORE` : avec un motif dont la borne inférieure n'est pas 1, la recherche ne se termine pas pour une part des entrées ; avec un motif de borne 1, 3 écarts sur 2 006 essais.
- `RING_*_BOUNDED_MANAGED_ITERATOR` (4 composants) : `Iterate` sur un anneau vide lève `CONSTRAINT_ERROR`.
- `BAG_SIMPLE_CONCURRENT_UNBOUNDED_UNMANAGED_*` et `BAG_SIMPLE_MULTIPLE_UNBOUNDED_UNMANAGED_*` (4 composants) : `Number_Of` lève `Item_Is_Not_In_Bag` sans relâcher le verrou ; l'opération suivante se bloque.
- `MAP_DISCRETE_*_ITERATOR` (4 composants) : `Iterate` ignore `Continue`.
- `INTEGER_UTILITIES.Value_Of` ne contrôle pas les chiffres contre la base : `Value_Of ("12A", 10)` rend 130, `Value_Of ("2", 2)` rend 2.
- `TOPOLOGICAL_SORT_*` (4 composants), à vérifier dans le texte de Booch : avec `Process_Cycles` vrai, un `Continue` rendu faux par `Process_Acyclic` n'empêche pas l'appel de `Process_Cyclic` sur un sommet. Même trace sous GNAT.
- Trouvé par B07 (`claude/campagne_booch_b07.md` § 6) : dans les formes `Concurrent` et `Multiple`, `Copy` prend le verrou de la source puis celui de la destination ; deux copies de sens contraires s'interbloquent. Même chose sous GNAT ; TLALOC le provoque dès le premier essai.
- Le défaut des chaînes non bornées vides (B06) est celui que corrigent les deux propositions de 2000 ; B08 confirme les deux corrections et l'oubli des formes `Controlled` par la première (`claude/campagne_booch_b08.md`).
- Trouvés par B05 et B06, détaillés dans `claude/campagne_booch_b05_b06.md` § 6 : fuite de `Clear` (deux formes `…_Balking_Guarded_Unbounded_Managed_Iterator`) ; fuite de `Copy` (quatre graphes non bornés gérés) ; cellule perdue par `Add` sur un graphe borné plein ; `Copy` de deux chaînes non bornées vides lève `CONSTRAINT_ERROR` (18 formes, blocage dans 8) ; anneau vide différent de sa copie (2 formes) ; exception non déclarée (1 forme).

Comportements qui dépendent de l'implémentation, où TLALOC et GNAT diffèrent sans que l'un ait tort :

- **Mode de passage (LRM 6.2).** TLALOC passe un petit article par référence, GNAT par copie. Visible quand une opération lève une exception après avoir modifié un paramètre `in out` (`List_Single_Bounded_Managed`, `Tree_*_Single_Bounded_Managed` : `Copy` qui lève `Overflow`), ou quand un paramètre `in` est un alias d'un objet que l'opération modifie (`Graph_Undirected_*` : `Remove` d'un sommet second sommet d'un de ses arcs). Le LRM permet les deux ; un programme qui en dépend est erroné.
- **`NUMERIC_ERROR`.** Sur un débordement entier TLALOC lève `NUMERIC_ERROR` (Ada 83, LRM 11.1) ; GNAT lève `CONSTRAINT_ERROR`, dont `NUMERIC_ERROR` est chez lui un renommage. Les programmes d'essai traitent les deux dans le même traite-exception.
- **`CALENDAR.YEAR_NUMBER`.** 1901 .. 2099 sous TLALOC (LRM 9.6), 1901 .. 2399 sous GNAT : `Calendar_Utilities.Is_Leap_Year (2100)` lève `CONSTRAINT_ERROR` sous TLALOC.
- Les formes `Concurrent` et `Multiple` se bloquent si le même objet est donné deux fois à une opération (`Replace (B, 2, B)`) : c'est leur conception.

## 5. Tests exécutés (B03 à B06)

### B03 systématique

`booch_gen.py` écrit un programme par composant générique : il fournit un actuel à chaque formel, instancie le paquetage, puis instancie et appelle chaque procédure générique interne sur un objet par défaut. 496 programmes, 244 itérateurs. Chaque programme est construit et exécuté par TLALOC et par GNAT ; la dernière ligne écrite est comparée.

| Compilateur | Construits | Sortie identique à GNAT |
|---|---:|---:|
| `715a2bd` | 488 | 488 |
| avec A11 | 492 | 492 |
| avec A9, et à chaque lot depuis (A20 compris) | **496** | **496** |

B03 élabore les composants et parcourt des structures vides : il n'appelle aucune autre opération.

### B04 : méthode

Un programme par composant (ou par petit groupe de composants) appelle les opérations de la spécification et écrit une ligne par pas, exception comprise. Il n'y a pas de résultat attendu écrit dans le programme : la trace de TLALOC est comparée, ligne à ligne, à celle du même programme construit par GNAT (`booch_b04_compare.py`).

- `booch_b04.py` : familles. Le paquetage est instancié sur `INTEGER`, un scénario propre à la famille est déroulé (30 à 70 pas) ; un pas qui nomme une opération absente de la forme est omis.
- `booch_b04u.py` : composants hors famille, treize programmes décrits à la main (`U01` à `U13`).
- `booch_b04g.py` : outils de graphes (`G01` à `G10`) et composants à tâches (`T01` à `T07`).

### B04, première tranche — 388 composants

Stack 26, Queue 104, Deque 104, Ring 26, Bag 34, Set 34, Map 60.

| | `613dd80` sans A13 | avec A13 | avec A15, A14, A16, et depuis |
|---|---:|---:|---:|
| trace identique à celle de GNAT | 152 | 326 | **384** |
| blocage commun aux deux compilateurs (défaut du source) | 4 | 4 | 4 |
| faute de segmentation (A13) | 174 | 0 | 0 |
| écart ou blocage propre à TLALOC | 58 | 58 | **0** |

### B04, seconde tranche — 88 composants

| Programmes | Composants | Trace identique à GNAT |
|---|---:|---:|
| String (26 formes) | 26 | 26 |
| List single et double (8) | 8 | 8 |
| Tree binary (8), Tree arbitrary (8) | 16 | 16 |
| tris sur tableau : binary insertion, bubble, heap, quick, radix, shaker, shell, straight insertion, straight selection | 9 | 9 |
| recherches sur tableau : binary, ordered sequential, sequential | 3 | 3 |
| `U01` `Character_Utilities`, `U02` `Integer_Utilities`, `U03` `String_Utilities` | 3 | 3 |
| `U04`, `U05` `List_Utilities_Single`, `_Double`, `List_Search` | 3 | 3 |
| `U06`, `U07` `Tree_Utilities_*` (4), `Tree_Search_Binary`, `_Arbitrary` | 6 | 6 |
| `U08` `Floating_Point_Utilities`, `U09` `Fixed_Point_Utilities`, `U10` `Calendar_Utilities` | 3 | 3 |
| `U11` les quatre `Pattern_Match_*` | 4 | 4 (3 à `d0b5e09` ; `Regular_Expression` depuis A17) |
| `U12` les cinq filtres | 5 | 5 |
| `U13` `Natural_Merge_Sort`, `Polyphase_Sort` | 2 | 2 |
| **total** | **88** | **88** |

62 programmes de famille et 13 programmes d'utilitaires, 4 537 lignes de trace.

La première passe de cette tranche avait montré 21 écarts qui n'étaient pas des défauts : 18 venaient de `NUMERIC_ERROR` et 3 du mode de passage (§ 4). Les programmes ont été retouchés pour ne plus en dépendre.

### B04, fin — 17 composants

Les outils de graphes ne dépendent pas d'une représentation : le programme leur donne trois graphes de sept sommets tenus dans une matrice et un itérateur sur les sommets ou sur les arcs d'un sommet.

| Programmes | Composants | Identique à GNAT |
|---|---:|---:|
| `G01` à `G04` `Graph_Search_*` | 4 | 4 |
| `G05` à `G08` `Topological_Sort_*` | 4 | 4 |
| `G09`, `G10` `Graph_Utilities_Directed`, `_Undirected` | 2 | 2 |
| `T01` `Semaphore`, `T02` `Monitor`, `T03` à `T05` `Pipe_*`, `T06`, `T07` `Storage_Manager_*` | 7 | 7 |
| **total** | **17** | **17** |

Les 8 `Graph_Directed_*` et `Graph_Undirected_*` sont couverts par leurs essais écrits à la main (`TGR1` à `TGR8`) et, depuis B05, par les programmes `N25` à `N32`.

### B05 et B06 — résumé

Détail : `claude/campagne_booch_b05_b06.md`.

| Campagne | Composants | Résultat |
|---|---:|---|
| B05, mémoire : familles monolithiques et String | 414 | 828 traces identiques à GNAT ; mémoire stable pour les formes gérées et bornées, croissante pour les formes `Unmanaged`, comme sous GNAT |
| B05, mémoire : List, Tree, Graph | 32 | 64 traces identiques à GNAT ; même classement mémoire que GNAT |
| B05, épuisement | 4 programmes | avec A20 : `STORAGE_ERROR` levée et rattrapée (`Overflow` à travers les composants), structures cohérentes ; avant : plantage ou poursuite hors du tas ; GNAT inutilisable comme oracle sous `ulimit -v` |
| B06, exceptions et état après échec : familles monolithiques et String | 414 | 404 traces identiques à GNAT, 10 blocages du source, aucun écart imputable à TLALOC ; 2 034 tentatives |
| B06 : List, Tree, Graph | 32 | 32 traces identiques à GNAT ; 352 tentatives |
| B07, tasking : `Semaphore`, `Monitor`, `Pipe_*`, `Storage_Manager_Concurrent` | 6 | bilans justes et identiques à GNAT sous toutes les charges ; témoins sans protection vus fautifs ; pas de famine ; interblocages voulus annoncés par TLALOC |
| B07, tasking : formes `Guarded`, `Concurrent`, `Multiple` | 288 | 3 charges, 4 320 exécutions : bilans justes, identiques à GNAT ; interblocage de `Copy` croisé (défaut du source) |

B05 a trouvé A19 : la copie d'un graphe borné était incomplète.

### Essais écrits à la main

| Test | Composants | Résultat |
|---|---|---|
| `test_stack_sbmn.ada`, `test_stack_sumn.ada` | piles séquentielles bornée et non bornée | `BOOCH STACK OK` |
| `test_pattern_kmp.ada` | `PATTERN_MATCH_SIMPLE`, `..._KNUTH_MORRIS_PRATT`, 2 006 essais | 0 écart |
| `test_pattern_match.ada` | les mêmes plus `..._BOYER_MOORE` | 3 écarts, tous de Boyer-Moore (§ 4) |
| `TGR1.ada` à `TGR8.ada` | les 8 `GRAPH_DIRECTED_*` et `GRAPH_UNDIRECTED_*` | 8 / 8, sortie identique à GNAT |
| `test_tree_asum.ada` | `TREE_ARBITRARY_SINGLE_UNBOUNDED_MANAGED` | `BOOCH TREE OK`, comme sous GNAT |
| `test_graph_bounded_add_plein.ada` | `GRAPH_DIRECTED_BOUNDED_MANAGED` | défaut du source (§ 4), même sortie sous GNAT |

## 6. État par campagne

| ID | État |
|---|---|
| B00 | corpus et trois empreintes vérifiés |
| B01, B02 | 501 / 501, 501 / 501 |
| B03 | 496 / 496, sortie identique à GNAT |
| B04 | 493 composants par programme de trace : 489 identiques à GNAT, 4 blocages du source, aucun écart imputable à TLALOC |
| B05 | 446 composants : 892 traces identiques à GNAT, mémoire classée comme sous GNAT ; épuisement du tas : A20 corrigée |
| B06 | 446 composants : 436 identiques à GNAT, 10 blocages du source, aucun écart imputable à TLALOC |
| B07 | 294 composants sous plusieurs tâches : aucun écart imputable à TLALOC ; un défaut du source (ordre de prise des verrous) |
| B08 | défaut des chaînes non bornées reproduit (18 formes, 52 essais sur 224 chacune) ; les deux propositions le corrigent sans régression observée et donnent les mêmes résultats ; P1 oublie les 2 formes `Controlled` ; TLALOC identique à GNAT |
| B09 | premier regard : calcul 3 à 7 fois plus lent que GNAT `-O0`, exceptions et tâches plus rapides, mémoire résidente et ELF 5 fois moindres ; `BLKMOV` octet par octet corrigé par `rep movsb` (lot livré) ; A21 ouverte |
| B10 | non commencée |

Ces chiffres sont ceux du compilateur `c77f62b` (point fixe `Th2 = Th3`), toutes les séries Booch rejouées. ACVC avec A20 : série C hors tasking 1 892 `PASSED` (`CB1010B` passe, aucun autre verdict changé), série B inchangée ; série tasking non rejouée ici.

## 7. Outils (zone de travail de la session ; livrés dans `lot_A11.zip`, `lot_B04*.zip`, `lot_B05.zip`, `lot_B05_fin.zip`, `lot_B06.zip`, `lot_A20.zip`, `lot_B07.zip`, `lot_B08.zip`, `lot_B09.zip`)

- `outils/camp_booch.py <camp>` : un `COMPILE` par source dans l'ordre de `make_list.log`.
- `outils/booch_formels.py`, `outils/booch_gen.py <src> <dest>` : générateur de B03 ; `outils/booch_b03.sh` : construction et exécution, un projet neuf par programme.
- `outils/booch_b04.py <src> <dest> [famille…]`, `outils/booch_b04u.py <dest>`, `outils/booch_b04g.py <dest>` : générateurs de B04.
- `outils/booch_b04.sh` : construction et exécution sous TLALOC, traces gardées ; `outils/booch_b04_gnat.sh` : la même chose sous GNAT ; `outils/booch_b04_compare.py` : comparaison des traces.
- `outils/booch_b05.py <src> <dest> [famille…]`, `outils/booch_b05p.py <dest>` : générateurs de B05 ; `outils/booch_b05.sh` : construction sous TLALOC, exécutables gardés ; `outils/booch_b05_mesure.py` : deux exécutions par programme, traces et mémoire ; `outils/lanceur.c` : exécute un programme et rend son code, sa mémoire résidente maximale et son temps.
- `outils/booch_b06.py <src> <dest> [famille…]`, `outils/booch_b06p.py <src> <dest>` : générateurs de B06 (construction et comparaison par les outils de B04).
- `outils/booch_b07.py <dir> <camp> [filtre] [sortie]` : banc de B07 (charges, répétitions, délai, verdicts) ; `outils/booch_b07f.py <src> <dest>` : générateur des 288 programmes de familles.
- `outils/booch_b08.py <dest>`, `outils/booch_b08_banc.py <dir>`, `outils/booch_b08_analyse.py <dir>` : B08 (matrice, trois bibliothèques, comparaison des variantes).
- `outils/booch_b09.py <dir> <rép>` : bancs de B09 (construction, taille, temps, RSS, mémoire virtuelle ; quatre chaînes).
- `outils/booch_tout.sh <camp> <camp de référence> <A|B>` : rejoue B03 à B06 en deux flots et compare aux traces d'une campagne précédente.
- `outils/a20_emul.py`, `outils/emul_elf.py` : contrôles du lot A20 sous l'émulateur de processeur unicorn (séquences des trois cibles ; exécution d'un exécutable TLALOC AArch64 ou riscv64 sans tâche).
- `outils/essai.sh` : projet neuf, `LOAD` d'une liste de sources, `MAKE`, exécution.
- `outils/gen.sh` : une génération (runtime puis compilateur) pour le point fixe.
- `outils/t1.sh`, `outils/t1run.sh` : T1 construit par GNAT 14.2 avec `-g` et `-bargs -E`.
- GNAT 14.2 en comparateur : sources Booch découpés par `gnatchop`, `gnatmake -gnat83 -gnato -gnatE`.
- Harnais ACVC : mesures faites sur une copie retouchée de celui du dépôt ; le dépôt a corrigé ses scripts à `b7d3c06`, non encore repris ici.

## 8. Suite proposée

1. A22 : tailles de tableaux sur 64 bits, ou au moins `STORAGE_ERROR` au-delà de 256 Mio.
2. B10 (multicible : AArch64 et riscv64 n'ont pas encore le tasking) ; `BLKMOV` par mots sur ces cibles.
3. A20 : exécution réelle sur AArch64 et riscv64, assemblage des miroirs FASMG ; série ACVC tasking.
4. `CB1010C`, `CB1010D` : `STORAGE_ERROR` à l'épuisement de la pile de travail (faute 133) ; temporaires de boucle sur la co-pile (suite d'A21).
5. Le composant tableau d'éléments de taille non statique (`TROU CHAMPS_REGULIERS`) ; A1.
