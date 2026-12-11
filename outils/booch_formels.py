# booch_formels.py : analyse la partie formelle generique d'une specification Ada 83 (sources Booch)
import re
def sans_commentaires(t): return re.sub(r'--.*','',t.replace('\r',''))
def decouper(s):
    """decoupe au ';' de profondeur de parentheses nulle"""
    out=[]; d=0; cur=''
    for c in s:
        if c=='(': d+=1
        elif c==')': d-=1
        if c==';' and d==0: out.append(' '.join(cur.split())); cur=''
        else: cur+=c
    return out, cur
def analyser(texte):
    s=sans_commentaires(texte)
    m=re.match(r'\s*((?:with\s+[\w.,\s]+;\s*|use\s+[\w.,\s]+;\s*)*)generic\b',s,flags=re.I)
    if not m: return None
    reste=s[m.end():]
    formels=[]
    while True:
        r=reste.lstrip()
        mu=re.match(r'(package|procedure|function)\s+(\w+)',r,flags=re.I)
        if mu: genre=mu.group(1).lower(); nom=mu.group(2); corps=r[mu.end():]; break
        # prochaine declaration jusqu'au ';' de profondeur 0
        d=0; i=0
        while i<len(r):
            c=r[i]
            if c=='(': d+=1
            elif c==')': d-=1
            elif c==';' and d==0: break
            i+=1
        formels.append(' '.join(r[:i].split())); reste=r[i+1:]
    return dict(genre=genre,nom=nom,formels=formels,corps=corps)
