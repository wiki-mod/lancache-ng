# python3 -I suche20.py <setup.sh> <suche20.tsv> <ziel>: Treffer je Fähigkeit mit umgebender Funktion; Kommentare zählen nicht
import re,sys
L=open(sys.argv[1],encoding='utf-8').read().split('\n'); fn=[];cur='Hauptteil'
for l in L:
    m=re.match(r'^([A-Za-z_]\w*)\(\) [({]',l)
    if m: cur=m[1]
    fn.append(cur)
    if re.match(r'^[})]',l): cur='Hauptteil'
out=open(sys.argv[3],'w',encoding='utf-8')
for r in open(sys.argv[2],encoding='utf-8'):
    nr,cap,_,own,pat=r.rstrip('\n').split('\t'); o=set(own.split()); rx=re.compile(pat); n=inn=0; funcs={}
    out.write(f'\n#### {nr} {cap}\n')
    for i,l in enumerate(L):
        if l.lstrip().startswith('#') or not rx.search(l): continue
        n+=1; own_hit=fn[i] in o; inn+=own_hit
        out.write(f"{i+1}\t{'OWNER ' if own_hit else ''}{fn[i]}\t{l.strip()[:150]}\n")
        if not own_hit: funcs[fn[i]]=funcs.get(fn[i],0)+1
    print(nr,cap,f'| Treffer {n}, im Owner {inn}, außerhalb {n-inn} in {len(funcs)} Funktionen')
