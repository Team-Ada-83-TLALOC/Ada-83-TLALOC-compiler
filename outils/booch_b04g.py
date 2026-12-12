#!/usr/bin/env python3
# booch_b04g.py <dest> : B04, fin -- outils de graphes (G01..G10 : Graph_Search_*, Topological_Sort_*,
# Graph_Utilities_*) et composants a taches (T01..T07 : Semaphore, Monitor, Pipe_*, Storage_Manager_*).
# Les outils de graphes ne dependent pas d'une representation : le programme leur donne trois graphes de
# sept sommets tenus dans une matrice, et un iterateur sur les sommets ou sur les arcs d'un sommet.
# Comme pour le reste de B04 : une ligne de trace par pas, comparee a celle du meme programme sous GNAT.
# <dest>/liste.tsv : programme, composant, famille, GENERE, 0.
import os, sys

GRAPHE = '''	N : constant := 7;
	subtype SOMMET is INTEGER range 1 .. N;
	type MATRICES is array (1 .. 3, SOMMET, SOMMET) of BOOLEAN;
	ARC : MATRICES := (others => (others => (others => FALSE)));
	COURANT : INTEGER := 1;							-- le graphe parcouru
	type ITERATEUR is
		record
			SUR_ARCS : BOOLEAN := FALSE;
			ORIGINE  : INTEGER := 0;
			POS      : INTEGER := N + 1;
		end record;
	LIGNE : STRING (1 .. 60);
	LONG  : NATURAL := 0;
	VUS   : NATURAL := 0;
	LIMITE : NATURAL := 99;							-- Continue devient faux au sommet de ce rang

	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;

	procedure AVANCER (I : in out ITERATEUR) is
	begin
		loop
			I.POS := I.POS + 1;
			exit when I.POS > N or else not I.SUR_ARCS or else ARC (COURANT, I.ORIGINE, I.POS);
		end loop;
	end AVANCER;

	procedure SOMMETS_DE (I : in out ITERATEUR; G : in INTEGER) is
	begin
		COURANT := G;
		I := (SUR_ARCS => FALSE, ORIGINE => 0, POS => 0);
		AVANCER (I);
	end SOMMETS_DE;

	procedure ARCS_DE (I : in out ITERATEUR; V : in INTEGER) is
	begin
		I := (SUR_ARCS => TRUE, ORIGINE => V, POS => 0);
		AVANCER (I);
	end ARCS_DE;

	function VALEUR (I : in ITERATEUR) return INTEGER is
	begin
		return I.POS;
	end VALEUR;

	function FINI (I : in ITERATEUR) return BOOLEAN is
	begin
		return I.POS > N;
	end FINI;

	function NB_SOMMETS (G : in INTEGER) return NATURAL is
	begin
		return N;
	end NB_SOMMETS;

	function NB_ARCS (V : in INTEGER) return NATURAL is
		K : NATURAL := 0;
	begin
		for J in SOMMET loop
			if ARC (COURANT, V, J) then
				K := K + 1;
			end if;
		end loop;
		return K;
	end NB_ARCS;

	procedure NOTER (V : in INTEGER; MARQUE : in CHARACTER; CONTINUER : out BOOLEAN) is
	begin
		LONG := LONG + 1;
		LIGNE (LONG) := MARQUE;
		LONG := LONG + 1;
		LIGNE (LONG) := CHARACTER'VAL (48 + V);
		VUS := VUS + 1;
		CONTINUER := VUS < LIMITE;
	end NOTER;

	procedure VISITER (V : in INTEGER; CONTINUER : out BOOLEAN) is
	begin
		NOTER (V, ' ', CONTINUER);
	end VISITER;

	procedure CYCLIQUE (V : in INTEGER; CONTINUER : out BOOLEAN) is
	begin
		NOTER (V, '*', CONTINUER);
	end CYCLIQUE;

	procedure GARNIR is								-- 1 : sans circuit ; 2 : circuit 2-4-5 et boucles
	begin										-- sur 3 et 6 ; 3 : aucun arc
		ARC (1, 1, 2) := TRUE; ARC (1, 1, 3) := TRUE; ARC (1, 2, 4) := TRUE; ARC (1, 3, 4) := TRUE;
		ARC (1, 4, 5) := TRUE; ARC (1, 6, 5) := TRUE; ARC (1, 2, 7) := TRUE;
		ARC (2, 1, 2) := TRUE; ARC (2, 1, 3) := TRUE; ARC (2, 2, 4) := TRUE; ARC (2, 4, 5) := TRUE;
		ARC (2, 5, 2) := TRUE; ARC (2, 3, 3) := TRUE; ARC (2, 6, 6) := TRUE; ARC (2, 5, 7) := TRUE;
	end GARNIR;
'''

