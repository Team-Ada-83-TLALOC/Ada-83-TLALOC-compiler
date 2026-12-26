# Campagne Booch 1987 — B07 (tasking)

*12 décembre 2026. Complète `claude/campagne_booch_m0_m1.md` et `claude/campagne_booch_b05_b06.md`.
Compilateur : dépôt `c77f62b` (lots jusqu'à A20), point fixe `Th2 = Th3`. Oracle : GNAT 14.2,
`-gnat83 -gnato -gnatE`, tâches du système, deux cœurs. Cible x86-64 Linux (AArch64 et riscv64 n'ont pas
encore le tasking). Livré : `lot_B07.zip`.*

## 1. Ce qu'il faut savoir du tasking de TLALOC pour lire ces résultats

Le noyau est à **coroutines, sans préemption** (`claude/etude_tasking.md` § 4, option A) : on ne change de
tâche qu'aux points de synchronisation (appel d'entrée, `accept`, `select`, `delay`, activation, fin). Deux
conséquences :

- Une course n'existe sous TLALOC que si un point de synchronisation tombe dans la section critique. Les
  essais en placent donc un exprès (`delay 0.0` entre lecture et écriture). Sous GNAT, `delay 0.0` cède
  aussi la main, et les tâches tournent de plus en parallèle sur deux cœurs.
- À l'intérieur d'une opération des formes `Concurrent` et `Multiple`, il n'y a aucun point de
  synchronisation entre la prise et le rendu du verrou : sous TLALOC, ces opérations sont atomiques de
  toute façon. Ce que les essais éprouvent là, ce sont les files d'entrées, les gardes, la terminaison et la
  mémoire partagée. **L'exclusion mutuelle elle-même n'est mise à l'épreuve sous TLALOC que là où le client
  tient le verrou** (`Semaphore`, `Monitor`, formes `Guarded`) ; pour `Concurrent` et `Multiple`, c'est
  GNAT, avec ses vrais fils, qui l'éprouve.

L'ordonnancement de TLALOC est déterministe : deux exécutions donnent la même trace. On fait varier les
entrelacements par la charge (nombre de tâches, nombre de valeurs).

## 2. Méthode

Chaque programme lit sa charge dans `charge.txt`, puis écrit un **bilan qui ne dépend pas de
l'ordonnancement** : effectifs, sommes, ordre des valeurs d'un même producteur, nombres exacts d'échecs
attendus, violations d'un invariant. Les lignes `INFO` (nombre de lecteurs simultanés vus, partage du
travail, débordements) dépendent de l'ordonnancement et ne sont pas comparées.

Banc `outils/booch_b07.py` : construction par TLALOC (un projet neuf par programme) et par GNAT ; pour
chaque charge, deux exécutions sous TLALOC et trois sous GNAT, délai externe de 120 s (10 s pour les
interblocages voulus). Verdicts : `IDENTIQUE` ; `BLOCAGE_COMMUN` (TLALOC annonce l'étreinte fatale, GNAT
dépasse le délai, même trace avant) ; `VARIABLE` (un même compilateur donne deux bilans) ; `ECART` ;
`DELAI`.

**Chaque essai a son témoin** : la même chose sans protection doit être vue fautive. Sans témoin, un bilan
juste pourrait venir d'un essai qui ne sait rien voir.

## 3. Primitives

| Programme | Essai | Charges | Résultat |
|---|---|---|---|
| `P01` | `Semaphore` : N tâches, K passages, lecture, `delay 0.0`, écriture | (2, 200), (4, 100), (8, 50) | compte juste, 0 violation ; identique à GNAT |
| `P02` | témoin : la même chose sans `Semaphore` | idem | mises à jour perdues, sous les deux compilateurs |
| `P03` | `Monitor` : L lecteurs vérifient un tableau qu'E écrivains remplissent en cédant la main ; un gardien compte | (2, 1, 50), (4, 2, 30), (8, 3, 20) | 0 violation, 0 lecture déchirée ; jusqu'à 8 lecteurs simultanés sous TLALOC, 6 sous GNAT ; identique |
| `P10` | témoin : la même chose sans `Monitor` | idem | violations et lectures déchirées vues, sous les deux |
| `P07` | terminaison : tableaux de sémaphores et de moniteurs dans un bloc répété | (2, 50), (8, 20) | chaque bloc se termine (alternative `terminate`) ; identique |
| `P12` | famine : des lecteurs lisent sans arrêt, un écrivain demande la main | (2, 1), (8, 10), (4, 50) | écrivain servi, aucun lecteur au plafond (100 000) ; identique |
| `P13` | famine : N tâches reprennent le sémaphore en boucle, une autre le demande | idem | obtenu, aucun plafond atteint ; identique |

## 4. Les 288 composants `Guarded`, `Concurrent`, `Multiple`

`outils/booch_b07f.py` écrit un programme par composant (96 de chaque forme ; 22 familles : piles, files,
doubles files, anneaux, sacs, ensembles, tables, chaînes). Charge `P C R K` :

- **Phase 1** : P producteurs insèrent chacun K valeurs `rang × 1000 + indice` (types discrets : les dix
  valeurs 0 .. 9 réparties entre eux) ; R lecteurs relèvent l'étendue, qui doit rester croissante et
  bornée. Contrôle sur une copie : effectif, somme, et **ordre par producteur** (pile et anneau :
  décroissant ; file et chaîne : croissant ; double file : selon le bout).
