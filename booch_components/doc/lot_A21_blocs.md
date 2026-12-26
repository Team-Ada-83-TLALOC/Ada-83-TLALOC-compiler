# Lot A21 — `STORAGE_ERROR` à l'épuisement de la co-pile (contrôle de limite de `CO_VAR`)

Base : dépôt à `11d1f99`. Trois fichiers, x86-64 seulement : l'émetteur, la longueur de l'amorçage et le
miroir FASMG. Le même changement est dans `lot_A21.patch`. Témoin : `copile1.ada`. LLIR V8 n'est pas
touchée : le lot met l'implantation native en accord avec elle.

## Pourquoi

B09 l'a mesuré : `CO_VAR` réservait sur la co-pile sans regarder sa fin. Épuiser la co-pile (16 Gio pour le
programme principal, 32 Kio par défaut pour une tâche) faisait mourir le programme d'une faute de segmentation,
ou, dans une tâche, écraser silencieusement la mémoire voisine. Les tests ACVC `CB1010C` et `CB1010D` étaient
déjà en échec pour cette raison. La gestion des temporaires de boucle reste à reprendre plus tard (décision du
13 décembre) ; ce lot ne fait que signaler proprement l'épuisement.

LLIR V8 prévoit tout : faute 135 si `CSP` dépasserait `LIM_CSP` (pour `CO_VAR` et `LINK`), qui vaut
`raise STORAGE_ERROR` ; faute précise (`n` reste au sommet, `CSP` inchangé) ; `n` non signé ; `LIM_CSP` fait
partie du contexte de la tâche (`CTX_SAVE` et `CTX_RESTORE`, déplacement 64), avec une réserve `R_CSP` de
1 Kio. Le noyau de tâches calcule déjà `LIM_CSP` pour chaque tâche (`TASKING.PREPARER`), mais l'implantation
x86 écrivait 0 à sa place et l'ignorait à la reprise.

## Ce que fait le lot

- **Où ranger `LIM_CSP`** : le mot 15 de la zone de display, `[r15 + 120]`. Le display n'utilise que les mots
  0 à 14 (LLIR interdit le niveau 15), la pile de travail commence au mot 32, et ni `EXC_MACH` ni
  `EXC_RAISE` ne copient au-delà du niveau utile. Comme le display, cette cellule est unique ; elle est
  échangée à chaque commutation.
