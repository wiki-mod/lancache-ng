# What: lists repeated code lines and blocks of setup.sh
# Why: equal steps with other names hide in long files
import re,sys,collections
L=open(sys.argv[1]).read().split('\n'); fn=None; out=[]; here=None
for n,l in enumerate(L,1):
    m=re.match(r'^(\w+)\(\)',l)
    if here:
        if l.strip()==here: here=None
        continue
    if m: fn=m[1]
    h=re.search(r"(?<!<)<<-?[\"']?([A-Z_]{3,})[\"']?",l)
    if h: here=h[1]
    t=re.sub(r'\s+',' ',l.strip())
    if not t or t.startswith('#'): continue
    out.append((n,fn,t))
    if l=='}': fn='(Kopfteil)'
def norm(t):
    names={}
    def f(m):
        return '$'+names.setdefault(m[1],'v%d'%len(names))
    t=re.sub(r'\$\{([A-Za-z_]\w*)\}',f,t); t=re.sub(r'\$([A-Za-z_]\w*)',f,t)
    t=re.sub(r'^(local )?(\w+)=',lambda m:(m[1] or '')+'X=',t); return t
N=[(n,f,norm(t),t) for n,f,t in out]
c=collections.defaultdict(list)
for n,f,t,o in N:
    if len(t)>=48: c[t].append((n,f,o))
print('== EINZELZEILEN'); 
for t,v in sorted(c.items(),key=lambda x:-len(x[1])*len(x[0])):
    if len(v)>1 and len({f for _,f,_ in v}|{n for n,_,_ in v})>1: print(len(v),[n for n,_,_ in v][:9],v[0][2][:135])
print('== BLOECKE'); done=set()
for size in range(12,2,-1):
    b=collections.defaultdict(list)
    for i in range(len(N)-size):
        k='\n'.join(x[2] for x in N[i:i+size])
        if sum(len(x[2])>14 for x in N[i:i+size])>=3: b[k].append(i)
    for k,v in b.items():
        v=[i for i in v if not any(j in done for j in range(i,i+size))]
        if len(v)>1:
            print(size,[(N[i][0],N[i][1]) for i in v]); print('    '+k.replace('\n','\n    ')[:420])
            for i in v: done|=set(range(i,i+size))
