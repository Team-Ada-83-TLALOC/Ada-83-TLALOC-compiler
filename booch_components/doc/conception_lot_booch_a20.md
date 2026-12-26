# Lot Booch A20 — `STORAGE_ERROR` à l'épuisement du tas

*12 décembre 2026. Base : dépôt à `d0de4bc` plus le lot A19. Livré dans `lot_A20.zip` (patch, blocs, témoin
`tasplein1.ada`, outils de contrôle). La spécification LLIR V8 n'est pas modifiée.*

## 1. Le défaut

Trouvé par B05 (`S01` à `S04`) et connu depuis `etude_tasking.md` § 9.3 : le tas est une zone de 64 Mio
prise au démarrage ; `HEAP_ALLOC` reculait le registre HP sans regarder le fond. Passé 64 Mio l'adresse
rendue était hors du tas : faute de segmentation à la première écriture, ou poursuite sans erreur.
`STORAGE_ERROR` (LRM 4.8(13), 11.1) n'était jamais levée par un allocateur, hors collection à
`'STORAGE_SIZE` (lot 90).

## 2. Ce que dit LLIR V8, et ce que fait le lot

LLIR V8 : `HEAP_ALLOC n` est `pop ; HP -= 8*ceil(n/8) ; push HP`, `n` non signé ; si HP passerait sous
`LIM_HP`, faute 136, qui vaut `raise STORAGE_ERROR`, précise (`n` au sommet, HP inchangé) ; le contrôle
est laissé à l'implantation. Le lot met les trois émetteurs natifs en accord avec ce texte, sur le modèle
des fautes 128 et 129 (lot 46 : un saut conditionnel vers le trampoline `STANDARD.ne_raise_`).

Décision (demande du 12 décembre) : contrôle dans `HEAP_ALLOC`, pas dans l'expanseur ; spécification
inchangée.

## 3. Conception : un tas aligné

`LIM_HP` n'a pas de place naturelle : l'adresse du tas est choisie par le noyau, aucun registre n'est
libre, une cellule mémoire demanderait une adresse fixe.

L'amorçage demande 2 × 64 Mio et garde le bloc de 64 Mio **aligné sur 64 Mio** que cette zone contient
toujours : `haut = (base + 128 Mio) and -64 Mio`. Le fond du tas est alors HP arrondi vers le bas, et

```
place = (HP - 8) and (64 Mio - 1)
si n > place (non signé) : saut à STANDARD.se_raise_      -- faute 136, n au sommet, HP inchangé
sinon HP := HP - ((n + 7) and -8) ; le sommet reçoit HP
```

Propriétés :

- HP reste dans `[fond + 8, haut]` ; les 8 derniers octets du bloc ne sont jamais donnés.
- Une comparaison non signée couvre les demandes géantes.
- Pas d'état nouveau : rien dans le contexte des tâches.
- 64 Mio d'espace virtuel de plus, jamais touchés.
- `HEAP_SIZE` doit rester une puissance de deux.

| Cible | `HEAP_ALLOC` | Amorçage |
|---|---|---|
| x86-64 | 34 → 39 octets | 103 → 107 octets |
| AArch64 | 36 → 40 octets | 92, inchangé |
| riscv64 | 36 → 44 octets | 80 → 84 octets ; l'`auipc` de la co-pile passe du 16e au 17e mot |

Fichiers : `expander.adb` (trampoline `se_raise_`, à côté de `ce_raise_`, `ne_raise_`, `pe_raise_`),
`target_code-emits.adb` (`PROLOGUE_SIZE`), les trois `target_code-emits-*_target.adb` (longueur, code,
amorçage ; `E_JCC_SE` en x86-64), et les miroirs `fasmg/codi_x86_64L.finc`, `codi_arm64L.finc`,
`codi_riscv64L.finc`.

## 4. Validation

| Contrôle | Résultat |
|---|---|
| Point fixe | trois générations (le code produit change) : `Th2 = Th3` |
| Témoin `tasplein1` (x86-64) | avant : faute de segmentation ; après : `PASSED` ; `PASSED` sous GNAT (`ulimit -v 2000000`) |
| Essai `x1.ada` | allocations vides, bloc de 60 Mo puis refus du second, deux tâches qui épuisent le tas et rattrapent, exception non rattrapée annoncée |
| ACVC série C hors tasking | **1 892 `PASSED`** (1 891 avant) : `CB1010B` passe ; aucun autre verdict changé |
| ACVC série B | 1 156 `B_PASSED`, aucun verdict changé |
| Témoins des lots précédents | 18 / 18 `PASSED` |
| Booch | recompilation 1 002 / 1 002 ; B03 496 / 496 ; B04 (384 + 4, 62, 13, 17), B05 (828 + 64 traces), B06 (404 + 10, 32) : toutes les traces identiques à celles d'avant le lot ; mémoire classée de même |
| Épuisement (`S01` à `S04`) | `STORAGE_ERROR` levée et rattrapée ; à travers les composants Booch, `Overflow` à 4 194 303 éléments, structure cohérente |
| AArch64, riscv64 | voir ci-dessous |

AArch64 et riscv64 n'ont pas d'émulateur complet dans la zone de travail. À la place :

1. chaque mot nouveau assemblé ou désassemblé par un outil indépendant (keystone, capstone) ;
2. `a20_emul.py` : les séquences des trois cibles exécutées sous l'émulateur de processeur unicorn,
   3 016 cas par cible comparés à un modèle, et l'alignement de l'amorçage sur 500 bases par cible ;
3. `emul_elf.py` : `tasplein1` compilé par TLALOC pour `ARM64` et `RISCV64`, chargé et exécuté sous
   unicorn (mmap, write, exit émulés) : `PASSED` sur les deux cibles, base de tas alignée ou non ; le
   même témoin compilé avant le lot s'arrête sur un accès hors mémoire.

Reste à faire hors de cette session : exécution réelle sur AArch64 et riscv64 ; assemblage des miroirs
FASMG ; série ACVC tasking.

## 5. Ce que le lot ne fait pas

- `CB1010C` et `CB1010D` (`STORAGE_ERROR` quand la mémoire d'une déclaration ou de l'exécution d'un
  sous-programme manque) restent `EXEC_PLANTE` : c'est la pile et la co-pile, pas le tas.
- La taille du tas reste fixe (64 Mio). Les formes Booch `Unmanaged`, qui ne rendent jamais leur mémoire,
  lèvent maintenant `Overflow` (leur traduction de `STORAGE_ERROR`) au lieu de planter.
- `codi_x86_64U.finc`, `codi_x86_64W.finc`, `codi_HX.finc` ne sont pas touchés.
