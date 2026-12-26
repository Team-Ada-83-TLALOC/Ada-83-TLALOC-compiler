# Passation — rejouer les tests Booch, réorganiser le système de test et le dépôt

*14 décembre 2026. Écrite à la fin de la session qui a mené les campagnes B00 à B09 et les lots A2 à A22, pour une
session neuve chargée de réorganiser les tests. Elle dit comment les tests ont été faits, ce qu'il faut garder pour
les rejouer, et ce qui pèse dans le dépôt. Résultats des campagnes : `claude/campagne_booch_m0_m1.md`,
`campagne_booch_b05_b06.md`, `_b07.md`, `_b08.md`, `_b09.md`. Archive jointe : `tests_booch_reference.zip`.*

## 1. Le principe, en cinq lignes

1. **GNAT 14.2 est l'oracle** (`-gnat83 -gnato -gnatE`). Un programme d'essai ne contient pas de résultat attendu :
   il écrit une trace, une ligne par pas, exception comprise. La trace de TLALOC est comparée à celle du même
   programme construit par GNAT.
2. **Les programmes sont engendrés** par des scripts Python à partir des spécifications Booch (un programme par
   composant, un scénario par famille). Les générateurs sont déterministes : pas de tirage au hasard.
3. **Un projet TLALOC neuf par programme**, dont la parente est la bibliothèque Booch compilée, dont la parente est
   le runtime. C'est obligatoire : anomalie A1 (pilote en session longue) et lenteur d'un catalogue qui grossit ; voir la note en §10 ci-dessous.
4. **Non-régression sans GNAT** : une fois les traces de référence gardées, rejouer un lot consiste à comparer les
   nouvelles traces de TLALOC à celles de la campagne précédente (`booch_tout.sh`). GNAT ne sert qu'à créer la
   référence d'un programme nouveau, et pour B07 dans sa forme actuelle.
5. **Les sources Booch ne sont jamais modifiés.**

## 2. La chaîne, de bas en haut

| Étage | Comment | Durée ici (2 cœurs) |
|---|---|---|
| compilateur | `outils/gen.sh` : `gen <exe> <étiquette>` construit le runtime `rt_<étiq>` puis `T<étiq>.exe` (fichiers d'ordres `rt2.cmd`, `mk2.cmd`). Point fixe : trois générations, les deux dernières identiques. **Le script vide ses répertoires avant chaque génération** (sans cela des unités d'une génération antérieure sont réutilisées, voir `conception_lot_booch_a22.md` § 4) | 2 à 3 min par génération |
| répertoire de campagne | `<camp>/tlaloc_bin/` (copie de `bin`, avec le `TLALOC.x86exe` à essayer), `<camp>/rt/ADA__LIB` (son runtime), `<camp>/booch/` (bibliothèque Booch), `<camp>/make_list.log` | — |
| bibliothèque Booch | projet `<camp>/booch` de parente `<camp>/rt`, sources dans `<camp>/booch/src` ; `outils/camp_booch.py <camp>` fait un `COMPILE` par source, **un processus par source**, dans l'ordre de `make_list.log` (sorti une fois pour toutes par `MAKE /LIST`) ; résultat dans `<camp>/resultats_compil.tsv` : 1 002 `OK` attendus | 3 à 5 min |
| programmes d'essai | `PROJECT /tmp/…`, `PARENT <camp>/booch`, `LOAD prog.ada`, `MAKE PROG` ; exécutable `ADA__LIB/PROG.x86exe` ; lancé sous `timeout` | voir § 3 |

Le pilote lit ses ordres sur l'entrée standard, se lance depuis le répertoire de son binaire, avec
`ulimit -s 1048576`. Le catalogue d'un projet garde le **chemin absolu** de sa parente (ligne `L` de `ADA__LIB.CAT`) :
une bibliothèque compilée ne se déplace pas, elle se recompile.

## 3. Les séries

2 205 programmes, 362 569 lignes d'Ada engendrées. Chaque répertoire de série contient les `.ada` et une
`liste.tsv` (programme, composant, famille, `GENERE`, nombre de pas) que lisent les lanceurs.

