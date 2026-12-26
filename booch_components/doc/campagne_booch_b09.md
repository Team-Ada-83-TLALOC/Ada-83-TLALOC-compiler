# Campagne Booch 1987 — B09 (performances, premier regard)

*13 décembre 2026. Complète `claude/campagne_booch_m0_m1.md`. Un coup d'œil, pas une campagne exhaustive : les
données de B05 (414 programmes) et huit bancs ciblés. Il en sort un lot de performance (`BLKMOV`) et une
anomalie ouverte (A21, co-pile). Livré : `lot_B09.zip`.*

## 1. Conditions

| | |
|---|---|
| Machine | Intel Xeon 2,1 GHz, 2 cœurs, Linux 6.18 (zone de travail en nuage : temps indicatifs) |
| TLALOC | `c77f62b` (lots jusqu'à A20) ; colonne « + `rep movsb` » : le même avec le lot B09 `BLKMOV` (§ 5) |
| GNAT | 14.2, `-gnat83 -gnato -gnatE`, en `-O0` (conditions de B03 à B08) et en `-O2` |
| Contrôles | actifs des deux côtés (TLALOC n'a pas d'option pour les ôter ; GNAT : contrôles par défaut et débordements par `-gnato`) |
| Mesure | `outils/lanceur` (code de retour, RSS maximale, temps écoulé) ; 5 exécutions, médiane [min – max] ; mémoire virtuelle de pointe relevée dans `/proc` pendant une sixième exécution |
| Validité | chaque banc écrit une somme de contrôle : identique sur les quatre chaînes |

## 2. Vue d'ensemble : les 414 programmes de B05

Une seule exécution par programme, démarrage compris (10 000 cycles). Rapport des temps TLALOC / GNAT `-O0` :

| Formes | Programmes | Médiane | Quartiles |
|---|---:|---:|---|
| `Sequential` | 80 | 2,30 | 0,85 – 4,17 |
| `Guarded` | 85 | 1,17 | 0,83 – 2,93 |
| `Concurrent` | 96 | 0,98 | 0,49 – 1,23 |
| `Multiple` | 96 | 0,95 | 0,52 – 1,19 |

Mémoire résidente à 1 000 cycles : médiane 428 Ko sous TLALOC, 2 372 Ko sous GNAT.

## 3. Bancs ciblés

Temps médians en secondes ; entre crochets, le rapport à TLALOC actuel.

| Banc | Charge | TLALOC | + `rep movsb` | GNAT `-O0` | GNAT `-O2` |
|---|---|---:|---:|---:|---:|
| `K01` `Quick_Sort` | 3 × 200 000 entiers | 0,41 | 0,43 | 0,12 [3,4] | 0,06 [6,8] |
| `K02` `Heap_Sort` | idem | 0,71 | 0,67 | 0,17 [4,2] | 0,09 [7,9] |
| `K03` `Shell_Sort` | idem | 1,29 | 1,28 | 0,18 [7,2] | 0,09 [14] |
| `K04` `Binary_Search` | 10⁶ recherches, une sur deux lève `Item_Not_Found` | 0,75 | 0,75 | 1,10 [0,68] | 1,06 [0,71] |
| `K05` `Map_Simple_Noncached` | 100 × (20 000 liaisons, lectures, déliaisons) | 0,92 | 0,95 | 0,29 [3,2] | 0,09 [10] |
| `K06` file bornée | 10⁶ entrées et sorties | 3,90 | **0,70** | 0,03 | 0,03 |
| `K07` `Semaphore` | 2 tâches × 10⁵ prises et rendus | 0,39 | 0,38 | 6,05 [0,06] | 6,10 [0,06] |
| `K08` récursion, sans Booch | 5 × FIB (32) | 0,30 | 0,30 | 0,11 [2,7] | 0,02 [15] |

Ce qu'on en retient :

- **Calcul ordinaire** (tris, table, appels) : TLALOC est 3 à 7 fois plus lent que GNAT sans optimisation,
  7 à 15 fois plus lent qu'en `-O2`. Le code de TLALOC passe par la pile de travail (LLIR à pile) et n'est pas
  optimisé : c'est l'ordre de grandeur attendu.
- **Exceptions** (`K04`) : TLALOC est plus rapide que GNAT. Lever et rattraper une exception lui coûte peu ;
  GNAT déroule par tables, ce qui est gratuit tant qu'on ne lève pas, mais cher à chaque levée.
- **Tâches** (`K07`) : TLALOC est 16 fois plus rapide. Ses coroutines commutent sans le système ; GNAT
  passe par les fils et les verrous du système.
- **Copies de blocs** (`K06`) : défaut de performance trouvé et corrigé, § 5.

## 4. Taille et mémoire

| | TLALOC | GNAT |
|---|---|---|
| ELF des bancs | 200 – 320 Ko | 1,4 – 1,8 Mo |
| RSS maximale | 0,25 – 1 Mo | 1,8 – 2,6 Mo |
| mémoire virtuelle de pointe | **16,9 Go**, toujours | 3 – 4 Mo ; 140 Mo avec deux tâches (piles des fils) |

Les 16,9 Go de TLALOC sont une **réservation**, pas une consommation : la co-pile de 16 Gio (`MAP_NORESERVE`)
et les 128 Mio du tas (lot A20). La consommation réelle est la RSS. Conséquence pratique, déjà notée : une
limite `ulimit -v` inférieure à 17 Go empêche un programme TLALOC de démarrer.

## 5. Défaut de performance : `BLKMOV` octet par octet — lot livré

`K06` (la file bornée de Booch décale tout son tableau à chaque `Pop`) était 130 fois plus lent que GNAT. Un
micro-banc (`K09`, tranche de 1 000 entiers copiée 10⁶ fois) isole la cause : **7,8 ns par élément**, contre
0,04 ns pour GNAT. `BLKMOV` copiait par `lodsb ; stosb ; loop`.

Le lot B09 `BLKMOV` le remplace par `rep movsb`, même opération au sens de l'architecture (copie montante,
octet par octet, même état final des registres, même résultat en cas de recouvrement), dans les mêmes 5
octets. Ni LLIR ni la table des longueurs ne changent.

