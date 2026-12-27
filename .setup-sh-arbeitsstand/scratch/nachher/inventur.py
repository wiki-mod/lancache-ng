#!/usr/bin/env python3
# What: writes the inventory of the finished setup.sh
# Why: the acceptance table needs every line and function
import re,sys,csv,collections
src=open(sys.argv[1]).read().split('\n')
if src[-1]=='': src.pop()
old={r['symbol']:r for r in csv.DictReader(open(sys.argv[2]),delimiter='\t',quoting=csv.QUOTE_NONE)}
capfile=dict(l.rstrip('\n').split('\t')[:2] for l in open(sys.argv[3]) if '\t' in l) if len(sys.argv)>3 else {}
F=[];i=0
while i<len(src):
    m=re.match(r'^([a-zA-Z_]\w*)\(\) *[{(]',src[i])
    if m:
        j=i
        if not re.search(r'[})]\s*$',src[i]) or src[i].rstrip().endswith('{') or src[i].rstrip().endswith('('):
            j=i+1; here=None
            while True:
                l=src[j]
                if here:
                    if l.strip()==here: here=None
                else:
                    h=re.search(r"<<-?[\"']?([A-Z_]{3,})[\"']?",l)
                    if h and '<<<' not in l: here=h[1]
                    elif l in('}',')'): break
                j+=1
        k=i
        while k>0 and src[k-1].startswith('#'): k-=1
        F.append((m[1],k,i,j)); i=j+1
    else: i+=1
names={f[0] for f in F}
def strip(l):
    if re.match(r'\s*#',l): return ''
    return l
rows=[];pos=0;n=0
def words(t): return re.findall(r'(?<![\w$.{/-])([A-Za-z_]\w*)(?![\w=(-])',t)
def info(a,b,name=None):
    t='\n'.join(strip(l) for l in src[a:b+1])
    calls=sorted({w for w in words(t) if w in names and w!=name})
    loc=set()
    for m in re.finditer(r'\blocal\b((?: -\w+)*)((?:[ \t]+[A-Za-z_]\w*(?:=(?:"(?:[^"\\]|\\.)*"|\$\([^)]*\)|\([^)]*\)|[^\s;"]*)*)?)+)',t):
        loc|=set(re.findall(r'(?:^|\s)([A-Za-z_]\w*)(?==|\s|$)',m[2]))
    wr=set(re.findall(r'(?m)(?:^|[;&|({]|\bthen|\bdo|\belse|\breadonly|\bexport)\s*(?:-\w+ )*([A-Z_]\w*)(?:\[[^\]]*\])?\+?=',t))-loc
    rd=set(re.findall(r'\$\{?[#!]?([A-Z][A-Z0-9_]{2,})',t))-loc
    return calls,sorted(loc),sorted(wr),sorted(rd)
def cm(a,b):
    w=y=r=''
    for l in src[a:b]:
        if l.startswith('# What: ') and not w: w=l[8:]
        if l.startswith('# Why: ') and not y: y=l[7:]
        if l.startswith('# From: ') and not r: r=l[8:]
    return w,y,r
def add(kind,a,b,sym,w,y,r,name=None):
    global n; n+=1
    c,lo,wr,rd=info(a,b,name)
    rows.append(dict(id=f'N-{n:04d}',kind=kind,line_from=a+1,line_to=b+1,symbol=sym,what=w,why=y,source=r,calls=' '.join(c),callers='',globals_read=' '.join(rd),globals_written=' '.join(wr),locals=' '.join(lo),before=(old[sym]['id'] if sym in old else 'neu'),capability=capfile.get(sym,old[sym]['capability'].split(';')[0] if sym in old else '?')))
def top(a,b):
    if a>b or not any(l.strip() for l in src[a:b+1]): 
        if a<=b and rows: rows[-1]['line_to']=b+1
        return
    cuts=[k for k in range(a+1,b+1) if src[k].startswith('# What: ') and not src[k-1].startswith('#')]
    if cuts:
        for u,v in zip([a]+cuts,[c-1 for c in cuts]+[b]): top1(u,v)
    else: top1(a,b)
def top1(a,b):
    if not any(l.strip() for l in src[a:b+1]):
        if rows: rows[-1]['line_to']=b+1
        return
    x=next((k for k in range(a,b+1) if src[k].startswith('# What: ')),a)
    w,y,r=cm(x,min(x+3,b+1)); add('TOP',a,b,f'(Kopfteil ab Zeile {a+1})',w,y,r)
for name,k,i,j in F:
    top(pos,k-1); w,y,r=cm(k,i); add('FN',k,j,name,w,y,r,name); pos=j+1
top(pos,len(src)-1)
callers=collections.defaultdict(list)
for r in rows:
    for c in r['calls'].split(): callers[c].append(r['symbol'] if r['kind']=='FN' else f"Z{r['line_from']}")
for r in rows: r['callers']=' '.join(callers.get(r['symbol'],[]))
cov=sum(r['line_to']-r['line_from']+1 for r in rows)
w=csv.DictWriter(open('inventory-nachher.tsv','w',newline=''),rows[0].keys(),delimiter='\t',lineterminator='\n',quoting=csv.QUOTE_NONE,escapechar='\\'); w.writeheader(); w.writerows(rows)
fn=[r for r in rows if r['kind']=='FN']
print('Zeilen',len(src),'abgedeckt',cov,'lueckenlos',all(rows[k]['line_to']+1==rows[k+1]['line_from'] for k in range(len(rows)-1)))
print('Funktionen',len(fn),'davon schon vorher',sum(r['before']!='neu' for r in fn),'neu',sum(r['before']=='neu' for r in fn),'TOP',len(rows)-len(fn))
print('ohne Aufrufer:',[r['symbol'] for r in fn if not r['callers']])
print('ohne Kommentar:',[r['symbol'] for r in fn if not (r['what'] and r['why'])])
print('ohne Faehigkeit:',sum(r['capability']=='?' for r in fn))
print('entfallen gegenueber vorher:',sorted(s for s in old if re.fullmatch(r'\w+',s) and old[s]['kind'].startswith('F') and s not in names))
