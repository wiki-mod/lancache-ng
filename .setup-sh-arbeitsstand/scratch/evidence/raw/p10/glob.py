import json,re,sys
sys.setrecursionlimit(100000)
def lies(n):
    T=json.load(open(n+'.json')); L=open(n+'.sh').read().split('\n'); d={}; funcs=[]; own={}
    def w(x,fn,loc):
        if isinstance(x,list):
            for y in x: w(y,fn,loc)
        elif isinstance(x,dict):
            t=x.get('Type')
            if t=='FuncDecl':
                fn=x['Name']['Value']; funcs.append((x['Pos']['Line'],x['End']['Line'],fn)); loc=set()
                def q(z):
                    if isinstance(z,list): [q(y) for y in z]
                    elif isinstance(z,dict):
                        if z.get('Type')=='DeclClause' and not any((a.get('Value',{}) or {}).get('Parts',[{}])[0].get('Value','').startswith('-g') for a in z.get('Args') or [] if not a.get('Name')):
                            for a in z.get('Args') or []:
                                if a.get('Name'): loc.add(a['Name']['Value'])
                        [q(v) for v in z.values()]
                q(x['Body'])
            for a in (x.get('Assigns') or [])+((x.get('Args') or []) if t=='DeclClause' else []):
                if isinstance(a,dict) and a.get('Name') and a['Name']['Value'] not in loc:
                    if t=='CallExpr' and x.get('Args'): continue
                    d.setdefault(a['Name']['Value'],[]).append((a['Name']['Pos']['Line'],fn))
            for k,v in x.items(): w(v,fn,loc)
    w(T,None,set()); return d,funcs,L
d,f,L=lies('cand'); da,fa,LA=lies('alt')
first=min(a for a,b,c in f); last=max(b for a,b,c in f); fa1=min(a for a,b,c in fa); fal=max(b for a,b,c in fa)
print('Kopf bis',first,'letzte Funktion',last)
for v,s in sorted(d.items(),key=lambda k:min(k[1])):
    tops=[l for l,fn in s if fn is None]; fns=sorted({fn for l,fn in s if fn})
    if not re.fullmatch('_?[A-Z][A-Z0-9_]*',v): continue
    if any(l<first for l in tops): continue
    mid=[l for l in tops if first<l<last]
    if not mid and tops and not fns: continue
    if not mid and tops and min(tops)>last: art='erst im Ablauf'
    elif mid: art='zwischen Funktionen'
    else: art='nur in Funktionen'
    alt='alt' if v in da else 'NEU'
    print(alt,art,v,tops[:2],fns[:4],sep=' | ')
