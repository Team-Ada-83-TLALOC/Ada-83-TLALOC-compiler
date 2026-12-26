# Plan de campagne TLALOC sur la Booch Components Library 1987 originale

**Version 0.1 — décembre 2026 — proposition de travail**

## 1. Objet et périmètre

Constituer une seconde suite de validation du compilateur Ada 83 TLALOC, complémentaire des ACVC 83, à partir de la bibliothèque historique de Grady Booch décrite dans *Software Components with Ada: Structures, Tools, and Subsystems* (1987, ISBN 0-8053-0609-9).

L'objectif n'est pas de moderniser Ada 83, mais de vérifier qu'une chaîne autonome contemporaine peut compiler, instancier et exécuter un corpus substantiel de logiciel conçu indépendamment d'elle. Les tests devront solliciter le front-end, DIANA, l'expander, le LLIR, BIND, TARGET_CODE et le runtime, ainsi que la gestion des bibliothèques de TLALOC.

Les ACVC restent la référence pour la conformité normative ; la bibliothèque Booch apporte une validation complémentaire par des usages réels et combinés du langage. Une compilation réussie ne constitue ni une validation fonctionnelle ni une certification de conformité.

## 2. Corpus historique

L'archive `booch_ada_83.tar.gz` contient les sources identifiées dans leurs en-têtes comme la version Ada 83 exacte décrite dans le livre. La distribution porte un copyright de 2000, distinct de la date de publication du livre. Les en-têtes mentionnent Vincent Marciante et Samuel T. Harris comme mainteneurs et AdaPower comme site de diffusion.

| Indicateur | Valeur |
|---|---:|
| Spécifications `.1.ada` | 501 |
| Corps `.2.ada` | 501 |
| Fichiers Ada | 1 002 |
| Lignes physiques, commentaires et lignes vides compris | 171 492 |
| Archive originale compressée | environ 284 Kio |

La distribution comprend `COPYING`. Les en-têtes indiquent la GPL version 2 ou ultérieure avec une exception spécifique : l'instanciation des génériques ou la liaison avec d'autres fichiers ne soumet pas, de ce seul fait, l'exécutable résultant à la GPL. Cette exception ne supprime pas les autres obligations éventuelles. Conserver intégralement les notices, la licence et l'attribution ; documenter les modifications et leurs auteurs. Vérifier également les conditions applicables aux archives de correction avant redistribution.

### 2.1. Répartition par famille

Comptage par préfixe de nom de fichier ; chaque couple spécification/corps compte pour un paquetage.

| Famille | Paquetages |
|---|---:|
| Deque | 104 |
| Queue | 104 |
| Map | 60 |
| Bag | 34 |
| Set | 34 |
| String | 27 |
| Ring | 26 |
| Stack | 26 |
| Tree | 22 |
| Graph | 14 |
| List | 11 |
| Autres | 39 |
| **Total** | **501** |

Les autres familles comprennent notamment les tris, recherches, outils de compression, conversions, gestionnaires de stockage, sémaphores, moniteurs et tris topologiques.

### 2.2. Axes de variation

Les noms des composants matérialisent plusieurs dimensions de conception : `Sequential`, `Concurrent`, `Guarded`, `Bounded`, `Unbounded`, `Managed`, `Unmanaged`, `Iterator`, `Noniterator`, ainsi que d'autres variantes propres aux familles. Il faut relever leurs contrats dans les spécifications plutôt que supposer que toutes les combinaisons existent ou ont la même sémantique.

Ces variantes constituent une occasion de mutualiser les scénarios de test, tout en conservant les différences de capacité, d'allocation, de propriété des objets et de synchronisation.

## 3. Corrections historiques

Les deux archives fournies sont des propositions alternatives pour le défaut 1 identifié par Samuel T. Harris. Elles ne doivent pas être appliquées successivement.

Le défaut concerne les chaînes non bornées : une chaîne vide peut être représentée par un pointeur nul ; certaines affectations de tranches déréférencent ce pointeur et provoquent `CONSTRAINT_ERROR`.

