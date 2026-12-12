#!/usr/bin/env python3
# booch_b05p.py <dest> : B05, fin -- structures polylithiques (List, Tree binary, Tree arbitrary : N01..N24),
# graphes (N25..N32) et epuisement de la memoire (S01..S04).
# Comme booch_b05.py : le programme lit un nombre de cycles dans "cycles.txt" et repete construire, partager
# une sous-structure, copier, comparer, parcourir, rendre (Clear).  Quatre lignes de trace par execution,
# comparees a celles de GNAT ; memoire relevee de l'exterieur (booch_b05_mesure.py).
# S01..S04 allouent jusqu'a STORAGE_ERROR sous une limite de memoire virtuelle posee par l'appelant
# (ulimit -v) : on attend l'exception, rattrapee, puis un programme encore vivant.
# <dest>/liste.tsv : programme, composant, famille, GENERE, 0.
import os, sys

FORMES = ('Bounded_Managed', 'Unbounded_Controlled', 'Unbounded_Managed', 'Unbounded_Unmanaged')

TETE = '''with TEXT_IO, {comp};
procedure {n} is
	-- B05 : {comp}
{inst}
	package ES is new TEXT_IO.INTEGER_IO (INTEGER);
	F : TEXT_IO.FILE_TYPE;
	CYCLES : INTEGER := 0;
	SOMME : INTEGER := 0;
	ERREURS : INTEGER := 0;
	LEVEES : INTEGER := 0;
	LIMITES : INTEGER := 0;
{objets}	procedure NOTER (X : in INTEGER) is
	begin
		SOMME := (SOMME * 31 + X) mod 1_000_003;
	end NOTER;
	procedure VERIFIER (VRAI : in BOOLEAN) is
	begin
		if not VRAI then
			ERREURS := ERREURS + 1;
		end if;
	end VERIFIER;
{decl}begin
	TEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "cycles.txt");
	ES.GET (F, CYCLES);
	TEXT_IO.CLOSE (F);
	for TOUR in 1 .. CYCLES loop
		begin
{cycle}
		exception
			when others => LEVEES := LEVEES + 1;
		end;
{apres}		if TOUR mod ((CYCLES + 3) / 4) = 0 or TOUR = CYCLES then
			TEXT_IO.PUT_LINE ("cycle" & INTEGER'IMAGE (TOUR) & " somme" & INTEGER'IMAGE (SOMME) & " erreurs" & INTEGER'IMAGE (ERREURS)
				& " levees" & INTEGER'IMAGE (LEVEES) & " limites" & INTEGER'IMAGE (LIMITES));
		end if;
	end loop;
	TEXT_IO.PUT_LINE ("{n} FIN");
end {n};
'''

def protege(lignes):                    # chaque instruction dans son bloc : compte les exceptions aux limites
    return ''.join('\t\tbegin\n\t\t\t%s\n\t\texception\n\t\t\twhen others => LIMITES := LIMITES + 1;\n\t\tend;\n' % l for l in lignes)

def liste(n, comp, borne):
    inst = '\tpackage I is new %s (Item => INTEGER%s);' % (comp, ', The_Size => 100' if borne else '')
    if borne: inst += '\n\tpackage I1 is new %s (Item => INTEGER, The_Size => 1);\n\tP1 : I1.List;' % comp
    decl = '\tA, B, C, P : I.List;\n'
    cycle = '''			for K in 1 .. 40 loop I.Construct (K, A); end loop;
			NOTER (I.Length_Of (A)); NOTER (I.Head_Of (A));
			C := I.Tail_Of (I.Tail_Of (A));						-- partage : C designe la queue de A
			I.Set_Head (C, 77);
			NOTER (I.Head_Of (I.Tail_Of (I.Tail_Of (A)))); NOTER (I.Length_Of (C));
			I.Copy (A, B);
			VERIFIER (I.Is_Equal (A, B));
			I.Set_Head (B, 5);
			VERIFIER (not I.Is_Equal (A, B)); NOTER (I.Head_Of (A));
			P := A;
			while not I.Is_Null (P) loop NOTER (I.Head_Of (P)); P := I.Tail_Of (P); end loop;
			C := I.Null_List;							-- plus d'alias avant de rendre
			I.Clear (A); I.Clear (B);
			VERIFIER (I.Is_Null (A) and I.Is_Null (B));'''
    apres = protege(['I1.Construct (1, P1);', 'I1.Construct (2, P1);', 'I1.Clear (P1);', 'NOTER (I1.Head_Of (P1));']) if borne else ''
    return TETE.format(comp=comp, n=n, inst=inst, objets=decl, decl='', cycle=cycle, apres=apres)

