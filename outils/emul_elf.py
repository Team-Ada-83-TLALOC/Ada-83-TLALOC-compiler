#!/usr/bin/env python3
# emul_elf.py <executable TLALOC arm64 ou riscv64> [base du mmap, hexa] : execute sous unicorn un executable statique
# Linux produit par TLALOC pour AArch64 ou riscv64, avec les seuls appels systeme dont un programme sans tache a besoin
# (mmap anonyme, write, exit ; les autres sont signales). Faute d'emulateur complet dans la zone de travail.
import struct, sys
from unicorn import *
from unicorn.arm64_const import *
from unicorn.riscv_const import *
exe = open(sys.argv[1], 'rb').read()
base_mmap = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x7F0012345000		# volontairement non alignee sur 64 Mo
machine = struct.unpack_from('<H', exe, 18)[0]; entree = struct.unpack_from('<Q', exe, 24)[0]
phoff, = struct.unpack_from('<Q', exe, 32); phnum, = struct.unpack_from('<H', exe, 56)
if machine == 183:
    u = Uc(UC_ARCH_ARM64, UC_MODE_ARM); A = [UC_ARM64_REG_X0 + i for i in range(6)]; NR, SP, PC = UC_ARM64_REG_X8, UC_ARM64_REG_SP, UC_ARM64_REG_PC
else:
    assert machine == 243; u = Uc(UC_ARCH_RISCV, UC_MODE_RISCV64)
    A = [UC_RISCV_REG_A0 + i for i in range(6)]; NR, SP, PC = UC_RISCV_REG_A7, UC_RISCV_REG_SP, UC_RISCV_REG_PC
    u.reg_write(UC_RISCV_REG_MSTATUS, u.reg_read(UC_RISCV_REG_MSTATUS) | 0x6000)				# unite flottante en service
P = 0x1000; arr = lambda x: (x + P - 1) & ~(P - 1)
for i in range(phnum):
    t, fl, off, va, pa, fsz, msz, al = struct.unpack_from('<IIQQQQQQ', exe, phoff + 56 * i)
    if t != 1: continue
    d = va & ~(P - 1); taille = arr(va + max(msz, fsz) + (64 << 20)) - d		# marge : la co-pile suit l'image
    u.mem_map(d, taille); u.mem_write(va, exe[off:off + fsz])
PILE = 0x7FFF00000000; u.mem_map(PILE - (16 << 20), 16 << 20); u.reg_write(SP, PILE - 4096)
sortie = []; etat = {'mmap': base_mmap, 'rc': None, 'n': 0}
def appel(uc, intno, _):
    if machine == 243 and intno != 8:								# autre chose qu'un ecall : on arrete
        sys.stderr.write('[exception riscv %d, pc = %#x]\n' % (intno, uc.reg_read(PC))); uc.emu_stop(); return
    n = uc.reg_read(NR); a = [uc.reg_read(r) for r in A]; etat['n'] += 1
    if n == 222:										# mmap
        adr = etat['mmap']; lg = arr(a[1]); uc.mem_map(adr, lg); etat['mmap'] += lg + (1 << 21); uc.reg_write(A[0], adr)
        sys.stderr.write('[mmap %d Mo -> %#x]\n' % (a[1] >> 20, adr))
    elif n == 64:										# write
        sortie.append(bytes(uc.mem_read(a[1], a[2]))); uc.reg_write(A[0], a[2])
    elif n in (93, 94):										# exit
        etat['rc'] = a[0] & 0xFF; uc.emu_stop()
    else:
        sys.stderr.write('[appel systeme %d non emule]\n' % n); uc.reg_write(A[0], (-38) & ((1 << 64) - 1))
u.hook_add(UC_HOOK_INTR, appel)
try:
    u.emu_start(entree, 0)
except UcError as e:
    sys.stderr.write('[arret de l\'emulation : %s, pc = %#x]\n' % (e, u.reg_read(PC)))
sys.stdout.write(b''.join(sortie).decode('latin-1')); sys.stderr.write('[code de sortie : %s ; %d appels systeme]\n' % (etat['rc'], etat['n']))