| Propriété | Proposition 1 (`c1p1d1`) | Proposition 2 (`c1p2d1`) |
|---|---|---|
| Corps de remplacement | 16 | 18 |
| Spécifications remplacées | 0 | 0 |
| Protection | Longueur de chaîne | Nullité du pointeur |
| Marque des lignes ajoutées | `--# STH` | `--#` |
| Philosophie | Cohérence des vérifications, évitement de traitements inutiles | Protection minimale des instructions fautives |

La proposition 2 est la candidate préférentielle, non une correction déjà validée. Son README précise que certaines corrections n'ont pas été complètement testées et que GNAT 3.12p ne détectait pas le défaut décrit.

Le README de la proposition 1 signale un second problème : une exception imprévue peut laisser un sémaphore acquis et entraîner un interblocage lors d'une opération ultérieure. Il signale aussi que d'autres composants agrégats pourraient présenter des défauts analogues. Ces risques doivent faire l'objet de campagnes séparées, sans modifier silencieusement le corpus historique.

Conserver trois états indépendants : original, original + proposition 1, original + proposition 2. Exécuter les mêmes tests sur chacun. Rechercher notamment les chaînes vides en source et destination, concaténations, copies, insertions et suppressions aux limites, selon les opérations réellement exposées. Tester les opérations après une exception dans un processus isolé avec délai maximal.

## 4. Organisation du dépôt

Nom proposé : `Ada-83-TLALOC-components`.

```text
README.md
COPYING
upstream/              # sources originales et provenance
corrections/           # propositions historiques et différences
projects/              # projets TLALOC, catalogues générés localement
tests/                # tests Ada 83 (sans dépendance Ada 95)
   functional/
   generics/
   memory/
   exceptions/
   tasking/
   regressions/
benchmarks/
tools/                 # pilotage, inventaire et collecte des résultats
reports/               # résultats datés et synthèses
```

Les chemins sont indicatifs. Importer l'original dans un commit dédié, puis créer deux branches ou références indépendantes pour les corrections. Ne pas reformater, renommer ni convertir les fins de ligne des sources historiques dans le commit d'import. Si GNAT exige une convention de nommage différente, générer une copie de travail ou une configuration de nommage sans altérer l'original.

Les catalogues `ADA__LIB.CAT`, arbres DIANA, FINC et exécutables sont des produits de construction, à séparer du corpus versionné. Conserver les journaux d'échec et les manifestes de construction. Ne pas réutiliser une bibliothèque compilée entre variantes ou versions incompatibles du compilateur.

## 5. Protocole général

1. Identifier précisément le commit TLALOC, le runtime, l'archive Booch, la cible et les paramètres mémoire.
2. Créer un projet propre et son `ADA__LIB`, déclarer le runtime comme bibliothèque parente.
3. Charger les sources avec `LOAD`, sans imposer artificiellement leur ordre de dépendance.
4. Examiner `MAKE /LIST`, puis exécuter `MAKE` sans unité principale pour construire la bibliothèque.
5. En cas d'échec, enregistrer le diagnostic complet et isoler la fermeture transitive de dépendances du composant concerné. Continuer les familles indépendantes ; distinguer les échecs directs des unités bloquées par dépendance.
6. Construire les programmes de test dans des projets descendants de la bibliothèque Booch. Utiliser `MAKE TEST_...`, puis exécuter les binaires sous surveillance.
7. Reproduire les anomalies avec GNAT en mode Ada 83 (`-gnat83`), contrôles activés, puis vérifier leur interprétation dans le manuel de référence Ada 83. GNAT est un comparateur, pas un oracle absolu.
8. Réduire les anomalies TLALOC à un cas autonome, l'intégrer à la suite de régression du compilateur et rejouer le test Booch initial après correction.

