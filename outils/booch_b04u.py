#!/usr/bin/env python3
# booch_b04u.py <dest> : B04, composants qui n'entrent pas dans une famille (utilitaires, recherches sur
# listes, ...).  Chaque programme Unn est decrit ici a la main : clauses with, declarations, exceptions a
# nommer, puis des pas.  Comme pour booch_b04.py, chaque pas ecrit une ligne et la trace est comparee a
# celle du meme programme construit par GNAT.
# pas : (genre, texte) ; p = instruction, i = entier, b = booleen, x = chaine (ecrite entre crochets),
# c = caractere.  <dest>/liste.tsv : programme, composants, 'util', GENERE, nombre de pas.
import os, sys

def programme(nom, withs, composants, decl, excs, pas):
    L = []; w = L.append
    w('with TEXT_IO, %s;' % ', '.join(withs)); w('procedure %s is' % nom); w('\t-- B04 : %s' % composants)
    w(decl.rstrip('\n'))
    w('\tprocedure DIRE (PAS : in INTEGER; TEXTE : in STRING) is\n\tbegin\n\t\tTEXT_IO.PUT_LINE (INTEGER\'IMAGE (PAS) & " " & TEXTE);\n\tend DIRE;')
    w('begin')
    for k, (g, t) in enumerate(pas, 1):
        lib = t.replace('"', "'")[:90]
        w('\tbegin')
        if g == 'p':   w('\t\t%s;\n\t\tDIRE (%d, "%s");' % (t, k, lib))
        elif g == 'i': w('\t\tDIRE (%d, "%s" &\n\t\t\tINTEGER\'IMAGE (INTEGER (%s)));' % (k, lib, t))
        elif g == 'b': w('\t\tDIRE (%d, "%s " &\n\t\t\tBOOLEAN\'IMAGE (%s));' % (k, lib, t))
        elif g == 'x': w('\t\tDIRE (%d, "%s [" &\n\t\t\t%s & "]");' % (k, lib, t))
        elif g == 'c': w('\t\tDIRE (%d, "%s [" &\n\t\t\tCHARACTER\'(%s) & "]");' % (k, lib, t))
        w('\texception')
        for e in excs: w('\t\twhen %s => DIRE (%d, "exception %s");' % (e, k, e.split('.')[-1].upper()))
        w('\t\twhen CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (%d, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");' % k)
        w('\t\twhen others => DIRE (%d, "exception AUTRE");' % k)
        w('\tend;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % nom); w('end %s;' % nom)
    return '\n'.join(L) + '\n', len(pas)

P = []

# ------------------------------------------------------------------ U01 Character_Utilities
CU = 'Character_Utilities'
pas = []
for c in ["'a'", "'Z'", "'5'", "' '", "'~'", "ASCII.NUL", "ASCII.DEL", "'{'", "'f'", "'G'"]:
    for f in ('Uppercase', 'Lowercase'): pas.append(('c' if c not in ('ASCII.NUL', 'ASCII.DEL') else 'i', ("CU.%s (%s)" % (f, c)) if c not in ('ASCII.NUL', 'ASCII.DEL') else "CHARACTER'POS (CU.%s (%s))" % (f, c)))
    for f in ('Is_Control', 'Is_Graphic', 'Is_Uppercase', 'Is_Lowercase', 'Is_Digit', 'Is_Alphabetic', 'Is_Alphanumeric', 'Is_Special'):
        pas.append(('b', 'CU.%s (%s)' % (f, c)))
for c in ["'0'", "'9'", "'a'", "'F'", "'g'", "'f'", "' '"]: pas.append(('i', 'CU.Value_Of (%s)' % c))
for d in (0, 9, 10, 15): pas.append(('c', 'CU.Image_Of (%d)' % d))
pas += [('c', 'CU.Image_Of (N16)'), ('i', "CU.Index_Of ('a')"), ('i', "CU.Index_Of ('Z')"), ('i', "CU.Index_Of ('5')"),
        ('c', 'CU.Uppercase_Of (1)'), ('c', 'CU.Uppercase_Of (26)'), ('c', 'CU.Lowercase_Of (13)'), ('c', 'CU.Lowercase_Of (N27)'),
        ('p', "X := 'q'"), ('p', 'CU.Make_Uppercase (X)'), ('c', 'X'), ('p', 'CU.Make_Lowercase (X)'), ('c', 'X'),
        ('p', "X := '3'"), ('p', 'CU.Make_Uppercase (X)'), ('c', 'X')]
for a, b in (("'a'", "'A'"), ("'a'", "'b'"), ("'B'", "'a'"), ("'z'", "'Z'"), ("'1'", "'2'")):
    for f in ('Is_Equal', 'Is_Less_Than', 'Is_Greater_Than'):
        pas.append(('b', 'CU.%s (%s, %s)' % (f, a, b))); pas.append(('b', 'CU.%s (%s, %s, FALSE)' % (f, a, b)))
P.append(('U01', [CU], CU, '''	package CU renames Character_Utilities;
	X : CHARACTER := ' ';
	N16 : INTEGER := 16;
	N27 : INTEGER := 27;''', ['CU.Lexical_Error'], pas))

# ------------------------------------------------------------------ U02 Integer_Utilities
pas = [('i', 'IU.Min (3, -4)'), ('i', 'IU.Max (3, -4)'), ('i', 'IU.Min (IU.Numbers\'(5, 2, 9, -1, 7))'), ('i', 'IU.Max (IU.Numbers\'(5, 2, 9, -1, 7))'),
       ('i', 'IU.Min (IU.Numbers\'(1 => 4))'), ('i', 'IU.Max (VIDE)'), ('i', 'IU.Min (VIDE)')]
for n in (5, 0, -5, 6):
    for f in ('Is_Positive', 'Is_Natural', 'Is_Negative', 'Is_Zero', 'Is_Odd', 'Is_Even'): pas.append(('b', 'IU.%s (%d)' % (f, n)))
for n, b in ((0, 10), (255, 10), (-255, 10), (255, 16), (255, 2), (-8, 8), (1000000, 16), (35, 7), (2147483647, 10), (-2147483647, 16)):
    pas.append(('x', 'IU.Image_Of (%d, %d)' % (n, b)))
pas.append(('x', 'IU.Image_Of (77)'))
for s, b in (('"255"', 10), ('"-255"', 10), ('"+12"', 10), ('"FF"', 16), ('"ff"', 16), ('"11111111"', 2), ('"777"', 8), ('"12A"', 10),
             ('"G"', 16), ('""', 10), ('" 12"', 10), ('"2"', 2), ('"-"', 10), ('"7FFFFFFF"', 16)):
    pas.append(('i', 'IU.Value_Of (%s, %d)' % (s, b)))
pas += [('i', 'IU.Value_Of ("42")'), ('i', 'IU.Value_Of (IU.Image_Of (-1234, 5), 5)'), ('i', 'CU.Min (3, 9)'), ('x', 'CU.Image_Of (9, 2)'),
        ('i', 'CU.Value_Of ("12")'), ('x', 'CU.Image_Of (-10, 3)')]
P.append(('U02', ['Integer_Utilities'], 'Integer_Utilities', '''	type COURT is range -10 .. 10;
	package IU is new Integer_Utilities (Number => INTEGER);
	package CU is new Integer_Utilities (Number => COURT);
	VIDE : IU.Numbers (1 .. 0);''', ['IU.Lexical_Error', 'CU.Lexical_Error'], pas))

# ------------------------------------------------------------------ U03 String_Utilities
SU = 'String_Utilities'
pas = [('p', 'S := "hello World 42"'), ('p', 'SU.Make_Uppercase (S)'), ('x', 'S'), ('p', 'SU.Make_Lowercase (S)'), ('x', 'S'),
       ('p', 'SU.Capitalize (S)'), ('x', 'S'), ('p', 'SU.Uncapitalize (S)'), ('x', 'S'),
       ('p', "SU.Replace ('l', 'L', S)"), ('x', 'S'), ('p', "SU.Replace ('o', '0', S, FALSE)"), ('x', 'S'),
       ('p', "SU.Replace ('H', 'j', S, FALSE)"), ('x', 'S'), ('p', "SU.Replace ('H', 'k', S)"), ('x', 'S')]
for s in ('"Mixed Case 9"', '""', '"x"', '"ALL UP"'):
    for f in ('Uppercase', 'Lowercase', 'Capitalized', 'Uncapitalized'): pas.append(('x', 'SU.%s (%s)' % (f, s)))
pas += [('x', "SU.Replaced ('a', 'b', \"banana\")"), ('x', "SU.Replaced ('A', '*', \"banana\", FALSE)"), ('x', "SU.Replaced ('A', '*', \"banana\")")]
for s in ('""', '"abc"', '"ABC"', '"123"', '"a1B2"', '"a b"', '"!?"', 'CTL'):
    for f in ('Is_Null', 'Is_Control', 'Is_Graphic', 'Is_Uppercase', 'Is_Lowercase', 'Is_Digit', 'Is_Alphabetic', 'Is_Alphanumeric', 'Is_Special'):
        pas.append(('b', 'SU.%s (%s)' % (f, s)))
for s, wd in (('"abc"', 9), ('"abcd"', 9), ('"abc"', 3), ('"abc"', 4), ('"abcdef"', 3), ('""', 4)):
    for f in ('Centered', 'Left_Justified', 'Right_Justified'): pas.append(('x', "SU.%s (%s, %d, '.')" % (f, s, wd)))
for s in ('"  a b  "', '"aXbxA"', '"xxxx"', '""'):
    pas.append(('x', "SU.Stripped (' ', %s)" % s)); pas.append(('x', "SU.Stripped ('x', %s, FALSE)" % s))
    pas.append(('x', "SU.Stripped_Leading (' ', %s)" % s)); pas.append(('x', "SU.Stripped_Trailing (' ', %s)" % s))
    pas.append(('x', "SU.Stripped_Leading ('X', %s, FALSE)" % s)); pas.append(('x', "SU.Stripped_Trailing ('X', %s, FALSE)" % s))
pas += [('i', "SU.Number_Of ('a', \"bAnana\")"), ('i', "SU.Number_Of ('a', \"bAnana\", FALSE)"), ('i', "SU.Number_Of ('z', \"\")"),
        ('i', 'SU.Number_Of ("an", "banana")'), ('i', 'SU.Number_Of ("AN", "banana", FALSE)'), ('i', 'SU.Number_Of ("aa", "aaaa")'),
        ('i', 'SU.Number_Of ("", "abc")'), ('i', 'SU.Number_Of ("abcd", "abc")'), ('i', 'SU.Number_Of ("abc", "abc")'),
        ('i', "SU.Location_Of ('n', \"banana\")"), ('i', "SU.Location_Of ('n', \"banana\", TRUE, FALSE)"),
        ('i', "SU.Location_Of ('N', \"banana\", FALSE, FALSE)"), ('i', "SU.Location_Of ('N', \"banana\")"),
        ('i', "SU.Location_Of ('z', \"banana\")"), ('i', "SU.Location_Of ('a', \"\")"), ('i', "SU.Location_Of ('c', S (3 .. 9))")]
for a, b in (('"abc"', '"abc"'), ('"abc"', '"ABC"'), ('"abc"', '"abd"'), ('"ab"', '"abc"'), ('"b"', '"abc"'), ('""', '""'), ('""', '"a"'), ('"Zeta"', '"alpha"')):
    for f in ('Is_Equal', 'Is_Less_Than', 'Is_Greater_Than'):
        pas.append(('b', 'SU.%s (%s, %s)' % (f, a, b))); pas.append(('b', 'SU.%s (%s, %s, FALSE)' % (f, a, b)))
P.append(('U03', [SU], SU, '''	package SU renames String_Utilities;
	S : STRING (1 .. 14) := (others => ' ');
	CTL : constant STRING := ASCII.BEL & ASCII.LF;''', ['SU.Lexical_Error'], pas))

# ------------------------------------------------------------------ U04, U05 List_Utilities_*, List_Search
def listes(nom, forme, double):
    lp = 'List_%s_Unbounded_Managed' % forme; lu = 'List_Utilities_%s' % forme
    decl = """	package L is new %s (Item => INTEGER);
	package U is new %s (
		Item => INTEGER,
		List => L.List,
		Clear => L.Clear,
		Construct => L.Construct,
		Swap_Tail => L.Swap_Tail,
		Is_Null => L.Is_Null,
		Tail_Of => L.Tail_Of%s);
	package S is new List_Search (
		Item => INTEGER,
		List => L.List,
		"=" => "=",
		Is_Null => L.Is_Null,
		Head_Of => L.Head_Of,
		Tail_Of => L.Tail_Of);
	A, B, C : L.List;
	function VL (X : in L.List) return INTEGER is
		P : L.List := X;
		N : INTEGER := 0;
	begin
		for K in 1 .. 9 loop
			exit when L.Is_Null (P);
			N := N * 10 + L.Head_Of (P);
			P := L.Tail_Of (P);
		end loop;
		return N;
	end VL;""" % (lp, lu, ',\n\t\tPredecessor_Of => L.Predecessor_Of' if double else '')
    pas = [('p', 'U.Construct (U.Items\'(1, 2, 3, 4), A)'), ('i', 'VL (A)'), ('i', 'L.Length_Of (A)'), ('i', 'VL (U.Foot_Of (A))'),
           ('i', 'S.Position_Of (3, A)'), ('i', 'S.Position_Of (9, A)'), ('i', 'VL (S.Location_Of (THE_ITEM => 4, IN_THE_LIST => A))'),
           ('i', 'VL (S.Location_Of (THE_POSITION => 5, IN_THE_LIST => A))'), ('i', 'VL (S.Location_Of (THE_ITEM => 7, IN_THE_LIST => A))'),
           ('p', 'U.Insert (9, A, 2)'), ('i', 'VL (A)'), ('p', 'U.Insert (8, A)'), ('i', 'VL (A)'),
           ('p', 'U.Remove_Item (A, 3)'), ('i', 'VL (A)'), ('p', 'U.Remove_Item (A, 1)'), ('i', 'VL (A)'), ('p', 'U.Remove_Item (A, 9)'), ('i', 'VL (A)'),
           ('p', 'U.Split (A, 3, B)'), ('i', 'VL (A)'), ('i', 'VL (B)'),
           ('p', 'U.Construct (U.Items\'(5, 6), C)'), ('p', 'U.Construct (C, A)'), ('i', 'VL (A)'),
           ('p', 'U.Insert (B, A, 1)'), ('i', 'VL (A)'), ('i', 'L.Length_Of (A)'),
           ('p', 'B := L.Null_List'), ('p', 'U.Construct (U.Items\'(1 => 7), B)'), ('p', 'U.Insert (B, A)'), ('i', 'VL (A)'),
           ('p', 'U.Insert (0, A, 20)'), ('p', 'U.Split (A, 20, B)'), ('i', 'VL (U.Foot_Of (L.Null_List))'),
           ('i', 'S.Position_Of (7, A)'), ('i', 'S.Position_Of (1, L.Null_List)'), ('i', 'VL (S.Location_Of (THE_POSITION => 1, IN_THE_LIST => L.Null_List))')]
    if double:
        pas += [('p', 'B := L.Tail_Of (L.Tail_Of (A))'), ('b', 'U.Is_Head (B)'), ('b', 'U.Is_Head (A)'), ('i', 'VL (U.Head_Of (B))'),
                ('i', 'VL (U.Head_Of (L.Null_List))'), ('b', 'U.Is_Head (L.Null_List)')]
    return (nom, [lp, lu, 'List_Search'], '%s List_Search %s' % (lu, lp), decl, ['U.Position_Error', 'S.Position_Error', 'S.Item_Not_Found', 'L.List_Is_Null', 'L.Overflow'] + (['L.Not_At_Head'] if double else []), pas)
P.append(listes('U04', 'Single', False)); P.append(listes('U05', 'Double', True))

# ------------------------------------------------------------------ U06 arbres binaires
decl = """	package T is new Tree_Binary_Double_Unbounded_Managed (Item => INTEGER);
	package US is new Tree_Utilities_Binary_Single (
		Tree => T.Tree,
		Child => T.Child,
		Left_Child => T.Left,
		Right_Child => T.Right,
		Is_Null => T.Is_Null,
		Child_Of => T.Child_Of);
	package UD is new Tree_Utilities_Binary_Double (
		Tree => T.Tree,
		Child => T.Child,
		Null_Tree => T.Null_Tree,
		Left_Child => T.Left,
		Right_Child => T.Right,
		Is_Null => T.Is_Null,
		Child_Of => T.Child_Of,
		Parent_Of => T.Parent_Of);
	package S is new Tree_Search_Binary (
		Tree => T.Tree,
		Child => T.Child,
		Left_Child => T.Left,
		Right_Child => T.Right,
		Is_Null => T.Is_Null,
		Child_Of => T.Child_Of);
	A, B, G, D : T.Tree;
	TRACE, VUS : INTEGER := 0;
	procedure VOIR (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		Continue := TRUE;
	end VOIR;
	procedure VOIR_TROIS (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		VUS := VUS + 1;
		Continue := VUS < 3;
	end VOIR_TROIS;
	procedure PREFIXE is new S.Traverse_Pre_Order (VOIR);
	procedure INFIXE is new S.Traverse_In_Order (VOIR);
	procedure POSTFIXE is new S.Traverse_Post_Order (VOIR);
	procedure PREFIXE_3 is new S.Traverse_Pre_Order (VOIR_TROIS);
	procedure INFIXE_3 is new S.Traverse_In_Order (VOIR_TROIS);
	procedure POSTFIXE_3 is new S.Traverse_Post_Order (VOIR_TROIS);
	function PARCOURS (K : in INTEGER; X : in T.Tree) return INTEGER is
	begin
		TRACE := 0;
		VUS := 0;
		case K is
			when 1 => PREFIXE (X);
			when 2 => INFIXE (X);
			when 3 => POSTFIXE (X);
			when 4 => PREFIXE_3 (X);
			when 5 => INFIXE_3 (X);
			when others => POSTFIXE_3 (X);
		end case;
		return TRACE;
	end PARCOURS;"""
#        4
#      2   6
#     1 3 5 7
pas = [('p', 'T.Construct (1, G, T.Left)'), ('p', 'T.Construct (3, D, T.Left)'), ('p', 'T.Construct (2, A, T.Left)'),
       ('p', 'T.Swap_Child (T.Left, A, G)'), ('p', 'T.Swap_Child (T.Right, A, D)'),
       ('p', 'T.Construct (5, G, T.Left)'), ('p', 'T.Construct (7, D, T.Left)'), ('p', 'T.Construct (6, B, T.Left)'),
       ('p', 'T.Swap_Child (T.Left, B, G)'), ('p', 'T.Swap_Child (T.Right, B, D)'),
       ('p', 'T.Construct (4, A, T.Left)'), ('p', 'T.Swap_Child (T.Right, A, B)')]
pas += [('i', 'PARCOURS (%d, A)' % k) for k in range(1, 7)]
pas += [('i', 'PARCOURS (%d, T.Child_Of (A, T.Right))' % k) for k in (1, 2, 3)] + [('i', 'PARCOURS (%d, T.Null_Tree)' % k) for k in (1, 2, 3)]
pas += [('p', 'G := T.Child_Of (A, T.Left)'), ('p', 'D := T.Child_Of (G, T.Right)'),
        ('b', 'US.Is_Leaf (A)'), ('b', 'US.Is_Leaf (G)'), ('b', 'US.Is_Leaf (D)'), ('b', 'US.Is_Leaf (T.Null_Tree)'),
        ('b', 'UD.Is_Leaf (D)'), ('b', 'UD.Is_Root (A)'), ('b', 'UD.Is_Root (D)'), ('b', 'UD.Is_Root (T.Null_Tree)'),
        ('i', 'T.Item_Of (UD.Root_Of (D))'), ('i', 'T.Item_Of (UD.Root_Of (A))'), ('b', 'T.Is_Null (UD.Root_Of (T.Null_Tree))'),
        ('i', "T.Child'POS (UD.Child_Name_Of (D))"), ('i', "T.Child'POS (UD.Child_Name_Of (G))"), ('i', "T.Child'POS (UD.Child_Name_Of (A))"),
        ('i', 'T.Item_Of (UD.Left_Sibling_Of (D))'), ('i', 'T.Item_Of (UD.Right_Sibling_Of (G))'),
        ('b', 'T.Is_Null (UD.Right_Sibling_Of (D))'), ('b', 'T.Is_Null (UD.Left_Sibling_Of (G))'),
        ('b', 'T.Is_Null (UD.Left_Sibling_Of (A))'), ('b', 'T.Is_Null (UD.Right_Sibling_Of (T.Null_Tree))')]
P.append(('U06', ['Tree_Binary_Double_Unbounded_Managed', 'Tree_Utilities_Binary_Single', 'Tree_Utilities_Binary_Double', 'Tree_Search_Binary'],
          'Tree_Utilities_Binary_Single Tree_Utilities_Binary_Double Tree_Search_Binary', decl,
          ['UD.Tree_Is_Root', 'T.Tree_Is_Null', 'T.Not_At_Root', 'T.Overflow'], pas))

# ------------------------------------------------------------------ U07 arbres arbitraires
decl = """	package T is new Tree_Arbitrary_Double_Unbounded_Managed (
		Item => INTEGER,
		Expected_Number_Of_Children => 3);
	package US is new Tree_Utilities_Arbitrary_Single (
		Tree => T.Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of);
	package UD is new Tree_Utilities_Arbitrary_Double (
		Tree => T.Tree,
		Null_Tree => T.Null_Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of,
		Parent_Of => T.Parent_Of);
	package S is new Tree_Search_Arbitrary (
		Tree => T.Tree,
		Is_Null => T.Is_Null,
		Number_Of_Children_In => T.Number_Of_Children_In,
		Child_Of => T.Child_Of);
	A, B, G, D : T.Tree;
	TRACE, VUS : INTEGER := 0;
	procedure VOIR (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		Continue := TRUE;
	end VOIR;
	procedure VOIR_TROIS (The_Tree : in T.Tree; Continue : out BOOLEAN) is
	begin
		TRACE := TRACE * 10 + T.Item_Of (The_Tree);
		VUS := VUS + 1;
		Continue := VUS < 3;
	end VOIR_TROIS;
	procedure PREFIXE is new S.Traverse_Pre_Order (VOIR);
	procedure POSTFIXE is new S.Traverse_Post_Order (VOIR);
	procedure PREFIXE_3 is new S.Traverse_Pre_Order (VOIR_TROIS);
	procedure POSTFIXE_3 is new S.Traverse_Post_Order (VOIR_TROIS);
	function PARCOURS (K : in INTEGER; X : in T.Tree) return INTEGER is
	begin
		TRACE := 0;
		VUS := 0;
		case K is
			when 1 => PREFIXE (X);
			when 2 => POSTFIXE (X);
			when 3 => PREFIXE_3 (X);
			when others => POSTFIXE_3 (X);
		end case;
		return TRACE;
	end PARCOURS;"""
#  1 a trois fils 2, 3, 4 ; 2 a deux fils 5, 6 ; 4 a un fils 7
pas = [('p', 'T.Construct (5, G, 0, 0)'), ('p', 'T.Construct (6, D, 0, 0)'), ('p', 'T.Construct (2, A, 2, 0)'),
       ('p', 'T.Swap_Child (1, A, G)'), ('p', 'T.Swap_Child (2, A, D)'),
       ('p', 'T.Construct (7, B, 0, 0)'), ('p', 'T.Construct (4, B, 1, 1)'), ('p', 'T.Construct (3, G, 0, 0)'),
       ('p', 'T.Construct (1, A, 3, 1)'), ('p', 'T.Swap_Child (2, A, G)'), ('p', 'T.Swap_Child (3, A, B)')]
pas += [('i', 'PARCOURS (%d, A)' % k) for k in range(1, 5)]
pas += [('i', 'PARCOURS (%d, T.Child_Of (A, 1))' % k) for k in (1, 2)] + [('i', 'PARCOURS (%d, T.Null_Tree)' % k) for k in (1, 2)]
pas += [('p', 'G := T.Child_Of (A, 1)'), ('p', 'D := T.Child_Of (A, 3)'), ('p', 'B := T.Child_Of (A, 2)'),
        ('b', 'US.Is_Leaf (A)'), ('b', 'US.Is_Leaf (G)'), ('b', 'US.Is_Leaf (B)'), ('b', 'US.Is_Leaf (T.Null_Tree)'),
        ('b', 'UD.Is_Leaf (B)'), ('b', 'UD.Is_Root (A)'), ('b', 'UD.Is_Root (D)'), ('b', 'UD.Is_Root (T.Null_Tree)'),
        ('i', 'T.Item_Of (UD.Root_Of (T.Child_Of (D, 1)))'), ('i', 'T.Item_Of (UD.Root_Of (A))'), ('b', 'T.Is_Null (UD.Root_Of (T.Null_Tree))'),
        ('i', 'UD.Child_Name_Of (G)'), ('i', 'UD.Child_Name_Of (B)'), ('i', 'UD.Child_Name_Of (D)'), ('i', 'UD.Child_Name_Of (A)'),
        ('i', 'UD.Number_Of_Siblings_Of (B)'), ('i', 'UD.Number_Of_Siblings_Of (T.Child_Of (D, 1))'), ('i', 'UD.Number_Of_Siblings_Of (A)'),
        ('i', 'T.Item_Of (UD.Left_Sibling_Of (B))'), ('i', 'T.Item_Of (UD.Right_Sibling_Of (B))'),
        ('b', 'T.Is_Null (UD.Left_Sibling_Of (G))'), ('b', 'T.Is_Null (UD.Right_Sibling_Of (D))'),
        ('i', 'T.Item_Of (UD.Leftmost_Sibling_Of (D))'), ('i', 'T.Item_Of (UD.Rightmost_Sibling_Of (G))'),
        ('i', 'T.Item_Of (UD.Leftmost_Sibling_Of (G))'), ('b', 'T.Is_Null (UD.Left_Sibling_Of (A))'),
        ('b', 'T.Is_Null (UD.Rightmost_Sibling_Of (A))'), ('b', 'T.Is_Null (UD.Right_Sibling_Of (T.Null_Tree))')]
P.append(('U07', ['Tree_Arbitrary_Double_Unbounded_Managed', 'Tree_Utilities_Arbitrary_Single', 'Tree_Utilities_Arbitrary_Double', 'Tree_Search_Arbitrary'],
          'Tree_Utilities_Arbitrary_Single Tree_Utilities_Arbitrary_Double Tree_Search_Arbitrary', decl,
          ['UD.Tree_Is_Root', 'T.Tree_Is_Null', 'T.Not_At_Root', 'T.Child_Error', 'T.Tree_Is_Not_Null', 'T.Overflow'], pas))

# ------------------------------------------------------------------ U08, U09 nombres reels
def reels(nom, gen, typ, mille):
    decl = """	%s
	package R is new %s (Number => REEL);
	VIDE : R.Numbers (1 .. 0);
	function MILLE (X : in REEL) return INTEGER is					-- la valeur, en milliemes
	begin
		return INTEGER (X * %s);
	end MILLE;""" % (typ, gen, mille)
    pas = []
    for x in ('3.75', '-3.75', '0.0', '2.0', '-2.0', '0.25', '-0.25', '99.5'):
        pas += [('i', 'R.Integer_Part (%s)' % x), ('i', 'MILLE (R.Real_Part (%s))' % x), ('i', 'R.Floor (%s)' % x), ('i', 'R.Ceiling (%s)' % x),
                ('b', 'R.Is_Positive (%s)' % x), ('b', 'R.Is_Natural (%s)' % x), ('b', 'R.Is_Negative (%s)' % x), ('b', 'R.Is_Zero (%s)' % x)]
    pas += [('i', 'MILLE (R.Min (1.5, -2.5))'), ('i', 'MILLE (R.Max (1.5, -2.5))'), ('i', "MILLE (R.Min (R.Numbers'(4.5, 2.25, 9.0, -1.5)))"),
            ('i', "MILLE (R.Max (R.Numbers'(4.5, 2.25, 9.0, -1.5)))"), ('i', 'MILLE (R.Max (VIDE))'),
            ('b', 'R.Is_Equal (1.5, 1.5)'), ('b', 'R.Is_Equal (1.5, 1.75)'), ('b', 'R.Is_Equal (0.0, -0.0)')]
    for x, b in (('0.0', 10), ('1.5', 10), ('-1.5', 10), ('3.75', 10), ('255.5', 16), ('0.625', 2), ('-8.125', 8), ('12.0', 10), ('100.25', 10)):
        pas.append(('x', 'R.Image_Of (%s, %d)' % (x, b)))
    pas.append(('x', 'R.Image_Of (2.5)'))
    for s, b in (('"1.5"', 10), ('"-1.5"', 10), ('"+3.75"', 10), ('"FF.8"', 16), ('"0.101"', 2), ('"12"', 10), ('"12."', 10), ('".5"', 10),
                 ('"1.5.2"', 10), ('"1.G"', 16), ('""', 10), ('"abc"', 10), ('"10.4"', 8)):
        pas.append(('i', 'MILLE (R.Value_Of (%s, %d))' % (s, b)))
    pas += [('i', 'MILLE (R.Value_Of ("7.125"))'), ('i', 'MILLE (R.Value_Of (R.Image_Of (-6.5, 2), 2))'), ('i', 'MILLE (R.Value_Of (R.Image_Of (41.75)))')]
    return (nom, [gen], gen, decl, ['R.Lexical_Error'], pas)
P.append(reels('U08', 'Floating_Point_Utilities', 'type REEL is digits 12;', '1000.0'))
P.append(reels('U09', 'Fixed_Point_Utilities', 'type REEL is delta 0.001 range -100000.0 .. 100000.0;', '1000'))

# ------------------------------------------------------------------ U10 Calendar_Utilities (sans l'horloge)
decl = """	package K renames Calendar_Utilities;
	H : K.Time := (1987, 2, 27, 13, 21, 6, 300);
	M : K.Time := (2000, 12, 31, 0, 0, 0, 0);
	V : K.Interval := (3, 4, 5, 6, 7);
	W : K.Interval;
	function ENTIER (X : in K.Time) return INTEGER is
	begin
		return (INTEGER (X.The_Month) * 100 + INTEGER (X.The_Day)) * 10000 + INTEGER (X.The_Hour) * 100 + INTEGER (X.The_Minute);
	end ENTIER;
	function ENTIER (X : in K.Interval) return INTEGER is
	begin
		return ((X.Elapsed_Days * 100 + INTEGER (X.Elapsed_Hours)) * 100 + INTEGER (X.Elapsed_Minutes)) * 100 + INTEGER (X.Elapsed_Seconds);
	end ENTIER;"""
pas = []
for y in (1900, 1987, 1988, 2000, 2099): pas += [('b', 'K.Is_Leap_Year (%d)' % y), ('i', 'K.Days_In (%d)' % y), ('i', 'K.Days_In (2, %d)' % y)]
pas += [('i', 'K.Days_In (%d, 1987)' % m) for m in (1, 4, 9, 12)]
pas += [("i", "K.Month_Name'POS (K.Month_Of (K.Month'(%d)))" % m) for m in (1, 7, 12)] + [('i', 'K.Month_Of (K.%s)' % n) for n in ('January', 'August', 'December')]
pas += [("i", "K.Day_Name'POS (K.Day_Of (%d, %d))" % (y, d)) for y, d in ((1987, 1), (1987, 58), (1988, 366), (2000, 60), (1901, 1), (1987, 366))]
pas += [('i', 'K.Day_Of (H)'), ('i', 'K.Day_Of (M)'), ('i', 'ENTIER (K.Time_Of (1987, 58))'), ('i', 'ENTIER (K.Time_Of (1988, 366))'),
        ('i', 'ENTIER (K.Time_Of (1988, 60))'), ('i', 'ENTIER (K.Time_Of (1987, 366))'),
        ("i", "K.Period'POS (K.Period_Of (H))"), ("i", "K.Period'POS (K.Period_Of (M))"),
        ('x', 'K.Time_Image_Of (H)'), ('x', 'K.Time_Image_Of (H, K.Military)'), ('x', 'K.Time_Image_Of (M)'), ('x', 'K.Time_Image_Of (M, K.Military)'),
        ('x', 'K.Date_Image_Of (H)'), ('x', 'K.Date_Image_Of (H, K.Month_Day_Year)'), ('x', 'K.Date_Image_Of (M)'), ('x', 'K.Date_Image_Of (M, K.Month_Day_Year)'),
        ('i', 'ENTIER (K.Time_Of (K.Time_Of (H)))'), ('i', 'INTEGER (K.Time_Of (K.Time_Of (H)).The_Year)'), ('i', 'INTEGER (K.Time_Of (K.Time_Of (H)).The_Second)'),
        ('i', 'ENTIER (K.Time_Of (K.Time_Of (M)))'),
        ('i', 'ENTIER (K.Value_Of (K.Date_Image_Of (H), K.Time_Image_Of (H)))'),
        ('i', 'ENTIER (K.Value_Of (K.Date_Image_Of (H, K.Month_Day_Year), K.Time_Image_Of (H, K.Military), K.Month_Day_Year, K.Military))'),
        ('i', 'ENTIER (K.Value_Of ("MARCH 5, 1990", "09:08:07:60 AM"))'), ('i', 'ENTIER (K.Value_Of ("03/05/90", "21:08:07:60", K.Month_Day_Year, K.Military))'),
        ('i', 'ENTIER (K.Value_Of ("SMARCH 5, 1990", "09:08:07:60 AM"))'), ('i', 'ENTIER (K.Value_Of ("MARCH 5, 1990", "25:08:07:60 AM"))'),
        ('i', 'ENTIER (K.Value_Of ("", ""))'),
        ('i', 'INTEGER (K.Duration_Of (V))'), ('i', 'ENTIER (K.Interval_Of (273906.5))'), ('i', 'INTEGER (K.Interval_Of (273906.5).Elapsed_Milliseconds)'),
        ('i', 'ENTIER (K.Interval_Of (0.0))'), ('i', 'ENTIER (K.Interval_Of (86399.0))'), ('i', 'ENTIER (K.Interval_Of (K.Duration_Of (V)))'),
        ('x', 'K.Image_Of (V)'), ('x', 'K.Image_Of (K.Interval_Of (59.25))'), ('i', 'ENTIER (K.Value_Of (K.Image_Of (V)))'),
        ('i', 'ENTIER (K.Value_Of ("12:01:02:03:004"))'), ('i', 'ENTIER (K.Value_Of ("x"))'), ('i', 'ENTIER (K.Value_Of (""))')]
P.append(('U10', ['Calendar_Utilities'], 'Calendar_Utilities', decl, ['K.Lexical_Error'], pas))

# ------------------------------------------------------------------ U11 les quatre recherches de motif
decl = """	package PS is new Pattern_Match_Simple (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PK is new Pattern_Match_Knuth_Morris_Pratt (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PB is new Pattern_Match_Boyer_Moore (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		"=" => "=");
	package PR is new Pattern_Match_Regular_Expression (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Any_Item => '?',
		Escape_Item => '%',
		Not_Item => '~',
		Closure_Item => '*',
		Start_Class => '[',
		Stop_Class => ']',
		Is_Equal => "=");
	TEXTE : constant STRING := "the quick brown fox jumps over the lazy dog";
	COURT : constant STRING (5 .. 12) := "abcabcab";"""
pas = []
for m, t in (('"quick"', 'TEXTE'), ('"the"', 'TEXTE'), ('"dog"', 'TEXTE'), ('"lazy dog"', 'TEXTE'), ('"cat"', 'TEXTE'), ('"x"', 'TEXTE'), ('"o"', 'TEXTE'),
             ('"the lazy"', 'TEXTE'), ('TEXTE', 'TEXTE'), ('"dogs"', 'TEXTE'), ('"cab"', 'COURT'), ('"abcab"', 'COURT'), ('"bca"', 'COURT'), ('"ba"', 'COURT'),
             ('"abcabcab"', 'COURT'), ('"abcabcabc"', 'COURT'), ('"b"', 'COURT (6 .. 6)'), ('"a"', 'COURT (6 .. 6)'), ('"ab"', '"ab"'), ('"ab"', '"a"')):
    for pk in ('PS', 'PK', 'PB'): pas.append(('i', '%s.Location_Of (%s, %s)' % (pk, m, t)))
for m, t in (('"quick"', 'TEXTE'), ('"q??ck"', 'TEXTE'), ('"b?own"', 'TEXTE'), ('"jum*ps"', 'TEXTE'), ('"o*v"', 'TEXTE'), ('"[xyz]y"', 'TEXTE'),
             ('"[qf]o"', 'TEXTE'), ('"[~t]he"', 'TEXTE'), ('"~the"', 'TEXTE'), ('"la[xyz]*zy"', 'TEXTE'), ('"z%?"', 'TEXTE'), ('"a%*b"', '"xa*by"'),
             ('"a*b"', '"xaaaby"'), ('"a*b"', '"xby"'), ('"[ab]*c"', 'COURT'), ('"c?b"', 'COURT'), ('"cat"', 'TEXTE'), ('"[ab"', 'COURT'),
             ('"*a"', 'COURT'), ('"a]"', 'COURT'), ('"%"', 'COURT'), ('"a~"', 'COURT'), ('"??"', '"a"'), ('"?"', 'COURT (7 .. 7)')):
    pas.append(('i', 'PR.Location_Of (%s, %s)' % (m, t)))
P.append(('U11', ['Pattern_Match_Simple', 'Pattern_Match_Knuth_Morris_Pratt', 'Pattern_Match_Boyer_Moore', 'Pattern_Match_Regular_Expression'],
          'Pattern_Match_Simple Pattern_Match_Knuth_Morris_Pratt Pattern_Match_Boyer_Moore Pattern_Match_Regular_Expression', decl,
          ['PS.Pattern_Not_Found', 'PK.Pattern_Not_Found', 'PB.Pattern_Not_Found', 'PR.Pattern_Not_Found', 'PR.Illegal_Pattern'], pas))

# ------------------------------------------------------------------ U12 les cinq filtres
decl = """	SORTIE : STRING (1 .. 60) := (others => ' ');
	LONG : NATURAL := 0;
	SOURCE : constant STRING := "ab/c//#d/#$";
	POS : POSITIVE := 1;
	X : CHARACTER := ' ';
	procedure POSER (The_Item : in CHARACTER) is
	begin
		LONG := LONG + 1;
		SORTIE (LONG) := The_Item;
	end POSER;
	procedure POSER_TOUT (The_Items : in STRING) is
	begin
		for K in The_Items'RANGE loop
			POSER (The_Items (K));
		end loop;
	end POSER_TOUT;
	procedure LIGNE is begin POSER ('/'); end LIGNE;
	procedure PAGE is begin POSER ('#'); end PAGE;
	procedure FIN is begin POSER ('$'); end FIN;
	function MAJUSCULE (The_Item : in CHARACTER) return CHARACTER is
	begin
		if The_Item in 'a' .. 'z' then
			return CHARACTER'VAL (CHARACTER'POS (The_Item) - 32);
		end if;
		return The_Item;
	end MAJUSCULE;
	function PREMIER (The_Items : in STRING) return CHARACTER is
	begin
		return The_Items (The_Items'FIRST);
	end PREMIER;
	function TRIPLE (The_Item : in CHARACTER) return STRING is
	begin
		if The_Item = ' ' then
			return "";
		end if;
		return (1 .. 3 => The_Item);
	end TRIPLE;
	procedure LIRE (The_Item : out CHARACTER) is
	begin
		The_Item := SOURCE (POS);
		POS := POS + 1;
	end LIRE;
	procedure SAUTER is begin POS := POS + 1; end SAUTER;
	function FIN_LIGNE return BOOLEAN is begin return SOURCE (POS) = '/'; end FIN_LIGNE;
	function FIN_PAGE return BOOLEAN is begin return SOURCE (POS) = '#'; end FIN_PAGE;
	function FIN_FICHIER return BOOLEAN is begin return SOURCE (POS) = '$'; end FIN_FICHIER;
	package FT is new Translate_Filter (
		Item => CHARACTER,
		Put => POSER,
		Filter => MAJUSCULE);
	package FE is new Expand_Filter (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Put => POSER_TOUT,
		Filter => TRIPLE);
	package FC is new Compress_Filter (
		Item => CHARACTER,
		Index => POSITIVE,
		Items => STRING,
		Put => POSER,
		Filter => PREMIER);
	package FO is new Output_Filter (
		Item => CHARACTER,
		Line_Terminator => '!',
		Page_Terminator => '@',
		File_Terminator => '&',
		Put => POSER,
		New_Line => LIGNE,
		New_Page => PAGE,
		End_File => FIN);
	package FI is new Input_Filter (
		Item => CHARACTER,
		Line_Terminator => '!',
		Page_Terminator => '@',
		File_Terminator => '&',
		Get => LIRE,
		Skip_Line => SAUTER,
		Skip_Page => SAUTER,
		Is_End_Of_Line => FIN_LIGNE,
		Is_End_Of_Page => FIN_PAGE,
		Is_End_Of_File => FIN_FICHIER);"""
pas = [('p', "FT.Translate ('a')"), ('p', "FT.Translate ('Z')"), ('p', "FT.Translate ('7')"), ('x', 'SORTIE (1 .. LONG)'),
       ('p', 'LONG := 0'), ('p', "FE.Expand ('x')"), ('p', "FE.Expand (' ')"), ('p', "FE.Expand ('y')"), ('x', 'SORTIE (1 .. LONG)'),
       ('p', 'LONG := 0'), ('p', 'FC.Compress ("hello")'), ('p', 'FC.Compress ("w")'), ('p', 'FC.Compress (SOURCE (3 .. 5))'), ('x', 'SORTIE (1 .. LONG)'),
       ('p', 'FC.Compress ("")'), ('x', 'SORTIE (1 .. LONG)'),
       ('p', 'LONG := 0')]
for c in "ab!c!!@d!@&": pas.append(('p', "FO.Output ('%s')" % c))
pas.append(('x', 'SORTIE (1 .. LONG)'))
for k in range(13): pas += [('p', 'FI.Input (X)'), ('c', 'X')]
pas += [('p', 'POS := 1'), ('p', 'FI.Clear'), ('p', 'FI.Input (X)'), ('c', 'X'), ('p', 'FI.Input (X)'), ('c', 'X'), ('p', 'FI.Input (X)'), ('c', 'X')]
P.append(('U12', ['Translate_Filter', 'Expand_Filter', 'Compress_Filter', 'Output_Filter', 'Input_Filter'],
          'Translate_Filter Expand_Filter Compress_Filter Output_Filter Input_Filter', decl, [], pas))

# ------------------------------------------------------------------ U13 les deux tris sur fichiers
decl = """	type SUITE is array (POSITIVE range <>) of INTEGER;
	type FICHIER is
		record
			T : SUITE (1 .. 24) := (others => 0);
			LONG, POS : NATURAL := 0;
		end record;
	F, T1, T2 : FICHIER;
	N : INTEGER := 0;
	procedure OUVRIR_LECTURE (The_File : in out FICHIER) is
	begin
		The_File.POS := 0;
	end OUVRIR_LECTURE;
	procedure OUVRIR_ECRITURE (The_File : in out FICHIER) is
	begin
		The_File.LONG := 0;
		The_File.POS := 0;
	end OUVRIR_ECRITURE;
	procedure LIRE (The_File : in out FICHIER; The_Item : out INTEGER) is
	begin
		The_File.POS := The_File.POS + 1;
		The_Item := The_File.T (The_File.POS);
	end LIRE;
	procedure ECRIRE (The_File : in out FICHIER; The_Item : in INTEGER) is
	begin
		The_File.LONG := The_File.LONG + 1;
		The_File.T (The_File.LONG) := The_Item;
	end ECRIRE;
	procedure FERMER (The_File : in out FICHIER) is
	begin
		null;
	end FERMER;
	function SUIVANT (The_File : in FICHIER) return INTEGER is
	begin
		return The_File.T (The_File.POS + 1);
	end SUIVANT;
	function FINI (The_File : in FICHIER) return BOOLEAN is
	begin
		return The_File.POS >= The_File.LONG;
	end FINI;
	package NM is new Natural_Merge_Sort (
		Item => INTEGER,
		File => FICHIER,
		Open_For_Reading => OUVRIR_LECTURE,
		Open_For_Writing => OUVRIR_ECRITURE,
		Get => LIRE,
		Put => ECRIRE,
		Close => FERMER,
		Next_Item => SUIVANT,
		"<" => "<",
		Is_End_Of_File => FINI);
	package PP is new Polyphase_Sort (
		Number_Of_Files => 4,
		Item => INTEGER,
		File => FICHIER,
		Open_For_Reading => OUVRIR_LECTURE,
		Open_For_Writing => OUVRIR_ECRITURE,
		Get => LIRE,
		Put => ECRIRE,
		Close => FERMER,
		Next_Item => SUIVANT,
		"<" => "<",
		Is_End_Of_File => FINI);
	package OBJ is									-- un objet apres des corps : dans un paquetage
		TF : PP.Files;
	end OBJ;
	procedure CHARGER (X : in out FICHIER; S : in SUITE) is
	begin
		X.LONG := S'LENGTH;
		X.POS := 0;
		X.T (1 .. S'LENGTH) := S;
	end CHARGER;
	function VF (X : in FICHIER; DE, A : in INTEGER) return INTEGER is			-- les chiffres DE .. A
		R : INTEGER := 0;
	begin
		for K in DE .. A loop
			exit when K > X.LONG;
			R := R * 10 + X.T (K);
		end loop;
		return R;
	end VF;"""
pas = []
for d in ('(5, 3, 8, 1, 9, 2, 7, 4, 6)', '(1, 2, 3, 4, 5, 6)', '(9, 8, 7, 6, 5, 4, 3, 2, 1)', '(3, 1, 3, 1, 2, 2, 3, 1)', '(1 => 4)', '(2, 1)',
          '(5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6)'):
    pas += [('p', 'CHARGER (F, %s)' % d), ('p', 'NM.Sort (F, T1, T2)'), ('i', 'F.LONG'), ('i', 'VF (F, 1, 9)'), ('i', 'VF (F, 10, 18)')]
pas += [('p', 'F.LONG := 0'), ('p', 'NM.Sort (F, T1, T2)'), ('i', 'F.LONG')]
for d in ('(5, 3, 8, 1, 9, 2, 7, 4, 6)', '(1, 2, 3, 4, 5, 6)', '(9, 8, 7, 6, 5, 4, 3, 2, 1)', '(3, 1, 3, 1, 2, 2, 3, 1)', '(1 => 4)', '(2, 1)',
          '(5, 3, 8, 1, 9, 2, 7, 4, 6, 5, 3, 8, 1, 9, 2, 7, 4, 6)'):
    pas += [('p', 'CHARGER (F, %s)' % d), ('p', 'N := 0'), ('p', 'PP.Sort (F, OBJ.TF, N)'), ('i', 'N'), ('i', 'OBJ.TF (N).LONG'), ('i', 'VF (OBJ.TF (N), 1, 9)'), ('i', 'VF (OBJ.TF (N), 10, 18)')]
pas += [('p', 'F.LONG := 0'), ('p', 'PP.Sort (F, OBJ.TF, N)'), ('i', 'N')]
P.append(('U13', ['Natural_Merge_Sort', 'Polyphase_Sort'], 'Natural_Merge_Sort Polyphase_Sort', decl, ['NM.File_Is_Empty', 'PP.File_Is_Empty'], pas))

if __name__ == '__main__':
    dest = sys.argv[1]; os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w')
    for nom, withs, comp, decl, excs, pas in P:
        txt, n = programme(nom, withs, comp, decl, excs, pas)
        open(os.path.join(dest, nom + '.ada'), 'w').write(txt)
        liste.write('%s\t%s\tutil\tGENERE\t%d\n' % (nom, comp.replace(' ', ''), n))
    print(len(P), 'programmes')
