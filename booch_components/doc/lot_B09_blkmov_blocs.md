# Lot B09 — `BLKMOV` par `rep movsb` (x86-64)

Base : dépôt à `c77f62b`. Deux fichiers ; le même changement est dans `lot_B09_blkmov.patch`. Témoin de
non-régression : `blkmov1.ada`. La spécification LLIR V8 n'est pas touchée, et la table des longueurs
d'instructions non plus (`BLKMOV` garde ses 34 octets).

## Pourquoi

B09 a mesuré la copie d'une tranche de 1 000 entiers à environ 7,8 ns par élément sous TLALOC, contre
0,04 ns sous GNAT : un octet par nanoseconde. `BLKMOV` copiait par `lodsb ; stosb ; loop`, une des boucles les
plus lentes de x86-64 (`loop` est microcodée sur les processeurs Intel).

`rep movsb` est la même opération au sens de l'architecture : copie montante (DF = 0), octet par octet, de
`rcx` octets, de `[rsi]` vers `[rdi]`. Elle laisse le même état final : `rcx` = 0, `rsi` et `rdi` avancés
de `rcx`. Le résultat est le même quand les zones se recouvrent, ce qui garde la sémantique de LLIR (« copie
en montant », dont dépend le lot 88). Les processeurs actuels l'exécutent par blocs (« fast strings ») et
reviennent d'eux-mêmes à une copie prudente quand source et destination sont très proches.

Les 5 octets `AC AA E2 FC`, précédés de `FC`, deviennent `FC F3 A4 90 90` : le `jz +5` qui saute la copie
vide reste juste, et la longueur de l'instruction ne change pas.

| Mesure | Avant | Après |
|---|---:|---:|
| tranche de 1 000 entiers, sans recouvrement, 10⁶ fois | 7,78 s | 0,08 s |
| recouvrement vers le bas à 8 octets | 7,69 s | 1,28 s |
| recouvrement vers le haut (temporaire) | 18,4 s | 2,23 s |
| `Queue_…_Sequential_Bounded_Managed`, 10⁶ entrées et sorties | 3,87 s | 0,71 s |
| autocompilation (génération de runtime et de TLALOC) | 1 min 48 | 1 min 34 |

## Bloc 1 — `src/target_code/target_code-emits-x86_64_target.adb`, émetteur de `BLKMOV`

**Ancre** :

```ada
    elsif  M = "BLKMOV"  then										--| dest, compte, source empiles (source au sommet)
      E_POP_RSI;
      E_POP_RCX;
      E_POP_RDI;
      B( 16#48# ); B( 16#85# ); B( 16#C9# );								--| test rcx, rcx
      B( 16#74# ); B( 16#05# );									--| jz +5
      B( 16#FC# );											--| cld
```

**Bloc à remplacer** :

```ada
      B( 16#AC# );											--| lodsb
      B( 16#AA# );											--| stosb
      B( 16#E2# ); B( 16#FC# );									--| loop
```

**Bloc à insérer** :

```ada
      B( 16#F3# ); B( 16#A4# );									--| rep movsb : la meme copie montante,
      B( 16#90# ); B( 16#90# );									--| octet par octet (B09) ; nop, nop : longueur inchangee
```

## Bloc 2 — `src/expander/fasmg/codi_x86_64L.finc`, macro `BLKMOV` (miroir FASMG)

**Ancre** :

```asm
macro			BLKMOV					; Copie de bloc sans recouvrement
;			------
  POP_RSI								; adresse source
  POP_RCX								; nombre octets
  POP_RDI								; adresse destination
  db 0x48, 0x85, 0xC9						; test rcx, rcx
  db 0x74, 0x05							; jz +5  (skip la boucle)
  db 0xFC								; cld			(direction flag montant)
```

**Bloc à remplacer** :

```asm
  db 0xAC								; lods al, BYTE PTR ds:[rsi]
  db 0xAA								; stos BYTE PTR es:[rdi], al
  db 0xE2, 0xFC							; loop transfer		(transfere ecx octets
```

**Bloc à insérer** :

```asm
  db 0xF3, 0xA4							; rep movsb		(meme copie montante, octet par octet ; B09)
  db 0x90, 0x90							; nop, nop		(longueur inchangee : 5 octets apres jz)
```

La macro de conversion d'une chaîne Ada en chaîne C (même boucle, vers la ligne 2216) n'est pas touchée : elle
ne sert qu'aux noms de fichiers passés au système.

## Non touché

- AArch64 et riscv64 : leur `BLKMOV` n'a pas d'instruction de copie par blocs ; une copie par mots demande
  plus de soin (alignement, recouvrement) et se fera à part si tu le souhaites.
- `BLKCMP` (égalité de tableaux) garde sa boucle : `repe cmpsb` n'est pas accélérée par les processeurs
  actuels.