def recherche(nom, comp, borne):
    if borne:
        inst = '''	package RECH is new %s
		(Graph => INTEGER, Vertex => INTEGER, Iterator => ITERATEUR, Initialize => ARCS_DE, Get_Next => AVANCER,
		 Number_Of_Vertices_In => NB_SOMMETS, Value_Of => VALEUR, Is_Done => FINI);''' % comp
        appel = '(V, G)'
    else:
        inst = '''	package RECH is new %s
		(Vertex => INTEGER, Iterator => ITERATEUR, Initialize => ARCS_DE, Get_Next => AVANCER,
		 Value_Of => VALEUR, Is_Done => FINI);''' % comp
        appel = '(V)'
    return '''with TEXT_IO, %s;
procedure %s is
	-- B04 : %s
%s
%s
	procedure PROFONDEUR is new RECH.Traverse_Depth_First (VISITER);
	procedure LARGEUR is new RECH.Traverse_Breadth_First (VISITER);

	procedure ESSAI (G : in INTEGER; V : in INTEGER; EN_LARGEUR : in BOOLEAN; JUSQUA : in NATURAL) is
	begin
		COURANT := G; LONG := 0; VUS := 0; LIMITE := JUSQUA;
		begin
			if EN_LARGEUR then
				LARGEUR %s;
			else
				PROFONDEUR %s;
			end if;
			DIRE ("graphe" & INTEGER'IMAGE (G) & " depuis" & INTEGER'IMAGE (V) & " " & BOOLEAN'IMAGE (EN_LARGEUR)
				& INTEGER'IMAGE (JUSQUA) & " :" & LIGNE (1 .. LONG));
		exception
			when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE ("graphe" & INTEGER'IMAGE (G) & " depuis" & INTEGER'IMAGE (V) & " exception CE");
			when others => DIRE ("graphe" & INTEGER'IMAGE (G) & " depuis" & INTEGER'IMAGE (V) & " exception AUTRE");
		end;
	end ESSAI;
begin
	GARNIR;
	for G in 1 .. 3 loop
		for V in SOMMET loop
			ESSAI (G, V, FALSE, 99);
			ESSAI (G, V, TRUE, 99);
		end loop;
		ESSAI (G, 1, FALSE, 3);
		ESSAI (G, 1, TRUE, 3);
		ESSAI (G, 1, FALSE, 1);
		ESSAI (G, 1, TRUE, 1);
	end loop;
	DIRE ("%s FIN");
end %s;
''' % (comp, nom, comp, GRAPHE, inst, appel, appel, nom, nom)