Le pilotage peut initialement être réalisé en shell ou Python ; les programmes de test et les modèles de référence fonctionnels doivent rester en Ada 83. Un pilote Ada 83 autonome pourra être développé ultérieurement.

### 5.1. Exemple de session TLALOC

Depuis le répertoire `bin` du compilateur, avec les chemins adaptés à l'installation :

```text
PROJECT /chemin/booch
PARENT /chemin/TLALOC/PROJECTS/runtime
LOAD src/stack_sequential_bounded_managed_noniterator.1.ada
LOAD src/stack_sequential_bounded_managed_noniterator.2.ada
MAKE /LIST
MAKE
LIST /DEPEND
EXIT
```

Le projet doit préalablement contenir `ADA__LIB`. Générer ensuite les commandes LOAD à partir de l'inventaire complet. Pour les tests, créer un autre projet avec la bibliothèque Booch comme parent. Vérifier les codes de retour **et** les diagnostics : ne pas considérer la seule existence d'un exécutable comme preuve de réussite, car il pourrait provenir d'une construction antérieure.

## 6. Campagnes de validation

| ID | Objet | Critère de sortie |
|---|---|---|
| B00 | Inventaire et environnement | Corpus, licence, empreintes et configuration identifiés |
| B01 | 501 spécifications | Chaque unité acceptée ou anomalie documentée |
| B02 | 501 corps | Chaque corps accepté ou anomalie documentée |
| B03 | Instanciations génériques | Chaque générique de bibliothèque exercé, paramètres et dépendances recensés |
| B04 | Fonctionnalités séquentielles | Contrats et invariants testés par famille |
| B05 | Mémoire | Cycles d'allocation/libération, limites et stabilité évalués |
| B06 | Exceptions | Cas limites et exceptions attendues vérifiés |
| B07 | Concurrence | Exclusion mutuelle, progression, interblocages étudiés |
| B08 | Corrections historiques | Comparaison original/P1/P2 et absence de régression observée |
| B09 | Performances | Mesures reproductibles TLALOC/GNAT |
| B10 | Multicible | Résultats distincts de génération et d'exécution par architecture |

B01 et B02 sont des objectifs de couverture, pas nécessairement deux passes physiques strictes : certaines dépendances de génériques peuvent imposer la disponibilité d'un corps avant la compilation d'une autre unité. Respecter l'ordre calculé et enregistrer les blocages.

### B01–B03 — Compilation et généricité

Établir le graphe des dépendances et la liste des génériques de bibliothèque, ainsi que des sous-programmes génériques imbriqués (notamment `Iterate`). Ne pas confondre compilation d'un corps générique et génération du code d'une instance.

Tester plusieurs catégories de paramètres effectifs lorsque les contrats le permettent : types scalaires, énumérations, records, types privés, tableaux contraints, opérations formelles, objets génériques. Vérifier l'indépendance de deux instances et de deux objets, l'élaboration, les représentations, les contraintes et la propagation des exceptions.

### B04 — Fonctionnalités

| Famille | Scénarios principaux |
|---|---|
| Stack | LIFO, copie, vidage, profondeur, saturation |
| Queue / Deque / Ring | FIFO, extrémités, bouclage, ordre et capacité |
| List | Insertion, suppression, parcours, limites et positions invalides |
| Bag / Set | Multiplicités, appartenance, union, intersection, différence |
| Map | Association, recherche, remplacement, suppression |
| Tree / Graph | Parcours, insertion, suppression, relations et invariants documentés |
| String | Chaînes vides, tranches, concaténations, bornes |
| Tris / recherches | Ordre, conservation des éléments, doublons, entrée vide si autorisée |
| Iterator | Visites, ordre contractuel, arrêt anticipé, exceptions du callback |

Utiliser de petits modèles de référence indépendants (tableaux, compteurs, séquences) et des séquences pseudo-aléatoires à graine enregistrée. Comparer après chaque opération, pas seulement à la fin. Ne pas imposer un ordre de parcours ou une stabilité de tri que le contrat ne garantit pas.

