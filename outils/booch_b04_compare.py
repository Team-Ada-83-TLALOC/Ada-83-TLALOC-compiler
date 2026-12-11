#!/usr/bin/env python3
# booch_b04_compare.py <liste.tsv> <traces_tlaloc> <tlaloc.tsv...> -- <traces_gnat> <gnat.tsv> <sortie.tsv>
# Compare, programme par programme, la trace TLALOC a la trace GNAT.  Un blocage est une etreinte fatale
# annoncee par le noyau TLALOC, ou un delai depasse sous GNAT : les deux comptent pour le meme evenement.
import sys, collections, os
a = sys.argv[1:]; k = a.index('--'); liste, tt, tts = a[0], a[1], a[2:k]; tg, gts, sortie = a[k+1], a[k+2], a[k+3]
def lire(p): return {l.split('\t')[0]: l.rstrip('\n').split('\t') for l in open(p)}
T = {};  [T.update(lire(p)) for p in tts];  G = lire(gts)
def trace(d, n):
    p = os.path.join(d, n + '.txt')
    return [l.rstrip() for l in open(p, errors='replace')] if os.path.exists(p) else []
out = open(sortie, 'w'); out.write('programme\tcomposant\tfamille\tforme\tverdict\ttlaloc\tgnat\tpas_communs\tpremier_ecart\n')
cnt = collections.Counter(); parfam = collections.defaultdict(collections.Counter)
for l in open(liste):
    c = l.rstrip('\n').split('\t')
    if c[3] != 'GENERE' or c[0] not in T: continue
    n, comp, fam = c[0], c[1], c[2]
    forme = next((x for x in comp.split('_') if x in ('Sequential', 'Guarded', 'Concurrent', 'Multiple')), '-')
    t = trace(tt, n); g = trace(tg, n); vt = T[n][2]; vg = G[n][1]
    bloq_t = any('ETREINTE FATALE' in x for x in t) or vt == 'EXEC_rc=124'; bloq_g = vg == 'EXEC_rc=124'
    tl = [x for x in t if 'ETREINTE' not in x and 'EXCEPTION NON' not in x]
    i = 0
    while i < len(tl) and i < len(g) and tl[i] == g[i]: i += 1
    if vt == 'CONSTRUCTION_KO': v = 'CONSTRUCTION_KO'
    elif tl == g and not bloq_t and not bloq_g: v = 'IDENTIQUE'
    elif bloq_t and bloq_g and i == len(tl) == len(g): v = 'BLOCAGE_COMMUN'
    elif vt == 'EXEC_rc=139': v = 'PLANTE'
    elif bloq_t and not bloq_g: v = 'BLOCAGE_TLALOC'
    elif bloq_g and not bloq_t: v = 'BLOCAGE_GNAT'
    else: v = 'ECART'
    e = '' if v in ('IDENTIQUE', 'BLOCAGE_COMMUN') else 'T: %s | G: %s' % (tl[i] if i < len(tl) else '(fin)', g[i] if i < len(g) else '(fin)')
    cnt[v] += 1; parfam[fam][v] += 1
    out.write('\t'.join([n, comp, fam, forme, v, vt, vg, str(i), e]) + '\n')
print(dict(cnt))
for f in sorted(parfam): print(' ', f, dict(parfam[f]))
