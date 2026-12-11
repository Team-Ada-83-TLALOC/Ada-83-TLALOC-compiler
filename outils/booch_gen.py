#!/usr/bin/env python3
# booch_gen.py <src> <dest> : ecrit un programme d'essai par composant generique Booch (B03).
# Le programme instancie le composant ; pour chaque procedure generique qu'il declare, il l'instancie
# et l'appelle sur des objets par defaut.  Sortie : <dest>/Bnnn.ada et <dest>/liste.tsv
import sys, re, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booch_formels as B

STD = {'boolean':'BOOLEAN','positive':'POSITIVE','natural':'NATURAL','integer':'INTEGER','character':'CHARACTER','string':'STRING','float':'FLOAT'}

def params(txt):
    """'A, B : in T; C : out U' -> [(nom, mode, type)]"""
    out=[]
    for p in [x for x in txt.split(';') if x.strip()]:
        m=re.fullmatch(r'\s*([\w\s,]+?)\s*:\s*(in\s+out|in|out)?\s*([\w.]+)\s*(?::=.*)?',p,flags=re.I|re.S)
        if not m: return None
        mode=' '.join((m.group(2) or 'in').lower().split())
        for n in m.group(1).split(','): out.append((n.strip(),mode,m.group(3)))
    return out

class Echec(Exception): pass

def valeur(actuel, types_decl):
    a=actuel.upper()
    if a in ('INTEGER','PETIT','POSITIVE','NATURAL'): return '1'
    if a=='BOOLEAN': return 'FALSE'
    if a in ('FLOAT','FIXE'): return '1.0'
    if a=='CHARACTER': return "'A'"
    if a in types_decl: return types_decl[a]
    raise Echec('valeur de '+actuel)