def tri(nom, comp):
    insts, appels = [], []
    for k, (boucles, cycles) in enumerate(((False, False), (False, True), (True, False), (True, True)), 1):
        insts.append('	procedure TRI_%d is new TRI.Sort (Ignore_Self_Loops => %s, Process_Cycles => %s,\n'
                     '		Process_Acyclic => VISITER, Process_Cyclic => CYCLIQUE);' % (k, boucles, cycles))
        appels.append('			when %d => TRI_%d (G);' % (k, k))
    return '''with TEXT_IO, %s;
procedure %s is
	-- B04 : %s
%s
	package TRI is new %s
		(Graph => INTEGER, Vertex => INTEGER, Iterator => ITERATEUR, Initialize_Vertices => SOMMETS_DE,
		 Initialize_Arcs => ARCS_DE, Get_Next => AVANCER, Number_Of_Vertices_In => NB_SOMMETS,
		 Value_Of => VALEUR, Is_Done => FINI);
%s

	procedure ESSAI (G : in INTEGER; FORME : in INTEGER; JUSQUA : in NATURAL) is
	begin
		LONG := 0; VUS := 0; LIMITE := JUSQUA;
		begin
			case FORME is
%s
				when others => null;
			end case;
			DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & INTEGER'IMAGE (JUSQUA) & " :" & LIGNE (1 .. LONG));
		exception
			when CONSTRAINT_ERROR | NUMERIC_ERROR => DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & " exception CE");
			when others => DIRE ("graphe" & INTEGER'IMAGE (G) & " forme" & INTEGER'IMAGE (FORME) & " exception AUTRE");
		end;
	end ESSAI;
begin
	GARNIR;
	for G in 1 .. 3 loop
		for FORME in 1 .. 4 loop
			ESSAI (G, FORME, 99);
			ESSAI (G, FORME, 2);
		end loop;
	end loop;
	DIRE ("%s FIN");
end %s;
''' % (comp, nom, comp, GRAPHE, comp, '\n'.join(insts), '\n'.join('	' + a for a in appels), nom, nom)

def utilitaires(nom, comp, oriente):
    if oriente:
        inst = '''	package UTIL is new %s
		(Vertex => INTEGER, Iterator => ITERATEUR, Initialize => ARCS_DE, Get_Next => AVANCER,
		 Number_Of_Arcs_From => NB_ARCS, Value_Of => VALEUR, Is_Done => FINI);''' % comp
        f = 'Is_Terminal'
    else:
        inst = '''	package UTIL is new %s
		(Vertex => INTEGER, Iterator => ITERATEUR, Initialize => ARCS_DE, Get_Next => AVANCER,
		 Value_Of => VALEUR, Is_Done => FINI);''' % comp
        f = 'Is_Isolated'
    return '''with TEXT_IO, %s;
procedure %s is
	-- B04 : %s
%s
%s
begin
	GARNIR;
	for G in 1 .. 3 loop
		COURANT := G;
		for V in SOMMET loop
			begin
				DIRE ("graphe" & INTEGER'IMAGE (G) & " sommet" & INTEGER'IMAGE (V) & " %s " & BOOLEAN'IMAGE (UTIL.%s (V))
					& " Has_Self_Loop " & BOOLEAN'IMAGE (UTIL.Has_Self_Loop (V)));
			exception
				when others => DIRE ("graphe" & INTEGER'IMAGE (G) & " sommet" & INTEGER'IMAGE (V) & " exception");
			end;
		end loop;
	end loop;
	DIRE ("%s FIN");
end %s;
''' % (comp, nom, comp, GRAPHE, inst, f, f, nom, nom)

# ------------------------------------------------------------------ composants a taches
# Les scenarios sont faits pour que l'ordre des lignes ne depende pas de l'ordonnancement : un seul fil
# ecrit a la fois, et chaque attente est bornee par un rendez-vous ou par un delai large.
DIRE = '''	procedure DIRE (TEXTE : in STRING) is
	begin
		TEXT_IO.PUT_LINE (TEXTE);
	end DIRE;
'''

SEMAPHORE = '''with TEXT_IO, Semaphore;
procedure T01 is
	-- B04 : Semaphore
	S, S2 : Semaphore.Kind;
	COMPTE : INTEGER := 0;
''' + DIRE + '''begin
	Semaphore.Seize (S);
	DIRE ("1 pris");
	Semaphore.Release (S);
	DIRE ("2 rendu");
	Semaphore.Seize (S);
	Semaphore.Seize (S2);
	DIRE ("3 deux semaphores pris");
	declare
		task CLIENT;
		task body CLIENT is
		begin
			Semaphore.Seize (S);						-- attend que le programme principal rende S
			COMPTE := COMPTE + 10;
			Semaphore.Release (S);
		end CLIENT;
	begin
		delay 0.5;
		DIRE ("4 client en attente, compte" & INTEGER'IMAGE (COMPTE));
		COMPTE := COMPTE + 1;
		Semaphore.Release (S);
	end;										-- attend la fin du client
	DIRE ("5 client fini, compte" & INTEGER'IMAGE (COMPTE));
	Semaphore.Seize (S);
	DIRE ("6 repris");
	Semaphore.Release (S);
	Semaphore.Release (S2);
	declare
		task type OUVRIER;
		EQUIPE : array (1 .. 4) of OUVRIER;
		task body OUVRIER is
			LOCAL : INTEGER;
		begin
			for K in 1 .. 50 loop						-- section critique : lire, ceder, ecrire
				Semaphore.Seize (S);
				LOCAL := COMPTE;
				delay 0.0;
				COMPTE := LOCAL + 1;
				Semaphore.Release (S);
			end loop;
		end OUVRIER;
	begin
		null;
	end;
	DIRE ("7 quatre ouvriers, compte" & INTEGER'IMAGE (COMPTE));
	DIRE ("T01 FIN");
end T01;
'''

