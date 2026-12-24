import sys,json,re
J=sys.argv[1]; T=J.rsplit('/',1)[0]
ber=[];urt=[]
for l in open(J):
    d=json.loads(l)
    if d['type']!='result' or not d['result']: continue
    r=d['result']
    if 'funde' in r: ber.append(r)
    if 'urteile' in r:
        s=open(f"{T}/agent-{d['agentId']}.jsonl").read(); m=re.search(r'Funde zu neu\.sh Zeile (\d+)',s); urt.append((int(m[1]),r))
def von(b): return min((f['zeile_neu'] for f in b['funde']),default=0)
G=[1,2245,4502,6532,8931,11200,13407]
for v,u in sorted(urt,key=lambda x:x[0]):
    i=G.index(v); b=max(ber,key=lambda b:sum(G[i]<=f['zeile_neu']<G[i+1] for f in b['funde']))
    print('\n##',v)
    for x in u['urteile']:
        f=b['funde'][x['nr']]
        print(f"{'HÄLT ' if x['haelt'] else 'fällt'}{'' if x['vorschlag_richtig'] else ' (Vorschlag falsch)'} {f['art']} {f['zeile_neu']} {f['funktion'][:60]}: {x['begruendung'][:420 if x['haelt'] else 160]}\n      V: {f['vorschlag'][:300] if x['haelt'] else ''}")
    for f in u['zusaetzlich']: print('ZUSATZ',f['art'],f['zeile_neu'],f['funktion'],f['befund'][:400],'|| V:',f['vorschlag'][:250])