- **Amorçage** : `LIM_CSP := base de la co-pile + TAILLE_COPILE − 1024` (`lea rcx, [rax + rsi − 1024]`,
  `rsi` étant conservé par l'appel `mmap`). 12 octets de plus : `PROLOGUE_SIZE` 107 → 119.
- **`CTX_SAVE`** range `[r15 + 120]` au déplacement 64 du bloc ; **`CTX_RESTORE`** le remet en place. Chaque
  tâche reçoit ainsi la limite que le noyau lui a calculée ; le programme principal retrouve la sienne.
  Longueurs 75 → 79 et 54 → 62 ; le `lea rax, [rip + 60]` du PC de reprise devient `+ 64`.
- **`CO_VAR`** (28 → 41 octets) :

```
mov rax, [rbp]          ; n, laissé au sommet
mov rcx, [r15+120]      ; LIM_CSP
sub rcx, r14            ; place restante
jb  se_raise_           ; CSP déjà au-delà de LIM_CSP
cmp rax, rcx
ja  se_raise_           ; faute 135 : STORAGE_ERROR, r14 inchangé
add rax, 7 ; and rax, -8
mov [rbp], r14          ; adresse du bloc à la place de n
add r14, rax
```

  `LIM_CSP` et `CSP` sont des multiples de 8 : si `n` tient, `n` arrondi tient aussi. Les deux sauts couvrent
  exactement la condition de LLIR, `CSP + n > LIM_CSP`, `n` compris comme non signé. Le trampoline
  `se_raise_` est celui du lot A20.

**Non fait** : le contrôle dans `LINK` (8 octets par appel). Entre deux `CO_VAR`, seuls des `LINK` peuvent
faire avancer `CSP` ; ils épuiseraient la pile de travail bien avant la co-pile, et le `jb` rattrape un `CSP`
déjà au-delà de la limite au `CO_VAR` suivant. AArch64 et riscv64 ne sont pas touchés : à reprendre avec B10.

## Témoin `copile1.ada`

1. Une récursion déclare à chaque niveau un objet local de 200 Mo, jamais écrit sauf un élément : la co-pile
   de 16 Gio s'épuise au niveau 84, `STORAGE_ERROR` est rattrapée, le programme alloue encore ensuite.
2. Une tâche (co-pile de 32 Kio) fait tourner une chaîne de 1 000 caractères par concaténation : avec A21,
   `STORAGE_ERROR` au 29ᵉ tour ; la chaîne correspond au nombre de tours faits et la tâche alloue encore
   (la levée a rendu la co-pile). Une implantation qui rend ses temporaires peut ne jamais lever : le témoin
   l'accepte (GNAT).

GNAT : `PASSED`. TLALOC avant le lot : faute de segmentation. Avec le lot : `PASSED`.

## Bloc 1 — `src/target_code/target_code-emits.adb` — longueur de l'amorçage x86-64



**1.1 — ancre** (ligne 328) :

```ada
		     PAD_BYTE		=> 16#90#,						--| nop
		     CALL_FRAME		=> 8,
		     MEMSZ_RESERVE		=> 0,							--| co-pile obtenue par mmap dans l'amorcage
```

**Bloc à remplacer** :

```ada
		     PROLOGUE_SIZE		=> 107,							--| lot Booch A20 : + 4 (tas aligne)
```

**Bloc à insérer** :

```ada
		     PROLOGUE_SIZE		=> 119,							--| lots Booch A20 (+ 4, tas aligne), A21 (+ 12, LIM_CSP)
```

## Bloc 2 — `src/target_code/target_code-emits-x86_64_target.adb`

Dans l'ordre du fichier : longueurs de `CO_VAR`, `SYS_CTX_SAVE`, `SYS_CTX_RESTORE` ; code de `CO_VAR` ; `SYS_CTX_SAVE` ; `SYS_CTX_RESTORE` ; commentaire et amorçage.

**2.1 — ancre** (ligne 685) :

```ada
    elsif  M = "BEGIN_BLOC_DEF"  then return 5;								--| BRA IMAGES.skip (les db suivent, inline)

```

**Bloc à remplacer** :

```ada
    elsif  M = "CO_VAR"  then return  28;
```

**Bloc à insérer** :

```ada
    elsif  M = "CO_VAR"  then return  41;
```

**2.2 — ancre** (ligne 734) :

```ada
--				SPECIFIQUE  L I N U X   X86-64

    elsif  M = "SYS_CLOCK_GETTIME"  then return  19;							--| clock_gettime(REALTIME, @timespec)
```

**Bloc à remplacer** :

```ada
    elsif  M = "SYS_CTX_SAVE"  then return  75;								--| POP_RDI (8) + lea (7) + 52 + PUSH_RAX (8)
    elsif  M = "SYS_CTX_RESTORE"  then return  54;							--| POP_RBX (8) + 36 + PUSH_RAX (8) + jmp (2)
```

**Bloc à insérer** :

```ada
    elsif  M = "SYS_CTX_SAVE"  then return  79;								--| POP_RDI (8) + lea (7) + 52 + PUSH_RAX (8)
    elsif  M = "SYS_CTX_RESTORE"  then return  62;							--| POP_RBX (8) + 36 + PUSH_RAX (8) + jmp (2)
```

**2.3 — ancre** (ligne 1512) :

```ada
--      null;											--| pure declaration : zero octet

    elsif  M = "CO_VAR"  then										--| alloue N octets (arrondis qword) sur la
```

**Bloc à remplacer** :

```ada
      E_POP_RAX;											--| co-pile, empile l'adresse de debut de bloc
      B( 16#4C# ); B( 16#89# ); B( 16#75# ); B( 16#08# );							--| mov [rbp+8], r14
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#08# );							--| lea rbp, [rbp+8]
      B( 16#48# ); B( 16#83# ); B( 16#C0# ); B( 16#07# );							--| add rax, 7
      B( 16#48# ); B( 16#C1# ); B( 16#F8# ); B( 16#03# );							--| sar rax, 3
      B( 16#4D# ); B( 16#8D# ); B( 16#34# ); B( 16#C6# );							--| lea r14, [r14 + 8*rax]
```

**Bloc à insérer** :

```ada
      B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );							--| mov rax, [rbp]	taille demandee (non signee), laissee au sommet
      B( 16#49# ); B( 16#8B# ); B( 16#4F# ); B( 16#78# );							--| mov rcx, [r15+120]	lot Booch A21 : LIM_CSP de la tache courante
      B( 16#4C# ); B( 16#29# ); B( 16#F1# );								--| sub rcx, r14	rcx = place restante
      E_JCC_SE( 16#82# );										--| jb se_raise_	CSP deja au-dela de LIM_CSP
      B( 16#48# ); B( 16#39# ); B( 16#C8# );								--| cmp rax, rcx
      E_JCC_SE( 16#87# );										--| ja se_raise_	faute 135 : STORAGE_ERROR, r14 inchange
      B( 16#48# ); B( 16#83# ); B( 16#C0# ); B( 16#07# );							--| add rax, 7
      B( 16#48# ); B( 16#83# ); B( 16#E0# ); B( 16#F8# );							--| and rax, -8	(LIM_CSP et r14 multiples de 8 : reste <= place)
      B( 16#4C# ); B( 16#89# ); B( 16#75# ); B( 16#00# );							--| mov [rbp], r14	adresse du bloc a la place de la taille
      B( 16#49# ); B( 16#01# ); B( 16#C6# );								--| add r14, rax
```

**2.4 — ancre** (ligne 1708) :

```ada
    elsif  M = "SYS_CTX_SAVE"  then									--| service machine 16 (LLIR V8) : ( @blk -- 0 )
      E_POP_RDI;											--| rdi = @blk
```

**Bloc à remplacer** :

```ada
      B( 16#48# ); B( 16#8D# ); B( 16#05# ); D32( 60 );						--| lea rax, [rip + 60] : PC suivant
```

**Bloc à insérer** :

```ada
      B( 16#48# ); B( 16#8D# ); B( 16#05# ); D32( 64 );						--| lea rax, [rip + 64] : PC suivant
```

**2.5 — ancre** (ligne 1718) :

```ada
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#28# );						--| mov [rdi+40], rax	DR
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#30# );						--| mov [rdi+48], rax	LIM_DSP
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#38# );						--| mov [rdi+56], rax	LIM_RSP
```

**Bloc à remplacer** :

```ada
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#40# );						--| mov [rdi+64], rax	LIM_CSP
```

**Bloc à insérer** :

```ada
      B( 16#49# ); B( 16#8B# ); B( 16#4F# ); B( 16#78# );						--| mov rcx, [r15+120]	lot Booch A21
      B( 16#48# ); B( 16#89# ); B( 16#4F# ); B( 16#40# );						--| mov [rdi+64], rcx	LIM_CSP
```

**2.6 — ancre** (ligne 1731) :

```ada
      B( 16#4C# ); B( 16#89# ); B( 16#FF# );								--| mov rdi, r15
      B( 16#B9# ); B( 16#0F# ); B( 16#00# ); B( 16#00# ); B( 16#00# );					--| mov ecx, 15
      B( 16#F3# ); B( 16#48# ); B( 16#A5# );								--| rep movsq		DISPLAY[0..14]
```

**Bloc à insérer** (après l'ancre) :

```ada
      B( 16#48# ); B( 16#8B# ); B( 16#43# ); B( 16#40# );						--| mov rax, [rbx+64]	LIM_CSP (lot Booch A21)
      B( 16#49# ); B( 16#89# ); B( 16#47# ); B( 16#78# );						--| mov [r15+120], rax	mot 15 du display
```

**2.7 — ancre** (ligne 1912) :

```ada
  --|  AMORCAGE (codi queue) : org 0x400000, entree 0x400078 (= 64 ELF +
  --|  56 Phdr) : xor rax ; mmap tas 2 x 64 Mo (r12 = haut du bloc aligne, lot Booch A20) ; pile
```

**Bloc à remplacer** :

```ada
  --|  montante (rsp -4 Mo, r15 display 32, rbp, FP0) ; co-pile (r14 =
```

**Bloc à insérer** :

```ada
  --|  montante (rsp -4 Mo, r15 display 32, rbp, FP0) ; LIM_CSP en [r15+120] (A21) ; co-pile (r14 =
```

**2.8 — ancre** (ligne 1957) :

```ada
    B( 16#00# ); B( 16#01# ); B( 16#00# ); B( 16#00# );			--| lea rbp, [rsp + 8*32]
    B( 16#49# ); B( 16#89# ); B( 16#2F# );				--| mov [r15], rbp

```

**Bloc à remplacer** :

```ada
    --  co-pile
```

**Bloc à insérer** :

```ada
    --  co-pile ; LIM_CSP du programme principal dans le mot 15 du display (lot Booch A21) :
    --  fin de la reserve moins R_CSP (1 Kio, LLIR V8), rsi = TAILLE_COPILE conserve par le syscall
    B( 16#48# ); B( 16#8D# ); B( 16#8C# ); B( 16#30# );  D32( -1024 );		--| lea rcx, [rax + rsi - 1024]
    B( 16#49# ); B( 16#89# ); B( 16#4F# ); B( 16#78# );			--| mov [r15+120], rcx
```

## Bloc 3 — `src/expander/fasmg/codi_x86_64L.finc` — le miroir FASMG

Mêmes octets que le bloc 2.

**3.1 — ancre** (ligne 1743) :

```asm
;			------
macro			CO_VAR					; Allocation d'un bloc sur la co-pile taille en octets sur la pile standard, laisse l'adresse de debut de bloc sur la pile
;			------
```

**Bloc à remplacer** :

```asm
  POP_RAX								; la taille d'allocation a ete empilee, la mettre dans rax
  db 0x4C, 0x89, 0x75, 0x08						; mov QWORD PTR [rbp+8], r14		(empiler le haut de co-pile R14 sur la pile standard)
  db 0x48, 0x8D, 0x6D, 0x08						; lea rbp, [rbp+0x8]		(puis MONTER le rbp sur la valeur ecrite car pile croissante vers adresses hautes)
  db 0x48, 0x83, 0xC0, 0x07						; add rax, 7
  db 0x48, 0xC1, 0xF8, 0x03						; sar rax, 3			(diviser par 8, rax est positif normalement)
  db 0x4D, 0x8D, 0x34, 0xC6						; lea r14, [r14 + 8*rax]		(mettre le sommet de co-pile aligne sur qword)
```

**Bloc à insérer** :

```asm
;	Lot Booch A21 : LIM_CSP de la tache courante est le mot 15 du display ([r15+120]). Demande trop grande, ou CSP
;	deja au-dela : faute 135 de LLIR V8 (STORAGE_ERROR), taille au sommet, r14 inchange.
  db 0x48, 0x8B, 0x45, 0x00						; mov rax, [rbp]		taille demandee (non signee), laissee au sommet
  db 0x49, 0x8B, 0x4F, 0x78						; mov rcx, [r15+120]		LIM_CSP
  db 0x4C, 0x29, 0xF1						; sub rcx, r14		rcx = place restante
  JCC_SE 0x82							; jb se_raise_
  db 0x48, 0x39, 0xC8						; cmp rax, rcx
  JCC_SE 0x87							; ja se_raise_
  db 0x48, 0x83, 0xC0, 0x07						; add rax, 7
  db 0x48, 0x83, 0xE0, 0xF8						; and rax, -8		taille alignee
  db 0x4C, 0x89, 0x75, 0x00						; mov [rbp], r14		adresse du bloc a la place de la taille
  db 0x49, 0x01, 0xC6						; add r14, rax
```

**3.2 — ancre** (ligne 2073) :

```asm
  db 0x48, 0x89, 0x47, 0x28						; mov [rdi+40], rax		DR = 0
  db 0x48, 0x89, 0x47, 0x30						; mov [rdi+48], rax		LIM_DSP
  db 0x48, 0x89, 0x47, 0x38						; mov [rdi+56], rax		LIM_RSP
```

**Bloc à remplacer** :

```asm
  db 0x48, 0x89, 0x47, 0x40						; mov [rdi+64], rax		LIM_CSP
```

**Bloc à insérer** :

```asm
  db 0x49, 0x8B, 0x4F, 0x78						; mov rcx, [r15+120]		LIM_CSP (lot Booch A21)
  db 0x48, 0x89, 0x4F, 0x40						; mov [rdi+64], rcx		LIM_CSP
```

**3.3 — ancre** (ligne 2090) :

```asm
  db 0x4C, 0x89, 0xFF						; mov rdi, r15		(destination : le display)
  db 0xB9, 0x0F, 0x00, 0x00, 0x00					; mov ecx, 15
  db 0xF3, 0x48, 0xA5						; rep movsq			DISPLAY[0..14]
```

**Bloc à insérer** (après l'ancre) :

```asm
  db 0x48, 0x8B, 0x43, 0x40						; mov rax, [rbx+64]		LIM_CSP (lot Booch A21)
  db 0x49, 0x89, 0x47, 0x78						; mov [r15+120], rax		mot 15 du display
```

**3.4 — ancre** (ligne 2444) :

```asm
  db 0x48, 0x8D, 0xAC, 0x24, 0x00, 0x01, 0x00, 0x00			; lea rbp, [rsp + 8*32]		(bas de pile croissante au dessus du display)
  db 0x49, 0x89, 0x2F						; mov [r15], rbp			(frame pointer level 0)

```

**Bloc à remplacer** :

```asm
;		METTRE EN PLACE LA CO-PILE

```

**Bloc à insérer** :

```asm
;		METTRE EN PLACE LA CO-PILE ; LIM_CSP du programme principal dans le mot 15 du display (lot Booch A21)

  db 0x48, 0x8D, 0x8C, 0x30						; lea rcx, [rax + rsi - 1024]	(fin de la reserve moins R_CSP ; rsi conserve)
  dd -1024 and 0xFFFFFFFF
  db 0x49, 0x89, 0x4F, 0x78						; mov [r15+120], rcx
```
