import re,subprocess
def fs(t):
    o={};s=None;L=t.split('\n')
    for i,l in enumerate(L,1):
        m=re.match(r'([A-Za-z_]\w*)\(\)\s*[{(]',l)
        if m and s is None:
            s=(m[1],i)
            if re.search(r'[})]\s*$',l) and not l.rstrip().endswith(('{','(')): o[m[1]]=(i,i);s=None
        elif s and re.match(r'^[})]',l): o[s[0]]=(s[1],i);s=None
    return o,L
a,_=fs(subprocess.run(['git','show','65a77979:setup.sh'],capture_output=True,text=True).stdout)
b,L=fs(open('setup.sh',encoding='utf-8').read())
src='\n'.join(L); n=0;z=0
for k,(x,y) in sorted(b.items(),key=lambda v:v[1]):
    if k in a: continue
    st=[i for i,l in enumerate(L,1) if i!=x and not l.lstrip().startswith('#') and re.search(r'(?<![\w-])'+k+r'(?![\w-])',l)]
    if len(st)!=1: continue
    n+=1; z+=y-x+1
    c=next((f for f,(p,q) in b.items() if p<=st[0]<=q),'Hauptteil')
    print(f'##### {k} {x}-{y}  Aufruf {st[0]} in {c}: {L[st[0]-1].strip()[:110]}')
    print('\n'.join(L[x-1:y]))
print(n,'Funktionen',z,'Zeilen')
