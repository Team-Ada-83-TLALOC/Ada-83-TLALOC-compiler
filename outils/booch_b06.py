#!/usr/bin/env python3
# booch_b06.py <src> <dest> [famille...] : B06 (exceptions) -- un programme par composant des familles
# stack, queue, deque, ring, bag, set, map, string.
# Pour chaque operation qui doit echouer : l'objet A est mis dans un etat connu (vide, ou rempli de 1 .. 5
# avec une copie B), l'operation est tentee, et la trace dit QUELLE exception a ete levee -- un traite-
# exception par exception declaree dans la specification -- puis l'ETAT APRES L'ECHEC : etendue de A, et A
# toujours egal a sa copie.  Les formes bornees ont la capacite 5 (debordement au sixieme element) et un
# objet de capacite 1 pour la copie qui deborde.  Trace comparee a celle du meme programme sous GNAT.
# Une tentative qui nomme une operation absente de la forme est omise (comme en B04).
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booch_formels as B
import booch_b04 as G

TYPES = {'stack': 'Stack', 'queue': 'Queue', 'deque': 'Deque', 'ring': 'Ring', 'bag': 'Bag', 'set': 'Set', 'map': 'Map', 'string': 'String'}
ETENDUE = {'stack': 'I.Depth_Of (A)', 'queue': 'I.Length_Of (A)', 'deque': 'I.Length_Of (A)', 'ring': 'I.Extent_Of (A)',
           'bag': 'I.Extent_Of (A)', 'set': 'I.Extent_Of (A)', 'map': 'I.Extent_Of (A)', 'string': 'I.Length_Of (A)'}
REMPLIR = {'stack': 'I.Push (K, A);', 'queue': 'I.Add (K, A);', 'deque': 'I.Add (K, A, I.Back);', 'ring': 'I.Insert (K, A);',
           'bag': 'I.Add (K, A);', 'set': 'I.Add (K, A);', 'map': 'I.Bind (K, 10 * K, A);', 'string': "I.Append (SOUS'(1 .. 1 => K), A);"}
# (etat de depart, instruction) ; etats : 'vide', 'plein' (1 .. 5 et la copie B), 'borne' = plein, formes bornees seulement
TENTATIVES = {
 'stack': [('vide', 'I.Pop (A);'), ('vide', 'X := I.Top_Of (A);'), ('borne', 'I.Push (6, A);'), ('borne', 'I.Copy (A, P);')],
 'queue': [('vide', 'I.Pop (A);'), ('vide', 'X := I.Front_Of (A);'), ('vide', 'I.Remove_Item (A, 1);'), ('plein', 'I.Remove_Item (A, 9);'),
           ('plein', 'X := I.Position_Of (9, A);'), ('borne', 'I.Add (6, A);'), ('borne', 'I.Copy (A, P);')],
 'deque': [('vide', 'I.Pop (A, I.Front);'), ('vide', 'I.Pop (A, I.Back);'), ('vide', 'X := I.Front_Of (A);'), ('vide', 'X := I.Back_Of (A);'),
           ('vide', 'I.Remove_Item (A, 1);'), ('plein', 'I.Remove_Item (A, 9);'), ('borne', 'I.Add (6, A, I.Front);'),
           ('borne', 'I.Add (6, A, I.Back);'), ('borne', 'I.Copy (A, P);')],
 'ring': [('vide', 'I.Pop (A);'), ('vide', 'X := I.Top_Of (A);'), ('vide', 'I.Rotate (A, I.Forward);'), ('vide', 'I.Rotate (A, I.Backward);'),
          ('vide', 'I.Mark (A);'), ('vide', 'I.Rotate_To_Mark (A);'), ('borne', 'I.Insert (6, A);'), ('borne', 'I.Copy (A, P);')],
 'bag': [('vide', 'I.Remove (1, A);'), ('plein', 'I.Remove (9, A);'), ('borne', 'I.Add (6, A);'), ('borne', 'I.Copy (A, P);'),
         ('borne', 'I.Union (A, D, P);'), ('plein', 'X := I.Number_Of (9, A);')],
 'set': [('vide', 'I.Remove (1, A);'), ('plein', 'I.Remove (9, A);'), ('plein', 'I.Add (3, A);'), ('borne', 'I.Add (6, A);'),
         ('borne', 'I.Copy (A, P);'), ('borne', 'I.Union (A, D, P);')],
 'map': [('vide', 'I.Unbind (1, A);'), ('vide', 'X := I.Range_Of (1, A);'), ('plein', 'I.Unbind (9, A);'), ('plein', 'X := I.Range_Of (9, A);'),
         ('plein', 'I.Bind (3, 7, A);'), ('borne', 'I.Bind (6, 60, A);'), ('borne', 'I.Copy (A, P);')],
 'string': [('vide', 'X := I.Item_Of (A, 1);'), ('vide', 'I.Delete (A, 1, 1);'), ('plein', 'X := I.Item_Of (A, 9);'), ('plein', 'I.Delete (A, 4, 9);'),
            ('plein', 'I.Delete (A, 4, 2);'), ("plein", "I.Insert (SOUS'(7, 7), A, 9);"), ('plein', "I.Replace (A, 4, SOUS'(7, 7, 7));"),
            ('plein', 'I.Set_Item (A, 9, 7);'), ('borne', "I.Append (SOUS'(1 .. 1 => 6), A);"), ('borne', "I.Insert (SOUS'(7, 7), A, 2);"),
            ('borne', 'I.Copy (A, P);')],
}
# l'objet D des ensembles et des sacs : cinq autres valeurs, pour que la reunion deborde
REMPLIR_D = {'bag': 'I.Add (K, D);', 'set': 'I.Add (K, D);'}

