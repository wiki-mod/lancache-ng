"""Doppelte Befehlsfolgen und Fehlertexte in verschiedenen Funktionen. doppelt.py <setup.sh>
Normiert Variablen und Zahlen; meldet Fenster aus 2 logischen Zeilen und gleiche Texte. Ersetzt kein Urteil."""
import re,sys
from collections import defaultdict
L=open(sys.argv[1]).read().split('\n')
fn=None;log=[];buf='';start=0
for i,l in enumerate(L,1):
    m=re.match(r'^([a-z_]\w*)\(\) *\{',l)
    if m: fn=m[1]; continue
    t=l.strip()
    if l=='}': fn=None
    if not t or t.startswith('#') or not fn: continue
    if not buf: start=i
    if t.endswith('\\'): buf+=t[:-1].strip()+' '; continue
    buf+=t
    log.append((fn,start,buf)); buf=''
# zweite Zeile mit || oder && gehört zur ersten
z=[]
for f,n,t in log:
    if z and z[-1][0]==f and re.match(r'(\|\||&&)',t): z[-1]=(f,z[-1][1],z[-1][2]+' '+t)
    else: z.append((f,n,t))
def norm(t):
    t=re.sub(r'\$\{[^{}]*\}|\$\w+|\$[@#?*]','V',t); t=re.sub(r'^(local )?\w+=','X=',t); return re.sub(r'\s+',' ',t)
W=defaultdict(list)
triv=re.compile(r'^(local .*|fi|done|else|esac|;;|return.*|then|do|\w+\+\+|\}|\)|break|continue|shift.*)$')
for a,b in zip(z,z[1:]):
    if a[0]!=b[0] or triv.match(a[2]) or triv.match(b[2]): continue
    k=norm(a[2])+' ¦ '+norm(b[2])
    if len(k)>=60: W[k].append(f'{a[0]}:{a[1]}')
E=defaultdict(list)
for f,n,t in z:
    for m in re.finditer(r'\b(?:die|print_error) "([^"]{12,})"',t): E[norm(m[1])].append(f'{f}:{n}')
def out(T,D):
    r=[(k,v) for k,v in D.items() if len({x.split(':')[0] for x in v})>1]
    print(f'== {T}: {len(r)}')
    for k,v in sorted(r,key=lambda x:-len(x[1])): print(len(v),k[:230],'\n     ',' '.join(v[:9]))
out('Folgen',W); out('Fehlertexte',E)
