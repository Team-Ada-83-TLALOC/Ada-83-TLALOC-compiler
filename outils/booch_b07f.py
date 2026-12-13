#!/usr/bin/env python3
# booch_b07f.py <src> <dest> [famille...] : B07 (tasking) -- un programme par composant Guarded, Concurrent ou
# Multiple des familles stack, queue, deque, ring, bag, set, map, string.
# Le programme lit "P C R K" dans charge.txt : P producteurs, C consommateurs, R lecteurs, K valeurs par
# producteur (types discrets : les 10 valeurs 0 .. 9 partagees entre les producteurs).
# Phase 1 : insertions concurrentes et lectures de l'etendue (croissante, bornee) ; controle sur une copie :
#   effectif, somme, ordre par producteur (pile : decroissant, file : croissant...).
# Phase 2 : retraits concurrents. Concurrent, Multiple : piles et files jusqu'au premier echec (N succes, C
#   echecs) ; sacs, ensembles, tables : chacun tente toutes les valeurs (N succes, (C-1) N echecs).
#   Guarded : Seize, lecture, delay 0.0, retrait, Release ; la somme consommee doit etre exacte.
# Bilans independants de l'ordonnancement ; les lignes INFO n'entrent pas dans la comparaison.
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booch_formels as B
import booch_b04 as G

CAP = 200
TYPES = {'stack': 'Stack', 'queue': 'Queue', 'deque': 'Deque', 'ring': 'Ring', 'bag': 'Bag', 'set': 'Set', 'map': 'Map', 'string': 'String'}
SEQ = dict(vide='I.Is_Empty ({o})', echec='Underflow')
OPS = {
 'stack': dict(SEQ, ins='I.Push ({v}, A);', ext='Depth_Of', tete='I.Top_Of ({o})', ret='I.Pop ({o});', ordre='DEC'),
 'queue': dict(SEQ, ins='I.Add ({v}, A);', ext='Length_Of', tete='I.Front_Of ({o})', ret='I.Pop ({o});', ordre='INC'),
 'deque': dict(SEQ, ins='if RG mod 2 = 1 then I.Add ({v}, A, I.Back); else I.Add ({v}, A, I.Front); end if;', ext='Length_Of',
               tete='I.Front_Of ({o})', ret='I.Pop ({o}, I.Front);', ordre='PAIR'),
 'ring': dict(SEQ, ins='I.Insert ({v}, A);', ext='Extent_Of', tete='I.Top_Of ({o})', ret='I.Pop ({o});', ordre='DEC'),
 'string': dict(ins="I.Append (SOUS'(1 .. 1 => {v}), A);", ext='Length_Of', vide='I.Is_Null ({o})', tete='I.Item_Of ({o}, 1)',
                ret='I.Delete ({o}, 1, 1);', echec='Position_Error', ordre='INC'),
 'bag': dict(ins='I.Add ({v}, A);', ext='Extent_Of', vide='I.Is_Empty ({o})', membre='I.Is_A_Member ({v}, A)', juste='I.Number_Of ({v}, A) = 1',
             ret='I.Remove ({v}, A);', echec='Item_Is_Not_In_Bag'),
 'set': dict(ins='I.Add ({v}, A);', ext='Extent_Of', vide='I.Is_Empty ({o})', membre='I.Is_A_Member ({v}, A)', juste='I.Is_A_Member ({v}, A)',
             ret='I.Remove ({v}, A);', echec='Item_Is_Not_In_Set'),
 'map': dict(ins='I.Bind ({v}, 3 * {v}, A);', ext='Extent_Of', vide='I.Is_Empty ({o})', membre='I.Is_Bound ({v}, A)', juste='I.Range_Of ({v}, A) = 3 * {v}',
             ret='I.Unbind ({v}, A);', echec='Domain_Is_Not_Bound'),
}
SEQUENTIEL = ('stack', 'queue', 'deque', 'ring', 'string')