def arbre(n, comp, borne, arbitraire):
    plus = (', Maximum_Children => 3' if borne else ', Expected_Number_Of_Children => 3') if arbitraire else ''
    inst = '\tpackage I is new %s (Item => INTEGER%s%s);' % (comp, ', The_Size => 100' if borne else '', plus)
    if borne: inst += '\n\tpackage I1 is new %s (Item => INTEGER, The_Size => 1%s);\n\tP1 : I1.Tree;' % (comp, plus)
    decl = '\tA, B, C, P : I.Tree;\n'
    if arbitraire:
        cons, g, d, feuille = 'I.Construct (K, A, 3, 1);', '1', '2', 'I.Construct (99, C, 1, 1);'
        mini = ['I1.Construct (1, P1, 2, 1);', 'I1.Construct (2, P1, 2, 1);', 'I1.Clear (P1);', 'NOTER (I1.Item_Of (P1));']
    else:
        cons, g, d, feuille = 'I.Construct (K, A, I.Left);', 'I.Left', 'I.Right', 'I.Construct (99, C, I.Right);'
        mini = ['I1.Construct (1, P1, I1.Left);', 'I1.Construct (2, P1, I1.Left);', 'I1.Clear (P1);', 'NOTER (I1.Item_Of (P1));']
    cycle = '''			for K in 1 .. 20 loop %s end loop;
			NOTER (I.Item_Of (A));
			B := A;									-- partage : B descend dans A
			for K in 1 .. 5 loop B := I.Child_Of (B, %s); end loop;
			NOTER (I.Item_Of (B));
			I.Set_Item (B, 77);
			%s
			I.Swap_Child (%s, A, C);							-- la feuille devient un fils de A
			NOTER (I.Item_Of (I.Child_Of (A, %s))); VERIFIER (I.Is_Null (C));
			B := I.Null_Tree;
			I.Copy (A, C);
			VERIFIER (I.Is_Equal (A, C));
			I.Set_Item (C, 5);
			VERIFIER (not I.Is_Equal (A, C)); NOTER (I.Item_Of (A));
			P := A;
			while not I.Is_Null (P) loop NOTER (I.Item_Of (P)); P := I.Child_Of (P, %s); end loop;
			I.Clear (A); I.Clear (C);
			VERIFIER (I.Is_Null (A) and I.Is_Null (C));''' % (cons, g, feuille, d, d, g)
    return TETE.format(comp=comp, n=n, inst=inst, objets=decl, decl='', cycle=cycle, apres=protege(mini) if borne else '')

