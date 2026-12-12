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
    'substring': 'SOUS', 'items': 'TAB', 'index': 'PETIT', 'key': 'INTEGER',
    'is_equal': '"="', 'is_less_than': '"<"', 'number_of_key_bits': '4', 'bit_of': 'BIT',
    'the_size': '8', 'maximum_children': '3', 'expected_number_of_children': '3',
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
# ---------------------------------------------------------------- seconde tranche
# genre s = expression de type SOUS (sous-chaine), ecrite par ses chiffres ; les familles de cette tranche
# sont des dictionnaires : typ (type des objets A, B, C, ou None), objets (declarations a la place de
# A, B, C), decl (declarations apres les objets), scen.
CHAINE = [
    ('b', 'I.Is_Null (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Seize (A)'), ('p', 'I.Release (A)'),
    ('p', "I.Copy (SOUS'(1, 2, 3), A)"), ('i', 'I.Length_Of (A)'), ('i', 'I.Item_Of (A, 2)'), ('s', 'I.Substring_Of (A)'),
    ('b', 'I.Is_Null (A)'), ('t', 'A'), ('c', 'A'),
    ('p', 'I.Copy (A, B)'), ('b', 'I.Is_Equal (A, B)'), ('s', 'I.Substring_Of (B)'),
    ('p', "I.Append (SOUS'(4, 5), A)"), ('s', 'I.Substring_Of (A)'), ('b', 'I.Is_Equal (A, B)'),
    ('b', 'I.Is_Less_Than (B, A)'), ('b', 'I.Is_Less_Than (A, B)'), ('b', 'I.Is_Greater_Than (A, B)'),
    ('p', "I.Prepend (SOUS'(9, 8), B)"), ('s', 'I.Substring_Of (B)'), ('i', 'I.Length_Of (B)'),
    ('b', 'I.Is_Less_Than (A, B)'), ('b', 'I.Is_Greater_Than (A, B)'),
    ('b', "I.Is_Equal (SOUS'(1, 2, 3, 4, 5), A)"), ('b', "I.Is_Equal (A, SOUS'(1, 2, 3))"),
    ('b', "I.Is_Less_Than (SOUS'(1, 2), A)"), ('b', "I.Is_Less_Than (A, SOUS'(1, 2, 4))"),
    ('b', "I.Is_Greater_Than (SOUS'(1 => 2), A)"), ('b', "I.Is_Greater_Than (A, SOUS'(1, 2, 3, 4, 5, 6))"),
    ('p', "I.Insert (SOUS'(7, 7), A, 2)"), ('s', 'I.Substring_Of (A)'),
    ('p', 'I.Delete (A, 2, 3)'), ('s', 'I.Substring_Of (A)'),
    ('p', "I.Replace (A, 4, SOUS'(6, 6))"), ('s', 'I.Substring_Of (A)'),
    ('p', 'I.Set_Item (A, 1, 0)'), ('s', 'I.Substring_Of (A)'), ('s', 'I.Substring_Of (A, 2, 4)'), ('s', 'I.Substring_Of (A, 5, 5)'),
    ('p', 'I.Copy (B, C)'), ('p', 'I.Insert (C, A, 1)'), ('s', 'I.Substring_Of (A)'), ('i', 'I.Length_Of (A)'),
    ('p', 'I.Append (B, C)'), ('s', 'I.Substring_Of (C)'), ('p', 'I.Prepend (A, C)'), ('i', 'I.Length_Of (C)'),
    ('p', 'I.Replace (B, 2, C)'), ('s', 'I.Substring_Of (B)'), ('p', 'I.Replace (B, 4, C)'),
    ('i', 'I.Item_Of (B, 9)'), ('p', 'I.Set_Item (B, 9, 1)'), ('p', 'I.Delete (B, 4, 2)'), ('p', 'I.Delete (B, 2, 9)'),
    ('p', "I.Insert (SOUS'(1, 1), B, 9)"), ('s', 'I.Substring_Of (B, 3, 9)'), ('s', 'I.Substring_Of (B)'), ('t', 'B'),
    ('p', 'I.Delete (B, 1, I.Length_Of (B))'), ('b', 'I.Is_Null (B)'), ('s', 'I.Substring_Of (B)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Null (A)'), ('b', 'I.Is_Equal (A, B)'), ('b', 'I.Is_Less_Than (A, C)'),
    ('p', "I.Append (SOUS'(3, 1), A)"), ('s', 'I.Substring_Of (A)'), ('t', 'A'),
]
LISTE = [
    ('b', 'I.Is_Null (A)'), ('i', 'I.Length_Of (A)'), ('b', 'I.Is_Equal (A, I.Null_List)'),
    ('p', 'I.Construct (3, A)'), ('p', 'I.Construct (2, A)'), ('p', 'I.Construct (1, A)'),
    ('i', 'I.Length_Of (A)'), ('i', 'I.Head_Of (A)'), ('i', 'VL (A)'), ('b', 'I.Is_Null (A)'),
    ('p', 'B := I.Tail_Of (A)'), ('i', 'VL (B)'), ('i', 'I.Length_Of (B)'), ('b', 'I.Is_Equal (A, B)'),
    ('i', 'I.Head_Of (I.Tail_Of (B))'), ('b', 'I.Is_Null (I.Tail_Of (I.Tail_Of (B)))'),
    ('i', 'I.Head_Of (I.Predecessor_Of (B))'), ('b', 'I.Is_Null (I.Predecessor_Of (A))'),
    ('p', 'I.Set_Head (B, 7)'), ('i', 'VL (A)'), ('i', 'VL (B)'),
    ('p', 'I.Construct (5, B)'), ('i', 'VL (B)'),
    ('p', 'I.Copy (A, C)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VL (C)'),
    ('p', 'I.Set_Head (C, 9)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VL (A)'), ('i', 'VL (C)'),
    ('p', 'I.Swap_Tail (A, C)'), ('i', 'VL (A)'), ('i', 'VL (C)'), ('i', 'I.Length_Of (A)'), ('i', 'I.Length_Of (C)'),
    ('p', 'I.Construct (4, C)'), ('p', 'I.Construct (6, C)'), ('p', 'I.Construct (8, C)'), ('i', 'VL (C)'),
    ('i', 'I.Head_Of (I.Null_List)'), ('p', 'B := I.Tail_Of (I.Null_List)'), ('p', 'B := I.Predecessor_Of (I.Null_List)'),
    ('p', 'B := I.Null_List'), ('p', 'I.Set_Head (B, 1)'), ('p', 'I.Swap_Tail (B, C)'), ('i', 'I.Length_Of (B)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Null (A)'), ('i', 'I.Length_Of (A)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Construct (2, A)'), ('i', 'VL (A)'), ('p', 'I.Copy (I.Null_List, A)'), ('b', 'I.Is_Null (A)'),
]
ARBRE_B = [
    ('b', 'I.Is_Null (A)'), ('b', 'I.Is_Equal (A, I.Null_Tree)'),
    ('p', 'I.Construct (1, A, I.Left)'), ('p', 'I.Construct (2, A, I.Left)'), ('p', 'I.Construct (3, B, I.Right)'),
    ('i', 'I.Item_Of (A)'), ('i', 'I.Item_Of (I.Child_Of (A, I.Left))'), ('b', 'I.Is_Null (I.Child_Of (A, I.Right))'),
    ('i', 'VA (A)'), ('i', 'VA (B)'),
    ('p', 'I.Swap_Child (I.Right, A, B)'), ('i', 'VA (A)'), ('b', 'I.Is_Null (B)'),
    ('i', 'I.Item_Of (I.Child_Of (A, I.Right))'), ('i', 'I.Item_Of (I.Parent_Of (I.Child_Of (A, I.Left)))'),
    ('b', 'I.Is_Null (I.Parent_Of (A))'),
    ('p', 'B := I.Child_Of (A, I.Left)'), ('i', 'VA (B)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Set_Item (B, 7)'), ('i', 'VA (A)'), ('p', 'I.Construct (5, B, I.Left)'), ('i', 'VA (B)'),
    ('p', 'I.Copy (A, C)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VA (C)'),
    ('p', 'I.Set_Item (C, 9)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VA (A)'), ('i', 'VA (C)'),
    ('p', 'B := I.Null_Tree'), ('p', 'I.Swap_Child (I.Left, C, B)'), ('i', 'VA (C)'), ('i', 'VA (B)'),
    ('p', 'I.Construct (4, C, I.Right)'), ('p', 'I.Construct (6, C, I.Left)'), ('p', 'I.Construct (8, C, I.Right)'), ('i', 'VA (C)'),
    ('i', 'I.Item_Of (I.Null_Tree)'), ('p', 'B := I.Child_Of (I.Null_Tree, I.Left)'), ('p', 'B := I.Parent_Of (I.Null_Tree)'),
    ('p', 'B := I.Null_Tree'), ('p', 'I.Set_Item (B, 1)'), ('p', 'I.Swap_Child (I.Left, B, C)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Null (A)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Construct (2, A, I.Right)'), ('i', 'VA (A)'), ('p', 'I.Copy (I.Null_Tree, A)'), ('b', 'I.Is_Null (A)'),
]
ARBRE_A = [
    ('b', 'I.Is_Null (A)'), ('b', 'I.Is_Equal (A, I.Null_Tree)'), ('i', 'I.Number_Of_Children_In (A)'),
    ('p', 'I.Construct (1, A, 2, 0)'), ('i', 'I.Number_Of_Children_In (A)'), ('i', 'I.Item_Of (A)'), ('i', 'VA (A)'),
    ('p', 'I.Construct (2, A, 3, 1)'), ('i', 'I.Number_Of_Children_In (A)'), ('i', 'VA (A)'),
    ('i', 'I.Item_Of (I.Child_Of (A, 1))'), ('b', 'I.Is_Null (I.Child_Of (A, 2))'), ('b', 'I.Is_Null (I.Child_Of (A, 3))'),
    ('p', 'B := I.Child_Of (A, 4)'), ('p', 'I.Construct (3, B, 1, 0)'), ('i', 'VA (B)'),
    ('p', 'I.Swap_Child (3, A, B)'), ('i', 'VA (A)'), ('b', 'I.Is_Null (B)'),
    ('i', 'I.Item_Of (I.Child_Of (A, 3))'), ('i', 'I.Item_Of (I.Parent_Of (I.Child_Of (A, 1)))'),
    ('b', 'I.Is_Null (I.Parent_Of (A))'),
    ('p', 'B := I.Child_Of (A, 1)'), ('i', 'VA (B)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Set_Item (B, 7)'), ('i', 'VA (A)'), ('p', 'I.Construct (5, B, 2, 1)'), ('i', 'VA (B)'),
    ('p', 'I.Copy (A, C)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VA (C)'),
    ('p', 'I.Set_Item (C, 9)'), ('b', 'I.Is_Equal (A, C)'), ('i', 'VA (A)'), ('i', 'VA (C)'),
    ('p', 'B := I.Null_Tree'), ('p', 'I.Swap_Child (1, C, B)'), ('i', 'VA (C)'), ('i', 'VA (B)'),
    ('p', 'I.Swap_Child (5, C, B)'), ('p', 'I.Construct (4, C, 1, 2)'), ('p', 'I.Construct (4, C, 2, 2)'),
    ('p', 'I.Construct (6, C, 1, 1)'), ('p', 'I.Construct (8, C, 3, 3)'), ('i', 'VA (C)'),
    ('i', 'I.Item_Of (I.Null_Tree)'), ('p', 'B := I.Child_Of (I.Null_Tree, 1)'), ('p', 'B := I.Parent_Of (I.Null_Tree)'),
    ('p', 'B := I.Null_Tree'), ('p', 'I.Set_Item (B, 1)'), ('p', 'I.Swap_Child (1, B, C)'),
    ('p', 'I.Clear (A)'), ('b', 'I.Is_Null (A)'), ('b', 'I.Is_Equal (A, B)'),
    ('p', 'I.Construct (2, A, 0, 0)'), ('i', 'VA (A)'), ('i', 'I.Number_Of_Children_In (A)'),
    ('p', 'I.Copy (I.Null_Tree, A)'), ('b', 'I.Is_Null (A)'),
]
TRI = [
    ('p', 'V := (5, 3, 8, 1, 9, 2, 7, 4, 6, 0)'), ('p', 'I.Sort (V)'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'I.Sort (V)'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'V := (9, 8, 7, 6, 5, 4, 3, 2, 1, 0)'), ('p', 'I.Sort (V)'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'V := (3, 1, 3, 1, 2, 2, 3, 1, 2, 3)'), ('p', 'I.Sort (V)'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'V := (7, 7, 7, 7, 7, 7, 7, 7, 7, 7)'), ('p', 'I.Sort (V)'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'V := (5, 3, 8, 1, 9, 2, 7, 4, 6, 0)'), ('p', 'I.Sort (V (2 .. 6))'), ('i', 'NT (V (0 .. 4))'), ('i', 'NT (V (5 .. 9))'),
    ('p', 'I.Sort (V (8 .. 9))'), ('i', 'NT (V (5 .. 9))'), ('p', 'I.Sort (V (0 .. 2))'), ('i', 'NT (V (0 .. 4))'),
    ('p', 'W (3) := 4'), ('p', 'I.Sort (W)'), ('i', 'NT (W)'), ('p', 'I.Sort (Z)'), ('i', 'NT (Z)'),
]
CHERCHE = [
    ('p', 'V := (1, 2, 3, 4, 5, 6, 7, 8, 9, 9)'),
    ('i', 'I.Location_Of (1, V)'), ('i', 'I.Location_Of (5, V)'), ('i', 'I.Location_Of (8, V)'), ('i', 'I.Location_Of (9, V)'),
    ('i', 'I.Location_Of (0, V)'), ('i', 'I.Location_Of (10, V)'),
    ('i', 'I.Location_Of (4, V (2 .. 6))'), ('i', 'I.Location_Of (3, V (2 .. 6))'), ('i', 'I.Location_Of (7, V (2 .. 6))'),
    ('i', 'I.Location_Of (2, V (2 .. 6))'), ('i', 'I.Location_Of (8, V (2 .. 6))'),
    ('p', 'W (3) := 4'), ('i', 'I.Location_Of (4, W)'), ('i', 'I.Location_Of (5, W)'), ('i', 'I.Location_Of (4, Z)'),
]
DECL_LISTE = '''	function VL (L : in I.List) return INTEGER is					-- les elements, tete en premier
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
DECL_ARBRE_B = '''	function VA (T : in I.Tree) return INTEGER is					-- valeur de l'arbre entier
	begin
		if I.Is_Null (T) then
			return 0;
		end if;
		return I.Item_Of (T) + 3 * VA (I.Child_Of (T, I.Left)) + 7 * VA (I.Child_Of (T, I.Right));
	end VA;'''
DECL_ARBRE_A = '''	function VA (T : in I.Tree) return INTEGER is					-- valeur de l'arbre entier
		S : INTEGER;
	begin
		if I.Is_Null (T) then
			return 0;
		end if;
		S := I.Item_Of (T);
		for K in 1 .. I.Number_Of_Children_In (T) loop
			S := S + (2 * K + 1) * VA (I.Child_Of (T, K));
		end loop;
		return S;
	end VA;'''
OBJ_TAB = 'V : TAB (0 .. 9) := (others => 0);\n\tW : TAB (3 .. 3) := (others => 0);\n\tZ : TAB (5 .. 4);'
SECONDE = {
    'string': dict(typ='String', scen=CHAINE), 'list': dict(typ='List', scen=LISTE, decl=DECL_LISTE),
    'treeb': dict(typ='Tree', scen=ARBRE_B, decl=DECL_ARBRE_B), 'treea': dict(typ='Tree', scen=ARBRE_A, decl=DECL_ARBRE_A),
    'sort': dict(typ=None, scen=TRI, objets=OBJ_TAB), 'search': dict(typ=None, scen=CHERCHE, objets=OBJ_TAB),
}
def famille(nom, formels):
    n = nom.lower(); f = ' '.join(formels).lower()
    if n.startswith('string_') and 'utilities' not in n: return 'string'
    if n.startswith('list_single_') or n.startswith('list_double_'): return 'list'
    if n.startswith('tree_binary_'): return 'treeb'
    if n.startswith('tree_arbitrary_'): return 'treea'
    if n.endswith('_sort') and 'type items is array' in f: return 'sort'
    if n.endswith('_search') and 'type items is array' in f: return 'search'
    return n.split('_')[0]

TAILLE = 5                      # discriminant The_Size des formes bornees : Overflow au sixieme element

def noms_declares(vis):
    n = set(m.group(1).lower() for m in re.finditer(r'\b(?:procedure|function|type|subtype)\s+(\w+)', vis, flags=re.I))
    for m in re.finditer(r'\btype\s+\w+\s+is\s*\(([^)]*)\)', vis, flags=re.I):
        n.update(x.strip().lower() for x in m.group(1).split(','))
    n.update(m.group(1).lower() for m in re.finditer(r'\b(\w+)\s*:\s*constant\b', vis, flags=re.I))      # Null_List, Null_Tree
    return n

def generer(src, fichier, num):
    a = B.analyser(open(os.path.join(src, fichier), errors='replace').read())
    if a is None or a['genre'] != 'package': return None
    fam = famille(a['nom'], a['formels']); sec = SECONDE.get(fam)
    if sec is None and fam not in FAMILLES: return None
    typ, scenario = (sec['typ'], sec['scen']) if sec else FAMILLES[fam]
    vis = a['corps']; mp = re.search(r'\n\s*private\b', vis, flags=re.I)
    if mp: vis = vis[:mp.start()]
    noms = noms_declares(vis)
    excs = re.findall(r'\b(\w+)\s*:\s*exception\s*;', vis, flags=re.I)
    borne = typ is not None and re.search(r'\btype\s+%s\s*\(\s*The_Size' % typ, vis, flags=re.I) is not None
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
    if sec:
        w('\ttype SOUS is array (POSITIVE range <>) of INTEGER;'); w('\ttype TAB is array (PETIT range <>) of INTEGER;')
        w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;')
    w('\tpackage I is new %s (\n\t\t%s);' % (a['nom'], ',\n\t\t'.join(assoc)))
    if sec and sec.get('objets'): w('\t' + sec['objets'].replace('\\n', '\n').replace('\\t', '\t'))
    else: w('\tA, B, C : I.%s%s;' % (typ, ' (%d)' % (8 if sec else TAILLE) if borne else ''))
    if sec:
        w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is\n\tbegin\n\t\treturn (X / 2 ** (N - 1)) mod 2 = 1;\n\tend BIT;')
        w('\tfunction NS (X : in SOUS) return INTEGER is\n\t\tS : INTEGER := 0;\n\tbegin\n\t\tfor K in X\'RANGE loop\n\t\t\tS := S * 10 + X (K);\n\t\tend loop;\n\t\treturn S;\n\tend NS;')
        w('\tfunction NT (X : in TAB) return INTEGER is\n\t\tS : INTEGER := 0;\n\tbegin\n\t\tfor K in X\'RANGE loop\n\t\t\tS := S * 10 + X (K);\n\t\tend loop;\n\t\treturn S;\n\tend NT;')
        if sec.get('decl'): w(sec['decl'])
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
        nom = t if sec else t.split(' ')[0][2:]                      # seconde tranche : le pas entier sert de libelle
        if g == 'p':   w('\t\t%s;\n\t\tDIRE (%d, "%s");' % (t, k, nom))
        elif g == 'i': w('\t\tDIRE (%d, "%s" & INTEGER\'IMAGE (%s));' % (k, nom, t))
        elif g == 'b': w('\t\tDIRE (%d, "%s " & BOOLEAN\'IMAGE (%s));' % (k, nom, t))
        elif g == 's': w('\t\tDIRE (%d, "%s" & INTEGER\'IMAGE (NS (%s)));' % (k, nom, t))
        elif g == 't': w('\t\tTRACE := 0;\n\t\tPARCOURIR (%s);\n\t\tDIRE (%d, "Iterate %s" & INTEGER\'IMAGE (TRACE));' % (t, k, t))
        elif g == 'c': w('\t\tTRACE := 0;\n\t\tVUS := 0;\n\t\tPARCOURIR_DEUX (%s);\n\t\tDIRE (%d, "Iterate_2 %s" & INTEGER\'IMAGE (TRACE));' % (t, k, t))
        w('\texception')
        for e in excs: w('\t\twhen I.%s => DIRE (%d, "exception %s");' % (e, k, e.upper()))
        if sec: w('\t\twhen CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE (%d, "exception CONSTRAINT_ERROR ou NUMERIC_ERROR");' % k)
        else: w('\t\twhen CONSTRAINT_ERROR => DIRE (%d, "exception CONSTRAINT_ERROR");' % k)
        w('\t\twhen others => DIRE (%d, "exception AUTRE");' % k)
        w('\tend;')
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return (n, a['nom'], fam, len(pas), '\n'.join(L) + '\n')

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; voulues = [x.lower() for x in sys.argv[3:]]
    os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w'); k = 0; n = 0
    for f in sorted(x for x in os.listdir(src) if x.endswith('.1.ada')):
        k += 1
        r = generer(src, f, k)
        if r is None: continue
        if voulues and (r[0] == 'NON_GENERE' or r[2] not in voulues): continue
        if r[0] == 'NON_GENERE': liste.write('F%03d\t%s\t\tNON_GENERE\t%s\n' % (k, f, r[1])); continue
        open(os.path.join(dest, r[0] + '.ada'), 'w').write(r[4]); n += 1
        liste.write('%s\t%s\t%s\tGENERE\t%d\n' % (r[0], r[1], r[2], r[3]))
    print(n, 'programmes')