def generer(src, fichier, num):
    a = B.analyser(open(os.path.join(src, fichier), errors='replace').read())
    if a is None or a['genre'] != 'package': return None
    m = re.search(r'_(guarded|concurrent|multiple)_', a['nom'], flags=re.I)
    if not m: return None
    forme = m.group(1).lower()
    fam = G.famille(a['nom'], a['formels'])
    if fam not in OPS: return None
    op = dict(OPS[fam]); typ = TYPES[fam]
    if fam in ('queue', 'deque') and re.search(r'_priority_', a['nom'], flags=re.I): op['ordre'] = 'SANS_OBJET'
    vis = a['corps']; mp = re.search(r'\n\s*private\b', vis, flags=re.I)
    if mp: vis = vis[:mp.start()]
    noms = G.noms_declares(vis)
    noms |= {x.lower() for x in re.findall(r'\b(\w+)\s*:\s*exception\b', vis, flags=re.I)}
    noms |= {x.lower() for x in re.findall(r'\b(\w+)\s*,\s*(?=[\w\s,]*:\s*exception\b)', vis, flags=re.I)}
    borne = re.search(r'\btype\s+%s\s*\(\s*The_Size' % typ, vis, flags=re.I) is not None
    assoc = []; discret = False
    for d in a['formels']:
        mm = re.match(r'(?:with\s+(?:function|procedure)|type)\s+("?[\w<>=]+"?)', d, flags=re.I) or re.match(r'(\w+)\s*:', d)
        if not mm or mm.group(1).lower() not in G.ACTUELS: return ('NON_GENERE', 'formel ' + d[:40])
        act = G.ACTUELS[mm.group(1).lower()]
        if re.search(r'is\s*\(\s*<>\s*\)', d): act = 'PETIT'; discret = True
        assoc.append('%s => %s' % (mm.group(1), act))
    guarde = forme == 'guarded'
    seq = fam in SEQUENTIEL
    texte_ops = ' '.join(str(x) for x in op.values()) + (' I.Seize I.Release I.Copy' if guarde else ' I.Copy')
    absents = sorted({x for x in re.findall(r'\bI\.(\w+)', texte_ops) if x.lower() not in noms and x not in ('Back', 'Front')})
    absents += [op['echec']] if op['echec'].lower() not in noms else []
    if absents: return ('NON_GENERE', 'absent : ' + ' '.join(absents))
    n = 'X%03d' % num; L = []; w = L.append
    S = lambda: w('\t\t\t\t\tI.Seize (A);') if guarde else None
    Rl = lambda: w('\t\t\t\t\tI.Release (A);') if guarde else None
    w('with TEXT_IO, %s;' % a['nom']); w('procedure %s is' % n)
    w('\t-- B07 : %s -- forme %s' % (a['nom'], forme))
    w('\tsubtype PETIT is INTEGER range 0 .. 9;')
    w('\ttype SOUS is array (POSITIVE range <>) of INTEGER;')
    w('\ttype COMPTES is array (1 .. 16) of INTEGER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER;'); w('\tfunction HACHER (X : in INTEGER) return POSITIVE;')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN;')
    w('\tpackage I is new %s (\n\t\t%s);' % (a['nom'], ',\n\t\t'.join(assoc)))
    w('\tpackage ES is new TEXT_IO.INTEGER_IO (INTEGER);')
    w('\tA, B : I.%s%s;' % (typ, ' (%d)' % CAP if borne else ''))
    w('\tF : TEXT_IO.FILE_TYPE;')
    w('\tP, C, R, K, TOTAL, SOMME_ATTENDUE, N1, S1, E1, V, RG, J : INTEGER := 0;')
    w('\tDISCRET : constant BOOLEAN := %s;' % ('TRUE' if discret else 'FALSE'))
    w('\tORDRE : BOOLEAN := TRUE;')
    w('\tVU : array (1 .. 16) of BOOLEAN := (others => FALSE);')
    w('\tDERNIER : COMPTES := (others => 0);')
    w('\tHORS, AUTRES, OK, ECHECS, SOM : COMPTES := (others => 0);')
    w('\tfunction BIT (X : in INTEGER; N : in POSITIVE) return BOOLEAN is\n\tbegin\n\t\treturn (X / 2 ** (N - 1)) mod 2 = 1;\n\tend BIT;')
    w('\tfunction HACHER (X : in INTEGER) return POSITIVE is\n\tbegin\n\t\treturn X mod 3 + 1;\n\tend HACHER;')
    w('\tfunction IDENTITE (X : in INTEGER) return INTEGER is\n\tbegin\n\t\treturn X;\n\tend IDENTITE;')
    w('''	function NOMBRE (RANG : in INTEGER) return INTEGER is
	begin
		if DISCRET then
			return (10 - RANG) / P + 1;
		else
			return K;
		end if;
	end NOMBRE;
	function VALEUR (RANG, INDICE : in INTEGER) return INTEGER is
	begin
		if DISCRET then
			return (INDICE - 1) * P + RANG - 1;
		else
			return RANG * 1000 + INDICE;
		end if;
	end VALEUR;
	function SOMME (X : in COMPTES) return INTEGER is
		T : INTEGER := 0;
	begin
		for Q in X'RANGE loop
			T := T + X (Q);
		end loop;
		return T;
	end SOMME;
	procedure NOTER_ORDRE (V : in INTEGER) is						-- ordre des valeurs d'un meme producteur
		RG, J : INTEGER;
		CROISSANT : BOOLEAN;
	begin
		if DISCRET then
			RG := V mod P + 1; J := V / P + 1;
		else
			RG := V / 1000; J := V mod 1000;
		end if;
		CROISSANT := %s;
		if VU (RG) and then ((CROISSANT and J <= DERNIER (RG)) or (not CROISSANT and J >= DERNIER (RG))) then
			ORDRE := FALSE;
		end if;
		VU (RG) := TRUE; DERNIER (RG) := J;
	end NOTER_ORDRE;''' % {'INC': 'TRUE', 'DEC': 'FALSE', 'PAIR': 'RG mod 2 = 1'}.get(op.get('ordre'), 'TRUE'))
    w('begin')
    w('\tTEXT_IO.OPEN (F, TEXT_IO.IN_FILE, "charge.txt");')
    w('\tES.GET (F, P); ES.GET (F, C); ES.GET (F, R); ES.GET (F, K);')
    w('\tTEXT_IO.CLOSE (F);')
    w('\tfor X in 1 .. P loop\n\t\tfor Y in 1 .. NOMBRE (X) loop\n\t\t\tTOTAL := TOTAL + 1;\n\t\t\tSOMME_ATTENDUE := SOMME_ATTENDUE + VALEUR (X, Y);\n\t\tend loop;\n\tend loop;')
    # ---------------- phase 1
    w('\tdeclare\t\t\t\t\t\t\t\t\t-- phase 1 : insertions et lectures concurrentes')
    w('\t\ttask type PRODUCTEUR is\n\t\t\tentry DEPART (RANG : in INTEGER);\n\t\tend PRODUCTEUR;')
    w('\t\ttask type LECTEUR is\n\t\t\tentry DEPART (RANG : in INTEGER);\n\t\tend LECTEUR;')
    w('\t\tPS : array (1 .. P) of PRODUCTEUR;\n\t\tLS : array (1 .. R) of LECTEUR;')
    w('\t\ttask body PRODUCTEUR is\n\t\t\tRG : INTEGER;\n\t\tbegin')
    w('\t\t\taccept DEPART (RANG : in INTEGER) do\n\t\t\t\tRG := RANG;\n\t\t\tend DEPART;')
    w('\t\t\tfor J in 1 .. NOMBRE (RG) loop\n\t\t\t\tbegin')
    S(); w('\t\t\t\t\t' + op['ins'].format(v='VALEUR (RG, J)'))
    if guarde: w('\t\t\t\t\tdelay 0.0;')
    Rl()
    w('\t\t\t\texception\n\t\t\t\t\twhen others =>\n\t\t\t\t\t\tAUTRES (RG) := AUTRES (RG) + 1;\n\t\t\t\tend;')
    w('\t\t\t\tdelay 0.0;\n\t\t\tend loop;\n\t\tend PRODUCTEUR;')
    w('\t\ttask body LECTEUR is\n\t\t\tRG, E, AVANT : INTEGER := 0;\n\t\tbegin')
    w('\t\t\taccept DEPART (RANG : in INTEGER) do\n\t\t\t\tRG := RANG;\n\t\t\tend DEPART;')
    w('\t\t\tfor J in 1 .. 2 * K loop')
    w('\t\t\t\tbegin'); S(); w('\t\t\t\t\tE := I.%s (A);' % op['ext']); Rl()
    w('\t\t\t\texception\n\t\t\t\t\twhen others =>\n\t\t\t\t\t\tAUTRES (8 + RG) := AUTRES (8 + RG) + 1;\n\t\t\t\tend;')
    w('\t\t\t\tif E < AVANT or E > TOTAL then\n\t\t\t\t\tHORS (RG) := HORS (RG) + 1;\n\t\t\t\tend if;')
    w('\t\t\t\tAVANT := E;\n\t\t\t\tdelay 0.0;\n\t\t\tend loop;\n\t\tend LECTEUR;')
    w('\tbegin\n\t\tfor X in PS\'RANGE loop\n\t\t\tPS (X).DEPART (X);\n\t\tend loop;')
    w('\t\tfor X in LS\'RANGE loop\n\t\t\tLS (X).DEPART (X);\n\t\tend loop;\n\tend;')
    # ---------------- controle de la phase 1
    w('\tE1 := I.%s (A);' % op['ext'])
    if fam == 'string':
        w('\tfor X in 1 .. I.Length_Of (A) loop\n\t\tV := I.Item_Of (A, X);\n\t\tN1 := N1 + 1; S1 := S1 + V;\n\t\tNOTER_ORDRE (V);\n\tend loop;')
    elif seq:
        w('\tI.Copy (A, B);')
        w('\twhile not %s loop' % op['vide'].format(o='B'))
        w('\t\tV := %s;\n\t\t%s' % (op['tete'].format(o='B'), op['ret'].format(o='B')))
        w('\t\tN1 := N1 + 1; S1 := S1 + V;')
        if op.get('ordre') != 'SANS_OBJET': w('\t\tNOTER_ORDRE (V);')
        w('\tend loop;')
    else:
        w('\tfor X in 1 .. P loop\n\t\tfor Y in 1 .. NOMBRE (X) loop\n\t\t\tV := VALEUR (X, Y);')
        w('\t\t\tif %s then\n\t\t\t\tN1 := N1 + 1; S1 := S1 + V;\n\t\t\tend if;' % op['juste'].format(v='V'))
        w('\t\tend loop;\n\tend loop;')
    ordre = 'BOOLEAN\'IMAGE (ORDRE)' if seq and op.get('ordre') != 'SANS_OBJET' else '"SANS_OBJET"'
    w('\tTEXT_IO.PUT_LINE ("%s phase 1 : etendue " & BOOLEAN\'IMAGE (E1 = TOTAL) & " ; contenu "\n\t\t& BOOLEAN\'IMAGE (N1 = TOTAL and S1 = SOMME_ATTENDUE)'
      ' & " ; ordre " & %s);' % (n, ordre))
    w('\tTEXT_IO.PUT_LINE ("%s phase 1 : lectures hors bornes" & INTEGER\'IMAGE (SOMME (HORS)) & " ; autres exceptions" & INTEGER\'IMAGE (SOMME (AUTRES)));' % n)
    w('\tAUTRES := (others => 0);')
    # ---------------- phase 2
    w('\tdeclare\t\t\t\t\t\t\t\t\t-- phase 2 : retraits concurrents')
    w('\t\ttask type CONSOMMATEUR is\n\t\t\tentry DEPART (RANG : in INTEGER);\n\t\tend CONSOMMATEUR;')
    w('\t\tCS : array (1 .. C) of CONSOMMATEUR;')
    w('\t\ttask body CONSOMMATEUR is\n\t\t\tRG, V, XX : INTEGER := 0;\n\t\t\tFINI : BOOLEAN := FALSE;\n\t\tbegin')
    w('\t\t\taccept DEPART (RANG : in INTEGER) do\n\t\t\t\tRG := RANG;\n\t\t\tend DEPART;')
    if guarde and seq:
        w('\t\t\tloop\n\t\t\t\tI.Seize (A);\n\t\t\t\tbegin')
        w('\t\t\t\t\tif %s then\n\t\t\t\t\t\tFINI := TRUE;\n\t\t\t\t\telse' % op['vide'].format(o='A'))
        w('\t\t\t\t\t\tV := %s;\n\t\t\t\t\t\tdelay 0.0;\n\t\t\t\t\t\t%s' % (op['tete'].format(o='A'), op['ret'].format(o='A')))
        w('\t\t\t\t\t\tOK (RG) := OK (RG) + 1; SOM (RG) := SOM (RG) + V;\n\t\t\t\t\tend if;')
        w('\t\t\t\texception\n\t\t\t\t\twhen others =>\n\t\t\t\t\t\tAUTRES (RG) := AUTRES (RG) + 1; FINI := TRUE;\n\t\t\t\tend;')
        w('\t\t\t\tI.Release (A);\n\t\t\t\texit when FINI;\n\t\t\t\tdelay 0.0;\n\t\t\tend loop;')
    elif seq:
        w('\t\t\tloop\n\t\t\t\tbegin\n\t\t\t\t\t%s\n\t\t\t\t\tOK (RG) := OK (RG) + 1;' % op['ret'].format(o='A'))
        w('\t\t\t\texception\n\t\t\t\t\twhen I.%s =>\n\t\t\t\t\t\tECHECS (RG) := ECHECS (RG) + 1;\n\t\t\t\t\t\texit;' % op['echec'])
        w('\t\t\t\t\twhen others =>\n\t\t\t\t\t\tAUTRES (RG) := AUTRES (RG) + 1;\n\t\t\t\t\t\texit;\n\t\t\t\tend;\n\t\t\t\tdelay 0.0;\n\t\t\tend loop;')
    else:
        w('\t\t\tfor X in 1 .. P loop\n\t\t\t\tXX := (X + RG - 2) mod P + 1;\t\t\t\t-- chacun commence ailleurs')
        w('\t\t\t\tfor J in 1 .. NOMBRE (XX) loop\n\t\t\t\t\tV := VALEUR (XX, J);')
        if guarde:
            w('\t\t\t\t\tI.Seize (A);\n\t\t\t\t\tbegin')
            w('\t\t\t\t\t\tif %s then\n\t\t\t\t\t\t\tdelay 0.0;\n\t\t\t\t\t\t\t%s' % (op['membre'].format(v='V'), op['ret'].format(v='V')))
            w('\t\t\t\t\t\t\tOK (RG) := OK (RG) + 1; SOM (RG) := SOM (RG) + V;\n\t\t\t\t\t\tend if;')
            w('\t\t\t\t\texception\n\t\t\t\t\t\twhen others =>\n\t\t\t\t\t\t\tAUTRES (RG) := AUTRES (RG) + 1;\n\t\t\t\t\tend;\n\t\t\t\t\tI.Release (A);')
        else:
            w('\t\t\t\t\tbegin\n\t\t\t\t\t\t%s\n\t\t\t\t\t\tOK (RG) := OK (RG) + 1;' % op['ret'].format(v='V'))
            w('\t\t\t\t\texception\n\t\t\t\t\t\twhen I.%s =>\n\t\t\t\t\t\t\tECHECS (RG) := ECHECS (RG) + 1;' % op['echec'])
            w('\t\t\t\t\t\twhen others =>\n\t\t\t\t\t\t\tAUTRES (RG) := AUTRES (RG) + 1;\n\t\t\t\t\tend;')
        w('\t\t\t\t\tif J mod 2 = 0 then\n\t\t\t\t\t\tdelay 0.0;\n\t\t\t\t\tend if;\n\t\t\t\tend loop;\n\t\t\tend loop;')
    w('\t\tend CONSOMMATEUR;')
    w('\tbegin\n\t\tfor X in CS\'RANGE loop\n\t\t\tCS (X).DEPART (X);\n\t\tend loop;\n\tend;')
    if guarde:
        echecs, somme = '"SANS_OBJET"', 'BOOLEAN\'IMAGE (SOMME (SOM) = SOMME_ATTENDUE)'
    else:
        echecs = 'BOOLEAN\'IMAGE (SOMME (ECHECS) = %s)' % ('C' if seq else '(C - 1) * TOTAL')
        somme = '"SANS_OBJET"'
    w('\tTEXT_IO.PUT_LINE ("%s phase 2 : retraits " & BOOLEAN\'IMAGE (SOMME (OK) = TOTAL) & " ; echecs " & %s\n\t\t& " ; somme " & %s);' % (n, echecs, somme))
    w('\tTEXT_IO.PUT_LINE ("%s phase 2 : vide " & BOOLEAN\'IMAGE (%s) & " ; autres exceptions" & INTEGER\'IMAGE (SOMME (AUTRES)));' % (n, op['vide'].format(o='A')))
    w('\tTEXT_IO.PUT_LINE ("INFO %s retraits par consommateur :" & INTEGER\'IMAGE (OK (1)) & INTEGER\'IMAGE (OK (2)));' % n)
    w('\tTEXT_IO.PUT_LINE ("%s FIN");' % n); w('end %s;' % n)
    return (n, a['nom'], fam + '_' + forme, '\n'.join(L) + '\n')

if __name__ == '__main__':
    src, dest = sys.argv[1], sys.argv[2]; voulues = [x.lower() for x in sys.argv[3:]]
    os.makedirs(dest, exist_ok=True); liste = open(os.path.join(dest, 'liste.tsv'), 'w'); k = 0; n = 0
    for f in sorted(x for x in os.listdir(src) if x.endswith('.1.ada')):
        k += 1
        r = generer(src, f, k)
        if r is None: continue
        if r[0] == 'NON_GENERE': liste.write('X%03d\t%s\t\tNON_GENERE\t%s\n' % (k, f, r[1])); continue
        if voulues and r[2].split('_')[0] not in voulues: continue
        assert max(len(l.expandtabs(8)) for l in r[3].splitlines()) < 250, r[0]
        open(os.path.join(dest, r[0] + '.ada'), 'w').write(r[3]); n += 1
        liste.write('%s\t%s\t%s\tGENERE\t0\n' % (r[0], r[1], r[2]))
    print(n, 'programmes')
