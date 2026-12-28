import csv,glob
R='/opt/lancache_ng/scratch/setup.sh/'
m=[r['Funktion'] for r in csv.DictReader(open(R+'matrix.tsv',encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE) if r['Verdacht']]
o={}
for p in sorted(glob.glob(R+'nachher/e-0177/urteile[0-9].txt')):
    for l in open(p,encoding='utf-8'):
        k,e=l.rstrip('\n').split('|',1); t=[x for x in m if x==k] or [x for x in m if x.startswith(k+' ') or x.endswith(' '+k)]
        assert len(t)==1,(k,t); assert t[0] not in o,k; o[t[0]]=e
open(R+'nachher/verdacht.tsv','w',encoding='utf-8').write('Funktion\tErgebnis\n'+''.join(f'{k}\t{v} [ced8291b]\n' for k,v in o.items()))
print(len(o),'von',len(m)); fehlt=[x for x in m if x not in o]; print('erste fehlende:',fehlt[:6])