### B05–B06 — Mémoire et exceptions

Exercer les structures bornées à capacité minimale et maximale, les structures non bornées sur des cycles prolongés, les copies et vidages répétés, ainsi que les opérations de libération prévues par les contrats. Rechercher les alias involontaires et références pendantes. Mesurer RSS et, si possible, les allocations vivantes ; une RSS stable ou croissante ne suffit pas à démontrer l'absence ou la présence d'une fuite.

Tester les exceptions nommées par les composants et les contrôles du langage, notamment `CONSTRAINT_ERROR` et `STORAGE_ERROR` dans des conditions contrôlées. Vérifier l'état après échec selon le contrat, sans présumer une garantie transactionnelle non documentée. Isoler les tests destructifs et limiter mémoire et durée.

### B07 — Tasking

Commencer par les primitives de sémaphore et moniteur, puis les variantes `Guarded` et `Concurrent` selon leurs contrats. Construire des tests à plusieurs tâches avec barrières ou rendez-vous, producteurs/consommateurs, vérification de conservation des données et d'exclusion mutuelle. Tester l'exception suivie d'une nouvelle opération sur le même objet.

Prévoir une surveillance externe avec timeout et collecte des diagnostics. Répéter avec plusieurs ordonnancements et charges ; distinguer interblocage, famine, lenteur et défaut de terminaison. Un timeout est un symptôme, non une preuve suffisante d'interblocage. Ne pas supposer que les variantes séquentielles sont sûres en accès concurrent.

### B08 — Corrections historiques

Reproduire d'abord le défaut sur l'original, comparer les deux propositions, puis vérifier les cas non vides et les autres opérations. Consigner séparément les résultats des variantes concurrentes et les blocages consécutifs aux exceptions. Les tests historiques mentionnés dans les README ne sont pas inclus dans les trois archives étudiées ; les retrouver si possible ou écrire des tests indépendants.

### B09 — Performances

Mesurer séparément le temps de compilation, BIND/CODE, taille ELF sur disque, taille mémoire virtuelle, RSS maximale, temps d'exécution, débit d'opérations et, si disponible, compteurs matériels. Comparer les mêmes algorithmes, données, contrôles et conditions de compilation ; documenter les options d'optimisation, le processeur, la fréquence et le système. Répéter les mesures et publier médiane et dispersion. Ne pas confondre réservation virtuelle et consommation physique.

### B10 — Multicible

Commencer sur Linux x86-64, puis ARM64 et RISCV64. Réutiliser les unités indépendantes de la cible lorsque TLALOC le permet. Vérifier le format ELF, puis exécuter réellement sur matériel ou émulateur approprié. Un ELF reconnu par `file` ne constitue pas un test d'exécution. Enregistrer les limitations de l'émulation et du runtime par cible.

À terme, sélectionner des charges adaptées à TAHX et TAPX : indexation, accès indirects, récursivité, allocation, localité mémoire, synchronisation. Les composants nécessitant un runtime non disponible sur ces cibles devront être marqués non applicables, et non déclarés en échec.

## 7. Traçabilité et qualification des anomalies

Chaque résultat doit identifier : campagne, composant, variante du corpus, test, commit TLALOC, runtime, cible, options, graine, résultat attendu et observé, durée, code de retour, signal éventuel, journal et reproduction minimale.

Statuts recommandés : `PASS`, `FAIL`, `BLOCKED`, `TIMEOUT`, `NOT_RUN`, `NOT_APPLICABLE`. Une anomalie connue du corpus reste un échec attendu documenté, pas un succès silencieux. Distinguer les compteurs de compilation, d'instanciation et d'exécution.

Classer les causes après investigation : source Booch, analyse syntaxique/sémantique, généricité/expander, bibliothèque et obsolescence, BIND/élaboration, LLIR/TARGET_CODE, runtime mémoire/exceptions/tasking, environnement, test incorrect, indéterminé.

