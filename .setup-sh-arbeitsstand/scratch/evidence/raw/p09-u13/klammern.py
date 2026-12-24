import json,re,sys
src,js,out=sys.argv[1:4]
L=open(src,newline='').read().split('\n'); R=[]
for c in json.load(open(js))['comments']:
    if c['code']==2250:
        for r in c['fix']['replacements']:
            assert r['line']==r['endLine']; R.append((r['line'],r['column'],r['endColumn'],r['replacement']))
for l,c,e,t in sorted(set(R),key=lambda x:(x[0],x[1],x[2]),reverse=True):
    s=L[l-1]; assert t in('}','${') and s[c-1:e-1] in('','$'),(l,c,e,t,s); L[l-1]=s[:c-1]+t+s[e-1:]
a=open(src,newline='').read(); b='\n'.join(L)
n=lambda s: re.sub(r'\$\{([A-Za-z_][A-Za-z0-9_]*|[0-9@*#?!$-])\}',r'$\1',s)
assert n(a)==n(b); open(out,'w',newline='').write(b); print('nur Klammern ergänzt:',len(R)//2)
