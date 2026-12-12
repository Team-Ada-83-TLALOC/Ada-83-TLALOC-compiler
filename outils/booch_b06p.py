#!/usr/bin/env python3
# booch_b06p.py <src> <dest> : B06, fin -- exceptions des structures polylithiques et des graphes
# (List 8, Tree binary 8, Tree arbitrary 8, Graph 8 : Y01..Y32).
# Comme booch_b06.py : avant chaque tentative la structure est reconstruite, l'operation est tentee, la trace
# nomme l'exception levee (un traite-exception par exception declaree dans la specification) puis donne
# l'etat apres l'echec.  Trace comparee a celle du meme programme sous GNAT.
# Les tentatives dont le resultat depend du mode de passage des parametres (LRM 6.2) sont ecartees :
# l'etat d'un parametre in out apres une exception n'est pas trace, et Remove d'un sommet reference n'est
# tente que sur les graphes orientes.
import os, re, sys

FORMES = ('Bounded_Managed', 'Unbounded_Controlled', 'Unbounded_Managed', 'Unbounded_Unmanaged')

def exceptions(src, comp):
    t = open(os.path.join(src, comp.lower() + '.1.ada'), errors='replace').read()
    return [m.group(1) for m in re.finditer(r'\b(\w+)\s*:\s*exception\b', t, flags=re.I)], t.lower()

