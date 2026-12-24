#!/usr/bin/env python3
"""Inventar einer setup.sh aus dem Syntaxbaum von shfmt: inventar.py <sh> <json> -> <ausgabe>.json
Elemente (FUNC/TOP) decken jede Zeile genau einmal ab. Aufrufe und Variablen je Element mit Zeile."""
import json,sys,hashlib,re
src=open(sys.argv[1]).read(); L=src.split('\n'); n=src.count('\n')
T=json.load(open(sys.argv[2]))
def ln(p): return p['Line']
def lit(w):
    """Wort als Text, wenn es nur aus festen Teilen besteht, sonst None"""
    o=''
    for p in w.get('Parts',[]):
        t=p['Type']
        if t=='Lit': o+=p['Value']
        elif t=='SglQuoted': o+=p.get('Value','')
        elif t=='DblQuoted':
            for q in p.get('Parts',[]):
                if q['Type']!='Lit': return None
                o+=q['Value']
        else: return None
    return o
funcs={}
def finde(x):
    if isinstance(x,dict):
        if x.get('Type')=='FuncDecl': funcs[x['Name']['Value']]=(ln(x['Pos']),ln(x['End']))
        for v in x.values(): finde(v)
    elif isinstance(x,list):
        for v in x: finde(v)
finde(T)
WR={'env','timeout','sudo','xargs','exec','command','builtin','nohup'}
def neu(): return dict(calls=[],refs=[],read=set(),write=set(),local=set())
def geh(x,e):
    if isinstance(x,list):
        for v in x: geh(v,e)
        return
    if not isinstance(x,dict): return
    t=x.get('Type')
    if t=='CallExpr':
        for a in x.get('Assigns') or []:
            if a.get('Name'): e['write'].add(a['Name']['Value'])
        A=x.get('Args') or []
        if A:
            w=lit(A[0]); e['calls'].append((w if w is not None else '?'+src.encode()[A[0]['Pos']['Offset']:A[0]['End']['Offset']].decode(),ln(A[0]['Pos'])))
            for a in A[1:]:
                w2=lit(a)
                if w2 in funcs: e['refs'].append((w2,ln(a['Pos'])))
            if w in ('read','mapfile','readarray','printf','unset'):
                seen=False
                for i,a in enumerate(A[1:]):
                    w2=lit(a)
                    if w=='printf':
                        if w2=='-v': seen=True; continue
                        if seen and w2: e['write'].add(w2); break
                        continue
                    if w2 and re.fullmatch(r'[A-Za-z_]\w*',w2): e['write'].add(w2)
    elif t=='DeclClause':
        v=x['Variant']['Value']
        for a in x.get('Args') or []:
            if a.get('Name'):
                e['write'].add(a['Name']['Value'])
                if v in ('local','declare'): e['local'].add(a['Name']['Value'])
    elif t=='ParamExp':
        if x.get('Param'):
            nm=x['Param']['Value']
            if re.fullmatch(r'[A-Za-z_]\w*',nm): e['read'].add(nm)
    elif t in('WordIter',) and x.get('Name'): e['write'].add(x['Name']['Value'])
    elif t=='ArrayExpr': 
        for el in x.get('Elems') or []:
            w=lit(el['Value']) if el.get('Value') else None
            if w:
                for k in w.split():
                    if k in funcs: e['refs'].append((k,ln(el['Pos'])))
    if t in ('BinaryArithm','UnaryArithm','ParenArithm'):
        def ar(y):
            if isinstance(y,dict):
                if y.get('Type')=='Lit' or ('Value' in y and 'Parts' not in y):
                    if re.fullmatch(r'[A-Za-z_]\w*',str(y.get('Value',''))): e['read'].add(y['Value'])
        for k in('X','Y'):
            y=x.get(k)
            if isinstance(y,dict) and y.get('Type')=='Word':
                w=lit(y)
                if w and re.fullmatch(r'[A-Za-z_]\w*',w): e['read'].add(w)
    for k,v in x.items():
        if k!='Type': geh(v,e)
out=[]; end=0; cur=None
def schliesse():
    global cur
    if cur: out.append(cur); cur=None
for s in T['Stmts']:
    a,b=ln(s['Pos']),ln(s['End'])
    for r in s.get('Redirs') or []:
        if r.get('Hdoc'): b=max(b,ln(r['Hdoc']['End']))
    c=s.get('Cmd') or {}
    if c.get('Type')=='FuncDecl':
        schliesse(); e=neu(); geh(c['Body'],e); geh(s.get('Redirs'),e)
        out.append(dict(kind='FUNC',name=c['Name']['Value'],von=end+1,bis=b,code=a,**e)); end=b
    else:
        if cur is None: cur=dict(kind='TOP',name='',von=end+1,bis=b,code=a,**neu())
        geh(s,cur); cur['bis']=max(b,cur['bis']); end=cur['bis']
schliesse()
if end<n: out.append(dict(kind='TOP',name='(Dateiende)',von=end+1,bis=n,code=n,**neu()))
e=0
for o in out:
    assert o['von']==e+1,(o['name'],o['von'],e); e=o['bis']
    body='\n'.join(L[o['code']-1:o['bis']])
    kern=re.sub(r'\$\{(\w+|[@*#?$!-])\}',r'$\1','\n'.join(z.strip() for z in body.split('\n') if z.strip() and not z.strip().startswith('#')))
    o['sha']=hashlib.sha256(kern.encode()).hexdigest()[:16]; o['body']=body
    for k in('read','write','local'): o[k]=sorted(o[k])
assert e==n,(e,n)
json.dump(dict(zeilen=n,elemente=out),open(sys.argv[3],'w'))
print(sys.argv[1],'Zeilen',n,'FUNC',sum(o['kind']=='FUNC' for o in out),'TOP',sum(o['kind']=='TOP' for o in out),'Aufrufstellen',sum(len(o['calls']) for o in out),'dynamisch',sum(c[0].startswith('?') for o in out for c in o['calls']),'verschachtelte Funktionen',len(funcs)-sum(o['kind']=='FUNC' for o in out))
