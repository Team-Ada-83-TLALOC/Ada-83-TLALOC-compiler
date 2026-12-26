# Lot A20 — `STORAGE_ERROR` à l'épuisement du tas

Base : dépôt à `d0de4bc` plus le lot A19. Huit fichiers : le trampoline (`expander.adb`), les trois émetteurs
de `TARGET_CODE` et leurs longueurs, les trois miroirs FASMG. Le même changement est dans `lot_A20.patch`.
Témoin : `tasplein1.ada`. **La spécification LLIR V8 n'est pas touchée** : le lot met l'implantation native
en accord avec elle.

## Pourquoi

Trouvé par B05 (`S01` à `S04`) : un programme qui alloue jusqu'au bout ne reçoit jamais `STORAGE_ERROR`
(LRM 4.8(13), 11.1). Le tas est une zone de 64 Mio prise au démarrage ; `HEAP_ALLOC` recule un registre
(`sub r12, taille`) sans regarder le fond. Passé 64 Mio l'adresse rendue est hors du tas : faute de
segmentation à la première écriture, ou poursuite sans erreur si rien n'y est écrit (`S01` : 200 millions
d'allocations « réussies »).

LLIR V8 dit déjà ce qu'il faut faire : `HEAP_ALLOC n` est `pop ; HP -= 8*ceil(n/8) ; push HP`, `n` non signé ;
si HP passerait sous `LIM_HP`, **faute 136**, qui vaut `raise STORAGE_ERROR`, précise (`n` reste au sommet,
HP inchangé) ; « le contrôle peut être fait par l'implantation ». Les fautes 128 et 129 ont déjà cette
forme native depuis le lot 46 : un `jcc` vers `STANDARD.ne_raise_`.

## Le choix : un tas aligné, pour que HP porte sa propre limite

La difficulté est `LIM_HP` : le noyau choisit l'adresse du tas, aucun registre n'est libre pour la garder,
et une cellule mémoire demanderait une adresse fixe ou un passage par le display.

Le lot demande au noyau **2 × 64 Mio** et garde, dans cette zone, **le bloc de 64 Mio aligné sur 64 Mio**
(il y en a toujours un) : `haut = (base + 128 Mio) and -64 Mio`, HP part de `haut`. Le fond du tas est alors
`HP` arrondi vers le bas, et la place restante se lit dans HP seul :

```
place = (HP - 8) and (64 Mio - 1)
si n > place (non signé) : faute 136          -- n reste au sommet, HP inchangé
sinon HP := HP - ((n + 7) and -8) ; le sommet reçoit HP
```

- HP reste dans `[fond + 8, haut]` : les huit derniers octets du bloc ne sont jamais donnés, c'est ce qui
  garde le calcul juste quand le tas est presque plein.
- Une seule comparaison non signée couvre aussi les demandes géantes ou « négatives ».
- Aucun état nouveau : rien à sauver dans un contexte de tâche, HP reste le registre global qu'il était.
- La moitié non gardée de la zone n'est jamais touchée : elle ne coûte que de l'espace virtuel (64 Mio de
  plus, à côté des 16 Gio de la co-pile).
- La taille du tas ne change pas (`HEAP_SIZE`, 64 Mio, doit rester une puissance de deux).

| Cible | `HEAP_ALLOC` avant | après | Amorçage |
|---|---:|---:|---|
| x86-64 | 34 octets | 39 | 103 → 107 octets |
| AArch64 | 36 (9 mots) | 40 (10 mots) | 92, inchangé |
| riscv64 | 36 (9 mots) | 44 (11 mots) | 80 → 84 (21 mots) |

L'instruction ne dépile et ne rempile plus : elle lit la taille au sommet et y écrit l'adresse.

## Ce qui a été vérifié, et comment

| Contrôle | Résultat |
|---|---|
| Point fixe | trois générations (le code produit change) : `Th2 = Th3` |
| ACVC série C hors tasking | 1 892 `PASSED` (1 891 avant) : `CB1010B` passe, aucun autre verdict changé |
| ACVC série B | 1 156 `B_PASSED`, aucun verdict changé |
| Témoins | les 18 précédents et `tasplein1` : `PASSED` |
| Booch | 1 002 / 1 002 ; B03 496 / 496 ; B04, B05, B06 : toutes les traces identiques à celles d'avant le lot |
| `S01` à `S04` | `STORAGE_ERROR` levée et rattrapée ; `Overflow` à travers les composants, structures cohérentes |

