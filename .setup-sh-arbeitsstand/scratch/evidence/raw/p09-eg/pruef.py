import json,re,collections,os
Z=open('eg/neu.sh').read().split('\n'); L={x.strip() for x in Z}
G={}
for n in range(1,9):
    for b in open(f'eg/gruppen-{n}.md').read().split('## ')[1:]:
        m=re.match(r'(EG-\d+) \((U-\d+)\)',b); G[m[1]]=(m[2],re.search('Verhalten: (.*)',b)[1],len(re.findall(r'^- S\d+:',b,re.M)))
E={}
for n in range(1,9):
    p=f'eg/erg-{n}.jsonl'
    if os.path.exists(p):
        for l in open(p):
            d=json.loads(l); assert d['eg'] not in E; E[d['eg']]=d
if __name__=='__main__':
    print('fehlt',[g for g in G if g not in E],'Stellenzahl falsch',[g for g in E if len(E[g]['stellen'])!=G[g][2]])
    q=[(g,s['s']) for g,d in E.items() for s in d['stellen'] if s['status']!='entfallen' and s['zitat'].strip() not in L]
    print('Zitat fehlt',q)
    print(collections.Counter(s['status'] for d in E.values() for s in d['stellen']))
    o=[g for g,d in E.items() if any(s['status']=='offen' for s in d['stellen'])]
    print('Gruppen offen',len(o),'davon mit J',[g for g in o if 'J-' in G[g][1]])
