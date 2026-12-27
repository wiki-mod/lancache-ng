# python3 -I variablen.py <setup.sh> <namen-datei...>: Schreiber und Leser je Variable (Funktion bzw. Hauptteil)
import re,sys
L=open(sys.argv[1],encoding='utf-8').read().split('\n'); names=sorted({n for f in sys.argv[2:] for n in open(f).read().split()})
fn=[];cur='Hauptteil'
for l in L:
    m=re.match(r'^([A-Za-z_]\w*)\(\) [({]',l)
    if m: cur=m[1]
    fn.append(cur)
    if re.match(r'^[})]',l): cur='Hauptteil'
print('Variable\tSchreiber\tLeser\tHinweis')
for n in names:
    w,r,o=set(),set(),set()
    for l,f in zip(L,fn):
        if l.lstrip().startswith('#') or not re.search(r'\b'+n+r'\b',l): continue
        a=re.search(r'(^|[\s;(])'+n+r'(\[[^]]*\])?\+?=|\bunset\b.*\b'+n+r'\b|\b(read|mapfile)\b.*\b'+n+r'\b',l)
        u=re.search(r'\$\{?[#!]?'+n+r'\b|\(\(.*\b'+n+r'\b',l)
        if a:w.add(f)
        if u:r.add(f)
        if not a and not u:o.add(f)
    print(n,', '.join(sorted(w)) or '-',', '.join(sorted(r)) or '-','anders genannt in: '+', '.join(sorted(o)) if o else '',sep='\t')