La série ACVC tasking n'a pas été rejouée ici. `CB1010C` et `CB1010D` (pile, co-pile) restent en échec :
ce n'est pas le tas.


- x86-64 : témoin `tasplein1` — avant le lot, faute de segmentation ; après, `PASSED` ; `PASSED` sous GNAT
  (`ulimit -v 2000000`). Essai `x1.ada` : 1 000 allocations vides, un bloc de 60 Mo puis un second refusé,
  deux tâches qui épuisent le tas et rattrapent, puis `EXCEPTION NON RATTRAPEE : STORAGE_ERROR`.
- AArch64 et riscv64 : pas d'émulateur complet dans la zone de travail. Trois contrôles à la place :
  1. chaque mot nouveau assemblé ou désassemblé par un outil indépendant (keystone, capstone) ;
  2. `a20_emul.py` : les séquences des trois cibles exécutées sous l'émulateur de processeur unicorn,
     3 016 cas par cible comparés à un modèle (allocation, faute, faute précise), et l'alignement de
     l'amorçage sur 500 bases par cible ;
  3. `emul_elf.py` : le témoin `tasplein1` compilé par TLALOC pour `ARM64` et `RISCV64`, chargé et exécuté
     sous unicorn (mmap, write, exit émulés) : `PASSED` sur les deux cibles, avec une base de tas alignée et
     une base non alignée ; le même témoin compilé avant le lot s'y arrête sur un accès hors mémoire.
  Cela ne remplace pas une exécution sur machine ou sous qemu : **à rejouer chez toi sur les deux cibles**.
- Les miroirs FASMG (`codi_*L.finc`) portent les mêmes octets ; ils n'ont pas été assemblés ici (pas de
  fasmg dans la zone de travail). `codi_x86_64U.finc`, `codi_x86_64W.finc` et `codi_HX.finc` ne sont pas
  touchés.

## Bloc 1 — `src/expander/expander.adb`, `CREATE_FAS_MAIN_FILE` — le trampoline `se_raise_`

Quatrième trampoline, à côté de `ce_raise_`, `ne_raise_`, `pe_raise_` : il pose l'identité de `STORAGE_ERROR` et saute au déroulage, comme `raise STORAGE_ERROR`.

**1.1 — ancre** (ligne 923) :

```ada
	PUT_LINE( tab & "LCA" & tab & "NUMERIC_ERROR__exc.data_ptr" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
```

