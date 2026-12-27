# lesenachweis.py: je Funktion eine Zeile aus den gelesenen Abschnitten (lese-abschnitte.tsv: von, bis, Zeit) und Befunden (lese-befunde.tsv: Funktion, Befund)
import re,csv,subprocess
W='/opt/lancache_ng/worktree/1683_setup_sh_owners'
blob=subprocess.check_output(['git','-C',W,'rev-parse','HEAD:setup.sh'],text=True).strip()
LESE='e9e49325'  # dieser Stand wurde gelesen; danach geänderte Funktionen am Diff nachgelesen
def funk(rev):
    t=subprocess.check_output(['git','-C',W,'show',rev+':setup.sh'],text=True)
    return t.split('\n')
def koerper(L):
    d={}
    for i,l in enumerate(L):
        m=re.match(r'([A-Za-z_]\w*)\(\)',l)
        if m:
            j=i
            if not re.search(r'[})]\s*$',l):
                j=i+1
                while L[j] not in ('}',')'): j+=1
            d[m[1]]='\n'.join(L[i:j+1])
    return d
L=funk(LESE); alt=koerper(L); neu=koerper(funk('HEAD')); print('neu seit',LESE,sorted(neu.keys()-alt.keys())); print('entfallen',sorted(alt.keys()-neu.keys())); assert alt.keys()-neu.keys()<={'require_env_value_for_update'}
geaendert={k for k in alt if alt[k]!=neu.get(k)}
ab=[l.split('\t') for l in open('nachher/lese-abschnitte.tsv').read().splitlines()]
bf={}
for l in open('nachher/lese-befunde.tsv',encoding='utf-8').read().splitlines():
    a,b=l.split('\t'); bf.setdefault(a,[]).append(b)
out=[];n=0;ok=0
for i,l in enumerate(L):
    m=re.match(r'([A-Za-z_]\w*)\(\)',l)
    if not m: continue
    n+=1; j=i
    if not re.search(r'[})]\s*$',l): 
        j=i+1
        while L[j] not in ('}',')'): j+=1
    t=[a for a in ab if a[0]!='' and int(a[0])<=i+1 and j+1<=int(a[1])]
    # über eine Abschnittsgrenze: beide Hälften gelesen
    if not t:
        x=[a for a in ab if int(a[0])<=i+1<=int(a[1])]; y=[a for a in ab if int(a[0])<=j+1<=int(a[1])]
        t=y if x and y else []
    ok+=bool(t)
    out.append('\t'.join([m[1],str(i+1),str(j+1),blob[:10]+(' geändert' if m[1] in geaendert else ''),t[0][2] if t else 'offen','; '.join(bf.pop(m[1],['kein Befund'])) if t else '-']))
open('nachher/lesenachweis.tsv','w',encoding='utf-8').write('Funktion\tvon\tbis\tBlob\tgelesen\tBefund\n'+'\n'.join(out)+'\n')
print(f'{len(geaendert)} seit {LESE} geändert: {sorted(geaendert)}')
print(f'{ok} von {n} gelesen; Befunde ohne Funktion: {list(bf)}')