MONITOR = '''with TEXT_IO, Monitor;
procedure T02 is
	-- B04 : Monitor
	M : Monitor.Kind;
	ETAT : INTEGER := 0;
''' + DIRE + '''begin
	Monitor.Start_Reading (M);
	Monitor.Start_Reading (M);							-- deux lecteurs ensemble
	DIRE ("1 deux lectures ouvertes");
	Monitor.Stop_Reading (M);
	Monitor.Stop_Reading (M);
	DIRE ("2 lectures fermees");
	Monitor.Start_Writing (M);
	DIRE ("3 ecriture ouverte");
	declare
		task LECTEUR;
		task body LECTEUR is
		begin
			Monitor.Start_Reading (M);					-- attend la fin de l'ecriture
			ETAT := ETAT + 10;
			Monitor.Stop_Reading (M);
		end LECTEUR;
	begin
		delay 0.5;
		DIRE ("4 lecteur en attente, etat" & INTEGER'IMAGE (ETAT));
		ETAT := ETAT + 1;
		Monitor.Stop_Writing (M);
	end;
	DIRE ("5 lecteur fini, etat" & INTEGER'IMAGE (ETAT));
	Monitor.Start_Reading (M);
	declare
		task REDACTEUR;
		task body REDACTEUR is
		begin
			Monitor.Start_Writing (M);					-- attend la fin de la lecture
			ETAT := ETAT + 100;
			Monitor.Stop_Writing (M);
		end REDACTEUR;
	begin
		delay 0.5;
		DIRE ("6 redacteur en attente, etat" & INTEGER'IMAGE (ETAT));
		Monitor.Stop_Reading (M);
	end;
	DIRE ("7 redacteur fini, etat" & INTEGER'IMAGE (ETAT));
	declare
		task type REDACTEUR;
		EQUIPE : array (1 .. 3) of REDACTEUR;
		task body REDACTEUR is
			LOCAL : INTEGER;
		begin
			for K in 1 .. 30 loop
				Monitor.Start_Writing (M);
				LOCAL := ETAT;
				delay 0.0;
				ETAT := LOCAL + 1;
				Monitor.Stop_Writing (M);
				Monitor.Start_Reading (M);
				Monitor.Stop_Reading (M);
			end loop;
		end REDACTEUR;
	begin
		null;
	end;
	DIRE ("8 trois redacteurs, etat" & INTEGER'IMAGE (ETAT));
	DIRE ("T02 FIN");
end T02;
'''

