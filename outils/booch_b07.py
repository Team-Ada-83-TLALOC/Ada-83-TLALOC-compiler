#!/usr/bin/env python3
# booch_b07.py <dir> <camp TLALOC> [filtre] : B07 (tasking). Construit chaque programme de <dir>/liste.tsv par
# TLALOC (un projet neuf par programme, bibliotheque Booch de <camp>/booch) et par GNAT 14.2, puis l'execute
# pour chaque charge de CHARGES (fichier charge.txt), plusieurs fois, sous un delai externe.
# Comparaison : les lignes du bilan, sauf celles qui commencent par INFO (elles dependent de l'ordonnancement).
# Verdicts : IDENTIQUE, BLOCAGE_COMMUN (TLALOC annonce l'etreinte fatale, GNAT depasse le delai), ECART,
# VARIABLE (deux executions du meme compilateur different), DELAI (TLALOC depasse le delai).
# Ecrit <dir>/b07.tsv et les sorties dans <dir>/sorties/.
import os, re, subprocess, sys, tempfile, time, resource
D, CAMP = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]); FILTRE = sys.argv[3] if len(sys.argv) > 3 else '.'
SORTIE = sys.argv[4] if len(sys.argv) > 4 else 'b07.tsv'
GNAT = '/home/claude/gnat_dl/gnat-x86_64-linux-14.2.0-1/bin'; GSRC = '/home/claude/camp_booch/gnat/src'
CHARGES = {'primitive': ['2 200', '4 100', '8 50'], 'P03': ['2 1 50', '4 2 30', '8 3 20'],
           'interblocage': ['0'], 'terminaison': ['2 50', '8 20'], 'famille': ['2 2 1 30', '4 3 2 25'], 'copie_croisee': ['0 1', '0 20', '0 500'], 'P10': ['2 1 50', '4 2 30', '8 3 20'], 'famine': ['2 1', '8 10', '4 50'], 'tube': ['1 1 200', '2 2 50', '4 3 30'], 'magasin': ['2 10 50', '4 20 30', '8 5 20']}
REP_T, REP_G, DELAI, DELAI_BLOCAGE = 2, 3, 120, 10
os.makedirs(D + '/sorties', exist_ok=True); os.makedirs(D + '/exe', exist_ok=True)
def pile(): resource.setrlimit(resource.RLIMIT_STACK, (1 << 30, 1 << 30))
def construire_tlaloc(n):
    p = tempfile.mkdtemp(prefix='b07_'); os.makedirs(p + '/ADA__LIB')
    o = subprocess.run(['./TLALOC.x86exe'], cwd=CAMP + '/tlaloc_bin', preexec_fn=pile, capture_output=True, text=True, errors='replace',
                       input='PROJECT %s\nPARENT %s/booch\nLOAD %s/%s.ada\nMAKE %s\n' % (p, CAMP, D, n, n), timeout=300).stdout
    x = '%s/ADA__LIB/%s.x86exe' % (p, n)
    if not os.path.exists(x): return None, ' | '.join(l for l in o.splitlines() if re.search('error|TROU|EXCEPTION|NOT MADE|\\^', l))[:300]
    os.rename(x, '%s/exe/%s_t' % (D, n)); os.chmod('%s/exe/%s_t' % (D, n), 0o755); subprocess.run(['rm', '-r', p]); return '%s/exe/%s_t' % (D, n), ''
def construire_gnat(n):
    g = D + '/gnat'; os.makedirs(g, exist_ok=True)
    env = dict(os.environ, PATH=GNAT + ':' + os.environ['PATH'])
    subprocess.run(['gnatchop', '-q', '-w', '%s/%s.ada' % (D, n), g], env=env)
    r = subprocess.run(['gnatmake', '-q', '-gnat83', '-gnato', '-gnatE', '-gnatws', '-aI' + GSRC, '-aI' + g, n.lower(),
                        '-o', '%s/exe/%s_g' % (D, n)], cwd=g, env=env, capture_output=True, text=True)
    return ('%s/exe/%s_g' % (D, n), '') if r.returncode == 0 else (None, r.stdout[-300:] + r.stderr[-300:])
