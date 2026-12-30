# Campagne ACVC 1.11 pour TLALOC (tests C, tasking compris)

`campagne_acvc.py` compile, lie, code et exécute les tests C de l'ACVC 1.11. Il écrit un verdict par test, puis
agrège les résultats par chapitre, par section du LRM et par site de défaut. Les tests C s'auto-vérifient
(paquetage REPORT) : la sortie PASSED / FAILED / NOT APPLICABLE sert d'oracle.

Le dépôt n'est pas modifié : tout se passe dans un répertoire de campagne (par défaut `acvc_campagne/run`, ignoré
par git).

## Prérequis

- `bin/TLALOC.x86exe` (le compilateur à tester).
- Python 3, `addr2line` (binutils).
- Facultatif mais très utile : un **T1 construit par gnat avec `-g` et `-bargs -E`**. Quand TLALOC plante, le
  harnais rejoue la compilation avec T1. On obtient le site de la levée (fichier:ligne), trois cadres d'appel, et
  le dernier diagnostic écrit dans le FINC : T1 vide ses tampons, le binaire TLALOC les perd.

```bash
mkdir -p build && cd build
gnatmake -aI../src/ada_comp -aI../src/ada_comp/pour_gnat -aI../src/cli -aI../src/communs -aI../src/par_phase -aI../src/sem_phase \
         -aI../src/expander -aI../src/target_code -aI../src/pretty -I../bin/idl_tools \
         -D ./ -o ../acvc_campagne/T1g.exe -gnat83 -g -O1 -aO./ ../src/ada_comp/tlaloc.adb -bargs -E
```

## Utilisation

```bash
cd acvc_campagne
python3 campagne_acvc.py prepare --t1 ./T1g.exe        # bibliothèques de base : prédéfinis + REPORT + CHECK_FILE...
python3 campagne_acvc.py lance --jobs 4                 # toute la campagne (~12 min sur 2 cœurs)
python3 campagne_acvc.py rapport                        # écrit run/RAPPORT.txt
```

Options utiles de `lance` :

| Option | Effet |
|---|---|
| `--chapitres c3,c4` | restreindre à des chapitres |
| `--motif '^c34'` | restreindre par expression régulière sur le nom du test |
| `--verdicts COMPIL_PLANTE,TROU` | ne relancer que les tests ayant ces verdicts (après une correction) |
| `--refaire` | ignorer `resultats.tsv` et tout relancer |
| `--garder` | conserver les répertoires de travail (FINC, .fas, exécutables) |
| `--tasking oui\|non\|seuls` | tests du tasking : lancés avec les autres (défaut), écartés avec le verdict `TASKING`, ou lancés seuls |
| `--delai-exec-tasking 400` | délai d'exécution, en secondes, d'un test du tasking (seize tests demandent de 60 à 240 s) |
| `--optimise` | tests codés par `CODE /OPTIMIZE` (lot 2) ; le faire dans une campagne à part (`--campagne`) |

`lance` reprend là où il s'est arrêté : les tests déjà présents dans `run/resultats.tsv` sont sautés.

## Sorties

- `run/resultats.tsv` : une ligne par test (test, chapitre, section LRM, verdict, détail, durée).
- `run/journaux/<test>.log` : sortie complète de chaque étape, y compris le rejeu T1.
- `run/RAPPORT.txt` : tableaux par chapitre et par section du LRM, Pareto des TROU, des plantages, des rejets,
  des exceptions et des échecs.

## Verdicts

| Verdict | Sens |
|---|---|
| PASSED, FAILED, NON_APPLICABLE, TENTATIVE | ligne finale de REPORT |
| INCOMPLET | l'exécutable s'est terminé sans ligne finale de REPORT |
| NA_REJET | rejet **prévu** par le test (ligne marquée `N/A => ERROR`, ex. `digits 16` > MAX_DIGITS) |
| COMPIL_ERREUR | rejet non prévu (`^ col`) ou ANOMALIE de bibliothèque |
| TROU | un site `TROU()` de l'expander a été traversé |
| COMPIL_PLANTE | le compilateur lève hors TROU ; le détail donne le site T1 |
| BIND_KO, CODE_KO | échec du lieur ou de TARGET_CODE |
| EXEC_EXCEPTION, EXEC_PLANTE, EXEC_DELAI | exception non rattrapée, signal, délai dépassé à l'exécution |
| TASKING, RETIRE, NON_SUBSTITUE | non lancés : tasking (sous `--tasking non` seulement), retiré par l'AVO (wdrwn83.txt), `.tst` ou dépendance à SPPRT13 (MACROSUB requis) |

Le filtre tasking est textuel, hors commentaires : `task`, `accept`, `select`, `abort`, `entry`, `terminate`,
`'CALLABLE`, `'TERMINATED`, `'COUNT`.

## Contournement de la co-pile

L'en-tête ELF des exécutables x86-64 réserve 16 Gio (`p_memsz = ASM_SIZE + TAILLE_COPILE`). Quand le noyau ne
surengage pas la mémoire (VM, conteneur, `vm.overcommit_memory=2`), il refuse le chargement et tout exécutable
plante au démarrage. Le harnais ramène donc `p_memsz` à `p_filesz` + 4 Gio pour sa copie privée du compilateur,
et + 1 Gio pour les exécutables de test (`--reserve`, `--reserve-test`).