def pipe(nom, comp, borne):
    inst = '(Item => INTEGER, The_Size => 4)' if borne else '(Item => INTEGER)'
    return '''with TEXT_IO, %s;
procedure %s is
	-- B04 : %s
	package TUBE is new %s %s;
	P : TUBE.Pipe;
	X : INTEGER := 0;
	SOMME : INTEGER := 0;
''' % (comp, nom, comp, comp, inst) + DIRE + '''
	procedure ECRIRE (PAS : in INTEGER; V : in INTEGER) is
	begin
		TUBE.Write (V, P, 0.5);
		DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	exception
		when TUBE.Overflow => DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & " exception OVERFLOW");
		when TUBE.Timeout => DIRE (INTEGER'IMAGE (PAS) & " Write" & INTEGER'IMAGE (V) & " exception TIMEOUT");
		when others => DIRE (INTEGER'IMAGE (PAS) & " Write exception AUTRE");
	end ECRIRE;

	procedure LIRE (PAS : in INTEGER) is
	begin
		X := -1;
		TUBE.Read (X, P, 0.5);
		DIRE (INTEGER'IMAGE (PAS) & " Read" & INTEGER'IMAGE (X) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	exception
		when TUBE.Overflow => DIRE (INTEGER'IMAGE (PAS) & " Read exception OVERFLOW");
		when TUBE.Timeout => DIRE (INTEGER'IMAGE (PAS) & " Read exception TIMEOUT, longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
		when others => DIRE (INTEGER'IMAGE (PAS) & " Read exception AUTRE");
	end LIRE;
begin
	DIRE (" 1 longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	LIRE (2);									-- tube vide : delai
	ECRIRE (3, 10);
	ECRIRE (4, 20);
	LIRE (5);
	ECRIRE (6, 30);
	ECRIRE (7, 40);
	ECRIRE (8, 50);
	ECRIRE (9, 60);									-- la forme bornee (4) deborde ici
	ECRIRE (10, 70);
	for K in 11 .. 17 loop
		LIRE (K);
	end loop;
	declare										-- un producteur, le programme principal consomme
		task PRODUCTEUR;
		task body PRODUCTEUR is
		begin
			for K in 1 .. 20 loop
				loop
					begin
						TUBE.Write (K, P, 5.0);
						exit;
					exception
						when TUBE.Overflow => delay 0.01;
					end;
				end loop;
			end loop;
		end PRODUCTEUR;
	begin
		for K in 1 .. 20 loop
			TUBE.Read (X, P, 5.0);
			SOMME := SOMME * 2 + X;						-- sensible a l'ordre
		end loop;
	end;
	DIRE (" 18 vingt valeurs en ordre, somme" & INTEGER'IMAGE (SOMME) & ", longueur" & INTEGER'IMAGE (TUBE.Extent_Of (P)));
	DIRE ("%s FIN");
end %s;
''' % (nom, nom)

def magasin(nom, comp, concurrent):
    fin = '''	declare										-- quatre taches prennent et rendent
		task type CLIENT;
		EQUIPE : array (1 .. 4) of CLIENT;
		task body CLIENT is
			Q : LIEN;
		begin
			for K in 1 .. 25 loop
				Q := MAGASIN.New_Item;
				Q.VALEUR := K;
				delay 0.0;
				MAGASIN.Free (Q);
			end loop;
		end CLIENT;
	begin
		null;
	end;
	DIRE ("9 quatre clients, liberations" & INTEGER'IMAGE (LIBERES));
''' if concurrent else ''
    return '''with TEXT_IO, %s;
procedure %s is
	-- B04 : %s
	type CELLULE;
	type LIEN is access CELLULE;
	type CELLULE is
		record
			VALEUR  : INTEGER := 0;
			SUIVANT : LIEN;
		end record;
	LIBERES : INTEGER := 0;
	A, B, C, D : LIEN;
''' % (comp, nom, comp) + DIRE + '''
	procedure VIDER (X : in out CELLULE) is
	begin
		X.VALEUR := -1;
		LIBERES := LIBERES + 1;
	end VIDER;

	procedure LIER (X : in out CELLULE; P : in LIEN) is
	begin
		X.SUIVANT := P;
	end LIER;

	function SUIVANT_DE (X : in CELLULE) return LIEN is
	begin
		return X.SUIVANT;
	end SUIVANT_DE;

	package MAGASIN is new %s
		(Item => CELLULE, Pointer => LIEN, Free => VIDER, Set_Pointer => LIER, Pointer_Of => SUIVANT_DE);
begin
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("1 deux cellules neuves, distinctes " & BOOLEAN'IMAGE (A /= B) & ", valeurs" & INTEGER'IMAGE (A.VALEUR) & INTEGER'IMAGE (B.VALEUR));
	A.VALEUR := 11;
	B.VALEUR := 22;
	C := A;
	MAGASIN.Free (A);
	DIRE ("2 Free : pointeur nul " & BOOLEAN'IMAGE (A = null) & ", liberations" & INTEGER'IMAGE (LIBERES) & ", valeur" & INTEGER'IMAGE (C.VALEUR));
	D := MAGASIN.New_Item;
	DIRE ("3 New_Item reprend la cellule rendue " & BOOLEAN'IMAGE (D = C) & ", suivant nul " & BOOLEAN'IMAGE (D.SUIVANT = null));
	MAGASIN.Free (A);								-- pointeur nul : sans effet
	DIRE ("4 Free d'un pointeur nul, liberations" & INTEGER'IMAGE (LIBERES));
	B.SUIVANT := MAGASIN.New_Item;							-- une liste de trois cellules
	B.SUIVANT.VALEUR := 33;
	B.SUIVANT.SUIVANT := MAGASIN.New_Item;
	B.SUIVANT.SUIVANT.VALEUR := 44;
	C := B.SUIVANT;
	MAGASIN.Free (B);								-- rend toute la liste
	DIRE ("5 Free d'une liste de trois, liberations" & INTEGER'IMAGE (LIBERES) & ", pointeur nul " & BOOLEAN'IMAGE (B = null));
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("6 deux reprises, distinctes " & BOOLEAN'IMAGE (A /= B) & ", distinctes de D " & BOOLEAN'IMAGE (A /= D and B /= D));
	A := MAGASIN.New_Item;
	B := MAGASIN.New_Item;
	DIRE ("7 encore deux, distinctes " & BOOLEAN'IMAGE (A /= B) & ", suivants nuls " & BOOLEAN'IMAGE (A.SUIVANT = null and B.SUIVANT = null));
	MAGASIN.Free (D);
	DIRE ("8 liberations" & INTEGER'IMAGE (LIBERES));
%s	DIRE ("%s FIN");
end %s;
''' % (comp, fin, nom, nom)

