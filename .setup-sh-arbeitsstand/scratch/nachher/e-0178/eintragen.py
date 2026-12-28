import csv,collections,re
R='/opt/lancache_ng/scratch/setup.sh/'
F={}
for l in open(R+'nachher/e-0178/liste.txt',encoding='utf-8'):
    if l.startswith('## '): o=l[3:].strip(); continue
    m=re.match(r'(\d+) (.*?): ',l+' '); F[int(m[1])]=(m[2],o)
al=[x['Funktion'] for x in csv.DictReader(open(R+'nachher/e-0178/stellen.tsv',encoding='utf-8'),delimiter='\t',quoting=csv.QUOTE_NONE)]
N={'G':'gelöst','D':'Doppelung','T':'getrennt mit Grund','A':'außerhalb von setup.sh'}; z=collections.Counter(); out=collections.defaultdict(list); da=set(); dg=[]
for l in open(R+'nachher/e-0178/urteile.txt',encoding='utf-8'):
    a,k,t=l.rstrip('\n').split('|'); x,y=(a.split('-')+[a])[:2]; y=int(y); x=int(x)
    if k=='D': dg.append((a,t))
    for i in range(x,y+1):
        assert i not in da,i; da.add(i); z[N[k]]+=1; f=next((q for q in al if q[:42]==F[i][0]),F[i][0]); out[f].append(f'{N[k]}: {t} (Stelle {i})')
assert da==set(range(1,len(F)+1)),sorted(set(F)^da)[:9]
print(len(da),dict(z),len(dg),'Doppelungen als Thema')
with open(R+'nachher/zusammenlegung.tsv','w',encoding='utf-8') as o:
    o.write('Funktion\tErgebnis\n'); [o.write(f+'\t'+' | '.join(dict.fromkeys(v))+'\n') for f,v in out.items()]
