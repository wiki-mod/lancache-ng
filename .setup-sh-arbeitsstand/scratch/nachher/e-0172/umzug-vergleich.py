import re
d='evidence/raw/p13/umzug/'
def n(p):
    o=[]
    for l in open(d+p,encoding='utf-8',errors='replace'):
        l=re.sub(r'\x1b\[[0-9;]*m','',l); l=re.sub(r'\d{8}T\d{6}Z','ZEIT',l)
        l=re.sub(r'\d{4}-\d\d-\d\d([T ][0-9:.]+(\+00:00|Z)?)?','ZEIT',l); l=re.sub(r'\b\d+ ?s\b','Ns',l)
        if 'stay in: lancache-ng_' in l: l=' '.join(sorted(l.split()))+'\n'
        o.append(l)
    return o
for t in '1234':
    a,b=n(f'24d19d47-teil{t}.txt'),n(f'8fcb7482-teil{t}.txt')
    x=[(p,q) for p,q in zip(a,b) if p!=q]
    print('teil'+t,len(a),len(b),'ungleich:',len(x))
    for p,q in x[:6]: print('  -',p.strip()[:260]); print('  +',q.strip()[:260])