P = []
k = 0
for f in ('Unbounded_Managed', 'Unbounded_Unmanaged', 'Unbounded_Controlled', 'Bounded_Managed'):
    k += 1; P.append(('G%02d' % k, 'Graph_Search_' + f, 'graphe', recherche('G%02d' % k, 'Graph_Search_' + f, f.startswith('Bounded'))))
for f in ('Unbounded_Managed', 'Unbounded_Unmanaged', 'Unbounded_Controlled', 'Bounded_Managed'):
    k += 1; P.append(('G%02d' % k, 'Topological_Sort_' + f, 'graphe', tri('G%02d' % k, 'Topological_Sort_' + f)))
P.append(('G09', 'Graph_Utilities_Directed', 'graphe', utilitaires('G09', 'Graph_Utilities_Directed', True)))
P.append(('G10', 'Graph_Utilities_Undirected', 'graphe', utilitaires('G10', 'Graph_Utilities_Undirected', False)))
P.append(('T01', 'Semaphore', 'taches', SEMAPHORE))
P.append(('T02', 'Monitor', 'taches', MONITOR))
P.append(('T03', 'Pipe_Bounded_Managed', 'taches', pipe('T03', 'Pipe_Bounded_Managed', True)))
P.append(('T04', 'Pipe_Unbounded_Managed', 'taches', pipe('T04', 'Pipe_Unbounded_Managed', False)))
P.append(('T05', 'Pipe_Unbounded_Unmanaged', 'taches', pipe('T05', 'Pipe_Unbounded_Unmanaged', False)))
P.append(('T06', 'Storage_Manager_Sequential', 'taches', magasin('T06', 'Storage_Manager_Sequential', False)))
P.append(('T07', 'Storage_Manager_Concurrent', 'taches', magasin('T07', 'Storage_Manager_Concurrent', True)))

dest = sys.argv[1]; os.makedirs(dest, exist_ok=True)
with open(dest + '/liste.tsv', 'w') as L:
    for nom, comp, fam, texte in P:
        assert max(len(l.expandtabs(8)) for l in texte.splitlines()) < 250, nom
        open('%s/%s.ada' % (dest, nom), 'w').write(texte)
        L.write('%s\t%s\t%s\tGENERE\t0\n' % (nom, comp, fam))
print(len(P), 'programmes')
