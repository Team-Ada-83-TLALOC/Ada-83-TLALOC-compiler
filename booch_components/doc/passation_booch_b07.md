# Passation — campagne Booch, avant B07 (tasking)

*12 décembre 2026, 23 h. Écrite à la fin de la session qui a mené les lots A2 à A20 et les campagnes B00 à
B06, pour la reprise par un autre modèle (même session) ou par une session neuve. État détaillé :
`claude/campagne_booch_m0_m1.md` et `claude/campagne_booch_b05_b06.md`. Plan : `plan_campagne_TLALOC_Booch_1987.md`.*

## 1. Où on en est

- Dépôt `Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler` à `d0de4bc` (lots A2 à A18, A12b, S1, S2). **A19 est
  appliqué en local par l'utilisateur, A20 est livré (`lot_A20.zip`) et reste à appliquer et commiter.**
- B00 à B06 terminées, aucun écart imputable à TLALOC. A1 ouverte (pilote en session longue).
- À faire : **B07**, puis B08 (archives de correction), B09, B10.
- En attente chez l'utilisateur pour A20 : exécution réelle AArch64 et riscv64, assemblage des miroirs
  FASMG, série ACVC tasking.

## 2. Règles de travail (à garder)

- Tout en français. Le dépôt est en lecture seule pour la session : on ne pousse jamais ; l'utilisateur
  applique les patchs et commite.
- Code Ada 83 modifié : **ancre, bloc à remplacer, bloc à insérer**, avec un « Pourquoi » ; tabulations.
  Livrables d'un lot : `lot_Axx.patch`, `lot_Axx_blocs.md`, un témoin `REPORT` en Ada majuscule validé
  d'abord sous GNAT, un document `claude/conception_lot_booch_axx.md`, mise à jour des deux documents de
  campagne.
- Ne jamais modifier les sources Booch (copies de diagnostic renommées dans `/tmp` seulement). Un défaut du
  source se documente à part ; TLALOC se corrige quand le langage l'exige.
- GNAT 14.2 est l'oracle (`-gnat83 -gnato -gnatE`) : un écart de trace n'est un défaut de TLALOC qu'après
  avoir écarté les différences légitimes — `NUMERIC_ERROR` contre `CONSTRAINT_ERROR`, mode de passage
  (LRM 6.2), `CALENDAR.YEAR_NUMBER`, et pour le tasking **tout ce qui dépend de l'ordonnancement**.
- Ne pas modifier la spécification LLIR (`LLIR_hardware_support_V8`).
- Éviter `rm -rf *` ; n'arrêter que les processus qu'on a lancés.

## 3. Zone de travail (session en cours : `/home/claude`)

| Chemin | Contenu |
|---|---|
| `wk/src` (= `src_a20`) | sources = `d0de4bc` + A19 + A20 ; instantanés `src_a10` … `src_a19` |
| `wk/bin/Th2.exe`, `wk/PROJECTS/rt_h2` | compilateur A20 (point fixe `Th2 = Th3`) et son runtime |
| `camp_h2/` | campagne courante : `tlaloc_bin/TLALOC.x86exe`, `rt/`, `booch/` (bibliothèque Booch compilée, 1 002), `b03a` … `b06p`, traces |
| `camp_booch/` | `booch/src` (originaux), programmes générés (`b03v3`, `b04*`, `b05`, `b05p`, `b06`, `b06p`), `tests/`, `gnat/` (sources `gnatchop`, objets, traces GNAT) |
| `gnat_dl/gnat-x86_64-linux-14.2.0-1/bin` | GNAT 14.2 |
| `acvc_ref`, `acvc_a20` ; `depot_acvc/acvc_campagne` | résultats ACVC et harnais |
| `outils/` | tous les scripts (liste dans `campagne_booch_m0_m1.md` § 7) |
| `lotA20/`, `lot_A20.zip` | dernier lot ; `docs_projet/` : copies locales des documents du projet |

Ordres du pilote : `PROJECT dir`, `PARENT dir`, `LOAD src`, `MAKE [/TARGET_CPU=ARM64|RISCV64] unit`,
`COMPILE src`, lus sur l'entrée standard ; lancer depuis le répertoire du binaire avec
`ulimit -s 1048576` ; exécutable dans `ADA__LIB/<UNIT>.x86exe` ; lignes de source de plus de 255
caractères refusées. **Un projet neuf par programme** (A1, et lenteur du catalogue).

Construire et lancer un programme : `outils/booch_b04.sh <bin> <bibliothèque Booch> <dir> <sortie.tsv>`
(programmes de `<dir>/liste.tsv`, traces dans `<dir>/traces_tlaloc`) ; comparer :
`outils/booch_b04_compare.py <liste> <traces_tlaloc> <tlaloc.tsv> -- <traces_gnat> <gnat.tsv> <out.tsv>`.
Témoin `REPORT` : `source outils/temoin.sh ; temoin <camp> <dir> <MAIN> <source>`.

## 4. Reconstruire la zone dans une session neuve

1. Cloner le dépôt (public) ; vérifier que A19 et A20 y sont, sinon appliquer `lot_A19.patch` puis
   `lot_A20.patch`.