**Bloc à insérer** (après l'ancre) :

```ada
	PUT_LINE( "se_raise_:" );									--| lot Booch A20 : STORAGE_ERROR (tas epuise,
	PUT_LINE( tab & "LCA" & tab & "STORAGE_ERROR__exc.data_ptr" );					--| faute 136 de LLIR V8, LRM 4.8(13) et 11.1)
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_CURRENT_disp" );
	PUT_LINE( tab & "BRA" & tab & "exc_raise_" );
```

## Bloc 2 — `src/target_code/target_code-emits.adb` — longueurs d'amorçage

L'amorçage x86-64 gagne 4 octets, celui de riscv64 un mot ; celui d'AArch64 garde sa longueur.

**2.1 — ancre** (ligne 328) :

```ada
		     PAD_BYTE		=> 16#90#,						--| nop
		     CALL_FRAME		=> 8,
		     MEMSZ_RESERVE		=> 0,							--| co-pile obtenue par mmap dans l'amorcage
```

**Bloc à remplacer** :

```ada
		     PROLOGUE_SIZE		=> 103,
```

**Bloc à insérer** :

```ada
		     PROLOGUE_SIZE		=> 107,							--| lot Booch A20 : + 4 (tas aligne)
```

**2.2 — ancre** (ligne 376) :

```ada
		     PAD_BYTE		=> 0,							--| padding zero (data, not code)
		     CALL_FRAME		=> 16,							--| micro-pile sp, 16 par appel (codi v2 : CALL/RTD)
		     MEMSZ_RESERVE		=> 1 * 1024 * 1024 * 1024,					--| TAILLE_COPILE 1 Gio (codi_riscv64)
```

**Bloc à remplacer** :

```ada
		     PROLOGUE_SIZE		=> 80,							--| 20 mots de 32 bits
```

**Bloc à insérer** :

```ada
		     PROLOGUE_SIZE		=> 84,							--| 21 mots de 32 bits (lot Booch A20)
```

## Bloc 3 — `src/target_code/target_code-emits-x86_64_target.adb`

Dans l'ordre du fichier : `E_JCC_SE` (copie de `E_JCC_NE` vers `STANDARD.se_raise_`), la longueur de `HEAP_ALLOC` (34 → 39), son code, le commentaire et les deux retouches de l'amorçage.

**3.1 — ancre** (ligne 111) :

```ada
    B( 16#0F# ); B( CC );
    D32( INTEGER( V - ( ORG + SYMBOLS.VALUE_TYPE( TOP ) + 4 ) ) );
  end	E_JCC_NE;
```

**Bloc à insérer** (après l'ancre) :

```ada
	--------

			--------
  procedure		E_JCC_SE		( CC :INTEGER )						--| 6 octets (lot Booch A20)
  is			--------
	--| jcc rel32 vers STANDARD.se_raise_ (STORAGE_ERROR) : la faute 136 de LLIR V8 (HP sous
	--| LIM_HP) vaut un raise STORAGE_ERROR a l'instruction fautive. CC : 87 ja.
    V	: SYMBOLS.VALUE_TYPE	:= SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) );
  begin
    B( 16#0F# ); B( CC );
    D32( INTEGER( V - ( ORG + SYMBOLS.VALUE_TYPE( TOP ) + 4 ) ) );
  end	E_JCC_SE;
```

**3.2 — ancre** (ligne 675) :

```ada
    elsif  M = "CO_VAR"  then return  28;

```

**Bloc à remplacer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  34;
```

**Bloc à insérer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  39;
```

**3.3 — ancre** (ligne 1508) :

```ada
      B( 16#4D# ); B( 16#8D# ); B( 16#34# ); B( 16#C6# );							--| lea r14, [r14 + 8*rax]

    elsif  M = "HEAP_ALLOC"  then									--| alloue N octets (arrondis qword) sur la
```

**Bloc à remplacer** :

```ada
      E_POP_RAX;											--| rax = taille demandee
      B( 16#48# ); B( 16#83# ); B( 16#C0# ); B( 16#07# );							--| add rax, 7
      B( 16#48# ); B( 16#C1# ); B( 16#F8# ); B( 16#03# );							--| sar rax, 3	nombre de qwords
      B( 16#48# ); B( 16#C1# ); B( 16#E0# ); B( 16#03# );							--| shl rax, 3	taille alignee en octets
      B( 16#49# ); B( 16#29# ); B( 16#C4# );								--| sub r12, rax	tas descendant depuis le haut reserve
      B( 16#4C# ); B( 16#89# ); B( 16#E0# );								--| mov rax, r12	adresse du nouveau bloc
      E_PUSH_RAX;
```

**Bloc à insérer** :

```ada
      B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );							--| mov rax, [rbp]	taille demandee (non signee), laissee au sommet
      B( 16#49# ); B( 16#8D# ); B( 16#4C# ); B( 16#24# ); B( 16#F8# );					--| lea rcx, [r12-8]	lot Booch A20 : le tas est un bloc aligne
      B( 16#81# ); B( 16#E1# );  D32( HEAP_SIZE - 1 );							--| and ecx, TAILLE_TAS-1	rcx = place restante
      B( 16#48# ); B( 16#39# ); B( 16#C8# );								--| cmp rax, rcx
      E_JCC_SE( 16#87# );										--| ja se_raise_	faute 136 : STORAGE_ERROR, r12 inchange
      B( 16#48# ); B( 16#83# ); B( 16#C0# ); B( 16#07# );							--| add rax, 7
      B( 16#48# ); B( 16#83# ); B( 16#E0# ); B( 16#F8# );							--| and rax, -8	taille alignee en octets
      B( 16#49# ); B( 16#29# ); B( 16#C4# );								--| sub r12, rax	tas descendant depuis le haut reserve
      B( 16#4C# ); B( 16#89# ); B( 16#65# ); B( 16#00# );							--| mov [rbp], r12	adresse du nouveau bloc a la place de la taille
```

**3.4 — ancre** (ligne 1898) :

```ada
  --|  AMORCAGE (codi queue) : org 0x400000, entree 0x400078 (= 64 ELF +
```

**Bloc à remplacer** :

```ada
  --|  56 Phdr), 82 octets : xor rax ; mmap tas 64 Mo (r12 = haut) ; pile
```

**Bloc à insérer** :

```ada
  --|  56 Phdr) : xor rax ; mmap tas 2 x 64 Mo (r12 = haut du bloc aligne, lot Booch A20) ; pile
```

**3.5 — ancre** (ligne 1916) :

```ada
  begin
    B( 16#48# ); B( 16#31# ); B( 16#C0# );				--| xor rax, rax

```

**Bloc à remplacer** :

```ada
    --  tas : mmap anonyme 64 Mo
    B( 16#48# ); B( 16#31# ); B( 16#FF# );				--| xor rdi, rdi
    B( 16#BE# );  D32( HEAP_SIZE );					--| mov esi, TAILLE_TAS
```

**Bloc à insérer** :

```ada
    --  tas : mmap anonyme de 2 x 64 Mo, dont on garde le bloc de 64 Mo aligne sur 64 Mo (lot Booch A20)
    B( 16#48# ); B( 16#31# ); B( 16#FF# );				--| xor rdi, rdi
    B( 16#BE# );  D32( 2 * HEAP_SIZE );					--| mov esi, 2 * TAILLE_TAS
```

**3.6 — ancre** (ligne 1926) :

```ada
    B( 16#45# ); B( 16#31# ); B( 16#C9# );				--| xor r9d, r9d
    B( 16#6A# ); B( 16#09# );  B( 16#58# );				--| push 9 ; pop rax
    B( 16#0F# ); B( 16#05# );						--| syscall
```

**Bloc à remplacer** :

```ada
    B( 16#4C# ); B( 16#8D# ); B( 16#A0# );  D32( HEAP_SIZE );		--| lea r12, [rax + TAILLE_TAS]
```

**Bloc à insérer** :

```ada
    B( 16#4C# ); B( 16#8D# ); B( 16#24# ); B( 16#30# );			--| lea r12, [rax + rsi]  (rsi conserve par le syscall)
    B( 16#49# ); B( 16#81# ); B( 16#E4# );  D32( - HEAP_SIZE );		--| and r12, -TAILLE_TAS  haut du bloc aligne
```

## Bloc 4 — `src/target_code/target_code-emits-arm64_target.adb`

Longueur de `HEAP_ALLOC` (36 → 40), son code, les deux retouches de l'amorçage (même nombre de mots).

**4.1 — ancre** (ligne 710) :

```ada
    elsif  M = "CO_VAR"  then return  28;								--| POP_RAX + 5 mots

```

**Bloc à remplacer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  36;
```

**Bloc à insérer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  40;
```

**4.2 — ancre** (ligne 1381) :

```ada
--			T A S ,   B L O C S

    elsif  M = "HEAP_ALLOC"  then
```

**Bloc à remplacer** :

```ada
      DD( 16#F94003A0# );										--| POP_RAX : ldr x0, [x29]
      DD( 16#D10023BD# );										--|           sub x29, x29, #8
      DD( 16#91001C00# );										--| add x0, x0, #7
      DD( 16#D343FC00# );										--| lsr x0, x0, #3
      DD( 16#D37DF000# );										--| lsl x0, x0, #3
      DD( 16#CB000339# );										--| sub x25, x25, x0
      DD( 16#AA1903E0# );										--| mov x0, x25
      DD( 16#F80083A0# );										--| PUSH_RAX : stur x0, [x29, #8]
      DD( 16#910023BD# );										--|            add x29, x29, #8
```

**Bloc à insérer** :

```ada
      DD( 16#F94003A0# );										--| ldr x0, [x29]  taille demandee (non signee), laissee au sommet
      DD( 16#D1002321# );										--| sub x1, x25, #8  lot Booch A20 : le tas est un bloc aligne
      DD( 16#92406421# );										--| and x1, x1, #0x3FFFFFF  x1 = place restante
      DD( 16#EB01001F# );										--| cmp x0, x1
      DD( 16#54000049# );										--| b.ls +8  (assez de place : enjambe le b)
      E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) ) );				--| faute 136 : STORAGE_ERROR, x25 inchange
      DD( 16#91001C00# );										--| add x0, x0, #7
      DD( 16#927DF000# );										--| and x0, x0, #-8  taille alignee en octets
      DD( 16#CB000339# );										--| sub x25, x25, x0
      DD( 16#F90003B9# );										--| str x25, [x29]  adresse du bloc a la place de la taille
```

**4.3 — ancre** (ligne 1740) :

```ada
    COPILE_BASE		: constant SYMBOLS.VALUE_TYPE
			:= ENTRY_PT + 8 * ( ( ASM + 7 ) / 8 );						--| co_pile_start du codi
  begin
```

**Bloc à remplacer** :

```ada
    --  tas : mmap anonyme 64 Mo (x8 = 222)
    DD( 16#D2800000# );										--| mov x0, #0
    DD( 16#D2800801# );										--| mov x1, #64
    DD( 16#D36CAC21# );										--| lsl x1, x1, #20 = 64 MiB
```

**Bloc à insérer** :

```ada
    --  tas : mmap anonyme de 2 x 64 Mo (x8 = 222), dont on garde le bloc de 64 Mo aligne sur 64 Mo (lot Booch A20)
    DD( 16#D2800000# );										--| mov x0, #0
    DD( 16#D2801001# );										--| mov x1, #128
    DD( 16#D36CAC21# );										--| lsl x1, x1, #20 = 128 MiB
```

**4.4 — ancre** (ligne 1750) :

```ada
    DD( 16#D2800005# );										--| mov x5, #0
    DD( 16#D2801BC8# );										--| mov x8, #222  sys_mmap
    DD( 16#D4000001# );										--| svc #0
```

**Bloc à remplacer** :

```ada
    DD( 16#D2A08010# );										--| movz x16, #0x400, lsl #16 = 64 MiB
    DD( 16#8B100019# );										--| add x25, x0, x16  haut du tas
```

**Bloc à insérer** :

```ada
    DD( 16#8B010019# );										--| add x25, x0, x1  (x1 conserve par le svc)
    DD( 16#92669739# );										--| and x25, x25, #-64 MiB  haut du bloc aligne
```

## Bloc 5 — `src/target_code/target_code-emits-riscv64_target.adb`

Longueur de `HEAP_ALLOC` (36 → 44), son code, l'amorçage : un mot de plus avant l'`auipc` de la co-pile, d'où `ENTRY_PT + 64`.

**5.1 — ancre** (ligne 762) :

```ada
      return  LINK_LEN( OPV( E, 1, 0 ), SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "loc_siz" ) ) );
    elsif  M = "BEGIN_BLOC_DEF"  then return  8;								--| BRA IMAGES.skip (TRAITS.BRA_SIZE)
    elsif  M = "CO_VAR"  then return  32;
```

**Bloc à remplacer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  36;
```

**Bloc à insérer** :

```ada
    elsif  M = "HEAP_ALLOC"  then return  44;
```

**5.2 — ancre** (ligne 1328) :

```ada
      DD( 16#00A90933# );								--| add  s2, s2, a0  : avance sommet co-pile

    elsif  M = "HEAP_ALLOC"  then
```

**Bloc à remplacer** :

```ada
      E_POP_RAX;									--| POP_RAX
      DD( 16#00750513# );								--| addi a0, a0, 7
      DD( 16#00355513# );								--| srli a0, a0, 3  nombre de qwords
      DD( 16#00351513# );								--| slli a0, a0, 3  taille alignee en octets
      DD( 16#40AA0A33# );								--| sub  s4, s4, a0  tas descendant depuis le haut reserve
      DD( 16#000A0513# );								--| addi a0, s4, 0  adresse du nouveau bloc
      E_PUSH_RAX;									--| PUSH_RAX
```

**Bloc à insérer** :

```ada
      DD( 16#00043503# );								--| ld   a0, 0(s0)  taille demandee (non signee), laissee au sommet
      DD( 16#FF8A0593# );								--| addi a1, s4, -8  lot Booch A20 : le tas est un bloc aligne
      DD( 16#02659593# );								--| slli a1, a1, 38
      DD( 16#0265D593# );								--| srli a1, a1, 38  a1 = place restante (26 bits de poids faible)
      DD( 16#00A5F663# );								--| bgeu a1, a0, +12  (assez de place : enjambe le saut)
      E_B( SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.se_raise_" ) ) );		--| faute 136 : STORAGE_ERROR, s4 inchange
      DD( 16#00750513# );								--| addi a0, a0, 7
      DD( 16#FF857513# );								--| andi a0, a0, -8  taille alignee en octets
      DD( 16#40AA0A33# );								--| sub  s4, s4, a0  tas descendant depuis le haut reserve
      DD( 16#01443023# );								--| sd   s4, 0(s0)  adresse du bloc a la place de la taille
```

**5.3 — ancre** (ligne 1703) :

```ada
    COPILE_BASE		: constant SYMBOLS.VALUE_TYPE
			:= ENTRY_PT + 8 * ( ( ASM + 7 ) / 8 );						--| co_pile_start du codi
    REL			: constant SYMBOLS.VALUE_TYPE
```

**Bloc à remplacer** :

```ada
			:= COPILE_BASE - ( ENTRY_PT + 60 );							--| PC-relatif depuis l'auipc (16e mot)
  begin
    --  tas : mmap anonyme 64 Mo (a7 = 222)  ;  pile montante + display
    DD( 16#00000513# );									--| addi a0, x0, 0
    DD( 16#040005B7# );									--| lui  a1, 0x4000  64 MiB
```

**Bloc à insérer** :

```ada
			:= COPILE_BASE - ( ENTRY_PT + 64 );							--| PC-relatif depuis l'auipc (17e mot)
  begin
    --  tas : mmap anonyme de 2 x 64 Mo (a7 = 222), dont on garde le bloc de 64 Mo aligne sur 64 Mo
    --  (lot Booch A20)  ;  pile montante + display
    DD( 16#00000513# );									--| addi a0, x0, 0
    DD( 16#080005B7# );									--| lui  a1, 0x8000  128 MiB
```

**5.4 — ancre** (ligne 1714) :

```ada
    DD( 16#00000793# );									--| addi a5, x0, 0
    DD( 16#0DE00893# );									--| addi a7, x0, 222  sys_mmap
    DD( 16#00000073# );									--| ecall
```

**Bloc à remplacer** :

```ada
    DD( 16#040002B7# );									--| lui  t0, 0x4000  64 MiB
    DD( 16#00550A33# );									--| add  s4, a0, t0  haut du tas
```

**Bloc à insérer** :

```ada
    DD( 16#00B50A33# );									--| add  s4, a0, a1  (a1 conserve par l'ecall)
    DD( 16#FC0002B7# );									--| lui  t0, 0xFC000  -64 MiB
    DD( 16#005A7A33# );									--| and  s4, s4, t0  haut du bloc aligne
```

## Bloc 6 — `src/expander/fasmg/codi_x86_64L.finc` — le miroir FASMG

Mêmes octets que le bloc 3.

**6.1 — ancre** (ligne 865) :

```asm
  local disp
  dd disp
  disp = STANDARD.ne_raise_-$
```

**Bloc à insérer** (après l'ancre) :

```asm
end macro
;			------
macro			JCC_SE	cc*				; lot Booch A20 : jcc rel32 vers STANDARD.se_raise_
;			------					; (V8 : faute 136 = raise STORAGE_ERROR)
  db 0x0F, cc							; 87 ja
  local disp
  dd disp
  disp = STANDARD.se_raise_-$
```

**6.2 — ancre** (ligne 1746) :

```asm
;			----------
macro			HEAP_ALLOC				; Allocation bump-pointer pour Ada new : taille en octets sur pile, laisse @bloc
;			----------
```

**Bloc à remplacer** :

```asm
  POP_RAX								; rax = taille demandee
  db 0x48, 0x83, 0xC0, 0x07						; add rax, 7
  db 0x48, 0xC1, 0xF8, 0x03						; sar rax, 3	nombre de qwords
  db 0x48, 0xC1, 0xE0, 0x03						; shl rax, 3	taille alignee en octets
  db 0x49, 0x29, 0xC4						; sub r12, rax	tas descendant depuis le haut reserve
  db 0x4C, 0x89, 0xE0						; mov rax, r12	adresse du nouveau bloc
  PUSH_RAX
```

**Bloc à insérer** :

```asm
;	Lot Booch A20 : le tas est un bloc de TAILLE_TAS aligne sur TAILLE_TAS ; la place restante se lit donc
;	dans r12 seul. Demande trop grande : faute 136 de LLIR V8 (STORAGE_ERROR), taille au sommet, r12 inchange.
  db 0x48, 0x8B, 0x45, 0x00						; mov rax, [rbp]	taille demandee (non signee), laissee au sommet
  db 0x49, 0x8D, 0x4C, 0x24, 0xF8					; lea rcx, [r12-8]
  db 0x81, 0xE1							; and ecx, TAILLE_TAS-1	rcx = place restante
  dd TAILLE_TAS-1
  db 0x48, 0x39, 0xC8						; cmp rax, rcx
  JCC_SE 0x87							; ja se_raise_
  db 0x48, 0x83, 0xC0, 0x07						; add rax, 7
  db 0x48, 0x83, 0xE0, 0xF8						; and rax, -8	taille alignee en octets
  db 0x49, 0x29, 0xC4						; sub r12, rax	tas descendant depuis le haut reserve
  db 0x4C, 0x89, 0x65, 0x00						; mov [rbp], r12	adresse du nouveau bloc a la place de la taille
```

**6.3 — ancre** (ligne 2400) :

```asm
TAILLE_TAS = 64*1024*1024						; TAS = 64 Mo

  db 0x48, 0x31, 0xFF						; xor rdi, rdi		(addr = NULL, le noyau choisit)
```

**Bloc à remplacer** :

```asm
  db 0xBE								; mov esi, TAILLE_TAS
  dd TAILLE_TAS
```

**Bloc à insérer** :

```asm
  db 0xBE								; mov esi, 2*TAILLE_TAS	(lot Booch A20 : on garde le bloc aligne)
  dd 2*TAILLE_TAS
```

**6.4 — ancre** (ligne 2410) :

```asm
  db 0x6A, 0x09							; push 9
  db 0x58								; pop rax			(rax = 9 = sys_mmap)
  db 0x0F, 0x05							; syscall
```

**Bloc à remplacer** :

```asm
  db 0x4C, 0x8D, 0xA0						; lea r12, [rax + TAILLE_TAS]		(r12 = fin de zone = haut du tas descendant)
  dd TAILLE_TAS
```

**Bloc à insérer** :

```asm
  db 0x4C, 0x8D, 0x24, 0x30						; lea r12, [rax + rsi]		(rsi conserve par le syscall)
  db 0x49, 0x81, 0xE4						; and r12, -TAILLE_TAS		(r12 = haut du bloc aligne = haut du tas descendant)
  dd (-TAILLE_TAS) and 0xFFFFFFFF
```

## Bloc 7 — `src/expander/fasmg/codi_arm64L.finc`

Mêmes mots que le bloc 4.

**7.1 — ancre** (ligne 1897) :

```asm
;			----------
; x25 est le haut du tas mmap separe. La taille demandee est arrondie a 8,
; le tas croit vers les adresses basses et l'adresse du bloc est empilee.
```

**Bloc à remplacer** :

```asm
  POP_RAX
  dd 0x91001C00							; add x0, x0, #7
  dd 0xD343FC00							; lsr x0, x0, #3
  dd 0xD37DF000							; lsl x0, x0, #3
  dd 0xCB000339							; sub x25, x25, x0
  dd 0xAA1903E0							; mov x0, x25
  PUSH_RAX
```

**Bloc à insérer** :

```asm
; Lot Booch A20 : le tas est un bloc de 64 MiB aligne sur 64 MiB ; la place restante se lit donc dans x25 seul.
; Demande trop grande : faute 136 de LLIR V8 (STORAGE_ERROR), taille au sommet, x25 inchange.
  dd 0xF94003A0							; ldr x0, [x29]  taille demandee (non signee), laissee au sommet
  dd 0xD1002321							; sub x1, x25, #8
  dd 0x92406421							; and x1, x1, #0x3FFFFFF  x1 = place restante
  dd 0xEB01001F							; cmp x0, x1
  dd 0x54000049							; b.ls +8
  BRA STANDARD.se_raise_
  dd 0x91001C00							; add x0, x0, #7
  dd 0x927DF000							; and x0, x0, #-8
  dd 0xCB000339							; sub x25, x25, x0
  dd 0xF90003B9							; str x25, [x29]  adresse du bloc a la place de la taille
```

**7.2 — ancre** (ligne 2572) :

```asm
; ABI Linux AArch64 : x8=222, arguments x0..x5, retour x0.
TAILLE_TAS = 64*1024*1024
  dd 0xD2800000							; mov x0, #0
```

**Bloc à remplacer** :

```asm
  dd 0xD2800801							; mov x1, #64
  dd 0xD36CAC21							; lsl x1, x1, #20 = 64 MiB
```

**Bloc à insérer** :

```asm
  dd 0xD2801001							; mov x1, #128	(lot Booch A20 : on garde le bloc aligne)
  dd 0xD36CAC21							; lsl x1, x1, #20 = 128 MiB
```

**7.3 — ancre** (ligne 2580) :

```asm
  dd 0xD2800005							; mov x5, #0
  dd 0xD2801BC8							; mov x8, #222  sys_mmap
  dd 0xD4000001							; svc #0
```

**Bloc à remplacer** :

```asm
  dd 0xD2A08010							; movz x16, #0x400, lsl #16 = 64 MiB
  dd 0x8B100019							; add x25, x0, x16  haut du tas descendant
```

**Bloc à insérer** :

```asm
  dd 0x8B010019							; add x25, x0, x1  (x1 conserve par le svc)
  dd 0x92669739							; and x25, x25, #-64 MiB  haut du bloc aligne = haut du tas descendant
```

## Bloc 8 — `src/expander/fasmg/codi_riscv64L.finc`

Mêmes mots que le bloc 5 ; le déplacement de la co-pile y est calculé depuis `$`, rien d'autre à changer.

**8.1 — ancre** (ligne 2007) :

```asm
macro			HEAP_ALLOC				; Allocation bump-pointer pour Ada new : taille en octets sur pile, laisse @bloc
;			----------
;	Le tas descend depuis s4, initialise avec le sp Linux initial avant reservation de la zone TLALOC.
```

**Bloc à remplacer** :

```asm
  POP_RAX								; a0 = taille demandee
  dd 0x00750513							; addi a0, a0, 7
  dd 0x00355513							; srli a0, a0, 3		nombre de qwords
  dd 0x00351513							; slli a0, a0, 3		taille alignee en octets
  dd 0x40AA0A33							; sub  s4, s4, a0		tas descendant depuis le haut reserve
  dd 0x000A0513							; addi a0, s4, 0		adresse du nouveau bloc
  PUSH_RAX
```

**Bloc à insérer** :

```asm
;	Lot Booch A20 : le tas est un bloc de 64 MiB aligne sur 64 MiB ; la place restante se lit donc dans s4 seul.
;	Demande trop grande : faute 136 de LLIR V8 (STORAGE_ERROR), taille au sommet, s4 inchange.
  dd 0x00043503							; ld   a0, 0(s0)		taille demandee (non signee), laissee au sommet
  dd 0xFF8A0593							; addi a1, s4, -8
  dd 0x02659593							; slli a1, a1, 38
  dd 0x0265D593							; srli a1, a1, 38		a1 = place restante
  dd 0x00A5F663							; bgeu a1, a0, +12
  BRA STANDARD.se_raise_
  dd 0x00750513							; addi a0, a0, 7
  dd 0xFF857513							; andi a0, a0, -8		taille alignee en octets
  dd 0x40AA0A33							; sub  s4, s4, a0		tas descendant depuis le haut reserve
  dd 0x01443023							; sd   s4, 0(s0)		adresse du nouveau bloc a la place de la taille
```

**8.2 — ancre** (ligne 2680) :

```asm
;		METTRE EN PLACE LE TAS SEPARE (mmap anonyme de 64 MiB)
TAILLE_TAS = 64*1024*1024
  dd 0x00000513							; addi a0, x0, 0
```

**Bloc à remplacer** :

```asm
  dd 0x040005B7							; lui  a1, 0x4000	64 MiB
```

**Bloc à insérer** :

```asm
  dd 0x080005B7							; lui  a1, 0x8000	128 MiB (lot Booch A20 : on garde le bloc aligne)
```

**8.3 — ancre** (ligne 2687) :

```asm
  dd 0x00000793							; addi a5, x0, 0
  dd 0x0DE00893							; addi a7, x0, 222
  dd 0x00000073							; ecall
```

**Bloc à remplacer** :

```asm
  dd 0x040002B7							; lui  t0, 0x4000	64 MiB
  dd 0x00550A33							; add  s4, a0, t0
```

**Bloc à insérer** :

```asm
  dd 0x00B50A33							; add  s4, a0, a1	(a1 conserve par l'ecall)
  dd 0xFC0002B7							; lui  t0, 0xFC000	-64 MiB
  dd 0x005A7A33							; and  s4, s4, t0	haut du bloc aligne
```
