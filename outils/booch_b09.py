#!/usr/bin/env python3
# booch_b09.py <dir> <rep> : B09 -- performances. Chaque banc K0n.ada de <dir> est construit par TLALOC (bibliotheque
# Booch de camp_h2), par GNAT -O0 et par GNAT -O2 (les deux avec -gnato -gnatE, controles actifs). On releve le temps de
# construction et la taille de l'ELF, puis on execute <rep> fois chaque executable avec la charge de CHARGES, par
# outils/lanceur (code, RSS maximale, secondes) ; une execution de plus releve la memoire virtuelle de pointe (VmPeak).
# Ecrit <dir>/b09.tsv (une ligne par banc et chaine : mediane, min, max) et <dir>/sorties/.
import os, subprocess, sys, tempfile, time, resource, statistics as st
D = os.path.abspath(sys.argv[1]); REP = int(sys.argv[2]) if len(sys.argv) > 2 else 5
CAMPS = {'tlaloc': '/home/claude/camp_h2', 'tlaloc_rep': '/home/claude/camp_b3'}; GNAT = '/home/claude/gnat_dl/gnat-x86_64-linux-14.2.0-1/bin'; GS = '/home/claude/camp_booch/gnat/src'
LANCEUR = '/home/claude/outils/lanceur'
CHARGES = {'K01': '200000 3', 'K02': '200000 3', 'K03': '200000 3', 'K04': '100000 1000000', 'K05': '20000 100',
           'K06': '1000 1000', 'K07': '2 100000', 'K08': '32 5'}
for x in ('exe', 'sorties', 'g0', 'g2'): os.makedirs('%s/%s' % (D, x), exist_ok=True)
def pile(): resource.setrlimit(resource.RLIMIT_STACK, (1 << 30, 1 << 30))
def construire(n, ch):
    t = time.time()
    if ch.startswith('tlaloc'):
        CAMP = CAMPS[ch]
        p = tempfile.mkdtemp(prefix='b09_'); os.makedirs(p + '/ADA__LIB')
        subprocess.run(['./TLALOC.x86exe'], cwd=CAMP + '/tlaloc_bin', preexec_fn=pile, capture_output=True,
                       input=('PROJECT %s\nPARENT %s/booch\nLOAD %s/%s.ada\nMAKE %s\n' % (p, CAMP, D, n, n)).encode())
        x = '%s/ADA__LIB/%s.x86exe' % (p, n); y = '%s/exe/%s_%s' % (D, n, ch)
        if os.path.exists(x): os.rename(x, y); os.chmod(y, 0o755)
        subprocess.run(['rm', '-r', p])
    else:
        g = '%s/%s' % (D, 'g0' if ch == 'gnat_O0' else 'g2'); y = '%s/exe/%s_%s' % (D, n, ch)
        env = dict(os.environ, PATH=GNAT + ':' + os.environ['PATH'])
        subprocess.run(['gnatchop', '-q', '-w', '%s/%s.ada' % (D, n), g], env=env)
        subprocess.run(['gnatmake', '-q', '-f', '-gnat83', '-gnato', '-gnatE', '-gnatws', '-O0' if ch == 'gnat_O0' else '-O2',
                        '-aI' + GS, n.lower(), '-o', y], cwd=g, env=env, capture_output=True)
    return y if os.path.exists(y) else None, time.time() - t
def vmpeak(x, d):
    p = subprocess.Popen([x], cwd=d, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, preexec_fn=pile); pic = 0
    while p.poll() is None:
        try:
            for l in open('/proc/%d/status' % p.pid):
                if l.startswith('VmPeak:'): pic = max(pic, int(l.split()[1]))
        except OSError: pass
        time.sleep(0.002)
    return pic
out = open(D + '/b09.tsv', 'w')
out.write('banc\tchaine\tconstruction_s\telf_octets\tsortie\ttemps_mediane_s\ttemps_min_s\ttemps_max_s\trss_mediane_ko\tvmpeak_ko\n')
for n in sorted(CHARGES):
    for ch in ('tlaloc', 'tlaloc_rep', 'gnat_O0', 'gnat_O2'):
        x, tc = construire(n, ch)
        if not x: out.write('%s\t%s\t%.1f\tCONSTRUCTION_KO\n' % (n, ch, tc)); continue
        with tempfile.TemporaryDirectory() as d:
            open(d + '/charge.txt', 'w').write(CHARGES[n] + '\n')
            T, R, S = [], [], set()
            for k in range(REP):
                r = subprocess.run([LANCEUR, d + '/trace.txt', '300', x], cwd=d, capture_output=True, text=True, preexec_fn=pile)
                rc, rss, s = r.stdout.split()[-3:]; T.append(float(s)); R.append(int(rss))
                S.add(open(d + '/trace.txt', errors='replace').read().strip() + ('' if rc == '0' else ' [rc %s]' % rc))
            vp = vmpeak(x, d)
        sortie = ' | '.join(sorted(S)).replace('\t', ' ')
        open('%s/sorties/%s_%s.txt' % (D, n, ch), 'w').write(sortie + '\n')
        out.write('%s\t%s\t%.1f\t%d\t%s\t%.3f\t%.3f\t%.3f\t%d\t%d\n' % (n, ch, tc, os.path.getsize(x), sortie, st.median(T), min(T), max(T), st.median(R), vp))
        out.flush()
