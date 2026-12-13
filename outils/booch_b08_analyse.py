#!/usr/bin/env python3
# booch_b08_analyse.py <dir> : analyse de B08.
# 1. TLALOC contre GNAT, par programme et variante : traces comparees sans la ligne d'etreinte fatale ;
#    l'arret final (TLALOC : etreinte fatale annoncee ; GNAT : delai) est note a part ("fin bloquee").
# 2. Variantes entre elles : pour chaque essai (ligne), le resultat de l'original, de P1 et de P2.
# Ecrit <dir>/b08_tlaloc_gnat.tsv, <dir>/b08_variantes.tsv et un resume sur la sortie.
import os, re, sys, collections
D = sys.argv[1]; S = D + '/sorties'
def lire(f):
    if not os.path.exists(f): return None
    return [l.rstrip() for l in open(f, errors='replace') if l.strip() and 'ETREINTE' not in l]
prog = sorted({f.split('_')[0] for f in os.listdir(S)})
forme = {l.split('\t')[0]: (l.split('\t')[1], l.split('\t')[2]) for l in open(D + '/liste.tsv')}
tg = open(D + '/b08_tlaloc_gnat.tsv', 'w'); tg.write('programme\tcomposant\tvariante\tcomparaison\tfin_tlaloc\tfin_gnat\tessais\tobjets_bloques\n')
essais = collections.OrderedDict()
for n in prog:
    for v in ('orig', 'p1', 'p2'):
        t, g0, g1 = lire('%s/%s_%s_t0.txt' % (S, n, v)), lire('%s/%s_%s_g0.txt' % (S, n, v)), lire('%s/%s_%s_g1.txt' % (S, n, v))
        if t is None: continue
        fin_t = 'etreinte' if any('ETREINTE' in l for l in open('%s/%s_%s_t0.txt' % (S, n, v), errors='replace')) else 'normale'
        fin_g = 'normale' if g0 and g0[-1].endswith(' FIN') else 'delai'
        cmp_ = 'IDENTIQUE' if t == g0 == g1 else ('GNAT_VARIABLE' if g0 != g1 else 'ECART')
        bil = [l for l in t if 'objets bloques' in l]
        m = re.search(r'essais\s+(\d+) ; objets bloques\s+(\d+)', bil[0]) if bil else None
        tg.write('%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' % (n, forme[n][0], v, cmp_, fin_t, fin_g, m.group(1) if m else '-', m.group(2) if m else '-'))
        for l in t:
            mm = re.match(r'\s*(\d+) (\S+ .*?) : (.*)$', l)
            if not mm or ' FIN' in l: continue
            essais.setdefault((n, int(mm.group(1)), mm.group(2)), {})[v] = mm.group(3)
va = open(D + '/b08_variantes.tsv', 'w'); va.write('programme\tforme\tessai\toperation\toriginal\tp1\tp2\tclasse\n')
classes = collections.Counter(); par_op = collections.defaultdict(collections.Counter)
def exc(r): return r.split(' ; ')[0] if r else 'ABSENT'
for (n, k, op), r in essais.items():
    o, a, b = r.get('orig'), r.get('p1'), r.get('p2')
    if o == a == b: c = 'inchange'
    elif exc(o) == 'CONSTRAINT_ERROR' and a == b and exc(a) != 'CONSTRAINT_ERROR': c = 'corrige_par_les_deux'
    elif exc(o) == 'CONSTRAINT_ERROR' and exc(b) != 'CONSTRAINT_ERROR' and exc(a) == 'CONSTRAINT_ERROR': c = 'corrige_par_p2_seulement'
    elif exc(o) == 'CONSTRAINT_ERROR' and exc(a) != 'CONSTRAINT_ERROR' and exc(b) == 'CONSTRAINT_ERROR': c = 'corrige_par_p1_seulement'
    elif exc(o) == 'CONSTRAINT_ERROR' and a != b: c = 'corrige_differemment'
    elif o and 'BLOQUE' in o and a == b: c = 'blocage_consecutif_supprime'
    else: c = 'AUTRE_DIFFERENCE'
    classes[c] += 1; par_op[op.split()[0]][c] += 1
    va.write('%s\t%s\t%d\t%s\t%s\t%s\t%s\t%s\n' % (n, forme[n][1], k, op, o, a, b, c))
print('essais compares :', len(essais)); print(dict(classes))
for op, c in par_op.items():
    if set(c) != {'inchange'}: print('  %-14s %s' % (op, dict(c)))