- **Phase 2** : C consommateurs retirent en concurrence.
  - `Concurrent`, `Multiple`, structures séquentielles : chacun retire jusqu'au premier `Underflow`
    (`Position_Error` pour une chaîne). Attendu : exactement N retraits et C échecs.
  - Sacs, ensembles, tables : chacun tente de retirer toutes les valeurs. Attendu : exactement N retraits et
    (C − 1) × N échecs (`Item_Is_Not_In_Bag`, `Item_Is_Not_In_Set`, `Domain_Is_Not_Bound`).
  - `Guarded` : le client prend le verrou, lit, cède la main (`delay 0.0`), retire, rend le verrou. Attendu :
    la somme consommée exacte. Témoin `P11` : sans `Seize`, la somme est fausse (toujours sous TLALOC, une
    fois sur deux ou trois sous GNAT, où la course demande que l'autre fil tombe dans la fenêtre).

| Charge (P, C, R, K) | Programmes | Exécutions | Identiques à GNAT | Bilans justes |
|---|---:|---:|---:|---:|
| (2, 2, 1, 30) | 288 | 1 440 | 288 | tous |
| (4, 3, 2, 25) | 288 | 1 440 | 288 | tous |
| (8, 4, 3, 12) | 288 | 1 440 | 288 | tous |

Aucune exception parasite, aucune lecture hors bornes, aucun blocage, aucun écart. Le travail est
réellement partagé entre consommateurs (ligne `INFO`, par exemple 34 et 33 retraits sur 100).

## 5. Tubes et gestionnaire de cellules

| Programme | Composant | Essai | Résultat |
|---|---|---|---|
| `Q01` | `Pipe_Bounded_Managed` (capacité 4) | P producteurs, C consommateurs à quota ; `Read` et `Write` temporisés ; reprise sur `Overflow` | lectures et somme justes, 0 désordre par producteur, 0 délai dépassé, tube vide ; débordements et reprises réels sous la plus forte charge ; identique |
| `Q02`, `Q03` | `Pipe_Unbounded_Managed`, `_Unmanaged` | idem | idem |
| `Q04` | `Storage_Manager_Concurrent` | N clients prennent des chaînes de M cellules, les marquent, cèdent la main, vérifient, les rendent ; T tours | 0 conflit, libérations exactes ; identique |

Charges : (1, 1, 200), (2, 2, 50), (4, 3, 30) pour les tubes ; (2, 10, 50), (4, 20, 30), (8, 5, 20) pour le
gestionnaire.

## 6. Interblocages étudiés

| Programme | Cas | TLALOC | GNAT | Nature |
|---|---|---|---|---|
| `P04` | `Release` sans `Seize` | étreinte fatale annoncée | bloqué (délai) | usage fautif |
| `P05` | deux `Seize` par la même tâche | idem | idem | le sémaphore n'est pas réentrant |
| `P06` | `Start_Writing` pendant sa propre lecture | idem | idem | l'écrivain attend un `Stop_Reading` que lui seul ferait |
| `P08` | `Copy (A, B)` et `Copy (B, A)` en même temps, forme `Concurrent` | bloqué dès le premier essai | parfois sur un essai, toujours sur 20 ou 500 | **défaut du source** |
| `P09` | idem, forme `Multiple` | idem | idem | **défaut du source** |

`Copy` des formes `Concurrent` prend le verrou de la source puis celui de la destination (`Multiple` : la
lecture de la source puis l'écriture de la destination). Deux copies de sens contraires prennent leurs
verrous dans un ordre contraire : interblocage classique. Il dépend de l'ordonnancement ; celui de TLALOC
le provoque à coup sûr, ce qui est permis. Dans les formes `Concurrent`, les autres opérations à plusieurs
objets prennent aussi leurs verrous dans l'ordre des paramètres (`Is_Equal` : gauche puis droite ; `Union` :
les deux sources puis la destination) et s'exposent de même. Dans les formes `Multiple`, `Is_Equal` ne prend
que des verrous de lecture, qui ne s'excluent pas : seules les opérations qui écrivent un objet en en
lisant un autre (`Copy`, `Union`, `Intersection`, `Difference`) s'exposent. Seul `Copy` a été essayé.

L'étreinte fatale est annoncée par TLALOC (« TASKING : ETREINTE FATALE, AUCUNE TACHE NE PEUT
S'EXECUTER ») et le programme s'arrête ; sous GNAT il reste bloqué. Même verdict : blocage.

## 7. Ce que B07 a trouvé

- **Dans TLALOC : rien.** Toutes les traces comparables sont identiques à GNAT, tous les bilans sont justes,
  aucune terminaison manquée, aucune famine.
- **Dans le source Booch** : l'interblocage de `Copy` croisé (et des autres opérations à deux objets) des
  formes `Concurrent` et `Multiple` ; les blocages déjà connus après une exception (`Number_Of` des sacs non
  gérés, `Copy` de chaînes vides) n'ont pas été retouchés ici.

Limites :

- L'exclusion mutuelle interne des formes `Concurrent` et `Multiple` n'est pas éprouvée sous TLALOC (§ 1) ;
  elle l'est sous GNAT, avec les mêmes bilans.
- Pas de préemption à éprouver : le noyau n'en a pas (choix de conception, LRM 9.8 le permet).
- Série ACVC tasking non rejouée dans cette session.
- x86-64 seulement.

## 8. Outils

- `outils/booch_b07.py <dir> <camp> [filtre] [sortie.tsv]` : banc (construction, charges, répétitions,
  délai, verdicts).
- `outils/booch_b07f.py <src> <dest> [famille…]` : générateur des 288 programmes de familles.
- `camp_booch/b07/` : `P01` à `P13`, `Q01` à `Q04`, écrits à la main ; `liste.tsv` en donne le genre et
  donc les charges.
