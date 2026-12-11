#!/usr/bin/env python3
# booch_b04.py <src> <dest> [famille ...] : B04, essais fonctionnels par famille.
# Pour chaque composant d'une famille connue, ecrit Fnnn.ada : le paquetage est instancie, puis un
# scenario de la famille appelle ses operations et ecrit une trace (une ligne par pas).  La trace ne
# contient pas de resultat attendu : elle est comparee a celle du meme programme construit par GNAT.
# Un pas qui nomme une operation absente de la specification (formes Noniterator, non Balking...) est omis.
# <dest>/liste.tsv : programme, composant, famille, nombre de pas.
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booch_formels as B

# ---------------------------------------------------------------- actuels des formels, par nom
ACTUELS = {
    'item': 'INTEGER', 'priority': 'INTEGER', 'priority_of': 'IDENTITE',
    '"<"': '"<"', '"<="': '"<="', '">"': '">"', '"="': '"="',
    'domain': 'INTEGER', 'ranges': 'INTEGER', 'hash_of': 'HACHER', 'number_of_buckets': '3',
}
# ---------------------------------------------------------------- scenarios
# pas : (genre, texte) ; genre p = instruction, i = expression entiere, b = expression booleenne,
# t = parcours (instancie Iterate), c = parcours interrompu apres deux elements.
# A, B : deux objets du type de la famille.
PILE = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Depth_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Push (1, A)'), ('p', 'I.Push (2, A)'), ('p', 'I.Push (3, A)'),
    ('i', 'I.Depth_Of (A)'), ('i', 'I.Top_Of (A)'), ('b', 'I.Is_Empty (A)'),
    ('t', 'A'), ('c', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Depth_Of (B)'),
    ('p', 'I.Pop (B)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_Equal (B, A)'), ('i', 'I.Top_Of (B)'),
    ('p', 'I.Push (9, B)'), ('b', 'I.Is_Equal (A, B)'), ('t', 'B'),
    ('p', 'I.Push (4, A)'), ('p', 'I.Push (5, A)'), ('p', 'I.Push (6, A)'), ('i', 'I.Depth_Of (A)'), ('i', 'I.Top_Of (A)'),
    ('p', 'I.Copy (A, B)'), ('i', 'I.Depth_Of (B)'), ('t', 'B'),
    ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'),
    ('p', 'I.Pop (A)'), ('i', 'I.Top_Of (A)'), ('i', 'I.Depth_Of (A)'), ('t', 'A'),
    ('p', 'I.Clear (B)'), ('b', 'I.Is_Empty (B)'), ('b', 'I.Is_Equal (A, B)'), ('p', 'I.Push (7, B)'), ('i', 'I.Top_Of (B)'),
]
FILE = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Add (3, A)'), ('p', 'I.Add (1, A)'), ('p', 'I.Add (2, A)'),
    ('i', 'I.Length_Of (A)'), ('i', 'I.Front_Of (A)'), ('t', 'A'), ('c', 'A'),
    ('i', 'I.Position_Of (2, A)'), ('i', 'I.Position_Of (8, A)'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Pop (B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Front_Of (B)'), ('i', 'I.Length_Of (B)'), ('t', 'B'),
    ('p', 'I.Add (1, A)'), ('p', 'I.Add (5, A)'), ('p', 'I.Add (4, A)'), ('i', 'I.Length_Of (A)'), ('t', 'A'),
    ('p', 'I.Remove_Item (A, 2)'), ('t', 'A'), ('p', 'I.Remove_Item (A, 9)'), ('p', 'I.Remove_Item (A, 1)'), ('t', 'A'),
    ('i', 'I.Position_Of (1, A)'),
    ('p', 'I.Pop (A)'), ('i', 'I.Front_Of (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'),
    ('p', 'I.Pop (A)'), ('i', 'I.Front_Of (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Clear (B)'), ('b', 'I.Is_Empty (B)'), ('b', 'I.Is_Equal (A, B)'), ('p', 'I.Add (7, B)'), ('i', 'I.Front_Of (B)'),
]
DEQUE = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Add (3, A, I.Back)'), ('p', 'I.Add (1, A, I.Front)'), ('p', 'I.Add (2, A, I.Back)'),
    ('i', 'I.Length_Of (A)'), ('i', 'I.Front_Of (A)'), ('i', 'I.Back_Of (A)'), ('t', 'A'), ('c', 'A'),
    ('i', 'I.Position_Of (2, A)'), ('i', 'I.Position_Of (8, A)'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Pop (B, I.Back)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Back_Of (B)'), ('i', 'I.Length_Of (B)'), ('t', 'B'),
    ('p', 'I.Add (1, A, I.Front)'), ('p', 'I.Add (5, A, I.Back)'), ('p', 'I.Add (4, A, I.Front)'), ('i', 'I.Length_Of (A)'), ('t', 'A'),
    ('p', 'I.Remove_Item (A, 2)'), ('t', 'A'), ('p', 'I.Remove_Item (A, 9)'), ('p', 'I.Remove_Item (A, 1)'), ('t', 'A'),
    ('p', 'I.Pop (A, I.Front)'), ('i', 'I.Front_Of (A)'), ('p', 'I.Pop (A, I.Back)'), ('i', 'I.Back_Of (A)'),
    ('p', 'I.Pop (A, I.Front)'), ('p', 'I.Pop (A, I.Back)'), ('p', 'I.Pop (A, I.Front)'), ('p', 'I.Pop (A, I.Back)'),
    ('p', 'I.Pop (A, I.Front)'), ('i', 'I.Front_Of (A)'), ('i', 'I.Back_Of (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Clear (B)'), ('b', 'I.Is_Empty (B)'), ('b', 'I.Is_Equal (A, B)'), ('p', 'I.Add (7, B, I.Front)'), ('i', 'I.Back_Of (B)'),
]
ANNEAU = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Insert (1, A)'), ('b', 'I.At_Mark (A)'), ('p', 'I.Insert (2, A)'), ('p', 'I.Insert (3, A)'),
    ('i', 'I.Extent_Of (A)'), ('i', 'I.Top_Of (A)'), ('b', 'I.At_Mark (A)'), ('t', 'A'), ('c', 'A'),
    ('p', 'I.Rotate (A, I.Forward)'), ('i', 'I.Top_Of (A)'), ('b', 'I.At_Mark (A)'),
    ('p', 'I.Mark (A)'), ('b', 'I.At_Mark (A)'),
    ('p', 'I.Rotate (A, I.Backward)'), ('i', 'I.Top_Of (A)'), ('p', 'I.Rotate (A, I.Backward)'), ('i', 'I.Top_Of (A)'),
    ('b', 'I.At_Mark (A)'), ('t', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Top_Of (B)'), ('b', 'I.At_Mark (B)'),
    ('p', 'I.Rotate_To_Mark (A)'), ('i', 'I.Top_Of (A)'), ('b', 'I.At_Mark (A)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Pop (B)'), ('i', 'I.Extent_Of (B)'), ('i', 'I.Top_Of (B)'), ('t', 'B'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Insert (4, A)'), ('p', 'I.Insert (5, A)'), ('p', 'I.Insert (6, A)'), ('i', 'I.Extent_Of (A)'), ('t', 'A'),
    ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'), ('p', 'I.Pop (A)'),
    ('p', 'I.Pop (A)'), ('i', 'I.Top_Of (A)'), ('p', 'I.Rotate (A, I.Forward)'), ('p', 'I.Rotate_To_Mark (A)'),
    ('b', 'I.At_Mark (A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Clear (B)'), ('b', 'I.Is_Empty (B)'), ('b', 'I.Is_Equal (A, B)'), ('p', 'I.Insert (7, B)'), ('i', 'I.Top_Of (B)'),
]
SAC = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Extent_Of (A)'), ('i', 'I.Unique_Extent_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Add (1, A)'), ('p', 'I.Add (2, A)'), ('p', 'I.Add (2, A)'), ('p', 'I.Add (3, A)'),
    ('i', 'I.Extent_Of (A)'), ('i', 'I.Unique_Extent_Of (A)'), ('i', 'I.Number_Of (2, A)'), ('i', 'I.Number_Of (5, A)'),
    ('b', 'I.Is_A_Member (3, A)'), ('b', 'I.Is_A_Member (5, A)'), ('t', 'A'), ('c', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_A_Subset (B, A)'), ('b', 'I.Is_A_Proper_Subset (B, A)'),
    ('p', 'I.Remove (2, B)'), ('i', 'I.Number_Of (2, B)'), ('i', 'I.Extent_Of (B)'), ('b', 'I.Is_Equal (A, B)'),
    ('b', 'I.Is_A_Subset (B, A)'), ('b', 'I.Is_A_Proper_Subset (B, A)'), ('b', 'I.Is_A_Subset (A, B)'),
    ('p', 'I.Remove (5, B)'), ('p', 'I.Remove (1, B)'), ('p', 'I.Add (4, B)'), ('t', 'B'),
    ('p', 'I.Union (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('i', 'I.Unique_Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Intersection (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Difference (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Difference (B, A, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'), ('b', 'I.Is_A_Subset (C, B)'),
    ('p', 'I.Add (5, A)'), ('p', 'I.Add (6, A)'), ('p', 'I.Add (7, A)'), ('p', 'I.Add (7, A)'), ('i', 'I.Extent_Of (A)'),
    ('i', 'I.Unique_Extent_Of (A)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Empty (A)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_A_Subset (A, B)'),
    ('p', 'I.Remove (1, A)'), ('p', 'I.Add (8, A)'), ('b', 'I.Is_A_Member (8, A)'), ('t', 'A'),
]
ENSEMBLE = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Add (1, A)'), ('p', 'I.Add (2, A)'), ('p', 'I.Add (2, A)'), ('p', 'I.Add (3, A)'),
    ('i', 'I.Extent_Of (A)'), ('b', 'I.Is_A_Member (3, A)'), ('b', 'I.Is_A_Member (5, A)'), ('t', 'A'), ('c', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_A_Subset (B, A)'), ('b', 'I.Is_A_Proper_Subset (B, A)'),
    ('p', 'I.Remove (2, B)'), ('i', 'I.Extent_Of (B)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_A_Member (2, B)'),
    ('b', 'I.Is_A_Subset (B, A)'), ('b', 'I.Is_A_Proper_Subset (B, A)'), ('b', 'I.Is_A_Subset (A, B)'),
    ('p', 'I.Remove (5, B)'), ('p', 'I.Add (4, B)'), ('t', 'B'),
    ('p', 'I.Union (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Intersection (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Difference (A, B, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'),
    ('p', 'I.Difference (B, A, C)'), ('i', 'I.Extent_Of (C)'), ('t', 'C'), ('b', 'I.Is_A_Subset (C, B)'),
    ('p', 'I.Add (5, A)'), ('p', 'I.Add (6, A)'), ('p', 'I.Add (7, A)'), ('p', 'I.Add (8, A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Empty (A)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_A_Subset (A, B)'),
    ('p', 'I.Remove (1, A)'), ('p', 'I.Add (8, A)'), ('b', 'I.Is_A_Member (8, A)'), ('t', 'A'),
]
TABLE = [
    ('b', 'I.Is_Empty (A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', 'I.Bind (1, 5, A)'), ('p', 'I.Bind (2, 6, A)'), ('p', 'I.Bind (3, 7, A)'), ('p', 'I.Bind (2, 9, A)'),
    ('i', 'I.Extent_Of (A)'), ('b', 'I.Is_Bound (2, A)'), ('b', 'I.Is_Bound (8, A)'),
    ('i', 'I.Range_Of (2, A)'), ('i', 'I.Range_Of (8, A)'), ('t', 'A'), ('c', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Range_Of (3, B)'),
    ('p', 'I.Unbind (2, B)'), ('p', 'I.Unbind (8, B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Extent_Of (B)'),
    ('b', 'I.Is_Bound (2, B)'), ('i', 'I.Range_Of (2, B)'), ('t', 'B'),
    ('p', 'I.Bind (2, 4, B)'), ('b', 'I.Is_Equal (A, B)'), ('i', 'I.Range_Of (2, B)'), ('t', 'B'),
    ('p', 'I.Bind (4, 1, A)'), ('p', 'I.Bind (5, 2, A)'), ('p', 'I.Bind (6, 3, A)'), ('p', 'I.Bind (7, 4, A)'),
    ('i', 'I.Extent_Of (A)'), ('i', 'I.Range_Of (5, A)'), ('b', 'I.Is_Bound (7, A)'),
    ('p', 'I.Unbind (1, A)'), ('p', 'I.Unbind (4, A)'), ('p', 'I.Unbind (5, A)'), ('i', 'I.Extent_Of (A)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Empty (A)'), ('b', 'I.Is_Equal (A, B)'), ('p', 'I.Unbind (1, A)'),
    ('p', 'I.Bind (9, 9, A)'), ('i', 'I.Range_Of (9, A)'), ('t', 'A'),
]
FAMILLES = {'stack': ('Stack', PILE), 'queue': ('Queue', FILE), 'deque': ('Deque', DEQUE), 'ring': ('Ring', ANNEAU),
            'bag': ('Bag', SAC), 'set': ('Set', ENSEMBLE), 'map': ('Map', TABLE)}
TAILLE = 5                      # discriminant The_Size des formes bornees : Overflow au sixieme element

def noms_declares(vis):
    n = set(m.group(1).lower() for m in re.finditer(r'\b(?:procedure|function|type|subtype)\s+(\w+)', vis, flags=re.I))
    for m in re.finditer(r'\btype\s+\w+\s+is\s*\(([^)]*)\)', vis, flags=re.I):
        n.update(x.strip().lower() for x in m.group(1).split(','))
    return n

def generer(src, fichier, num):
    a = B.analyser(open(os.path.join(src, fichier), errors='replace').read())
    if a is None or a['genre'] != 'package': return None
    fam = a['nom'].split('_')[0].lower()
    if fam not in FAMILLES: return None
    typ, scenario = FAMILLES[fam]
    vis = a['corps']; mp = re.search(r'\n\s*private\b', vis, flags=re.I)
    if mp: vis = vis[:mp.start()]
    noms = noms_declares(vis)
    excs = re.findall(r'\b(\w+)\s*:\s*exception\s*;', vis, flags=re.I)
    borne = re.search(r'\btype\s+%s\s*\(\s*The_Size' % typ, vis, flags=re.I) is not None
    assoc = []
    for d in a['formels']:
        m = re.match(r'(?:with\s+(?:function|procedure)|type)\s+("?[\w<>=]+"?)', d, flags=re.I) or re.match(r'(\w+)\s*:', d)
        if not m or m.group(1).lower() not in ACTUELS: return ('NON_GENERE', 'formel ' + d[:40])
        act = ACTUELS[m.group(1).lower()]
        if re.search(r'is\s*\(\s*<>\s*\)', d): act = 'PETIT'                 # type formel discret
        assoc.append('%s => %s' % (m.group(1), act))
    pas = [(g, t) for g, t in scenario
           if (g in 'tc' and 'iterate' in noms) or (g not in 'tc' and all(x.lower() in noms for x in re.findall(r'\bI\.(\w+)', t)))]
    n = 'F%03d' % num; L = []; w = L.append
    w('with TEXT_IO, %s;' % a['nom']); w('procedure %s is' % n); w('\t-- B04 : %s' % a['nom'])
    w('\tTRACE : INTEGER := 0;'); w('\tVUS : INTEGER := 0;')
    w('\tsubtype PETIT is INTEGER range 0 .. 9;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER;'); w('\tfunction HACHER (X : in INTEGER) return POSITIVE;')
    w('\tpackage I is new %s (\n\t\t%s);' % (a['nom'], ',\n\t\t'.join(assoc)))
    w('\tA, B, C : I.%s%s;' % (typ, ' (%d)' % TAILLE if borne else ''))
    w('\tfunction HACHER (X : in INTEGER) return POSITIVE is\n\tbegin\n\t\treturn X mod 3 + 1;\n\tend HACHER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER is\n\tbegin\n\t\treturn X;\n\tend IDENTITE;')
    w('\tprocedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is\n\tbegin\n\t\tTEXT_IO.PUT_LINE (INTEGER\'IMAGE (PAS) & " " & TEXTE);\n\tend DIRE;')
    if 'iterate' in noms:
        prof, acc = {'bag': ('The_Item : in INTEGER; The_Count : in POSITIVE; ', 'TRACE * 100 + The_Item * 10 + The_Count'),
                     'map': ('The_Domain : in INTEGER; The_Range : in INTEGER; ', 'TRACE * 100 + The_Domain * 10 + The_Range')
                    }.get(fam, ('The_Item : in INTEGER; ', 'TRACE * 10 + The_Item'))
        w('\tprocedure VOIR (%sContinue : out BOOLEAN) is\n\tbegin\n\t\tTRACE := %s;\n\t\tContinue := TRUE;\n\tend VOIR;' % (prof, acc))
        w('\tprocedure VOIR_DEUX (%sContinue : out BOOLEAN) is\n\tbegin\n\t\tTRACE := %s;\n\t\tVUS := VUS + 1;\n\t\tContinue := VUS < 2;\n\tend VOIR_DEUX;' % (prof, acc))
        w('\tprocedure PARCOURIR is new I.Iterate (VOIR);'); w('\tprocedure PARCOURIR_DEUX is new I.Iterate (VOIR_DEUX);')
    w('begin')
    for k, (g, t) in enumerate(pas, 1):
        w('\tbegin')
        if g == 'p':   w('\t\t%s;\n\t\tDIRE (%d, "%s");' % (t, k, t.split(' ')[0][2:]))
        elif g == 'i': w('\t\tDIRE (%d, "%s" & INTEGER\'IMAGE (%s));' % (k, t.split(' ')[0][2:], t))
        elif g == 'b': w('\t\tDIRE (%d, "%s " & BOOLEAN\'IMAGE (%s));' % (k, t.split(' ')[0][2:], t))
        elif g == 't': w('\t\tTRACE := 0;\n\t\tPARCOURIR (%s);\n\t\tDIRE (%d, "Iterate %s" & INTEGER\'IMAGE (TRACE));' % (t, k, t))
        elif g == 'c': w('\t\tTRACE := 0;\n\t\tVUS := 0;\n\t\tPARCOURIR_DEUX (%s);\n\t\tDIRE (%d, "Iterate_2 %s" & INTEGER\'IMAGE (TRACE));' % (t, k, t))
        w('\texception')
        for e in excs: w('\t\twhen I.%s => DIRE (%d, "exception %s");' % (e, k, e.upper()))
        w('\t\twhen CONSTRAINT_ERROR => DIRE (%d, "exception CONSTRAINT_ERROR");' % k)
        w('\t\twhen others => DIRE (%d, "exception AUTRE");' % k)
        w('\tend;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return (n, a['nom'], fam, len(pas), '\n'.join(L) + '\n')

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; voulues = [x.lower() for x in sys.argv[3:]]
    os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w'); k = 0; n = 0
    for f in sorted(x for x in os.listdir(src) if x.endswith('.1.ada')):
        k += 1
        if voulues and f.split('_')[0] not in voulues: continue
        r = generer(src, f, k)
        if r is None: continue
        if r[0] == 'NON_GENERE': liste.write('F%03d\t%s\t\tNON_GENERE\t%s\n' % (k, f, r[1])); continue
        open(os.path.join(dest, r[0] + '.ada'), 'w').write(r[4]); n += 1
        liste.write('%s\t%s\t%s\tGENERE\t%d\n' % (r[0], r[1], r[2], r[3]))
    print(n, 'programmes')
