# Campagne Booch 1987 — B08 (corrections historiques)

*13 décembre 2026. Complète `claude/campagne_booch_m0_m1.md`. Compilateur : dépôt `c77f62b`, point fixe
`Th2 = Th3`. Oracle : GNAT 14.2, `-gnat83 -gnato -gnatE`. Livré : `lot_B08.zip`.*

## 1. Les deux archives

| Archive | Auteur | Corps fournis | Test choisi |
|---|---|---:|---|
| `booch_ada_83_c1p1d1` (proposition 1) | Samuel T. Harris | 16 | `the_length /= 0`, sur l'opérande qu'il juge utile ; lignes marquées `--# STH` |
| `booch_ada_83_c1p2d1` (proposition 2) | Vincent Marciante | 18 | `the_items /= null`, de préférence sur le paramètre `in` ; strict minimum ; lignes marquées `--#` |

Les deux corrigent le même défaut, « Defect 1 » : dans les 18 formes `String_*_Unbounded_*`, une chaîne vide a un
pointeur nul, et plusieurs opérations affectent une tranche à travers ce pointeur. Résultat :
`CONSTRAINT_ERROR`. Les spécifications ne changent pas.

**La proposition 1 omet les deux formes `String_Sequential_Unbounded_Controlled_*`**, qui ont le même défaut ;
la proposition 2 les traite.

Le code de test de Harris, annoncé « at AdaPower » dans les deux README, n'a pas été retrouvé : la copie
archivée de la page AdaPower ne donne que les intitulés de ses rubriques. Les essais ci-dessous sont
indépendants.

## 2. Pourquoi les deux tests sont équivalents

Dans les trois gestions de mémoire, `Set (S, 0, …)` remet le pointeur à nul (`Free` ou `:= null`), et
`Clear` et `Delete` passent par `Set`. Une chaîne neuve a un pointeur nul. Donc, à tout instant,
**longueur nulle ⇔ pointeur nul** : tester l'un ou l'autre revient au même, et le choix de la proposition 2
(tester l'opérande `in`) est sûr. Les essais le confirment : les trois façons d'obtenir une chaîne vide
(neuve, `Clear`, `Delete` de tout) se comportent partout de même.

## 3. Méthode

`outils/booch_b08.py` écrit un programme par forme (`Z01` à `Z18`), instancié sur `CHARACTER` et
`STANDARD.STRING`. Matrice de 224 essais : `Copy`, `Prepend`, `Append`, `Insert`, `Replace` avec une chaîne
(4 états de la source × 4 de la destination) ou une sous-chaîne (`""` ou `"xy"`), `Is_Equal`,
`Is_Less_Than`, `Is_Greater_Than` dans les deux formes, et `Clear`, `Delete`, `Length_Of`, `Is_Null`,
`Item_Of`, `Set_Item`, `Substring_Of` (deux formes). États : neuve, vidée par `Clear`, vidée par `Delete`,
non vide. Chaque essai part d'objets neufs et écrit l'exception, le résultat, puis l'état des deux chaînes.

Formes `Concurrent` et `Multiple` : l'état est lu par une tâche de contrôle, avec un délai de 0,3 s, qui lit
la source, la destination, puis les vide (ce qui demande le verrou d'écriture). Si elle reste bloquée, on
note l'étape : c'est un **blocage consécutif à l'exception**. Chaînes et tâche de contrôle sont créées par
allocateur, pour qu'un objet bloqué ne retienne pas la suite. Une tâche appelante en rendez-vous ne peut pas
être avortée avant la fin de celui-ci (LRM 9.10), et `Start_Writing` de `Monitor` attend à l'intérieur du
rendez-vous.

Le même programme est construit contre trois bibliothèques (original, P1, P2), par TLALOC et par GNAT. Pour
P1, les deux formes `Controlled` gardent le corps d'origine. Banc : `outils/booch_b08_banc.py` ; analyse :
`outils/booch_b08_analyse.py`.

## 4. Résultats

### Le défaut, sur l'original

Dans chacune des 18 formes, **52 essais sur 224 lèvent `CONSTRAINT_ERROR`**, sous les deux compilateurs :

| Opération | Cas en échec |
|---|---|
| `Copy`, `Prepend`, `Append` d'une chaîne | source vide, quelle que soit la destination (12 chacun) |
| `Insert`, `Replace` d'une chaîne | source vide, destination non vide (3 chacun ; destination vide : `Position_Error`, normal) |
| `Copy` d'une sous-chaîne `""` | toute destination (4) |
| `Prepend`, `Append` d'une sous-chaîne `""` | destination vide (3 chacun) |

Toutes les autres opérations sont saines, en particulier les comparaisons, `Substring_Of` et `Delete`.

### Les corrections

| | Essais | Résultat |
|---|---:|---|
| corrigés par les deux propositions | 832 | plus d'exception ; résultat juste (ajouter, préfixer, insérer ou remplacer par du vide laisse la destination intacte ; copier du vide la vide) |
| corrigés par la proposition 2 seulement | 104 | les deux formes `Controlled`, que P1 ne fournit pas |
| inchangés | 3 096 | original, P1 et P2 identiques : **aucune régression observée** |
| autre différence entre P1 et P2 | **0** | |

Sur les 4 032 essais, les deux propositions donnent exactement le même résultat partout où toutes deux
s'appliquent.

### Les blocages consécutifs (formes `Concurrent` et `Multiple`)

| | Original | P1 | P2 |
|---|---:|---:|---:|
| objets bloqués, par forme | **52** (un par `CONSTRAINT_ERROR`) | 0 | 0 |

- `Concurrent` : les deux verrous restent pris. Pour les opérations à deux chaînes, la source devient
  illisible (42) ; pour les opérations sur une sous-chaîne, la destination (10).
- `Multiple` : la source reste lisible (son verrou de lecture traîne, mais n'exclut pas les lecteurs) ; la
  destination devient illisible (verrou d'écriture jamais rendu), dans les 52 cas.
- Les `Position_Error` de la matrice rendent bien leur verrou : seul `CONSTRAINT_ERROR` échappait aux
  traite-exceptions.

C'est ce que le README de la proposition 1 annonçait. Aucune des deux ne pose de traite-exception de repli
(« fail-safe ») : le défaut général demeure pour toute exception imprévue. B06 en a trouvé un autre exemple,
`Number_Of` des sacs non gérés.

### TLALOC contre GNAT

Les 54 combinaisons programme × variante donnent des traces identiques. Seul l'arrêt diffère dans les 8
originaux `Concurrent` et `Multiple` : après avoir écrit tout son bilan, le programme garde des tâches
bloquées. TLALOC annonce l'étreinte fatale et s'arrête ; GNAT reste bloqué jusqu'au délai. Même verdict.

Observation sur TLALOC, sans défaut : une bibliothèque enfant ne peut pas redéfinir une unité de sa parente
(« UNIT … IS ALREADY IN PARENT LIBRARY »). Les variantes sont donc des copies complètes de la bibliothèque
Booch, dans lesquelles les corps corrigés ont été recompilés.

## 5. Conclusion

- Le défaut est reproduit tel que décrit, dans les 18 formes.
- Les deux propositions le corrigent correctement, sans régression observée, et donnent les mêmes
  résultats. **La proposition 2 est préférable** : elle couvre les 18 formes (P1 en oublie deux) et ne
  touche que les affectations dangereuses.
- Ni l'une ni l'autre ne règle le problème général des verrous non rendus après une exception imprévue dans
  les formes `Concurrent` et `Multiple`.
- Pour TLALOC : aucun écart.