| Série | Programmes | Générateur | Lanceur | Ce qui est comparé |
|---|---:|---|---|---|
| B03 élaboration, itérateurs sur structures vides | `Bnnn`, 496 | `booch_gen.py <src> <dest>` (avec `booch_formels.py`) | `booch_b03.sh <bin> <bib> <dir> [filtre]` | dernière ligne écrite (`resultats.tsv`, colonnes 1 à 5) |
| B04 familles : Stack, Queue, Deque, Ring, Bag, Set, Map | `Fnnn`, 388 | `booch_b04.py <src> <dest> [famille…]` | `booch_b04.sh <bin> <bib> <dir> <sortie.tsv> [filtre]` | trace entière, `traces_tlaloc/Fnnn.txt` |
| B04b String, List, Tree, tris, recherches | `Fnnn`, 62 | `booch_b04.py` (mêmes familles nommées) | idem | idem |
| B04u utilitaires | `U01`–`U13` | `booch_b04u.py <dest>` (décrits à la main) | idem | idem |
| B04g outils de graphes, composants à tâches | `G01`–`G10`, `T01`–`T07` | `booch_b04g.py <dest>` | idem | idem |
| B05 mémoire, familles | `Mnnn`, 414 | `booch_b05.py <src> <dest>` | `booch_b05.sh` (construit, garde `exe/`) puis `booch_b05_mesure.py <liste> <exe> '{n}' <sortie.tsv> <traces> 1000 10000` | deux traces par programme (`_court`, `_long`) ; RSS maximale par `outils/lanceur` |
| B05p List, Tree, Graph ; épuisement | `N01`–`N32`, `S01`–`S04` | `booch_b05p.py <dest>` | idem | idem |
| B06 exceptions et état après échec, familles | `Xnnn`, 414 | `booch_b06.py <src> <dest>` | `booch_b04.sh` | trace entière |
| B06p List, Tree, Graph | `Y01`–`Y32` | `booch_b06p.py <src> <dest>` | `booch_b04.sh` | idem |
| B07 tâches : primitives | `P01`–`P13`, `Q01`–`Q04` | écrits à la main | `booch_b07.py <dir> <camp> [filtre] [sortie.tsv]` | lignes du **bilan**, sauf celles qui commencent par `INFO` |
| B07f formes `Guarded`, `Concurrent`, `Multiple` | `Xnnn`, 288 | `booch_b07f.py <src> <dest>` | `booch_b07.py` | idem |
| B08 corrections des chaînes non bornées | `Z01`–`Z18` | `booch_b08.py <dest>` | `booch_b08_banc.py <dir>`, puis `booch_b08_analyse.py <dir>` | trois bibliothèques (original, proposition 1, proposition 2) |
| B09 performances | `K01`–`K10` | écrits à la main | `booch_b09.py <dir> <répétitions>` | somme de contrôle ; temps, RSS, taille |

Dans `Bnnn`, `Fnnn`, `Mnnn`, `Xnnn`, le numéro est le rang du composant parmi les 501 (ordre alphabétique des
spécifications) : il n'est pas continu dans une série, et il désigne le même composant d'une série à l'autre. B04 et
B04b partagent le préfixe `F`, B06 et B07f le préfixe `X` : ne pas mélanger leurs répertoires.

Le `[filtre]` est une expression `grep -P` appliquée aux lignes de `liste.tsv` : `'^F0[0-4]'`, `'Stack_'`,
`'\tmap\t'`. C'est le moyen de ne rejouer qu'une partie.

Rejeu complet de B03 à B06 : `outils/booch_tout.sh <camp nouveau> <camp de référence> A` et `… B`, **deux flots en
parallèle** (chacun son répertoire `/tmp/b0x_$$`), environ 1 h 30. Chaque flot recopie programmes et listes depuis
la référence, rejoue, et écrit dans `<camp>/tout_<flot>.log` une ligne par série : verdicts, nombre de traces,
nombre de traces différentes de la référence. **Attendu : zéro différence partout.**

B07 construit chaque programme par TLALOC **et par GNAT**, l'exécute sous plusieurs charges (fichier `charge.txt`,
table `CHARGES` du script), 2 fois sous TLALOC et 3 fois sous GNAT, sous un délai externe (120 s ; 10 s pour les
interblocages voulus). Verdicts : `IDENTIQUE`, `BLOCAGE_COMMUN`, `ECART`, `VARIABLE`, `DELAI`.

## 4. Lire une comparaison : ce qui diffère légitimement

