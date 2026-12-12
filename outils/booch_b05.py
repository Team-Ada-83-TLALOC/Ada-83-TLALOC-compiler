#!/usr/bin/env python3
# booch_b05.py <src> <dest> [famille...] : B05 (memoire) -- un programme par composant des familles
# stack, queue, deque, ring, bag, set, map, string.
# Chaque programme lit un nombre de cycles dans le fichier "cycles.txt" du repertoire courant, puis repete
# ce nombre de fois : remplir (jusqu'a la capacite pour une forme bornee), copier, comparer, vider a moitie
# element par element, vider (Clear), vider la copie element par element.  Une forme bornee a en plus un
# objet de capacite 1, pousse au debordement et au vide a chaque cycle.
# Quatre lignes de trace par execution (somme de controle, erreurs, exceptions), comparees a celles du meme
# programme sous GNAT.  La memoire residente maximale est relevee de l'exterieur pour deux nombres de cycles
# (booch_b05_mesure.py) : une forme qui ne rend rien croit avec le nombre de cycles.
# Une ligne du cycle qui nomme une operation absente de la forme est omise (comme en B04).
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booch_formels as B
import booch_b04 as G

CAP = 50
# lignes du cycle ; {N} : nombre d'elements distincts (9 pour un type discret, CAP sinon), {M} : N / 2
CYCLES = {
 'stack': '''for K in 1 .. {N} loop I.Push (K, A); end loop;
NOTER (I.Depth_Of (A)); NOTER (I.Top_Of (A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Pop (A); end loop;
NOTER (I.Depth_Of (A)); NOTER (I.Top_Of (A));
I.Clear (A);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Pop (B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'queue': '''for K in 1 .. {N} loop I.Add (K, A); end loop;
NOTER (I.Length_Of (A)); NOTER (I.Front_Of (A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Pop (A); end loop;
NOTER (I.Length_Of (A)); NOTER (I.Front_Of (A));
I.Clear (A);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Pop (B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'deque': '''for K in 1 .. {M} loop I.Add (K, A, I.Back); I.Add (K + 100, A, I.Front); end loop;
NOTER (I.Length_Of (A)); NOTER (I.Front_Of (A)); NOTER (I.Back_Of (A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Pop (A, I.Front); end loop;
NOTER (I.Length_Of (A)); NOTER (I.Front_Of (A));
I.Clear (A);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {M} loop I.Pop (B, I.Back); I.Pop (B, I.Front); end loop;
VERIFIER (I.Is_Empty (B));''',
 'ring': '''for K in 1 .. {N} loop I.Insert (K, A); end loop;
NOTER (I.Extent_Of (A)); NOTER (I.Top_Of (A));
I.Rotate (A, I.Forward); I.Mark (A); I.Rotate (A, I.Forward);
NOTER (I.Top_Of (A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Pop (A); end loop;
NOTER (I.Extent_Of (A));
I.Clear (A);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Pop (B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'bag': '''for K in 1 .. {N} loop I.Add (K, A); end loop;
for K in 1 .. {M} loop I.Add (K, A); end loop;
NOTER (I.Extent_Of (A)); NOTER (I.Unique_Extent_Of (A)); NOTER (I.Number_Of (3, A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
I.Union (A, B, C);
NOTER (I.Extent_Of (C));
I.Intersection (A, B, C);
NOTER (I.Extent_Of (C));
for K in 1 .. {M} loop I.Remove (K, A); end loop;
NOTER (I.Extent_Of (A));
I.Difference (B, A, C);
NOTER (I.Extent_Of (C));
I.Clear (A); I.Clear (C);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Remove (K, B); end loop;
for K in 1 .. {M} loop I.Remove (K, B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'set': '''for K in 1 .. {N} loop I.Add (K, A); end loop;
NOTER (I.Extent_Of (A)); VERIFIER (I.Is_A_Member (3, A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Remove (K, A); end loop;
NOTER (I.Extent_Of (A));
I.Union (A, B, C);
NOTER (I.Extent_Of (C));
I.Intersection (A, B, C);
NOTER (I.Extent_Of (C));
I.Difference (B, A, C);
NOTER (I.Extent_Of (C));
I.Clear (A); I.Clear (C);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Remove (K, B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'map': '''for K in 1 .. {N} loop I.Bind (K, 3 * K, A); end loop;
NOTER (I.Extent_Of (A)); NOTER (I.Range_Of (2, A)); VERIFIER (I.Is_Bound (3, A));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
for K in 1 .. {M} loop I.Unbind (K, A); end loop;
NOTER (I.Extent_Of (A));
I.Clear (A);
VERIFIER (I.Is_Empty (A));
for K in 1 .. {N} loop I.Unbind (K, B); end loop;
VERIFIER (I.Is_Empty (B));''',
 'string': '''I.Copy (SOUS'(1 .. 10 => TOUR mod 7), A);
for K in 1 .. 15 loop I.Append (SOUS'(K, 5), A); end loop;
NOTER (I.Length_Of (A)); NOTER (I.Item_Of (A, 12));
I.Copy (A, B);
VERIFIER (I.Is_Equal (A, B));
I.Insert (SOUS'(7, 7), A, 2);
I.Delete (A, 3, 6);
I.Replace (A, 4, SOUS'(6, 6));
NOTER (I.Length_Of (A)); NOTER (I.Item_Of (A, 5));
I.Prepend (SOUS'(9, 8), B);
NOTER (I.Length_Of (B));
I.Clear (A);
VERIFIER (I.Is_Null (A));
I.Delete (B, 1, I.Length_Of (B));
VERIFIER (I.Is_Null (B));''',
}
# objet de capacite 1 : chaque ligne est protegee seule ; la deuxieme et la quatrieme doivent lever
MINI = {
 'stack': ['I.Push (1, P)', 'I.Push (2, P)', 'I.Pop (P)', 'I.Pop (P)'],
 'queue': ['I.Add (1, P)', 'I.Add (2, P)', 'I.Pop (P)', 'I.Pop (P)'],
 'deque': ['I.Add (1, P, I.Back)', 'I.Add (2, P, I.Front)', 'I.Pop (P, I.Front)', 'I.Pop (P, I.Back)'],
 'ring': ['I.Insert (1, P)', 'I.Insert (2, P)', 'I.Pop (P)', 'I.Pop (P)'],
 'bag': ['I.Add (1, P)', 'I.Add (2, P)', 'I.Remove (1, P)', 'I.Remove (1, P)'],
 'set': ['I.Add (1, P)', 'I.Add (2, P)', 'I.Remove (1, P)', 'I.Remove (1, P)'],
 'map': ['I.Bind (1, 5, P)', 'I.Bind (2, 6, P)', 'I.Unbind (1, P)', 'I.Unbind (1, P)'],
 'string': ["I.Copy (SOUS'(1 .. 1 => 4), P)", "I.Append (SOUS'(1 .. 1 => 5), P)", 'I.Delete (P, 1, 1)', 'I.Delete (P, 1, 1)'],
}
TYPES = {'stack': 'Stack', 'queue': 'Queue', 'deque': 'Deque', 'ring': 'Ring', 'bag': 'Bag', 'set': 'Set', 'map': 'Map', 'string': 'String'}

def generer(src, fichier, num):
    a = B.analyser(open(os.path.join(src, fichier), errors='replace').read())
    if a is None or a['genre'] != 'package': return None
    fam = G.famille(a['nom'], a['formels'])
    if fam not in CYCLES: return None
    typ = TYPES[fam]
    vis = a['corps']; mp = re.search(r'\n\s*private\b', vis, flags=re.I)
    if mp: vis = vis[:mp.start()]
    noms = G.noms_declares(vis)
    borne = re.search(r'\btype\s+%s\s*\(\s*The_Size' % typ, vis, flags=re.I) is not None
    assoc = []; discret = False
    for d in a['formels']:
        m = re.match(r'(?:with\s+(?:function|procedure)|type)\s+("?[\w<>=]+"?)', d, flags=re.I) or re.match(r'(\w+)\s*:', d)
        if not m or m.group(1).lower() not in G.ACTUELS: return ('NON_GENERE', 'formel ' + d[:40])
        act = G.ACTUELS[m.group(1).lower()]
        if re.search(r'is\s*\(\s*<>\s*\)', d): act = 'PETIT'; discret = True
        assoc.append('%s => %s' % (m.group(1), act))
    nb = 9 if discret else CAP
    garde = lambda t: all(x.lower() in noms for x in re.findall(r'\bI\.(\w+)', t))
    n = 'M%03d' % num; L = []; w = L.append
    w('with TEXT_IO, %s;' % a['nom']); w('procedure %s is' % n); w('\t-- B05 : %s' % a['nom'])
    w('\tsubtype PETIT is INTEGER range 0 .. 9;')
    w('\ttype SOUS is array (POSITIVE range <>) of INTEGER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER;'); w('\tfunction HACHER (X : in INTEGER) return POSITIVE;')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;')
    w('\tpackage I is new %s (\n\t\t%s);' % (a['nom'], ',\n\t\t'.join(assoc)))
    w('\tpackage ES is new TEXT_IO.INTEGER_IO (INTEGER);')
    w('\tA, B, C : I.%s%s;' % (typ, ' (%d)' % (2 * CAP) if borne else ''))
    if borne: w('\tP : I.%s (1);' % typ)
    w('\tF : TEXT_IO.FILE_TYPE;')
    w('\tCYCLES : INTEGER := 0;\n\tSOMME : INTEGER := 0;\n\tERREURS : INTEGER := 0;\n\tLEVEES : INTEGER := 0;\n\tLIMITES : INTEGER := 0;')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is\n\tbegin\n\t\treturn (X / 2 ** (N - 1)) mod 2 = 1;\n\tend BIT;')
    w('\tfunction HACHER (X : in INTEGER) return POSITIVE is\n\tbegin\n\t\treturn X mod 3 + 1;\n\tend HACHER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER is\n\tbegin\n\t\treturn X;\n\tend IDENTITE;')
    w('\tprocedure NOTER (X : in INTEGER) is\n\tbegin\n\t\tSOMME := (SOMME * 31 + X) mod 1_000_003;\n\tend NOTER;')
    w('\tprocedure VERIFIER (VRAI : in BOOLEAN) is\n\tbegin\n\t\tif not VRAI then\n\t\t\tERREURS := ERREURS + 1;\n\t\tend if;\n\tend VERIFIER;')
    w('begin')
    w('\tTEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "cycles.txt");\n\tES.GET (F, CYCLES);\n\tTEXT_IO.CLOSE (F);')
    w('\tfor TOUR in 1 .. CYCLES loop')
    w('\t\tbegin')
    gardees = 0
    for ligne in CYCLES[fam].format(N=nb, M=nb // 2).split('\n'):
        if garde(ligne): w('\t\t\t' + ligne); gardees += 1
    w('\t\t\tnull;')
    w('\t\texception\n\t\t\twhen others => LEVEES := LEVEES + 1;\n\t\tend;')
    if borne:
        for t in MINI[fam]:
            if garde(t): w('\t\tbegin\n\t\t\t%s;\n\t\texception\n\t\t\twhen others => LIMITES := LIMITES + 1;\n\t\tend;' % t); gardees += 1
    w('\t\tif TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then')
    w('\t\t\tTEXT_IO.PUT_LINE ("cycle" & INTEGER\'IMAGE (TOUR) & " somme" & INTEGER\'IMAGE (SOMME) & " erreurs" & INTEGER\'IMAGE (ERREURS)\n'
      '\t\t\t\t& " levees" & INTEGER\'IMAGE (LEVEES) & " limites" & INTEGER\'IMAGE (LIMITES));')
    w('\t\tend if;')
    w('\tend loop;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return (n, a['nom'], fam, gardees, '\n'.join(L) + '\n')

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; voulues = [x.lower() for x in sys.argv[3:]]
    os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w'); k = 0; n = 0
    for f in sorted(x for x in os.listdir(src) if x.endswith('.1.ada')):
        k += 1
        r = generer(src, f, k)
        if r is None: continue
        if voulues and (r[0] == 'NON_GENERE' or r[2] not in voulues): continue
        if r[0] == 'NON_GENERE': liste.write('M%03d\t%s\t\tNON_GENERE\t%s\n' % (k, f, r[1])); continue
        open(os.path.join(dest, r[0] + '.ada'), 'w').write(r[4]); n += 1
        liste.write('%s\t%s\t%s\tGENERE\t%d\n' % (r[0], r[1], r[2], r[3]))
    print(n, 'programmes')