def generer(src, fichier, num):
    a = B.analyser(open(os.path.join(src, fichier), errors='replace').read())
    if a is None or a['genre'] != 'package': return None
    fam = G.famille(a['nom'], a['formels'])
    if fam not in TENTATIVES: return None
    typ = TYPES[fam]
    vis = a['corps']; mp = re.search(r'\n\s*private\b', vis, flags=re.I)
    if mp: vis = vis[:mp.start()]
    noms = G.noms_declares(vis)
    exceptions = [m.group(1) for m in re.finditer(r'\b(\w+)\s*:\s*exception\b', vis, flags=re.I)]
    borne = re.search(r'\btype\s+%s\s*\(\s*The_Size' % typ, vis, flags=re.I) is not None
    assoc = []; discret = False
    for d in a['formels']:
        m = re.match(r'(?:with\s+(?:function|procedure)|type)\s+("?[\w<>=]+"?)', d, flags=re.I) or re.match(r'(\w+)\s*:', d)
        if not m or m.group(1).lower() not in G.ACTUELS: return ('NON_GENERE', 'formel ' + d[:40])
        act = G.ACTUELS[m.group(1).lower()]
        if re.search(r'is\s*\(\s*<>\s*\)', d): act = 'PETIT'; discret = True
        assoc.append('%s => %s' % (m.group(1), act))
    garde = lambda t: all(x.lower() in noms for x in re.findall(r'\bI\.(\w+)', t))
    egal = 'is_equal' in noms; copie = 'copy' in noms; clear = 'clear' in noms
    if not clear or not garde(ETENDUE[fam]) or not garde(REMPLIR[fam]): return ('NON_GENERE', 'operations de base absentes')
    n = 'X%03d' % num; L = []; w = L.append
    w('with TEXT_IO, %s;' % a['nom']); w('procedure %s is' % n); w('\t-- B06 : %s' % a['nom'])
    w('\tsubtype PETIT is INTEGER range 0 .. 9;')
    w('\ttype SOUS is array (POSITIVE range <>) of INTEGER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER;'); w('\tfunction HACHER (X : in INTEGER) return POSITIVE;')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;')
    w('\tpackage I is new %s (\n\t\t%s);' % (a['nom'], ',\n\t\t'.join(assoc)))
    w('\tA, B, D : I.%s%s;' % (typ, ' (5)' if borne else ''))
    if borne: w('\tP : I.%s (1);' % typ)
    w('\tX : INTEGER := 0;')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is\n\tbegin\n\t\treturn (X / 2 ** (N - 1)) mod 2 = 1;\n\tend BIT;')
    w('\tfunction HACHER (X : in INTEGER) return POSITIVE is\n\tbegin\n\t\treturn X mod 3 + 1;\n\tend HACHER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER is\n\tbegin\n\t\treturn X;\n\tend IDENTITE;')
    w('\tprocedure PREPARER (PLEIN : in BOOLEAN) is\n\tbegin')
    w('\t\tI.Clear (A);')
    w('\t\tif PLEIN then\n\t\t\tfor K in 1 .. 5 loop\n\t\t\t\t%s\n\t\t\tend loop;\n\t\tend if;' % REMPLIR[fam])
    if copie and fam == 'string':       # Copy d'une chaine non bornee jamais remplie leve CONSTRAINT_ERROR (defaut du source) :
        w('\t\tbegin\n\t\t\tI.Copy (A, B);\n\t\texception\n\t\t\twhen others => TEXT_IO.PUT_LINE ("   preparation : Copy leve une exception");\n\t\tend;')
    elif copie: w('\t\tI.Copy (A, B);')
    w('\tend PREPARER;')
    w('\tprocedure ETAT (QUOI : in STRING) is\n\tbegin')
    suite = ' & ", egal a la copie " & BOOLEAN\'IMAGE (I.Is_Equal (A, B))' if egal and copie else ''
    w('\t\tTEXT_IO.PUT_LINE (QUOI & " ; apres : etendue" & INTEGER\'IMAGE (%s)%s);' % (ETENDUE[fam], suite))
    w('\texception\n\t\twhen others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");')
    w('\tend ETAT;')
    w('begin')
    if fam in REMPLIR_D and garde(REMPLIR_D[fam]): w('\tfor K in 6 .. 9 loop\n\t\t%s\n\tend loop;' % REMPLIR_D[fam])
    k = 0
    for etat, t in TENTATIVES[fam]:
        if not garde(t) or (etat == 'borne' and not borne): continue
        if ', P)' in t and not borne: continue
        k += 1
        nom = '%2d %s%s' % (k, 'vide  ' if etat == 'vide' else 'plein ', t.rstrip(';').replace('"', "'"))
        w('\tPREPARER (%s);' % ('FALSE' if etat == 'vide' else 'TRUE'))
        w('\tbegin\n\t\t%s' % t)
        w('\t\tETAT ("%s : aucune exception");' % nom)
        w('\texception')
        for e in exceptions: w('\t\twhen I.%s => ETAT ("%s : %s");' % (e, nom, e.upper()))
        w('\t\twhen CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("%s : CONSTRAINT_ERROR");' % nom)
        w('\t\twhen others => ETAT ("%s : AUTRE EXCEPTION");' % nom)
        w('\tend;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return (n, a['nom'], fam, k, '\n'.join(L) + '\n')

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; voulues = [x.lower() for x in sys.argv[3:]]
    os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w'); k = 0; n = 0
    for f in sorted(x for x in os.listdir(src) if x.endswith('.1.ada')):
        k += 1
        r = generer(src, f, k)
        if r is None: continue
        if voulues and (r[0] == 'NON_GENERE' or r[2] not in voulues): continue
        if r[0] == 'NON_GENERE': liste.write('X%03d\t%s\t\tNON_GENERE\t%s\n' % (k, f, r[1])); continue
        open(os.path.join(dest, r[0] + '.ada'), 'w').write(r[4]); n += 1
        liste.write('%s\t%s\t%s\tGENERE\t%d\n' % (r[0], r[1], r[2], r[3]))
    print(n, 'programmes')
