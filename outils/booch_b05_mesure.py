#!/usr/bin/env python3
# booch_b05_mesure.py <liste.tsv> <repertoire des executables> <motif {n}> <sortie.tsv> <traces> [cycles court] [cycles long]
# Execute chaque programme deux fois (cycles.txt = court, puis long) dans un repertoire propre, garde les deux
# traces et releve, par le petit programme lanceur, la memoire residente maximale (ru_maxrss, Ko) et le temps de chaque execution.
import os, sys, subprocess, tempfile
liste, rep, motif, sortie, traces = sys.argv[1:6]
court = int(sys.argv[6]) if len(sys.argv) > 6 else 150
long_ = int(sys.argv[7]) if len(sys.argv) > 7 else 600
os.makedirs(traces, exist_ok=True)
LANCEUR = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lanceur')
def lancer(exe, cycles, trace):
    with tempfile.TemporaryDirectory() as d:
        open(os.path.join(d, 'cycles.txt'), 'w').write('%d\n' % cycles)
        r = subprocess.run([LANCEUR, os.path.abspath(trace), '300', os.path.abspath(exe)], cwd=d, capture_output=True, text=True).stdout.split()
        return r[0], int(r[1]), float(r[2])
with open(sortie, 'w') as S:
    for l in open(liste):
        c = l.rstrip('\n').split('\t')
        if c[3] != 'GENERE': continue
        exe = os.path.join(rep, motif.format(n=c[0], l=c[0].lower()))
        if not os.path.exists(exe): S.write('%s\t%s\tABSENT\n' % (c[0], c[1])); continue
        r1 = lancer(exe, court, os.path.join(traces, c[0] + '_court.txt'))
        r2 = lancer(exe, long_, os.path.join(traces, c[0] + '_long.txt'))
        S.write('%s\t%s\t%s\t%s\t%d\t%.2f\t%s\t%d\t%.2f\n' % (c[0], c[1], c[2], r1[0], r1[1], r1[2], r2[0], r2[1], r2[2])); S.flush()