def programme(n, comp, inst, decl, corps_avant, preparer, etat, tentatives, exc, spec):
    L = []; w = L.append
    w('with TEXT_IO, %s;' % comp); w('procedure %s is' % n); w('\t-- B06 : %s' % comp)
    w(inst); w(decl)
    w('\tX : INTEGER := 0;\n\tC : CHARACTER := \' \';\n\tOUI : BOOLEAN := FALSE;')
    w(corps_avant)
    w('\tprocedure PREPARER is\n\tbegin\n%s\tend PREPARER;' % preparer)
    w('\tprocedure ETAT (QUOI : in STRING) is\n\tbegin\n\t\tTEXT_IO.PUT_LINE (QUOI & " ; apres : " & %s);' % etat)
    w('\texception\n\t\twhen others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");\n\tend ETAT;')
    w('begin')
    k = 0
    for cond, t in tentatives:
        if cond and not cond(spec): continue
        k += 1
        nom = '%2d %s' % (k, t.rstrip(';').replace('"', "'"))
        w('\tPREPARER;\n\tbegin\n\t\t%s' % t)
        w('\t\tETAT ("%s : aucune exception");' % nom)
        w('\texception')
        for e in exc: w('\t\twhen I.%s => ETAT ("%s : %s");' % (e, nom, e.upper()))
        w('\t\twhen CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("%s : CONSTRAINT_ERROR");' % nom)
        w('\t\twhen others => ETAT ("%s : AUTRE EXCEPTION");' % nom)
        w('\tend;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return '\n'.join(L) + '\n', k

double = lambda s: 'predecessor_of' in s or 'parent_of' in s
borne = lambda s: 'the_size' in s

def liste(n, comp, src):
    exc, spec = exceptions(src, comp)
    inst = '\tpackage I is new %s (Item => INTEGER%s);' % (comp, ', The_Size => 5' if borne(spec) else '')
    decl = '\tA, B, T, Q : I.List;'
    avant = '''	function VL (L : in I.List) return INTEGER is					-- les elements, tete en premier
		P : I.List := L;
		S : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when I.Is_Null (P);
			S := S * 10 + I.Head_Of (P);
			P := I.Tail_Of (P);
		end loop;
		return S;
	end VL;'''
    prep = '''		T := I.Null_List; B := I.Null_List; Q := I.Null_List;
		I.Clear (A);
		for K in 1 .. 3 loop
			I.Construct (K, A);
		end loop;
		T := I.Tail_Of (A);
'''
    etat = '"A =" & INTEGER\'IMAGE (VL (A)) & ", longueur" & INTEGER\'IMAGE (I.Length_Of (A))'
    tt = [(None, 'X := I.Head_Of (I.Null_List);'), (None, 'Q := I.Tail_Of (I.Null_List);'), (None, 'I.Set_Head (B, 1);'),
          (None, 'I.Swap_Tail (B, Q);'), (None, 'X := I.Head_Of (B);'), (double, 'Q := I.Predecessor_Of (I.Null_List);'),
          (None, 'I.Construct (9, T);'), (None, 'I.Swap_Tail (T, Q);'), (None, 'X := I.Length_Of (I.Null_List);'),
          (borne, 'for K in 4 .. 6 loop I.Construct (K, A); end loop;')]
    return programme(n, comp, inst, decl, avant, prep, etat, tt, exc, spec)

def arbre(n, comp, src, arb):
    exc, spec = exceptions(src, comp)
    plus = (', Maximum_Children => 3' if borne(spec) else ', Expected_Number_Of_Children => 3') if arb else ''
    inst = '\tpackage I is new %s (Item => INTEGER%s%s);' % (comp, ', The_Size => 5' if borne(spec) else '', plus)
    decl = '\tA, B, T, Q : I.Tree;'
    g = '1' if arb else 'I.Left'
    cons = 'I.Construct (K, A, 3, 1);' if arb else 'I.Construct (K, A, I.Left);'
    avant = '''	function VA (L : in I.Tree) return INTEGER is					-- les elements, en descendant a gauche
		P : I.Tree := L;
		S : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when I.Is_Null (P);
			S := S * 10 + I.Item_Of (P);
			P := I.Child_Of (P, %s);
		end loop;
		return S;
	end VA;''' % g
    prep = '''		T := I.Null_Tree; B := I.Null_Tree; Q := I.Null_Tree;
		I.Clear (A);
		for K in 1 .. 3 loop
			%s
		end loop;
		T := I.Child_Of (A, %s);
''' % (cons, g)
    etat = '"A =" & INTEGER\'IMAGE (VA (A))'
    if arb:
        tt = [(None, 'X := I.Item_Of (I.Null_Tree);'), (None, 'Q := I.Child_Of (I.Null_Tree, 1);'), (None, 'I.Set_Item (B, 1);'),
              (None, 'X := I.Number_Of_Children_In (I.Null_Tree);'), (None, 'Q := I.Child_Of (A, 9);'), (None, 'I.Swap_Child (9, A, Q);'),
              (None, 'I.Swap_Child (1, B, Q);'), (None, 'I.Construct (9, B, 2, 5);'), (double, 'Q := I.Parent_Of (I.Null_Tree);'),
              (None, 'I.Construct (9, T, 2, 1);'), (double, 'I.Swap_Child (2, A, T);'),	# forme Single : partage, cf. doc
              (borne, 'for K in 4 .. 6 loop I.Construct (K, A, 3, 1); end loop;')]
    else:
        tt = [(None, 'X := I.Item_Of (I.Null_Tree);'), (None, 'Q := I.Child_Of (I.Null_Tree, I.Left);'), (None, 'I.Set_Item (B, 1);'),
              (None, 'I.Swap_Child (I.Left, B, Q);'), (None, 'X := I.Item_Of (B);'), (double, 'Q := I.Parent_Of (I.Null_Tree);'),
              (None, 'I.Construct (9, T, I.Left);'), (None, 'I.Swap_Child (I.Right, A, T);'),
              (borne, 'for K in 4 .. 6 loop I.Construct (K, A, I.Right); end loop;')]
    return programme(n, comp, inst, decl, avant, prep, etat, tt, exc, spec)

def graphe(n, comp, src):
    exc, spec = exceptions(src, comp)
    b = 'total_vertices' in spec
    oriente = 'undirected' not in comp.lower()
    inst = '\tpackage I is new %s (INTEGER, CHARACTER%s);' % (comp, ', 8, 8' if b else '')
    decl = '''	G, H : I.Graph%s;
	V1, V2, V3, V4, W1, W2, NV : I.Vertex;
	L1, L2, L3, LH, NA : I.Arc;''' % (' (3, 2)' if b else '')
    prep = '''		I.Clear (G); I.Clear (H);
		NV := I.Null_Vertex; NA := I.Null_Arc;
		I.Add (V1, 1, G); I.Add (V2, 2, G); I.Add (V3, 3, G);
		I.Create (L1, 'a', V1, V2, G); I.Create (L2, 'b', V2, V3, G);
		I.Add (W1, 7, H); I.Add (W2, 8, H);
		I.Create (LH, 'h', W1, W2, H);
'''
    etat = ('"G :" & INTEGER\'IMAGE (I.Number_Of_Vertices_In (G)) & " sommets," & INTEGER\'IMAGE (I.Number_Of_Arcs_In (G)) & " arcs ; H :"\n\t\t\t'
            ' & INTEGER\'IMAGE (I.Number_Of_Vertices_In (H)) & " sommets," & INTEGER\'IMAGE (I.Number_Of_Arcs_In (H)) & " arcs"')
    nb = 'X := I.Number_Of_Arcs_From (NV);' if oriente else 'X := I.Number_Of_Arcs_With (NV);'
    tt = [(None, 'I.Remove (NV, G);'), (None, 'I.Remove (W1, G);'), (None, 'I.Set_Item (NV, 1);'), (None, 'X := I.Item_Of (NV);'), (None, nb),
          (None, "I.Create (L3, 'x', NV, V1, G);"), (None, "I.Create (L3, 'x', V1, NV, G);"), (None, "I.Create (L3, 'x', W1, V1, G);"),
          (None, "I.Create (L3, 'x', V1, W1, G);"), (None, 'I.Destroy (NA, G);'), (None, 'I.Destroy (LH, G);'),
          (None, 'C := I.Attribute_Of (NA);'), (None, "I.Set_Attribute (NA, 'z');"), (None, 'OUI := I.Is_A_Member (NV, G);'),
          (None, 'OUI := I.Is_A_Member (NA, G);'),
          ((lambda s: oriente), 'I.Remove (V2, G);'), ((lambda s: oriente), 'NV := I.Source_Of (NA);'),
          ((lambda s: not oriente), 'NV := I.First_Vertex_Of (NA);'),
          ((lambda s: b), 'I.Add (V4, 4, G);'), ((lambda s: b), "I.Create (L3, 'c', V3, V1, G);"), ((lambda s: b), 'I.Copy (H, G); I.Copy (G, H);')]
    return programme(n, comp, inst, decl, '', prep, etat, tt, exc, spec)

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; os.makedirs(dest, exist_ok=True)
    P = []; k = 0
    for f in ('List_Single_', 'List_Double_'):
        for x in FORMES: k += 1; P.append(('Y%02d' % k, f + x, 'list') + liste('Y%02d' % k, f + x, src))
    for f, arb in (('Tree_Binary_Single_', False), ('Tree_Binary_Double_', False), ('Tree_Arbitrary_Single_', True), ('Tree_Arbitrary_Double_', True)):
        for x in FORMES: k += 1; P.append(('Y%02d' % k, f + x, 'treea' if arb else 'treeb') + arbre('Y%02d' % k, f + x, src, arb))
    for f in ('Graph_Directed_', 'Graph_Undirected_'):
        for x in FORMES: k += 1; P.append(('Y%02d' % k, f + x, 'graph') + graphe('Y%02d' % k, f + x, src))
    with open(dest + '/liste.tsv', 'w') as S:
        for n, comp, fam, texte, nt in P:
            assert max(len(l.expandtabs(8)) for l in texte.splitlines()) < 250, n
            open('%s/%s.ada' % (dest, n), 'w').write(texte)
            S.write('%s\t%s\t%s\tGENERE\t%d\n' % (n, comp, fam, nt))
    print(len(P), 'programmes')