2. Récupérer GNAT 14.2 (paquet `gnat-x86_64-linux-14.2.0-1` d'Alire, sur GitHub) ; il sert d'oracle et à
   construire T1 (`outils/t1.sh`).
3. Construire le compilateur : T1 par GNAT, puis les générations par `outils/gen.sh` (runtime puis
   compilateur, fichiers d'ordres `rt2.cmd` et `mk2.cmd` à refaire : `COMPILE` des sources de
   `src/runtime`, puis `LOAD` de tous les sources du compilateur et `MAKE TLALOC`). Environ 2 minutes par
   génération.
4. Sources Booch : archive `booch_ada_83.tar.gz` (empreinte dans `campagne_booch_m0_m1.md` § 1), à
   redemander à l'utilisateur. Compiler la bibliothèque : `outils/camp_booch.py <camp>` (un `COMPILE` par
   source, dans l'ordre de `MAKE /LIST`).
5. Outils : dans `lot_A11.zip`, `lot_B04*.zip`, `lot_B05.zip`, `lot_B05_fin.zip`, `lot_B06.zip`,
   `lot_A20.zip` — à redemander à l'utilisateur.

## 5. Protocole de validation d'un lot

1. Point fixe : deux générations, trois si le code produit par le compilateur change.
2. ACVC série C hors tasking et série B, comparées à la référence **sur la colonne 4** des `.tsv` :
   1 892 `PASSED` sur 2 522 lignes, 1 156 `B_PASSED`. Pour un lot qui touche le tasking, la série tasking
   aussi (elle n'a jamais été rejouée dans cette session ; l'utilisateur la rejoue chez lui).
3. Les 19 témoins (`/tmp/tem5/res.txt` ; sources dans les répertoires `lotA*`, cinq ont des sources
   auxiliaires).
4. Booch : recompilation 1 002 / 1 002, puis `outils/booch_tout.sh <camp> <camp de référence> A` et `B`
   en parallèle (B03 à B06, environ 1 h 30 sur deux cœurs) : aucune trace ne doit changer.

## 6. Ce qu'on sait déjà du tasking dans Booch

- Formes `Guarded`, `Concurrent`, `Multiple` de chaque famille ; elles s'appuient sur `Semaphore` et
  `Monitor`. Composants propres : `Semaphore`, `Monitor`, `Pipe_*` (3), `Storage_Manager_*`.
- Dans B03 à B06 ces formes sont appelées **depuis une seule tâche** : traces identiques à GNAT, mais
  aucune contention. Seuls `T01` à `T07` (`booch_b04g.py`) ont plusieurs tâches.
- Défauts du source déjà vus, communs aux deux compilateurs : verrou non rendu après une exception
  (`Bag_Simple_{Concurrent,Multiple}_Unbounded_Unmanaged_*` : `Number_Of` ; `String_*_Unbounded_*`
  `Concurrent` et `Multiple` : `Copy` de deux chaînes vides). Les formes `Concurrent` et `Multiple` se
  bloquent par conception si le même objet est donné deux fois à une opération.
- TLALOC annonce une étreinte fatale (`ETREINTE FATALE`) et s'arrête ; le même programme sous GNAT reste
  bloqué. À traiter comme un même verdict « blocage ».
- AArch64 et riscv64 n'ont pas le tasking (`SYS_CTX_SAVE` hors table) : B07 est x86-64 seulement.
- Documents du noyau : `claude/etude_tasking.md`, `conception_tasking_noyau.md`, `_n1` à `_n3`, `_e1` à
  `_e5`, `conception_tasking_expanseur.md`, `passation_tasking.md`. À lire avant de toucher au noyau
  (ordonnancement, préemption ou non, `delay`).
- Avec A20, une tâche qui épuise le tas reçoit `STORAGE_ERROR` (tas commun de 64 Mio).

## 7. Plan proposé pour B07

Le plan demande : exclusion mutuelle, progression, interblocages étudiés ; surveillance externe avec
délai ; plusieurs charges ; distinguer interblocage, famine, lenteur, défaut de terminaison.

1. **Primitives** : `Semaphore` et `Monitor` avec N tâches (2, 4, 8) et un compteur partagé non protégé
   autrement ; invariant vérifié à la fin (somme exacte), jamais par l'ordre des événements.
2. **Familles** (`booch_b07.py`, sur le modèle de `booch_b05.py`) : pour chaque forme `Guarded`,
   `Concurrent`, `Multiple`, producteurs et consommateurs sur un même objet ; à la fin, bilan
   **indépendant de l'ordonnancement** : nombre d'éléments, somme, multiset des valeurs, exceptions
   comptées par nature. `Guarded` demande `Seize` / `Release` explicites : tester le bon usage, puis
   noter ce qui arrive sans.
3. **`Multiple`** : plusieurs lecteurs simultanés (un itérateur long pendant des lectures), un écrivain
   qui doit attendre.
4. **`Pipe_*`** et `Storage_Manager_*` sous charge.
5. Lancement par `outils/lanceur` avec délai ; verdicts : `IDENTIQUE` (bilan égal à GNAT), `BLOCAGE_COMMUN`,
   `ECART`, `DELAI`. Répéter chaque programme plusieurs fois et avec plusieurs charges : un résultat qui
   varie d'une exécution à l'autre est une information, pas un bruit.
6. Un écart : le réduire, décider entre défaut du source (même chose sous GNAT avec un autre
   ordonnancement ?), dépendance légitime à l'ordonnancement, ou défaut du noyau TLALOC ; dans ce dernier
   cas, lot numéroté (A21…) avec le protocole du § 5, série ACVC tasking comprise.

Pièges d'Ada 83 rencontrés en écrivant les programmes d'essai : pas de déclaration d'objet après un corps
dans une partie déclarative (les instanciations, si) — les tableaux de tâches se déclarent avant les
corps ; une variable de boucle masque un objet de même nom ; agrégat positionnel à un élément illégal.