def generer(nom_prog, texte):
    a=B.analyser(texte)
    if a is None: raise Echec('non generique')
    pk=a['nom']; decls=[]; corps=[]; assoc=[]; carte={}; types_decl={}; k=0
    def actuel(t):
        tl=t.lower()
        if tl in carte: return carte[tl]
        if tl in STD: return STD[tl]
        raise Echec('type inconnu '+t)
    for d in a['formels']:
        k+=1
        m=re.fullmatch(r'type (\w+) is (limited )?private',d,flags=re.I)
        if m: carte[m.group(1).lower()]='INTEGER'; assoc.append((m.group(1),'INTEGER')); continue
        m=re.fullmatch(r'type (\w+) is \(<>\)',d,flags=re.I)
        if m: carte[m.group(1).lower()]='PETIT'; assoc.append((m.group(1),'PETIT')); continue
        m=re.fullmatch(r'type (\w+) is range <>',d,flags=re.I)
        if m: carte[m.group(1).lower()]='INTEGER'; assoc.append((m.group(1),'INTEGER')); continue
        m=re.fullmatch(r'type (\w+) is digits <>',d,flags=re.I)
        if m: carte[m.group(1).lower()]='FLOAT'; assoc.append((m.group(1),'FLOAT')); continue
        m=re.fullmatch(r'type (\w+) is delta <>',d,flags=re.I)
        if m: carte[m.group(1).lower()]='FIXE'; assoc.append((m.group(1),'FIXE')); continue
        m=re.fullmatch(r'type (\w+) is array \((\w+)( range <>)?\) of (\w+)',d,flags=re.I)
        if m:
            t='TAB_%d'%k; idx=actuel(m.group(2)); elt=actuel(m.group(4))
            if m.group(3):
                decls.append('\ttype %s is array (%s range <>) of %s;'%(t,idx,elt))
                types_decl[t]='(1 .. 1 => %s)'%valeur(elt,types_decl)
            else:
                decls.append('\ttype %s is array (%s) of %s;'%(t,idx,elt))
                types_decl[t]='(others => %s)'%valeur(elt,types_decl)
            carte[m.group(1).lower()]=t; assoc.append((m.group(1),t)); continue
        m=re.fullmatch(r'type (\w+) is access (\w+)',d,flags=re.I)
        if m:
            t='ACC_%d'%k; decls.append('\ttype %s is access %s;'%(t,actuel(m.group(2))))
            types_decl[t]='null'; carte[m.group(1).lower()]=t; assoc.append((m.group(1),t)); continue
        m=re.fullmatch(r'(\w+) : (?:in )?(\w+)',d,flags=re.I)
        if m:
            t=actuel(m.group(2)); v='10' if t in ('POSITIVE','NATURAL') else valeur(t,types_decl)
            assoc.append((m.group(1),v)); continue
        m=re.fullmatch(r'with (function|procedure) ("?[\w<>=/&*+-]+"?)\s*(?:\((.*)\))?\s*(?:return (\w+))?\s*(?:is (?:<>|[\w.]+))?',d,flags=re.I)
        if m:
            fp=params(m.group(3) or '')
            if fp is None: raise Echec('profil '+d[:40])
            s='STUB_%d'%k; prof='; '.join('P%d : %s %s'%(i,mo,actuel(t)) for i,(n,mo,t) in enumerate(fp))
            prof=' (%s)'%prof if fp else ''
            if m.group(1).lower()=='function':
                r=actuel(m.group(4)); nm=m.group(2).lower()
                if r=='BOOLEAN' and len(fp)==2 and actuel(fp[0][2])==actuel(fp[1][2]) and actuel(fp[0][2]) in ('INTEGER','PETIT'):
                    op='<' if ('<' in nm or 'less' in nm) else '>' if ('>' in nm or 'greater' in nm) else '='
                    ret='P0 %s P1'%op
                elif r=='BOOLEAN' and nm.startswith(('is_null','is_done')): ret='TRUE'    # sinon un parcours ne termine pas
                else: ret=valeur(r,types_decl)
                corps.append('\tfunction %s%s return %s is\n\tbegin\n\t\treturn %s;\n\tend %s;'%(s,prof,r,ret,s))
            else:
                aff=''.join('\t\tP%d := %s;\n'%(i,valeur(actuel(t),types_decl)) for i,(n,mo,t) in enumerate(fp) if mo=='out')
                corps.append('\tprocedure %s%s is\n\tbegin\n%s\t\tnull;\n\tend %s;'%(s,prof,aff,s))
            assoc.append((m.group(2),s)); continue
        raise Echec('formel '+d[:50])
    # --- types declares par le paquetage, et ses procedures generiques
    vis=a['corps']; mp=re.search(r'\n\s*private\b',vis,flags=re.I)
    if mp: vis=vis[:mp.start()]
    disc={}
    for m in re.finditer(r'\btype\s+(\w+)\s*(\(([^)]*)\))?\s+is\b',vis,flags=re.I):
        nd=0
        if m.group(3):
            pp=params(m.group(3)); nd=len(pp) if pp else 1
        disc[m.group(1).lower()]=nd
    for m in re.finditer(r'\bsubtype\s+(\w+)\s+is\b',vis,flags=re.I): disc[m.group(1).lower()]=0
    def type_pk(t):
        tl=t.lower()
        if tl in disc: return 'I.'+t
        return actuel(t)
    iters=[]; ignores=0
    for m in re.finditer(r'\n\s*generic\s+((?:(?!\bgeneric\b).)*?);\s*procedure\s+(\w+)\s*(?:\(([^)]*)\))?\s*;',vis,flags=re.I|re.S):
        try:
            fs,_=B.decouper(m.group(1)+';'); stubs=[]; ass=[]
            for j,d in enumerate(fs):
                mm=re.fullmatch(r'with (function|procedure) (\w+)\s*(?:\((.*)\))?\s*(?:return (\w+))?',d,flags=re.I)
                if not mm: raise Echec('formel interne '+d[:40])
                fp=params(mm.group(3) or '')
                if fp is None: raise Echec('profil interne')
                prof='; '.join('P%d : %s %s'%(i,mo,type_pk(t)) for i,(n,mo,t) in enumerate(fp)); prof=' (%s)'%prof if fp else ''
                s='VOIR_%d_%d'%(len(iters),j)
                if mm.group(1).lower()=='function':
                    r=type_pk(mm.group(4)); stubs.append('\t\tfunction %s%s return %s is\n\t\tbegin\n\t\t\tVUS := VUS + 1;\n\t\t\treturn %s;\n\t\tend %s;'%(s,prof,r,valeur(r,types_decl),s))
                else:
                    aff=''.join('\t\t\tP%d := %s;\n'%(i,'TRUE' if type_pk(t)=='BOOLEAN' else valeur(type_pk(t),types_decl)) for i,(n,mo,t) in enumerate(fp) if mo=='out')
                    stubs.append('\t\tprocedure %s%s is\n\t\tbegin\n\t\t\tVUS := VUS + 1;\n%s\t\tend %s;'%(s,prof,aff,s))
                ass.append('%s => %s'%(mm.group(2),s))
            pp=params(m.group(3) or '')
            if pp is None: raise Echec('parametres')
            objs=[]
            for i,(n,mo,t) in enumerate(pp):
                tp=type_pk(t); nd=disc.get(t.lower(),0)
                if tp.startswith('I.'): init=''
                else: init=' := '+('10' if tp in ('POSITIVE','NATURAL') else valeur(tp,types_decl))
                objs.append('\t\tO_%d_%d : %s%s%s;'%(len(iters),i,tp,' ('+', '.join(['10']*nd)+')' if nd else '',init))
            iters.append((m.group(2),stubs,ass,objs,len(pp)))
        except Echec: ignores+=1
    # --- le programme
    L=['with TEXT_IO, %s;'%pk,'procedure %s is'%nom_prog,'\t-- B03 : %s'%pk,'\tsubtype PETIT is INTEGER range 1 .. 8;','\ttype FIXE is delta 0.01 range -100.0 .. 100.0;','\tVUS : NATURAL := 0;','\tEXC : NATURAL := 0;']
    L+=decls+corps
    L.append('\tpackage I is new %s%s;'%(pk,(' (\n\t\t'+',\n\t\t'.join('%s => %s'%x for x in assoc)+')') if assoc else ''))
    L.append('begin')
    if iters:
        L.append('\tdeclare')
        for it in iters: L+=it[3]
        for it in iters: L+=it[1]
        for n,it in enumerate(iters): L.append('\t\tprocedure ITER_%d is new I.%s (%s);'%(n,it[0],',\n\t\t\t'.join(it[2])))
        L.append('\tbegin')
        for n,it in enumerate(iters):
            args=', '.join('O_%d_%d'%(n,i) for i in range(it[4]))
            L+=['\t\tbegin','\t\t\tITER_%d%s;'%(n,' ('+args+')' if args else ''),'\t\texception','\t\t\twhen others => EXC := EXC + 1;','\t\tend;']
        L.append('\tend;')
    L.append('\tTEXT_IO.PUT_LINE ("%s VUS" & NATURAL\'IMAGE (VUS) & " EXC" & NATURAL\'IMAGE (EXC));'%nom_prog)
    L.append('end %s;'%nom_prog)
    return pk,'\n'.join(L)+'\n',len(iters),ignores

if __name__=='__main__':
    src,dest=sys.argv[1],sys.argv[2]; os.makedirs(dest,exist_ok=True)
    out=open(dest+'/liste.tsv','w'); n=0
    for f in sorted(glob.glob(src+'/*.1.ada')):
        n+=1; N='B%03d'%n; texte=open(f,errors='replace').read()
        try:
            pk,prog,ni,ig=generer(N,texte); open('%s/%s.ada'%(dest,N),'w').write(prog)
            out.write('%s\t%s\t%s\tGENERE\t%d\t%d\n'%(N,os.path.basename(f),pk,ni,ig))
        except Echec as e:
            out.write('%s\t%s\t\tNON_GENERE\t0\t0\t%s\n'%(N,os.path.basename(f),e))