def executer(exe, charge, delai):
    with tempfile.TemporaryDirectory() as d:
        open(d + '/charge.txt', 'w').write(charge + '\n'); t = time.time()
        try:
            p = subprocess.run([exe], cwd=d, capture_output=True, timeout=delai, preexec_fn=pile)
            return p.returncode, p.stdout.decode('latin-1') + p.stderr.decode('latin-1'), time.time() - t
        except subprocess.TimeoutExpired as e:
            return 'DELAI', (e.stdout or b'').decode('latin-1'), time.time() - t
def bilan(s): return '\n'.join(l.rstrip() for l in s.splitlines() if l.strip() and not l.startswith('INFO'))
def etreinte(s): return 'ETREINTE' in s.upper()
out = open(D + '/' + SORTIE, 'w'); out.write('programme\tcomposant\tgenre\tcharge\tverdict\ttlaloc\tgnat\tsecondes_t\tsecondes_g\tdetail\n')
for l in open(D + '/liste.tsv'):
    n, comp, genre = l.split('\t')[:3]
    if not re.search(FILTRE, n): continue
    xt, et = construire_tlaloc(n); xg, eg = construire_gnat(n)
    if not xt or not xg:
        out.write('%s\t%s\t%s\t-\tCONSTRUCTION_KO\t%s\t%s\t\t\t%s\n' % (n, comp, genre, bool(xt), bool(xg), (et + ' ' + eg).replace('\t', ' ').replace('\n', ' ')))
        out.flush(); continue
    delai = DELAI_BLOCAGE if genre in ('interblocage', 'copie_croisee') else DELAI
    for ch in CHARGES.get(n, CHARGES.get(genre, CHARGES['famille'])) if genre != 'P03' or n == 'P03' else CHARGES['P10']:
        rt = [executer(xt, ch, delai) for _ in range(REP_T)]; rg = [executer(xg, ch, delai) for _ in range(REP_G)]
        for k, (r, s, _) in enumerate(rt): open('%s/sorties/%s_%s_t%d.txt' % (D, n, ch.replace(' ', '_'), k), 'w').write(s)
        for k, (r, s, _) in enumerate(rg): open('%s/sorties/%s_%s_g%d.txt' % (D, n, ch.replace(' ', '_'), k), 'w').write(s)
        bt = {(r, bilan(s)) for r, s, _ in rt}; bg = {(r, bilan(s)) for r, s, _ in rg}
        det = ''
        if len(bt) > 1 or len(bg) > 1: v = 'VARIABLE'; det = 'tlaloc %d formes, gnat %d formes' % (len(bt), len(bg))
        elif rt[0][0] == 'DELAI': v = 'DELAI'
        elif bt == bg and rt[0][0] == 0: v = 'IDENTIQUE'
        elif rt[0][0] != 0 and etreinte(rt[0][1]) and rg[0][0] == 'DELAI':
            v = 'BLOCAGE_COMMUN'; det = 'meme bilan avant le blocage' if bilan(rt[0][1]).replace('\n', ' ').split('ETREINTE')[0].strip().split('\n')[0] else ''
        else: v = 'ECART'; det = 'T[%s] %s | G[%s] %s' % (rt[0][0], bilan(rt[0][1])[-150:], rg[0][0], bilan(rg[0][1])[-150:])
        out.write('%s\t%s\t%s\t%s\t%s\t%s\t%s\t%.2f\t%.2f\t%s\n' % (n, comp, genre, ch, v, rt[0][0], rg[0][0], max(x[2] for x in rt),
                  max(x[2] for x in rg), det.replace('\t', ' ').replace('\n', ' / ')))
        out.flush()
