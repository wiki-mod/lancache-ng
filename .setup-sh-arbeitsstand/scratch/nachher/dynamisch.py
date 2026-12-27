# dynamisch.py <setup.sh>: Stellen, an denen ein Wert als Befehl läuft, und alle Ziele, die dort ankommen
import re,sys
L=open(sys.argv[1],encoding='utf-8').read().split('\n'); fn={}; cur='Hauptteil'; own=[]
for i,l in enumerate(L):
    m=re.match(r'([A-Za-z_]\w*)\(\)',l)
    if m: cur=m[1]; fn[cur]=i+1
    own.append(cur)
    if re.match(r'^[})]',l): cur='Hauptteil'
pat=re.compile(r'''(?:^|[;(]|&&|\|\||\bthen\b|\bif\b|\bif !|\buntil\b|\bwhile\b|\$\()\s*"\$(?:@|\{@:\d+\}|\{\w+(?:\[@\])?\})"''')
sites={}
in_case=0
for i,l in enumerate(L):
    s=l.strip()
    if s.startswith('#') or re.match(r'^"[^"]*"\)',s): continue
    m=pat.search(l)
    if not m: continue
    prev=L[i-1].rstrip()
    if prev.endswith('\\') and re.match(r'\s*"',l): continue   # Fortsetzung einer Argumentliste
    if re.search(r'\[\[[^\]]*$',l[:m.start()+2]) : continue      # Vergleich in [[ ]]
    sites.setdefault(own[i],[]).append((i+1,s))
print('## Stellen'); 
for f,v in sites.items():
    for n,s in v: print(f'{n}\t{f}\t{s[:110]}')
print('## Funktionsnamen, die als Argument übergeben werden')
use={}
for i,l in enumerate(L):
    s=l.strip()
    if s.startswith('#'): continue
    for m in re.finditer(r'(?<![\w$/{."-])([a-z_]\w+)(?![\w(=])',l):
        n=m[1]
        if n not in fn or n==own[i]: continue
        before=l[:m.start()].rstrip()
        if re.search(r'''(^|[;({!|]|&&|\bthen|\bdo|\belse|\bif|\buntil|\bwhile|\$\(|\w=\S*)$''',before) and not re.search(r'=\($',before): continue
        if before.count('"')%2 or before.count("'")%2: continue
        w=re.search(r'([A-Za-z_]\w*)(?: (?:"[^"]*"|\'[^\']*\'|\S+))*$',before)
        use.setdefault(n,[]).append((i+1,own[i],s[:120]))
for n,v in sorted(use.items()):
    for a in v: print(f'{n}\t{a[0]}\t{a[1]}\t{a[2]}')