| Fait | Conséquence pour l'outil de comparaison |
|---|---|
| Sur un blocage, le noyau TLALOC écrit `TASKING : ETREINTE FATALE, AUCUNE TACHE NE PEUT S'EXECUTER` et s'arrête (code 1) ; GNAT reste bloqué jusqu'au délai | 4 traces de B04 (`F013`, `F014`, `F025`, `F026`) et 10 de B06 (`X013`, `X014`, `X450`–`X453`, `X462`–`X465`) diffèrent de GNAT par cette seule ligne : `booch_b04_compare.py` compte les deux pour le même événement. Ce sont des défauts du source Booch |
| `S01`–`S04` (épuisement) n'ont pas de trace GNAT | GNAT est inutilisable comme oracle sous `ulimit -v` ; référence = trace TLALOC, relue à la main |
| `NUMERIC_ERROR` (TLALOC) et `CONSTRAINT_ERROR` (GNAT) ; mode de passage des petits articles (LRM 6.2) ; `CALENDAR.YEAR_NUMBER` | les programmes ont été écrits pour ne pas en dépendre ; un programme nouveau doit faire de même |
| Tâches : tout ce qui dépend de l'ordonnancement | lignes préfixées `INFO`, exclues de la comparaison ; le bilan (nombre d'éléments, somme, exceptions par nature) n'en dépend pas |
| Les temps et la RSS de B05 varient d'une exécution à l'autre | on compare le **classement** (stable ou croissante), pas les nombres |

Hors ces cas, toutes les traces de TLALOC sont identiques octet pour octet à celles de GNAT : B04 384 / 388, B04b
62 / 62, B04u 13 / 13, B04g 17 / 17, B05 828 / 828, B05p 64 / 64, B06 404 / 414, B06p 32 / 32.

## 5. Les témoins `REPORT` et l'ACVC

- **23 témoins** (un par lot, dans `temoins/`, table `temoins.tsv` : nom, unité principale, sources dans l'ordre de
  `LOAD`). Cinq ont des sources auxiliaires (`_0`, `_1`…) à charger avant. Construction :
  `source outils/temoin.sh ; temoin <camp> <dir> <MAIN> <source>` ; tous d'un coup :
  `outils/temoins_tous.sh <camp> <dir de référence> <dir de sortie>` (relit les listes `LOAD` des journaux d'un
  passage précédent ; **à remplacer par la lecture de `temoins.tsv`**). Attendu : `PASSED` partout.
  Les témoins sont construits et lancés sous `ulimit -s 1048576`. `nul1` (tableaux vides de longueur négative)
  a été ajouté avec A22 ; il passe sous GNAT et sous TLALOC, avant et après le lot.
- **ACVC** : harnais du dépôt, `campagne_acvc.py --campagne DIR prepare --tlaloc EXE`, puis
  `lance --tasking oui --jobs 2`, puis `b_campagne.py --campagne DIR lance`. Comparaison sur la **colonne 4** de
  `resultats.tsv` et `resultats_b.tsv`. Référence après A22 : série C 2 172 `PASSED` (tâches comprises), série B
  1 156 `B_PASSED`. Environ 1 h 15 pour C et 10 min pour B.

Protocole de validation d'un lot, dans l'ordre : point fixe ; témoins ; ACVC C et B ; recompilation Booch ;
`booch_tout.sh` ; B07 si le lot touche au noyau de tâches ou aux changements de contexte.

## 6. Contenu de `tests_booch_reference.zip`

Tout ce qu'il faut pour rejouer, sans les sources Booch (archive `booch_ada_83.tar.gz`, empreinte dans
`campagne_booch_m0_m1.md` § 1) ni aucun binaire. 55 Mo dépliés, quelques Mo compressés.

| Répertoire | Contenu |
|---|---|
| `outils/` | tous les scripts dans leur dernier état (dont `gen.sh` corrigé, `temoins_tous.sh`, `booch_tout.sh`, `lanceur.c`, `rt2.cmd`, `mk2.cmd`) |
| `bibliotheque/` | `make_list.log` (ordre de compilation des 1 002 sources), `resultats_compil_reference.tsv` |
| `b03/` … `b09/` | `programmes/` (les `.ada` et `liste.tsv`) et `reference/` |
| `bNN/reference/` | B03 : `resultats_tlaloc.tsv`, `resultats_gnat.tsv`. B04 à B06 : `traces_gnat/`, `traces_tlaloc/` (compilateur A22), `gnat.tsv`, `tlaloc.tsv` ; B05 : en plus `_construction.tsv`, `_mesure.tsv`. B07, B08 : les `.tsv` de verdicts et `sorties/` (toutes les sorties TLALOC `_t<k>` et GNAT `_g<k>`). B09 : `b09.tsv` |
| `temoins/` | les 23 témoins, leurs sources auxiliaires, `temoins.tsv` |
| `essais_main/` | les essais écrits à la main (`test_*.ada`, `TGR1`–`TGR8`) |

