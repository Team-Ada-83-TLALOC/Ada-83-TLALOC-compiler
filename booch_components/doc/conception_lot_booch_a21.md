# Lot Booch A21 — `STORAGE_ERROR` à l'épuisement de la co-pile

*13 décembre 2026. Base : dépôt à `11d1f99` (lots jusqu'au lot B09 `BLKMOV`). Livré dans `lot_A21.zip`
(patch, blocs, témoin `copile1.ada`). x86-64 seulement. La spécification LLIR V8 n'est pas modifiée.*

## 1. Le défaut et la décision

B09 a mesuré deux choses sur la co-pile (`claude/campagne_booch_b09.md` § 6) :

- un temporaire tableau pris dans une boucle (concaténation, résultat de fonction, copie recouvrante) n'est rendu
  qu'à la sortie du cadre ; c'est le contrat de la co-pile (lot 74) ;
- `CO_VAR` ne contrôlait pas la fin de la co-pile : à l'épuisement, faute de segmentation dans le programme
  principal, et dans une tâche écrasement silencieux de la mémoire voisine.

Décision (13 décembre) : ne faire pour l'instant que le contrôle de limite, pour signaler proprement
l'épuisement par `STORAGE_ERROR`. La gestion des temporaires de boucle sera reprise plus tard.

## 2. Ce que dit LLIR V8

Faute 135 si `CSP` dépasserait `LIM_CSP` (instructions `CO_VAR` et `LINK`), qui vaut `raise STORAGE_ERROR`.
La faute est précise : `n` reste au sommet, `CSP` est inchangé. `n` est non signé. `LIM_CSP` appartient au
contexte de la tâche (`CTX_SAVE`, `CTX_RESTORE`, déplacement 64), avec une réserve `R_CSP` de 1 Kio. Le noyau
(`TASKING.PREPARER`) calculait déjà `LIM_CSP` pour chaque tâche ; l'implantation x86 écrivait 0 et l'ignorait.

## 3. Réalisation (x86-64)

| Lieu | Changement |
|---|---|
| cellule `LIM_CSP` | mot 15 de la zone de display, `[r15 + 120]` (le display n'utilise que les mots 0 à 14, la pile de travail commence au mot 32) |
| amorçage | `LIM_CSP := base de la co-pile + 16 Gio − 1 Kio` ; `PROLOGUE_SIZE` 107 → 119 |
| `SYS_CTX_SAVE` | range la cellule au déplacement 64 du bloc ; 75 → 79 octets, PC de reprise `rip + 64` |
| `SYS_CTX_RESTORE` | la remet en place ; 54 → 62 octets |
| `CO_VAR` | faute si `CSP > LIM_CSP` (`jb`) ou si `n > LIM_CSP − CSP` (`ja`), vers le trampoline `se_raise_` du lot A20 ; 28 → 41 octets |
| miroir FASMG | `codi_x86_64L.finc`, mêmes octets |

`LIM_CSP` et `CSP` sont des multiples de 8 : si `n` tient, `n` arrondi tient aussi. Le compilateur grossit de
79 Ko (13 octets de plus sur chacun de ses `CO_VAR`).

Non fait : le contrôle dans `LINK` (8 octets par appel ; la pile de travail s'épuise bien avant, et le `jb`
rattrape au `CO_VAR` suivant un `CSP` déjà au-delà) ; AArch64 et riscv64 (à reprendre avec B10).

## 4. Validation

| Contrôle | Résultat |
|---|---|
| point fixe | trois générations, `Tc2 = Tc3` |
| témoin `copile1` | GNAT `PASSED` ; TLALOC avant le lot : faute de segmentation ; avec le lot : `PASSED` (programme principal : `STORAGE_ERROR` au 84ᵉ niveau de récursion de 200 Mo ; tâche : au 29ᵉ tour) |
| ACVC série C hors tâches | 2 237 tests, aucun verdict changé |
| ACVC série B | 1 156 `B_PASSED`, aucun verdict changé |
| ACVC tests à tâches | 284 tests : 278 `PASSED` contre 277 avec le compilateur précédent (`11d1f99`, même série rejouée ici) ; **`CB1010A` gagné** (mémoire d'une tâche épuisée), aucun perdu ; les 6 échecs restants (`C85006A` à `E`, `CC1207B`) sont les mêmes avant et après |
| témoins | 21 / 21 `PASSED` (les 19 précédents, `blkmov1`, `copile1`) |
| Booch | recompilation 1 002 / 1 002 ; B03 496, B04 388 + 62 + 13 + 17, B05 828 + 72, B06 414 + 32 : toutes les traces identiques à celles d'avant le lot ; mémoire de B05 classée de même |
| B07 | primitives (44 cas) et 288 familles sous 2 charges (576 cas) : verdicts inchangés ; les 1 240 sorties de TLALOC identiques octet pour octet à celles d'avant le lot |

## 5. Ce qui reste, et ce que la validation a trouvé

- **`CB1010C`, `CB1010D`** restent en échec : c'est la pile de travail (4 Mio) qui déborde, pas la co-pile
  (faute 133, non contrôlée en natif).
- **A22, trouvée en écrivant le témoin** : la taille en bits d'un type tableau est rangée dans une cellule de
  32 bits (`VAR SIZ__, D`, en tête du bloc d'information, avec `COMP_SIZ`, `FST`, `LST`, eux aussi sur 32 bits).
  Au-delà de 2³¹ bits (256 Mio), la taille est tronquée sans contrôle. Mesuré : un objet de 1 Go lève
  `STORAGE_ERROR` à tort ; un objet de 2,1 Go reçoit un bloc minuscule et l'écriture de son dernier élément
  tombe hors du bloc, sans aucun signal ; un `STRING` de 2 Go lève `STORAGE_ERROR` à tort. Le témoin de ce lot
  reste sous 256 Mio par objet.
