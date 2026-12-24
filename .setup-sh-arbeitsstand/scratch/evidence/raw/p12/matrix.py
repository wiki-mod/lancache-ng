#!/usr/bin/env python3
"""matrix.py <alt-inv.json> <neu-inv.json> <alt.sh> <neu.sh> <inventory.tsv> <leser.jsonl> <ausgabeordner>
Schreibt inventar-neu.tsv (jede Zeile der neuen setup.sh genau einmal) und verlustfreiheit.tsv (jede Baseline-Funktion)."""
import sys,json,csv,re
ai,ni,asrc,nsrc,tsv,les,out=sys.argv[1:]
A=json.load(open(ai)); N=json.load(open(ni))
def body(p,e):
    z=open(p).read().split('\n')[e['von']-1:e['bis']]
    z=[re.sub(r'\$\{(\w+)\}',r'$\1',x.strip()) for x in z if x.strip() and not x.strip().startswith('#')]
    return '\n'.join(z)
af={e['name']:e for e in A['elemente'] if e['kind']=='FUNC'}; nf={e['name']:e for e in N['elemente'] if e['kind']=='FUNC'}
B={}
for r in csv.DictReader(open(tsv),delimiter='\t',quoting=csv.QUOTE_NONE):
    if r['kind']=='FUNC': B[r['symbol'].rstrip('()')]=r
R={}
for l in open(les):
    d=json.loads(l)
    if d.get('type')=='result':
        for f in d['result']['funktionen']: R[f['name']]=f
U=dict(l.rstrip('\n').split('\t') for l in open(out+'/bewertung.tsv'))
for l in open(out+'/eigene.tsv'):  # nach der Lesung vom Koordinator geändert oder neu
    n,v,c,w=l.rstrip('\n').split('\t'); R[n]=dict(verhalten=v,faehigkeit=c,begruendung=w,unterschied=w,verloren='')
callers={}
for e in N['elemente']:
    for c,_ in e['calls']+e['refs']: callers.setdefault(c,set()).add(e['name'] or 'TOP')
fehl=[]; zeilen=0; Z=[]; prev=0
I={'exit_on_signal':'on_exit (trap)','let_units_start':'Zeile via=(...)','run_without_operation_lock':'Zeile via=(...)'}  # Aufruf über Trap-Text oder Array, von Hand gelesen
for i,e in enumerate(N['elemente'],1):
    assert e['von']==prev+1,(prev,e['von'],e['name']); prev=e['bis']; zeilen+=e['bis']-e['von']+1
    n=e['name']; own={c for c,_ in e['calls']+e['refs'] if c in nf}
    if e['kind']=='TOP': st,beh,cap,why='TOP','Hauptteil: Konstanten, Einstieg oder Ablauf der Befehle','-','Einstieg'
    elif n in af and body(asrc,af[n])==body(nsrc,e):
        b=B.get(n); st='gleich'
        beh,cap,why=(b['behavior'],b['capability'],b['id']) if b else ('','','')
        if not b: fehl.append('ohne Baseline-Zeile '+n)
    else:
        st='geaendert' if n in af else 'neu'; r=R.get(n)
        if r: beh,cap,why=r['verhalten'],r['faehigkeit'],r['begruendung']
        elif n in B: beh,cap,why=B[n]['behavior'],B[n]['capability'],B[n]['id']; fehl.append('nur Baseline-Zeile '+n)
        else: beh=cap=why=''; fehl.append('ungelesen '+n)
    ca=sorted(callers.get(n,())) if n else []
    if n in I: ca.append(I[n])
    if e['kind']=='FUNC' and not [c for c in ca if c!=n]: fehl.append('ohne Aufrufer '+n)
    Z.append([f'N-{i:04}',e['kind'],e['von'],e['bis'],n,st,beh,cap,why,';'.join(sorted(own)),';'.join(ca),';'.join(e['read']),';'.join(e['write'])])
assert prev==N['zeilen'],(prev,N['zeilen'])
sauber=lambda v:str(v).replace('\t',' ').replace('\n',' ')
def schreibe(p,k,zz):
    with open(p,'w') as f:
        f.write('\t'.join(k)+'\n')
        for z in zz: f.write('\t'.join(map(sauber,z))+'\n')
schreibe(out+'/inventar-neu.tsv',['id','art','von','bis','name','stand','verhalten','faehigkeit','begruendung','ruft','aufrufer','liest','schreibt'],Z)
V=[]
for n,e in sorted(af.items(),key=lambda x:x[1]['von']):
    b=B.get(n,{}); r=R.get(n)
    if n in nf: st='gleich' if body(asrc,e)==body(nsrc,nf[n]) else 'geaendert'
    else: st='entfallen'
    if st!='gleich' and not r and n not in U: fehl.append('Verlust ungelesen '+n)
    lost=(r or {}).get('verloren','')
    if lost and n not in U: fehl.append('ohne Urteil '+n)
    V.append([b.get('id',''),n,b.get('capability',''),st,(r or {}).get('unterschied',''),lost,U.get(n,'')])
schreibe(out+'/verlustfreiheit.tsv',['id','baseline','faehigkeit','stand','unterschied','entfallenes_verhalten','urteil'],V)
for n,r in R.items():
    if r['verloren'] and n not in U and 'ohne Urteil '+n not in fehl: fehl.append('ohne Urteil '+n)
from collections import Counter
print('Zeilen',zeilen,Counter(z[5] for z in Z),'Baseline',Counter(v[3] for v in V)); print(len(fehl),*fehl,sep='\n')