| Mesure | Avant | Après |
|---|---:|---:|
| `K09` sans recouvrement | 7,78 s | 0,08 s |
| `K09` recouvrement vers le bas (8 octets) | 7,69 s | 1,28 s |
| `K09` recouvrement vers le haut (temporaire) | 18,4 s | 2,23 s |
| `K06` file bornée | 3,90 s | 0,70 s |
| autocompilation (runtime et TLALOC) | 1 min 48 | 1 min 34 |

Quand source et destination sont très proches, le processeur revient de lui-même à une copie prudente : la
file bornée reste 23 fois plus lente que sous GNAT, qui choisit une copie descendante. Le reste demanderait un
`BLKMOV` descendant, donc une décision sur LLIR.

Validation du lot :

| Contrôle | Résultat |
|---|---|
| point fixe | trois générations, `Tb2 = Tb3` |
| ACVC série C hors tasking | 1 892 `PASSED`, aucun verdict changé par rapport à A20 |
| ACVC série B | 1 156 `B_PASSED`, aucun verdict changé |
| témoins | 19 / 19, plus `blkmov1` (copies de 0 à 1 000 éléments, 1 et 4 octets, recouvrements à toutes les distances de 1 à 9 ; `PASSED` sous GNAT et sous TLALOC avant et après) |
| Booch | recompilation 1 002 / 1 002 ; B03 à B06 : toutes les traces identiques à celles d'avant le lot (B03 496, B04 388 + 62 + 13 + 17, B05 828 + 72, B06 414 + 32) ; mémoire de B05 classée de même |

AArch64 et riscv64 ne sont pas touchés : leur `BLKMOV` n'a pas d'instruction de copie par blocs.

## 6. Anomalie A21 (ouverte) : temporaires de co-pile dans une boucle

Mesuré par `K10`, 100 000 tours d'une boucle dans un même cadre :

| Temporaire | RSS TLALOC | RSS GNAT |
|---|---:|---:|
| concaténation de 1 000 caractères | 100 Mo | 1,8 Mo |
| fonction qui rend un tableau de 1 000 entiers | 390 Mo | 1,7 Mo |
| tranche recouvrante vers le haut (temporaire du lot 88) | 390 Mo | 1,8 Mo |

La croissance est linéaire. C'est le contrat de la co-pile (lot 74, « contrat d'évasion n° 147 ») : un
temporaire ou un résultat qui s'évade n'est rendu qu'à la sortie du cadre, par `UNLINKR`. LLIR V8 n'a aucune
instruction pour rendre la co-pile en cours de cadre. De plus, `CO_VAR` n'a pas de contrôle de limite (faute
135) : une boucle assez longue dépasserait la réserve de 16 Gio et mourrait d'une faute de segmentation au lieu
de `STORAGE_ERROR`. (Les échecs ACVC `CB1010C` et `CB1010D`, d'abord attribués ici à la co-pile, viennent en
fait de la pile de travail de 4 Mio, qui déborde bien avant : faute 133, non contrôlée.)

**Suite (13 décembre)** : décision de ne faire pour l'instant que le contrôle de limite (piste 1) ; lot A21,
`claude/conception_lot_booch_a21.md`. En le validant, B09 a trouvé A22 : la taille en bits d'un type tableau
est rangée sur 32 bits, et un objet de 256 Mio ou plus reçoit une taille tronquée.

Pistes, à décider :

1. **Contrôle de limite dans `CO_VAR`**, comme A20 pour le tas (bloc aligné, faute 136 → 135) : le programme
   reçoit `STORAGE_ERROR` au lieu de mourir. Sans changer LLIR. Ne règle pas la croissance.
2. **Réutiliser le temporaire** d'un même site dans un même cadre (copie recouvrante, concaténation) : règle
   une partie des cas, pas les résultats de fonction.
3. **Rendre la co-pile à chaque tour de boucle** : demande une instruction LLIR (marquer puis rétablir `CSP`),
   ou de faire du corps de boucle un cadre à part entière. C'est la vraie correction, et elle touche LLIR ou
   l'organisation des cadres.

## 7. Non mesuré

- Compteurs matériels (pas d'accès dans la zone de travail).
- AArch64 et riscv64 (B10).
- `BLKCMP` (égalité de tableaux) garde sa boucle octet par octet ; `repe cmpsb` n'est pas accélérée par les
  processeurs actuels, une comparaison par mots se ferait à part.
- Compilation : construction d'un banc (catalogue Booch, instances, édition des liens) 2,5 – 3 s sous TLALOC,
  0,3 – 0,4 s sous GNAT ; bibliothèque Booch complète (1 002 sources, un processus par source) 2 min 51.