def graphe(n, comp, borne):
    inst = '\tpackage I is new %s (INTEGER, CHARACTER%s);' % (comp, ', 40, 80' if borne else '')
    objets = '''	G, H : I.Graph%s;
	V : array (1 .. 12) of I.Vertex;
	L : array (1 .. 24) of I.Arc;
	COMPTE : INTEGER := 0;
''' % (' (40, 80)' if borne else '')
    if borne: objets += '\tG1 : I.Graph (1, 1);\n\tV1, V2 : I.Vertex;\n\tL1, L2 : I.Arc;\n'
    decl = '''	procedure SOMMER (The_Vertex : in I.Vertex; Continue : out BOOLEAN) is
	begin
		COMPTE := COMPTE + I.Item_Of (The_Vertex);
		Continue := TRUE;
	end SOMMER;
	procedure COMPTER (The_Arc : in I.Arc; Continue : out BOOLEAN) is
	begin
		COMPTE := COMPTE + CHARACTER'POS (I.Attribute_Of (The_Arc));
		Continue := TRUE;
	end COMPTER;
	procedure LES_SOMMETS is new I.Iterate_Vertices (SOMMER);
	procedure LES_ARCS is new I.Iterate_Arcs (COMPTER);
	procedure ARCS_DU_SOMMET is new I.Reiterate (COMPTER);
'''
    cycle = '''			for K in 1 .. 12 loop I.Add (V (K), K, G); end loop;
			for K in 1 .. 12 loop
				I.Create (L (K), 'a', V (K), V (K mod 12 + 1), G);
				I.Create (L (K + 12), 'b', V (K), V ((K + 4) mod 12 + 1), G);
			end loop;
			NOTER (I.Number_Of_Vertices_In (G)); NOTER (I.Number_Of_Arcs_In (G));
			COMPTE := 0; LES_SOMMETS (G); NOTER (COMPTE);
			COMPTE := 0; LES_ARCS (G); NOTER (COMPTE);
			COMPTE := 0; ARCS_DU_SOMMET (V (3)); NOTER (COMPTE);
			I.Copy (G, H);
			NOTER (I.Number_Of_Vertices_In (H)); NOTER (I.Number_Of_Arcs_In (H));
			for K in 1 .. 6 loop I.Destroy (L (2 * K), G); end loop;
			NOTER (I.Number_Of_Arcs_In (G)); NOTER (I.Number_Of_Arcs_In (H));
			VERIFIER (I.Is_Null (L (2)) and not I.Is_Null (L (1)));
			I.Set_Item (V (5), 500); I.Set_Attribute (L (1), 'z');
			COMPTE := 0; LES_SOMMETS (G); LES_ARCS (G); NOTER (COMPTE);
			COMPTE := 0; LES_SOMMETS (H); LES_ARCS (H); NOTER (COMPTE);		-- la copie n'a pas bouge
			I.Clear (H);
			VERIFIER (I.Is_Empty (H));
			NOTER (I.Number_Of_Vertices_In (G));'''
    apres = '''		begin										-- sommet encore reference : etat apres l'echec
			I.Remove (V (1), G);
		exception
			when others => LIMITES := LIMITES + 1;
		end;
		NOTER (I.Number_Of_Vertices_In (G));
		I.Clear (G);
		VERIFIER (I.Is_Empty (G));
'''
    if 'Undirected' in comp:                # Remove d'un sommet qui est second sommet d'un de ses arcs : le resultat depend du
        apres = '''		NOTER (I.Number_Of_Vertices_In (G));			-- mode de passage (LRM 6.2), le pas est omis
		I.Clear (G);
		VERIFIER (I.Is_Empty (G));
'''
    if borne: apres += protege(['I.Add (V1, 1, G1);', 'I.Add (V2, 2, G1);', "I.Create (L1, 'a', V1, V1, G1);", "I.Create (L2, 'b', V1, V1, G1);",
                                'I.Clear (G1);'])
    return TETE.format(comp=comp, n=n, inst=inst, objets=objets, decl=decl, cycle=cycle, apres=apres)

EPUISEMENT = '''with TEXT_IO{avec};
procedure {n} is
	-- B05 : {titre} -- allouer jusqu'a STORAGE_ERROR, sous une limite de memoire virtuelle
{decl}
	COMPTE : INTEGER := 0;
	VU : BOOLEAN := FALSE;
begin
	begin
		loop
			{alloue}
			COMPTE := COMPTE + 1;
			exit when COMPTE = 200_000_000;
		end loop;
	exception
		when {exc} => VU := TRUE;			-- un composant Booch traduit STORAGE_ERROR en Overflow
		when others => TEXT_IO.PUT_LINE ("{n} AUTRE EXCEPTION");
	end;
	if VU and COMPTE > 1000 then
		TEXT_IO.PUT_LINE ("{n} {exc} levee et rattrapee");
	elsif VU then
		TEXT_IO.PUT_LINE ("{n} {exc} trop tot :" & INTEGER'IMAGE (COMPTE));
	else
		TEXT_IO.PUT_LINE ("{n} PAS DE {exc} :" & INTEGER'IMAGE (COMPTE));
	end if;
	{suite}
	TEXT_IO.PUT_LINE ("{n} FIN");
end {n};
'''

