#!/usr/bin/env python3
# a20_emul.py : execute sous emulateur (unicorn) les sequences HEAP_ALLOC et d'alignement du tas du lot A20,
# pour les trois cibles, et compare a un modele : bloc [B, B+HS) aligne sur HS, HP dans [B+8, B+HS].
import struct, random
from unicorn import *
from unicorn.x86_const import *
from unicorn.arm64_const import *
from unicorn.riscv_const import *
HS = 64 << 20; CODE = 0x10000; PILE = 0x20000; M = (1 << 64) - 1
def w(*ws): return b''.join(struct.pack('<I', x) for x in ws)
# la branche de faute mene a un mot-sentinelle : on arrete l'emulation a son adresse
X86  = bytes.fromhex('488b4500 498d4c24f8 81e1ffffff03 4839c8 0f87 14000000 4883c007 4883e0f8 4929c4 4c896500') + b'\x90' * 5 + b'\x90'
#        fin normale a l'offset 39 ; faute a l'offset 39 + 5 = 44   (ja rel32 = 0x14 depuis l'offset 24)
def modele(hp, n):
    place = (hp - 8) & (HS - 1)
    if n > place: return None
    return (hp - ((n + 7) & ~7)) & M
def essai(cible, hp, n):
    if cible == 'x86':
        u = Uc(UC_ARCH_X86, UC_MODE_64); code = X86; fin, faute = 39, 44
        rhp, rsp = UC_X86_REG_R12, UC_X86_REG_RBP
    elif cible == 'arm64':
        u = Uc(UC_ARCH_ARM64, UC_MODE_ARM); fin, faute = 40, 44			# b +24 depuis l'offset 20
        code = w(0xF94003A0, 0xD1002321, 0x92406421, 0xEB01001F, 0x54000049, 0x14000006, 0x91001C00, 0x927DF000, 0xCB000339, 0xF90003B9, 0xD503201F, 0xD503201F)
        rhp, rsp = UC_ARM64_REG_X25, UC_ARM64_REG_X29
    else:
        u = Uc(UC_ARCH_RISCV, UC_MODE_RISCV64); fin, faute = 44, 48		# auipc t0, 0 ; jalr x0, 28(t0) depuis l'offset 20
        code = w(0x00043503, 0xFF8A0593, 0x02659593, 0x0265D593, 0x00A5F663, 0x00000297, 0x01C28067, 0x00750513, 0xFF857513, 0x40AA0A33, 0x01443023, 0x00000013, 0x00000013)
        rhp, rsp = UC_RISCV_REG_S4, UC_RISCV_REG_S0
    u.mem_map(CODE, 0x1000); u.mem_map(PILE, 0x1000); u.mem_write(CODE, code)
    u.mem_write(PILE + 0x100, struct.pack('<Q', n)); u.reg_write(rsp, PILE + 0x100); u.reg_write(rhp, hp)
    arret = []
    def h(uc, adr, taille, _):
        if adr - CODE in (fin, faute): arret.append(adr - CODE); uc.emu_stop()
    u.hook_add(UC_HOOK_CODE, h)
    u.emu_start(CODE, CODE + len(code))
    sommet = struct.unpack('<Q', u.mem_read(PILE + 0x100, 8))[0]
    assert u.reg_read(rsp) == PILE + 0x100
    if arret[0] == faute:
        assert u.reg_read(rhp) == hp and sommet == n, (cible, hex(hp), n)		# faute precise
        return None
    assert sommet == u.reg_read(rhp)
    return sommet
random.seed(83); B = 0x7F12_3400_0000 & ~(HS - 1); n_ok = n_f = 0
cas = [(B + HS, 0), (B + HS, 1), (B + HS, 8), (B + HS, HS - 8), (B + HS, HS - 7), (B + HS, HS), (B + HS, HS + 1), (B + HS, M), (B + HS, 1 << 63),
       (B + 8, 0), (B + 8, 1), (B + 16, 8), (B + 16, 9), (B + 4096, 4088), (B + 4096, 4089), (B + HS, (1 << 32) + 8)]
for _ in range(3000):
    hp = B + 8 * random.randint(1, HS // 8)
    n = random.choice([random.randint(0, 64), random.randint(0, HS + 64), max(0, (hp - B - 8) + random.randint(-9, 9)), random.getrandbits(64)])
    cas.append((hp, n))
for c in ('x86', 'arm64', 'riscv64'):
    for hp, n in cas:
        r, m = essai(c, hp, n), modele(hp, n)
        assert r == m, (c, hex(hp), n, r, m)
        if m is not None: assert B + 8 <= m <= B + HS
        n_ok += m is not None; n_f += m is None
print('HEAP_ALLOC : %d cas par cible, 3 cibles : %d allocations, %d fautes, toutes conformes au modele' % (len(cas), n_ok, n_f))
# alignement du haut du tas dans l'amorcage : (base + 2*HS) and -HS
def haut(cible, base):
    if cible == 'x86':
        u = Uc(UC_ARCH_X86, UC_MODE_64); code = bytes.fromhex('4c8d2430 4981e4000000fc'); u.mem_map(CODE, 0x1000); u.mem_write(CODE, code)
        u.reg_write(UC_X86_REG_RAX, base); u.reg_write(UC_X86_REG_RSI, 2 * HS); u.emu_start(CODE, CODE + len(code)); return u.reg_read(UC_X86_REG_R12)
    if cible == 'arm64':
        u = Uc(UC_ARCH_ARM64, UC_MODE_ARM); code = w(0xD2801001, 0xD36CAC21, 0x8B010019, 0x92669739); u.mem_map(CODE, 0x1000); u.mem_write(CODE, code)
        u.reg_write(UC_ARM64_REG_X0, base); u.emu_start(CODE, CODE + len(code)); return u.reg_read(UC_ARM64_REG_X25)
    u = Uc(UC_ARCH_RISCV, UC_MODE_RISCV64); code = w(0x080005B7, 0x00B50A33, 0xFC0002B7, 0x005A7A33); u.mem_map(CODE, 0x1000); u.mem_write(CODE, code)
    u.reg_write(UC_RISCV_REG_A0, base); u.emu_start(CODE, CODE + len(code)); return u.reg_read(UC_RISCV_REG_S4)
for c in ('x86', 'arm64', 'riscv64'):
    for _ in range(500):
        base = random.choice([random.getrandbits(35) << 12, random.getrandbits(21) << 26])
        h = haut(c, base)
        assert h % HS == 0 and base <= h - HS and h <= base + 2 * HS, (c, hex(base), hex(h))
print('amorcage   : 500 bases par cible, bloc [haut - 64 Mo, haut) aligne et contenu dans la zone de 128 Mo')
