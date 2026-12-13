#!/usr/bin/env python3
# booch_b08_banc.py <dir> [filtre] : construit chaque programme de <dir>/liste.tsv contre trois bibliotheques
# (original, proposition 1, proposition 2), par TLALOC et par GNAT, l'execute (TLALOC une fois, GNAT deux
# fois), garde les sorties dans <dir>/sorties/<prog>_<variante>_<t|g><k>.txt et ecrit <dir>/b08.tsv.
import os, re, subprocess, sys, tempfile, resource
D = os.path.abspath(sys.argv[1]); FILTRE = sys.argv[2] if len(sys.argv) > 2 else '.'
CAMP = '/home/claude/camp_h2'; GNAT = '/home/claude/gnat_dl/gnat-x86_64-linux-14.2.0-1/bin'; GS = '/home/claude/camp_booch/gnat'
VARIANTES = {'orig': ('booch', []), 'p1': ('booch_p1', [GS + '/src_p1']), 'p2': ('booch_p2', [GS + '/src_p2'])}
for x in ('sorties', 'exe', 'gnat'): os.makedirs(D + '/' + x, exist_ok=True)
def pile(): resource.setrlimit(resource.RLIMIT_STACK, (1 << 30, 1 << 30))
def tlaloc(n, v):
    p = tempfile.mkdtemp(prefix='b08_'); os.makedirs(p + '/ADA__LIB')
    o = subprocess.run(['./TLALOC.x86exe'], cwd=CAMP + '/tlaloc_bin', preexec_fn=pile, capture_output=True, text=True, errors='replace',
                       input='PROJECT %s\nPARENT %s/%s\nLOAD %s/%s.ada\nMAKE %s\n' % (p, CAMP, VARIANTES[v][0], D, n, n), timeout=600).stdout
    x = '%s/ADA__LIB/%s.x86exe' % (p, n); y = '%s/exe/%s_%s_t' % (D, n, v)
    if not os.path.exists(x): return None, o[-300:]
    os.rename(x, y); os.chmod(y, 0o755); subprocess.run(['rm', '-r', p]); return y, ''
def gnat(n, v):
    g = '%s/gnat/%s' % (D, v); os.makedirs(g, exist_ok=True); env = dict(os.environ, PATH=GNAT + ':' + os.environ['PATH'])
    subprocess.run(['gnatchop', '-q', '-w', '%s/%s.ada' % (D, n), g], env=env)
    y = '%s/exe/%s_%s_g' % (D, n, v)
    r = subprocess.run(['gnatmake', '-q', '-gnat83', '-gnato', '-gnatE', '-gnatws'] + ['-aI' + x for x in VARIANTES[v][1]] +
                       ['-aI' + GS + '/src', n.lower(), '-o', y], cwd=g, env=env, capture_output=True, text=True)
    return (y, '') if r.returncode == 0 else (None, (r.stdout + r.stderr)[-300:])
def executer(x):
    try:
        p = subprocess.run([x], capture_output=True, timeout=120, preexec_fn=pile)
        return str(p.returncode), (p.stdout + p.stderr).decode('latin-1')
    except subprocess.TimeoutExpired as e:
        return 'DELAI', (e.stdout or b'').decode('latin-1')
out = open(D + '/b08.tsv', 'a')
for l in open(D + '/liste.tsv'):
    n, comp, forme = l.split('\t')[:3]
    if not re.search(FILTRE, n): continue
    for v in VARIANTES:
        if v == 'p1' and 'controlled' in comp.lower():
            pass								# la proposition 1 ne fournit pas ces corps : bibliotheque d'origine
        rt = []; rg = []
        xt, et = tlaloc(n, v); xg, eg = gnat(n, v)
        if xt: rt = [executer(xt)]
        if xg: rg = [executer(xg), executer(xg)]
        for k, (r, s) in enumerate(rt): open('%s/sorties/%s_%s_t%d.txt' % (D, n, v, k), 'w').write(s)
        for k, (r, s) in enumerate(rg): open('%s/sorties/%s_%s_g%d.txt' % (D, n, v, k), 'w').write(s)
        if not xt or not xg: verdict = 'CONSTRUCTION_KO'
        elif len({s for _, s in rg}) > 1: verdict = 'GNAT_VARIABLE'
        elif rt[0] == rg[0]: verdict = 'IDENTIQUE'
        else: verdict = 'ECART'
        out.write('%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' % (n, comp, forme, v, verdict, rt[0][0] if rt else '-', rg[0][0] if rg else '-',
                  (et + ' ' + eg).replace('\t', ' ').replace('\n', ' ')[:300]))
        out.flush()