P = []; k = 0
for f in ('List_Single_', 'List_Double_'):
    for x in FORMES: k += 1; P.append(('N%02d' % k, f + x, 'list', liste('N%02d' % k, f + x, x.startswith('Bounded'))))
for f, arb in (('Tree_Binary_Single_', False), ('Tree_Binary_Double_', False), ('Tree_Arbitrary_Single_', True), ('Tree_Arbitrary_Double_', True)):
    for x in FORMES: k += 1; P.append(('N%02d' % k, f + x, 'treea' if arb else 'treeb', arbre('N%02d' % k, f + x, x.startswith('Bounded'), arb)))
for f in ('Graph_Directed_', 'Graph_Undirected_'):
    for x in FORMES: k += 1; P.append(('N%02d' % k, f + x, 'graph', graphe('N%02d' % k, f + x, x.startswith('Bounded'))))
P.append(('S01', 'allocateur_seul', 'epuisement', EPUISEMENT.format(n='S01', exc='STORAGE_ERROR', avec='', titre='allocateur seul',
    decl='\ttype BLOC is array (1 .. 250) of INTEGER;\n\ttype LIEN is access BLOC;\n\tQ : LIEN;',
    alloue='Q := new BLOC;', suite='Q := null;')))
P.append(('S02', 'Stack_Sequential_Unbounded_Unmanaged_Noniterator', 'epuisement', EPUISEMENT.format(n='S02', exc='I.Overflow',
    avec=', Stack_Sequential_Unbounded_Unmanaged_Noniterator', titre='Stack_Sequential_Unbounded_Unmanaged_Noniterator',
    decl='\tpackage I is new Stack_Sequential_Unbounded_Unmanaged_Noniterator (Item => INTEGER);\n\tA : I.Stack;',
    alloue='I.Push (COMPTE, A);', suite='TEXT_IO.PUT_LINE ("S02 sommet coherent : " & BOOLEAN\'IMAGE (I.Top_Of (A) = COMPTE - 1 and I.Depth_Of (A) = COMPTE));')))
P.append(('S03', 'Stack_Sequential_Unbounded_Managed_Noniterator', 'epuisement', EPUISEMENT.format(n='S03', exc='I.Overflow',
    avec=', Stack_Sequential_Unbounded_Managed_Noniterator', titre='Stack_Sequential_Unbounded_Managed_Noniterator',
    decl='\tpackage I is new Stack_Sequential_Unbounded_Managed_Noniterator (Item => INTEGER);\n\tA : I.Stack;',
    alloue='I.Push (COMPTE, A);',
    suite='TEXT_IO.PUT_LINE ("S03 sommet coherent : " & BOOLEAN\'IMAGE (I.Top_Of (A) = COMPTE - 1 and I.Depth_Of (A) = COMPTE));\n'
          '\tI.Clear (A);\n\tfor K in 1 .. 1000 loop I.Push (K, A); end loop;						-- la liste libre ressert\n'
          '\tTEXT_IO.PUT_LINE ("S03 apres Clear, mille empilements :" & INTEGER\'IMAGE (I.Depth_Of (A)));')))
P.append(('S04', 'List_Single_Unbounded_Unmanaged', 'epuisement', EPUISEMENT.format(n='S04', exc='I.Overflow',
    avec=', List_Single_Unbounded_Unmanaged', titre='List_Single_Unbounded_Unmanaged',
    decl='\tpackage I is new List_Single_Unbounded_Unmanaged (Item => INTEGER);\n\tA : I.List;',
    alloue='I.Construct (COMPTE, A);', suite='TEXT_IO.PUT_LINE ("S04 tete coherente : " & BOOLEAN\'IMAGE (I.Head_Of (A) = COMPTE - 1));')))

dest = sys.argv[1]; os.makedirs(dest, exist_ok=True)
with open(dest + '/liste.tsv', 'w') as S:
    for n, comp, fam, texte in P:
        assert max(len(l.expandtabs(8)) for l in texte.splitlines()) < 250, n
        open('%s/%s.ada' % (dest, n), 'w').write(texte)
        S.write('%s\t%s\t%s\tGENERE\t0\n' % (n, comp, fam))
print(len(P), 'programmes')