Publier une matrice par famille et variante, avec numérateur et dénominateur explicites. Une unité bloquée ne doit pas être comptée comme un défaut indépendant du compilateur. Rejouer les tests déjà réussis à chaque correction significative de TLALOC.

## 8. Premier résultat expérimental

Lors de l'essai exploratoire précédemment rapporté, le composant original `STACK_SEQUENTIAL_BOUNDED_MANAGED_NONITERATOR` a été compilé sans modification de ses sources : spécification 26 ms, corps 36 ms. Un programme d'essai instancié avec INTEGER a été compilé en 48 ms et a exercé PUSH, POP, COPY, CLEAR, IS_EQUAL, DEPTH_OF, TOP_OF, IS_EMPTY et les exceptions de pile.

```text
OVERFLOW OK
UNDERFLOW OK
BOOCH STACK OK
```

Code de retour rapporté : 0. Ces durées sont des observations exploratoires, non des benchmarks. La compilation et l'exécution des autres composants ne sont pas acquises.

Limitation de l'environnement : la réservation ELF initiale de 16 Gio a nécessité une adaptation expérimentale du champ `p_memsz` à 2 Gio sur des copies des exécutables x86-64. Cette modification n'est pas une configuration de production validée ; elle peut être dangereuse si le runtime accède au-delà de la zone réduite. Pour la campagne officielle, préférer un environnement compatible avec les binaires originaux ou une taille mémoire explicitement supportée par TLALOC. Ne pas mélanger les mesures de binaires modifiés et non modifiés.

## 9. Ordre de réalisation recommandé

- **Jalon M0 :** import historique, licence, inventaire, pilote reproductible, reprise du test de pile.
- **M1 :** compilation du corpus et traitement des premiers blocages du compilateur ; conservation de tous les cas réduits.
- **M2 :** instanciations et tests séquentiels, en commençant par Stack, Queue, Deque, puis Bag, Set et Map.
- **M3 :** chaînes, structures dynamiques, mémoire, exceptions et comparaison des corrections historiques.
- **M4 :** tasking, sémaphores, moniteurs et tests de progression.
- **M5 :** performances, compilation croisée et exécution sur les différentes cibles.

À chaque jalon, publier les résultats positifs et négatifs, les limitations et les anomalies ouvertes. La clôture de la campagne suppose que chaque élément du périmètre possède un statut explicite, que les régressions sont rejouables et que les résultats sont reproductibles. Ne pas fixer a priori une durée ou annoncer une conformité complète.

## 10. Provenance et empreintes des archives

Archives fournies par le responsable de TLALOC ; inventaire et empreintes calculés sur les fichiers reçus. Les empreintes identifient ces copies, sans constituer une authentification indépendante de leur provenance historique.

- `booch_ada_83.tar.gz` : `ed750aa46806e4422b5cda0336ece78989bbcbc80fd4159b8b54a22c93909db4`
- `booch_ada_83_c1p1d1.tar.gz` : `76f331e07a62b70db63159ab065a5d8a42edb0f5c52a0ea4fdaf8b3ce17a46d6`
- `booch_ada_83_c1p2d1.tar.gz` : `71fa6a486715146d4cb71cc71c7a1081a4b7febfb02fe28428b2de43824c147f`
- `tlaloc_quickstart.tar.gz` : `82a378d7bade77ad1cb20b92e035ad19b1a3a82f3770f6fd2a21c3ba0e049e9f`

Références de travail : livre de Grady Booch (1987), notices et COPYING de la distribution Ada 83, README des deux propositions de correction, Quickstart with TLALOC under Linux (sessions du 10 décembre 2026, commit 642dcf3 indiqué dans le guide), manuel de référence ANSI/MIL-STD-1815A et suite ACVC 83. Le commit exact du binaire fourni doit être confirmé avant une campagne officielle.

**Principe directeur : préserver le corpus historique, corriger TLALOC lorsque le langage l'exige, et documenter séparément les défauts de la bibliothèque.**