Ne sont pas gardés, et n'ont pas à l'être : exécutables, `ADA__LIB`, objets GNAT (3,2 Go ici), sorties de chaque
campagne intermédiaire.

## 7. Ce que la session de réorganisation devra reprendre

Les scripts ont été écrits au fil des lots, pour une zone de travail précise. À corriger avant de les ranger :

- **Chemins en dur** (`/home/claude/…`) : `gen.sh`, `t1.sh`, `t1run.sh`, `essai.sh`, `temoin.sh` (répertoire
  `support` de l'ACVC), `booch_b07.py` et `booch_b08_banc.py` (GNAT, sources `gnatchop`, campagne), `booch_b09.py`
  (campagne `camp_h2`), `booch_tout.sh` (répertoire des outils). À passer en paramètres ou en variables
  d'environnement (`TLALOC_BIN`, `BOOCH_SRC`, `GNAT_BIN`…).
- **Répertoires de travail dans `/tmp`** (`/tmp/b03_$$`, `/tmp/b04_$$`, `/tmp/b05_$$`) : à mettre sous la campagne,
  comme `travail/` dans le harnais ACVC.
- **Noms de séries** : ici `b03v3` (programmes), `b03a` et `b03b` (les deux moitiés rejouées), `traces_gnat`,
  `traces_gnat_b`, `_u`, `_g`… L'archive les a déjà ramenés à un nom par série.
- **B07 et B08 dépendent de GNAT à chaque passage.** Pour un rejeu sans GNAT, ajouter un mode qui compare le bilan
  de TLALOC à celui des sorties gardées (`reference/sorties/*_g0.txt`).
- **B08** demande trois bibliothèques Booch (original, et l'original recouvert par chacune des deux archives de
  correction) ; **B09** demande GNAT en `-O0` et `-O2` et n'a de sens que sur une machine calme.

Proposition, à discuter : un seul harnais sur le modèle de celui de l'ACVC.

```
campagne_booch.py --campagne DIR prepare --tlaloc EXE --booch SRC     # runtime, bibliotheque Booch (1 002)
campagne_booch.py --campagne DIR lance [--series b03,b04,b06] [--filtre REGEX] [--jobs 2]
campagne_booch.py --campagne DIR compare REFERENCE
```

avec un `resultats_booch.tsv` (programme, série, composant, verdict, détail, durée) et des verdicts dits par
rapport à la référence gardée : `IDENTIQUE`, `ECART`, `CONSTRUCTION_KO`, `DELAI`, `BLOCAGE_COMMUN`. La comparaison
entre deux campagnes se fait alors, comme pour l'ACVC, sur la colonne du verdict. Un sous-ordre `reference`
(reconstruire les traces GNAT) resterait à part, puisqu'il demande GNAT.

## 8. Le dépôt : ce qui pèse

Mesuré sur un clone superficiel (10 derniers commits) à `11d1f99` ; l'historique complet n'a pas été mesuré.

| Arbre suivi : 7 974 fichiers, 255 Mo | Mo |
|---|---:|
| `bin` (exécutables des trois cibles, `T1`, `T2`, et un `ADA__LIB`) | 137 |
| `tests_TLALOC` (dont un `ADA__LIB`) | 45 |
| `PROJECTS` (`runtime`, `tlaloc` : des `ADA__LIB`) | 42 |
| `acvc83_11` | 25 |
| `src` | 5 |
| le reste (`outils`, `idl`, `acvc_campagne`, `make_T1`, documents) | quelques Mo |

Par nature : `.FINC` 76 Mo, `.SUB` 31 Mo, exécutables 92 Mo, soit **près de 200 Mo de produits de compilation**
sur 255. Dans l'historique de ces 10 commits, les objets compressés de `bin` pèsent 52 Mo, ceux de `PROJECTS`
25 Mo, ceux de `src` 1,4 Mo : un binaire recommité à chaque lot ajoute sa taille entière, pour toujours.

Pistes, la décision étant celle du mainteneur :

1. **Dépôt principal** : `src`, `idl`, `make_T1`, la documentation, les scripts de construction. Ni `ADA__LIB`, ni
   exécutable, avec un `.gitignore` qui les écarte. Les binaires des trois cibles iraient en pièces jointes d'une
   version publiée (« Releases » de GitHub) : téléchargeables, mais hors de l'historique.
2. **Dépôt de tests** : `acvc83_11`, `acvc_campagne`, `tests_TLALOC` sans son `ADA__LIB`, et les tests Booch dans
   la forme du § 6 (programmes, références, outils). Les sources Booch sous forme de l'archive d'origine, avec son
   empreinte.
3. **Séparer ne réduit pas l'historique existant.** Un clone complet du dépôt actuel retélécharge tout ce qui a été
   commité. Deux issues : repartir d'un dépôt neuf pour la partie principale, ou réécrire l'historique
   (`git filter-repo`), ce qui change tous les identifiants de commits. En attendant, `git clone --depth 1` donne
   aux utilisateurs le dernier état seul.
4. Pour savoir ce qu'un utilisateur télécharge vraiment : `git count-objects -vH` (ligne `size-pack`) et
   `du -sh .git`. Les 1,5 Go locaux comprennent sans doute des répertoires de travail non suivis (campagnes ACVC,
   `ADA__LIB` de tests), qui ne partent pas chez l'utilisateur.

## 9. Pièges rencontrés

- Ada 83 dans les programmes engendrés : pas de déclaration d'objet après un corps dans une partie déclarative ;
  une variable de boucle masque un objet de même nom ; agrégat positionnel à un élément illégal ; identificateur
  terminé par un souligné refusé ; lignes de plus de 255 caractères refusées par TLALOC.
- Un programme TLALOC réserve 16,9 Go de mémoire virtuelle (co-pile, tas) : ne pas le lancer sous `ulimit -v`.
- Une tâche de surveillance locale ne peut pas interrompre un rendez-vous bloqué (LRM 9.10) : dans B08 les objets
  et tâches surveillés sont alloués.
- 496 programmes construits dans un même projet : 90 minutes ; dans un projet neuf chacun : un quart d'heure.
- Comparer des `.tsv` sur leurs colonnes de verdict seulement : les colonnes de durée et de messages varient.
- Ne jamais réutiliser un répertoire de génération ou de campagne d'un passage antérieur sans le vider.

## 10. NOTE sur l'anomalie A1 :

Au cours du traitement de la série des composants de Booch, on a trouvé que l'augmentation de taille d'une bibliothèque occasionnait des problèmes. Ce qui a été observé recouvre en fait deux phénomènes distincts.

1. Le plantage du pilote en session longue (A1 proprement dite)

1 002 LOAD dans une même session : faute de segmentation après le 549ᵉ (le 509ᵉ avec le runtime en parente).
MAKE sans unité sur les 1 002 sources : plantage après 46 compilations.
Le même source chargé 400 fois ne plante pas. C'est donc lié au nombre d'unités distinctes au catalogue, pas au nombre d'ordres.
Mesuré à bd4ddb6, au tout début de la campagne, et jamais remesuré depuis.

2. Le ralentissement quand le catalogue grossit (sans plantage)

496 programmes construits l'un après l'autre dans un même projet : environ 90 minutes, contre un quart d'heure avec un projet neuf par programme.
Je n'en ai pas cherché la cause.

Le contournement tient en trois règles : LOAD par paquets de 40, un COMPILE par processus pour la bibliothèque Booch, et un projet neuf par programme d'essai. C'est lui qui a permis de passer les 1 002 sources. Un utilisateur qui chargerait une grosse bibliothèque en une seule session tomberait encore sur le plantage, sauf si un lot intermédiaire l'a fait disparaître par hasard.

Ce que je peux en dire sans l'avoir instruit, à titre d'hypothèses seulement :

Le seuil qui baisse quand le runtime est en parente (549 puis 509) évoque une table de taille fixe, ou une pile, qui se remplit avec le nombre total d'unités visibles.
Un coût multiplié par 6 sur 496 programmes évoque un travail refait à chaque ordre sur tout le catalogue : relecture, réécriture ou recherche linéaire.
Les deux pourraient avoir la même origine dans la gestion du catalogue, ou être indépendants.

Pour l'instruire, le travail serait dans l'ordre :

Remesurer avec le compilateur actuel (A22).
Reproduire le plantage sous le T1 construit par GNAT avec -g, qui donne la trace de l'exception au lieu d'une faute de segmentation.
Mesurer le temps par ordre en fonction de la taille du catalogue, pour voir si la croissance est linéaire ou quadratique.

Point A1 à voir donc.
